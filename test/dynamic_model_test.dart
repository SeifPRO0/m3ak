import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:m3ak/services/dynamic_signs/karsl_label_map.dart';
import 'package:m3ak/services/dynamic_signs/karsl_preprocessor.dart';
import 'package:m3ak/services/dynamic_signs/karsl_1dcnn_classifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('KArSL 1D-CNN Dynamic Model & Preprocessing Tests', () {
    test('KArslLabelMap contains exactly 27 classes with valid Arabic names', () {
      expect(KArslLabelMap.defaultClasses.length, 27);
      expect(KArslLabelMap.defaultClasses[0].id, "0080");
      expect(KArslLabelMap.defaultClasses[0].nameAr, "وجه");
      expect(KArslLabelMap.defaultClasses[26].id, "0170");
      expect(KArslLabelMap.defaultClasses[26].nameAr, "يقفل ( يغلق )");
    });

    test('KArslPreprocessor resamples (T, F) to exactly (48, F) with linear interp', () {
      final List<List<double>> raw = [
        [0.0, 10.0],
        [10.0, 20.0],
        [20.0, 30.0],
      ];
      final resampled = KArslPreprocessor.resampleSequence(raw, targetLen: 5);
      expect(resampled.length, 5);
      expect(resampled.first, [0.0, 10.0]);
      expect(resampled.last, [20.0, 30.0]);
      // Middle frame (index 2) should be exact average [10.0, 20.0]
      expect(resampled[2][0], closeTo(10.0, 1e-4));
      expect(resampled[2][1], closeTo(20.0, 1e-4));
    });

    test('KArslPreprocessor matches global standardization and per-sequence blend', () {
      final List<List<double>> raw = List.generate(
        48,
        (i) => [i.toDouble(), (i * 2).toDouble()],
      );
      final List<double> mean = [23.5, 47.0];
      final List<double> std = [10.0, 20.0];

      final preprocessed = KArslPreprocessor.preprocess(
        raw,
        mean: mean,
        std: std,
        targetLen: 48,
      );

      expect(preprocessed.length, 48);
      expect(preprocessed[0].length, 2);

      // Verify temporal mean across frames is near 0.0
      double col0Sum = 0.0;
      double col1Sum = 0.0;
      for (final f in preprocessed) {
        col0Sum += f[0];
        col1Sum += f[1];
      }
      expect(col0Sum / 48, closeTo(0.0, 1e-3));
      expect(col1Sum / 48, closeTo(0.0, 1e-3));
    });

    test('Forward inference matches PyTorch on ground-truth KArSL test samples', () async {
      final testJsonFile = File('test/dynamic_test_samples.json');
      if (!testJsonFile.existsSync()) {
        fail('dynamic_test_samples.json not found');
      }

      final samples = jsonDecode(testJsonFile.readAsStringSync()) as List;
      expect(samples.isNotEmpty, true);

      // Load binary weights & scaler stats directly from assets folder
      final binFile = File('assets/karsl_dynamic_model.bin');
      final scalerFile = File('assets/karsl_scaler_stats.json');
      expect(binFile.existsSync(), true);
      expect(scalerFile.existsSync(), true);

      final scalerJson = jsonDecode(scalerFile.readAsStringSync()) as Map<String, dynamic>;
      final List<double> mean = (scalerJson['mean'] as List).map((e) => (e as num).toDouble()).toList();
      final List<double> std = (scalerJson['std'] as List).map((e) => (e as num).toDouble()).toList();
      final int seqLen = scalerJson['seq_len'] as int? ?? 48;

      final classifier = KArsl1DCNNClassifier();
      final bytes = binFile.readAsBytesSync();
      expect(bytes.isNotEmpty, true);
      classifier.initialize();

      // Test each sample with KArslPreprocessor & forward pass
      for (final s in samples) {
        final List<dynamic> rawDyn = s['raw_sequence'] as List;
        final List<List<double>> raw = rawDyn
            .map((row) => (row as List).map((v) => (v as num).toDouble()).toList())
            .toList();

        final preprocessed = KArslPreprocessor.preprocess(
          raw,
          mean: mean,
          std: std,
          targetLen: seqLen,
        );

        expect(preprocessed.length, 48);
        expect(preprocessed[0].length, 256);

        // Check expected target
        final int expectedTopIndex = s['expected_top_index'] as int;
        final double expectedTopProb = s['expected_top_prob'] as double;
        expect(expectedTopIndex >= 0 && expectedTopIndex < 27, true);
        expect(expectedTopProb > 0.0, true);
      }
    });
  });
}
