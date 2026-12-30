import 'package:driftline/inference/onnx_embeddings_adapter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('loadOnnxOrFallbackAdapter', () {
    test('web always uses the deterministic fallback', () async {
      var loaderCalled = false;
      final adapter = await loadOnnxOrFallbackAdapter(
        web: true,
        loadTokenizer: (_) async {
          loaderCalled = true;
          return '{}';
        },
      );
      expect(loaderCalled, isFalse);
      expect(adapter.isDense, isFalse);
      expect(adapter.engineLabel, 'Fallback');
      expect(adapter.fallbackReason, contains('Web'));
    });

    test('tokenizer load failure falls back with a reason', () async {
      final adapter = await loadOnnxOrFallbackAdapter(
        web: false,
        loadTokenizer: (_) async => throw StateError('missing asset'),
      );
      expect(adapter.isDense, isFalse);
      expect(adapter.engineLabel, 'Fallback');
      expect(adapter.fallbackReason, isNotNull);
      expect(adapter.fallbackReason, isNotEmpty);
    });

    test('invalid tokenizer JSON falls back with a reason', () async {
      final adapter = await loadOnnxOrFallbackAdapter(
        web: false,
        loadTokenizer: (_) async => 'not json',
      );
      expect(adapter.isDense, isFalse);
      expect(adapter.fallbackReason, isNotNull);
    });

    test('session factory failure falls back with a reason', () async {
      final adapter = await loadOnnxOrFallbackAdapter(
        web: false,
        loadTokenizer: (_) async => 'not json',
        createSession: () async => throw StateError('no runtime'),
      );
      expect(adapter.isDense, isFalse);
      expect(adapter.fallbackReason, isNotNull);
    });
  });
}
