import 'dart:async';
import 'package:flutter/foundation.dart';
import 'karsl_feature_adapter.dart';
import 'dynamic_sign_classifier.dart';
import 'karsl_1dcnn_classifier.dart';
import 'sequence_buffer.dart';

enum DynamicTriggerMode {
  manual,     // User holds to record or taps start/stop
  autoMotion, // Automatically starts and stops on hand motion
}

enum DynamicGestureState {
  idle,         // Waiting for trigger or motion
  recording,    // Actively collecting sequence frames
  classifying,  // Running model inference
  recognized,   // Successfully recognized word
}

/// Service that coordinates dynamic sign language capturing,
/// state transitions, motion activity gating, and inference.
class DynamicGestureService {
  final DynamicSignClassifier classifier;

  // Separate adapters for left and right hand to keep motion state independent
  final KArslFeatureAdapter _leftAdapter = KArslFeatureAdapter();
  final KArslFeatureAdapter _rightAdapter = KArslFeatureAdapter();

  /// Combine left and right hand raw landmarks into a single 256‑dim feature vector.
  /// Each hand is processed by its own KArslFeatureAdapter so motion‑delta state
  /// (Δx/Δy and speed) is tracked independently and never overwrites the other hand.
  List<double> combineHands(List<dynamic>? leftRaw, List<dynamic>? rightRaw) {
    // Convert dynamic lists (or null) to List<double>.
    final List<double> left = leftRaw?.cast<num>().map((e) => e.toDouble()).toList() ?? [];
    final List<double> right = rightRaw?.cast<num>().map((e) => e.toDouble()).toList() ?? [];

    // Adapt each hand separately – the adapters keep independent previous‑frame buffers.
    final List<double> leftVec = _leftAdapter.adaptFrame(left, isRightHand: false);
    final List<double> rightVec = _rightAdapter.adaptFrame(right, isRightHand: true);

    // Merge the two 256‑dim vectors – keep each hand at true scale (no scaling).
    final List<double> combined = List<double>.filled(KArslFeatureAdapter.requiredFeatureDim, 0.0);
    // Left hand slots (0..62) – true scale from left adapter.
    for (int i = 0; i < 63; i++) {
      combined[i] = leftVec[i];
    }
    // Right hand slots (63..125) – true scale from right adapter.
    for (int i = 63; i < 126; i++) {
      combined[i] = rightVec[i];
    }
    // Pose slots (126..185) – sum both vectors.
    for (int i = 126; i < 186; i++) {
      combined[i] = leftVec[i] + rightVec[i];
    }
    // Motion delta slots (186..219) – sum both vectors.
    for (int i = 186; i < 220; i++) {
      combined[i] = leftVec[i] + rightVec[i];
    }
    // Speed slot (220) – sum both adapters' independent speeds.
    combined[220] = leftVec[220] + rightVec[220];
    // Geometric slots (221..255) – sum both vectors.
    for (int i = 221; i < KArslFeatureAdapter.requiredFeatureDim; i++) {
      combined[i] = leftVec[i] + rightVec[i];
    }
    return combined;
  }

  final int targetWindowFrames;
  final int minFramesForClassification;
  final double motionOnsetThreshold;
  final double motionRestThreshold;
  final Duration cooldownDuration;

  late final SequenceBuffer _buffer;

  DynamicTriggerMode triggerMode;
  DynamicGestureState _state = DynamicGestureState.idle;

  final ValueNotifier<DynamicGestureState> stateNotifier =
      ValueNotifier<DynamicGestureState>(DynamicGestureState.idle);

  final ValueNotifier<double> progressNotifier = ValueNotifier<double>(0.0);
  final ValueNotifier<double> motionEnergyNotifier = ValueNotifier<double>(0.0);

  DateTime _lastRecognitionTime = DateTime.now().subtract(const Duration(seconds: 5));
  int _consecutiveRestFrames = 0;
  int _consecutiveMotionFrames = 0;

  void Function(DynamicPredictionResult result)? onWordRecognized;

  DynamicGestureService({
    DynamicSignClassifier? classifier,
    this.targetWindowFrames = 48,
    this.minFramesForClassification = 12,
    this.motionOnsetThreshold = 0.035,
    this.motionRestThreshold = 0.018,
    this.cooldownDuration = const Duration(milliseconds: 900),
    this.triggerMode = DynamicTriggerMode.manual,
  }) : classifier = classifier ?? KArsl1DCNNClassifier() {
    _buffer = SequenceBuffer(targetFrames: targetWindowFrames);
  }

  DynamicGestureState get state => _state;
  bool get isRecording => _state == DynamicGestureState.recording;
  List<String> get vocabulary => classifier.vocabulary;

  Future<void> initialize() async {
    await classifier.initialize();
  }

  // ── Manual Trigger Controls (Hold-to-Record / Toggle) ──

  void startManualRecording() {
    if (_state == DynamicGestureState.classifying) return;
    _buffer.clear();
    _setState(DynamicGestureState.recording);
    progressNotifier.value = 0.0;
  }

  Future<void> stopManualRecording() async {
    if (_state != DynamicGestureState.recording) return;

    if (_buffer.length >= minFramesForClassification) {
      await _classifyRecordedSequence();
    } else {
      _buffer.clear();
      _setState(DynamicGestureState.idle);
      progressNotifier.value = 0.0;
    }
  }

  // ── Per-Frame Processing (Called from Camera Stream) ──

  Future<void> processLandmarkFrame(List<double> rawLandmarks) async {
    if (_state == DynamicGestureState.classifying) return;

    // Check cooldown
    final bool inCooldown = DateTime.now().difference(_lastRecognitionTime) < cooldownDuration;

    // Add frame to buffer & get motion delta
    final double motionDelta = _buffer.addFrame(rawLandmarks);

    // Normalize motion energy for UI (0.0 to 1.0)
    final double energy = (motionDelta / (motionOnsetThreshold * 2.5)).clamp(0.0, 1.0);
    motionEnergyNotifier.value = energy;

    if (triggerMode == DynamicTriggerMode.manual) {
      if (_state == DynamicGestureState.recording) {
        final double progress = (_buffer.length / targetWindowFrames).clamp(0.0, 1.0);
        progressNotifier.value = progress;

        // Auto-stop if reached full window in manual mode
        if (_buffer.length >= targetWindowFrames) {
          await stopManualRecording();
        }
      }
      return;
    }

    // ── Auto Motion / Activity Trigger Mode ──
    if (inCooldown) {
      _buffer.trimTo(5);
      return;
    }

    if (_state == DynamicGestureState.idle) {
      if (motionDelta >= motionOnsetThreshold) {
        _consecutiveMotionFrames++;
        _consecutiveRestFrames = 0;
        if (_consecutiveMotionFrames >= 2) {
          // Motion detected -> Start recording
          _setState(DynamicGestureState.recording);
          _consecutiveMotionFrames = 0;
        }
      } else {
        _consecutiveMotionFrames = 0;
        // Keep only recent context frames
        _buffer.trimTo(4);
      }
    } else if (_state == DynamicGestureState.recording) {
      final double progress = (_buffer.length / targetWindowFrames).clamp(0.0, 1.0);
      progressNotifier.value = progress;

      if (motionDelta < motionRestThreshold) {
        _consecutiveRestFrames++;
      } else {
        _consecutiveRestFrames = 0;
      }

      // Check end conditions:
      // 1. Hand rested for 4 consecutive frames and has enough frames
      // 2. Buffer reached maximum capacity
      final bool rested = _consecutiveRestFrames >= 4 && _buffer.length >= minFramesForClassification;
      final bool bufferFull = _buffer.length >= targetWindowFrames;

      if (rested || bufferFull) {
        _consecutiveRestFrames = 0;
        await _classifyRecordedSequence();
      }
    }
  }

  void handleHandLost() {
    motionEnergyNotifier.value = 0.0;
    if (triggerMode == DynamicTriggerMode.autoMotion && _state == DynamicGestureState.recording) {
      if (_buffer.length >= minFramesForClassification) {
        _classifyRecordedSequence();
      } else {
        _buffer.clear();
        _setState(DynamicGestureState.idle);
        progressNotifier.value = 0.0;
      }
    }
  }

  Future<void> _classifyRecordedSequence() async {
    _setState(DynamicGestureState.classifying);
    progressNotifier.value = 1.0;

    try {
      final sequence = _buffer.getResampledSequence(targetWindowFrames);
      final result = await classifier.predictSequence(sequence);

      if (result.isRecognized) {
        _lastRecognitionTime = DateTime.now();
        _setState(DynamicGestureState.recognized);
        onWordRecognized?.call(result);

        // Reset to idle after brief feedback display
        Timer(const Duration(milliseconds: 600), () {
          if (_state == DynamicGestureState.recognized) {
            _buffer.clear();
            progressNotifier.value = 0.0;
            _setState(DynamicGestureState.idle);
          }
        });
      } else {
        _buffer.clear();
        progressNotifier.value = 0.0;
        _setState(DynamicGestureState.idle);
      }
    } catch (e) {
      debugPrint("Classification error: $e");
      _buffer.clear();
      progressNotifier.value = 0.0;
      _setState(DynamicGestureState.idle);
    }
  }

  void _setState(DynamicGestureState newState) {
    _state = newState;
    stateNotifier.value = newState;
  }

  void reset() {
    _buffer.clear();
    progressNotifier.value = 0.0;
    motionEnergyNotifier.value = 0.0;
    _consecutiveRestFrames = 0;
    _consecutiveMotionFrames = 0;
    _setState(DynamicGestureState.idle);
  }

  void dispose() {
    classifier.dispose();
    stateNotifier.dispose();
    progressNotifier.dispose();
    motionEnergyNotifier.dispose();
  }
}
