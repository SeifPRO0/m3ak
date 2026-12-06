import 'dart:math';

/// Adapter that bridges the live mobile camera landmark extractor (currently 1 hand = 63 values)
/// to the 256-dimensional feature vector required by the KArSL dynamic model.
///
/// Feature breakdown in training (`extract_daily_256.py`):
/// - [0..62]   : Left Hand 21 landmarks (x, y, z) = 63
/// - [63..125] : Right Hand 21 landmarks (x, y, z) = 63
/// - [126..185]: Upper Pose 20 keypoints (x, y, z) = 60
/// - [186..219]: Kinetic motion deltas of first 17 (x,y) points = 34
/// - [220]     : Kinetic motion speed magnitude = 1
/// - [221..255]: Geometric distance features (fingertip-to-thumb, wrists, shoulders) = 35
/// Total = 256 features.
class KArslFeatureAdapter {
  static const int requiredFeatureDim = 256;

  List<double>? _prevTrackedXY;

  void reset() {
    _prevTrackedXY = null;
  }

  /// Converts an incoming frame of coordinates into a 256-feature vector.
  /// If [frame] is already 256 features, it returns it directly.
  List<double> adaptFrame(
    List<double> frame, {
    bool isRightHand = true,
  }) {
    if (frame.length == requiredFeatureDim) {
      return List<double>.from(frame);
    }

    final List<double> vec256 = List<double>.filled(requiredFeatureDim, 0.0);

    if (frame.length >= 63) {
      // 1. Assign hand landmarks (63 values) to either right hand or left hand channel
      final int handOffset = isRightHand ? 63 : 0;

      for (int i = 0; i < 63; i++) {
        vec256[handOffset + i] = frame[i];
      }

      // 2. Track motion of first 17 (x,y) points (indices 0..33 of base vector)
      // curr_xy has length 34
      final List<double> currXY = List<double>.filled(34, 0.0);
      for (int i = 0; i < 17; i++) {
        currXY[i * 2] = vec256[handOffset + i * 3];
        currXY[i * 2 + 1] = vec256[handOffset + i * 3 + 1];
      }

      double motionSpeed = 0.0;
      if (_prevTrackedXY != null && _prevTrackedXY!.length == 34) {
        double sqSum = 0.0;
        for (int i = 0; i < 34; i++) {
          final double delta = currXY[i] - _prevTrackedXY![i];
          vec256[186 + i] = delta;
          sqSum += delta * delta;
        }
        motionSpeed = sqrt(sqSum);
      }
      _prevTrackedXY = currXY;
      vec256[220] = motionSpeed;

      // 3. Geometric features (indices 221..255)
      // Fingertip-to-thumb distances: thumb (point 4), fingertips: 8, 12, 16, 20
      final double thumbX = frame[4 * 3];
      final double thumbY = frame[4 * 3 + 1];
      const fingertips = [8, 12, 16, 20];

      // Offset for right/left hand geometric features
      final int geoOffset = 221 + (isRightHand ? 4 : 0);
      for (int i = 0; i < fingertips.length; i++) {
        final int tip = fingertips[i];
        final double tipX = frame[tip * 3];
        final double tipY = frame[tip * 3 + 1];
        final double dist = sqrt(pow(tipX - thumbX, 2) + pow(tipY - thumbY, 2));
        if (geoOffset + i < requiredFeatureDim) {
          vec256[geoOffset + i] = dist;
        }
      }
    }

    return vec256;
  }
}
