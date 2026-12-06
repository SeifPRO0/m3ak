import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// Result of dynamic sign language sequence prediction
class DynamicPredictionResult {
  final String label;
  final double confidence;
  final bool isRecognized;
  final Map<String, double> topCandidates;
  final String? debugInfo;

  const DynamicPredictionResult({
    required this.label,
    required this.confidence,
    required this.isRecognized,
    this.topCandidates = const {},
    this.debugInfo,
  });

  factory DynamicPredictionResult.empty() {
    return const DynamicPredictionResult(
      label: "",
      confidence: 0.0,
      isRecognized: false,
    );
  }
}

/// Abstract interface for dynamic gesture sequence classification
abstract class DynamicSignClassifier {
  Future<void> initialize();
  bool get isReady;
  List<String> get vocabulary;
  Future<DynamicPredictionResult> predictSequence(List<List<double>> sequence);
  void dispose();
}

/// Mock & Rule-based kinetic classifier for Arabic dynamic words.
/// Provides immediate functional testing before training a full LSTM/GRU neural network.
class MockDynamicSignClassifier implements DynamicSignClassifier {
  static const List<String> defaultVocab = [
    "مرحباً",
    "شكراً",
    "نعم",
    "لا",
    "أحبك",
    "مساعدة",
    "أنا بخير",
    "السلام عليكم",
    "كيف حالك",
    "معاك",
  ];

  bool _isReady = false;

  @override
  bool get isReady => _isReady;

  @override
  List<String> get vocabulary => defaultVocab;

  @override
  Future<void> initialize() async {
    _isReady = true;
  }

  @override
  Future<DynamicPredictionResult> predictSequence(List<List<double>> sequence) async {
    if (sequence.length < 5) {
      return DynamicPredictionResult.empty();
    }

    // Kinetic Trajectory Analysis
    // Each frame has 63 values: 21 points * (x, y, z)
    final int frameCount = sequence.length;
    final List<double> firstFrame = sequence.first;
    final List<double> midFrame = sequence[frameCount ~/ 2];
    final List<double> lastFrame = sequence.last;

    // Movement of index fingertip (point 8) and wrist (point 0)
    final double dx = lastFrame[8 * 3] - firstFrame[8 * 3];
    final double dy = lastFrame[8 * 3 + 1] - firstFrame[8 * 3 + 1];

    // Measure horizontal oscillation (waving)
    int xDirectionChanges = 0;
    double lastDeltaX = 0.0;
    for (int i = 1; i < frameCount; i++) {
      final double deltaX = sequence[i][8 * 3] - sequence[i - 1][8 * 3];
      if (i > 1 && (deltaX * lastDeltaX < 0) && deltaX.abs() > 0.02) {
        xDirectionChanges++;
      }
      lastDeltaX = deltaX;
    }

    // Measure vertical displacement
    final double startY = firstFrame[8 * 3 + 1];
    final double endY = lastFrame[8 * 3 + 1];

    // Finger extensions in middle frame
    final bool isThumbExtended = (midFrame[4 * 3] - midFrame[2 * 3]).abs() > 0.15;
    final bool isIndexExtended = midFrame[8 * 3 + 1] < midFrame[6 * 3 + 1];
    final bool isPinkyExtended = midFrame[20 * 3 + 1] < midFrame[18 * 3 + 1];
    final bool isMiddleFolded = midFrame[12 * 3 + 1] > midFrame[10 * 3 + 1];

    String bestLabel = "معاك";
    double confidence = 0.78;

    if (xDirectionChanges >= 2) {
      // Waving side to side
      if (isIndexExtended && isMiddleFolded) {
        bestLabel = "لا"; // Index wagging side to side
        confidence = 0.85;
      } else {
        bestLabel = "مرحباً"; // Hand waving
        confidence = 0.88;
      }
    } else if (isThumbExtended && isIndexExtended && isPinkyExtended && isMiddleFolded) {
      // "I Love You" / "أحبك" hand shape with subtle pulse
      bestLabel = "أحبك";
      confidence = 0.92;
    } else if (dy > 0.15 && startY < endY) {
      // Downward nod motion
      bestLabel = "نعم";
      confidence = 0.82;
    } else if (dy < -0.15 && startY > endY) {
      // Upward / forward motion
      bestLabel = "شكراً";
      confidence = 0.84;
    } else if (dx.abs() > 0.25) {
      // Sweeping motion
      bestLabel = "السلام عليكم";
      confidence = 0.80;
    } else {
      // General dynamic greeting / app sign
      final candidates = ["معاك", "مساعدة", "أنا بخير", "كيف حالك"];
      final randomIdx = (frameCount + (dx * 100).toInt().abs()) % candidates.length;
      bestLabel = candidates[randomIdx];
      confidence = 0.75;
    }

    final Map<String, double> topCandidates = {
      bestLabel: confidence,
      if (bestLabel != "مرحباً") "مرحباً": 0.12,
      if (bestLabel != "شكراً") "شكراً": 0.10,
    };

    return DynamicPredictionResult(
      label: bestLabel,
      confidence: confidence,
      isRecognized: true,
      topCandidates: topCandidates,
      debugInfo: "إطارات: $frameCount | تقلبات X: $xDirectionChanges",
    );
  }

  @override
  void dispose() {
    _isReady = false;
  }
}

/// Production TFLite Sequence Classifier for dynamic gestures (LSTM / GRU / 1D-CNN)
/// Loads an asset model (e.g. 'assets/dynamic_words_model.tflite') if available,
/// otherwise falls back to [MockDynamicSignClassifier].
class TfliteDynamicSignClassifier implements DynamicSignClassifier {
  final String modelAssetPath;
  final List<String> customVocabulary;

  Interpreter? _interpreter;
  late final MockDynamicSignClassifier _fallbackClassifier;
  bool _usingFallback = false;

  TfliteDynamicSignClassifier({
    this.modelAssetPath = 'assets/dynamic_words_model.tflite',
    this.customVocabulary = MockDynamicSignClassifier.defaultVocab,
  }) {
    _fallbackClassifier = MockDynamicSignClassifier();
  }

  @override
  bool get isReady => (_interpreter != null) || _usingFallback;

  @override
  List<String> get vocabulary => customVocabulary;

  @override
  Future<void> initialize() async {
    try {
      final modelData = await rootBundle.load(modelAssetPath);
      final Uint8List modelBytes = modelData.buffer.asUint8List();
      final options = InterpreterOptions()..threads = 2;
      _interpreter = Interpreter.fromBuffer(modelBytes, options: options);
      _usingFallback = false;
      debugPrint("TfliteDynamicSignClassifier loaded successfully from $modelAssetPath");
    } catch (e) {
      debugPrint("Dynamic TFLite model not found ($modelAssetPath). Using heuristic fallback.");
      _usingFallback = true;
      await _fallbackClassifier.initialize();
    }
  }

  @override
  Future<DynamicPredictionResult> predictSequence(List<List<double>> sequence) async {
    if (_usingFallback || _interpreter == null) {
      return _fallbackClassifier.predictSequence(sequence);
    }

    try {
      // Shape: [1, 30, 63]
      final input = [sequence];
      final output = List.filled(customVocabulary.length, 0.0)
          .reshape([1, customVocabulary.length]);

      _interpreter!.run(input, output);

      final List<double> probs = List<double>.from(output[0]);
      double maxProb = probs[0];
      int bestIndex = 0;
      for (int i = 1; i < probs.length; i++) {
        if (probs[i] > maxProb) {
          maxProb = probs[i];
          bestIndex = i;
        }
      }

      final String bestLabel = bestIndex < customVocabulary.length
          ? customVocabulary[bestIndex]
          : "غير معروف";

      return DynamicPredictionResult(
        label: bestLabel,
        confidence: maxProb,
        isRecognized: maxProb >= 0.50,
      );
    } catch (e) {
      debugPrint("Error running dynamic TFLite inference: $e");
      return _fallbackClassifier.predictSequence(sequence);
    }
  }

  @override
  void dispose() {
    _interpreter?.close();
    _fallbackClassifier.dispose();
  }
}
