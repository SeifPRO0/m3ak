/// خدمة الاستدلال الأوفلاين لنموذج لغة الإشارة العربية (BiLSTM - ONNX).
///
/// مثال استخدام مختصر:
/// ```dart
/// final classifier = SignLanguageClassifier();
/// await classifier.initialize();
///
/// // نافذة من 48 إطاراً، كل إطار يحتوي على 225 ميزة (Pose + Left Hand + Right Hand)
/// final List<List<double>> window = List.generate(
///   48,
///   (_) => List<double>.filled(225, 0.0),
/// );
///
/// final result = await classifier.predict(window, topK: 3);
/// print('الإشارة: ${result.label} (${result.signId})');
/// print('الثقة: ${(result.confidence * 100).toStringAsFixed(1)}%');
/// for (final candidate in result.topK) {
///   print(' - ${candidate.label}: ${(candidate.confidence * 100).toStringAsFixed(1)}%');
/// }
///
/// classifier.dispose();
/// ```
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:onnxruntime/onnxruntime.dart';

import 'update_service.dart';

/// عنصر واحد ضمن قائمة أعلى التوقعات.
class SignPredictionCandidate {
  const SignPredictionCandidate({
    required this.index,
    required this.label,
    required this.signId,
    required this.confidence,
  });

  final int index;
  final String label;
  final String signId;
  final double confidence;
}

/// نتيجة التنبؤ النهائية لإشارة واحدة.
class SignPredictionResult {
  const SignPredictionResult({
    required this.index,
    required this.label,
    required this.signId,
    required this.confidence,
    required this.topK,
  });

  final int index;
  final String label;
  final String signId;
  final double confidence;
  final List<SignPredictionCandidate> topK;
}

/// خطأ مخصص لخدمة تصنيف لغة الإشارة.
class SignLanguageClassifierException implements Exception {
  const SignLanguageClassifierException(this.message);

  final String message;

  @override
  String toString() => 'SignLanguageClassifierException: $message';
}

/// البيانات الوصفية المحملة من `assets/ml/model_meta.json`.
class SignModelMetadata {
  const SignModelMetadata({
    required this.sequenceLength,
    required this.numFeatures,
    required this.numClasses,
    required this.labels,
    required this.signIds,
    required this.scalerMean,
    required this.scalerScale,
  });

  final int sequenceLength;
  final int numFeatures;
  final int numClasses;
  final List<String> labels;
  final List<String> signIds;
  final Float32List scalerMean;
  final Float32List scalerScale;

  factory SignModelMetadata.fromJson(Map<String, dynamic> json) {
    final sequenceLength = (json['sequence_length'] as num?)?.toInt();
    final numFeatures = (json['num_features'] as num?)?.toInt();
    final rawLabels = json['labels'] as List<dynamic>?;
    final rawSignIds = json['sign_ids'] as List<dynamic>?;
    final rawMean = json['scaler_mean'] as List<dynamic>?;
    final rawScale = json['scaler_scale'] as List<dynamic>?;

    if (sequenceLength == null || sequenceLength <= 0) {
      throw const SignLanguageClassifierException('قيمة sequence_length غير صالحة في model_meta.json.');
    }
    if (numFeatures == null || numFeatures <= 0) {
      throw const SignLanguageClassifierException('قيمة num_features غير صالحة في model_meta.json.');
    }
    if (rawLabels == null || rawLabels.isEmpty) {
      throw const SignLanguageClassifierException('قائمة labels مفقودة أو فارغة في model_meta.json.');
    }
    if (rawMean == null || rawMean.length != numFeatures) {
      throw SignLanguageClassifierException(
        'طول scaler_mean (${rawMean?.length ?? 0}) لا يطابق num_features ($numFeatures).',
      );
    }
    if (rawScale == null || rawScale.length != numFeatures) {
      throw SignLanguageClassifierException(
        'طول scaler_scale (${rawScale?.length ?? 0}) لا يطابق num_features ($numFeatures).',
      );
    }

    final labels = rawLabels.map((e) => e.toString()).toList(growable: false);
    final signIds = rawSignIds != null && rawSignIds.length == labels.length
        ? rawSignIds.map((e) => e.toString()).toList(growable: false)
        : List<String>.filled(labels.length, '', growable: false);

    final mean = Float32List(numFeatures);
    final scale = Float32List(numFeatures);
    for (var i = 0; i < numFeatures; i++) {
      mean[i] = (rawMean[i] as num).toDouble();
      final s = (rawScale[i] as num).toDouble();
      scale[i] = s.abs() < 1e-6 ? 1.0 : s;
    }

    return SignModelMetadata(
      sequenceLength: sequenceLength,
      numFeatures: numFeatures,
      numClasses: (json['num_classes'] as num?)?.toInt() ?? labels.length,
      labels: labels,
      signIds: signIds,
      scalerMean: mean,
      scalerScale: scale,
    );
  }
}

/// مصنّف أوفلاين للغة الإشارة العربية باستخدام ONNX Runtime.
class SignLanguageClassifier {
  SignLanguageClassifier({
    this.modelAssetPath = 'assets/ml/ma3k_bilstm.onnx',
    this.metaAssetPath = 'assets/ml/model_meta.json',
  });

  final String modelAssetPath;
  final String metaAssetPath;

  static bool _envInitialized = false;

  OrtSession? _session;
  OrtSessionOptions? _sessionOptions;
  SignModelMetadata? _metadata;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized && _session != null && _metadata != null;

  SignModelMetadata? get metadata => _metadata;

  /// تهيئة النموذج والبيانات الوصفية من الأصول المحلية (أوفلاين بالكامل).
  Future<void> initialize({bool forceReload = false}) async {
    if (isInitialized && !forceReload) {
      return;
    }
    if (forceReload) {
      dispose();
    }

    if (!_envInitialized) {
      OrtEnv.instance.init();
      _envInitialized = true;
    }

    SignModelMetadata? meta;
    OrtSessionOptions? options;
    OrtSession? session;

    final downloadedModelPath = await UpdateService.getDownloadedModelPath();
    if (downloadedModelPath != null) {
      OrtSessionOptions? candidateOptions;
      try {
        final downloadedMetaPath = await UpdateService.getDownloadedMetaPath();
        final metaString = downloadedMetaPath != null
            ? await File(downloadedMetaPath).readAsString()
            : await rootBundle.loadString(metaAssetPath);
        final decoded = jsonDecode(metaString);
        if (decoded is! Map<String, dynamic>) {
          throw const SignLanguageClassifierException(
            'صيغة model_meta.json غير صالحة.',
          );
        }
        final candidateMeta = SignModelMetadata.fromJson(decoded);
        final modelBytes = await File(downloadedModelPath).readAsBytes();
        candidateOptions = OrtSessionOptions();
        final candidateSession =
            OrtSession.fromBuffer(modelBytes, candidateOptions);

        meta = candidateMeta;
        options = candidateOptions;
        session = candidateSession;
      } catch (_) {
        candidateOptions?.release();
      }
    }

    if (meta == null || options == null || session == null) {
      final metaString = await rootBundle.loadString(metaAssetPath);
      final decoded = jsonDecode(metaString);
      if (decoded is! Map<String, dynamic>) {
        throw const SignLanguageClassifierException(
          'صيغة model_meta.json غير صالحة.',
        );
      }
      meta = SignModelMetadata.fromJson(decoded);

      final modelData = await rootBundle.load(modelAssetPath);
      final modelBytes = modelData.buffer.asUint8List(
        modelData.offsetInBytes,
        modelData.lengthInBytes,
      );

      options = OrtSessionOptions();
      session = OrtSession.fromBuffer(modelBytes, options);
    }

    _metadata = meta;
    _sessionOptions = options;
    _session = session;
    _isInitialized = true;
  }

  /// التنبؤ من مصفوفة إطارات ثنائية الأبعاد `[48][225]`.
  Future<SignPredictionResult> predict(
    List<List<double>> sequence, {
    int topK = 3,
  }) async {
    final meta = _requireMetadata();
    if (sequence.length != meta.sequenceLength) {
      throw SignLanguageClassifierException(
        'عدد الإطارات غير مطابق: المستلم ${sequence.length} والمتوقع ${meta.sequenceLength}.',
      );
    }

    final totalLength = meta.sequenceLength * meta.numFeatures;
    final flatNormalized = Float32List(totalLength);

    var writeIdx = 0;
    for (var t = 0; t < meta.sequenceLength; t++) {
      final frame = sequence[t];
      if (frame.length != meta.numFeatures) {
        throw SignLanguageClassifierException(
          'عدد الميزات في الإطار $t غير مطابق: المستلم ${frame.length} والمتوقع ${meta.numFeatures}.',
        );
      }
      for (var f = 0; f < meta.numFeatures; f++) {
        flatNormalized[writeIdx++] =
            (frame[f] - meta.scalerMean[f]) / meta.scalerScale[f];
      }
    }

    return _runInference(flatNormalized, meta, topK: topK);
  }

  /// التنبؤ من مصفوفة مسطحة `[48 * 225]` (`Float32List` أو `List<double>`).
  Future<SignPredictionResult> predictFromFlat(
    List<double> flatSequence, {
    int topK = 3,
  }) async {
    final meta = _requireMetadata();
    final expectedLength = meta.sequenceLength * meta.numFeatures;
    if (flatSequence.length != expectedLength) {
      throw SignLanguageClassifierException(
        'طول المصفوفة المسطحة غير مطابق: المستلم ${flatSequence.length} والمتوقع $expectedLength.',
      );
    }

    final flatNormalized = Float32List(expectedLength);
    for (var i = 0; i < expectedLength; i++) {
      final featureIdx = i % meta.numFeatures;
      flatNormalized[i] =
          (flatSequence[i] - meta.scalerMean[featureIdx]) / meta.scalerScale[featureIdx];
    }

    return _runInference(flatNormalized, meta, topK: topK);
  }

  Future<SignPredictionResult> _runInference(
    Float32List normalizedInput,
    SignModelMetadata meta, {
    required int topK,
  }) async {
    final session = _session;
    if (!_isInitialized || session == null) {
      throw const SignLanguageClassifierException(
        'لم يتم تهيئة SignLanguageClassifier. استدعِ initialize() أولاً.',
      );
    }

    final inputName = session.inputNames.isNotEmpty ? session.inputNames.first : 'input';
    final runOptions = OrtRunOptions();
    final inputTensor = OrtValueTensor.createTensorWithDataList(
      normalizedInput,
      [1, meta.sequenceLength, meta.numFeatures],
    );
    List<OrtValue?>? outputs;

    try {
      outputs = session.run(runOptions, {inputName: inputTensor});
      if (outputs.isEmpty || outputs.first == null) {
        throw const SignLanguageClassifierException('لم يُرجع نموذج ONNX أي مخرجات.');
      }

      final rawValue = outputs.first!.value;
      final probs = _extractProbabilities(rawValue, meta.labels.length);
      return _buildResult(probs, meta, topK: topK);
    } finally {
      inputTensor.release();
      runOptions.release();
      if (outputs != null) {
        for (final output in outputs) {
          output?.release();
        }
      }
    }
  }

  List<double> _extractProbabilities(Object? rawValue, int expectedClasses) {
    List<double> probs;
    if (rawValue is List && rawValue.isNotEmpty && rawValue.first is List) {
      final row = rawValue.first as List;
      probs = row.map((e) => (e as num).toDouble()).toList(growable: false);
    } else if (rawValue is List) {
      probs = rawValue.map((e) => (e as num).toDouble()).toList(growable: false);
    } else {
      throw SignLanguageClassifierException(
        'صيغة مخرجات ONNX غير متوقعة: ${rawValue.runtimeType}',
      );
    }

    if (probs.length != expectedClasses) {
      throw SignLanguageClassifierException(
        'عدد الفئات في المخرج (${probs.length}) لا يطابق عدد التصنيفات ($expectedClasses).',
      );
    }
    return probs;
  }

  SignPredictionResult _buildResult(
    List<double> probs,
    SignModelMetadata meta, {
    required int topK,
  }) {
    final candidates = List<SignPredictionCandidate>.generate(
      probs.length,
      (i) => SignPredictionCandidate(
        index: i,
        label: meta.labels[i],
        signId: meta.signIds[i],
        confidence: probs[i],
      ),
      growable: false,
    );

    final sorted = List<SignPredictionCandidate>.from(candidates)
      ..sort((a, b) => b.confidence.compareTo(a.confidence));

    final k = topK.clamp(1, sorted.length);
    final best = sorted.first;

    return SignPredictionResult(
      index: best.index,
      label: best.label,
      signId: best.signId,
      confidence: best.confidence,
      topK: sorted.take(k).toList(growable: false),
    );
  }

  SignModelMetadata _requireMetadata() {
    final meta = _metadata;
    if (!_isInitialized || meta == null) {
      throw const SignLanguageClassifierException(
        'لم يتم تهيئة SignLanguageClassifier. استدعِ initialize() أولاً.',
      );
    }
    return meta;
  }

  /// تحرير موارد جلسة ONNX.
  void dispose() {
    _session?.release();
    _session = null;
    _sessionOptions?.release();
    _sessionOptions = null;
    _isInitialized = false;
  }
}
