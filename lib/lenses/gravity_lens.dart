import '../domain/lens_models.dart';
import '../domain/thought.dart';
import '../inference/clustering.dart';
import '../inference/similarity.dart';
import 'window.dart';

const int maxGravityClusters = 6;

GravityLens buildGravity(
  List<Thought> thoughts, {
  required DateTime now,
  int days = defaultWindowDays,
  Map<String, List<double>>? embeddings,
  Map<String, String>? clusterLabels,
}) {
  final bounds = windowBounds(now, days);
  final windowThoughts = thoughtsInWindow(
    thoughts,
    bounds.start,
    bounds.end,
  ).where((thought) => !thought.isParkedOrFaded).toList();
  final clustering = clusterThoughts(
    windowThoughts,
    now: bounds.end,
    windowDays: days,
    embeddings: embeddings,
    labelOverrides: clusterLabels,
  );
  final thoughtById = {
    for (final thought in windowThoughts) thought.id: thought,
  };
  final shown = clustering.clusters.take(maxGravityClusters).toList();
  final hidden = clustering.clusters.skip(maxGravityClusters).toList();
  final muted = [
    ...clustering.unclustered.map((thought) => thought.id),
    ...hidden.expand((cluster) => cluster.thoughtIds),
  ];

  return GravityLens(
    windowDays: days,
    totalThoughts: windowThoughts.length,
    clusters: [
      for (final cluster in shown)
        GravityCluster(
          id: cluster.id,
          label: cluster.label,
          terms: cluster.terms,
          thoughtIds: cluster.thoughtIds,
          size: cluster.size,
          recency: cluster.recency,
          brightness: roundTo(0.35 + 0.65 * cluster.recency, 3),
          dominantState: cluster.dominantState,
          isManualLabel: cluster.isManualLabel,
          isReviewed: cluster.thoughtIds.any(
            (thoughtId) =>
                thoughtById[thoughtId]?.reviewStatus == ReviewStatus.reviewed,
          ),
        ),
    ],
    recurringClusterCount: clustering.clusters.length,
    mutedThoughtCount:
        clustering.unclustered.length +
        hidden.fold<int>(0, (sum, cluster) => sum + cluster.size),
    mutedThoughtIds: muted,
  );
}
