/// Core data models and enums for the offline dynamic sign-language translation pipeline.
library;

/// How dynamic gesture recording is triggered.
enum DynamicTriggerMode {
  /// User presses/holds or taps to start and stop recording.
  manual,

  /// Recording starts and stops automatically based on hand motion energy.
  autoMotion,
}

/// Lifecycle state of a single dynamic gesture capture/inference cycle.
enum DynamicGestureState {
  /// Waiting for manual trigger or hand motion.
  idle,

  /// Actively collecting landmark frames into the sequence buffer.
  recording,

  /// Running ONNX sequence inference.
  classifying,

  /// Successfully recognized a word above the confidence threshold.
  recognized,

  /// An error occurred during initialization or inference.
  error,
}

/// Readiness state of the underlying ONNX dynamic model.
enum DynamicModelStatus {
  /// `initialize()` has not been called yet.
  uninitialized,

  /// Loading model metadata and ONNX session.
  loading,

  /// Model and metadata loaded and ready for offline inference.
  ready,

  /// Expected model (`dynamic_model.onnx`) or metadata (`model_meta.json`) was not found.
  modelMissing,

  /// Model or metadata failed validation or runtime loading.
  error,
}

/// Structured exception with a clear machine-readable code and user-friendly message.
class DynamicTranslationException implements Exception {
  const DynamicTranslationException(
    this.message, {
    this.code = 'DYNAMIC_ERROR',
    this.cause,
  });

  final String code;
  final String message;
  final Object? cause;

  @override
  String toString() => 'DynamicTranslationException($code): $message';
}

/// A single ranked prediction candidate.
class DynamicPredictionCandidate {
  const DynamicPredictionCandidate({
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

/// Result returned by dynamic sign sequence inference.
class DynamicPredictionResult {
  const DynamicPredictionResult({
    required this.index,
    required this.label,
    required this.signId,
    required this.confidence,
    required this.isRecognized,
    this.topK = const [],
    this.errorMessage,
  });

  final int index;
  final String label;
  final String signId;
  final double confidence;
  final bool isRecognized;
  final List<DynamicPredictionCandidate> topK;
  final String? errorMessage;

  factory DynamicPredictionResult.empty({String? errorMessage}) {
    return DynamicPredictionResult(
      index: -1,
      label: '',
      signId: '',
      confidence: 0.0,
      isRecognized: false,
      topK: const [],
      errorMessage: errorMessage,
    );
  }
}
