import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m3ak/screens/blind_camera_screen.dart';
import 'package:m3ak/services/blind_assist/blind_camera_service.dart';
import 'package:m3ak/services/blind_assist/blind_scene_analyzer.dart';
import 'package:m3ak/services/blind_assist/blind_voice_service.dart';

class _FakeBlindCameraService extends BlindCameraService {
  _FakeBlindCameraService(this._result);

  final SceneAnalysisResult _result;

  @override
  Future<SceneAnalysisResult> captureAndAnalyze() async => _result;
}

void main() {
  group('LocalFrameQualityEvaluator', () {
    const evaluator = LocalFrameQualityEvaluator();

    test('flags empty frame as unavailable', () {
      final report = evaluator.evaluateLumaBytes(null);
      expect(report.status, FrameQualityStatus.unavailable);
      expect(report.isClear, isFalse);
      expect(report.warningMessage, isNotEmpty);
    });

    test('flags very dark frame as tooDark', () {
      final bytes = Uint8List.fromList(List.filled(200, 12));
      final report = evaluator.evaluateLumaBytes(bytes);
      expect(report.status, FrameQualityStatus.tooDark);
      expect(report.isClear, isFalse);
    });

    test('flags overexposed frame as overExposed', () {
      final bytes = Uint8List.fromList(List.filled(200, 245));
      final report = evaluator.evaluateLumaBytes(bytes);
      expect(report.status, FrameQualityStatus.overExposed);
      expect(report.isClear, isFalse);
    });

    test('flags flat frame as tooLowContrast', () {
      final bytes = Uint8List.fromList(List.filled(200, 128));
      final report = evaluator.evaluateLumaBytes(bytes);
      expect(report.status, FrameQualityStatus.tooLowContrast);
      expect(report.isClear, isFalse);
    });

    test('accepts well-lit frame with good contrast', () {
      final bytes = Uint8List.fromList(
        List.generate(200, (i) => i.isEven ? 70 : 190),
      );
      final report = evaluator.evaluateLumaBytes(bytes);
      expect(report.status, FrameQualityStatus.good);
      expect(report.isClear, isTrue);
    });
  });

  group('BlindVoiceService', () {
    test('remembers description, announces without overwriting, repeats and stops', () async {
      final spoken = <String>[];
      int stopCount = 0;

      final voice = BlindVoiceService(
        onInit: () async {},
        onSpeak: (text) async => spoken.add(text),
        onStop: () async => stopCount++,
      );

      await voice.repeatLast();
      expect(spoken.last, contains('لا يوجد وصف سابق'));

      await voice.speakDescription('وصف المشهد الأول');
      await voice.announce('تنبيه مؤقت');
      await voice.repeatLast();
      await voice.stop();

      expect(voice.lastDescription, 'وصف المشهد الأول');
      expect(spoken.last, 'وصف المشهد الأول');
      expect(stopCount, 1);
      voice.dispose();
    });
  });

  group('OfflinePlaceholderSceneAnalyzer', () {
    const analyzer = OfflinePlaceholderSceneAnalyzer();

    test('returns honest offline description for clear frame', () async {
      const quality = FrameQualityReport(
        status: FrameQualityStatus.good,
        averageLuminance: 130,
        luminanceStdDev: 40,
      );
      final result = await analyzer.analyzeFrame(
        const BlindCapturedFrame(quality: quality),
      );
      expect(result.success, isTrue);
      expect(result.isOffline, isTrue);
      expect(result.description, contains('تم التقاط الصورة بنجاح'));
    });
  });

  testWidgets('BlindCameraScreen exposes Arabic accessible controls and handles actions', (tester) async {
    final spoken = <String>[];
    int stopCount = 0;

    final voice = BlindVoiceService(
      onInit: () async {},
      onSpeak: (text) async => spoken.add(text),
      onStop: () async => stopCount++,
    );

    final fakeCamera = _FakeBlindCameraService(
      SceneAnalysisResult(
        success: true,
        description: 'إضاءة جيدة وتباين واضح أمام الكاميرا.',
        quality: const FrameQualityReport(
          status: FrameQualityStatus.good,
          averageLuminance: 125,
          luminanceStdDev: 45,
        ),
        isOffline: true,
        timestamp: DateTime(2026),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BlindCameraScreen(
          cameraService: fakeCamera,
          voiceService: voice,
          autoInitializeCamera: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('كاميرا المكفوفين'), findsOneWidget);
    expect(find.text('التقاط ووصف المشهد'), findsOneWidget);
    expect(find.text('إعادة الوصف'), findsOneWidget);
    expect(find.text('إيقاف الصوت'), findsOneWidget);

    await tester.tap(find.text('التقاط ووصف المشهد'));
    await tester.pumpAndSettle();

    expect(find.text('إضاءة جيدة وتباين واضح أمام الكاميرا.'), findsOneWidget);
    expect(spoken, contains('إضاءة جيدة وتباين واضح أمام الكاميرا.'));

    await tester.tap(find.text('إعادة الوصف'));
    await tester.pumpAndSettle();
    expect(
      spoken.where((s) => s == 'إضاءة جيدة وتباين واضح أمام الكاميرا.').length,
      2,
    );

    await tester.tap(find.text('إيقاف الصوت'));
    await tester.pumpAndSettle();
    expect(stopCount, greaterThanOrEqualTo(1));

    voice.dispose();
  });
}
