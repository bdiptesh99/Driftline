import 'dart:math' as math;

import '../domain/edge.dart';
import '../domain/thought.dart';
import 'similarity.dart';

const String _defaultInferenceVersion = 'v0-rules-1';
const String inferenceVersion = _defaultInferenceVersion;

class InferenceConfig {
  const InferenceConfig({
    this.weakSimilarity = 0.25,
    this.strongSimilarity = 0.48,
    this.pullSimilarity = 0.30,
    this.rubSimilarity = 0.15,
    this.steadySimilarity = 0.05,
    this.steadyMaxDays = 7,
    this.maxSuggestions = 36,
    this.inferenceVersion = _defaultInferenceVersion,
  });

  final double weakSimilarity;
  final double strongSimilarity;
  final double pullSimilarity;
  final double rubSimilarity;
  final double steadySimilarity;
  final int steadyMaxDays;
  final int maxSuggestions;
  final String inferenceVersion;
}

final List<RegExp> _conflictPatterns = [
  RegExp(r'\bbut\b'),
  RegExp(r'\bhowever\b'),
  RegExp(r'\binstead\b'),
  RegExp(r'\balthough\b'),
  RegExp(r'\bthough\b'),
  RegExp(r'\byet\b'),
  RegExp(r'\bon the other hand\b'),
  RegExp(r'\btrade-?off\b'),
  RegExp(r'\bconflict\b'),
  RegExp(r'\btorn between\b'),
  RegExp(r'\beither\b'),
  RegExp(r"\bshouldn'?t\b"),
  RegExp(r'\bshould not\b'),
  RegExp(r"\bcan'?t\b"),
  RegExp(r'\bcannot\b'),
  RegExp(r'\bresist\b'),
];

List<String> conflictCues(String content) {
  final text = content.toLowerCase();
  final matched = <String>[];
  for (final pattern in _conflictPatterns) {
    final found = pattern.firstMatch(text);
    if (found != null) matched.add(found.group(0)!);
  }
  return matched;
}

double _clampConfidence(double value) =>
    roundTo(math.max(0.05, math.min(0.95, value)), 2);

List<EdgeSuggestion> generateEdgeSuggestions(
  List<Thought> thoughts, {
  InferenceConfig config = const InferenceConfig(),
}) {
  final ordered = thoughts.where((t) => t.content != null).toList()
    ..sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
  if (ordered.length < 2) return [];
  final index = SimilarityIndex({
    for (final thought in ordered) thought.id: thought.content!,
  });
  final candidates = <EdgeSuggestion>[];

  for (var i = 0; i < ordered.length; i++) {
    final earlier = ordered[i];
    for (var j = i + 1; j < ordered.length; j++) {
      final later = ordered[j];
      final similarity = index.cosine(earlier.id, later.id);
      final shared = index.sharedTerms(earlier.id, later.id);
      if (shared.isEmpty) continue;
      final gapDays =
          later.createdAt.difference(earlier.createdAt).inMicroseconds /
          Duration.microsecondsPerDay;
      final baseEvidence = <String, Object?>{
        'similarity': similarity,
        'shared_terms': shared,
        'states': [earlier.state.wire, later.state.wire],
      };
      EdgeSuggestion? suggestion;

      // Steadies: a later anchor reflection calms an earlier tension.
      if (earlier.state == ThoughtState.tension &&
          later.state == ThoughtState.anchor &&
          gapDays <= config.steadyMaxDays &&
          similarity >= config.steadySimilarity) {
        var confidence = 0.55 + 0.35 * similarity;
        if (earlier.temperature != null &&
            later.temperature != null &&
            later.temperature! > earlier.temperature!) {
          confidence += 0.08;
        }
        suggestion = EdgeSuggestion(
          fromThoughtId: later.id,
          toThoughtId: earlier.id,
          kind: EdgeKind.steadies,
          method: 'rule',
          confidence: _clampConfidence(confidence),
          inferenceVersion: config.inferenceVersion,
          reason:
              'Anchor reflection within ${gapDays.toStringAsFixed(1)} days of '
              'tension; shared: ${shared.take(3).join(', ')}',
          evidence: {
            ...baseEvidence,
            'rule': 'anchor_follows_tension',
            'follows_after_days': roundTo(gapDays, 2),
          },
        );
      } else if (later.state == ThoughtState.decision &&
          earlier.state != ThoughtState.decision &&
          similarity >= config.pullSimilarity &&
          (shared.length >= 2 || similarity >= config.strongSimilarity)) {
        // Pulls toward: an earlier thought strongly aligns with a later
        // decision (topic-aligned by at least two shared terms or a strong
        // overall similarity score).
        final confidence = 0.52 + 0.35 * similarity;
        suggestion = EdgeSuggestion(
          fromThoughtId: earlier.id,
          toThoughtId: later.id,
          kind: EdgeKind.pullsToward,
          method: 'rule',
          confidence: _clampConfidence(confidence),
          inferenceVersion: config.inferenceVersion,
          reason:
              'Earlier thought shares ground with a later decision; '
              'shared: ${shared.take(3).join(', ')}',
          evidence: {
            ...baseEvidence,
            'rule': 'decision_crystallized',
            'decision_state': later.state.wire,
          },
        );
      } else {
        final earlierConflicts = conflictCues(earlier.content!);
        final laterConflicts = conflictCues(later.content!);
        if ((earlierConflicts.isNotEmpty || laterConflicts.isNotEmpty) &&
            similarity >= config.rubSimilarity) {
          // Rubs against: shared topic plus contrast/trade-off language.
          final confidence =
              0.52 +
              0.30 * similarity +
              0.05 *
                  math.min(2, earlierConflicts.length + laterConflicts.length);
          suggestion = EdgeSuggestion(
            fromThoughtId: earlier.id,
            toThoughtId: later.id,
            kind: EdgeKind.rubsAgainst,
            method: 'rule',
            confidence: _clampConfidence(confidence),
            inferenceVersion: config.inferenceVersion,
            reason:
                'Shared theme with contrast words; '
                'shared: ${shared.take(3).join(', ')}',
            evidence: {
              ...baseEvidence,
              'rule': 'contrast_cue',
              'conflict_cues': [...earlierConflicts, ...laterConflicts],
            },
          );
        } else if (similarity >= config.strongSimilarity) {
          final confidence = 0.45 + 0.50 * similarity;
          suggestion = EdgeSuggestion(
            fromThoughtId: earlier.id,
            toThoughtId: later.id,
            kind: EdgeKind.echoes,
            method: 'similarity',
            confidence: _clampConfidence(confidence),
            inferenceVersion: config.inferenceVersion,
            reason: 'Recurring theme; shared: ${shared.take(3).join(', ')}',
            evidence: {...baseEvidence, 'rule': 'strong_similarity'},
          );
        }
      }

      if (suggestion != null) candidates.add(suggestion);
    }
  }

  candidates.sort((a, b) {
    final byConfidence = b.confidence.compareTo(a.confidence);
    if (byConfidence != 0) return byConfidence;
    final byFrom = a.fromThoughtId.compareTo(b.fromThoughtId);
    if (byFrom != 0) return byFrom;
    final byTo = a.toThoughtId.compareTo(b.toThoughtId);
    if (byTo != 0) return byTo;
    return a.kind.wire.compareTo(b.kind.wire);
  });
  return candidates.take(config.maxSuggestions).toList();
}
