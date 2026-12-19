import 'dart:math' as math;

/// مستخرج ومطبّع ميزات لغة الإشارة العربية (225 ميزة لكل إطار).
///
/// يطابق تماماً ترتيب وتطبيع `extract_frame_features` في
/// `ml_pipeline/extractor.py`:
/// - الجسم (`pose`): 33 نقطة × 3 إحداثيات `(x, y, z)` = `99` قيمة.
///   - النقطة المرجعية: الأنف (فهرس `0`).
///   - المقياس: المسافة الإقليدية بين الكتف الأيسر (`11`) والكتف الأيمن (`12`).
/// - اليد اليسرى (`leftHand`): 21 نقطة × 3 = `63` قيمة.
///   - النقطة المرجعية: الرسغ (فهرس `0`).
///   - المقياس: أقصى مسافة إقليدية من الرسغ إلى أي نقطة أخرى في اليد.
/// - اليد اليمنى (`rightHand`): 21 نقطة × 3 = `63` قيمة.
///   - نفس تطبيع اليد اليسرى.
///
/// عند غياب أي مجموعة (أو إذا كانت غير مكتملة)، تُعبّأ قيمها بأصفار `0.0`
/// بأمان دون إسقاط الإطار.
class LandmarkFeatureExtractor {
  const LandmarkFeatureExtractor();

  static const int poseLandmarkCount = 33;
  static const int handLandmarkCount = 21;
  static const int coordsPerLandmark = 3;

  static const int poseFeatureCount = poseLandmarkCount * coordsPerLandmark; // 99
  static const int handFeatureCount = handLandmarkCount * coordsPerLandmark; // 63
  static const int totalFeatureCount = poseFeatureCount + handFeatureCount * 2; // 225

  static const double _epsilon = 1e-6;

  /// يستخرج متجه ميزات مسطحاً بطول `225` قيمة `[pose(99), leftHand(63), rightHand(63)]`.
  List<double> extract({
    List<double>? poseLandmarks,
    List<double>? leftHandLandmarks,
    List<double>? rightHandLandmarks,
  }) {
    final poseNorm = _normalizeGroup(
      raw: poseLandmarks,
      expectedLength: poseFeatureCount,
      anchorIdx: 0,
      scaleMode: _ScaleMode.pose,
    );
    final leftNorm = _normalizeGroup(
      raw: leftHandLandmarks,
      expectedLength: handFeatureCount,
      anchorIdx: 0,
      scaleMode: _ScaleMode.hand,
    );
    final rightNorm = _normalizeGroup(
      raw: rightHandLandmarks,
      expectedLength: handFeatureCount,
      anchorIdx: 0,
      scaleMode: _ScaleMode.hand,
    );

    final out = List<double>.filled(totalFeatureCount, 0.0, growable: false);
    var offset = 0;
    for (final v in poseNorm) {
      out[offset++] = v;
    }
    for (final v in leftNorm) {
      out[offset++] = v;
    }
    for (final v in rightNorm) {
      out[offset++] = v;
    }
    return out;
  }

  /// يحوّل نتيجة قناة `mediapipe_hand` (`[leftPoints, rightPoints]`) إلى متجه `225`.
  ///
  /// في حال عدم توفر نقاط الجسم من القناة الأصلية، يُملأ جزء `pose` (99 قيمة)
  /// بأصفار `0.0` بأمان.
  List<double> extractFromMethodChannelResult(
    List<dynamic>? handsResult, {
    List<double>? poseLandmarks,
  }) {
    List<double>? leftHand;
    List<double>? rightHand;

    if (handsResult != null) {
      if (handsResult.isNotEmpty) {
        leftHand = _toDoubleList(handsResult[0]);
      }
      if (handsResult.length > 1) {
        rightHand = _toDoubleList(handsResult[1]);
      }
    }

    return extract(
      poseLandmarks: poseLandmarks,
      leftHandLandmarks: leftHand,
      rightHandLandmarks: rightHand,
    );
  }

  /// يحوّل نتيجة قناة `detectPoseAndHands` (`{pose, leftHand, rightHand}`) إلى متجه `225`.
  ///
  /// يطبّع نقاط الجسم الفعلية (33×3) حول الأنف (`0`) وبمسافة الكتفين (`11–12`)،
  /// ونقاط اليدين (21×3 لكل يد) حول الرسغ (`0`)، ويعبّئ أي مجموعة غائبة أو غير صالحة بأصفار `0.0`.
  List<double> extractFromHolisticMap(Map<dynamic, dynamic>? payload) {
    if (payload == null) {
      return extract();
    }
    return extract(
      poseLandmarks: _toDoubleList(payload['pose']),
      leftHandLandmarks: _toDoubleList(payload['leftHand']),
      rightHandLandmarks: _toDoubleList(payload['rightHand']),
    );
  }

  List<double>? _toDoubleList(Object? raw) {
    if (raw is! List || raw.isEmpty) {
      return null;
    }
    final result = List<double>.filled(raw.length, 0.0, growable: false);
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is num && item.isFinite) {
        result[i] = item.toDouble();
      } else {
        result[i] = 0.0;
      }
    }
    return result;
  }

  List<double> _normalizeGroup({
    required List<double>? raw,
    required int expectedLength,
    required int anchorIdx,
    required _ScaleMode scaleMode,
  }) {
    if (raw == null || raw.length != expectedLength) {
      return List<double>.filled(expectedLength, 0.0, growable: false);
    }

    // التحقق من أن المجموعة ليست أصفاراً بالكامل (لم يتم رصدها)
    var allZero = true;
    for (var i = 0; i < expectedLength; i++) {
      final v = raw[i];
      if (!v.isFinite) {
        return List<double>.filled(expectedLength, 0.0, growable: false);
      }
      if (v.abs() > _epsilon) {
        allZero = false;
      }
    }
    if (allZero) {
      return List<double>.filled(expectedLength, 0.0, growable: false);
    }

    final pointCount = expectedLength ~/ coordsPerLandmark;
    final anchorOffset = anchorIdx * coordsPerLandmark;
    final ax = raw[anchorOffset];
    final ay = raw[anchorOffset + 1];
    final az = raw[anchorOffset + 2];

    // 1) الإزاحة النسبية للنقطة المرجعية
    final centered = List<double>.filled(expectedLength, 0.0, growable: false);
    for (var i = 0; i < pointCount; i++) {
      final base = i * coordsPerLandmark;
      centered[base] = raw[base] - ax;
      centered[base + 1] = raw[base + 1] - ay;
      centered[base + 2] = raw[base + 2] - az;
    }

    // 2) تطبيع المقياس
    var scale = 1.0;
    if (scaleMode == _ScaleMode.hand) {
      var maxDist = 0.0;
      for (var i = 0; i < pointCount; i++) {
        final base = i * coordsPerLandmark;
        final dx = centered[base];
        final dy = centered[base + 1];
        final dz = centered[base + 2];
        final dist = math.sqrt(dx * dx + dy * dy + dz * dz);
        if (dist > maxDist) {
          maxDist = dist;
        }
      }
      if (maxDist > _epsilon) {
        scale = maxDist;
      }
    } else if (scaleMode == _ScaleMode.pose && pointCount > 12) {
      // المسافة بين الكتف الأيسر (11) والكتف الأيمن (12)
      final p11 = 11 * coordsPerLandmark;
      final p12 = 12 * coordsPerLandmark;
      final dx = raw[p11] - raw[p12];
      final dy = raw[p11 + 1] - raw[p12 + 1];
      final dz = raw[p11 + 2] - raw[p12 + 2];
      final shoulderDist = math.sqrt(dx * dx + dy * dy + dz * dz);
      if (shoulderDist > _epsilon) {
        scale = shoulderDist;
      }
    }

    final normalized = List<double>.filled(expectedLength, 0.0, growable: false);
    for (var i = 0; i < expectedLength; i++) {
      normalized[i] = centered[i] / scale;
    }
    return normalized;
  }
}

enum _ScaleMode { hand, pose }
