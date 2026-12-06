import 'dart:math';

/// Utility to normalize 21 MediaPipe hand landmarks (63 values: x, y, z)
/// providing translation and scale invariance for dynamic sequence models.
class LandmarkNormalizer {
  /// Normalizes a single frame of 63 coordinates:
  /// 1. Centers relative to the wrist (landmark 0) -> Translation Invariance.
  /// 2. Scales by palm size (distance from wrist to middle MCP landmark 9) -> Scale Invariance.
  static List<double> normalizeFrame(List<double> landmarks) {
    if (landmarks.length < 63) return List<double>.from(landmarks);

    final normalized = List<double>.filled(63, 0.0);

    // Reference point: Wrist (point 0)
    final double wristX = landmarks[0];
    final double wristY = landmarks[1];
    final double wristZ = landmarks[2];

    // Reference scale: distance between wrist (0) and middle finger MCP (9)
    final double mcpX = landmarks[9 * 3];
    final double mcpY = landmarks[9 * 3 + 1];
    final double mcpZ = landmarks[9 * 3 + 2];

    final double rawScale = sqrt(
      pow(mcpX - wristX, 2) +
      pow(mcpY - wristY, 2) +
      pow(mcpZ - wristZ, 2),
    );

    // Avoid division by zero
    final double scale = rawScale > 0.01 ? rawScale : 1.0;

    for (int i = 0; i < 21; i++) {
      final int idx = i * 3;
      normalized[idx] = (landmarks[idx] - wristX) / scale;
      normalized[idx + 1] = (landmarks[idx + 1] - wristY) / scale;
      normalized[idx + 2] = (landmarks[idx + 2] - wristZ) / scale;
    }

    return normalized;
  }

  /// Calculates mean velocity / kinetic movement between two consecutive frames
  static double calculateMovementDelta(List<double> current, List<double> previous) {
    if (current.length < 63 || previous.length < 63) return 0.0;

    double totalDist = 0.0;
    for (int i = 0; i < 21; i++) {
      final int idx = i * 3;
      final double dx = current[idx] - previous[idx];
      final double dy = current[idx + 1] - previous[idx + 1];
      final double dz = current[idx + 2] - previous[idx + 2];
      totalDist += sqrt(dx * dx + dy * dy + dz * dz);
    }

    return totalDist / 21.0;
  }
}
