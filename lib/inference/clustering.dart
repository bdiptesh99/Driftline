import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import '../domain/thought.dart';
import 'similarity.dart';

const double clusterThreshold = 0.20;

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
  });

  final String id;
  final String label;
  final List<String> terms;
  final List<String> thoughtIds;
  final int size;
  final double recency;
  final ThoughtState dominantState;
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

List<String> _clusterTerms(SimilarityIndex index, List<String> thoughtIds) {
  final weights = <String, double>{};
  for (final thoughtId in thoughtIds) {
    for (final token in index.tokens[thoughtId] ?? const <String>[]) {
      weights[token] = (weights[token] ?? 0.0) + (index.idf[token] ?? 1.0);
    }
  }
  final ranked = weights.keys.toList()
    ..sort((a, b) {
      final byWeight = (weights[b] ?? 0.0).compareTo(weights[a] ?? 0.0);
      if (byWeight != 0) return byWeight;
      return a.compareTo(b);
    });
  return ranked.take(3).toList();
}

ClusteringResult clusterThoughts(
  List<Thought> thoughts, {
  required DateTime now,
  int windowDays = 30,
  double threshold = clusterThreshold,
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

  final entries = <_ClusterEntry>[];
  for (final thought in ordered) {
    final vector = index.vectors[thought.id];
    final norm = index.norms[thought.id] ?? 0.0;
    if (vector == null || norm <= 0.0) {
      // Vented / tokenless thoughts stay unclustered.
      entries.add(_ClusterEntry([thought], {}, 0.0));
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
    if (bestIndex >= 0 && bestSimilarity >= threshold) {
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
      entries.add(_ClusterEntry([thought], Map.of(vector), norm));
    }
  }

  final clusters = <Cluster>[];
  final unclustered = <Thought>[];
  for (final entry in entries) {
    if (entry.members.length < 2) {
      unclustered.addAll(entry.members);
      continue;
    }
    final thoughtIds = entry.members.map((member) => member.id).toList();
    final terms = _clusterTerms(index, thoughtIds);
    final label = terms.length >= 2
        ? '${terms[0]} · ${terms[1]}'
        : terms.isNotEmpty
        ? terms[0]
        : 'Untitled';
    final recency = roundTo(
      entry.members
              .map((member) => recencyScore(member, now, windowDays))
              .fold<double>(0, (sum, value) => sum + value) /
          entry.members.length,
      3,
    );
    clusters.add(
      Cluster(
        id: _clusterId(thoughtIds),
        label: label,
        terms: terms,
        thoughtIds: thoughtIds,
        size: entry.members.length,
        recency: recency,
        dominantState: _dominantState(entry.members),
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

class _ClusterEntry {
  _ClusterEntry(this.members, this.centroid, this.centroidNorm);

  final List<Thought> members;
  final Map<String, double> centroid;
  double centroidNorm;
}
