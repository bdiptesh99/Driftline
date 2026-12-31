import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import '../domain/edge.dart';
import '../domain/lens_models.dart';
import '../domain/thought.dart';
import '../inference/clustering.dart';
import '../inference/similarity.dart';
import 'window.dart';

const int maxHeadspaceClusters = 8;

double _clamp(double value, [double low = -1.0, double high = 1.0]) =>
    math.max(low, math.min(high, value));

Map<String, HeadspaceCenter> _clusterCenters(List<Cluster> clusters) {
  final centers = <String, HeadspaceCenter>{};
  final sorted = [...clusters]..sort((a, b) => a.id.compareTo(b.id));
  final count = sorted.length;
  for (var index = 0; index < count; index++) {
    final cluster = sorted[index];
    if (count == 1) {
      centers[cluster.id] = const HeadspaceCenter(x: 0, y: 0, z: 0);
      continue;
    }
    final angle = 2.0 * math.pi * index / count - math.pi / 2.0;
    centers[cluster.id] = HeadspaceCenter(
      x: roundTo(math.cos(angle) * 0.62, 4),
      y: roundTo(math.sin(angle) * 0.48, 4),
      z: roundTo(-0.12 + 0.24 * (index % 2), 4),
    );
  }
  return centers;
}

/// Deterministic jitter seeded from the first 16 hex chars of sha1(thought_id).
///
/// We fold the 64-bit digest into a 32-bit seed so the sequence is identical
/// on Dart VM and web (JavaScript bitwise ints are 32-bit).
({double dx, double dy, double dz}) _jitter(String thoughtId, double spread) {
  final digest = sha1.convert(utf8.encode(thoughtId)).toString();
  final high = int.parse(digest.substring(0, 8), radix: 16);
  final low = int.parse(digest.substring(8, 16), radix: 16);
  final rng = math.Random(high ^ low);
  return (
    dx: roundTo((rng.nextDouble() - 0.5) * 2.0 * spread, 4),
    dy: roundTo((rng.nextDouble() - 0.5) * 2.0 * spread, 4),
    dz: roundTo((rng.nextDouble() - 0.5) * 1.2 * spread, 4),
  );
}

HeadspaceLens buildHeadspace(
  List<Thought> thoughts,
  List<Edge> edges, {
  required DateTime now,
  int days = defaultWindowDays,
  Map<String, List<double>>? embeddings,
  Map<String, String>? clusterLabels,
}) {
  final bounds = windowBounds(now, days);
  // Vent pulses are textless emotional markers and never enter Headspace
  // bubbles, clusters or bridges.
  final windowThoughts = thoughtsInWindow(
    thoughts,
    bounds.start,
    bounds.end,
  ).where((thought) => !thought.isVent && !thought.isParkedOrFaded).toList();
  final clustering = clusterThoughts(
    windowThoughts,
    now: bounds.end,
    windowDays: days,
    embeddings: embeddings,
    labelOverrides: clusterLabels,
  );
  final recurring = clustering.clusters.take(maxHeadspaceClusters).toList();
  final lookup = clusterLookup(clustering);
  final thoughtById = {
    for (final thought in windowThoughts) thought.id: thought,
  };
  final centers = _clusterCenters(recurring);

  // Solo sparks (unclustered or beyond the visible cluster cap) get their own
  // deterministic orbit outside the cluster ring instead of piling up at the
  // center.
  final soloIds = <String>[];
  for (final thought in windowThoughts) {
    final cluster = lookup[thought.id];
    if (cluster == null || !centers.containsKey(cluster.id)) {
      soloIds.add(thought.id);
    }
  }
  final soloCenters = <String, HeadspaceCenter>{};
  for (var index = 0; index < soloIds.length; index++) {
    final angle =
        2.0 * math.pi * index / math.max(1, soloIds.length) + math.pi / 4.0;
    soloCenters[soloIds[index]] = HeadspaceCenter(
      x: roundTo(math.cos(angle) * 0.88, 4),
      y: roundTo(math.sin(angle) * 0.76, 4),
      z: roundTo(index.isEven ? 0.18 : -0.18, 4),
    );
  }

  final activeEdges = edges
      .where(
        (edge) =>
            !edge.isDeleted &&
            edge.status != EdgeStatus.rejected &&
            thoughtById.containsKey(edge.fromThoughtId) &&
            thoughtById.containsKey(edge.toThoughtId),
      )
      .toList();

  final degree = <String, int>{
    for (final thought in windowThoughts) thought.id: 0,
  };
  for (final edge in activeEdges) {
    degree[edge.fromThoughtId] = (degree[edge.fromThoughtId] ?? 0) + 1;
    degree[edge.toThoughtId] = (degree[edge.toThoughtId] ?? 0) + 1;
  }

  final positions = <String, List<double>>{};
  for (final thought in windowThoughts) {
    final cluster = lookup[thought.id];
    final HeadspaceCenter center;
    final double spread;
    if (cluster != null && centers.containsKey(cluster.id)) {
      center = centers[cluster.id]!;
      spread = 0.15 + 0.04 * math.min(cluster.size, 6);
    } else {
      center =
          soloCenters[thought.id] ??
          const HeadspaceCenter(x: 0.88, y: 0.76, z: 0);
      spread = 0.06;
    }
    final jitter = _jitter(thought.id, spread);
    final recency = recencyScore(thought, bounds.end, days);
    final activeBoost = thought.state == ThoughtState.tension
        ? 0.18
        : (thought.state == ThoughtState.decision ||
              thought.state == ThoughtState.anchor)
        ? -0.14
        : 0.0;
    final z = center.z + jitter.dz + (recency - 0.5) * 0.35 + activeBoost;
    positions[thought.id] = [
      roundTo(_clamp(center.x + jitter.dx), 4),
      roundTo(_clamp(center.y + jitter.dy), 4),
      roundTo(_clamp(z), 4),
    ];
  }

  final bridges = <HeadspaceBridge>[];
  final bridgeCount = <String, int>{
    for (final thought in windowThoughts) thought.id: 0,
  };
  final bridgeEdges =
      <({Edge edge, String? fromClusterId, String? toClusterId})>[];
  for (final edge in activeEdges) {
    final fromClusterId = lookup[edge.fromThoughtId]?.id;
    final toClusterId = lookup[edge.toThoughtId]?.id;
    if (fromClusterId == toClusterId) continue;
    bridgeEdges.add((
      edge: edge,
      fromClusterId: fromClusterId,
      toClusterId: toClusterId,
    ));
    bridgeCount[edge.fromThoughtId] =
        (bridgeCount[edge.fromThoughtId] ?? 0) + 1;
    bridgeCount[edge.toThoughtId] = (bridgeCount[edge.toThoughtId] ?? 0) + 1;
  }

  // Pull bridging thoughts gently toward the space between their neighborhoods.
  for (final bridge in bridgeEdges) {
    final edge = bridge.edge;
    final firstCenter =
        centers[bridge.fromClusterId] ??
        const HeadspaceCenter(x: 0, y: 0, z: 0);
    final secondCenter =
        centers[bridge.toClusterId] ?? const HeadspaceCenter(x: 0, y: 0, z: 0);
    final midpointX = (firstCenter.x + secondCenter.x) / 2.0;
    final midpointY = (firstCenter.y + secondCenter.y) / 2.0;
    final midpointZ = (firstCenter.z + secondCenter.z) / 2.0;
    for (final thoughtId in [edge.fromThoughtId, edge.toThoughtId]) {
      final current = positions[thoughtId]!;
      positions[thoughtId] = [
        roundTo(_clamp(current[0] * 0.74 + midpointX * 0.26), 4),
        roundTo(_clamp(current[1] * 0.74 + midpointY * 0.26), 4),
        roundTo(_clamp(current[2] * 0.74 + midpointZ * 0.26), 4),
      ];
    }
    bridges.add(
      HeadspaceBridge(
        edgeId: edge.id,
        fromThoughtId: edge.fromThoughtId,
        toThoughtId: edge.toThoughtId,
        fromClusterId: bridge.fromClusterId,
        toClusterId: bridge.toClusterId,
        kind: edge.kind,
        status: edge.status,
      ),
    );
  }

  final points = <HeadspacePoint>[];
  for (final thought in windowThoughts) {
    final cluster = lookup[thought.id];
    final clusterSize = cluster?.size ?? 1;
    final weight = roundTo(
      _clamp(
        0.55 + 0.25 * math.sqrt(clusterSize) + 0.14 * (degree[thought.id] ?? 0),
        0.5,
        2.2,
      ),
      3,
    );
    final recency = recencyScore(thought, bounds.end, days);
    final position = positions[thought.id]!;
    final isReviewed = thought.reviewedAt != null;
    points.add(
      HeadspacePoint(
        thoughtId: thought.id,
        clusterId: cluster?.id,
        clusterLabel: isReviewed ? cluster?.label : null,
        x: position[0],
        y: position[1],
        z: position[2],
        size: weight,
        recency: recency,
        state: thought.state,
        temperature: thought.temperature,
        active:
            thought.state == ThoughtState.tension ||
            (thought.state == ThoughtState.spark && recency >= 0.5),
        settled:
            thought.state == ThoughtState.decision ||
            thought.state == ThoughtState.anchor,
        bridgeCount: bridgeCount[thought.id] ?? 0,
        ventMode: thought.ventMode.wire,
        isReviewed: isReviewed,
        userState: isReviewed ? thought.state : null,
        userEmotion: isReviewed ? thought.emotion.wire : null,
      ),
    );
  }

  final clusters = [
    for (final cluster in recurring)
      HeadspaceCluster(
        id: cluster.id,
        label: cluster.label,
        size: cluster.size,
        weight: cluster.size.toDouble(),
        thoughtIds: cluster.thoughtIds,
        center: centers[cluster.id]!,
      ),
  ];

  return HeadspaceLens(
    windowDays: days,
    totalThoughts: windowThoughts.length,
    clusters: clusters,
    points: points,
    bridges: bridges,
  );
}
