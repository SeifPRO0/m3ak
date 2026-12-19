import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../services/live_sign_translation_service.dart';

/// شاشة عرض واختبار للترجمة الفورية الأوفلاين للغة الإشارة العربية (BiLSTM - ONNX).
class LiveSignTestScreen extends StatefulWidget {
  const LiveSignTestScreen({super.key});

  @override
  State<LiveSignTestScreen> createState() => _LiveSignTestScreenState();
}

class _LiveSignTestScreenState extends State<LiveSignTestScreen> {
  final LiveSignTranslationService _service = LiveSignTranslationService();
  CameraController? _cameraController;
  bool _isStreaming = false;
  bool _isFrontCamera = true;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onServiceChanged);
    _initAll();
  }

  Future<void> _initAll() async {
    await _service.initialize();
    await _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() => _cameraError = 'لم يتم العثور على كاميرا متاحة.');
        }
        return;
      }

      final preferred = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      _isFrontCamera = preferred.lensDirection == CameraLensDirection.front;

      final controller = CameraController(
        preferred,
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _cameraError = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _cameraError = 'تعذر تشغيل الكاميرا: $e');
      }
    }
  }

  Future<void> _toggleStreaming() async {
    final cam = _cameraController;
    if (cam == null || !cam.value.isInitialized) return;

    if (_isStreaming) {
      await cam.stopImageStream();
      if (mounted) {
        setState(() => _isStreaming = false);
      }
    } else {
      await cam.startImageStream((image) {
        _service.processCameraImage(image, isFrontCamera: _isFrontCamera);
      });
      if (mounted) {
        setState(() => _isStreaming = true);
      }
    }
  }

  void _onServiceChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    final cam = _cameraController;
    if (cam != null) {
      if (_isStreaming && cam.value.isStreamingImages) {
        cam.stopImageStream();
      }
      cam.dispose();
    }
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _service.controller;
    final progress = ctrl.warmupProgress.clamp(0.0, 1.0);
    final acceptedLabel = ctrl.acceptedLabel ?? 'بانتظار إشارة واضحة...';
    final acceptedConfPercent = (ctrl.acceptedConfidence * 100).toStringAsFixed(1);
    final top = ctrl.topPredictions;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الترجمة الفورية (أوفلاين)'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildStatusCard(),
            const SizedBox(height: 12),
            _buildCameraCard(),
            const SizedBox(height: 12),
            _buildProgressCard(ctrl.bufferedFrames, ctrl.sequenceLength, progress),
            const SizedBox(height: 12),
            _buildPredictionCard(acceptedLabel, acceptedConfPercent, top),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (_cameraController?.value.isInitialized ?? false)
                        ? _toggleStreaming
                        : null,
                    icon: Icon(_isStreaming ? Icons.stop : Icons.play_arrow),
                    label: Text(_isStreaming ? 'إيقاف البث' : 'بدء البث'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _service.reset,
                    icon: const Icon(Icons.refresh),
                    label: const Text('إعادة الضبط'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'حالة النموذج: ${_service.isReady ? "جاهز (أوفلاين)" : "غير جاهز"}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text('حالة قناة اليدين: ${_service.channelStatus}'),
            const SizedBox(height: 4),
            Text('حالة قناة الجسم (Pose): ${_service.poseChannelStatus}'),
            if (_service.statusMessage != null) ...[
              const SizedBox(height: 4),
              Text(_service.statusMessage!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCameraCard() {
    final cam = _cameraController;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 220,
        child: cam != null && cam.value.isInitialized
            ? CameraPreview(cam)
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _cameraError ?? 'جاري تجهيز الكاميرا...',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildProgressCard(int buffered, int total, double progress) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('امتلاء نافذة الإطارات: $buffered / $total (${(progress * 100).toStringAsFixed(0)}%)'),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progress),
          ],
        ),
      ),
    );
  }

  Widget _buildPredictionCard(
    String label,
    String confPercent,
    List<dynamic> top,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('آخر كلمة مقبولة:', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text('نسبة الثقة: $confPercent%'),
            if (top.isNotEmpty) ...[
              const Divider(height: 20),
              const Text('أعلى التوقعات:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              for (final item in top)
                Text('• ${item.label}: ${(item.confidence * 100).toStringAsFixed(1)}%'),
            ],
          ],
        ),
      ),
    );
  }
}
