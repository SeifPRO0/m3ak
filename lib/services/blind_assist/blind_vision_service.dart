import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// وضع التحليل في كاميرا المكفوفين.
enum BlindVisionMode {
  ocr,
  sceneDescription,
}

/// نتيجة موحّدة لقراءة النص (OCR) أو وصف المشهد.
class BlindVisionResult {
  const BlindVisionResult({
    required this.success,
    required this.mode,
    required this.text,
    required this.isOffline,
    this.usedFallback = false,
    this.errorMessage,
  });

  final bool success;
  final BlindVisionMode mode;
  final String text;
  final bool isOffline;
  final bool usedFallback;
  final String? errorMessage;
}

/// دالة قابلة للحقن لربط خدمة وصف المشاهد السحابية (Firebase AI / Gemini API).
typedef CloudSceneDescriber = Future<String?> Function(String imagePath);

/// دالة قابلة للحقن لقراءة النص من الصورة محلياً (مفيدة للاختبارات).
typedef LocalOcrExtractor = Future<String> Function(String imagePath);

/// طبقة تحليل الرؤية لكاميرا المكفوفين:
/// 1) قراءة النصوص (OCR) محلياً بدون إنترنت عبر Google ML Kit.
/// 2) وصف المشهد بالعربية عبر نقطة ربط سحابية آمنة (بدون مفاتيح سرية داخل الكود)
///    مع مسار Fallback آمن عند انقطاع الإنترنت أو غياب المفتاح.
class BlindVisionService {
  BlindVisionService({
    this._ocrExtractor,
    this._cloudDescriber,
    String? geminiApiKey,
    Dio? dio,
  })  : _geminiApiKey = geminiApiKey ??
            const String.fromEnvironment('GEMINI_API_KEY', defaultValue: ''),
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 20),
              ),
            );

  static const String noTextFoundMessage =
      'لم يتم العثور على نص واضح، حاول تقريب الكاميرا أو تحسين الإضاءة.';
  static const String missingApiKeyMessage =
      'ميزة وصف المشهد غير مفعّلة: لم يتم تمرير مفتاح GEMINI_API_KEY وقت بناء التطبيق.';
  static const String networkErrorMessage =
      'تعذّر الاتصال بخدمة وصف المشهد بسبب انقطاع الإنترنت أو فشل الاتصال بالشبكة.';
  static const String timeoutErrorMessage =
      'انتهت مهلة الاتصال بخدمة وصف المشهد. حاول مرة أخرى أو استخدم وضع قراءة النص.';
  static const String emptyCloudResponseMessage =
      'لم تُرجع خدمة وصف المشهد نتيجة لهذه الصورة. حاول مرة أخرى في إضاءة أوضح.';
  static const String cloudUnavailableMessage =
      'تعذّر وصف المشهد السحابي حالياً بسبب خطأ غير متوقع. يمكنك استخدام وضع قراءة النص.';

  final LocalOcrExtractor? _ocrExtractor;
  final CloudSceneDescriber? _cloudDescriber;
  final String _geminiApiKey;
  final Dio _dio;

  TextRecognizer? _textRecognizer;

  TextRecognizer _ensureRecognizer() {
    // ملاحظة: ML Kit on-device يدعم حالياً النصوص اللاتينية والأرقام والرموز
    // (لا يتوفر نموذج عربي مدمج محلياً في ML Kit حالياً).
    return _textRecognizer ??= TextRecognizer(script: TextRecognitionScript.latin);
  }

  /// قراءة النصوص من صورة محلياً (Offline) عبر Google ML Kit.
  Future<BlindVisionResult> readTextFromImage(String imagePath) async {
    if (imagePath.trim().isEmpty) {
      return const BlindVisionResult(
        success: false,
        mode: BlindVisionMode.ocr,
        text: noTextFoundMessage,
        isOffline: true,
        errorMessage: 'مسار الصورة فارغ.',
      );
    }

    try {
      final rawText = _ocrExtractor != null
          ? await _ocrExtractor(imagePath)
          : await _extractWithMlKit(imagePath);

      final cleaned = _cleanText(rawText);
      if (cleaned.isEmpty) {
        return const BlindVisionResult(
          success: false,
          mode: BlindVisionMode.ocr,
          text: noTextFoundMessage,
          isOffline: true,
        );
      }

      return BlindVisionResult(
        success: true,
        mode: BlindVisionMode.ocr,
        text: cleaned,
        isOffline: true,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('BlindVisionService OCR error: $e');
      }
      return const BlindVisionResult(
        success: false,
        mode: BlindVisionMode.ocr,
        text: 'تعذّر قراءة النص من الصورة حالياً. حاول مرة أخرى في إضاءة أوضح.',
        isOffline: true,
        errorMessage: 'OCR_ERROR',
      );
    }
  }

  /// وصف المشهد بالعربية بأسلوب مختصر ومفيد للمكفوف مع Fallback آمن عند انقطاع الإنترنت.
  Future<BlindVisionResult> describeSceneFromImage(String imagePath) async {
    if (imagePath.trim().isEmpty) {
      return const BlindVisionResult(
        success: false,
        mode: BlindVisionMode.sceneDescription,
        text: 'تعذّر التقاط الصورة لوصف المشهد. يرجى المحاولة مرة أخرى.',
        isOffline: true,
        errorMessage: 'EMPTY_IMAGE_PATH',
      );
    }

    // 1) محاولة الوصف السحابي (عبر callback محقون أو مفتاح بيئة آمن --dart-define).
    String failureMessage = emptyCloudResponseMessage;
    String failureCode = 'EMPTY_CLOUD_RESPONSE';

    if (_cloudDescriber == null && _geminiApiKey.trim().isEmpty) {
      failureMessage = missingApiKeyMessage;
      failureCode = 'MISSING_API_KEY';
    } else {
      try {
        final String? cloudDescription = _cloudDescriber != null
            ? await _cloudDescriber(imagePath)
            : await _describeWithGemini(imagePath);

        final cleanedCloud = _cleanText(cloudDescription ?? '');
        if (cleanedCloud.isNotEmpty) {
          return BlindVisionResult(
            success: true,
            mode: BlindVisionMode.sceneDescription,
            text: cleanedCloud,
            isOffline: false,
          );
        }
      } catch (e) {
        final mapped = _mapCloudError(e);
        failureMessage = mapped.message;
        failureCode = mapped.code;
        if (kDebugMode) {
          debugPrint('BlindVisionService cloud scene error ($failureCode): $e');
        }
      }
    }

    // 2) Fallback آمن دون اتصال: محاولة قراءة أي نص واضح في الصورة مع توضيح السبب الحقيقي.
    final ocrFallback = await readTextFromImage(imagePath);
    if (ocrFallback.success) {
      return BlindVisionResult(
        success: true,
        mode: BlindVisionMode.sceneDescription,
        text: '$failureMessage النص الظاهر في الصورة هو: ${ocrFallback.text}',
        isOffline: true,
        usedFallback: true,
        errorMessage: failureCode,
      );
    }

    return BlindVisionResult(
      success: false,
      mode: BlindVisionMode.sceneDescription,
      text: failureMessage,
      isOffline: true,
      usedFallback: true,
      errorMessage: failureCode,
    );
  }

  Future<String> _extractWithMlKit(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = _ensureRecognizer();
    final recognized = await recognizer.processImage(inputImage);
    return recognized.text;
  }

  /// استدعاء اختياري لـ Gemini Vision فقط عند تمرير GEMINI_API_KEY وقت البناء
  /// عبر `--dart-define=GEMINI_API_KEY=...` دون تخزين أي مفاتيح سرية داخل الكود.
  Future<String?> _describeWithGemini(String imagePath) async {
    final file = File(imagePath);
    if (!await file.exists()) return null;

    final bytes = await file.readAsBytes();
    final base64Image = base64Encode(bytes);

    final url =
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_geminiApiKey';

    final response = await _dio.post<Map<String, dynamic>>(
      url,
      data: {
        'contents': [
          {
            'parts': [
              {
                'text':
                    'صف هذه الصورة باللغة العربية لشخص كفيف في جملتين مختصرتين وواضحتين: اذكر الأجسام الرئيسية ومكانها التقريبي وأي عائق محتمل أمامه، بدون مقدمات.'
              },
              {
                'inline_data': {
                  'mime_type': 'image/jpeg',
                  'data': base64Image,
                }
              }
            ]
          }
        ]
      },
    );

    final candidates = response.data?['candidates'];
    if (candidates is List && candidates.isNotEmpty) {
      final content = candidates.first['content'];
      final parts = content is Map ? content['parts'] : null;
      if (parts is List && parts.isNotEmpty) {
        final text = parts.first['text'];
        if (text is String) return text;
      }
    }
    return null;
  }

  ({String code, String message}) _mapCloudError(Object error) {
    if (error is TimeoutException) {
      return (code: 'TIMEOUT', message: timeoutErrorMessage);
    }

    if (error is SocketException || error is HttpException) {
      return (code: 'NETWORK_ERROR', message: networkErrorMessage);
    }

    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.transformTimeout:
          return (code: 'TIMEOUT', message: timeoutErrorMessage);
        case DioExceptionType.connectionError:
          return (code: 'NETWORK_ERROR', message: networkErrorMessage);
        case DioExceptionType.badResponse:
          return _mapHttpStatusError(error.response?.statusCode);
        case DioExceptionType.cancel:
          return (
            code: 'REQUEST_CANCELLED',
            message: 'تم إلغاء طلب وصف المشهد قبل اكتماله.',
          );
        case DioExceptionType.badCertificate:
          return (
            code: 'SSL_ERROR',
            message: 'تعذّر التحقق من شهادة الأمان عند الاتصال بخدمة وصف المشهد.',
          );
        case DioExceptionType.unknown:
          final inner = error.error;
          if (inner is SocketException ||
              inner is HttpException ||
              inner.toString().contains('ClientException')) {
            return (code: 'NETWORK_ERROR', message: networkErrorMessage);
          }
          if (inner is TimeoutException) {
            return (code: 'TIMEOUT', message: timeoutErrorMessage);
          }
          return (code: 'CLOUD_UNKNOWN', message: cloudUnavailableMessage);
      }
    }

    if (error.toString().contains('ClientException')) {
      return (code: 'NETWORK_ERROR', message: networkErrorMessage);
    }

    return (code: 'CLOUD_UNKNOWN', message: cloudUnavailableMessage);
  }

  ({String code, String message}) _mapHttpStatusError(int? statusCode) {
    if (statusCode == null) {
      return (
        code: 'HTTP_ERROR',
        message: 'فشل الاتصال بخدمة Gemini بسبب استجابة غير مكتملة من الخادم.',
      );
    }

    switch (statusCode) {
      case 400:
        return (
          code: 'HTTP_400',
          message:
              'خطأ من خدمة Gemini (400): الطلب غير صالح أو مفتاح API غير صحيح.',
        );
      case 401:
        return (
          code: 'HTTP_401',
          message:
              'خطأ من خدمة Gemini (401): غير مصرح، تحقّق من صلاحية مفتاح API.',
        );
      case 403:
        return (
          code: 'HTTP_403',
          message:
              'خطأ من خدمة Gemini (403): تم رفض الوصول، تحقّق من صلاحية المفتاح وقيود الحزمة أو SHA أو تفعيل الـ API.',
        );
      case 404:
        return (
          code: 'HTTP_404',
          message:
              'خطأ من خدمة Gemini (404): النموذج أو عنوان الخدمة غير متاح حالياً.',
        );
      case 429:
        return (
          code: 'HTTP_429',
          message:
              'خطأ من خدمة Gemini (429): تم تجاوز الحد المسموح للاستخدام (Quota). حاول لاحقاً.',
        );
      default:
        if (statusCode >= 500) {
          return (
            code: 'HTTP_$statusCode',
            message:
                'خطأ من خادم Gemini ($statusCode): الخدمة تواجه مشكلة مؤقتة. حاول مرة أخرى لاحقاً.',
          );
        }
        return (
          code: 'HTTP_$statusCode',
          message: 'خطأ من خدمة Gemini ($statusCode): تعذّر إكمال وصف المشهد.',
        );
    }
  }

  String _cleanText(String raw) {
    final lines = raw
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((line) => line.isNotEmpty)
        .toList();
    return lines.join('\n').trim();
  }

  Future<void> dispose() async {
    final recognizer = _textRecognizer;
    _textRecognizer = null;
    try {
      await recognizer?.close();
    } catch (_) {
      // Ignore close errors safely.
    }
  }
}
