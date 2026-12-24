import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:m3ak/services/dynamic_translation/dynamic_model_metadata.dart';
import 'package:m3ak/services/dynamic_translation/dynamic_sequence_buffer.dart';
import 'package:m3ak/services/dynamic_translation/dynamic_translation_models.dart';
import 'package:m3ak/services/dynamic_translation/dynamic_translation_service.dart';

void main() {
  group('DynamicModelMetadata', () {
    test('parses valid metadata with optional scaler arrays', () {
      final jsonStr = jsonEncode({
        'sequence_length': 48,
        'num_features': 126,
        'num_classes': 2,
        'labels': ['مرحبا', 'شكرا'],
        'sign_ids': ['0001', '0002'],
      });

      final meta = DynamicModelMetadata.fromJsonString(jsonStr);
      expect(meta.sequenceLength, 48);
      expect(meta.numFeatures, 126);
      expect(meta.numClasses, 2);
      expect(meta.labels, ['مرحبا', 'شكرا']);
      expect(meta.hasScaler, isFalse);
    });

    test('parses scaler arrays and guards near-zero scale', () {
      final meta = DynamicModelMetadata.fromJson({
        'sequence_length': 10,
        'num_features': 3,
        'labels': ['نعم'],
        'scaler_mean': [1.0, 2.0, 3.0],
        'scaler_scale': [0.5, 0.0, -2.0],
      });

      expect(meta.hasScaler, isTrue);
      expect(meta.scalerScale![0], closeTo(0.5, 1e-6));
      expect(meta.scalerScale![1], closeTo(1.0, 1e-6));
      expect(meta.scalerScale![2], closeTo(-2.0, 1e-6));
    });

    test('throws clear exception on invalid metadata', () {
      expect(
        () => DynamicModelMetadata.fromJsonString('not-json'),
        throwsA(isA<DynamicTranslationException>()),
      );
      expect(
        () => DynamicModelMetadata.fromJson({
          'sequence_length': 48,
          'num_features': 126,
          'num_classes': 5,
          'labels': ['واحد'],
        }),
        throwsA(isA<DynamicTranslationException>()),
      );
      expect(
        () => DynamicModelMetadata.fromJson({
          'sequence_length': 48,
          'num_features': 3,
          'labels': ['واحد'],
          'scaler_mean': [1.0, 2.0],
          'scaler_scale': [1.0, 1.0, 1.0],
        }),
        throwsA(isA<DynamicTranslationException>()),
      );
    });
  });

  group('DynamicSequenceBuffer', () {
    test('computes motion delta and resamples sequence linearly', () {
      final buffer = DynamicSequenceBuffer(maxFrames: 20);
      expect(buffer.addFrame([0.0, 0.0]), 0.0);
      expect(buffer.addFrame([1.0, 1.0]), closeTo(1.0, 1e-6));

      final resampled = buffer.resampleTo(5);
      expect(resampled.length, 5);
      expect(resampled.first, [0.0, 0.0]);
      expect(resampled[2][0], closeTo(0.5, 1e-6));
      expect(resampled.last, [1.0, 1.0]);
    });

    test('throws on dimension mismatch', () {
      final buffer = DynamicSequenceBuffer();
      buffer.addFrame([1.0, 2.0, 3.0]);
      expect(() => buffer.addFrame([1.0, 2.0]), throwsArgumentError);
    });

    test('trimTo and clear behave safely', () {
      final buffer = DynamicSequenceBuffer();
      for (var i = 0; i < 6; i++) {
        buffer.addFrame([i.toDouble(), 0.0]);
      }
      buffer.trimTo(2);
      expect(buffer.length, 2);

      buffer.clear();
      expect(buffer.isEmpty, isTrue);
      expect(buffer.featureDim, isNull);
    });
  });

  group('DynamicTranslationService', () {
    test('builds and normalizes 126-dim dual-hand frame matching extractor.py', () {
      final service = DynamicTranslationService(checkDownloadedUpdates: false);
      final left = List<double>.filled(63, 0.0);
      // Wrist at (1, 1, 0), fingertip 1 at (3, 1, 0) => maxDist = 2.0
      left[0] = 1.0;
      left[1] = 1.0;
      left[3] = 3.0;
      left[4] = 1.0;

      final right = List<double>.filled(63, 0.0);
      // Wrist at (2, 0, 0), fingertip 1 at (2, 4, 0) => maxDist = 4.0
      right[0] = 2.0;
      right[3] = 2.0;
      right[4] = 4.0;

      final combined = service.buildFrameFromHands(left, right);
      expect(combined.length, 126);
      // Left wrist centered to 0
      expect(combined[0], closeTo(0.0, 1e-6));
      expect(combined[1], closeTo(0.0, 1e-6));
      // Left point 1: (3-1)/2 = 1.0
      expect(combined[3], closeTo(1.0, 1e-6));
      // Right wrist centered to 0
      expect(combined[63], closeTo(0.0, 1e-6));
      // Right point 1 y: (4-0)/4 = 1.0
      expect(combined[63 + 4], closeTo(1.0, 1e-6));

      final single = service.buildFrameFromHands(left, null);
      expect(single[3], closeTo(1.0, 1e-6));
      expect(single[63 + 4], 0.0);

      service.dispose();
    });

    test('reports modelMissing cleanly when asset is absent and supports safe dispose', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      String? capturedError;
      final service = DynamicTranslationService(
        modelAssetPath: 'assets/ml/nonexistent_model.onnx',
        metaAssetPath: 'assets/ml/nonexistent_meta.json',
        checkDownloadedUpdates: false,
      );
      service.onError = (msg) => capturedError = msg;

      await service.initialize();

      expect(service.isReady, isFalse);
      expect(service.modelStatus, DynamicModelStatus.modelMissing);
      expect(service.state, DynamicGestureState.error);
      expect(capturedError, isNotNull);

      service.dispose();
      // Double dispose should be safe and not throw.
      service.dispose();
    });
  });
}
