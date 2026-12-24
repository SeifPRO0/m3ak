import 'dart:math' as math;

/// Variable-length frame buffer with motion-energy estimation and linear resampling.
///
/// Captures incoming landmark feature vectors `[F]`, tracks inter-frame motion energy
/// for automatic gesture segmentation, and resamples the captured sequence to a fixed
/// `[targetFrames][F]` window expected by the dynamic ONNX model.
class DynamicSequenceBuffer {
  DynamicSequenceBuffer({
    this.maxFrames = 120,
  }) : assert(maxFrames > 0, 'maxFrames must be > 0');

  final int maxFrames;
  final List<List<double>> _frames = [];
  int? _featureDim;

  int get length => _frames.length;
  bool get isEmpty => _frames.isEmpty;
  int? get featureDim => _featureDim;

  /// Appends a frame and returns the mean absolute motion delta relative to the previous frame.
  ///
  /// Returns `0.0` for the first frame in the buffer.
  /// Throws [ArgumentError] if the frame is empty or its dimension changes mid-sequence.
  double addFrame(List<double> frame) {
    if (frame.isEmpty) {
      throw ArgumentError.value(frame, 'frame', 'Frame vector must not be empty.');
    }

    if (_featureDim == null) {
      _featureDim = frame.length;
    } else if (frame.length != _featureDim) {
      throw ArgumentError(
        'Frame dimension mismatch: expected $_featureDim, got ${frame.length}.',
      );
    }

    final copy = List<double>.generate(
      frame.length,
      (i) => frame[i].isFinite ? frame[i] : 0.0,
      growable: false,
    );

    double motionDelta = 0.0;
    if (_frames.isNotEmpty) {
      final prev = _frames.last;
      double sumAbs = 0.0;
      for (var i = 0; i < copy.length; i++) {
        sumAbs += (copy[i] - prev[i]).abs();
      }
      motionDelta = sumAbs / copy.length;
    }

    _frames.add(copy);
    if (_frames.length > maxFrames) {
      _frames.removeAt(0);
    }
    return motionDelta;
  }

  /// Linearly resamples buffered frames to `[targetFrames][featureDim]`.
  List<List<double>> resampleTo(int targetFrames) {
    if (targetFrames <= 0) {
      throw ArgumentError.value(targetFrames, 'targetFrames', 'Must be > 0.');
    }
    if (_frames.isEmpty) {
      return const [];
    }

    final dim = _frames.first.length;
    if (_frames.length == targetFrames) {
      return _frames
          .map((f) => List<double>.from(f, growable: false))
          .toList(growable: false);
    }
    if (_frames.length == 1) {
      return List<List<double>>.generate(
        targetFrames,
        (_) => List<double>.from(_frames.first, growable: false),
        growable: false,
      );
    }

    final maxSrcIndex = _frames.length - 1;
    final resampled = <List<double>>[];

    for (var t = 0; t < targetFrames; t++) {
      final pos = (t * maxSrcIndex) / math.max(1, targetFrames - 1);
      final lo = pos.floor();
      final hi = math.min(lo + 1, maxSrcIndex);
      final frac = pos - lo;

      final frameLo = _frames[lo];
      final frameHi = _frames[hi];
      final out = List<double>.filled(dim, 0.0, growable: false);
      for (var d = 0; d < dim; d++) {
        out[d] = frameLo[d] + (frameHi[d] - frameLo[d]) * frac;
      }
      resampled.add(out);
    }

    return resampled;
  }

  /// Keeps only the most recent [keepCount] frames.
  void trimTo(int keepCount) {
    if (keepCount <= 0) {
      clear();
      return;
    }
    while (_frames.length > keepCount) {
      _frames.removeAt(0);
    }
  }

  /// Clears all buffered frames and resets feature dimension tracking.
  void clear() {
    _frames.clear();
    _featureDim = null;
  }
}
