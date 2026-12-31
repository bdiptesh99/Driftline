import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import '../domain/emotion.dart';
import '../domain/thought.dart';
import 'similarity.dart';

/// Token-based TF-IDF cluster join threshold (deterministic fallback).
const double clusterThreshold = 0.20;

/// Dense 384-dim ONNX embedding cluster join threshold. Unrelated short
/// thoughts often sit around 0.50 with multilingual models; 0.58 keeps
/// off-topic thoughts as solo sparks while related paraphrases still join.
const double denseClusterThreshold = 0.58;

/// Dense edge/bridge calibration constants defined alongside clustering.
const double denseBridgeThreshold = 0.50;
const double denseEdgeWeakThreshold = 0.32;
const double denseEdgeStrongThreshold = 0.55;

/// Filler and temporal tokens excluded from cluster labels. Never applied to
/// embedding input text.
const Set<String> clusterFillerWords = {
  'about',
  'after',
  'afternoon',
  'again',
  'ago',
  'all',
  'also',
  'and',
  'another',
  'any',
  'anything',
  'are',
  'around',
  'back',
  'because',
  'been',
  'before',
  'being',
  'bit',
  'but',
  'can',
  'could',
  'day',
  'days',
  'did',
  'doing',
  'don',
  'done',
  'even',
  'evening',
  'every',
  'everything',
  'feel',
  'feeling',
  'feels',
  'few',
  'for',
  'from',
  'get',
  'gets',
  'getting',
  'got',
  'had',
  'has',
  'have',
  'having',
  'her',
  'here',
  'how',
  'into',
  'its',
  'just',
  'keep',
  'keeps',
  'kind',
  'last',
  'later',
  'less',
  'like',
  'little',
  'lot',
  'make',
  'maybe',
  'more',
  'morning',
  'most',
  'much',
  'near',
  'need',
  'new',
  'next',
  'night',
  'no',
  'not',
  'now',
  'off',
  'often',
  'one',
  'only',
  'other',
  'our',
  'out',
  'over',
  'own',
  'really',
  'right',
  'same',
  'she',
  'should',
  'since',
  'so',
  'some',
  'something',
  'sometimes',
  'soon',
  'still',
  'such',
  'take',
  'than',
  'that',
  'the',
  'their',
  'them',
  'then',
  'there',
  'these',
  'they',
  'thing',
  'things',
  'think',
  'thinking',
  'this',
  'those',
  'though',
  'thought',
  'thoughts',
  'through',
  'time',
  'times',
  'today',
  'tomorrow',
  'tonight',
  'too',
  'under',
  'until',
  'very',
  'want',
  'was',
  'way',
  'week',
  'well',
  'were',
  'what',
  'when',
  'where',
  'which',
  'while',
  'who',
  'why',
  'will',
  'with',
  'without',
  'would',
  'yesterday',
  'you',
  'your',
};

const List<ThoughtState> clusterTiePriority = [
  ThoughtState.tension,
  ThoughtState.decision,
  ThoughtState.anchor,
  ThoughtState.spark,
];

class Cluster {
  const Cluster({
    required this.id,
    required this.label,
    required this.terms,
    required this.thoughtIds,
    required this.size,
    required this.recency,
    required this.dominantState,
    this.isManualLabel = false,
  });

  final String id;
  final String label;
  final List<String> terms;
  final List<String> thoughtIds;
  final int size;
  final double recency;
  final ThoughtState dominantState;
  final bool isManualLabel;
}

class ClusteringResult {
  const ClusteringResult({
    required this.clusters,
    required this.unclustered,
    required this.index,
  });

  final List<Cluster> clusters;
  final List<Thought> unclustered;
  final SimilarityIndex index;
}

double recencyScore(Thought thought, DateTime now, int windowDays) {
  final ageDays = math.max(
    0.0,
    now.difference(thought.createdAt).inMicroseconds /
        Duration.microsecondsPerDay,
  );
  if (windowDays <= 0) return 0.0;
  return roundTo(math.max(0.0, math.min(1.0, 1.0 - ageDays / windowDays)), 3);
}

String _clusterId(List<String> thoughtIds) {
  final sorted = [...thoughtIds]..sort();
  final digest = sha1.convert(utf8.encode(sorted.join('|'))).toString();
  return 'c-${digest.substring(0, 8)}';
}

ThoughtState _dominantState(List<Thought> thoughts) {
  final counts = <ThoughtState, int>{
    for (final state in ThoughtState.values) state: 0,
  };
  for (final thought in thoughts) {
    counts[thought.state] = (counts[thought.state] ?? 0) + 1;
  }
  ThoughtState? best;
  var bestCount = -1;
  for (final state in clusterTiePriority) {
    final count = counts[state] ?? 0;
    if (count > bestCount) {
      best = state;
      bestCount = count;
    }
  }
  return best ?? ThoughtState.spark;
}

final RegExp _labelWordPattern = RegExp(r"[\p{L}\p{N}]+", unicode: true);

List<String> _labelWords(String text) {
  final words = <String>[];
  for (final match in _labelWordPattern.allMatches(text.toLowerCase())) {
    final word = match.group(0)!;
    if (word.length < 3) continue;
    if (stopwords.contains(word) || clusterFillerWords.contains(word)) {
      continue;
    }
    words.add(word);
  }
  return words;
}

List<String> _clusterTerms(SimilarityIndex index, List<String> thoughtIds) {
  final weights = <String, double>{};
  for (final thoughtId in thoughtIds) {
    for (final token in index.tokens[thoughtId] ?? const <String>[]) {
      if (clusterFillerWords.contains(token)) continue;
      weights[token] = (weights[token] ?? 0.0) + (index.idf[token] ?? 1.0);
    }
  }
  final ranked = weights.keys.toList()
    ..sort((a, b) {
      final byWeight = (weights[b] ?? 0.0).compareTo(weights[a] ?? 0.0);
      if (byWeight != 0) return byWeight;
      return a.compareTo(b);
    });
  if (ranked.isEmpty) {
    // If every token was filler, fall back to the unfiltered ranking so a
    // cluster never loses all descriptive terms.
    final fallbackWeights = <String, double>{};
    for (final thoughtId in thoughtIds) {
      for (final token in index.tokens[thoughtId] ?? const <String>[]) {
        fallbackWeights[token] =
            (fallbackWeights[token] ?? 0.0) + (index.idf[token] ?? 1.0);
      }
    }
    final fallback = fallbackWeights.keys.toList()
      ..sort((a, b) {
        final byWeight = (fallbackWeights[b] ?? 0.0).compareTo(
          fallbackWeights[a] ?? 0.0,
        );
        if (byWeight != 0) return byWeight;
        return a.compareTo(b);
      });
    return fallback.take(3).toList();
  }
  return ranked.take(3).toList();
}

class _PhraseCandidate {
  _PhraseCandidate(this.phrase, this.words, this.members);

  final String phrase;
  final List<String> words;
  final Set<int> members;
}

String _chooseLabel({
  required List<Thought> members,
  required SimilarityIndex index,
  required List<String> thoughtIds,
  required Map<String, List<double>>? embeddings,
  required double threshold,
}) {
  final memberWords = <int, List<String>>{};
  for (var i = 0; i < members.length; i++) {
    final content = members[i].content;
    if (content == null) continue;
    memberWords[i] = _labelWords(content);
  }
  if (memberWords.isEmpty) {
    final terms = _clusterTerms(index, thoughtIds);
    if (terms.isEmpty) return 'Untitled';
    return terms.length >= 2 ? '${terms[0]} · ${terms[1]}' : terms[0];
  }

  // Candidate 1-3 word topic phrases with document frequency across members.
  final candidates = <String, _PhraseCandidate>{};
  for (final entry in memberWords.entries) {
    final words = entry.value;
    for (final length in [3, 2, 1]) {
      for (var start = 0; start + length <= words.length; start++) {
        final slice = words.sublist(start, start + length);
        if (slice.toSet().length != slice.length) continue;
        final phrase = slice.join(' ');
        final existing = candidates[phrase];
        if (existing == null) {
          candidates[phrase] = _PhraseCandidate(phrase, slice, {entry.key});
        } else {
          existing.members.add(entry.key);
        }
      }
    }
  }
  if (candidates.isEmpty) {
    final terms = _clusterTerms(index, thoughtIds);
    if (terms.isEmpty) return 'Untitled';
    return terms.length >= 2 ? '${terms[0]} · ${terms[1]}' : terms[0];
  }

  // Centroid for embedding-based alignment when dense vectors exist.
  List<double>? centroid;
  int? dimensions;
  if (embeddings != null) {
    for (final thoughtId in thoughtIds) {
      final vector = embeddings[thoughtId];
      if (vector == null || vector.isEmpty) continue;
      if (centroid == null) {
        dimensions = vector.length;
        centroid = List<double>.filled(dimensions, 0.0);
      } else if (vector.length != dimensions) {
        continue;
      }
      for (var d = 0; d < vector.length && d < centroid.length; d++) {
        centroid[d] += vector[d];
      }
    }
  }

  String? bestPhrase;
  var bestScore = -1.0;
  final memberCount = memberWords.length;
  for (final candidate in candidates.values) {
    final frequency = candidate.members.length / memberCount;
    final lengthBonus = 1.0 + 0.1 * (candidate.words.length - 1);
    var score = frequency * lengthBonus;
    if (centroid != null) {
      final dims = dimensions!;
      final sums = List<double>.filled(dimensions, 0.0);
      var count = 0;
      for (final memberIndex in candidate.members) {
        final thoughtId = members[memberIndex].id;
        final vector = embeddings?[thoughtId];
        if (vector == null || vector.length != dims) continue;
        for (var d = 0; d < dims; d++) {
          sums[d] += vector[d];
        }
        count++;
      }
      if (count > 0) {
        final alignment = math.max(0.0, cosineSimilarity(sums, centroid));
        score = frequency * lengthBonus * (1.0 - 0.35) + alignment * 0.35;
      }
    }
    if (score > bestScore ||
        (score == bestScore &&
            (bestPhrase == null ||
                candidate.phrase.compareTo(bestPhrase) < 0))) {
      bestScore = score;
      bestPhrase = candidate.phrase;
    }
  }
  if (bestPhrase == null || bestPhrase.isEmpty) {
    final terms = _clusterTerms(index, thoughtIds);
    if (terms.isEmpty) return 'Untitled';
    return terms.length >= 2 ? '${terms[0]} · ${terms[1]}' : terms[0];
  }
  final selected = candidates[bestPhrase]!;
  return selected.words.join(' · ');
}

ClusteringResult clusterThoughts(
  List<Thought> thoughts, {
  required DateTime now,
  int windowDays = 30,
  double? threshold,
  Map<String, List<double>>? embeddings,
  Map<String, String>? labelOverrides,
}) {
  final ordered = [...thoughts]
    ..sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
  final contentDocuments = <String, String>{
    for (final thought in ordered)
      if (thought.content != null) thought.id: thought.content!,
  };
  final index = SimilarityIndex(contentDocuments);
  if (ordered.isEmpty) {
    return ClusteringResult(clusters: [], unclustered: [], index: index);
  }

  final dense = embeddings != null;
  final effectiveThreshold =
      threshold ?? (dense ? denseClusterThreshold : clusterThreshold);

  final entries = <_ClusterEntry>[];
  if (dense) {
    for (final thought in ordered) {
      final rawVector = embeddings[thought.id];
      if (thought.content == null || rawVector == null || rawVector.isEmpty) {
        entries.add(_ClusterEntry([thought], _ClusterEntryKind.dense));
        continue;
      }
      final vector = _normalize(rawVector);
      final norm = _vectorNorm(vector);
      if (norm <= 0.0) {
        entries.add(_ClusterEntry([thought], _ClusterEntryKind.dense));
        continue;
      }
      var bestIndex = -1;
      var bestSimilarity = 0.0;
      for (var entryIndex = 0; entryIndex < entries.length; entryIndex++) {
        final entry = entries[entryIndex];
        if (entry.denseCentroid == null) continue;
        final entryNorm = _vectorNorm(entry.denseCentroid!);
        if (entryNorm <= 0.0) continue;
        final similarity =
            _dot(vector, entry.denseCentroid!) / (norm * entryNorm);
        if (similarity > bestSimilarity) {
          bestSimilarity = similarity;
          bestIndex = entryIndex;
        }
      }
      if (bestIndex >= 0 && bestSimilarity >= effectiveThreshold) {
        final entry = entries[bestIndex];
        entry.members.add(thought);
        final centroid = entry.denseCentroid!;
        for (var d = 0; d < centroid.length && d < vector.length; d++) {
          centroid[d] += vector[d];
        }
      } else {
        entries.add(
          _ClusterEntry(
            [thought],
            _ClusterEntryKind.dense,
            denseCentroid: List<double>.of(vector),
          ),
        );
      }
    }
  } else {
    for (final thought in ordered) {
      final vector = index.vectors[thought.id];
      final norm = index.norms[thought.id] ?? 0.0;
      if (vector == null || norm <= 0.0) {
        // Vented / tokenless thoughts stay unclustered.
        entries.add(_ClusterEntry([thought], _ClusterEntryKind.sparse));
        continue;
      }
      var bestIndex = -1;
      var bestSimilarity = 0.0;
      for (var entryIndex = 0; entryIndex < entries.length; entryIndex++) {
        final entry = entries[entryIndex];
        if (entry.centroidNorm <= 0.0) continue;
        var dot = 0.0;
        for (final term in vector.entries) {
          dot += term.value * (entry.centroid[term.key] ?? 0.0);
        }
        if (dot <= 0.0) continue;
        final similarity = dot / (norm * entry.centroidNorm);
        if (similarity > bestSimilarity) {
          bestSimilarity = similarity;
          bestIndex = entryIndex;
        }
      }
      if (bestIndex >= 0 && bestSimilarity >= effectiveThreshold) {
        final entry = entries[bestIndex];
        entry.members.add(thought);
        for (final term in vector.entries) {
          entry.centroid[term.key] =
              (entry.centroid[term.key] ?? 0.0) + term.value;
        }
        entry.centroidNorm = math.sqrt(
          entry.centroid.values.fold<double>(
            0,
            (sum, weight) => sum + weight * weight,
          ),
        );
      } else {
        entries.add(
          _ClusterEntry(
            [thought],
            _ClusterEntryKind.sparse,
            centroid: Map.of(vector),
            centroidNorm: norm,
          ),
        );
      }
    }
  }

  final clusters = <Cluster>[];
  final unclustered = <Thought>[];
  for (final entry in entries) {
    // Clusters require at least 2 matched thoughts; solo sparks stay unclustered.
    if (entry.members.length < 2) {
      unclustered.addAll(entry.members);
      continue;
    }
    final thoughtIds = entry.members.map((member) => member.id).toList();
    final id = _clusterId(thoughtIds);
    final override = labelOverrides?[id]?.trim();
    final hasOverride = override != null && override.isNotEmpty;
    final terms = _clusterTerms(index, thoughtIds);
    final label = hasOverride
        ? override
        : _chooseLabel(
            members: entry.members,
            index: index,
            thoughtIds: thoughtIds,
            embeddings: embeddings,
            threshold: effectiveThreshold,
          );
    final recency = roundTo(
      entry.members
              .map((member) => recencyScore(member, now, windowDays))
              .fold<double>(0, (sum, value) => sum + value) /
          entry.members.length,
      3,
    );
    clusters.add(
      Cluster(
        id: id,
        label: label,
        terms: terms,
        thoughtIds: thoughtIds,
        size: entry.members.length,
        recency: recency,
        dominantState: _dominantState(entry.members),
        isManualLabel: hasOverride,
      ),
    );
  }

  clusters.sort((a, b) {
    final bySize = b.size.compareTo(a.size);
    if (bySize != 0) return bySize;
    final byRecency = b.recency.compareTo(a.recency);
    if (byRecency != 0) return byRecency;
    final byLabel = a.label.compareTo(b.label);
    if (byLabel != 0) return byLabel;
    return a.id.compareTo(b.id);
  });
  unclustered.sort((a, b) {
    final byTime = a.createdAt.compareTo(b.createdAt);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  });
  return ClusteringResult(
    clusters: clusters,
    unclustered: unclustered,
    index: index,
  );
}

Map<String, Cluster> clusterLookup(ClusteringResult clustering) {
  final lookup = <String, Cluster>{};
  for (final cluster in clustering.clusters) {
    for (final thoughtId in cluster.thoughtIds) {
      lookup[thoughtId] = cluster;
    }
  }
  return lookup;
}

/// Silent loop detection thresholds and vocabulary.
const int loopDetectionWindowDays = 14;
const int activeLoopClusterWindowDays = 30;
const int minLoopThoughts = 3;

const Set<RawEmotion> unsettledLoopEmotions = {
  RawEmotion.anxious,
  RawEmotion.frustrated,
  RawEmotion.drained,
  RawEmotion.sad,
};

/// A recurring, unsettled cluster that may deserve one quiet move card.
class LoopCandidate {
  const LoopCandidate({
    required this.clusterId,
    required this.label,
    required this.thoughtIds,
    required this.count,
    required this.days,
  });

  final String clusterId;
  final String label;
  final List<String> thoughtIds;
  final int count;
  final int days;

  String get prompt =>
      "You've circled $label $count times in $days days. "
      'Is there a move you can make in the next 24 hours?';
}

bool isLoopProneThought(Thought thought) {
  if (thought.isDeleted || thought.isParkedOrFaded || thought.isVent) {
    return false;
  }
  return thought.state == ThoughtState.tension ||
      unsettledLoopEmotions.contains(thought.emotion);
}

/// Detects active recurring loops: clusters with at least [minThoughts]
/// Tension/unsettled thoughts inside the last [windowDays], with no linked
/// Decision thought and no active snooze.
List<LoopCandidate> detectLoopCandidates(
  List<Thought> thoughts, {
  required DateTime now,
  int windowDays = loopDetectionWindowDays,
  int minThoughts = minLoopThoughts,
  Map<String, List<double>>? embeddings,
  Map<String, String>? labelOverrides,
  Set<String> snoozedClusterIds = const {},
  Set<String> linkedDecisionThoughtIds = const {},
}) {
  final end = now.toUtc();
  final recentStart = end.subtract(Duration(days: windowDays));
  final clusterStart = end.subtract(
    Duration(days: activeLoopClusterWindowDays),
  );
  final active = thoughts
      .where(
        (thought) =>
            !thought.isDeleted &&
            !thought.isParkedOrFaded &&
            !thought.isVent &&
            !thought.createdAt.isBefore(clusterStart) &&
            !thought.createdAt.isAfter(end),
      )
      .toList();
  final recentCount = active
      .where((thought) => !thought.createdAt.isBefore(recentStart))
      .length;
  if (recentCount < minThoughts) return const [];
  final clustering = clusterThoughts(
    active,
    now: end,
    windowDays: activeLoopClusterWindowDays,
    embeddings: embeddings,
    labelOverrides: labelOverrides,
  );
  final byId = {for (final thought in active) thought.id: thought};
  final candidates = <LoopCandidate>[];
  for (final cluster in clustering.clusters) {
    if (snoozedClusterIds.contains(cluster.id)) continue;
    final members = [
      for (final thoughtId in cluster.thoughtIds)
        if (byId[thoughtId] != null) byId[thoughtId]!,
    ];
    final linkedToDecision = members.any(
      (thought) =>
          thought.state == ThoughtState.decision ||
          linkedDecisionThoughtIds.contains(thought.id),
    );
    if (linkedToDecision) continue;
    final loopMembers = members
        .where(
          (thought) =>
              !thought.createdAt.isBefore(recentStart) &&
              isLoopProneThought(thought),
        )
        .toList();
    if (loopMembers.length < minThoughts) continue;
    candidates.add(
      LoopCandidate(
        clusterId: cluster.id,
        label: cluster.label,
        thoughtIds: [for (final thought in loopMembers) thought.id],
        count: loopMembers.length,
        days: windowDays,
      ),
    );
  }
  candidates.sort((a, b) {
    final byCount = b.count.compareTo(a.count);
    if (byCount != 0) return byCount;
    final byLabel = a.label.compareTo(b.label);
    if (byLabel != 0) return byLabel;
    return a.clusterId.compareTo(b.clusterId);
  });
  return candidates;
}

enum _ClusterEntryKind { sparse, dense }

class _ClusterEntry {
  _ClusterEntry(
    this.members,
    this.kind, {
    Map<String, double>? centroid,
    this.centroidNorm = 0.0,
    this.denseCentroid,
  }) : centroid = centroid ?? <String, double>{};

  final List<Thought> members;
  final _ClusterEntryKind kind;
  final Map<String, double> centroid;
  double centroidNorm;
  final List<double>? denseCentroid;
}

List<double> _normalize(List<double> values) {
  var sum = 0.0;
  for (final value in values) {
    sum += value * value;
  }
  if (sum <= 0.0) return List<double>.filled(values.length, 0.0);
  final norm = math.sqrt(sum);
  return [for (final value in values) value / norm];
}

double _vectorNorm(List<double> values) {
  var sum = 0.0;
  for (final value in values) {
    sum += value * value;
  }
  return math.sqrt(sum);
}

double _dot(List<double> first, List<double> second) {
  var sum = 0.0;
  final length = first.length < second.length ? first.length : second.length;
  for (var i = 0; i < length; i++) {
    sum += first[i] * second[i];
  }
  return sum;
}
