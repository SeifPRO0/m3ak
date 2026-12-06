import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'dynamic_sign_classifier.dart';
import 'karsl_label_map.dart';
import 'karsl_preprocessor.dart';
import 'karsl_feature_adapter.dart';

/// Temporal prediction smoother that applies sliding window consensus / Top-k voting.
class PredictionSmoother {
  final int windowSize;
  final List<DynamicPredictionResult> _history = [];

  PredictionSmoother({this.windowSize = 3});

  void reset() {
    _history.clear();
  }

  DynamicPredictionResult smooth(DynamicPredictionResult current) {
    if (!current.isRecognized) return current;

    _history.add(current);
    if (_history.length > windowSize) {
      _history.removeAt(0);
    }

    // Tally weighted votes by label
    final Map<String, double> voteWeights = {};
    final Map<String, int> voteCounts = {};

    for (final res in _history) {
      voteWeights[res.label] = (voteWeights[res.label] ?? 0.0) + res.confidence;
      voteCounts[res.label] = (voteCounts[res.label] ?? 0) + 1;
    }

    String bestLabel = current.label;
    double maxWeight = -1.0;

    voteWeights.forEach((label, weight) {
      if (weight > maxWeight) {
        maxWeight = weight;
        bestLabel = label;
      }
    });

    final int bestCount = voteCounts[bestLabel] ?? 1;
    final double smoothedConfidence = maxWeight / bestCount;

    return DynamicPredictionResult(
      label: bestLabel,
      confidence: smoothedConfidence,
      isRecognized: smoothedConfidence >= 0.30,
      topCandidates: current.topCandidates,
      debugInfo: "تصويت: $bestCount/$windowSize | ثقة: ${(smoothedConfidence * 100).toStringAsFixed(1)}%",
    );
  }
}

/// Standalone, offline-first implementation of the trained Sign1DCNNv2 model
/// achieved 63.43% Top-1 and 77.78% Top-3 accuracy on KArSL_Daily_256.
class KArsl1DCNNClassifier implements DynamicSignClassifier {
  final String modelAssetPath;
  final String scalerAssetPath;
  final String labelMapAssetPath;

  bool _isReady = false;
  final KArslFeatureAdapter _adapter = KArslFeatureAdapter();
  final PredictionSmoother _smoother = PredictionSmoother(windowSize: 3);

  // Scaler stats
  List<double> _mean = [];
  List<double> _std = [];
  int _seqLen = 48;

  // Layer weights & biases
  // Layer 1: Conv1D (128, 256, 5) + Bias (128)
  late Float32List _w1;
  late Float32List _b1;

  // Layer 2: Conv1D (192, 128, 3) + Bias (192)
  late Float32List _w2;
  late Float32List _b2;

  // Layer 3: Linear (128, 192) + Bias (128)
  late Float32List _w3;
  late Float32List _b3;

  // Layer 4: Linear (27, 128) + Bias (27)
  late Float32List _w4;
  late Float32List _b4;

  KArsl1DCNNClassifier({
    this.modelAssetPath = 'assets/karsl_dynamic_model.bin',
    this.scalerAssetPath = 'assets/karsl_scaler_stats.json',
    this.labelMapAssetPath = 'assets/karsl_label_map.json',
  });

  @override
  bool get isReady => _isReady;

  @override
  List<String> get vocabulary => KArslLabelMap.arabicVocabulary;

  @override
  Future<void> initialize() async {
    if (_isReady) return;

    try {
      // 1. Load label map
      await KArslLabelMap.load(assetPath: labelMapAssetPath);

      // 2. Load scaler stats
      final scalerStr = await rootBundle.loadString(scalerAssetPath);
      final scalerJson = jsonDecode(scalerStr) as Map<String, dynamic>;
      _seqLen = scalerJson['seq_len'] as int? ?? 48;
      _mean = (scalerJson['mean'] as List).map((e) => (e as num).toDouble()).toList();
      _std = (scalerJson['std'] as List).map((e) => (e as num).toDouble()).toList();

      // 3. Load fused binary weights
      final ByteData byteData = await rootBundle.load(modelAssetPath);
      _loadBinaryWeights(byteData);

      _isReady = true;
      debugPrint("KArsl1DCNNClassifier loaded successfully! (seqLen: $_seqLen, classes: ${KArslLabelMap.classes.length})");
    } catch (e, stack) {
      debugPrint("Error initializing KArsl1DCNNClassifier: $e\n$stack");
      _isReady = false;
    }
  }

  void _loadBinaryWeights(ByteData byteData) {
    int offset = 0;
    // Magic 4 bytes
    final m0 = byteData.getUint8(offset++);
    final m1 = byteData.getUint8(offset++);
    final m2 = byteData.getUint8(offset++);
    final m3 = byteData.getUint8(offset++);
    final magic = String.fromCharCodes([m0, m1, m2, m3]);
    if (magic != "M3AK") {
      throw FormatException("Invalid model binary format: expected M3AK, got $magic");
    }

    final version = byteData.getUint32(offset, Endian.little);
    offset += 4;
    debugPrint("Loading M3AK model version $version");

    // Layer 1 dims: 128, 256, 5, 128
    final outC1 = byteData.getUint32(offset, Endian.little); offset += 4;
    final inC1 = byteData.getUint32(offset, Endian.little); offset += 4;
    final k1 = byteData.getUint32(offset, Endian.little); offset += 4;
    final bLen1 = byteData.getUint32(offset, Endian.little); offset += 4;

    final w1Count = outC1 * inC1 * k1;
    _w1 = Float32List.view(byteData.buffer, byteData.offsetInBytes + offset, w1Count);
    offset += w1Count * 4;
    _b1 = Float32List.view(byteData.buffer, byteData.offsetInBytes + offset, bLen1);
    offset += bLen1 * 4;

    // Layer 2 dims: 192, 128, 3, 192
    final outC2 = byteData.getUint32(offset, Endian.little); offset += 4;
    final inC2 = byteData.getUint32(offset, Endian.little); offset += 4;
    final k2 = byteData.getUint32(offset, Endian.little); offset += 4;
    final bLen2 = byteData.getUint32(offset, Endian.little); offset += 4;

    final w2Count = outC2 * inC2 * k2;
    _w2 = Float32List.view(byteData.buffer, byteData.offsetInBytes + offset, w2Count);
    offset += w2Count * 4;
    _b2 = Float32List.view(byteData.buffer, byteData.offsetInBytes + offset, bLen2);
    offset += bLen2 * 4;

    // Layer 3 dims: 128, 192, 128
    final outC3 = byteData.getUint32(offset, Endian.little); offset += 4;
    final inC3 = byteData.getUint32(offset, Endian.little); offset += 4;
    final bLen3 = byteData.getUint32(offset, Endian.little); offset += 4;

    final w3Count = outC3 * inC3;
    _w3 = Float32List.view(byteData.buffer, byteData.offsetInBytes + offset, w3Count);
    offset += w3Count * 4;
    _b3 = Float32List.view(byteData.buffer, byteData.offsetInBytes + offset, bLen3);
    offset += bLen3 * 4;

    // Layer 4 dims: 27, 128, 27
    final outC4 = byteData.getUint32(offset, Endian.little); offset += 4;
    final inC4 = byteData.getUint32(offset, Endian.little); offset += 4;
    final bLen4 = byteData.getUint32(offset, Endian.little); offset += 4;

    final w4Count = outC4 * inC4;
    _w4 = Float32List.view(byteData.buffer, byteData.offsetInBytes + offset, w4Count);
    offset += w4Count * 4;
    _b4 = Float32List.view(byteData.buffer, byteData.offsetInBytes + offset, bLen4);
  }

  /// GELU activation approximation matching PyTorch GELU:
  /// 0.5 * x * (1 + tanh(sqrt(2 / pi) * (x + 0.044715 * x^3)))
  @pragma('vm:prefer-inline')
  static double _gelu(double x) {
    const double sqrt2OverPi = 0.7978845608028654;
    final double inner = sqrt2OverPi * (x + 0.044715 * x * x * x);
    // tanh(inner) = 1 - 2 / (exp(2*inner) + 1)
    final double th = (inner > 15.0)
        ? 1.0
        : (inner < -15.0)
            ? -1.0
            : (exp(2 * inner) - 1) / (exp(2 * inner) + 1);
    return 0.5 * x * (1.0 + th);
  }

  @override
  Future<DynamicPredictionResult> predictSequence(List<List<double>> sequence) async {
    if (!_isReady || sequence.isEmpty) {
      return DynamicPredictionResult.empty();
    }

    try {
      // 1. Adapter: Ensure each frame has 256 features
      _adapter.reset();
      final List<List<double>> adaptedSeq = [];
      for (final frame in sequence) {
        adaptedSeq.add(_adapter.adaptFrame(frame));
      }

      // 2. Preprocess: Resample to 48 frames, standardize, and blend per-sequence norm
      final List<List<double>> preprocessed = KArslPreprocessor.preprocess(
        adaptedSeq,
        mean: _mean,
        std: _std,
        targetLen: _seqLen,
      );

      // 3. Forward pass of Sign1DCNNv2
      final probs = evaluateForward(preprocessed);

      // 4. Extract Top-3 candidates
      final List<int> sortedIndices = List.generate(probs.length, (i) => i);
      sortedIndices.sort((a, b) => probs[b].compareTo(probs[a]));

      final int topIdx = sortedIndices[0];
      final double topProb = probs[topIdx];
      final String topArabicLabel = KArslLabelMap.getArabicNameByIndex(topIdx);

      final Map<String, double> topCandidates = {};
      for (int i = 0; i < min(3, sortedIndices.length); i++) {
        final idx = sortedIndices[i];
        final name = KArslLabelMap.getArabicNameByIndex(idx);
        topCandidates[name] = probs[idx];
      }

      final rawResult = DynamicPredictionResult(
        label: topArabicLabel,
        confidence: topProb,
        isRecognized: topProb >= 0.28,
        topCandidates: topCandidates,
        debugInfo: "كود: ${KArslLabelMap.classes[topIdx].id} | ثقة: ${(topProb * 100).toStringAsFixed(1)}%",
      );

      // Apply sliding-window consensus voting
      return _smoother.smooth(rawResult);
    } catch (e) {
      debugPrint("KArsl1DCNNClassifier prediction error: $e");
      return DynamicPredictionResult.empty();
    }
  }

  /// Evaluates the forward pass of Sign1DCNNv2 on a (48, 256) preprocessed sequence.
  /// Returns a `List<double>` of 27 softmax probabilities.
  List<double> evaluateForward(List<List<double>> input48x256) {
    const int inChannels = 256;
    const int tSteps = 48;

    // Transpose (48, 256) -> (256, 48) in a flat array for fast cache locality
    final Float32List xIn = Float32List(inChannels * tSteps);
    for (int t = 0; t < tSteps; t++) {
      final frame = input48x256[t];
      for (int c = 0; c < inChannels; c++) {
        xIn[c * tSteps + t] = frame[c];
      }
    }

    // ── Layer 1: Conv1D (128, 256, 5) with padding=2 ──
    // Output: (128, 48)
    const int outC1 = 128;
    const int k1 = 5;
    const int pad1 = 2;
    final Float32List conv1 = Float32List(outC1 * tSteps);

    for (int oc = 0; oc < outC1; oc++) {
      final double bias = _b1[oc];
      final int ocWeightOffset = oc * (inChannels * k1);

      for (int t = 0; t < tSteps; t++) {
        double sum = bias;
        for (int k = 0; k < k1; k++) {
          final int inT = t + k - pad1;
          if (inT >= 0 && inT < tSteps) {
            final int kWeightOffset = ocWeightOffset + k;
            for (int ic = 0; ic < inChannels; ic++) {
              final double w = _w1[kWeightOffset + ic * k1];
              final double val = xIn[ic * tSteps + inT];
              sum += w * val;
            }
          }
        }
        conv1[oc * tSteps + t] = _gelu(sum);
      }
    }

    // ── MaxPool1d(kernel_size=2, stride=2) ──
    // Output: (128, 24)
    const int tStepsPool1 = 24;
    final Float32List pool1 = Float32List(outC1 * tStepsPool1);

    for (int oc = 0; oc < outC1; oc++) {
      final int srcOffset = oc * tSteps;
      final int dstOffset = oc * tStepsPool1;
      for (int t = 0; t < tStepsPool1; t++) {
        final double v0 = conv1[srcOffset + t * 2];
        final double v1 = conv1[srcOffset + t * 2 + 1];
        pool1[dstOffset + t] = v0 > v1 ? v0 : v1;
      }
    }

    // ── Layer 2: Conv1D (192, 128, 3) with padding=1 ──
    // Output: (192, 24)
    const int outC2 = 192;
    const int k2 = 3;
    const int pad2 = 1;
    final Float32List conv2 = Float32List(outC2 * tStepsPool1);

    for (int oc = 0; oc < outC2; oc++) {
      final double bias = _b2[oc];
      final int ocWeightOffset = oc * (outC1 * k2);

      for (int t = 0; t < tStepsPool1; t++) {
        double sum = bias;
        for (int k = 0; k < k2; k++) {
          final int inT = t + k - pad2;
          if (inT >= 0 && inT < tStepsPool1) {
            final int kWeightOffset = ocWeightOffset + k;
            for (int ic = 0; ic < outC1; ic++) {
              final double w = _w2[kWeightOffset + ic * k2];
              final double val = pool1[ic * tStepsPool1 + inT];
              sum += w * val;
            }
          }
        }
        conv2[oc * tStepsPool1 + t] = _gelu(sum);
      }
    }

    // ── AdaptiveAvgPool1d(1) -> Flatten -> (192,) ──
    final Float32List avgPool = Float32List(outC2);
    for (int oc = 0; oc < outC2; oc++) {
      double sum = 0.0;
      final int offset = oc * tStepsPool1;
      for (int t = 0; t < tStepsPool1; t++) {
        sum += conv2[offset + t];
      }
      avgPool[oc] = sum / tStepsPool1;
    }

    // ── Layer 3: Linear (192 -> 128) + GELU ──
    const int outC3 = 128;
    final Float32List fc1 = Float32List(outC3);

    for (int oc = 0; oc < outC3; oc++) {
      double sum = _b3[oc];
      final int weightOffset = oc * outC2;
      for (int ic = 0; ic < outC2; ic++) {
        sum += _w3[weightOffset + ic] * avgPool[ic];
      }
      fc1[oc] = _gelu(sum);
    }

    // ── Layer 4: Linear (128 -> 27) -> Logits ──
    const int numClasses = 27;
    final Float32List logits = Float32List(numClasses);

    for (int oc = 0; oc < numClasses; oc++) {
      double sum = _b4[oc];
      final int weightOffset = oc * outC3;
      for (int ic = 0; ic < outC3; ic++) {
        sum += _w4[weightOffset + ic] * fc1[ic];
      }
      logits[oc] = sum;
    }

    // ── Softmax ──
    double maxLogit = logits[0];
    for (int i = 1; i < numClasses; i++) {
      if (logits[i] > maxLogit) maxLogit = logits[i];
    }

    double sumExp = 0.0;
    final List<double> probs = List<double>.filled(numClasses, 0.0);
    for (int i = 0; i < numClasses; i++) {
      final double e = exp(logits[i] - maxLogit);
      probs[i] = e;
      sumExp += e;
    }

    for (int i = 0; i < numClasses; i++) {
      probs[i] /= sumExp;
    }

    return probs;
  }

  @override
  void dispose() {
    _isReady = false;
  }
}
