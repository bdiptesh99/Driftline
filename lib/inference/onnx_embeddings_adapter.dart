import 'embeddings_adapter.dart';

/// Boundary for a future on-device ONNX embeddings model.
///
/// Phase 1 does not ship or run an ONNX runtime. Keeping the contract here
/// makes the swap explicit: any future adapter must remain local, report its
/// `model_name` and `embedding_version`, and never make default network calls.
class OnnxEmbeddingsAdapter implements EmbeddingsAdapter {
  OnnxEmbeddingsAdapter({
    required this.modelPath,
    this.modelName = 'onnx-local',
    this.embeddingVersion = 'unversioned',
  });

  final String modelPath;

  @override
  final String modelName;

  @override
  final String embeddingVersion;

  @override
  List<double> embed(String text) {
    throw UnsupportedError(
      'On-device ONNX embeddings are not enabled in Phase 1. '
      'Use the deterministic local fallback.',
    );
  }

  @override
  Map<String, List<double>> embedCorpus(Map<String, String> documents) {
    return {
      for (final entry in documents.entries) entry.key: embed(entry.value),
    };
  }
}
