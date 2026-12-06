import 'dart:math';
import 'landmark_normalizer.dart';
import 'karsl_preprocessor.dart';

/// Buffer that stores and manages a temporal sequence of landmark / feature frames.
/// Supports both 63-coordinate hand landmarks and 256-feature multi-modal frames,
/// with uniform resampling to [targetFrames] (default 48).
class SequenceBuffer {
  final int targetFrames;
  final List<List<double>> _frames = [];
  List<double>? _lastRawLandmarks;

  SequenceBuffer({this.targetFrames = 48});

  int get length => _frames.length;
  bool get isEmpty => _frames.isEmpty;
  bool get isFull => _frames.length >= targetFrames;

  /// Returns un-resampled raw buffered frames
  List<List<double>> get rawFrames => List.unmodifiable(_frames);

  /// Adds a new frame of raw landmarks/features (e.g. 63 or 256 values).
  /// Returns the kinetic movement delta relative to the previous frame.
  double addFrame(List<double> rawLandmarks) {
    if (rawLandmarks.isEmpty) return 0.0;

    double movementDelta = 0.0;
    if (_lastRawLandmarks != null) {
      if (rawLandmarks.length == 63 && _lastRawLandmarks!.length == 63) {
        movementDelta = LandmarkNormalizer.calculateMovementDelta(rawLandmarks, _lastRawLandmarks!);
      } else {
        // General Euclidean distance across available coordinates
        final int compareLen = min(rawLandmarks.length, _lastRawLandmarks!.length);
        double sqSum = 0.0;
        for (int i = 0; i < compareLen; i++) {
          final double d = rawLandmarks[i] - _lastRawLandmarks![i];
          sqSum += d * d;
        }
        movementDelta = sqrt(sqSum) / (compareLen > 0 ? sqrt(compareLen) : 1.0);
      }
    }
    _lastRawLandmarks = List<double>.from(rawLandmarks);

    // If 63 hand landmarks, normalize scale + center for heuristic/kinetic tracking
    // For 256-D, store the raw multi-modal features as-is
    if (rawLandmarks.length == 63) {
      final normalized = LandmarkNormalizer.normalizeFrame(rawLandmarks);
      _frames.add(normalized);
    } else {
      _frames.add(List<double>.from(rawLandmarks));
    }

    return movementDelta;
  }

  /// Returns the current frames uniformly resampled to [targetFrames] (default 48).
  /// Uses linear interpolation along the time axis matching the training pipeline.
  List<List<double>> getResampledSequence([int? desiredCount]) {
    final int count = desiredCount ?? targetFrames;
    if (_frames.isEmpty) return [];

    return KArslPreprocessor.resampleSequence(_frames, targetLen: count);
  }

  /// Flattens the resampled sequence into a 1D list of length (targetFrames * featureDim)
  List<double> getFlattenedSequence([int? desiredCount]) {
    final sequence = getResampledSequence(desiredCount);
    final List<double> flat = [];
    for (final frame in sequence) {
      flat.addAll(frame);
    }
    return flat;
  }

  /// Clears the recorded sequence
  void clear() {
    _frames.clear();
    _lastRawLandmarks = null;
  }

  /// Removes oldest frame if buffer exceeds capacity (FIFO sliding window)
  void trimTo(int maxFrames) {
    while (_frames.length > maxFrames) {
      _frames.removeAt(0);
    }
  }
}
