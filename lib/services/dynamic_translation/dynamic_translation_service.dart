import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:onnxruntime/onnxruntime.dart';

import '../update_service.dart';
import 'dynamic_model_metadata.dart';
import 'dynamic_sequence_buffer.dart';
import 'dynamic_translation_models.dart';

/// Clean, offline-capable dynamic sign-language translation service powered by ONNX Runtime.
///
/// Design goals:
/// - Completely decoupled from the static Arabic alphabet (`asl_model_mobile.tflite`) pipeline.
/// - Clear error reporting & state transitions (never swallows failures silently).
/// - Safe lifecycle management (`initialize`, `reset`, `dispose`) with double-dispose protection.
/// - Supports both manual (hold/tap) and automatic motion-triggered recording.
/// - Loads model & metadata from:
///   1. Explicit local file paths (if provided),
///   2. Downloaded update files via [UpdateService], or
///   3. Bundled Flutter assets (`assets/ml/dynamic_model.onnx` & `assets/ml/model_meta.json`).
class DynamicTranslationService {
  DynamicTranslationService({
    this.modelAssetPath = defaultModelAssetPath,
    this.metaAssetPath = defaultMetaAssetPath,
    this.localModelPath,
    this.localMetaPath,
    this.targetWindowFrames = 48,
    this.minFramesForClassification = 12,
    this.confidenceThreshold = 0.55,
    this.motionOnsetThreshold = 0.025,
    this.motionRestThreshold = 0.012,
    this.cooldownDuration = const Duration(milliseconds: 900),
    this.triggerMode = DynamicTriggerMode.manual,
    this.checkDownloadedUpdates = true,
  });

  static const String defaultModelAssetPath = 'assets/ml/dynamic_model.onnx';
  static const String defaultMetaAssetPath = 'assets/ml/model_meta.json';
  static const int singleHandFeatureCount = 63; // 21 landmarks * (x, y, z)
  static const int dualHandFeatureCount = singleHandFeatureCount * 2; // 126

  static bool _ortEnvInitialized = false;

  final String modelAssetPath;
  final String metaAssetPath;
  final String? localModelPath;
  final String? localMetaPath;
  final int targetWindowFrames;
  final int minFramesForClassification;
  final double confidenceThreshold;
  final double motionOnsetThreshold;
  final double motionRestThreshold;
  final Duration cooldownDuration;
  final bool checkDownloadedUpdates;

  DynamicTriggerMode triggerMode;

  final DynamicSequenceBuffer _buffer = DynamicSequenceBuffer();
  final ValueNotifier<DynamicGestureState> stateNotifier =
      ValueNotifier<DynamicGestureState>(DynamicGestureState.idle);
  final ValueNotifier<double> progressNotifier = ValueNotifier<double>(0.0);
  final ValueNotifier<double> motionEnergyNotifier = ValueNotifier<double>(0.0);
  final ValueNotifier<DynamicModelStatus> modelStatusNotifier =
      ValueNotifier<DynamicModelStatus>(DynamicModelStatus.uninitialized);

  OrtSession? _session;
  OrtSessionOptions? _sessionOptions;
  DynamicModelMetadata? _metadata;
  String? _lastErrorMessage;
  bool _isDisposed = false;

  DynamicGestureState _state = DynamicGestureState.idle;
  DateTime _lastRecognitionTime = DateTime.fromMillisecondsSinceEpoch(0);
  int _consecutiveRestFrames = 0;
  int _consecutiveMotionFrames = 0;
  Timer? _resetTimer;

  /// Invoked when a dynamic word is recognized above [confidenceThreshold].
  void Function(DynamicPredictionResult result)? onWordRecognized;

  /// Invoked when an initialization or inference error occurs with a user-readable message.
  void Function(String message)? onError;

  DynamicGestureState get state => _state;
  DynamicModelStatus get modelStatus => modelStatusNotifier.value;
  DynamicModelMetadata? get metadata => _metadata;
  String? get lastErrorMessage => _lastErrorMessage;
  bool get isReady =>
      !_isDisposed &&
      modelStatus == DynamicModelStatus.ready &&
      _session != null &&
      _metadata != null;
  bool get isRecording => _state == DynamicGestureState.recording;
  List<String> get vocabulary => _metadata?.labels ?? const [];
  int get effectiveWindowFrames => _metadata?.sequenceLength ?? targetWindowFrames;
  int get effectiveFeatureCount => _metadata?.numFeatures ?? dualHandFeatureCount;

  /// Initializes the ONNX session and metadata for offline inference.
  ///
  /// When no model file exists yet, transitions cleanly to [DynamicModelStatus.modelMissing]
  /// with a clear Arabic status message instead of throwing an unhandled error.
  Future<void> initialize({bool forceReload = false}) async {
    if (_isDisposed) return;
    if (isReady && !forceReload) return;
    if (forceReload) {
      _releaseSession();
    }

    _lastErrorMessage = null;
    _setModelStatus(DynamicModelStatus.loading);

    try {
      // 1) Resolve local model/metadata paths if provided or downloaded.
      String? resolvedModelPath = localModelPath;
      String? resolvedMetaPath = localMetaPath;

      if (resolvedModelPath == null && checkDownloadedUpdates) {
        resolvedModelPath = await UpdateService.getDownloadedModelPath();
        resolvedMetaPath ??= await UpdateService.getDownloadedMetaPath();
      }

      if (resolvedModelPath != null) {
        final loaded = await _loadFromLocalFiles(resolvedModelPath, resolvedMetaPath);
        if (loaded) {
          _setModelStatus(DynamicModelStatus.ready);
          return;
        }
      }

      // 2) Load from bundled Flutter assets.
      await _loadFromAssets();
      _setModelStatus(DynamicModelStatus.ready);
    } on DynamicTranslationException catch (e) {
      _handleModelError(
        e.message,
        status: e.code == 'MODEL_NOT_FOUND'
            ? DynamicModelStatus.modelMissing
            : DynamicModelStatus.error,
      );
    } catch (e) {
      _handleModelError(
        'تعذّر تهيئة نموذج الترجمة الديناميكية: $e',
        status: DynamicModelStatus.error,
      );
    }
  }

  Future<bool> _loadFromLocalFiles(String modelPath, String? metaPath) async {
    final modelFile = File(modelPath);
    if (!await modelFile.exists() || await modelFile.length() == 0) {
      return false;
    }

    String metaSource;
    if (metaPath != null && await File(metaPath).exists()) {
      metaSource = await File(metaPath).readAsString();
    } else {
      try {
        metaSource = await rootBundle.loadString(metaAssetPath);
      } catch (e) {
        throw DynamicTranslationException(
          'تم العثور على ملف النموذج لكن ملف model_meta.json غير موجود.',
          code: 'MODEL_NOT_FOUND',
          cause: e,
        );
      }
    }

    final meta = DynamicModelMetadata.fromJsonString(metaSource);
    final modelBytes = await modelFile.readAsBytes();
    _initSession(modelBytes, meta);
    return true;
  }

  Future<void> _loadFromAssets() async {
    final String metaSource;
    try {
      metaSource = await rootBundle.loadString(metaAssetPath);
    } catch (e) {
      throw DynamicTranslationException(
        'نموذج الترجمة الديناميكية غير مثبّت بعد (ضع model_meta.json و dynamic_model.onnx في assets/ml/).',
        code: 'MODEL_NOT_FOUND',
        cause: e,
      );
    }

    final meta = DynamicModelMetadata.fromJsonString(metaSource);

    final ByteData modelData;
    try {
      modelData = await rootBundle.load(modelAssetPath);
    } catch (e) {
      throw DynamicTranslationException(
        'ملف النموذج الديناميكي غير موجود في $modelAssetPath.',
        code: 'MODEL_NOT_FOUND',
        cause: e,
      );
    }

    final modelBytes = modelData.buffer.asUint8List(
      modelData.offsetInBytes,
      modelData.lengthInBytes,
    );
    _initSession(modelBytes, meta);
  }

  void _initSession(Uint8List modelBytes, DynamicModelMetadata meta) {
    if (modelBytes.isEmpty) {
      throw const DynamicTranslationException(
        'ملف النموذج الديناميكي فارغ.',
        code: 'EMPTY_MODEL',
      );
    }

    if (!_ortEnvInitialized) {
      OrtEnv.instance.init();
      _ortEnvInitialized = true;
    }

    OrtSessionOptions? options;
    try {
      options = OrtSessionOptions();
      final session = OrtSession.fromBuffer(modelBytes, options);
      _releaseSession();
      _sessionOptions = options;
      _session = session;
      _metadata = meta;
    } catch (e) {
      options?.release();
      throw DynamicTranslationException(
        'فشل تحميل جلسة ONNX للنموذج الديناميكي: $e',
        code: 'ONNX_LOAD_FAILED',
        cause: e,
      );
    }
  }

  /// Packs and normalizes left and right hand landmark lists (`21 * 3 = 63` each)
  /// into a single feature vector matching [effectiveFeatureCount].
  ///
  /// Normalization matches `ml_pipeline/extractor.py` exactly:
  /// - Subtract wrist landmark (index 0) from all 21 landmarks.
  /// - Divide by the maximum Euclidean distance from the wrist (if `> 1e-6`).
  /// - Zero-fill missing/invalid hands.
  List<double> buildFrameFromHands(List<dynamic>? leftRaw, List<dynamic>? rightRaw) {
    final targetDim = effectiveFeatureCount;
    final frame = List<double>.filled(targetDim, 0.0, growable: false);

    final leftNorm = _normalizeHand(leftRaw);
    final rightNorm = _normalizeHand(rightRaw);

    final leftCount = math.min(leftNorm.length, targetDim);
    for (var i = 0; i < leftCount; i++) {
      frame[i] = leftNorm[i];
    }

    if (targetDim > singleHandFeatureCount) {
      final available = targetDim - singleHandFeatureCount;
      final rightCount = math.min(rightNorm.length, available);
      for (var i = 0; i < rightCount; i++) {
        frame[singleHandFeatureCount + i] = rightNorm[i];
      }
    }

    return frame;
  }

  List<double> _normalizeHand(List<dynamic>? raw) {
    if (raw == null || raw.length < singleHandFeatureCount) {
      return List<double>.filled(singleHandFeatureCount, 0.0, growable: false);
    }

    final pts = List<double>.filled(singleHandFeatureCount, 0.0, growable: false);
    var allZero = true;
    for (var i = 0; i < singleHandFeatureCount; i++) {
      final v = (raw[i] as num).toDouble();
      if (!v.isFinite) {
        return List<double>.filled(singleHandFeatureCount, 0.0, growable: false);
      }
      pts[i] = v;
      if (v.abs() > 1e-6) allZero = false;
    }
    if (allZero) {
      return List<double>.filled(singleHandFeatureCount, 0.0, growable: false);
    }

    final wx = pts[0];
    final wy = pts[1];
    final wz = pts[2];

    final centered = List<double>.filled(singleHandFeatureCount, 0.0, growable: false);
    var maxDist = 0.0;
    for (var p = 0; p < 21; p++) {
      final base = p * 3;
      final dx = pts[base] - wx;
      final dy = pts[base + 1] - wy;
      final dz = pts[base + 2] - wz;
      centered[base] = dx;
      centered[base + 1] = dy;
      centered[base + 2] = dz;
      final dist = math.sqrt(dx * dx + dy * dy + dz * dz);
      if (dist > maxDist) maxDist = dist;
    }

    final scale = maxDist > 1e-6 ? maxDist : 1.0;
    for (var i = 0; i < singleHandFeatureCount; i++) {
      centered[i] /= scale;
    }
    return centered;
  }

  // ── Manual Trigger Controls ──

  void startManualRecording() {
    if (_isDisposed || _state == DynamicGestureState.classifying) return;
    if (!isReady) {
      final msg = _lastErrorMessage ??
          'نموذج الترجمة الديناميكية غير جاهز بعد. أضف ملفات النموذج الجديد في assets/ml/.';
      _setState(DynamicGestureState.error);
      onError?.call(msg);
      return;
    }
    _resetTimer?.cancel();
    _buffer.clear();
    _setProgress(0.0);
    _setState(DynamicGestureState.recording);
  }

  Future<void> stopManualRecording() async {
    if (_isDisposed || _state != DynamicGestureState.recording) return;

    if (_buffer.length >= minFramesForClassification) {
      await _classifyBufferedSequence();
    } else {
      _buffer.clear();
      _setProgress(0.0);
      _setState(DynamicGestureState.idle);
    }
  }

  // ── Per-Frame Processing ──

  Future<void> processFeatureFrame(List<double> frame) async {
    if (_isDisposed || _state == DynamicGestureState.classifying || !isReady) {
      return;
    }

    final windowFrames = effectiveWindowFrames;
    final inCooldown =
        DateTime.now().difference(_lastRecognitionTime) < cooldownDuration;

    final motionDelta = _buffer.addFrame(frame);
    final energy = (motionDelta / (motionOnsetThreshold * 2.5)).clamp(0.0, 1.0);
    _setMotionEnergy(energy);

    if (triggerMode == DynamicTriggerMode.manual) {
      if (_state == DynamicGestureState.recording) {
        _setProgress((_buffer.length / windowFrames).clamp(0.0, 1.0));
        if (_buffer.length >= windowFrames) {
          await stopManualRecording();
        }
      }
      return;
    }

    // ── Auto Motion Mode ──
    if (inCooldown) {
      _buffer.trimTo(4);
      return;
    }

    if (_state == DynamicGestureState.idle) {
      if (motionDelta >= motionOnsetThreshold) {
        _consecutiveMotionFrames++;
        _consecutiveRestFrames = 0;
        if (_consecutiveMotionFrames >= 2) {
          _setState(DynamicGestureState.recording);
          _consecutiveMotionFrames = 0;
        }
      } else {
        _consecutiveMotionFrames = 0;
        _buffer.trimTo(4);
      }
    } else if (_state == DynamicGestureState.recording) {
      _setProgress((_buffer.length / windowFrames).clamp(0.0, 1.0));

      if (motionDelta < motionRestThreshold) {
        _consecutiveRestFrames++;
      } else {
        _consecutiveRestFrames = 0;
      }

      final rested =
          _consecutiveRestFrames >= 4 && _buffer.length >= minFramesForClassification;
      final bufferFull = _buffer.length >= windowFrames;

      if (rested || bufferFull) {
        _consecutiveRestFrames = 0;
        await _classifyBufferedSequence();
      }
    }
  }

  /// Called when no hands are detected in the current camera frame.
  void handleHandLost() {
    if (_isDisposed) return;
    _setMotionEnergy(0.0);
    if (triggerMode == DynamicTriggerMode.autoMotion &&
        _state == DynamicGestureState.recording) {
      if (_buffer.length >= minFramesForClassification) {
        _classifyBufferedSequence();
      } else {
        _buffer.clear();
        _setProgress(0.0);
        _setState(DynamicGestureState.idle);
      }
    }
  }

  /// Runs offline ONNX inference on a pre-built sequence `[sequenceLength][numFeatures]`.
  Future<DynamicPredictionResult> predictSequence(
    List<List<double>> sequence, {
    int topK = 3,
  }) async {
    final session = _session;
    final meta = _metadata;
    if (_isDisposed || session == null || meta == null) {
      throw const DynamicTranslationException(
        'لم يتم تهيئة خدمة الترجمة الديناميكية بعد.',
        code: 'NOT_INITIALIZED',
      );
    }

    if (sequence.length != meta.sequenceLength) {
      throw DynamicTranslationException(
        'عدد الإطارات (${sequence.length}) لا يطابق المطلوب (${meta.sequenceLength}).',
        code: 'INVALID_SEQUENCE_LENGTH',
      );
    }

    final totalLength = meta.sequenceLength * meta.numFeatures;
    final inputData = Float32List(totalLength);
    final mean = meta.scalerMean;
    final scale = meta.scalerScale;

    var writeIdx = 0;
    for (var t = 0; t < meta.sequenceLength; t++) {
      final frame = sequence[t];
      if (frame.length != meta.numFeatures) {
        throw DynamicTranslationException(
          'عدد الميزات في الإطار $t (${frame.length}) لا يطابق المطلوب (${meta.numFeatures}).',
          code: 'INVALID_FEATURE_COUNT',
        );
      }
      for (var f = 0; f < meta.numFeatures; f++) {
        final raw = frame[f].isFinite ? frame[f] : 0.0;
        inputData[writeIdx++] =
            (mean != null && scale != null) ? (raw - mean[f]) / scale[f] : raw;
      }
    }

    final inputName =
        session.inputNames.isNotEmpty ? session.inputNames.first : 'input';
    final runOptions = OrtRunOptions();
    final inputTensor = OrtValueTensor.createTensorWithDataList(
      inputData,
      [1, meta.sequenceLength, meta.numFeatures],
    );
    List<OrtValue?>? outputs;

    try {
      outputs = session.run(runOptions, {inputName: inputTensor});
      if (outputs.isEmpty || outputs.first == null) {
        throw const DynamicTranslationException(
          'لم يُرجع نموذج ONNX أي مخرجات.',
          code: 'EMPTY_OUTPUT',
        );
      }

      final probs = _extractScores(outputs.first!.value, meta.numClasses);
      return _buildResult(probs, meta, topK: topK);
    } finally {
      inputTensor.release();
      runOptions.release();
      if (outputs != null) {
        for (final output in outputs) {
          output?.release();
        }
      }
    }
  }

  Future<void> _classifyBufferedSequence() async {
    _setState(DynamicGestureState.classifying);
    _setProgress(1.0);

    try {
      final sequence = _buffer.resampleTo(effectiveWindowFrames);
      final result = await predictSequence(sequence);
      if (_isDisposed) return;

      if (result.isRecognized) {
        _lastRecognitionTime = DateTime.now();
        _setState(DynamicGestureState.recognized);
        onWordRecognized?.call(result);

        _resetTimer?.cancel();
        _resetTimer = Timer(const Duration(milliseconds: 600), () {
          if (!_isDisposed && _state == DynamicGestureState.recognized) {
            _buffer.clear();
            _setProgress(0.0);
            _setState(DynamicGestureState.idle);
          }
        });
      } else {
        _buffer.clear();
        _setProgress(0.0);
        _setState(DynamicGestureState.idle);
      }
    } on DynamicTranslationException catch (e) {
      _handleInferenceError(e.message);
    } catch (e) {
      _handleInferenceError('خطأ أثناء تحليل الحركة: $e');
    }
  }

  List<double> _extractScores(Object? rawValue, int expectedClasses) {
    final List<double> values;
    if (rawValue is List && rawValue.isNotEmpty && rawValue.first is List) {
      final row = rawValue.first as List;
      values = row.map((e) => (e as num).toDouble()).toList(growable: false);
    } else if (rawValue is List) {
      values = rawValue.map((e) => (e as num).toDouble()).toList(growable: false);
    } else {
      throw DynamicTranslationException(
        'صيغة مخرجات نموذج ONNX غير متوقعة: ${rawValue.runtimeType}',
        code: 'INVALID_OUTPUT_TYPE',
      );
    }

    if (values.length != expectedClasses) {
      throw DynamicTranslationException(
        'عدد الفئات في المخرج (${values.length}) لا يطابق عدد التسميات ($expectedClasses).',
        code: 'OUTPUT_CLASS_MISMATCH',
      );
    }
    return values;
  }

  DynamicPredictionResult _buildResult(
    List<double> probs,
    DynamicModelMetadata meta, {
    required int topK,
  }) {
    final candidates = List<DynamicPredictionCandidate>.generate(
      probs.length,
      (i) => DynamicPredictionCandidate(
        index: i,
        label: meta.labels[i],
        signId: meta.signIds[i],
        confidence: probs[i].isFinite ? probs[i] : 0.0,
      ),
      growable: false,
    )..sort((a, b) => b.confidence.compareTo(a.confidence));

    final best = candidates.first;
    final k = topK.clamp(1, candidates.length);

    return DynamicPredictionResult(
      index: best.index,
      label: best.label,
      signId: best.signId,
      confidence: best.confidence,
      isRecognized: best.confidence >= confidenceThreshold,
      topK: candidates.take(k).toList(growable: false),
    );
  }

  void _handleModelError(String message, {required DynamicModelStatus status}) {
    _lastErrorMessage = message;
    _setModelStatus(status);
    _setState(DynamicGestureState.error);
    onError?.call(message);
  }

  void _handleInferenceError(String message) {
    _lastErrorMessage = message;
    _buffer.clear();
    _setProgress(0.0);
    _setState(DynamicGestureState.error);
    onError?.call(message);
  }

  void reset() {
    if (_isDisposed) return;
    _resetTimer?.cancel();
    _buffer.clear();
    _consecutiveRestFrames = 0;
    _consecutiveMotionFrames = 0;
    _setProgress(0.0);
    _setMotionEnergy(0.0);
    _setState(
      isReady ? DynamicGestureState.idle : DynamicGestureState.error,
    );
  }

  void _releaseSession() {
    _session?.release();
    _session = null;
    _sessionOptions?.release();
    _sessionOptions = null;
    _metadata = null;
  }

  void _setState(DynamicGestureState newState) {
    _state = newState;
    if (!_isDisposed) stateNotifier.value = newState;
  }

  void _setProgress(double value) {
    if (!_isDisposed) progressNotifier.value = value;
  }

  void _setMotionEnergy(double value) {
    if (!_isDisposed) motionEnergyNotifier.value = value;
  }

  void _setModelStatus(DynamicModelStatus status) {
    if (!_isDisposed) modelStatusNotifier.value = status;
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _resetTimer?.cancel();
    _releaseSession();
    stateNotifier.dispose();
    progressNotifier.dispose();
    motionEnergyNotifier.dispose();
    modelStatusNotifier.dispose();
  }
}
