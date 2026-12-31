import '../domain/edge.dart';
import '../domain/lens_models.dart';
import '../domain/thought.dart';
import '../inference/clustering.dart';
import 'window.dart';

const String driftingThreadId = 'drifting';
const int maxTrajectoryThreads = 8;
const String lookbackFadedEventType = 'lookback_faded';
const String lookbackResolvedEventType = 'lookback_resolved';

TrajectoryLens buildTrajectory(
  List<Thought> thoughts,
  List<Edge> edges, {
  required DateTime now,
  int days = defaultWindowDays,
  Map<String, List<double>>? embeddings,
  Map<String, String>? clusterLabels,
  List<LookbackCheckIn> lookbackCheckIns = const [],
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
  final lookup = clusterLookup(clustering);
  final thoughtById = {
    for (final thought in windowThoughts) thought.id: thought,
  };
  final thoughtDays = {
    for (final thought in windowThoughts)
      thought.id: dayNumber(thought, bounds.start, bounds.end, days),
  };

  final threads = <TrajectoryThread>[];
  for (final cluster in clustering.clusters.take(maxTrajectoryThreads)) {
    threads.add(
      _buildThread(
        cluster.id,
        cluster.label,
        cluster.thoughtIds,
        thoughtById,
        thoughtDays,
      ),
    );
  }
  if (clustering.unclustered.isNotEmpty) {
    threads.add(
      _buildThread(
        driftingThreadId,
        'Drifting',
        clustering.unclustered.map((thought) => thought.id).toList(),
        thoughtById,
        thoughtDays,
      ),
    );
  }
  threads.sort((a, b) {
    final byStart = a.startDay.compareTo(b.startDay);
    if (byStart != 0) return byStart;
    final byLabel = a.label.compareTo(b.label);
    if (byLabel != 0) return byLabel;
    return a.id.compareTo(b.id);
  });

  String threadIdFor(String thoughtId) =>
      lookup[thoughtId]?.id ?? driftingThreadId;

  final activeEdges = edges
      .where(
        (edge) =>
            !edge.isDeleted &&
            edge.status != EdgeStatus.rejected &&
            thoughtById.containsKey(edge.fromThoughtId) &&
            thoughtById.containsKey(edge.toThoughtId),
      )
      .toList();

  final trajectoryEdges = [
    for (final edge in activeEdges)
      TrajectoryEdge(
        id: edge.id,
        fromThoughtId: edge.fromThoughtId,
        toThoughtId: edge.toThoughtId,
        fromThreadId: threadIdFor(edge.fromThoughtId),
        toThreadId: threadIdFor(edge.toThoughtId),
        kind: edge.kind,
        status: edge.status,
        confidence: edge.confidence,
      ),
  ];

  final decisions = [
    for (final thought in windowThoughts)
      if (thought.state == ThoughtState.decision)
        TrajectoryDecision(
          thoughtId: thought.id,
          threadId: threadIdFor(thought.id),
          day: thoughtDays[thought.id]!,
          stateOrigin: thought.stateOrigin,
          isReviewed: thought.reviewStatus == ReviewStatus.reviewed,
        ),
  ];

  final latestLookbacks = <String, LookbackCheckIn>{};
  for (final checkIn in lookbackCheckIns) {
    latestLookbacks[checkIn.targetId] = checkIn;
  }
  final threadIds = {for (final thread in threads) thread.id};
  final windowThoughtIds = {for (final thought in windowThoughts) thought.id};
  final lookbackEvents = <TrajectoryEvent>[];
  for (final entry in latestLookbacks.entries) {
    final targetId = entry.key;
    final checkIn = entry.value;
    if (checkIn.outcome != LookbackOutcome.faded &&
        checkIn.outcome != LookbackOutcome.resolved) {
      continue;
    }
    final isCluster = threadIds.contains(targetId);
    if (!isCluster && !windowThoughtIds.contains(targetId)) continue;
    final faded = checkIn.outcome == LookbackOutcome.faded;
    lookbackEvents.add(
      TrajectoryEvent(
        type: faded ? lookbackFadedEventType : lookbackResolvedEventType,
        day: _dayForDate(checkIn.checkedAt, bounds.start, bounds.end, days),
        thoughtId: isCluster ? null : targetId,
        threadId: isCluster ? targetId : threadIdFor(targetId),
        label: faded ? 'Looked back: faded' : 'Looked back: resolved',
      ),
    );
  }

  final events = <TrajectoryEvent>[
    for (final decision in decisions)
      TrajectoryEvent(
        type: 'crystallize',
        day: decision.day,
        thoughtId: decision.thoughtId,
        threadId: decision.threadId,
        label: 'Crystallizing into a decision',
      ),
    for (final thought in windowThoughts)
      if (thought.isVent)
        TrajectoryEvent(
          type: 'pulse',
          day: thoughtDays[thought.id]!,
          thoughtId: thought.id,
          threadId: threadIdFor(thought.id),
          label: 'Released pulse',
        ),
    ...lookbackEvents,
  ];
  for (final edge in activeEdges) {
    final fromThread = threadIdFor(edge.fromThoughtId);
    final toThread = threadIdFor(edge.toThoughtId);
    if (fromThread == toThread) continue;
    final fromDay = thoughtDays[edge.fromThoughtId]!;
    final toDay = thoughtDays[edge.toThoughtId]!;
    events.add(
      TrajectoryEvent(
        type: 'merge',
        day: fromDay > toDay ? fromDay : toDay,
        edgeId: edge.id,
        fromThreadId: fromThread,
        toThreadId: toThread,
        kind: edge.kind,
        label: '${edge.kind.label} across threads',
      ),
    );
  }
  events.sort((a, b) {
    final byDay = a.day.compareTo(b.day);
    if (byDay != 0) return byDay;
    final byType = a.type.compareTo(b.type);
    if (byType != 0) return byType;
    return a.label.compareTo(b.label);
  });

  return TrajectoryLens(
    windowDays: days,
    totalThoughts: windowThoughts.length,
    threads: threads,
    edges: trajectoryEdges,
    decisions: decisions,
    events: events,
  );
}

double _dayForDate(DateTime timestamp, DateTime start, DateTime end, int days) {
  final total = end.toUtc().difference(start.toUtc()).inMilliseconds;
  if (total <= 0) return 0;
  final elapsed = timestamp.toUtc().difference(start.toUtc()).inMilliseconds;
  return (elapsed / total).clamp(0.0, 1.0) * days;
}

TrajectoryThread _buildThread(
  String id,
  String label,
  List<String> thoughtIds,
  Map<String, Thought> thoughtById,
  Map<String, double> thoughtDays,
) {
  final points = <TrajectoryPoint>[];
  for (final thoughtId in thoughtIds) {
    final thought = thoughtById[thoughtId]!;
    points.add(
      TrajectoryPoint(
        thoughtId: thoughtId,
        day: thoughtDays[thoughtId]!,
        date: isoDate(thought.createdAt),
        state: thought.state,
        stateOrigin: thought.stateOrigin,
        temperature: thought.temperature,
        isVent: thought.isVent,
        ventEmotion: thought.isVent
            ? (thought.pulse?.emotion ?? thought.emotion.wire)
            : null,
        ventBoost: thought.isVent ? thought.pulse?.intensityBoost : null,
        isReviewed: thought.reviewStatus == ReviewStatus.reviewed,
      ),
    );
  }
  points.sort((a, b) {
    final byDay = a.day.compareTo(b.day);
    if (byDay != 0) return byDay;
    return a.thoughtId.compareTo(b.thoughtId);
  });
  final days = points.map((point) => point.day).toList();
  final startDay = days.reduce((a, b) => a < b ? a : b);
  final endDay = days.reduce((a, b) => a > b ? a : b);
  return TrajectoryThread(
    id: id,
    label: label,
    thoughtIds: thoughtIds,
    points: points,
    startDay: startDay,
    endDay: endDay,
  );
}
