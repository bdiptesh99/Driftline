import 'dart:math' as math;

import 'embedding_tokenizer.dart';

const int xlmrMaxTokens = 128;
const int onnxEmbeddingDimensions = 384;

const int xlmrBosId = 0;
const int xlmrPadId = 1;
const int xlmrEosId = 2;
const int xlmrUnkId = 3;

/// Validates the XLM-R special token ids expected by the ONNX embedding model.
void validateXlmrSpecialIds({
  required int bosId,
  required int padId,
  required int eosId,
  required int unkId,
}) {
  if (bosId != xlmrBosId ||
      padId != xlmrPadId ||
      eosId != xlmrEosId ||
      unkId != xlmrUnkId) {
    throw FormatException(
      'Unexpected XLM-R tokenizer special ids: '
      'bos=$bosId pad=$padId eos=$eosId unk=$unkId '
      '(expected 0/1/2/3).',
    );
  }
}

/// Maps raw SentencePiece ids to XLM-R vocabulary ids.
///
/// XLM-R's Fairseq dictionary shifted non-special SentencePiece ids by +1 and
/// moved SentencePiece's unk/bos/eos onto the XLM-R special ids.
int xlmrIdFromSentencePieceId(int id) {
  if (id == 0) return xlmrUnkId;
  if (id == 1) return xlmrBosId;
  if (id == 2) return xlmrEosId;
  return id + 1;
}

/// Attention-masked mean pooling followed by L2 normalization.
List<double> meanPoolAndL2Normalize({
  required List<double> hiddenStates,
  required List<int> attentionMask,
  required int dimensions,
}) {
  if (dimensions <= 0) {
    throw ArgumentError.value(dimensions, 'dimensions', 'must be positive');
  }
  if (hiddenStates.length != attentionMask.length * dimensions) {
    throw ArgumentError(
      'Hidden state length ${hiddenStates.length} does not match '
      '${attentionMask.length} tokens x $dimensions dimensions.',
    );
  }
  final pooled = List<double>.filled(dimensions, 0.0);
  var attended = 0;
  for (var token = 0; token < attentionMask.length; token++) {
    if (attentionMask[token] == 0) continue;
    attended++;
    final offset = token * dimensions;
    for (var d = 0; d < dimensions; d++) {
      pooled[d] += hiddenStates[offset + d];
    }
  }
  if (attended == 0) return pooled;
  for (var d = 0; d < dimensions; d++) {
    pooled[d] /= attended;
  }
  return l2Normalize(pooled);
}

List<double> l2Normalize(List<double> values) {
  var sumSquares = 0.0;
  for (final value in values) {
    sumSquares += value * value;
  }
  if (sumSquares <= 0.0) return List<double>.filled(values.length, 0.0);
  final norm = math.sqrt(sumSquares);
  return [for (final value in values) value / norm];
}

class OnnxEmbeddingException implements Exception {
  const OnnxEmbeddingException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() =>
      'OnnxEmbeddingException: $message${cause == null ? '' : ' ($cause)'}';
}

/// Thin tensor interface so pooling/inference logic is testable without native
/// ONNX Runtime bindings.
abstract class OnnxTensorHandle {
  String get id;
  List<int> get shape;
  String get type;

  Future<List<dynamic>> readFlattened();
  Future<void> dispose();
}

abstract class OnnxInferenceSession {
  List<String> get inputNames;
  List<String> get outputNames;

  Future<OnnxTensorHandle> createInt64Tensor(List<int> values, List<int> shape);
  Future<Map<String, OnnxTensorHandle>> run(
    Map<String, OnnxTensorHandle> inputs,
  );
  Future<void> close();
}

/// Runs the XLM-R tokenizer + pooled embedding graph over a session.
class OnnxEmbeddingModel {
  OnnxEmbeddingModel({
    required this.session,
    required this.tokenizer,
    this.dimensions = onnxEmbeddingDimensions,
  });

  final OnnxInferenceSession session;
  final EmbeddingTokenizer tokenizer;
  final int dimensions;

  Future<List<double>> embed(String text) async {
    final TokenizedInput input;
    try {
      input = tokenizer.encode(text);
    } catch (error) {
      throw OnnxEmbeddingException(
        'Could not tokenize text for the embedding model.',
        cause: error,
      );
    }
    if (input.ids.isEmpty || input.ids.length != input.attentionMask.length) {
      throw const OnnxEmbeddingException(
        'Tokenizer returned mismatched or empty input tensors.',
      );
    }
    if (input.ids.length > xlmrMaxTokens) {
      throw const OnnxEmbeddingException(
        'Tokenizer exceeded the $xlmrMaxTokens token limit.',
      );
    }

    final requiredInputs = ['input_ids', 'attention_mask'];
    for (final name in requiredInputs) {
      if (!session.inputNames.contains(name)) {
        throw OnnxEmbeddingException(
          'ONNX graph is missing required input "$name" '
          '(found ${session.inputNames}).',
        );
      }
    }

    final createdInputs = <OnnxTensorHandle>[];
    final outputs = <String, OnnxTensorHandle>{};
    try {
      final shape = [1, input.ids.length];
      final inputs = <String, OnnxTensorHandle>{};
      final idsTensor = await session.createInt64Tensor(input.ids, shape);
      createdInputs.add(idsTensor);
      inputs['input_ids'] = idsTensor;

      final maskTensor = await session.createInt64Tensor(
        input.attentionMask,
        shape,
      );
      createdInputs.add(maskTensor);
      inputs['attention_mask'] = maskTensor;

      if (session.inputNames.contains('token_type_ids')) {
        final typeTensor = await session.createInt64Tensor(
          List<int>.filled(input.ids.length, 0),
          shape,
        );
        createdInputs.add(typeTensor);
        inputs['token_type_ids'] = typeTensor;
      }

      outputs.addAll(await session.run(inputs));
      if (outputs.isEmpty) {
        throw const OnnxEmbeddingException('ONNX session returned no outputs.');
      }
      final outputName = session.outputNames.contains('last_hidden_state')
          ? 'last_hidden_state'
          : outputs.keys.first;
      final output = outputs[outputName];
      if (output == null) {
        throw OnnxEmbeddingException(
          'ONNX session did not return expected output "$outputName".',
        );
      }
      final raw = await output.readFlattened();
      final values = <double>[
        for (final value in raw)
          if (value is num)
            value.toDouble()
          else
            throw const OnnxEmbeddingException(
              'ONNX output contained a non-numeric value.',
            ),
      ];

      if (values.length == dimensions) {
        return l2Normalize(values);
      }
      return meanPoolAndL2Normalize(
        hiddenStates: values,
        attentionMask: input.attentionMask,
        dimensions: dimensions,
      );
    } on OnnxEmbeddingException {
      rethrow;
    } catch (error) {
      throw OnnxEmbeddingException('ONNX embedding run failed.', cause: error);
    } finally {
      for (final output in outputs.values) {
        try {
          await output.dispose();
        } catch (_) {
          // Best-effort disposal; keep the primary result/error.
        }
      }
      for (final tensor in createdInputs) {
        try {
          await tensor.dispose();
        } catch (_) {
          // Best-effort disposal; keep the primary result/error.
        }
      }
    }
  }
}
