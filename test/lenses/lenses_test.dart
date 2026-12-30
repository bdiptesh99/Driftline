import 'dart:convert';

import 'package:driftline/data/repositories/fixture_loader.dart';
import 'package:driftline/domain/edge.dart';
import 'package:driftline/domain/emotion.dart';
import 'package:driftline/domain/lens_models.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
import 'package:driftline/inference/edge_rules.dart';
import 'package:driftline/inference/state_classifier.dart';
import 'package:driftline/lenses/gravity_lens.dart';
import 'package:driftline/lenses/headspace_lens.dart';
import 'package:driftline/lenses/temperature_lens.dart';
import 'package:driftline/lenses/trajectory_lens.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_env.dart';

Future<FixtureSeedResult> seedFixture(TestEnv env) {
  final loader = FixtureLoader(
    inference: env.inference,
    thoughts: env.thoughts,
    edges: env.edges,
  );
  return loader.seedFromJson(readFixtureJson(), now: fixedNow);
}

String _gravitySnapshot(GravityLens lens) => jsonEncode({
  'total': lens.totalThoughts,
  'clusters': [
    for (final cluster in lens.clusters)
      {
        'id': cluster.id,
        'label': cluster.label,
        'terms': cluster.terms,
        'thought_ids': cluster.thoughtIds,
        'size': cluster.size,
        'recency': cluster.recency,
        'brightness': cluster.brightness,
        'state': cluster.dominantState.wire,
      },
  ],
  'muted': lens.mutedThoughtIds,
});

String _headspaceSnapshot(HeadspaceLens lens) => jsonEncode({
  'clusters': [
    for (final cluster in lens.clusters)
      {
        'id': cluster.id,
        'label': cluster.label,
        'size': cluster.size,
        'weight': cluster.weight,
        'ids': cluster.thoughtIds,
        'center': [cluster.center.x, cluster.center.y, cluster.center.z],
      },
  ],
  'points': [
    for (final point in lens.points)
      {
        'id': point.thoughtId,
        'c': point.clusterId,
        'pos': [point.x, point.y, point.z],
        'size': point.size,
        'recency': point.recency,
        'state': point.state.wire,
        'active': point.active,
        'settled': point.settled,
        'bridges': point.bridgeCount,
        'vent': point.ventMode,
      },
  ],
  'bridges': [
    for (final bridge in lens.bridges)
      {
        'id': bridge.edgeId,
        'from': bridge.fromThoughtId,
        'to': bridge.toThoughtId,
        'fc': bridge.fromClusterId,
        'tc': bridge.toClusterId,
        'kind': bridge.kind.wire,
        'status': bridge.status.wire,
      },
  ],
});

void main() {
  test('fixture seeds the expected synthetic demo shape', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final result = await seedFixture(env);
    expect(result.seeded, isTrue);
    expect(result.thoughtCount, 19);
    expect(result.edgeCount, 11);

    final thoughts = await env.thoughts.listThoughts();
    expect(thoughts, hasLength(19));
    expect(thoughts.map((t) => t.state).toSet(), ThoughtState.values.toSet());
    expect(thoughts.every((t) => t.source == ThoughtSource.fixture), isTrue);
    final edges = await env.edges.listEdges();
    expect(edges, hasLength(11));
    expect(edges.map((e) => e.kind).toSet(), EdgeKind.values.toSet());
    expect(edges.map((e) => e.status).toSet(), {EdgeStatus.suggested});
  });

  test('gravity returns recurring clusters and mutes one-off noise', () async {
    final env = TestEnv();
    addTearDown(env.close);
    await seedFixture(env);
    final gravity = buildGravity(
      await env.thoughts.listThoughts(),
      now: fixedNow,
    );
    expect(gravity.clusters.length, inInclusiveRange(4, 6));
    expect(gravity.clusters, hasLength(5));
    expect(gravity.totalThoughts, 19);
    expect(gravity.mutedThoughtCount, 2);
    final sizes = gravity.clusters.map((c) => c.size).toList();
    expect(sizes, [...sizes]..sort((a, b) => b.compareTo(a)));
    for (final cluster in gravity.clusters) {
      expect(cluster.size, greaterThanOrEqualTo(2));
      expect(cluster.label, isNotEmpty);
      expect(cluster.recency, inExclusiveRange(0, 1));
      expect(cluster.brightness, inInclusiveRange(0, 1));
      expect(ThoughtState.values, contains(cluster.dominantState));
      expect(
        cluster.thoughtIds.toSet().intersection(
          gravity.mutedThoughtIds.toSet(),
        ),
        isEmpty,
      );
    }
    final again = buildGravity(
      await env.thoughts.listThoughts(),
      now: fixedNow,
    );
    expect(_gravitySnapshot(again), _gravitySnapshot(gravity));
  });

  test('trajectory has threads, edges, decisions and events', () async {
    final env = TestEnv();
    addTearDown(env.close);
    await seedFixture(env);
    final thoughts = await env.thoughts.listThoughts();
    final edges = await env.edges.listEdges();
    final trajectory = buildTrajectory(thoughts, edges, now: fixedNow);
    expect(trajectory.totalThoughts, 19);
    expect(trajectory.threads, hasLength(6)); // 5 clusters + drifting lane
    expect(trajectory.decisions, isNotEmpty);
    expect(trajectory.decisions, hasLength(2));
    for (final thread in trajectory.threads) {
      expect(thread.points, isNotEmpty);
      for (final point in thread.points) {
        expect(point.day, inInclusiveRange(0, 30));
        expect(ThoughtState.values, contains(point.state));
      }
    }
    expect(
      trajectory.edges.map((e) => e.kind).toSet(),
      EdgeKind.values.toSet(),
    );
    expect(
      trajectory.events.map((e) => e.type).toSet(),
      containsAll(['crystallize', 'merge']),
    );

    final rejectable = trajectory.edges.firstWhere(
      (edge) => edge.kind == EdgeKind.echoes,
    );
    await env.edges.decideEdge(rejectable.id, EdgeStatus.rejected);
    final after = buildTrajectory(
      await env.thoughts.listThoughts(),
      await env.edges.listEdges(),
      now: fixedNow,
    );
    expect(after.edges.map((e) => e.id), isNot(contains(rejectable.id)));
    expect(after.events.map((e) => e.edgeId), isNot(contains(rejectable.id)));
  });

  test('temperature highlights anchors, fog loops and vent boost', () async {
    final env = TestEnv();
    addTearDown(env.close);
    await seedFixture(env);
    final thoughts = await env.thoughts.listThoughts();
    final edges = await env.edges.listEdges();
    final temperature = buildTemperature(thoughts, edges, now: fixedNow);
    expect(temperature.points, hasLength(19));
    expect(temperature.points.map((p) => p.source).toSet(), {
      'user',
      'inferred',
    });
    expect(
      temperature.points.map((p) => p.band).toSet().difference({
        'tense',
        'neutral',
        'calm',
      }),
      isEmpty,
    );
    expect(temperature.anchors, isNotEmpty);
    expect(temperature.fogLoops, hasLength(2));
    for (final loop in temperature.fogLoops) {
      expect(loop.tensionCount, greaterThanOrEqualTo(2));
      expect(loop.size, greaterThanOrEqualTo(2));
    }
    expect(temperature.points.every((p) => p.date.isNotEmpty), isTrue);
    expect(temperature.daily, isNotEmpty);

    final vented = await env.inference.captureThought(
      content: 'Overwhelmed and tense tonight!',
      ventMode: VentMode.vent,
    );
    final withVent = buildTemperature(
      await env.thoughts.listThoughts(),
      await env.edges.listEdges(),
      now: fixedNow,
    );
    final point = withVent.points.firstWhere((p) => p.thoughtId == vented.id);
    expect(point.ventBoost, greaterThan(0));
    expect(point.glow, greaterThan(point.value));

    final trajectory = buildTrajectory(
      await env.thoughts.listThoughts(),
      await env.edges.listEdges(),
      now: fixedNow,
    );
    final pulseEvent = trajectory.events.firstWhere(
      (event) => event.thoughtId == vented.id && event.type == 'pulse',
    );
    expect(pulseEvent.label, 'Released pulse');
    final pulsePoint = trajectory.threads
        .expand((thread) => thread.points)
        .firstWhere((point) => point.thoughtId == vented.id);
    expect(pulsePoint.isVent, isTrue);
    expect(pulsePoint.ventEmotion, isNotNull);

    final headspace = buildHeadspace(
      await env.thoughts.listThoughts(),
      await env.edges.listEdges(),
      now: fixedNow,
    );
    expect(
      headspace.points.map((point) => point.thoughtId),
      isNot(contains(vented.id)),
    );
  });

  test('temperature reads emotion valence and origin', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final legacyRated = await env.thoughts.insertRawThought(
      content: 'Calm, clear, steady, grounded.',
      state: ThoughtState.anchor,
      stateConfidence: 0.8,
      inferredTemperature: 4.9,
      inferenceVersion: inferenceVersion,
      temperature: 1,
      createdAt: fixedNow,
    );
    final resolved = resolveTemperature(legacyRated);
    expect(legacyRated.emotion, RawEmotion.anxious);
    expect(legacyRated.emotionOrigin, EmotionOrigin.user);
    expect(resolved.value, 1.0);
    expect(resolved.source, 'user');

    final inferred = await env.thoughts.insertRawThought(
      content: 'Calm, clear, steady, grounded.',
      state: ThoughtState.anchor,
      stateConfidence: 0.8,
      inferredTemperature: 4.9,
      inferenceVersion: inferenceVersion,
      emotion: RawEmotion.calm,
      createdAt: fixedNow,
    );
    final inferredResolved = resolveTemperature(inferred);
    expect(inferredResolved.source, 'inferred');
    expect(inferredResolved.value, RawEmotion.calm.valence);
    expect(estimateTemperature(inferred), inferredResolved.value);
  });

  test(
    'headspace builds deterministic bubbles, clusters and bridges',
    () async {
      final env = TestEnv();
      addTearDown(env.close);
      await seedFixture(env);
      final thoughts = await env.thoughts.listThoughts();
      final edges = await env.edges.listEdges();
      final headspace = buildHeadspace(thoughts, edges, now: fixedNow);
      expect(headspace.clusters, hasLength(5));
      expect(headspace.points, hasLength(19));
      expect(headspace.bridges, isNotEmpty);
      expect(headspace.bridges, hasLength(1));
      for (final bridge in headspace.bridges) {
        expect(bridge.fromClusterId, isNot(bridge.toClusterId));
        expect(bridge.status, isNot(EdgeStatus.rejected));
      }
      for (final point in headspace.points) {
        expect(point.x, inInclusiveRange(-1, 1));
        expect(point.y, inInclusiveRange(-1, 1));
        expect(point.z, inInclusiveRange(-1, 1));
        expect(point.size, inInclusiveRange(0.5, 2.2));
        expect(point.recency, inInclusiveRange(0, 1));
      }
      final linkedIds = <String>{
        for (final bridge in headspace.bridges) ...[
          bridge.fromThoughtId,
          bridge.toThoughtId,
        ],
      };
      for (final point in headspace.points) {
        if (linkedIds.contains(point.thoughtId)) {
          expect(point.bridgeCount, greaterThanOrEqualTo(1));
        }
      }
      final again = buildHeadspace(thoughts, edges, now: fixedNow);
      expect(_headspaceSnapshot(again), _headspaceSnapshot(headspace));
    },
  );

  test('fixture preserves user decisions across inference', () async {
    final env = TestEnv();
    addTearDown(env.close);
    await seedFixture(env);
    final edges = await env.edges.listEdges();
    final accepted = edges[0];
    final rejected = edges[1];
    await env.edges.decideEdge(accepted.id, EdgeStatus.accepted);
    await env.edges.decideEdge(rejected.id, EdgeStatus.rejected);
    await env.inference.runInference(now: fixedNow);
    final current = {
      for (final edge in await env.edges.listEdges()) edge.id: edge,
    };
    expect(current.keys.toSet(), edges.map((e) => e.id).toSet());
    expect(current[accepted.id]!.status, EdgeStatus.accepted);
    expect(current[rejected.id]!.status, EdgeStatus.rejected);
    expect(current[accepted.id]!.confidence, accepted.confidence);
    expect(current[rejected.id]!.confidence, rejected.confidence);
  });

  test('trajectory marks decisions from content classification', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final thought = await env.inference.recordThought(
      'I decided to commit to a morning walk before sunrise.',
      createdAt: fixedNow.subtract(const Duration(hours: 1)),
    );
    expect(classifyState(thought.content!).state, ThoughtState.decision);
    final trajectory = buildTrajectory(
      await env.thoughts.listThoughts(),
      await env.edges.listEdges(),
      now: fixedNow,
    );
    expect(trajectory.decisions.map((d) => d.thoughtId).toList(), [thought.id]);
  });

  test(
    'thirty day window excludes older thoughts and hardens limits',
    () async {
      final env = TestEnv();
      addTearDown(env.close);
      await env.inference.recordThought(
        'Old thought about a morning walk.',
        createdAt: fixedNow.subtract(const Duration(days: 31)),
      );
      await env.inference.recordThought(
        'Recent thought about a morning walk.',
        createdAt: fixedNow.subtract(const Duration(days: 2)),
      );
      final thoughts = await env.thoughts.listThoughts();
      final gravity = buildGravity(thoughts, now: fixedNow);
      expect(gravity.totalThoughts, 1);
      final trajectory = buildTrajectory(thoughts, const [], now: fixedNow);
      expect(trajectory.totalThoughts, 1);
    },
  );

  test('emotion-only reviewed thought counts as reviewed in gravity and trajectory', () async {
    final env = TestEnv();
    addTearDown(env.close);
    Future<Thought> insertWalk(String content) => env.thoughts.insertRawThought(
      content: content,
      state: ThoughtState.spark,
      stateConfidence: 0.5,
      inferredTemperature: 3.0,
      inferenceVersion: inferenceVersion,
      emotion: RawEmotion.calm,
      stateOrigin: StateOrigin.inferred,
      createdAt: fixedNow,
    );
    final first = await insertWalk('Morning walk by the river feels calm.');
    final second = await insertWalk(
      'Morning walk by the river feels calm today.',
    );
    final third = await insertWalk(
      'Morning walk by the river feels calm again.',
    );
    // Emotion-only review: emotion origin becomes user, state stays inferred.
    final reviewedFirst = first.copyWith(
      reviewStatus: ReviewStatus.reviewed,
      emotionOrigin: EmotionOrigin.user,
    );
    expect(reviewedFirst.reviewStatus, ReviewStatus.reviewed);
    expect(reviewedFirst.emotionOrigin, EmotionOrigin.user);
    expect(reviewedFirst.stateOrigin, StateOrigin.inferred);

    final gravity = buildGravity([reviewedFirst, second, third], now: fixedNow);
    expect(gravity.clusters, hasLength(1));
    expect(gravity.clusters.single.isReviewed, isTrue);

    final trajectory = buildTrajectory(
      [reviewedFirst, second, third],
      const [],
      now: fixedNow,
    );
    final points = trajectory.threads.expand((t) => t.points).toList();
    expect(
      points.firstWhere((p) => p.thoughtId == reviewedFirst.id).isReviewed,
      isTrue,
    );
    expect(
      points.firstWhere((p) => p.thoughtId == second.id).isReviewed,
      isFalse,
    );
  });

  test(
    'unreviewed thought stays unreviewed in gravity and trajectory',
    () async {
      final env = TestEnv();
      addTearDown(env.close);
      Future<Thought> insertWalk(String content) =>
          env.thoughts.insertRawThought(
            content: content,
            state: ThoughtState.spark,
            stateConfidence: 0.5,
            inferredTemperature: 3.0,
            inferenceVersion: inferenceVersion,
            emotion: RawEmotion.calm,
            stateOrigin: StateOrigin.inferred,
            createdAt: fixedNow,
          );
      final first = await insertWalk('Morning walk by the river feels calm.');
      final second = await insertWalk(
        'Morning walk by the river feels calm today.',
      );
      final third = await insertWalk(
        'Morning walk by the river feels calm again.',
      );
      // Inferred emotion and state are present, but nothing was reviewed.
      expect(first.reviewStatus, ReviewStatus.unreviewed);
      expect(first.emotionOrigin, EmotionOrigin.inferred);
      expect(first.stateOrigin, StateOrigin.inferred);

      final gravity = buildGravity([first, second, third], now: fixedNow);
      expect(gravity.clusters, hasLength(1));
      expect(gravity.clusters.single.isReviewed, isFalse);

      final trajectory = buildTrajectory(
        [first, second, third],
        const [],
        now: fixedNow,
      );
      final points = trajectory.threads.expand((t) => t.points).toList();
      expect(
        points.firstWhere((p) => p.thoughtId == first.id).isReviewed,
        isFalse,
      );
    },
  );

  test(
    'temperature source breakdown updates when a thought is reviewed',
    () async {
      final env = TestEnv();
      addTearDown(env.close);
      final thought = await env.thoughts.insertRawThought(
        content: 'Morning walk by the river feels calm.',
        state: ThoughtState.spark,
        stateConfidence: 0.5,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        emotion: RawEmotion.calm,
        stateOrigin: StateOrigin.inferred,
        createdAt: fixedNow,
      );
      Map<String, int> sourceCounts(List<Thought> thoughts) {
        final lens = buildTemperature(thoughts, const [], now: fixedNow);
        return {
          for (final source in {'user', 'inferred'})
            source: lens.points.where((p) => p.source == source).length,
        };
      }

      expect(thought.reviewStatus, ReviewStatus.unreviewed);
      expect(sourceCounts([thought]), {'user': 0, 'inferred': 1});

      final reviewed = thought.copyWith(
        reviewStatus: ReviewStatus.reviewed,
        emotionOrigin: EmotionOrigin.user,
      );
      expect(reviewed.reviewStatus, ReviewStatus.reviewed);
      expect(reviewed.stateOrigin, StateOrigin.inferred);
      expect(sourceCounts([reviewed]), {'user': 1, 'inferred': 0});
    },
  );
}
