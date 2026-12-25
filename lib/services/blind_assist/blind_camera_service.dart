import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import 'blind_scene_analyzer.dart';
import 'blind_vision_service.dart';

/// حالة كاميرا المكفوفين لتمكين الواجهة وTalkBack من قراءتها بوضوح.
enum BlindCameraState {
  idle,
  initializing,
  ready,
  analyzing,
  error,
}

/// خدمة إدارة الكاميرا وفحص جودة الإطار وتشغيل OCR ووصف المشهد لميزة كاميرا المكفوفين.
class BlindCameraService {
  BlindCameraService({
    BlindSceneAnalyzer? analyzer,
    LocalFrameQualityEvaluator? qualityEvaluator,
    BlindVisionService? visionService,
  })  : analyzer = analyzer ?? const OfflinePlaceholderSceneAnalyzer(),
        qualityEvaluator = qualityEvaluator ?? const LocalFrameQualityEvaluator(),
        visionService = visionService ?? BlindVisionService();

  final BlindSceneAnalyzer analyzer;
  final LocalFrameQualityEvaluator qualityEvaluator;
  final BlindVisionService visionService;

  CameraController? _controller;
  Uint8List? _latestLumaPlane;
  int _latestWidth = 0;
  int _latestHeight = 0;
  bool _isStreamActive = false;
  bool _flashEnabled = false;
  String? _lastError;

  CameraController? get controller => _controller;
  bool get isReady => _controller != null && _controller!.value.isInitialized;
  bool get isFlashEnabled => _flashEnabled;
  String? get lastError => _lastError;

  /// تهيئة الكاميرا الخلفية مع التعامل الآمن مع الأذونات أو غياب الكاميرا.
  Future<bool> initialize() async {
    _lastError = null;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _lastError = 'لا توجد كاميرا متاحة على هذا الجهاز.';
        return false;
      }

      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await controller.initialize();
      _controller = controller;
      await _startQualityStream(controller);
      return true;
    } on CameraException catch (e) {
      _lastError = _mapCameraError(e.code);
      if (kDebugMode) {
        debugPrint('BlindCameraService camera error (${e.code}): ${e.description}');
      }
      return false;
    } catch (e) {
      _lastError = 'تعذّر تشغيل الكاميرا حالياً. يرجى المحاولة مرة أخرى.';
      if (kDebugMode) {
        debugPrint('BlindCameraService init error: $e');
      }
      return false;
    }
  }

  Future<void> _startQualityStream(CameraController controller) async {
    if (_isStreamActive) return;
    try {
      await controller.startImageStream((CameraImage image) {
        if (image.planes.isNotEmpty) {
          _latestLumaPlane = image.planes.first.bytes;
          _latestWidth = image.width;
          _latestHeight = image.height;
        }
      });
      _isStreamActive = true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('BlindCameraService stream start skipped: $e');
      }
    }
  }

  Future<void> _stopQualityStream() async {
    final controller = _controller;
    if (controller == null || !_isStreamActive) return;
    try {
      await controller.stopImageStream();
    } catch (_) {
      // Ignore stop stream errors during capture/dispose.
    } finally {
      _isStreamActive = false;
    }
  }

  /// التقاط صورة ثابتة من الكاميرا وتشغيل الوضع المختار (OCR أو وصف المشهد).
  Future<BlindVisionResult> captureAndProcess(BlindVisionMode mode) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return BlindVisionResult(
        success: false,
        mode: mode,
        text: 'الكاميرا غير جاهزة بعد. يرجى الانتظار أو إعادة المحاولة.',
        isOffline: true,
        errorMessage: 'CAMERA_NOT_READY',
      );
    }

    final quality = qualityEvaluator.evaluateLumaBytes(_latestLumaPlane);
    if (quality.status == FrameQualityStatus.tooDark ||
        quality.status == FrameQualityStatus.overExposed) {
      return BlindVisionResult(
        success: false,
        mode: mode,
        text: quality.warningMessage ??
            'الإضاءة غير مناسبة. عدّل زاوية الكاميرا أو الفلاش وأعد المحاولة.',
        isOffline: true,
      );
    }

    XFile? photo;
    try {
      await _stopQualityStream();
      photo = await controller.takePicture();

      if (mode == BlindVisionMode.ocr) {
        return await visionService.readTextFromImage(photo.path);
      } else {
        return await visionService.describeSceneFromImage(photo.path);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('BlindCameraService captureAndProcess error: $e');
      }
      return BlindVisionResult(
        success: false,
        mode: mode,
        text: 'تعذّر التقاط الصورة أو تحليلها. يرجى المحاولة مرة أخرى.',
        isOffline: true,
        errorMessage: 'CAPTURE_ERROR',
      );
    } finally {
      if (photo != null) {
        try {
          final file = File(photo.path);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {
          // Ignore temporary file cleanup errors.
        }
      }
      if (_controller != null && _controller!.value.isInitialized) {
        await _startQualityStream(_controller!);
      }
    }
  }

  /// التقاط إطار حالي، تقييم جودته، ثم تمريره إلى [analyzer] للوصف المبدئي.
  Future<SceneAnalysisResult> captureAndAnalyze() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      const report = FrameQualityReport(
        status: FrameQualityStatus.unavailable,
        averageLuminance: 0,
        luminanceStdDev: 0,
        warningMessage: 'الكاميرا غير جاهزة بعد. يرجى الانتظار أو إعادة المحاولة.',
      );
      return SceneAnalysisResult(
        success: false,
        description: report.warningMessage!,
        quality: report,
        isOffline: analyzer.isOffline,
        timestamp: DateTime.now(),
        errorMessage: report.warningMessage,
      );
    }

    try {
      final quality = qualityEvaluator.evaluateLumaBytes(_latestLumaPlane);
      final frame = BlindCapturedFrame(
        quality: quality,
        lumaSample: _latestLumaPlane,
        width: _latestWidth,
        height: _latestHeight,
      );
      return await analyzer.analyzeFrame(frame);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('BlindCameraService capture error: $e');
      }
      const report = FrameQualityReport(
        status: FrameQualityStatus.unavailable,
        averageLuminance: 0,
        luminanceStdDev: 0,
        warningMessage: 'حدث خطأ أثناء تحليل الصورة. حاول مرة أخرى.',
      );
      return SceneAnalysisResult(
        success: false,
        description: report.warningMessage!,
        quality: report,
        isOffline: analyzer.isOffline,
        timestamp: DateTime.now(),
        errorMessage: report.warningMessage,
      );
    }
  }

  /// تشغيل أو إيقاف الفلاش (torch) للمساعدة في الإضاءة المنخفضة.
  Future<bool> toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return _flashEnabled;
    }
    try {
      final next = !_flashEnabled;
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      _flashEnabled = next;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('BlindCameraService flash error: $e');
      }
    }
    return _flashEnabled;
  }

  Future<void> dispose() async {
    await _stopQualityStream();
    final controller = _controller;
    _controller = null;
    try {
      await controller?.dispose();
    } catch (_) {
      // Ignore disposal errors safely.
    }
    await visionService.dispose();
  }

  String _mapCameraError(String code) {
    switch (code) {
      case 'CameraAccessDenied':
      case 'CameraAccessDeniedWithoutPrompt':
        return 'لم يتم منح إذن الكاميرا. يرجى تفعيل الإذن من إعدادات الهاتف.';
      case 'CameraAccessRestricted':
        return 'الوصول إلى الكاميرا مقيّد على هذا الجهاز.';
      default:
        return 'تعذّر فتح الكاميرا. تأكد من عدم استخدامها في تطبيق آخر.';
    }
  }
}
