import 'package:dart_sentencepiece_tokenizer/dart_sentencepiece_tokenizer.dart';

import 'onnx_embedding_runtime.dart';

class TokenizedInput {
  const TokenizedInput({required this.ids, required this.attentionMask});

  final List<int> ids;
  final List<int> attentionMask;
}

abstract class EmbeddingTokenizer {
  TokenizedInput encode(String text);
}

/// HuggingFace `tokenizer.json` XLM-R tokenizer backed by pure Dart
/// SentencePiece. Produces `<s> ... </s>` with a max of 128 tokens and no
/// stopword stripping.
class XlmrTokenizerJson implements EmbeddingTokenizer {
  XlmrTokenizerJson._(this._tokenizer);

  final SentencePieceTokenizer _tokenizer;

  factory XlmrTokenizerJson.fromJsonString(String json) {
    final tokenizer = HuggingFaceTokenizerLoader.fromJsonString(json);
    final vocab = tokenizer.vocab;
    validateXlmrSpecialIds(
      bosId: vocab.bosId,
      padId: vocab.padId,
      eosId: vocab.eosId,
      unkId: vocab.unkId,
    );
    tokenizer.enableTruncation(
      maxLength: xlmrMaxTokens,
      strategy: TruncationStrategy.longestFirst,
    );
    return XlmrTokenizerJson._(tokenizer);
  }

  int get vocabularySize => _tokenizer.vocab.size;

  @override
  TokenizedInput encode(String text) {
    final encoding = _tokenizer.encode(text);
    final ids = encoding.ids.toList(growable: false);
    final mask = [
      for (final value in encoding.attentionMask) value == 0 ? 0 : 1,
    ];
    if (ids.length > xlmrMaxTokens || mask.length != ids.length) {
      throw FormatException(
        'Tokenizer returned ${ids.length} ids / ${mask.length} mask values '
        '(max $xlmrMaxTokens).',
      );
    }
    return TokenizedInput(
      ids: ids.length > xlmrMaxTokens ? ids.sublist(0, xlmrMaxTokens) : ids,
      attentionMask: mask.length > xlmrMaxTokens
          ? mask.sublist(0, xlmrMaxTokens)
          : mask,
    );
  }
}
