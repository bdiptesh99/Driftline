import 'package:driftline/core/ids.dart';
import 'package:driftline/core/json.dart';
import 'package:driftline/domain/edge.dart';
import 'package:driftline/domain/emotion.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
import 'package:driftline/inference/edge_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_env.dart';

void main() {
  test('content hash is stable and normalizes whitespace and case', () {
    final first = contentHash('  A quiet morning\nthought  ');
    final second = contentHash('a quiet morning thought');
    expect(first, second);
    expect(first.length, 40);
    expect(first, isNot(contentHash('a different thought')));
  });

  test('insert and list persisted thoughts', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final earlier = DateTime.utc(2026, 11, 1, 9);
    final later = DateTime.utc(2026, 11, 2, 9);
    final first = await env.thoughts.insertRawThought(
      content: '  Morning walk cleared my head.  ',
      state: ThoughtState.anchor,
      stateConfidence: 0.82,
      inferredTemperature: 4.5,
      inferenceVersion: inferenceVersion,
      temperature: 4,
      createdAt: earlier,
    );
    final second = await env.thoughts.insertRawThought(
      content: 'What if I tried a shorter workday?',
      state: ThoughtState.spark,
      stateConfidence: 0.35,
      inferredTemperature: 3.0,
      inferenceVersion: inferenceVersion,
      createdAt: later,
    );

    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(first.id),
      isTrue,
    );
    expect(first.content, 'Morning walk cleared my head.');
    expect(first.temperature, 4);
    expect(first.stateOrigin, StateOrigin.inferred);
    expect(first.source, ThoughtSource.capture);
    expect(first.createdAt, earlier);

    final listed = await env.thoughts.listThoughts();
    expect(listed.map((t) => t.id), [first.id, second.id]);
    expect((await env.thoughts.getThought(second.id)).content, second.content);
    expect(await env.thoughts.findThought('missing'), isNull);
  });

  test('state override is user-owned and protected from inference', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final thought = await env.thoughts.insertRawThought(
      content: 'Loose thought',
      state: ThoughtState.spark,
      stateConfidence: 0.35,
      inferredTemperature: 3.0,
      inferenceVersion: inferenceVersion,
      createdAt: fixedNow,
    );

    final updated = await env.thoughts.updateThoughtState(
      thought.id,
      ThoughtState.decision,
    );
    expect(updated.state, ThoughtState.decision);
    expect(updated.stateOrigin, StateOrigin.user);
    expect(updated.stateConfidence, isNull);
    expect(updated.stateUpdatedAt, isNotNull);

    final unchanged = await env.thoughts.updateInferredState(
      thought.id,
      ThoughtState.tension,
      0.9,
    );
    expect(unchanged.state, ThoughtState.decision);
    expect(unchanged.stateOrigin, StateOrigin.user);
  });

  test('inferred state updates when not user-overridden', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final thought = await env.thoughts.insertRawThought(
      content: 'Loose thought',
      state: ThoughtState.spark,
      stateConfidence: 0.35,
      inferredTemperature: 3.0,
      inferenceVersion: inferenceVersion,
      createdAt: fixedNow,
    );
    final updated = await env.thoughts.updateInferredState(
      thought.id,
      ThoughtState.tension,
      0.77,
      inferredTemperature: 2.25,
    );
    expect(updated.state, ThoughtState.tension);
    expect(updated.stateConfidence, 0.77);
    expect(updated.inferredTemperature, 2.25);
    expect(updated.stateOrigin, StateOrigin.inferred);
  });

  test(
    'edge suggestions refresh suggested edges but never user decisions',
    () async {
      final env = TestEnv();
      addTearDown(env.close);
      final first = await env.thoughts.insertRawThought(
        content: 'I keep circling the same worry about work.',
        state: ThoughtState.tension,
        stateConfidence: 0.7,
        inferredTemperature: 2.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow,
      );
      final second = await env.thoughts.insertRawThought(
        content: 'Work worry echoes again in my journal.',
        state: ThoughtState.tension,
        stateConfidence: 0.7,
        inferredTemperature: 2.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow,
      );
      final suggestion = EdgeSuggestion(
        fromThoughtId: first.id,
        toThoughtId: second.id,
        kind: EdgeKind.echoes,
        method: 'similarity',
        confidence: 0.65,
        inferenceVersion: inferenceVersion,
        reason: 'shared terms: work, worry',
        evidence: {
          'similarity': 0.65,
          'shared_terms': ['work', 'worry'],
        },
      );

      await env.edges.upsertSuggestions([suggestion], now: fixedNow);
      var edges = await env.edges.listEdges();
      expect(edges, hasLength(1));
      final edge = edges.first;
      expect(edge.status, EdgeStatus.suggested);
      expect(edge.evidence['shared_terms'], ['work', 'worry']);

      await env.edges.upsertSuggestions([
        suggestion.copyWith(confidence: 0.81, reason: 'refreshed'),
      ], now: fixedNow);
      edges = await env.edges.listEdges();
      expect(edges, hasLength(1));
      expect(edges.first.confidence, 0.81);
      expect(edges.first.reason, 'refreshed');

      final accepted = await env.edges.decideEdge(edge.id, EdgeStatus.accepted);
      expect(accepted.status, EdgeStatus.accepted);
      expect(accepted.decidedAt, isNotNull);

      await env.edges.upsertSuggestions([
        suggestion.copyWith(confidence: 0.12, reason: 'stale'),
      ], now: fixedNow);
      edges = await env.edges.listEdges();
      expect(edges, hasLength(1));
      expect(edges.first.status, EdgeStatus.accepted);
      expect(edges.first.confidence, 0.81);
      expect(edges.first.reason, 'refreshed');

      final rejected = await env.edges.decideEdge(edge.id, EdgeStatus.rejected);
      expect(rejected.status, EdgeStatus.rejected);

      await env.edges.upsertSuggestions([
        suggestion.copyWith(confidence: 0.1, reason: 'never'),
      ], now: fixedNow);
      expect((await env.edges.getEdge(edge.id)).status, EdgeStatus.rejected);
      expect(await env.edges.listEdges(status: EdgeStatus.suggested), isEmpty);
    },
  );

  test('missing records raise not-found errors', () async {
    final env = TestEnv();
    addTearDown(env.close);
    await expectLater(
      env.thoughts.getThought('missing'),
      throwsA(isA<ThoughtNotFound>()),
    );
    await expectLater(
      env.edges.decideEdge('missing', EdgeStatus.accepted),
      throwsA(isA<EdgeNotFound>()),
    );
    await expectLater(
      env.thoughts.updateThoughtState('missing', ThoughtState.anchor),
      throwsA(isA<ThoughtNotFound>()),
    );
  });

  test('soft delete tombstones hide thoughts from normal queries', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final thought = await env.thoughts.insertRawThought(
      content: 'Temporary thought.',
      state: ThoughtState.spark,
      stateConfidence: 0.35,
      inferredTemperature: 3.0,
      inferenceVersion: inferenceVersion,
      createdAt: fixedNow,
    );
    await env.thoughts.softDeleteThought(thought.id, now: fixedNow);
    expect(await env.thoughts.listThoughts(), isEmpty);
    expect(await env.thoughts.findThought(thought.id), isNull);
    final withDeleted = await env.thoughts.listThoughts(includeDeleted: true);
    expect(withDeleted.single.isDeleted, isTrue);
    expect(
      (await env.thoughts.getThought(
        thought.id,
        includeDeleted: true,
      )).isDeleted,
      isTrue,
    );
  });

  test('edge evidence JSON is canonical and tolerant of corruption', () {
    final encoded = canonicalJsonEncode({
      'b': 1,
      'a': {
        'z': true,
        'y': [2, 1],
      },
    });
    expect(encoded, '{"a":{"y":[2,1],"z":true},"b":1}');
    expect(decodeEvidence('{bad'), isEmpty);
    expect(decodeEvidence(''), isEmpty);
    expect(decodeEvidence(encoded), {
      'a': {
        'y': [2, 1],
        'z': true,
      },
      'b': 1,
    });
  });

  test('released vent stores pulse only and never literal text', () async {
    final env = TestEnv();
    addTearDown(env.close);
    const secret = 'Hidden released vent words zephyr.';
    final released = await env.thoughts.insertReleasedVent(
      pulse: const VentPulseDraft(emotion: 'heavy', intensityBoost: 0.5),
      state: ThoughtState.spark,
      stateConfidence: 0.35,
      inferredTemperature: 3.0,
      inferenceVersion: inferenceVersion,
      createdAt: fixedNow,
    );
    expect(released.content, isNull);
    expect(released.contentHash, isNull);
    expect(released.isVent, isTrue);
    expect(released.ventMode, VentMode.vent);
    expect(released.pulse?.emotion, 'drained');
    expect(released.emotion, RawEmotion.drained);
    expect(await env.db.select(env.db.sealedVentTexts).get(), isEmpty);
    final dump = await dumpDatabase(env.db);
    expect(dump, isNot(contains(secret)));
    expect(dump, isNot(contains('zephyr')));
  });

  test(
    'emotion override is user-owned and inference cannot overwrite it',
    () async {
      final env = TestEnv();
      addTearDown(env.close);
      final thought = await env.inference.captureThought(
        content: 'I feel calm and steady today.',
        emotion: 'anxious',
      );
      expect(thought.emotion, RawEmotion.anxious);
      expect(thought.emotionOrigin, EmotionOrigin.user);
      expect(thought.emotionConfidence, isNull);

      final overwritten = await env.thoughts.updateInferredEmotion(
        thought.id,
        RawEmotion.calm,
        0.9,
      );
      expect(overwritten.emotion, RawEmotion.anxious);
      expect(overwritten.emotionOrigin, EmotionOrigin.user);
      final refreshed = await env.inference.refreshEmotion(thought.id);
      expect(refreshed.emotion, RawEmotion.anxious);
    },
  );

  test(
    'cluster labels persist as manual overrides and clear cleanly',
    () async {
      final env = TestEnv();
      addTearDown(env.close);
      expect(await env.thoughts.clusterLabelOverrides(), isEmpty);
      await env.thoughts.setClusterLabel('c-abc', 'Work loop', now: fixedNow);
      expect(await env.thoughts.clusterLabelOverrides(), {
        'c-abc': 'Work loop',
      });
      await env.thoughts.clearClusterLabel('c-abc');
      expect(await env.thoughts.clusterLabelOverrides(), isEmpty);
    },
  );

  test('new thoughts default to unreviewed with inferred guesses', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final thought = await env.thoughts.insertRawThought(
      content: 'Fresh blind thought.',
      state: ThoughtState.spark,
      stateConfidence: 0.35,
      inferredTemperature: 3.0,
      inferenceVersion: inferenceVersion,
      createdAt: fixedNow,
    );
    expect(thought.reviewStatus, ReviewStatus.unreviewed);
    expect(thought.reviewedAt, isNull);
    expect(thought.userEmotion, isNull);
    expect(thought.userState, isNull);
    expect(thought.inferredEmotion, RawEmotion.neutral);
    expect(thought.inferredState, ThoughtState.spark);
    expect(thought.parkStatus, ParkStatus.none);
    expect(thought.parkedUntil, isNull);
  });

  test('blind review records user choices unconditionally', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final thought = await env.thoughts.insertRawThought(
      content: 'Review me blindly.',
      state: ThoughtState.spark,
      stateConfidence: 0.35,
      inferredTemperature: 3.0,
      inferenceVersion: inferenceVersion,
      createdAt: fixedNow,
      emotion: RawEmotion.calm,
    );
    final reviewed = await env.thoughts.saveBlindReview(
      thought.id,
      emotion: RawEmotion.anxious,
      state: ThoughtState.tension,
      now: fixedNow,
    );
    expect(reviewed.reviewStatus, ReviewStatus.reviewed);
    expect(reviewed.reviewedAt, fixedNow);
    expect(reviewed.userEmotion, RawEmotion.anxious);
    expect(reviewed.userState, ThoughtState.tension);
    expect(reviewed.emotion, RawEmotion.anxious);
    expect(reviewed.emotionOrigin, EmotionOrigin.user);
    expect(reviewed.state, ThoughtState.tension);
    expect(reviewed.stateOrigin, StateOrigin.user);
    // Inferred guesses are preserved separately.
    expect(reviewed.inferredEmotion, RawEmotion.calm);
    expect(reviewed.inferredState, ThoughtState.spark);

    await expectLater(
      env.thoughts.saveBlindReview(thought.id),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      env.thoughts.saveBlindReview('missing', emotion: RawEmotion.calm),
      throwsA(isA<ThoughtNotFound>()),
    );
  });

  test('park lifecycle transitions and promotion resets review', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final thought = await env.thoughts.insertRawThought(
      content: 'Park this loop.',
      state: ThoughtState.spark,
      stateConfidence: 0.35,
      inferredTemperature: 3.0,
      inferenceVersion: inferenceVersion,
      createdAt: fixedNow,
    );
    final until = fixedNow.add(const Duration(days: 7));
    final parked = await env.thoughts.parkThought(
      thought.id,
      parkedUntil: until,
      now: fixedNow,
    );
    expect(parked.parkStatus, ParkStatus.parked);
    expect(parked.parkedUntil, until);

    final archived = await env.thoughts.markArchivedFaded(thought.id);
    expect(archived.parkStatus, ParkStatus.archivedFaded);
    expect(archived.parkedUntil, isNull);

    final promoted = await env.thoughts.promoteThought(thought.id);
    expect(promoted.parkStatus, ParkStatus.promoted);
    expect(promoted.parkedUntil, isNull);
    expect(promoted.reviewStatus, ReviewStatus.unreviewed);

    await expectLater(
      env.thoughts.parkThought('missing', parkedUntil: until),
      throwsA(isA<ThoughtNotFound>()),
    );
  });

  test('loop snoozes default to 7 days, upsert, filter and clear', () async {
    final env = TestEnv();
    addTearDown(env.close);
    expect(await env.thoughts.getLoopSnooze('loop-a'), isNull);

    final snooze = await env.thoughts.saveLoopSnooze(
      clusterKey: 'loop-a',
      now: fixedNow,
    );
    expect(snooze.snoozedUntil, fixedNow.add(const Duration(days: 7)));
    expect(snooze.updatedAt, fixedNow);
    expect(
      (await env.thoughts.getLoopSnooze('loop-a'))?.snoozedUntil,
      snooze.snoozedUntil,
    );

    // Upsert replaces the deadline instead of duplicating.
    final later = fixedNow.add(const Duration(days: 14));
    await env.thoughts.saveLoopSnooze(
      clusterKey: 'loop-a',
      snoozedUntil: later,
      now: fixedNow,
    );
    expect((await env.thoughts.listLoopSnoozes()).length, 1);
    expect((await env.thoughts.getLoopSnooze('loop-a'))?.snoozedUntil, later);

    // Expired snooze is hidden by activeOnly.
    await env.thoughts.saveLoopSnooze(
      clusterKey: 'expired',
      snoozedUntil: fixedNow.subtract(const Duration(days: 1)),
      now: fixedNow,
    );
    expect(
      (await env.thoughts.listLoopSnoozes(
        activeOnly: true,
        now: fixedNow,
      )).map((s) => s.clusterKey),
      ['loop-a'],
    );

    await env.thoughts.clearLoopSnooze('loop-a');
    expect(await env.thoughts.getLoopSnooze('loop-a'), isNull);
    await expectLater(
      env.thoughts.saveLoopSnooze(clusterKey: '  '),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('lookback check-ins save, filter and report latest', () async {
    final env = TestEnv();
    addTearDown(env.close);
    expect(await env.thoughts.latestLookbackCheckIn('cluster-1'), isNull);

    final first = await env.thoughts.saveLookbackCheckIn(
      targetId: 'cluster-1',
      outcome: LookbackOutcome.stillActive,
      checkedAt: fixedNow,
    );
    final second = await env.thoughts.saveLookbackCheckIn(
      targetId: 'cluster-1',
      outcome: LookbackOutcome.faded,
      checkedAt: fixedNow.add(const Duration(days: 7)),
    );
    await env.thoughts.saveLookbackCheckIn(
      targetId: 'thought-9',
      outcome: LookbackOutcome.resolved,
      checkedAt: fixedNow,
    );

    expect(first.id, isNotEmpty);
    expect(first.outcome, LookbackOutcome.stillActive);
    final forCluster = await env.thoughts.getLookbackCheckIns(
      targetId: 'cluster-1',
    );
    expect(forCluster.map((c) => c.id).toList(), [first.id, second.id]);
    expect(
      (await env.thoughts.latestLookbackCheckIn('cluster-1'))?.id,
      second.id,
    );
    expect((await env.thoughts.getLookbackCheckIns()).length, 3);
  });
}
