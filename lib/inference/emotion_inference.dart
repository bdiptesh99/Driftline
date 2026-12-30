import 'dart:math' as math;

import '../domain/emotion.dart';
import 'embeddings_adapter.dart';
import 'similarity.dart';

/// Minimum cosine similarity for a zero-shot emotion match; below this the
/// thought stays [RawEmotion.neutral].
const double emotionConfidenceFloor = 0.25;

/// Natural multi-phrase anchors per emotion (English + Hinglish).
const Map<RawEmotion, List<String>> emotionAnchors = {
  RawEmotion.anxious: [
    'I am worried and anxious about what might happen.',
    'My mind keeps racing with fear and nervous thoughts.',
    'I feel tense and stressed, like something could go wrong.',
    'Mujhe bahut chinta aur ghabrahat ho rahi hai.',
  ],
  RawEmotion.frustrated: [
    'I feel angry and frustrated about this situation.',
    'This keeps annoying me and I am losing my patience.',
    'It feels unfair and I am irritated with how things are.',
    'Mujhe gussa aur chidh ho rahi hai is baat se.',
  ],
  RawEmotion.drained: [
    'I feel exhausted, heavy and completely drained.',
    'My energy is gone and my head feels foggy.',
    'I am overwhelmed and tired, stuck in the same loop.',
    'Main bahut thak gaya hoon aur andar se khaali lag raha hai.',
  ],
  RawEmotion.sad: [
    'I feel sad, low and heartbroken today.',
    'I feel lonely and hurt, like I want to cry.',
    'There is grief and quiet sorrow inside me.',
    'Mujhe udaas aur akela mehsoos ho raha hai.',
  ],
  RawEmotion.neutral: [
    'I am just noting what happened, neither good nor bad.',
    'Things feel ordinary and even today.',
    'This is a simple observation without a strong feeling.',
    'Sab kuch normal aur theek hai, koi khaas feeling nahi.',
  ],
  RawEmotion.calm: [
    'I feel calm, peaceful and gently settled.',
    'I feel steady, safe and grounded in this moment.',
    'There is ease and relief in my body and mind.',
    'Main shaant aur sukoon mehsoos kar raha hoon.',
  ],
  RawEmotion.clear: [
    'My mind feels clear, focused and organised.',
    'I can see the next step with clarity and focus.',
    'I have sorted this out and know what matters.',
    'Mera dimaag saaf hai aur kaam saaf dikh raha hai.',
  ],
  RawEmotion.energized: [
    'I feel energized, motivated and full of energy.',
    'I am excited and eager to begin something new.',
    'I feel lively, awake and ready to move.',
    'Mujhe bahut josh aur energy mehsoos ho rahi hai.',
  ],
};

class EmotionResult {
  const EmotionResult({
    required this.emotion,
    required this.confidence,
    required this.method,
  });

  final RawEmotion emotion;
  final double confidence;

  /// `zero_shot`, `heuristic` or `user_override`.
  final String method;
}

/// Assigns one of the eight raw emotions.
///
/// Dense ONNX embeddings use cached anchor sentence embeddings (zero-shot
/// cosine similarity). Deterministic/Web fallback uses a lightweight
/// English + Hinglish lexicon heuristic.
class EmotionInference {
  EmotionInference({required this.embeddings});

  final EmbeddingsAdapter embeddings;

  Map<RawEmotion, List<double>>? _anchorVectors;
  String? _anchorModelKey;

  Future<EmotionResult> infer(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) {
      return const EmotionResult(
        emotion: RawEmotion.neutral,
        confidence: 0,
        method: 'heuristic',
      );
    }
    if (!embeddings.isDense) {
      return heuristicInferEmotion(clean);
    }
    try {
      await _ensureAnchors();
      final vector = await embeddings.embed(clean);
      final anchors = _anchorVectors!;
      RawEmotion? best;
      var bestScore = -1.0;
      for (final emotion in RawEmotion.values) {
        final anchor = anchors[emotion];
        if (anchor == null) continue;
        final score = cosineSimilarity(vector, anchor);
        if (score > bestScore) {
          bestScore = score;
          best = emotion;
        }
      }
      if (best == null || bestScore < emotionConfidenceFloor) {
        return EmotionResult(
          emotion: RawEmotion.neutral,
          confidence: bestScore < 0 ? 0 : roundTo(bestScore, 3),
          method: 'zero_shot',
        );
      }
      return EmotionResult(
        emotion: best,
        confidence: roundTo(bestScore, 3),
        method: 'zero_shot',
      );
    } catch (_) {
      return heuristicInferEmotion(clean);
    }
  }

  Future<void> _ensureAnchors() async {
    final key = '${embeddings.modelName}|${embeddings.embeddingVersion}';
    if (_anchorVectors != null && _anchorModelKey == key) return;
    final computed = <RawEmotion, List<double>>{};
    for (final entry in emotionAnchors.entries) {
      final phraseVectors = <List<double>>[];
      for (final phrase in entry.value) {
        phraseVectors.add(await embeddings.embed(phrase));
      }
      computed[entry.key] = _normalizedMean(phraseVectors);
    }
    _anchorVectors = computed;
    _anchorModelKey = key;
  }

  List<double> _normalizedMean(List<List<double>> vectors) {
    if (vectors.isEmpty) return const [];
    final dimensions = vectors.first.length;
    final mean = List<double>.filled(dimensions, 0.0);
    for (final vector in vectors) {
      for (var i = 0; i < dimensions && i < vector.length; i++) {
        mean[i] += vector[i];
      }
    }
    final norm = _norm(mean);
    if (norm == 0) return mean;
    return [for (final value in mean) value / norm];
  }
}

double _norm(List<double> values) {
  var sum = 0.0;
  for (final value in values) {
    sum += value * value;
  }
  return math.sqrt(sum);
}

const Map<RawEmotion, List<String>> _heuristicLexicon = {
  RawEmotion.anxious: [
    'worried',
    'worry',
    'worrying',
    'anxious',
    'anxiety',
    'nervous',
    'fear',
    'scared',
    'panic',
    'dread',
    'stress',
    'stressed',
    'tense',
    'overthink',
    'restless',
    'chinta',
    'dar',
    'ghabrahat',
    'bechain',
  ],
  RawEmotion.frustrated: [
    'angry',
    'anger',
    'frustrated',
    'frustrating',
    'annoyed',
    'annoying',
    'irritated',
    'furious',
    'mad',
    'hate',
    'unfair',
    'gussa',
    'chidh',
    'naraz',
  ],
  RawEmotion.drained: [
    'tired',
    'exhausted',
    'exhausting',
    'drained',
    'heavy',
    'foggy',
    'fog',
    'burnout',
    'overwhelmed',
    'stuck',
    'empty',
    'listless',
    'thak',
    'thaka',
    'thaki',
    'ukta',
    'bore',
  ],
  RawEmotion.sad: [
    'sad',
    'sadness',
    'lonely',
    'alone',
    'hurt',
    'grief',
    'cry',
    'crying',
    'down',
    'heartbroken',
    'sorrow',
    'udaas',
    'dukhi',
    'akela',
    'akeli',
    'rona',
  ],
  RawEmotion.neutral: [
    'ordinary',
    'normal',
    'nothing',
    'neutral',
    'theek',
    'normal',
  ],
  RawEmotion.calm: [
    'calm',
    'peaceful',
    'peace',
    'relaxed',
    'steady',
    'grounded',
    'ease',
    'relief',
    'settled',
    'shaant',
    'shanti',
    'sukoon',
    'aaram',
  ],
  RawEmotion.clear: [
    'clear',
    'clarity',
    'focused',
    'focus',
    'decided',
    'plan',
    'sorted',
    'resolved',
    'saaf',
    'spasht',
  ],
  RawEmotion.energized: [
    'excited',
    'energized',
    'energised',
    'energy',
    'motivated',
    'eager',
    'lively',
    'pumped',
    'awake',
    'josh',
    'utsah',
  ],
};

final Map<RawEmotion, List<RegExp>> _heuristicPatterns = {
  for (final entry in _heuristicLexicon.entries)
    entry.key: [
      for (final term in entry.value)
        RegExp(
          term.length <= 3
              ? '(?<![a-z])$term(?![a-z])'
              : '(?<![a-z])${RegExp.escape(term)}',
          caseSensitive: false,
        ),
    ],
};

/// Lightweight lexicon heuristic used when ONNX embeddings are unavailable.
EmotionResult heuristicInferEmotion(String text) {
  final normalized = text.toLowerCase().trim();
  if (normalized.isEmpty) {
    return const EmotionResult(
      emotion: RawEmotion.neutral,
      confidence: 0,
      method: 'heuristic',
    );
  }
  var best = RawEmotion.neutral;
  var bestScore = 0;
  for (final emotion in RawEmotion.values) {
    if (emotion == RawEmotion.neutral) continue;
    var score = 0;
    for (final pattern in _heuristicPatterns[emotion]!) {
      if (pattern.hasMatch(normalized)) score++;
    }
    if (score > bestScore) {
      bestScore = score;
      best = emotion;
    }
  }
  if (bestScore == 0) {
    final neutralHits = _heuristicPatterns[RawEmotion.neutral]!
        .where((pattern) => pattern.hasMatch(normalized))
        .length;
    return EmotionResult(
      emotion: RawEmotion.neutral,
      confidence: neutralHits > 0 ? 0.4 : 0.2,
      method: 'heuristic',
    );
  }
  return EmotionResult(
    emotion: best,
    confidence: roundTo((0.4 + 0.12 * bestScore).clamp(0.35, 0.85), 2),
    method: 'heuristic',
  );
}
