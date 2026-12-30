import 'package:driftline/domain/emotion.dart';
import 'package:driftline/inference/deterministic_embeddings.dart';
import 'package:driftline/inference/embeddings_adapter.dart';
import 'package:driftline/inference/emotion_inference.dart';
import 'package:flutter_test/flutter_test.dart';

/// Dense fake: maps text to a single axis by keyword, so anchor means and
/// query vectors land on the same axis for matching emotions.
class _KeywordDenseAdapter extends EmbeddingsAdapter {
  @override
  String get modelName => 'fake-keyword-dense';

  @override
  String get embeddingVersion => '2';

  @override
  String get engineLabel => 'ONNX';

  @override
  bool get isDense => true;

  @override
  Future<List<double>> embed(String text) async {
    final lower = text.toLowerCase();
    if (lower.contains('quantum zebra')) return const [0, 0, 0, 0, 0, 0, 0, 0];
    const axes = {
      'anxious': [
        'worried',
        'anxious',
        'chinta',
        'ghabrahat',
        'fear',
        'tense',
        'racing',
      ],
      'frustrated': ['angry', 'frustrated', 'annoying', 'gussa', 'unfair'],
      'drained': ['exhausted', 'drained', 'foggy', 'overwhelmed', 'thak'],
      'sad': ['sad', 'lonely', 'grief', 'udaas'],
      'neutral': [
        'ordinary',
        'normal',
        'neither good nor bad',
        'simple observation',
      ],
      'calm': ['calm', 'peaceful', 'shaant', 'steady', 'ease', 'relief'],
      'clear': ['clear', 'clarity', 'sorted', 'saaf'],
      'energized': ['energized', 'excited', 'lively', 'josh'],
    };
    final emotions = RawEmotion.values;
    for (var i = 0; i < emotions.length; i++) {
      if (axes[emotions[i].wire]!.any(lower.contains)) {
        return [for (var j = 0; j < emotions.length; j++) j == i ? 1.0 : 0.0];
      }
    }
    // Unmatched text falls on the neutral axis.
    return [0, 0, 0, 0, 1.0, 0, 0, 0];
  }
}

class _ThrowingDenseAdapter extends EmbeddingsAdapter {
  @override
  String get modelName => 'throwing-dense';

  @override
  String get embeddingVersion => '2';

  @override
  bool get isDense => true;

  @override
  Future<List<double>> embed(String text) async =>
      throw StateError('embedding failed');
}

void main() {
  group('heuristic fallback (non-dense adapter)', () {
    final inference = EmotionInference(
      embeddings: DeterministicEmbeddingsAdapter(),
    );

    test('lexicon hit returns the matching emotion as heuristic', () async {
      final result = await inference.infer('I feel exhausted and foggy today.');
      expect(result.emotion, RawEmotion.drained);
      expect(result.method, 'heuristic');
    });

    test('Hinglish cue returns anxious', () async {
      final result = await inference.infer('Mujhe bahut chinta ho rahi hai.');
      expect(result.emotion, RawEmotion.anxious);
      expect(result.method, 'heuristic');
    });

    test('cue-free text stays neutral at low confidence', () async {
      final result = await inference.infer('The meeting room was booked.');
      expect(result.emotion, RawEmotion.neutral);
      expect(result.method, 'heuristic');
      expect(result.confidence, 0.2);
    });

    test('empty text is neutral with zero confidence', () async {
      final result = await inference.infer('   ');
      expect(result.emotion, RawEmotion.neutral);
      expect(result.confidence, 0);
      expect(result.method, 'heuristic');
    });
  });

  group('zero-shot (dense adapter)', () {
    final inference = EmotionInference(embeddings: _KeywordDenseAdapter());

    test('best anchor match wins with zero_shot method', () async {
      final result = await inference.infer('I feel calm and peaceful.');
      expect(result.emotion, RawEmotion.calm);
      expect(result.method, 'zero_shot');
      expect(result.confidence, greaterThanOrEqualTo(emotionConfidenceFloor));
    });

    test('below the confidence floor falls back to neutral', () async {
      final result = await inference.infer('A quantum zebra puzzle.');
      expect(result.emotion, RawEmotion.neutral);
      expect(result.method, 'zero_shot');
      expect(result.confidence, lessThan(emotionConfidenceFloor));
    });

    test('dense failure falls back to heuristic', () async {
      final failing = EmotionInference(embeddings: _ThrowingDenseAdapter());
      final result = await failing.infer('I am worried about the deadline.');
      expect(result.emotion, RawEmotion.anxious);
      expect(result.method, 'heuristic');
    });
  });
}
