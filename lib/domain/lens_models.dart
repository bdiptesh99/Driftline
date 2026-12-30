import 'thought.dart';
import 'edge.dart';

class GravityCluster {
  const GravityCluster({
    required this.id,
    required this.label,
    required this.terms,
    required this.thoughtIds,
    required this.size,
    required this.recency,
    required this.brightness,
    required this.dominantState,
    this.isManualLabel = false,
    this.isReviewed = false,
  });

  final String id;
  final String label;
  final List<String> terms;
  final List<String> thoughtIds;
  final int size;
  final double recency;
  final double brightness;
  final ThoughtState dominantState;
  final bool isManualLabel;

  /// Whether at least one thought in this cluster has been reviewed
  /// (`thought.reviewStatus == ReviewStatus.reviewed`). Unreviewed
  /// clusters render neutrally; an emotion-only review counts even when
  /// `stateOrigin` remains inferred.
  final bool isReviewed;
}

class GravityLens {
  const GravityLens({
    required this.windowDays,
    required this.totalThoughts,
    required this.clusters,
    required this.recurringClusterCount,
    required this.mutedThoughtCount,
    required this.mutedThoughtIds,
  });

  final int windowDays;
  final int totalThoughts;
  final List<GravityCluster> clusters;
  final int recurringClusterCount;
  final int mutedThoughtCount;
  final List<String> mutedThoughtIds;
}

class TrajectoryPoint {
  const TrajectoryPoint({
    required this.thoughtId,
    required this.day,
    required this.date,
    required this.state,
    required this.stateOrigin,
    required this.temperature,
    this.isVent = false,
    this.ventEmotion,
    this.ventBoost,
    this.isReviewed = false,
  });

  final String thoughtId;
  final double day;
  final String date;
  final ThoughtState state;
  final StateOrigin stateOrigin;
  final int? temperature;

  /// Whether the underlying thought has been reviewed by the user
  /// (`thought.reviewStatus == ReviewStatus.reviewed`). Unreviewed
  /// points render neutrally; reviewed points are coloured by state.
  final bool isReviewed;

  /// Vent pulses render as subtle textless markers on the trajectory.
  final bool isVent;
  final String? ventEmotion;
  final double? ventBoost;
}

class TrajectoryThread {
  const TrajectoryThread({
    required this.id,
    required this.label,
    required this.thoughtIds,
    required this.points,
    required this.startDay,
    required this.endDay,
  });

  final String id;
  final String label;
  final List<String> thoughtIds;
  final List<TrajectoryPoint> points;
  final double startDay;
  final double endDay;
}

class TrajectoryEdge {
  const TrajectoryEdge({
    required this.id,
    required this.fromThoughtId,
    required this.toThoughtId,
    required this.fromThreadId,
    required this.toThreadId,
    required this.kind,
    required this.status,
    required this.confidence,
  });

  final String id;
  final String fromThoughtId;
  final String toThoughtId;
  final String fromThreadId;
  final String toThreadId;
  final EdgeKind kind;
  final EdgeStatus status;
  final double confidence;
}

class TrajectoryDecision {
  const TrajectoryDecision({
    required this.thoughtId,
    required this.threadId,
    required this.day,
    required this.stateOrigin,
    this.isReviewed = false,
  });

  final String thoughtId;
  final String threadId;
  final double day;
  final StateOrigin stateOrigin;

  /// Whether the underlying thought has been reviewed by the user
  /// (`thought.reviewStatus == ReviewStatus.reviewed`).
  final bool isReviewed;
}

class TrajectoryEvent {
  const TrajectoryEvent({
    required this.type,
    required this.day,
    required this.label,
    this.thoughtId,
    this.threadId,
    this.edgeId,
    this.fromThreadId,
    this.toThreadId,
    this.kind,
  });

  final String type;
  final double day;
  final String label;
  final String? thoughtId;
  final String? threadId;
  final String? edgeId;
  final String? fromThreadId;
  final String? toThreadId;
  final EdgeKind? kind;
}

class TrajectoryLens {
  const TrajectoryLens({
    required this.windowDays,
    required this.totalThoughts,
    required this.threads,
    required this.edges,
    required this.decisions,
    required this.events,
  });

  final int windowDays;
  final int totalThoughts;
  final List<TrajectoryThread> threads;
  final List<TrajectoryEdge> edges;
  final List<TrajectoryDecision> decisions;
  final List<TrajectoryEvent> events;
}

class TemperaturePoint {
  const TemperaturePoint({
    required this.thoughtId,
    required this.day,
    required this.date,
    required this.value,
    required this.band,
    required this.source,
    required this.state,
    required this.ventBoost,
  });

  final String thoughtId;
  final double day;
  final String date;
  final double value;
  final String band;

  /// `user` when self-reported, `inferred` otherwise.
  final String source;
  final ThoughtState state;
  final double ventBoost;

  /// Glow intensity; vent pulse intensity boosts the glow.
  double get glow => (value + ventBoost).clamp(1.0, 5.0).toDouble();
}

class TemperatureDaily {
  const TemperatureDaily({
    required this.date,
    required this.avgTemperature,
    required this.band,
    required this.count,
  });

  final String date;
  final double avgTemperature;
  final String band;
  final int count;
}

class AnchorReflection {
  const AnchorReflection({
    required this.id,
    required this.label,
    required this.thoughtIds,
    required this.size,
    required this.anchorCount,
    required this.avgTemperature,
    required this.score,
  });

  final String id;
  final String label;
  final List<String> thoughtIds;
  final int size;
  final int anchorCount;
  final double avgTemperature;
  final double score;
}

class FogLoop {
  const FogLoop({
    required this.id,
    required this.label,
    required this.thoughtIds,
    required this.size,
    required this.tensionCount,
    required this.avgTemperature,
    required this.score,
  });

  final String id;
  final String label;
  final List<String> thoughtIds;
  final int size;
  final int tensionCount;
  final double avgTemperature;
  final double score;
}

class TemperatureLens {
  const TemperatureLens({
    required this.windowDays,
    required this.totalThoughts,
    required this.points,
    required this.daily,
    required this.anchors,
    required this.fogLoops,
    required this.clusterCount,
    required this.unclusteredCount,
  });

  final int windowDays;
  final int totalThoughts;
  final List<TemperaturePoint> points;
  final List<TemperatureDaily> daily;
  final List<AnchorReflection> anchors;
  final List<FogLoop> fogLoops;
  final int clusterCount;
  final int unclusteredCount;
}

class HeadspaceCenter {
  const HeadspaceCenter({required this.x, required this.y, required this.z});
  final double x;
  final double y;
  final double z;
}

class HeadspaceCluster {
  const HeadspaceCluster({
    required this.id,
    required this.label,
    required this.size,
    required this.weight,
    required this.thoughtIds,
    required this.center,
  });

  final String id;
  final String label;
  final int size;
  final double weight;
  final List<String> thoughtIds;
  final HeadspaceCenter center;
}

class HeadspacePoint {
  const HeadspacePoint({
    required this.thoughtId,
    required this.clusterId,
    required this.clusterLabel,
    required this.x,
    required this.y,
    required this.z,
    required this.size,
    required this.recency,
    required this.state,
    required this.temperature,
    required this.active,
    required this.settled,
    required this.bridgeCount,
    required this.ventMode,
    this.isReviewed = false,
    this.userState,
    this.userEmotion,
  });

  final String thoughtId;
  final String? clusterId;
  final String? clusterLabel;
  final double x;
  final double y;
  final double z;
  final double size;
  final double recency;
  final ThoughtState state;
  final int? temperature;
  final bool active;
  final bool settled;
  final int bridgeCount;
  final String ventMode;

  /// Whether the underlying thought has been reviewed by the user.
  ///
  /// Unreviewed bubbles stay neutral in Headspace; only reviewed bubbles
  /// expose user-chosen state/emotion below.
  final bool isReviewed;

  /// User-chosen state, set only when [isReviewed] is true.
  final ThoughtState? userState;

  /// User-chosen emotion (wire form), set only when [isReviewed] is true.
  final String? userEmotion;
}

class HeadspaceBridge {
  const HeadspaceBridge({
    required this.edgeId,
    required this.fromThoughtId,
    required this.toThoughtId,
    required this.fromClusterId,
    required this.toClusterId,
    required this.kind,
    required this.status,
  });

  final String edgeId;
  final String fromThoughtId;
  final String toThoughtId;
  final String? fromClusterId;
  final String? toClusterId;
  final EdgeKind kind;
  final EdgeStatus status;
}

class HeadspaceLens {
  const HeadspaceLens({
    required this.windowDays,
    required this.totalThoughts,
    required this.clusters,
    required this.points,
    required this.bridges,
  });

  final int windowDays;
  final int totalThoughts;
  final List<HeadspaceCluster> clusters;
  final List<HeadspacePoint> points;
  final List<HeadspaceBridge> bridges;
}
