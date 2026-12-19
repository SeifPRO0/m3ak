import 'package:flutter_test/flutter_test.dart';
import 'package:m3ak/services/sign_sequence_buffer.dart';

void main() {
  group('SignSequenceBuffer', () {
    List<double> makeFrame(double value, {int length = 225}) =>
        List<double>.filled(length, value);

    test('يمتلئ بعد تمرير 48 إطاراً بالضبط ويعيد التسلسل بالترتيب', () {
      final buffer = SignSequenceBuffer(sequenceLength: 48, numFeatures: 225, stride: 4);

      expect(buffer.isFull, isFalse);
      expect(buffer.length, 0);
      expect(() => buffer.toSequence(), throwsStateError);

      for (var i = 0; i < 47; i++) {
        final shouldPredict = buffer.addFrame(makeFrame(i.toDouble()));
        expect(shouldPredict, isFalse);
        expect(buffer.isFull, isFalse);
      }

      final triggerOn48 = buffer.addFrame(makeFrame(47.0));
      expect(triggerOn48, isTrue);
      expect(buffer.isFull, isTrue);
      expect(buffer.length, 48);

      final seq = buffer.toSequence();
      expect(seq.length, 48);
      expect(seq.first.length, 225);
      expect(seq.first.first, 0.0);
      expect(seq.last.first, 47.0);
    });

    test('يحافظ على نافذة منزلقة لآخر 48 إطاراً ويطبّق stride بشكل صحيح', () {
      final buffer = SignSequenceBuffer(sequenceLength: 48, numFeatures: 225, stride: 4);
      final triggers = <int>[];

      for (var frameNum = 1; frameNum <= 60; frameNum++) {
        if (buffer.addFrame(makeFrame(frameNum.toDouble()))) {
          triggers.add(frameNum);
        }
      }

      // يُفعَّل عند الإطار 48 ثم كل 4 إطارات (52، 56، 60)
      expect(triggers, [48, 52, 56, 60]);

      final seq = buffer.toSequence();
      expect(seq.length, 48);
      expect(seq.first.first, 13.0);
      expect(seq.last.first, 60.0);
    });

    test('reset() يفرغ النافذة ويعيد ضبط عدّاد stride', () {
      final buffer = SignSequenceBuffer(sequenceLength: 48, numFeatures: 225, stride: 4);

      for (var i = 0; i < 50; i++) {
        buffer.addFrame(makeFrame(i.toDouble()));
      }
      expect(buffer.isFull, isTrue);

      buffer.reset();
      expect(buffer.isFull, isFalse);
      expect(buffer.length, 0);
      expect(buffer.progress, 0.0);
      expect(() => buffer.toSequence(), throwsStateError);

      for (var i = 0; i < 47; i++) {
        expect(buffer.addFrame(makeFrame(i.toDouble())), isFalse);
      }
      expect(buffer.addFrame(makeFrame(47.0)), isTrue);
    });

    test('يرمي ArgumentError عند تمرير إطار بطول غير 225', () {
      final buffer = SignSequenceBuffer(sequenceLength: 48, numFeatures: 225, stride: 4);
      expect(() => buffer.addFrame(makeFrame(1.0, length: 100)), throwsArgumentError);
    });

    test('يحفظ نسخة مستقلة من الإطار لمنع التعديل الخارجي', () {
      final buffer = SignSequenceBuffer(sequenceLength: 2, numFeatures: 3, stride: 1);
      final frame = [1.0, 2.0, 3.0];
      buffer.addFrame(frame);
      frame[0] = 999.0;
      buffer.addFrame([4.0, 5.0, 6.0]);

      final seq = buffer.toSequence();
      expect(seq[0], [1.0, 2.0, 3.0]);
      expect(seq[1], [4.0, 5.0, 6.0]);
    });
  });
}
