import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'deterministic_embeddings.dart';
import 'embedding_tokenizer.dart';
import 'embeddings_adapter.dart';
import 'onnx_embedding_runtime.dart';

const String onnxModelAsset =
    'assets/models/multilingual_minilm_l12_qint8.onnx';
const String onnxTokenizerAsset = 'assets/models/tokenizer.json';
const String onnxModelName = 'paraphrase-multilingual-MiniLM-L12-v2-qint8';
const String onnxEmbeddingVersion = '2';

/// Dense on-device ONNX embeddings adapter. Never makes network calls.
class OnnxEmbeddingsAdapter implements EmbeddingsAdapter {
  OnnxEmbeddingsAdapter({
    required this.model,
    this.modelName = onnxModelName,
    this.embeddingVersion = onnxEmbeddingVersion,
  });

  final OnnxEmbeddingModel model;

  @override
  final String modelName;

  @override
  final String embeddingVersion;

  @override
  String get engineLabel => 'ONNX';

  @override
  bool get isDense => true;

  @override
  String? get fallbackReason => null;

  @override
  Future<List<double>> embed(String text) => model.embed(text);

  @override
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

class _OrtTensorHandle implements OnnxTensorHandle {
  _OrtTensorHandle(this.value);

  final OrtValue value;

  @override
  String get id => value.id;

  @override
  List<int> get shape => value.shape;

  @override
  String get type => value.dataType.name;

  @override
  Future<List<dynamic>> readFlattened() => value.asFlattenedList();

  @override
  Future<void> dispose() => value.dispose();
}

/// Adapts `flutter_onnxruntime`'s platform-backed session to the pure-Dart
/// runtime contract used by [OnnxEmbeddingModel].
class OrtOnnxInferenceSession implements OnnxInferenceSession {
  OrtOnnxInferenceSession(this._session);

  final OrtSession _session;

  @override
  List<String> get inputNames => _session.inputNames;

  @override
  List<String> get outputNames => _session.outputNames;

  @override
  Future<OnnxTensorHandle> createInt64Tensor(
    List<int> values,
    List<int> shape,
  ) async {
    final tensor = await OrtValue.fromList(Int64List.fromList(values), shape);
    return _OrtTensorHandle(tensor);
  }

  @override
  Future<Map<String, OnnxTensorHandle>> run(
    Map<String, OnnxTensorHandle> inputs,
  ) async {
    final ortInputs = <String, OrtValue>{
      for (final entry in inputs.entries)
        entry.key: (entry.value as _OrtTensorHandle).value,
    };
    final outputs = await _session.run(ortInputs);
    return {
      for (final entry in outputs.entries)
        entry.key: _OrtTensorHandle(entry.value),
    };
  }

  @override
  Future<void> close() => _session.close();
}

typedef OnnxTokenizerLoader = Future<String> Function(String assetKey);
typedef OnnxSessionFactory = Future<OnnxInferenceSession> Function();

/// Loads the bundled ONNX model + tokenizer.
///
/// Returns [OnnxEmbeddingsAdapter] only when the native runtime and both
/// assets are available. Any failure returns a deterministic fallback adapter
/// carrying a short, non-sensitive [EmbeddingsAdapter.fallbackReason].
Future<EmbeddingsAdapter> loadOnnxOrFallbackAdapter({
  bool? web,
  OnnxTokenizerLoader? loadTokenizer,
  OnnxSessionFactory? createSession,
}) async {
  if (web ?? kIsWeb) {
    return DeterministicEmbeddingsAdapter(
      fallbackReason:
          'ONNX runtime is native-only; Web uses deterministic fallback.',
    );
  }
  try {
    final loader = loadTokenizer ?? rootBundle.loadString;
    final tokenizerJson = await loader(onnxTokenizerAsset);
    final tokenizer = XlmrTokenizerJson.fromJsonString(tokenizerJson);
    final session = createSession != null
        ? await createSession()
        : await _createNativeSession();
    final adapter = OnnxEmbeddingsAdapter(
      model: OnnxEmbeddingModel(session: session, tokenizer: tokenizer),
    );
    // Fail fast when the bundled graph is incompatible with the XLM-R
    // contract, so Settings reports the fallback before first capture.
    final required = ['input_ids', 'attention_mask'];
    final missing = required
        .where((name) => !session.inputNames.contains(name))
        .toList();
    if (missing.isNotEmpty) {
      await session.close();
      return DeterministicEmbeddingsAdapter(
        fallbackReason:
            'Bundled embedding model is missing inputs: ${missing.join(', ')}.',
      );
    }
    return adapter;
  } catch (_) {
    return DeterministicEmbeddingsAdapter(
      fallbackReason: 'On-device embedding model is unavailable; using deterministic fallback.',
    );
  }
}

Future<OnnxInferenceSession> _createNativeSession() async {
  final session = await OnnxRuntime().createSessionFromAsset(
    onnxModelAsset,
    options: OrtSessionOptions(intraOpNumThreads: 1),
  );
  return OrtOnnxInferenceSession(session);
}
