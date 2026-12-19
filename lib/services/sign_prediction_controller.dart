import 'package:flutter/foundation.dart';

import 'sign_language_classifier.dart';
import 'sign_sequence_buffer.dart';

/// منسق التنبؤ الأوفلاين الذي يربط بين [SignSequenceBuffer] و[SignLanguageClassifier].
///
/// يمنع تداخل الاستدعاءات المتزامنة عبر `_isPredicting`، ويطبّق عتبة الثقة
/// [confidenceThreshold]، ويُبلغ واجهة المستخدم بالتحديثات عبر [ChangeNotifier].
class SignPredictionController extends ChangeNotifier {
  SignPredictionController({
    SignLanguageClassifier? classifier,
    SignSequenceBuffer? buffer,
    this.confidenceThreshold = 0.55,
    this.topK = 3,
  })  : _classifier = classifier ?? SignLanguageClassifier(),
        _buffer = buffer ?? SignSequenceBuffer();

  final SignLanguageClassifier _classifier;
  final SignSequenceBuffer _buffer;

  /// الحد الأدنى للاحتمال لقبول التوقع وعرضه ككلمة عربية مؤكدة.
  final double confidenceThreshold;

  /// عدد أعلى التوقعات المطلوبة في كل عملية استدلال.
  final int topK;

  bool _isPredicting = false;
  bool _isDisposed = false;
  SignPredictionResult? _lastResult;
  SignPredictionResult? _acceptedResult;
  Object? _lastError;

  bool get isInitialized => _classifier.isInitialized;
  bool get isPredicting => _isPredicting;
  bool get isFull => _buffer.isFull;
  int get bufferedFrames => _buffer.length;
  int get sequenceLength => _buffer.sequenceLength;
  double get warmupProgress => _buffer.progress;

  /// آخر نتيجة خام من النموذج (حتى لو كانت أقل من عتبة الثقة).
  SignPredictionResult? get lastResult => _lastResult;

  /// آخر نتيجة مقبولة حققت `confidence >= confidenceThreshold`.
  SignPredictionResult? get acceptedResult => _acceptedResult;

  /// آخر كلمة عربية مقبولة، أو `null` إذا لم يتحقق شرط الثقة بعد.
  String? get acceptedLabel => _acceptedResult?.label;

  /// نسبة الثقة لآخر نتيجة مقبولة (`0.0` إن لم توجد).
  double get acceptedConfidence => _acceptedResult?.confidence ?? 0.0;

  /// قائمة أعلى التوقعات من آخر نتيجة مقبولة (أو آخر نتيجة خام إن لم تُقبل بعد).
  List<SignPredictionCandidate> get topPredictions =>
      _acceptedResult?.topK ?? _lastResult?.topK ?? const <SignPredictionCandidate>[];

  Object? get lastError => _lastError;

  /// تهيئة المصنّف الأوفلاين بأمان.
  Future<void> initialize({bool forceReload = false}) async {
    _lastError = null;
    try {
      await _classifier.initialize(forceReload: forceReload);
      _safeNotify();
    } catch (e) {
      _lastError = e;
      _safeNotify();
      rethrow;
    }
  }

  /// يضيف إطاراً جديداً إلى النافذة ويشغّل التنبؤ عند تحقق شرط [SignSequenceBuffer.stride].
  ///
  /// يتجاهل تشغيل الاستدلال إذا كان هناك استدلال قيد التنفيذ بالفعل.
  Future<SignPredictionResult?> processFrame(List<double> features) async {
    if (_isDisposed) {
      return null;
    }

    final shouldPredict = _buffer.addFrame(features);
    if (!shouldPredict) {
      _safeNotify();
      return null;
    }

    if (!_classifier.isInitialized || _isPredicting) {
      return null;
    }

    _isPredicting = true;
    _lastError = null;
    _safeNotify();

    try {
      final sequence = _buffer.toSequence();
      final result = await _classifier.predict(sequence, topK: topK);
      if (_isDisposed) {
        return null;
      }

      _lastResult = result;
      if (result.confidence >= confidenceThreshold) {
        _acceptedResult = result;
      }
      return result;
    } catch (e) {
      _lastError = e;
      return null;
    } finally {
      _isPredicting = false;
      _safeNotify();
    }
  }

  /// يعيد تصفير نافذة الإطارات والنتائج الحالية.
  void reset() {
    _buffer.reset();
    _lastResult = null;
    _acceptedResult = null;
    _lastError = null;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _classifier.dispose();
    super.dispose();
  }
}
