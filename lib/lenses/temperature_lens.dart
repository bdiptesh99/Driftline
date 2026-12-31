import '../domain/edge.dart';
import '../domain/emotion.dart';
import '../domain/lens_models.dart';
import '../domain/thought.dart';
import '../inference/clustering.dart';
import '../inference/similarity.dart';
import 'window.dart';

const Map<ThoughtState, double> stateBaseTemperature = {
  ThoughtState.decision: 4.0,
  ThoughtState.anchor: 4.4,
  ThoughtState.spark: 3.0,
  ThoughtState.tension: 2.0,
};

const List<String> positiveTemperatureWords = [
  'calm',
  'clear',
  'steady',
  'grateful',
  'ease',
  'relief',
  'ground',
  'breath',
  'gentle',
  'hope',
];

const List<String> negativeTemperatureWords = [
  'worr',
  'anxi',
  'stuck',
  'fog',
  'overwhelm',
  'dread',
  'stress',
  'fear',
  'tense',
  'tired',
  'heavy',
];

String temperatureBand(double value) {
  if (value <= 2.5) return 'tense';
  if (value >= 3.5) return 'calm';
  return 'neutral';
}

double estimateTemperatureFrom({required ThoughtState state, String? content}) {
  var value = stateBaseTemperature[state]!;
  if (content != null) {
    final text = content.toLowerCase();
    final positive = positiveTemperatureWords
        .where((word) => text.contains(word))
        .length;
    final negative = negativeTemperatureWords
        .where((word) => text.contains(word))
        .length;
    value +=
        0.25 * (positive > 2 ? 2 : positive) -
        0.25 * (negative > 2 ? 2 : negative);
  }
  return double.parse(value.clamp(1.0, 5.0).toStringAsFixed(2));
}

/// Temperature valence comes from the unified raw emotion vocabulary.
double estimateTemperature(Thought thought) => thought.emotion.valence;

({double value, String source}) resolveTemperature(Thought thought) {
  // Phase 1.5 reads the unified emotion valence. Legacy numeric temperature is
  // migrated/backfilled into emotion + origin and kept only as history.
  final source = thought.emotionOrigin == EmotionOrigin.user
      ? 'user'
      : 'inferred';
  return (value: thought.emotion.valence, source: source);
}

/// One band of the reviewed-emotion breakdown, counted only from emotions
/// the user chose (see [reviewedEmotionBreakdown]).
class ReviewedEmotionShare {
  const ReviewedEmotionShare({
    required this.band,
    required this.count,
    required this.share,
    required this.averageValue,
  });

  /// Temperature band derived from the user's chosen emotion valence:
  /// `calm`, `neutral`, or `tense`.
  final String band;
  final int count;

  /// Fraction of the reviewed total, in 0..1.
  final double share;
  final double averageValue;

  String get label => switch (band) {
    'calm' => 'Calm',
    'tense' => 'Tense',
    _ => 'Neutral',
  };
}

/// Reviewed-only emotional distribution for the Temperature lens.
///
/// Counts a point only when it carries a user-chosen emotion
/// (`source == 'user'`, i.e. a reviewed thought) or is a vent pulse
/// (`ventBoost > 0`). A vent pulse counts once, however large its boost:
/// it is a single user-chosen emotion, not a weighted guess. Unreviewed,
/// machine-inferred points are excluded entirely so they can neither
/// pre-label nor skew the distribution. Each point counts at most once,
/// even when it is both reviewed and a vent pulse.
class ReviewedEmotionBreakdown {
  const ReviewedEmotionBreakdown({required this.entries, required this.total});

  final List<ReviewedEmotionShare> entries;
  final int total;

  bool get isEmpty => total == 0;
}

ReviewedEmotionBreakdown reviewedEmotionBreakdown(
  List<TemperaturePoint> points,
) {
  final counts = <String, int>{};
  final valueSums = <String, double>{};
  for (final point in points) {
    if (point.source != 'user' && point.ventBoost <= 0) continue;
    counts.update(point.band, (value) => value + 1, ifAbsent: () => 1);
    valueSums.update(
      point.band,
      (value) => value + point.value,
      ifAbsent: () => point.value,
    );
  }
  final total = counts.values.fold<int>(0, (sum, value) => sum + value);
  if (total == 0) {
    return const ReviewedEmotionBreakdown(entries: [], total: 0);
  }
  // Fixed valence order keeps the ring stable as counts change.
  const order = ['calm', 'neutral', 'tense'];
  final entries = [
    for (final band in order)
      if (counts[band] != null)
        ReviewedEmotionShare(
          band: band,
          count: counts[band]!,
          share: counts[band]! / total,
          averageValue: roundTo(valueSums[band]! / counts[band]!, 2),
        ),
  ];
  return ReviewedEmotionBreakdown(entries: entries, total: total);
}

TemperatureLens buildTemperature(
  List<Thought> thoughts,
  List<Edge> edges, {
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
  final resolved = {
    for (final thought in windowThoughts)
      thought.id: resolveTemperature(thought),
  };

  final points = <TemperaturePoint>[];
  for (final thought in windowThoughts) {
    final temperature = resolved[thought.id]!;
    points.add(
      TemperaturePoint(
        thoughtId: thought.id,
        day: dayNumber(thought, bounds.start, bounds.end, days),
        date: isoDate(thought.createdAt),
        value: temperature.value,
        band: temperatureBand(temperature.value),
        source: temperature.source,
        state: thought.state,
        ventBoost: thought.pulse?.intensityBoost ?? 0.0,
      ),
    );
  }

  final dailyGroups = <String, List<double>>{};
  for (final point in points) {
    dailyGroups.putIfAbsent(point.date, () => []).add(point.value);
  }
  final dailyDates = dailyGroups.keys.toList()..sort();
  final daily = [
    for (final date in dailyDates)
      () {
        final values = dailyGroups[date]!;
        final average =
            values.fold<double>(0, (sum, value) => sum + value) / values.length;
        return TemperatureDaily(
          date: date,
          avgTemperature: roundTo(average, 2),
          band: temperatureBand(average),
          count: values.length,
        );
      }(),
  ];

  final activeEdges = edges
      .where(
        (edge) =>
            !edge.isDeleted &&
            edge.status != EdgeStatus.rejected &&
            thoughtById.containsKey(edge.fromThoughtId) &&
            thoughtById.containsKey(edge.toThoughtId),
      )
      .toList();
  final acceptedResolutions = <String>{
    for (final edge in activeEdges)
      if (edge.kind == EdgeKind.pullsToward &&
          edge.status == EdgeStatus.accepted &&
          thoughtById[edge.toThoughtId]?.state == ThoughtState.decision)
        edge.fromThoughtId,
  };

  final anchors = <AnchorReflection>[];
  final fogLoops = <FogLoop>[];
  double averageFor(List<Thought> items) => roundTo(
    items
            .map((item) => resolved[item.id]!.value)
            .fold<double>(0, (sum, value) => sum + value) /
        items.length,
    2,
  );
  for (final cluster in clustering.clusters) {
    final members = [
      for (final thoughtId in cluster.thoughtIds) thoughtById[thoughtId]!,
    ];
    final anchorMembers = members
        .where((item) => item.state == ThoughtState.anchor)
        .toList();
    final tensionMembers = members
        .where((item) => item.state == ThoughtState.tension)
        .toList();
    final decisionCount = members
        .where((item) => item.state == ThoughtState.decision)
        .length;
    if (anchorMembers.isNotEmpty) {
      final anchorIds = [for (final item in anchorMembers) item.id];
      final anchorIdSet = anchorIds.toSet();
      final avgTemperature = averageFor(anchorMembers);
      final steadyingEdges = activeEdges
          .where(
            (edge) =>
                edge.kind == EdgeKind.steadies &&
                anchorIdSet.contains(edge.fromThoughtId),
          )
          .length;
      anchors.add(
        AnchorReflection(
          id: cluster.id,
          label: cluster.label,
          thoughtIds: anchorIds,
          size: anchorMembers.length,
          anchorCount: anchorMembers.length,
          avgTemperature: avgTemperature,
          score: roundTo(
            anchorMembers.length * 2.0 +
                steadyingEdges * 1.5 +
                (avgTemperature - 3.0),
            2,
          ),
        ),
      );
    }
    final resolvedToDecision = cluster.thoughtIds.any(
      (thoughtId) => acceptedResolutions.contains(thoughtId),
    );
    if (tensionMembers.length >= 2 &&
        decisionCount == 0 &&
        !resolvedToDecision) {
      final avgTemperature = averageFor(tensionMembers);
      fogLoops.add(
        FogLoop(
          id: cluster.id,
          label: cluster.label,
          thoughtIds: [for (final item in tensionMembers) item.id],
          size: tensionMembers.length,
          tensionCount: tensionMembers.length,
          avgTemperature: avgTemperature,
          score: roundTo(
            tensionMembers.length * 1.5 + (3.0 - avgTemperature),
            2,
          ),
        ),
      );
    }
  }
  anchors.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byLabel = a.label.compareTo(b.label);
    if (byLabel != 0) return byLabel;
    return a.id.compareTo(b.id);
  });
  fogLoops.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byLabel = a.label.compareTo(b.label);
    if (byLabel != 0) return byLabel;
    return a.id.compareTo(b.id);
  });

  return TemperatureLens(
    windowDays: days,
    totalThoughts: windowThoughts.length,
    points: points,
    daily: daily,
    anchors: anchors.take(6).toList(),
    fogLoops: fogLoops.take(6).toList(),
    clusterCount: clustering.clusters.length,
    unclusteredCount: clustering.unclustered.length,
  );
}
