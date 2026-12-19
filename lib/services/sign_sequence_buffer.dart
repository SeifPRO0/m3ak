import 'dart:collection';

/// مدير نافذة الإطارات المنزلقة (Sliding Window) لتجميع ميزات لغة الإشارة.
///
/// يحتفظ بآخر [sequenceLength] إطاراً (افتراضياً `48`) بحيث يحتوي كل إطار
/// على [numFeatures] قيمة `double` (افتراضياً `225`)، مع دعم [stride] لتقليل
/// عدد مرات تشغيل الاستدلال.
class SignSequenceBuffer {
  SignSequenceBuffer({
    this.sequenceLength = 48,
    this.numFeatures = 225,
    this.stride = 4,
  })  : assert(sequenceLength > 0, 'sequenceLength must be > 0'),
        assert(numFeatures > 0, 'numFeatures must be > 0'),
        assert(stride > 0, 'stride must be > 0') {
    if (sequenceLength <= 0) {
      throw ArgumentError.value(sequenceLength, 'sequenceLength', 'يجب أن يكون أكبر من 0.');
    }
    if (numFeatures <= 0) {
      throw ArgumentError.value(numFeatures, 'numFeatures', 'يجب أن يكون أكبر من 0.');
    }
    if (stride <= 0) {
      throw ArgumentError.value(stride, 'stride', 'يجب أن يكون أكبر من 0.');
    }
  }

  /// عدد الإطارات المطلوب في النافذة (مثلاً `48`).
  final int sequenceLength;

  /// عدد الميزات في كل إطار (مثلاً `225`).
  final int numFeatures;

  /// عدد الإطارات بين كل استدلال وآخر بعد امتلاء النافذة.
  final int stride;

  final Queue<List<double>> _frames = Queue<List<double>>();
  int _framesSinceLastTrigger = 0;
  bool _hasTriggeredOnce = false;

  /// عدد الإطارات المخزنة حالياً.
  int get length => _frames.length;

  /// هل اكتملت النافذة بعدد [sequenceLength] إطاراً؟
  bool get isFull => _frames.length == sequenceLength;

  /// نسبة امتلاء النافذة بين `0.0` و `1.0`.
  double get progress => _frames.length / sequenceLength;

  /// يضيف إطاراً جديداً بعد التحقق من طوله (`numFeatures`).
  ///
  /// يُرجع `true` إذا كانت النافذة ممتلئة وحان وقت تشغيل الاستدلال وفق [stride].
  bool addFrame(List<double> features) {
    if (features.length != numFeatures) {
      throw ArgumentError(
        'طول الإطار غير مطابق: المستلم ${features.length} والمتوقع $numFeatures.',
      );
    }

    final frameCopy = List<double>.from(features, growable: false);
    if (_frames.length == sequenceLength) {
      _frames.removeFirst();
    }
    _frames.addLast(frameCopy);

    if (!isFull) {
      return false;
    }

    if (!_hasTriggeredOnce) {
      _hasTriggeredOnce = true;
      _framesSinceLastTrigger = 0;
      return true;
    }

    _framesSinceLastTrigger++;
    if (_framesSinceLastTrigger >= stride) {
      _framesSinceLastTrigger = 0;
      return true;
    }
    return false;
  }

  /// يُرجع نسخة مرتبة من إطارات النافذة الحالية جاهزة للتمرير إلى
  /// `SignLanguageClassifier.predict(...)`.
  ///
  /// يرمي [StateError] إذا لم تكتمل النافذة بعد.
  List<List<double>> toSequence() {
    if (!isFull) {
      throw StateError(
        'النافذة غير مكتملة: تحتوي على ${_frames.length} من أصل $sequenceLength إطاراً.',
      );
    }
    return _frames.toList(growable: false);
  }

  /// يمسح جميع الإطارات ويعيد ضبط عدّاد الـ [stride].
  void reset() {
    _frames.clear();
    _framesSinceLastTrigger = 0;
    _hasTriggeredOnce = false;
  }
}
