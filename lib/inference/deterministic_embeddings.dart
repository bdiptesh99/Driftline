import 'dart:math' as math;
import 'dart:typed_data';

import 'embeddings_adapter.dart';
import 'similarity.dart';

/// Phase 1 deterministic TF-IDF fallback. Zero network calls.
///
/// [embed] produces a stable, fixed-width hashed token vector for a single
/// document; [embedCorpus] fits a TF-IDF vocabulary across the corpus so
/// similarity, clustering and edge rules exactly follow the archived reference
/// rules. Both are local and reproducible.
class DeterministicEmbeddingsAdapter extends EmbeddingsAdapter {
  DeterministicEmbeddingsAdapter({this.fallbackReason});

  static const int hashedDimensions = 64;

  @override
  String get modelName => 'phase1-deterministic-tfidf';

  @override
  String get embeddingVersion => inferenceVersionString;

  static const String inferenceVersionString = 'v0-rules-1';

  @override
  final String? fallbackReason;

  @override
  Future<List<double>> embed(String text) async => embedSync(text);

  /// Synchronous deterministic hash embedding for internal/unit use.
  List<double> embedSync(String text) {
    final values = List<double>.filled(hashedDimensions, 0.0);
    for (final token in tokenize(text)) {
      final bucket = _stableHash(token) % hashedDimensions;
      values[bucket] += 1.0;
    }
    final norm = math.sqrt(
      values.fold<double>(0, (sum, value) => sum + value * value),
    );
    if (norm == 0.0) return values;
    return [for (final value in values) roundTo(value / norm, 6)];
  }

  /// Embeds a corpus into TF-IDF vectors aligned to a sorted vocabulary.
  ///
  /// The returned map preserves document ids; [vocabulary] is sorted so the
  /// stored Float32 blobs are deterministic across platforms.
  CorpusEmbeddingResult embedCorpusWithVocabulary(
    Map<String, String> documents,
  ) {
    final index = SimilarityIndex(documents);
    final vocabulary = index.idf.keys.toList()..sort();
    final vectors = <String, List<double>>{};
    for (final id in documents.keys) {
      final vector = index.vectors[id] ?? const <String, double>{};
      vectors[id] = [for (final term in vocabulary) vector[term] ?? 0.0];
    }
    return CorpusEmbeddingResult(vocabulary: vocabulary, vectors: vectors);
  }

  /// Embeds a corpus into fixed-width vectors for storage by vocabulary order.
  ///
  /// The float vectors preserve TF-IDF weights; dimension count is the
  /// vocabulary size of the current corpus so blobs remain self-describing.
  @override
  Future<Map<String, List<double>>> embedCorpus(
    Map<String, String> documents,
  ) async {
    return embedCorpusWithVocabulary(documents).vectors;
  }

  int _stableHash(String token) {
    // FNV-1a 32-bit, stable across VM and JS.
    var hash = 0x811c9dc5;
    for (final code in token.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash;
  }
}

class CorpusEmbeddingResult {
  const CorpusEmbeddingResult({
    required this.vocabulary,
    required this.vectors,
  });

  final List<String> vocabulary;
  final Map<String, List<double>> vectors;
}

EmbeddingRecord encodeEmbeddingRecord({
  required String thoughtId,
  required String modelName,
  required String embeddingVersion,
  required List<double> values,
}) {
  final data = ByteData(values.length * 4);
  for (var i = 0; i < values.length; i++) {
    data.setFloat32(i * 4, values[i], Endian.little);
  }
  return EmbeddingRecord(
    thoughtId: thoughtId,
    modelName: modelName,
    embeddingVersion: embeddingVersion,
    dimensions: values.length,
    vector: data.buffer.asUint8List(),
  );
}

List<double> decodeEmbeddingVector(List<int> bytes) {
  final data = ByteData.sublistView(Uint8List.fromList(bytes));
  final count = bytes.length ~/ 4;
  return [
    for (var i = 0; i < count; i++) data.getFloat32(i * 4, Endian.little),
  ];
}
