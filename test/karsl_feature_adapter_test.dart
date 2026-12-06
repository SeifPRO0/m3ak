import 'package:flutter_test/flutter_test.dart';
import 'package:m3ak/services/dynamic_signs/dynamic_gesture_service.dart';

void main() {
  group('DynamicGestureService.combineHands', () {
    test('produces correct 256‑dim vector with both hands present', () {
      final service = DynamicGestureService();

      // Frame 1: all zeros (initial state for motion deltas).
      final leftZero = List<double>.filled(63, 0.0);
      final rightZero = List<double>.filled(63, 0.0);
      service.combineHands(leftZero, rightZero); // priming previous frame

      // Frame 2: left = 1.0, right = 2.0 (motion occurs).
      final leftOne = List<double>.filled(63, 1.0);
      final rightTwo = List<double>.filled(63, 2.0);
      final combined = service.combineHands(leftOne, rightTwo);

      // Length must be 256.
      expect(combined.length, equals(256));

      // Hand slots at true scale: left (0‑62) = 1.0, right (63‑125) = 2.0.
      expect(combined.sublist(0, 63), everyElement(equals(1.0)));
      expect(combined.sublist(63, 126), everyElement(equals(2.0)));

      // Motion deltas: first delta (index 186) = left delta (1) + right delta (2) = 3.
      expect(combined[186], closeTo(3.0, 1e-9));

      // Speed (index 220) = sqrt(34) + 2*sqrt(34).
      final double sqrt34 = 5.830951894845301; // pre‑computed
      final double expectedSpeed = sqrt34 + 2 * sqrt34;
      expect(combined[220], closeTo(expectedSpeed, 1e-6));
    });

    test('zero‑pads missing right hand', () {
      final service = DynamicGestureService();
      final left = List<double>.filled(63, 1.0);
      final combined = service.combineHands(left, null);
      expect(combined.length, equals(256));
      // Left hand slots contain the adapted values (should be 1 after adaptation).
      expect(combined.sublist(0, 63), everyElement(equals(1.0)));
      // Right hand slots must be zero.
      expect(combined.sublist(63, 126), everyElement(equals(0.0)));
    });
  });
}
