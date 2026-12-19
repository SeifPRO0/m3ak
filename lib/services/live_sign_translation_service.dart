import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'landmark_feature_extractor.dart';
import 'sign_prediction_controller.dart';

/// خدمة ربط أوفلاين تستقبل إطارات الكاميرا، تستخرج متجه الـ `225` ميزة عبر
/// [LandmarkFeatureExtractor] باستخدام قناة `mediapipe_hand` المحلية، وتمرّر
/// المتجه إلى [SignPredictionController].
class LiveSignTranslationService extends ChangeNotifier {
  LiveSignTranslationService({
    SignPredictionController? controller,
    LandmarkFeatureExtractor? extractor,
    MethodChannel? handChannel,
  })  : controller = controller ?? SignPredictionController(),
        _extractor = extractor ?? const LandmarkFeatureExtractor(),
        _handChannel = handChannel ?? const MethodChannel('mediapipe_hand') {
    this.controller.addListener(_forwardControllerChange);
  }

  final SignPredictionController controller;
  final LandmarkFeatureExtractor _extractor;
  final MethodChannel _handChannel;

  bool _isProcessingFrame = false;
  bool _isDisposed = false;
  String _channelStatus = 'غير مهيأ';
  String _poseChannelStatus = 'غير مهيأ';
  String? _statusMessage;

  bool get isReady => controller.isInitialized;
  String get channelStatus => _channelStatus;
  String get poseChannelStatus => _poseChannelStatus;
  String? get statusMessage => _statusMessage;
  bool get isProcessingFrame => _isProcessingFrame;

  /// يهيّئ مصنّف ONNX المحلي ويتحقق من جاهزية قناتي اليدين والجسم (`PoseLandmarker`).
  Future<void> initialize() async {
    _statusMessage = 'جاري تهيئة النموذج الأوفلاين...';
    _safeNotify();

    try {
      await controller.initialize();
      try {
        final status = await _handChannel.invokeMethod<String>('checkStatus');
        _channelStatus = status ?? 'غير معروف';
      } catch (_) {
        _channelStatus = 'غير متاح على هذه المنصة';
      }
      try {
        final poseStatus = await _handChannel.invokeMethod<String>('checkPoseStatus');
        _poseChannelStatus = poseStatus ?? 'غير معروف';
      } catch (_) {
        _poseChannelStatus = 'غير متاح على هذه المنصة';
      }
      _statusMessage = 'النظام جاهز للعمل أوفلاين';
    } catch (e) {
      _statusMessage = 'فشلت التهيئة: $e';
      rethrow;
    } finally {
      _safeNotify();
    }
  }

  /// يعالج إطار كاميرا واحد (`CameraImage`) دون تداخل الإطارات المتزامنة.
  Future<void> processCameraImage(
    CameraImage image, {
    required bool isFrontCamera,
  }) async {
    if (_isDisposed || !controller.isInitialized || _isProcessingFrame) {
      return;
    }

    _isProcessingFrame = true;
    try {
      final planes = image.planes.map((p) => p.bytes).toList(growable: false);
      final args = <String, dynamic>{
        'planes': planes,
        'width': image.width,
        'height': image.height,
        'isFrontCamera': isFrontCamera,
      };

      List<double> features225;
      try {
        final holisticPayload = await _handChannel.invokeMethod<Map<dynamic, dynamic>>(
          'detectPoseAndHands',
          args,
        );
        features225 = _extractor.extractFromHolisticMap(holisticPayload);
      } on MissingPluginException {
        final rawHands = await _handChannel.invokeMethod<List<dynamic>>(
          'detectHand',
          args,
        );
        features225 = _extractor.extractFromMethodChannelResult(rawHands);
      }

      await controller.processFrame(features225);
    } on PlatformException catch (e) {
      _statusMessage = 'خطأ في معالجة الإطار: ${e.message ?? e.code}';
      _safeNotify();
    } catch (_) {
      // تمرير إطار صفري آمن بدلاً من إيقاف البث
      final emptyFeatures = _extractor.extract();
      await controller.processFrame(emptyFeatures);
    } finally {
      _isProcessingFrame = false;
    }
  }

  /// يمرّر معالم جاهزة مباشرةً (مفيد للاختبار أو عند ربط مزوّد معالم خارجي).
  Future<void> processRawLandmarks({
    List<double>? poseLandmarks,
    List<double>? leftHandLandmarks,
    List<double>? rightHandLandmarks,
  }) async {
    if (_isDisposed || !controller.isInitialized) {
      return;
    }
    final features225 = _extractor.extract(
      poseLandmarks: poseLandmarks,
      leftHandLandmarks: leftHandLandmarks,
      rightHandLandmarks: rightHandLandmarks,
    );
    await controller.processFrame(features225);
  }

  void reset() {
    controller.reset();
    _statusMessage = 'تمت إعادة ضبط نافذة الإطارات';
    _safeNotify();
  }

  void _forwardControllerChange() {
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
    controller.removeListener(_forwardControllerChange);
    controller.dispose();
    super.dispose();
  }
}
