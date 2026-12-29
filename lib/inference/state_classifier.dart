import 'dart:math' as math;

import '../domain/thought.dart';
import 'similarity.dart';

const Map<ThoughtState, List<String>> stateCues = {
  ThoughtState.decision: [
    'decid',
    'decision',
    'choose',
    'chose',
    'chosen',
    'commit',
    'settled on',
    'final answer',
    'final call',
    'going with',
    'going to',
    'plan to',
    'conclusion',
    'resolved to',
    "i'm doing",
  ],
  ThoughtState.tension: [
    'worr',
    'anxi',
    'tension',
    'tense',
    'stuck',
    'conflict',
    'torn',
    'overwhelm',
    'fog',
    'uncertain',
    'doubt',
    'dread',
    'stress',
    'frustrat',
    'unresolved',
    'should',
    'afraid',
    'fear',
    'guilt',
    'uneasy',
    'heavy',
    "can't",
    'cannot',
    'what if i fail',
  ],
  ThoughtState.anchor: [
    'anchor',
    'ground',
    'steady',
    'calm',
    'clear',
    'clarity',
    'enough',
    'accept',
    'peace',
    'root',
    'grateful',
    'balance',
    'center',
    'breathe',
    'rested',
    'gentle',
    'ease',
    'settled',
    'present',
  ],
  ThoughtState.spark: [
    'what if',
    'curious',
    'idea',
    'maybe',
    'wonder',
    'could',
    'imagine',
    'explor',
    'spark',
    'tangent',
    'perhaps',
    'might',
    'question',
    'suppose',
  ],
};

/// Tie priority: tension > decision > anchor > spark.
const List<ThoughtState> stateTiePriority = [
  ThoughtState.tension,
  ThoughtState.decision,
  ThoughtState.anchor,
  ThoughtState.spark,
];

class StateClassification {
  const StateClassification({
    required this.state,
    required this.confidence,
    required this.cues,
  });

  final ThoughtState state;
  final double confidence;
  final List<String> cues;
}

bool _cuePresent(String text, String cue) {
  if (cue.contains(' ') || cue.contains("'")) {
    return text.contains(cue);
  }
  return RegExp('\\b${RegExp.escape(cue)}').hasMatch(text);
}

StateClassification classifyState(String content) {
  final text = content.toLowerCase();
  final scores = <ThoughtState, List<String>>{};
  for (final entry in stateCues.entries) {
    final matched = entry.value.where((cue) => _cuePresent(text, cue)).toList();
    if (matched.isNotEmpty) scores[entry.key] = matched;
  }
  if (scores.isEmpty) {
    return const StateClassification(
      state: ThoughtState.spark,
      confidence: 0.35,
      cues: [],
    );
  }
  ThoughtState? bestState;
  var bestCount = -1;
  for (final state in stateTiePriority) {
    final count = scores[state]?.length ?? 0;
    if (count > bestCount) {
      bestState = state;
      bestCount = count;
    }
  }
  final bestCues = scores[bestState!]!;
  final confidence = roundTo(
    math.min(0.95, 0.55 + 0.10 * (bestCues.length - 1)),
    2,
  );
  return StateClassification(
    state: bestState,
    confidence: confidence,
    cues: List.unmodifiable(bestCues),
  );
}
