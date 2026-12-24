import 'dart:math' as math;
import 'dart:typed_data';

/// حالة جودة الإطار أو الإضاءة قبل محاولة الوصف.
enum FrameQualityStatus {
  good,
  tooDark,
  overExposed,
  tooLowContrast,
  unavailable,
}

/// نتيجة فحص بسيط لجودة الإطار والإضاءة.
class FrameQualityReport {
  const FrameQualityReport({
    required this.status,
    required this.averageLuminance,
    required this.luminanceStdDev,
    this.warningMessage,
  });

  final FrameQualityStatus status;
  final double averageLuminance;
  final double luminanceStdDev;
  final String? warningMessage;

  bool get isClear => status == FrameQualityStatus.good;
}

/// إطار مُلتقط مع بيانات الإضاءة المحسوبة محلياً.
class BlindCapturedFrame {
  const BlindCapturedFrame({
    required this.quality,
    this.imagePath,
    this.lumaSample,
    this.width = 0,
    this.height = 0,
  });

  final FrameQualityReport quality;
  final String? imagePath;
  final Uint8List? lumaSample;
  final int width;
  final int height;
}

/// نتيجة تحليل مشهد قابلة للنطق الصوتي والعرض عالي التباين.
class SceneAnalysisResult {
  const SceneAnalysisResult({
    required this.success,
    required this.description,
    required this.quality,
    required this.isOffline,
    required this.timestamp,
    this.errorMessage,
  });

  final bool success;
  final String description;
  final FrameQualityReport quality;
  final bool isOffline;
  final DateTime timestamp;
  final String? errorMessage;
}

/// واجهة قابلة للاستبدال لمحلّل المشاهد.
/// يمكن لاحقاً توصيل محرك رؤية محلي (TFLite/ONNX/ML Kit) أو خدمة ذكاء اصطناعي
/// دون إعادة كتابة واجهة [BlindCameraScreen].
abstract class BlindSceneAnalyzer {
  String get name;
  bool get isOffline;
  Future<SceneAnalysisResult> analyzeFrame(BlindCapturedFrame frame);
}

/// مقيّم محلي بسيط وسريع للإضاءة والتباين على عيّنة بايتات السطوع (Y-plane أو RGB).
class LocalFrameQualityEvaluator {
  const LocalFrameQualityEvaluator({
    this.darkThreshold = 42.0,
    this.overExposedThreshold = 225.0,
    this.lowContrastThreshold = 14.0,
  });

  final double darkThreshold;
  final double overExposedThreshold;
  final double lowContrastThreshold;

  /// تقييم عيّنة سطوع (قيم 0..255).
  FrameQualityReport evaluateLumaBytes(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) {
      return const FrameQualityReport(
        status: FrameQualityStatus.unavailable,
        averageLuminance: 0,
        luminanceStdDev: 0,
        warningMessage: 'تعذّر قراءة بيانات الصورة. يرجى المحاولة مرة أخرى.',
      );
    }

    // أخذ عينات متباعدة للأداء السريع على الإطارات الكبيرة.
    final step = math.max(1, bytes.length ~/ 2048);
    double sum = 0;
    double sumSq = 0;
    int count = 0;

    for (int i = 0; i < bytes.length; i += step) {
      final value = bytes[i].toDouble();
      sum += value;
      sumSq += value * value;
      count++;
    }

    final mean = count > 0 ? sum / count : 0.0;
    final variance = count > 0 ? math.max(0.0, (sumSq / count) - (mean * mean)) : 0.0;
    final stdDev = math.sqrt(variance);

    if (mean < darkThreshold) {
      return FrameQualityReport(
        status: FrameQualityStatus.tooDark,
        averageLuminance: mean,
        luminanceStdDev: stdDev,
        warningMessage:
            'الإضاءة منخفضة جداً. جرّب تشغيل الفلاش أو الانتقال إلى مكان أكثر إضاءة.',
      );
    }

    if (mean > overExposedThreshold) {
      return FrameQualityReport(
        status: FrameQualityStatus.overExposed,
        averageLuminance: mean,
        luminanceStdDev: stdDev,
        warningMessage:
            'الإضاءة ساطعة جداً أمام الكاميرا. ابتعد قليلاً عن مصدر الضوء المباشر وأعد المحاولة.',
      );
    }

    if (stdDev < lowContrastThreshold) {
      return FrameQualityReport(
        status: FrameQualityStatus.tooLowContrast,
        averageLuminance: mean,
        luminanceStdDev: stdDev,
        warningMessage:
            'الصورة غير واضحة أو قريبة جداً من سطح واحد. أبعِد الهاتف قليلاً وحافظ على ثبات يدك.',
      );
    }

    return FrameQualityReport(
      status: FrameQualityStatus.good,
      averageLuminance: mean,
      luminanceStdDev: stdDev,
    );
  }
}

/// محلّل محلي مبدئي (Phase 1 MVP) يعمل Offline بالكامل.
/// يفحص جودة الإضاءة والتباين بصدق دون اختلاق عناصر غير مؤكدة،
/// ويُعد جاهزاً للاستبدال بمحرك رؤية محلي أو ذكاء اصطناعي في المرحلة القادمة.
class OfflinePlaceholderSceneAnalyzer implements BlindSceneAnalyzer {
  const OfflinePlaceholderSceneAnalyzer();

  @override
  String get name => 'الفاحص المحلي المبدئي (Offline)';

  @override
  bool get isOffline => true;

  @override
  Future<SceneAnalysisResult> analyzeFrame(BlindCapturedFrame frame) async {
    final now = DateTime.now();
    final quality = frame.quality;

    if (!quality.isClear) {
      final warning = quality.warningMessage ??
          'تعذّر التقاط صورة واضحة. يرجى تعديل زاوية الكاميرا والمحاولة مرة أخرى.';
      return SceneAnalysisResult(
        success: false,
        description: warning,
        quality: quality,
        isOffline: true,
        timestamp: now,
        errorMessage: warning,
      );
    }

    final brightnessText = quality.averageLuminance < 95
        ? 'متوسطة مائلة للهدوء'
        : (quality.averageLuminance > 180 ? 'قوية وواضحة' : 'جيدة ومتوازنة');

    final description =
        'تم التقاط الصورة بنجاح في إضاءة $brightnessText وتباين واضح. '
        'محرك وصف الأشياء والنصوص التفصيلي غير مفعّل بعد في هذه النسخة التجريبية، '
        'وسيتم ربطه في المرحلة القادمة.';

    return SceneAnalysisResult(
      success: true,
      description: description,
      quality: quality,
      isOffline: true,
      timestamp: now,
    );
  }
}
