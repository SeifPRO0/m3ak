import 'package:flutter_test/flutter_test.dart';
import 'package:m3ak/services/landmark_feature_extractor.dart';

void main() {
  group('LandmarkFeatureExtractor', () {
    const extractor = LandmarkFeatureExtractor();

    test('يرجع 225 صفراً عند غياب الجسم واليدين', () {
      final features = extractor.extract();
      expect(features.length, 225);
      expect(features.every((v) => v == 0.0), isTrue);
    });

    test('يطبع اليد حول الرسغ (0) ويقسم على أقصى مسافة إقليدية', () {
      final leftHand = List<double>.filled(63, 0.0);
      // الرسغ عند (1, 2, 0)
      leftHand[0] = 1.0;
      leftHand[1] = 2.0;
      leftHand[2] = 0.0;
      // نقطة ثانية عند (1, 4, 0) -> إزاحة (0, 2, 0) وأقصى مسافة = 2
      leftHand[3] = 1.0;
      leftHand[4] = 4.0;
      leftHand[5] = 0.0;
      // بقية النقاط نضعها نفس الرسغ حتى لا تزيد أقصى مسافة
      for (var i = 2; i < 21; i++) {
        leftHand[i * 3] = 1.0;
        leftHand[i * 3 + 1] = 2.0;
        leftHand[i * 3 + 2] = 0.0;
      }

      final features = extractor.extract(leftHandLandmarks: leftHand);
      expect(features.length, 225);

      // جزء الجسم (0..98) كله أصفار
      expect(features.sublist(0, 99).every((v) => v == 0.0), isTrue);
      // الرسغ بعد التطبيع (99..101) = (0, 0, 0)
      expect(features[99], closeTo(0.0, 1e-6));
      expect(features[100], closeTo(0.0, 1e-6));
      expect(features[101], closeTo(0.0, 1e-6));
      // النقطة الثانية (102..104) = (0, 1, 0)
      expect(features[102], closeTo(0.0, 1e-6));
      expect(features[103], closeTo(1.0, 1e-6));
      expect(features[104], closeTo(0.0, 1e-6));
      // جزء اليد اليمنى (162..224) كله أصفار
      expect(features.sublist(162, 225).every((v) => v == 0.0), isTrue);
    });

    test('يطبع الجسم حول الأنف (0) ويقسم على المسافة بين الكتفين (11 و12)', () {
      final pose = List<double>.filled(99, 0.0);
      // الأنف عند (0.5, 0.5, 0.0)
      pose[0] = 0.5;
      pose[1] = 0.5;
      pose[2] = 0.0;
      // الكتف الأيسر (11) عند (0.0, 0.5, 0.0)
      pose[11 * 3] = 0.0;
      pose[11 * 3 + 1] = 0.5;
      pose[11 * 3 + 2] = 0.0;
      // الكتف الأيمن (12) عند (1.0, 0.5, 0.0) -> مسافة الكتفين = 1.0
      pose[12 * 3] = 1.0;
      pose[12 * 3 + 1] = 0.5;
      pose[12 * 3 + 2] = 0.0;

      final features = extractor.extract(poseLandmarks: pose);
      expect(features[0], closeTo(0.0, 1e-6));
      expect(features[11 * 3], closeTo(-0.5, 1e-6));
      expect(features[12 * 3], closeTo(0.5, 1e-6));
    });

    test('يتعامل بأمان مع نتيجة قناة mediapipe_hand الفارغة أو الناقصة', () {
      final featuresNull = extractor.extractFromMethodChannelResult(null);
      expect(featuresNull.length, 225);
      expect(featuresNull.every((v) => v == 0.0), isTrue);

      final featuresShort = extractor.extractFromMethodChannelResult([
        [1.0, 2.0], // طول غير مكتمل -> يُعبأ بأصفار
        <double>[],
      ]);
      expect(featuresShort.length, 225);
      expect(featuresShort.every((v) => v == 0.0), isTrue);
    });

    test('يستهلك نقاط pose وleftHand وrightHand من خريطة detectPoseAndHands', () {
      final pose = List<double>.filled(99, 0.0);
      pose[0] = 0.5; // الأنف
      pose[1] = 0.5;
      pose[11 * 3] = 0.0; // الكتف الأيسر
      pose[11 * 3 + 1] = 0.5;
      pose[12 * 3] = 1.0; // الكتف الأيمن -> المسافة = 1.0
      pose[12 * 3 + 1] = 0.5;

      final rightHand = List<double>.filled(63, 0.0);
      rightHand[0] = 2.0;
      rightHand[3] = 4.0; // إزاحة +2 وأقصى مسافة = 2 -> تصبح +1.0
      for (var i = 2; i < 21; i++) {
        rightHand[i * 3] = 2.0;
      }

      final features = extractor.extractFromHolisticMap({
        'pose': pose,
        'leftHand': <double>[],
        'rightHand': rightHand,
      });

      expect(features.length, 225);
      expect(features[0], closeTo(0.0, 1e-6));
      expect(features[11 * 3], closeTo(-0.5, 1e-6));
      expect(features[12 * 3], closeTo(0.5, 1e-6));
      expect(features.sublist(99, 162).every((v) => v == 0.0), isTrue);
      expect(features[162 + 3], closeTo(1.0, 1e-6));
    });
  });
}
