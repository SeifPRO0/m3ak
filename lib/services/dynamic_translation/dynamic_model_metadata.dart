import 'dart:convert';
import 'dart:typed_data';

import 'dynamic_translation_models.dart';

/// Validated metadata describing an ONNX dynamic sign-language model.
///
/// Expected JSON schema (`assets/ml/model_meta.json`):
/// ```json
/// {
///   "sequence_length": 48,
///   "num_features": 126,
///   "num_classes": 50,
///   "labels": ["مرحبا", "شكرا", ...],
///   "sign_ids": ["0001", "0002", ...],
///   "scaler_mean": [0.0, ...],
///   "scaler_scale": [1.0, ...]
/// }
/// ```
/// `sign_ids`, `scaler_mean`, and `scaler_scale` are optional.
/// When scaler arrays are omitted, features are passed without rescaling.
class DynamicModelMetadata {
  const DynamicModelMetadata({
    required this.sequenceLength,
    required this.numFeatures,
    required this.numClasses,
    required this.labels,
    required this.signIds,
    this.scalerMean,
    this.scalerScale,
  });

  final int sequenceLength;
  final int numFeatures;
  final int numClasses;
  final List<String> labels;
  final List<String> signIds;
  final Float32List? scalerMean;
  final Float32List? scalerScale;

  bool get hasScaler => scalerMean != null && scalerScale != null;

  /// Parses and validates metadata from a JSON string.
  factory DynamicModelMetadata.fromJsonString(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (e) {
      throw DynamicTranslationException(
        'تعذّر قراءة ملف البيانات الوصفية (model_meta.json): تنسيق JSON غير صالح.',
        code: 'INVALID_META_JSON',
        cause: e,
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const DynamicTranslationException(
        'بنية ملف البيانات الوصفية (model_meta.json) غير صالحة.',
        code: 'INVALID_META_SCHEMA',
      );
    }
    return DynamicModelMetadata.fromJson(decoded);
  }

  /// Parses and validates metadata from a decoded JSON map.
  factory DynamicModelMetadata.fromJson(Map<String, dynamic> json) {
    final sequenceLength = (json['sequence_length'] as num?)?.toInt();
    final numFeatures = (json['num_features'] as num?)?.toInt();
    final rawLabels = json['labels'];
    final rawSignIds = json['sign_ids'];
    final rawMean = json['scaler_mean'];
    final rawScale = json['scaler_scale'];

    if (sequenceLength == null || sequenceLength <= 0) {
      throw const DynamicTranslationException(
        'قيمة sequence_length مفقودة أو غير صالحة في model_meta.json.',
        code: 'INVALID_SEQUENCE_LENGTH',
      );
    }
    if (numFeatures == null || numFeatures <= 0) {
      throw const DynamicTranslationException(
        'قيمة num_features مفقودة أو غير صالحة في model_meta.json.',
        code: 'INVALID_NUM_FEATURES',
      );
    }
    if (rawLabels is! List || rawLabels.isEmpty) {
      throw const DynamicTranslationException(
        'قائمة labels مفقودة أو فارغة في model_meta.json.',
        code: 'INVALID_LABELS',
      );
    }

    final labels = rawLabels.map((e) => e.toString().trim()).toList(growable: false);
    final signIds = (rawSignIds is List && rawSignIds.length == labels.length)
        ? rawSignIds.map((e) => e.toString()).toList(growable: false)
        : List<String>.filled(labels.length, '', growable: false);

    Float32List? scalerMean;
    Float32List? scalerScale;

    if (rawMean != null || rawScale != null) {
      if (rawMean is! List || rawMean.length != numFeatures) {
        throw DynamicTranslationException(
          'طول scaler_mean لا يطابق num_features ($numFeatures).',
          code: 'INVALID_SCALER_MEAN',
        );
      }
      if (rawScale is! List || rawScale.length != numFeatures) {
        throw DynamicTranslationException(
          'طول scaler_scale لا يطابق num_features ($numFeatures).',
          code: 'INVALID_SCALER_SCALE',
        );
      }

      scalerMean = Float32List(numFeatures);
      scalerScale = Float32List(numFeatures);
      for (var i = 0; i < numFeatures; i++) {
        final meanVal = (rawMean[i] as num).toDouble();
        final scaleVal = (rawScale[i] as num).toDouble();
        scalerMean[i] = meanVal.isFinite ? meanVal : 0.0;
        scalerScale[i] = (!scaleVal.isFinite || scaleVal.abs() < 1e-6) ? 1.0 : scaleVal;
      }
    }

    final numClasses = (json['num_classes'] as num?)?.toInt() ?? labels.length;
    if (numClasses != labels.length) {
      throw DynamicTranslationException(
        'قيمة num_classes ($numClasses) لا تطابق عدد التسميات (${labels.length}).',
        code: 'CLASS_COUNT_MISMATCH',
      );
    }

    return DynamicModelMetadata(
      sequenceLength: sequenceLength,
      numFeatures: numFeatures,
      numClasses: numClasses,
      labels: labels,
      signIds: signIds,
      scalerMean: scalerMean,
      scalerScale: scalerScale,
    );
  }
}
