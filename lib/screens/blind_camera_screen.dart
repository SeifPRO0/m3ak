import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/blind_assist/blind_camera_service.dart';
import '../services/blind_assist/blind_vision_service.dart';
import '../services/blind_assist/blind_voice_service.dart';

/// شاشة مخصصة لكاميرا المكفوفين وضعاف البصر تدعم:
/// 1) قراءة النصوص (OCR) محلياً بدون إنترنت عبر ML Kit.
/// 2) وصف المشهد بالعربية مع معالجة انقطاع الإنترنت (Fallback آمن).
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
  BlindVisionMode _selectedMode = BlindVisionMode.ocr;
  String _statusText = 'جاري تجهيز كاميرا المكفوفين...';
  String _lastResultText =
      'اختر وضع قراءة النص أو وصف المشهد ثم اضغط زر الالتقاط في الأسفل.';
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
          _statusText = 'جاهز. اختر الوضع واضغط زر الالتقاط.';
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
        _statusText = 'الكاميرا جاهزة.';
      });
      await _voiceService.announce(
        'شاشة كاميرا المكفوفين جاهزة. الوضع الحالي قراءة النص بدون إنترنت.',
      );
    } else {
      final errorMsg =
          _cameraService.lastError ?? 'تعذّر تشغيل الكاميرا. يرجى إعادة المحاولة.';
      setState(() {
        _state = BlindCameraState.error;
        _statusText = errorMsg;
        _lastResultText = errorMsg;
      });
      await _voiceService.announce(errorMsg);
    }
  }

  Future<void> _selectMode(BlindVisionMode mode) async {
    if (_selectedMode == mode) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedMode = mode);
    await _voiceService.announce(
      mode == BlindVisionMode.ocr
          ? 'تم اختيار وضع قراءة النص بدون إنترنت.'
          : 'تم اختيار وضع وصف المشهد.',
    );
  }

  Future<void> _handleCapture() async {
    if (_state == BlindCameraState.analyzing) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _state = BlindCameraState.analyzing;
      _statusText = 'جاري الالتقاط...';
    });

    try {
      await _voiceService.announce('جاري الالتقاط...');
      if (!mounted) return;

      setState(() => _statusText = 'جاري تحليل الصورة...');
      await _voiceService.announce('جاري تحليل الصورة...');

      final BlindVisionResult result =
          await _cameraService.captureAndProcess(_selectedMode);
      if (!mounted) return;

      final modeLabel = result.isOffline ? 'محلي دون اتصال' : 'سحابي';
      setState(() {
        _state = _cameraService.isReady
            ? BlindCameraState.ready
            : BlindCameraState.ready;
        _lastResultText = result.text;
        _statusText = result.success
            ? 'تم التحليل ($modeLabel).'
            : 'تنبيه ($modeLabel).';
      });

      await _voiceService.speakDescription(result.text);
    } catch (_) {
      const msg = 'حدث خطأ غير متوقع أثناء تحليل الصورة. يرجى المحاولة مرة أخرى.';
      if (mounted) {
        setState(() {
          _state = BlindCameraState.ready;
          _statusText = msg;
          _lastResultText = msg;
        });
      }
      await _voiceService.announce(msg);
    }
  }

  Future<void> _handleRepeatLast() async {
    try {
      HapticFeedback.selectionClick();
      await _voiceService.repeatLast();
    } catch (_) {}
  }

  Future<void> _handleStopSpeech() async {
    try {
      HapticFeedback.lightImpact();
      await _voiceService.stop();
    } catch (_) {}
  }

  Future<void> _handleToggleFlash() async {
    try {
      HapticFeedback.selectionClick();
      final enabled = await _cameraService.toggleFlash();
      if (!mounted) return;
      setState(() => _flashOn = enabled);
      await _voiceService.announce(
        enabled ? 'تم تشغيل الفلاش.' : 'تم إيقاف الفلاش.',
      );
    } catch (_) {}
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
    final canPreview = controller != null &&
        controller.value.isInitialized &&
        _state != BlindCameraState.error;

    final isOcr = _selectedMode == BlindVisionMode.ocr;
    final primaryButtonLabel =
        isOcr ? 'التقاط وقراءة النص' : 'التقاط ووصف المشهد';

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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // معاينة الكاميرا أو بطاقة الحالة عالية التباين
                Expanded(
                  flex: 3,
                  child: Semantics(
                    label: canPreview
                        ? 'معاينة الكاميرا الخلفية نشطة. وجّه الهاتف نحو النص أو المشهد.'
                        : _statusText,
                    liveRegion: !canPreview,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _surfaceColor,
                        borderRadius: BorderRadius.circular(22),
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
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _state == BlindCameraState.error
                                          ? Icons.no_photography_rounded
                                          : Icons.visibility_rounded,
                                      size: 52,
                                      color: _state == BlindCameraState.error
                                          ? _stopRed
                                          : _accentYellow,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _statusText,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: _textLight,
                                        height: 1.45,
                                      ),
                                    ),
                                    if (_state == BlindCameraState.error) ...[
                                      const SizedBox(height: 14),
                                      Semantics(
                                        button: true,
                                        label: 'إعادة محاولة تشغيل الكاميرا',
                                        child: ElevatedButton.icon(
                                          onPressed: _setup,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: _accentYellow,
                                            foregroundColor: _bgColor,
                                            minimumSize: const Size(200, 52),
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
                const SizedBox(height: 12),

                // مبدّل الوضع عالي التباين: قراءة النص (OCR) / وصف المشهد
                Row(
                  children: [
                    Expanded(
                      child: _ModeButton(
                        label: 'قراءة النص (OCR)',
                        semanticsLabel: 'وضع قراءة النص بدون إنترنت',
                        icon: Icons.text_fields_rounded,
                        selected: isOcr,
                        onTap: () => _selectMode(BlindVisionMode.ocr),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ModeButton(
                        label: 'وصف المشهد',
                        semanticsLabel: 'وضع وصف المشهد بالعربية',
                        icon: Icons.image_search_rounded,
                        selected: !isOcr,
                        onTap: () => _selectMode(BlindVisionMode.sceneDescription),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // بطاقة النتيجة مع liveRegion لـ TalkBack
                Semantics(
                  liveRegion: true,
                  label: 'النتيجة: $_lastResultText',
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _surfaceColor,
                      borderRadius: BorderRadius.circular(18),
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
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _statusText,
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _accentYellow,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _lastResultText,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _textMuted,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // الزر الرئيسي الكبير للالتقاط الذكي حسب الوضع المختار
                Semantics(
                  button: true,
                  label: primaryButtonLabel,
                  hint: isOcr
                      ? 'يلتقط صورة ويقرأ النصوص محلياً بدون إنترنت'
                      : 'يلتقط صورة ويصف المشهد بالعربية مع بديل آمن عند انقطاع الإنترنت',
                  enabled: _state != BlindCameraState.analyzing,
                  child: SizedBox(
                    height: 70,
                    child: ElevatedButton.icon(
                      onPressed: _state == BlindCameraState.analyzing
                          ? null
                          : _handleCapture,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accentYellow,
                        foregroundColor: _bgColor,
                        disabledBackgroundColor: _accentYellow.withAlpha(110),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      icon: _state == BlindCameraState.analyzing
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: _bgColor,
                              ),
                            )
                          : Icon(
                              isOcr
                                  ? Icons.document_scanner_rounded
                                  : Icons.camera_alt_rounded,
                              size: 30,
                            ),
                      label: Text(
                        _state == BlindCameraState.analyzing
                            ? 'جاري تحليل الصورة...'
                            : primaryButtonLabel,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // أزرار إعادة الاستماع وإيقاف الصوت والفلاش
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: 'إعادة الاستماع إلى آخر نتيجة',
                        child: SizedBox(
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: _handleRepeatLast,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _infoBlue,
                              foregroundColor: _textLight,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.replay_rounded, size: 22),
                            label: const Text(
                              'إعادة الاستماع',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: 'إيقاف الصوت فوراً',
                        child: SizedBox(
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: _handleStopSpeech,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _stopRed,
                              foregroundColor: _textLight,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.stop_circle_rounded, size: 22),
                            label: const Text(
                              'إيقاف الصوت',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      button: true,
                      toggled: _flashOn,
                      label: _flashOn ? 'إيقاف الفلاش' : 'تشغيل الفلاش',
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: OutlinedButton(
                          onPressed: _handleToggleFlash,
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            foregroundColor: _flashOn ? _bgColor : _textLight,
                            backgroundColor:
                                _flashOn ? _accentYellow : _surfaceColor,
                            side: const BorderSide(
                              color: _accentYellow,
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Icon(
                            _flashOn
                                ? Icons.flashlight_off_rounded
                                : Icons.flashlight_on_rounded,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.semanticsLabel,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String semanticsLabel;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const bgDark = Color(0xFF0B1626);
    const surface = Color(0xFF14243D);
    const yellow = Color(0xFFFFD600);

    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      child: SizedBox(
        height: 56,
        child: ElevatedButton.icon(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: selected ? yellow : surface,
            foregroundColor: selected ? bgDark : Colors.white,
            side: BorderSide(
              color: selected ? yellow : Colors.white38,
              width: 2,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: Icon(icon, size: 22),
          label: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
