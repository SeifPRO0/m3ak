import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m3ak/screens/blind_camera_screen.dart';
import 'package:m3ak/services/blind_assist/blind_camera_service.dart';
import 'package:m3ak/services/blind_assist/blind_scene_analyzer.dart';
import 'package:m3ak/services/blind_assist/blind_vision_service.dart';
import 'package:m3ak/services/blind_assist/blind_voice_service.dart';

class _FakeBlindCameraService extends BlindCameraService {
  _FakeBlindCameraService({required this.ocrText, required this.sceneText});

  final String ocrText;
  final String sceneText;
  final List<BlindVisionMode> capturedModes = [];

  @override
  Future<BlindVisionResult> captureAndProcess(BlindVisionMode mode) async {
    capturedModes.add(mode);
    if (mode == BlindVisionMode.ocr) {
      return BlindVisionResult(
        success: true,
        mode: mode,
        text: ocrText,
        isOffline: true,
      );
    }
    return BlindVisionResult(
      success: true,
      mode: mode,
      text: sceneText,
      isOffline: false,
    );
  }
}

void main() {
  group('LocalFrameQualityEvaluator', () {
    const evaluator = LocalFrameQualityEvaluator();

    test('flags empty frame as unavailable', () {
      final report = evaluator.evaluateLumaBytes(null);
      expect(report.status, FrameQualityStatus.unavailable);
      expect(report.isClear, isFalse);
    });

    test('flags very dark frame as tooDark', () {
      final bytes = Uint8List.fromList(List.filled(200, 12));
      expect(evaluator.evaluateLumaBytes(bytes).status, FrameQualityStatus.tooDark);
    });

    test('flags overexposed frame as overExposed', () {
      final bytes = Uint8List.fromList(List.filled(200, 245));
      expect(
        evaluator.evaluateLumaBytes(bytes).status,
        FrameQualityStatus.overExposed,
      );
    });

    test('flags flat frame as tooLowContrast', () {
      final bytes = Uint8List.fromList(List.filled(200, 128));
      expect(
        evaluator.evaluateLumaBytes(bytes).status,
        FrameQualityStatus.tooLowContrast,
      );
    });

    test('accepts well-lit frame with good contrast', () {
      final bytes = Uint8List.fromList(
        List.generate(200, (i) => i.isEven ? 70 : 190),
      );
      expect(evaluator.evaluateLumaBytes(bytes).status, FrameQualityStatus.good);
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

  group('BlindVisionService', () {
    test('readTextFromImage cleans text and returns clear Arabic message when empty', () async {
      final serviceWithText = BlindVisionService(
        ocrExtractor: (_) async => '  Hello   World \n\n  123  ',
      );
      final found = await serviceWithText.readTextFromImage('fake.jpg');
      expect(found.success, isTrue);
      expect(found.isOffline, isTrue);
      expect(found.text, 'Hello World\n123');

      final serviceEmpty = BlindVisionService(
        ocrExtractor: (_) async => '   \n  ',
      );
      final empty = await serviceEmpty.readTextFromImage('fake.jpg');
      expect(empty.success, isFalse);
      expect(empty.text, BlindVisionService.noTextFoundMessage);
    });

    test('describeSceneFromImage uses cloud description when available', () async {
      final service = BlindVisionService(
        cloudDescriber: (_) async => 'أمامك باب خشبي على اليمين وطاولة في الوسط.',
        ocrExtractor: (_) async => '',
      );
      final result = await service.describeSceneFromImage('fake.jpg');
      expect(result.success, isTrue);
      expect(result.isOffline, isFalse);
      expect(result.text, contains('باب خشبي'));
    });

    test('describeSceneFromImage falls back safely to OCR on cloud failure', () async {
      final service = BlindVisionService(
        cloudDescriber: (_) async => throw Exception('offline'),
        ocrExtractor: (_) async => 'EXIT',
      );
      final result = await service.describeSceneFromImage('fake.jpg');
      expect(result.success, isTrue);
      expect(result.isOffline, isTrue);
      expect(result.usedFallback, isTrue);
      expect(result.text, contains('EXIT'));
    });

    test('describeSceneFromImage reports missing GEMINI_API_KEY clearly', () async {
      final service = BlindVisionService(
        geminiApiKey: '   ',
        ocrExtractor: (_) async => '',
      );
      final result = await service.describeSceneFromImage('fake.jpg');
      expect(result.success, isFalse);
      expect(result.isOffline, isTrue);
      expect(result.usedFallback, isTrue);
      expect(result.errorMessage, 'MISSING_API_KEY');
      expect(result.text, contains('GEMINI_API_KEY'));
    });

    test('describeSceneFromImage distinguishes network and timeout errors', () async {
      final networkService = BlindVisionService(
        cloudDescriber: (_) async => throw const SocketException('No host'),
        ocrExtractor: (_) async => '',
      );
      final networkResult = await networkService.describeSceneFromImage('fake.jpg');
      expect(networkResult.success, isFalse);
      expect(networkResult.errorMessage, 'NETWORK_ERROR');
      expect(networkResult.text, contains('انقطاع الإنترنت'));

      final timeoutService = BlindVisionService(
        cloudDescriber: (_) async => throw TimeoutException('timed out'),
        ocrExtractor: (_) async => '',
      );
      final timeoutResult = await timeoutService.describeSceneFromImage('fake.jpg');
      expect(timeoutResult.success, isFalse);
      expect(timeoutResult.errorMessage, 'TIMEOUT');
      expect(timeoutResult.text, contains('انتهت مهلة الاتصال'));
    });

    test('describeSceneFromImage reports Gemini HTTP status codes clearly', () async {
      final reqOptions = RequestOptions(path: 'https://example.com');
      for (final entry in {
        400: '400',
        401: '401',
        403: '403',
        429: '429',
        503: '503',
      }.entries) {
        final service = BlindVisionService(
          cloudDescriber: (_) async => throw DioException(
            requestOptions: reqOptions,
            type: DioExceptionType.badResponse,
            response: Response(
              requestOptions: reqOptions,
              statusCode: entry.key,
            ),
          ),
          ocrExtractor: (_) async => '',
        );
        final result = await service.describeSceneFromImage('fake.jpg');
        expect(result.success, isFalse);
        expect(result.errorMessage, 'HTTP_${entry.key}');
        expect(result.text, contains(entry.value));
      }
    });
  });

  testWidgets('BlindCameraScreen supports OCR and Scene Description mode switching', (tester) async {
    final spoken = <String>[];
    int stopCount = 0;

    final voice = BlindVoiceService(
      onInit: () async {},
      onSpeak: (text) async => spoken.add(text),
      onStop: () async => stopCount++,
    );

    final fakeCamera = _FakeBlindCameraService(
      ocrText: 'STOP 123',
      sceneText: 'أمامك طريق مفتوح وكرسي على اليسار.',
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

    expect(find.text('قراءة النص (OCR)'), findsOneWidget);
    expect(find.text('وصف المشهد'), findsOneWidget);
    expect(find.text('إعادة الاستماع'), findsOneWidget);
    expect(find.text('إيقاف الصوت'), findsOneWidget);

    // Default mode is OCR
    await tester.tap(find.text('التقاط وقراءة النص'));
    await tester.pumpAndSettle();
    expect(fakeCamera.capturedModes.last, BlindVisionMode.ocr);
    expect(find.text('STOP 123'), findsOneWidget);

    // Switch to Scene Description mode
    await tester.tap(find.text('وصف المشهد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التقاط ووصف المشهد'));
    await tester.pumpAndSettle();
    expect(fakeCamera.capturedModes.last, BlindVisionMode.sceneDescription);
    expect(find.text('أمامك طريق مفتوح وكرسي على اليسار.'), findsOneWidget);

    // Repeat and stop
    await tester.tap(find.text('إعادة الاستماع'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إيقاف الصوت'));
    await tester.pumpAndSettle();
    expect(stopCount, greaterThanOrEqualTo(1));

    voice.dispose();
  });
}
