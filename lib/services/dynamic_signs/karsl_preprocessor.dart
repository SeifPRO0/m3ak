import 'dart:math';

/// Mathematical sequence preprocessing matching the KArSL 1D-CNN training pipeline:
/// 1) Time-axis linear interpolation resampling to (48, F).
/// 2) Global standardization: (x - mean) / std.
/// 3) Blended per-sequence temporal normalization: 0.5 * x + 0.5 * ((x - seq_mean) / seq_std).
class KArslPreprocessor {
  /// Uniformly resamples a (T, F) sequence along the temporal axis to [targetLen] frames.
  /// Matches `np.interp(new_grid, old_grid, ...)` exactly.
  static List<List<double>> resampleSequence(
    List<List<double>> raw, {
    int targetLen = 48,
  }) {
    final int tLen = raw.length;
    if (tLen == 0) return [];
    final int nFeat = raw[0].length;

    if (tLen == targetLen) {
      return List.generate(tLen, (i) => List<double>.from(raw[i]));
    }

    if (tLen < 2) {
      return List.generate(targetLen, (_) => List<double>.from(raw.first));
    }

    final List<List<double>> out = List.generate(
      targetLen,
      (_) => List<double>.filled(nFeat, 0.0),
    );

    final double step = (tLen - 1) / (targetLen - 1);

    for (int i = 0; i < targetLen; i++) {
      final double targetIndex = i * step;
      final int lowerIndex = targetIndex.floor();
      final int upperIndex = min(lowerIndex + 1, tLen - 1);
      final double factor = targetIndex - lowerIndex;

      final List<double> lowerFrame = raw[lowerIndex];
      final List<double> upperFrame = raw[upperIndex];
      final List<double> targetFrame = out[i];

      if (lowerIndex == upperIndex || factor == 0.0) {
        for (int f = 0; f < nFeat; f++) {
          targetFrame[f] = lowerFrame[f];
        }
      } else {
        for (int f = 0; f < nFeat; f++) {
          targetFrame[f] = lowerFrame[f] + factor * (upperFrame[f] - lowerFrame[f]);
        }
      }
    }

    return out;
  }

  /// Applies global dataset standardization followed by per-sequence temporal standardization blend.
  /// Output shape is (targetLen, nFeat).
  static List<List<double>> preprocess(
    List<List<double>> raw, {
    required List<double> mean,
    required List<double> std,
    int targetLen = 48,
  }) {
    if (raw.isEmpty) return [];

    // Step 1: Resample along time axis to (targetLen, F)
    final List<List<double>> x = resampleSequence(raw, targetLen: targetLen);
    final int tLen = x.length;
    final int nFeat = x[0].length;

    // Step 2: Global train-set standardization: (x - mean) / std
    for (int t = 0; t < tLen; t++) {
      final frame = x[t];
      for (int f = 0; f < nFeat; f++) {
        final double s = (f < std.length && std[f].abs() > 1e-7) ? std[f] : 1.0;
        final double m = (f < mean.length) ? mean[f] : 0.0;
        frame[f] = (frame[f] - m) / s;
      }
    }

    // Step 3: Per-sequence temporal normalization blend across time
    // seq_mean = x.mean(axis=0), seq_std = x.std(axis=0)
    // x = 0.5 * x + 0.5 * ((x - seq_mean) / seq_std)
    for (int f = 0; f < nFeat; f++) {
      double sum = 0.0;
      for (int t = 0; t < tLen; t++) {
        sum += x[t][f];
      }
      final double seqMean = sum / tLen;

      double sqDiffSum = 0.0;
      for (int t = 0; t < tLen; t++) {
        final double diff = x[t][f] - seqMean;
        sqDiffSum += diff * diff;
      }
      double seqStd = sqrt(sqDiffSum / tLen);
      if (seqStd < 1e-4) {
        seqStd = 1.0;
      }

      for (int t = 0; t < tLen; t++) {
        final double normalized = (x[t][f] - seqMean) / seqStd;
        x[t][f] = 0.5 * x[t][f] + 0.5 * normalized;
      }
    }

    return x;
  }
}
