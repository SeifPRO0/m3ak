import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/blind_assist/blind_camera_service.dart';
import '../services/blind_assist/blind_scene_analyzer.dart';
import '../services/blind_assist/blind_voice_service.dart';

/// شاشة مخصصة لكاميرا المكفوفين وضعاف البصر (Phase 1 MVP).
/// تعتمد ألواناً عالية التباين، أزراراً كبيرة، ودعماً صريحاً لـ TalkBack / Semantics.
class BlindCameraScreen extends StatefulWidget {
  const BlindCameraScreen({
    super.key,
    this.cameraService,
    this.voiceService,
    this.autoInitializeCamera = true,
  });

  final BlindCameraService? cameraService;
  final BlindVoiceService? voiceService;
  final bool autoInitializeCamera;

  @override
  State<BlindCameraScreen> createState() => _BlindCameraScreenState();
}

class _BlindCameraScreenState extends State<BlindCameraScreen> {
  // لوحة ألوان عالية التباين مخصصة للمكفوفين وضعاف البصر.
  static const Color _bgColor = Color(0xFF0B1626);
  static const Color _surfaceColor = Color(0xFF14243D);
  static const Color _accentYellow = Color(0xFFFFD600);
  static const Color _stopRed = Color(0xFFD32F2F);
  static const Color _infoBlue = Color(0xFF1E88E5);
  static const Color _textLight = Colors.white;
  static const Color _textMuted = Color(0xFFD6E2F5);

  late final BlindCameraService _cameraService;
  late final BlindVoiceService _voiceService;
  late final bool _ownsCameraService;
  late final bool _ownsVoiceService;

  BlindCameraState _state = BlindCameraState.idle;
  String _statusText = 'جاري تجهيز كاميرا المكفوفين...';
  String _lastDescriptionText =
      'اضغط على زر التقاط ووصف المشهد في الأسفل لسماع حالة الإضاءة ووصف الصورة.';
  bool _flashOn = false;

  @override
  void initState() {
    super.initState();
    _ownsCameraService = widget.cameraService == null;
    _ownsVoiceService = widget.voiceService == null;
    _cameraService = widget.cameraService ?? BlindCameraService();
    _voiceService = widget.voiceService ?? BlindVoiceService();
    _setup();
  }

  Future<void> _setup() async {
    await _voiceService.init();
    if (!widget.autoInitializeCamera) {
      if (mounted) {
        setState(() {
          _state = BlindCameraState.ready;
          _statusText = 'جاهز. اضغط التقاط ووصف المشهد.';
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _state = BlindCameraState.initializing;
        _statusText = 'جاري فتح الكاميرا الخلفية...';
      });
    }

    final ok = await _cameraService.initialize();
    if (!mounted) return;

    if (ok) {
      setState(() {
        _state = BlindCameraState.ready;
        _statusText = 'الكاميرا جاهزة للعمل دون اتصال.';
      });
      await _voiceService.announce(
        'شاشة كاميرا المكفوفين جاهزة. اضغط زر التقاط ووصف المشهد في أسفل الشاشة.',
      );
    } else {
      final errorMsg =
          _cameraService.lastError ?? 'تعذّر تشغيل الكاميرا. يرجى إعادة المحاولة.';
      setState(() {
        _state = BlindCameraState.error;
        _statusText = errorMsg;
        _lastDescriptionText = errorMsg;
      });
      await _voiceService.announce(errorMsg);
    }
  }

  Future<void> _handleCaptureAndDescribe() async {
    if (_state == BlindCameraState.analyzing) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _state = BlindCameraState.analyzing;
      _statusText = 'جاري التقاط الصورة وفحص الوضوح...';
    });

    await _voiceService.announce('جاري التقاط الصورة وتحليلها.');

    final SceneAnalysisResult result = await _cameraService.captureAndAnalyze();
    if (!mounted) return;

    setState(() {
      _state = _cameraService.isReady
          ? BlindCameraState.ready
          : BlindCameraState.error;
      _lastDescriptionText = result.description;
      _statusText = result.success
          ? 'اكتمل التحليل بنجاح (${result.isOffline ? 'يعمل دون اتصال' : 'متصل'}).'
          : 'تنبيه: يرجى تعديل الكاميرا أو الإضاءة.';
    });

    await _voiceService.speakDescription(result.description);
    if (mounted && result.success) {
      await _voiceService.announce('انتهى الوصف.');
    }
  }

  Future<void> _handleRepeatLast() async {
    HapticFeedback.selectionClick();
    await _voiceService.repeatLast();
  }

  Future<void> _handleStopSpeech() async {
    HapticFeedback.lightImpact();
    await _voiceService.stop();
  }

  Future<void> _handleToggleFlash() async {
    HapticFeedback.selectionClick();
    final enabled = await _cameraService.toggleFlash();
    if (!mounted) return;
    setState(() => _flashOn = enabled);
    await _voiceService.announce(
      enabled ? 'تم تشغيل الفلاش.' : 'تم إيقاف الفلاش.',
    );
  }

  @override
  void dispose() {
    _voiceService.stop();
    if (_ownsVoiceService) {
      _voiceService.dispose();
    }
    if (_ownsCameraService) {
      _cameraService.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _cameraService.controller;
    final canPreview =
        controller != null && controller.value.isInitialized && _state != BlindCameraState.error;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: _surfaceColor,
          foregroundColor: _textLight,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            'كاميرا المكفوفين',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _textLight,
            ),
          ),
          leading: Semantics(
            button: true,
            label: 'الرجوع إلى الشاشة السابقة',
            child: IconButton(
              iconSize: 28,
              icon: const Icon(Icons.arrow_back_rounded, color: _textLight),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // معاينة الكاميرا أو بطاقة الحالة عالية التباين
                Expanded(
                  flex: 3,
                  child: Semantics(
                    label: canPreview
                        ? 'معاينة الكاميرا الخلفية نشطة. وجّه الهاتف نحو ما تريد فحصه.'
                        : _statusText,
                    liveRegion: !canPreview,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _surfaceColor,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: _state == BlindCameraState.error
                              ? _stopRed
                              : _accentYellow.withAlpha(180),
                          width: 2.5,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: canPreview
                          ? CameraPreview(controller)
                          : Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _state == BlindCameraState.error
                                          ? Icons.no_photography_rounded
                                          : Icons.visibility_rounded,
                                      size: 56,
                                      color: _state == BlindCameraState.error
                                          ? _stopRed
                                          : _accentYellow,
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      _statusText,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: _textLight,
                                        height: 1.5,
                                      ),
                                    ),
                                    if (_state == BlindCameraState.error) ...[
                                      const SizedBox(height: 16),
                                      Semantics(
                                        button: true,
                                        label: 'إعادة محاولة تشغيل الكاميرا',
                                        child: ElevatedButton.icon(
                                          onPressed: _setup,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: _accentYellow,
                                            foregroundColor: _bgColor,
                                            minimumSize: const Size(200, 54),
                                          ),
                                          icon: const Icon(Icons.refresh_rounded),
                                          label: const Text(
                                            'إعادة المحاولة',
                                            style: TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // بطاقة الوصف الصوتي الأخيرة مع liveRegion لـ TalkBack
                Semantics(
                  liveRegion: true,
                  label: 'آخر وصف: $_lastDescriptionText',
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white24, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.record_voice_over_rounded,
                              color: _accentYellow,
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _statusText,
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _accentYellow,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _lastDescriptionText,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: _textMuted,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // الزر الرئيسي الكبير: التقاط ووصف المشهد
                Semantics(
                  button: true,
                  label: 'التقاط ووصف المشهد',
                  hint: 'يلتقط صورة من الكاميرا ويفحص الإضاءة ويقرأ الوصف صوتياً',
                  enabled: _state != BlindCameraState.analyzing,
                  child: SizedBox(
                    height: 76,
                    child: ElevatedButton.icon(
                      onPressed: _state == BlindCameraState.analyzing
                          ? null
                          : _handleCaptureAndDescribe,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accentYellow,
                        foregroundColor: _bgColor,
                        disabledBackgroundColor: _accentYellow.withAlpha(110),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      icon: _state == BlindCameraState.analyzing
                          ? const SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: _bgColor,
                              ),
                            )
                          : const Icon(Icons.camera_alt_rounded, size: 32),
                      label: Text(
                        _state == BlindCameraState.analyzing
                            ? 'جاري التحليل...'
                            : 'التقاط ووصف المشهد',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // أزرار التحكم الثانوية الكبيرة عالية التباين
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: 'إعادة قراءة آخر وصف',
                        child: SizedBox(
                          height: 62,
                          child: ElevatedButton.icon(
                            onPressed: _handleRepeatLast,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _infoBlue,
                              foregroundColor: _textLight,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            icon: const Icon(Icons.replay_rounded, size: 24),
                            label: const Text(
                              'إعادة الوصف',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: 'إيقاف الصوت فوراً',
                        child: SizedBox(
                          height: 62,
                          child: ElevatedButton.icon(
                            onPressed: _handleStopSpeech,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _stopRed,
                              foregroundColor: _textLight,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            icon: const Icon(Icons.stop_circle_rounded, size: 24),
                            label: const Text(
                              'إيقاف الصوت',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // زر الفلاش للإضاءة المنخفضة
                Semantics(
                  button: true,
                  toggled: _flashOn,
                  label: _flashOn ? 'إيقاف الفلاش' : 'تشغيل الفلاش',
                  child: SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: _handleToggleFlash,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _flashOn ? _bgColor : _textLight,
                        backgroundColor: _flashOn ? _accentYellow : _surfaceColor,
                        side: const BorderSide(color: _accentYellow, width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(
                        _flashOn
                            ? Icons.flashlight_off_rounded
                            : Icons.flashlight_on_rounded,
                        size: 24,
                      ),
                      label: Text(
                        _flashOn ? 'إيقاف الفلاش' : 'تشغيل الفلاش',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
