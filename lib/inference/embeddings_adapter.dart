import 'dart:typed_data';

/// Embedding adapter contract for on-device inference.
///
/// Every stored vector is keyed by [modelName] and [embeddingVersion] so a
/// model can be swapped or upgraded without changing raw thought storage.
abstract class EmbeddingsAdapter {
  String get modelName;
  String get embeddingVersion;

  /// Human-readable active engine reported in Settings (`ONNX` / `Fallback`).
  String get engineLabel => 'Fallback';

  /// Whether this adapter produces dense semantic vectors (ONNX).
  bool get isDense => false;

  /// Why the fallback engine is active, if applicable.
  String? get fallbackReason => null;

  /// Embed a single piece of text into a local vector. No network calls.
  Future<List<double>> embed(String text);

  /// Embed a corpus, allowing corpus-aware deterministic adapters (TF-IDF).
  ///
  /// The default implementation delegates to [embed] for each document.
  Future<Map<String, List<double>>> embedCorpus(
    Map<String, String> documents,
  ) async {
    final result = <String, List<double>>{};
    for (final entry in documents.entries) {
      result[entry.key] = await embed(entry.value);
    }
    return result;
  }
}

class EmbeddedVector {
  const EmbeddedVector({
    required this.values,
    required this.modelName,
    required this.embeddingVersion,
  });

  final List<double> values;
  final String modelName;
  final String embeddingVersion;
}

class EmbeddingRecord {
  const EmbeddingRecord({
    required this.thoughtId,
    required this.modelName,
    required this.embeddingVersion,
    required this.dimensions,
    required this.vector,
  });

  final String thoughtId;
  final String modelName;
  final String embeddingVersion;
  final int dimensions;

  /// Raw little-endian Float32 bytes stored in `thought_embeddings.vector`.
  final Uint8List vector;
}
