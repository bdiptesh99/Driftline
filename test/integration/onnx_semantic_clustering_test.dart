import 'dart:io';

import 'package:driftline/inference/onnx_embeddings_adapter.dart';
import 'package:driftline/inference/similarity.dart';
import 'package:flutter_test/flutter_test.dart';

/// End-to-end ONNX check: requires the fetched model assets under
/// `assets/models/` (see `assets/models/README.md`). Skips cleanly when
/// the assets are absent, so CI without the model stays green.
void main() {
  test('ONNX embeddings separate similar from unrelated text', () async {
    final modelFile = File('assets/models/multilingual_minilm_l12_qint8.onnx');
    final tokenizerFile = File('assets/models/tokenizer.json');
    if (!modelFile.existsSync() || !tokenizerFile.existsSync()) {
      markTestSkipped(
        'ONNX model assets not present; run scripts/fetch_embedding_model.ps1 first.',
      );
      return;
    }

    final adapter = await loadOnnxOrFallbackAdapter(web: false);
    expect(
      adapter.isDense,
      isTrue,
      reason:
          'Expected dense ONNX adapter, got fallback: '
          '${adapter.fallbackReason}',
    );
    expect(adapter.engineLabel, 'ONNX');

    final first = await adapter.embed('Quiet morning walk by the ocean.');
    final similar = await adapter.embed(
      'A calm walk along the sea in the morning.',
    );
    final unrelated = await adapter.embed('Quarterly tax spreadsheet audit.');

    expect(first, isNotEmpty);
    expect(similar.length, first.length);
    expect(unrelated.length, first.length);
    final similarScore = cosineSimilarity(first, similar);
    final unrelatedScore = cosineSimilarity(first, unrelated);
    expect(similarScore, greaterThan(unrelatedScore));
    expect(similarScore, greaterThan(0.5));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
