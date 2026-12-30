import 'dart:typed_data';

import 'package:driftline/inference/embedding_tokenizer.dart';
import 'package:driftline/inference/onnx_embedding_runtime.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTokenizer implements EmbeddingTokenizer {
  _FakeTokenizer(this.input);

  final TokenizedInput input;

  @override
  TokenizedInput encode(String text) => input;
}

class _FakeTensor implements OnnxTensorHandle {
  _FakeTensor({
    required this.id,
    required this.values,
    required this.shape,
    required this.type,
    this.flattened,
  });

  @override
  final String id;
  final List<int> values;
  @override
  final List<int> shape;
  @override
  final String type;
  final List<dynamic>? flattened;
  bool disposed = false;

  @override
  Future<List<dynamic>> readFlattened() async =>
      flattened ?? values.map((value) => value.toDouble()).toList();

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

class _FakeSession implements OnnxInferenceSession {
  _FakeSession({
    required this.inputNames,
    required this.outputNames,
    required this.outputValues,
    this.outputKeys = const ['last_hidden_state'],
    this.throwOnRun = false,
  });

  @override
  final List<String> inputNames;
  @override
  final List<String> outputNames;
  final List<double> outputValues;
  final List<String> outputKeys;
  final bool throwOnRun;

  final List<_FakeTensor> created = [];
  final List<_FakeTensor> runOutputs = [];
  Map<String, _FakeTensor>? lastRunInputs;
  int runCount = 0;

  @override
  Future<OnnxTensorHandle> createInt64Tensor(
    List<int> values,
    List<int> shape,
  ) async {
    final tensor = _FakeTensor(
      id: 'in-${created.length}',
      values: List<int>.from(values),
      shape: List<int>.from(shape),
      type: 'int64',
    );
    created.add(tensor);
    return tensor;
  }

  @override
  Future<Map<String, OnnxTensorHandle>> run(
    Map<String, OnnxTensorHandle> inputs,
  ) async {
    runCount++;
    lastRunInputs = inputs.cast<String, _FakeTensor>();
    if (throwOnRun) {
      throw StateError('synthetic runtime failure');
    }
    final outputs = <String, OnnxTensorHandle>{};
    for (var index = 0; index < outputKeys.length; index++) {
      final tensor = _FakeTensor(
        id: 'out-$index',
        values: const [],
        shape: const [1, 1, 1],
        type: 'float32',
        flattened: index == 0 ? outputValues : const [0.0],
      );
      runOutputs.add(tensor);
      outputs[outputKeys[index]] = tensor;
    }
    return outputs;
  }

  @override
  Future<void> close() async {}
}

void main() {
  group('meanPoolAndL2Normalize', () {
    test('mean-pools only attended tokens and L2-normalizes', () {
      final pooled = meanPoolAndL2Normalize(
        hiddenStates: [3, 0, 0, 4, 100, 100],
        attentionMask: [1, 1, 0],
        dimensions: 2,
      );
      expect(pooled, hasLength(2));
      expect(pooled[0], closeTo(0.6, 1e-6));
      expect(pooled[1], closeTo(0.8, 1e-6));
      final norm = pooled.fold<double>(0, (sum, value) => sum + value * value);
      expect(norm, closeTo(1.0, 1e-6));
    });

    test('ignores padded tokens and handles zero vectors safely', () {
      final pooled = meanPoolAndL2Normalize(
        hiddenStates: [3, 4, 99, 99],
        attentionMask: [1, 0],
        dimensions: 2,
      );
      expect(pooled[0], closeTo(0.6, 1e-6));
      expect(pooled[1], closeTo(0.8, 1e-6));

      final empty = meanPoolAndL2Normalize(
        hiddenStates: [0, 0],
        attentionMask: [1],
        dimensions: 2,
      );
      expect(empty, [0.0, 0.0]);
    });

    test('rejects mismatched hidden-state length', () {
      expect(
        () => meanPoolAndL2Normalize(
          hiddenStates: [1, 2, 3],
          attentionMask: [1, 1],
          dimensions: 2,
        ),
        throwsArgumentError,
      );
    });
  });

  group('XLM-R tokenizer helpers', () {
    test('validates expected special token ids', () {
      expect(
        () => validateXlmrSpecialIds(bosId: 0, padId: 1, eosId: 2, unkId: 3),
        returnsNormally,
      );
      expect(
        () => validateXlmrSpecialIds(bosId: 1, padId: 0, eosId: 2, unkId: 3),
        throwsFormatException,
      );
    });

    test('applies the Fairseq +1 offset to sentencepiece ids', () {
      expect(xlmrIdFromSentencePieceId(0), xlmrUnkId);
      expect(xlmrIdFromSentencePieceId(1), xlmrBosId);
      expect(xlmrIdFromSentencePieceId(2), xlmrEosId);
      expect(xlmrIdFromSentencePieceId(3), 4);
      expect(xlmrIdFromSentencePieceId(250000), 250001);
    });
  });

  group('OnnxEmbeddingModel', () {
    test('sends int64 masks, pools output, and disposes tensors', () async {
      final tokenizer = _FakeTokenizer(
        TokenizedInput(ids: [0, 42, 2], attentionMask: [1, 1, 0]),
      );
      final session = _FakeSession(
        inputNames: const ['input_ids', 'attention_mask'],
        outputNames: const ['last_hidden_state'],
        outputValues: [3, 0, 0, 4, 99, 99],
      );
      final model = OnnxEmbeddingModel(
        session: session,
        tokenizer: tokenizer,
        dimensions: 2,
      );
      final vector = await model.embed('synthetic text');
      expect(vector, hasLength(2));
      expect(vector[0], closeTo(0.6, 1e-6));
      expect(vector[1], closeTo(0.8, 1e-6));

      expect(session.created, hasLength(2));
      expect(session.created.map((tensor) => tensor.shape).toList(), [
        [1, 3],
        [1, 3],
      ]);
      expect(session.created[0].values, [0, 42, 2]);
      expect(session.created[1].values, [1, 1, 0]);
      expect(session.created.every((tensor) => tensor.disposed), isTrue);
      expect(session.runOutputs.every((tensor) => tensor.disposed), isTrue);
      expect(session.lastRunInputs!.containsKey('token_type_ids'), isFalse);
    });

    test('adds zero token_type_ids only when the graph requires it', () async {
      final session = _FakeSession(
        inputNames: const ['input_ids', 'attention_mask', 'token_type_ids'],
        outputNames: const ['last_hidden_state'],
        outputValues: [1, 0, 0, 1, 0, 0],
      );
      final model = OnnxEmbeddingModel(
        session: session,
        tokenizer: _FakeTokenizer(
          TokenizedInput(ids: [0, 9, 2], attentionMask: [1, 1, 1]),
        ),
        dimensions: 2,
      );
      final vector = await model.embed('synthetic text');
      expect(vector[0], closeTo(0.70710678, 1e-5));
      expect(vector[1], closeTo(0.70710678, 1e-5));
      expect(session.created, hasLength(3));
      expect(session.created[2].values, [0, 0, 0]);
      expect(session.lastRunInputs!.keys, contains('token_type_ids'));
    });

    test('falls back to the first output and disposes on failure', () async {
      final session = _FakeSession(
        inputNames: const ['input_ids', 'attention_mask'],
        outputNames: const ['sentence_embedding'],
        outputKeys: const ['sentence_embedding'],
        outputValues: [0, 5],
      );
      final model = OnnxEmbeddingModel(
        session: session,
        tokenizer: _FakeTokenizer(
          TokenizedInput(ids: [0, 2], attentionMask: [1, 1]),
        ),
        dimensions: 2,
      );
      final vector = await model.embed('text');
      expect(vector[1], closeTo(1.0, 1e-6));

      final failing = _FakeSession(
        inputNames: const ['input_ids', 'attention_mask'],
        outputNames: const ['last_hidden_state'],
        outputValues: const [],
        throwOnRun: true,
      );
      final failingModel = OnnxEmbeddingModel(
        session: failing,
        tokenizer: _FakeTokenizer(
          TokenizedInput(ids: [0, 2], attentionMask: [1, 1]),
        ),
      );
      await expectLater(
        failingModel.embed('text'),
        throwsA(isA<OnnxEmbeddingException>()),
      );
      expect(failing.created.every((tensor) => tensor.disposed), isTrue);
    });
  });

  test('Int64 input values stay signed 64-bit friendly', () {
    expect(xlmrMaxTokens, 128);
    expect(onnxEmbeddingDimensions, 384);
    expect(Int64List.fromList([0, 1, 2]).length, 3);
  });
}
