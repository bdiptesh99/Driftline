import 'dart:convert';
import 'dart:io';

import 'package:driftline/core/ids.dart';
import 'package:driftline/data/repositories/fixture_loader.dart';
import 'package:driftline/domain/edge.dart';
import 'package:driftline/domain/emotion.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
import 'package:driftline/inference/edge_rules.dart';
import 'package:driftline/sync/bundle_merger.dart';
import 'package:driftline/sync/jsonl_codec.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_env.dart';

const codec = JsonlBundleCodec();

Future<void> seedFixture(TestEnv env) async {
  final loader = FixtureLoader(
    inference: env.inference,
    thoughts: env.thoughts,
    edges: env.edges,
  );
  await loader.seedFromJson(readFixtureJson(), now: fixedNow);
}

Future<MergeReport> mergeInto(TestEnv env, DecodedBundle bundle) {
  final merger = BundleMerger(
    thoughts: env.thoughts,
    edges: env.edges,
    db: env.db,
  );
  return merger.merge(bundle, now: fixedNow);
}

void main() {
  test('bundled synthetic sample decodes cleanly', () {
    final raw = File('assets/fixtures/phase1_bundle_sample.jsonl')
        .readAsStringSync();
    final bundle = codec.decode(raw);
    expect(bundle.header.schemaVersion, 3);
    expect(bundle.header.generator, 'driftline-flutter-phase1.5');
    expect(bundle.thoughts, hasLength(3));
    expect(bundle.pulses, hasLength(1));
    expect(bundle.userStates, hasLength(1));
    expect(bundle.userEmotions, hasLength(1));
    expect(bundle.edges, hasLength(1));
    expect(bundle.warnings, isEmpty);
    expect(bundle.footerThoughtCount, 3);
    expect(bundle.footerEdgeCount, 1);
    final vent = bundle.thoughts.firstWhere((t) => t.ventMode == VentMode.vent);
    expect(vent.content, isNull);
    expect(vent.contentHash, isNull);
    expect(vent.emotion, RawEmotion.drained);
    expect(vent.emotionOrigin, EmotionOrigin.inferred);
    expect(vent.emotionConfidence, closeTo(0.62, 1e-6));
    final explicit = bundle.thoughts.firstWhere(
      (t) => t.id == '11111111-1111-4111-8111-111111111111',
    );
    expect(explicit.emotion, RawEmotion.calm);
    expect(explicit.emotionOrigin, EmotionOrigin.user);
    expect(explicit.reviewStatus, ReviewStatus.reviewed);
    expect(explicit.reviewedAt, DateTime.utc(2026, 12, 28, 13));
    expect(explicit.userEmotion, RawEmotion.calm);
    expect(explicit.userState, ThoughtState.anchor);
    expect(explicit.parkStatus, ParkStatus.none);
    expect(bundle.pulses.single.emotion, 'drained');
    expect(bundle.userStates.single.state, ThoughtState.anchor);
    expect(bundle.userEmotions.single.emotion, RawEmotion.calm);
  });

  test('export round-trips fixture, vents, user state and decisions', () async {
    final source = TestEnv();
    addTearDown(source.close);
    await seedFixture(source);

    const burnSecret = 'Burned vent secret phrase zephyr.';
    const sealSecret = 'Sealed vent secret phrase quartz.';
    final burned = await source.inference.captureThought(
      content: burnSecret,
      ventMode: VentMode.vent,
      emotion: 'foggy',
    );
    final sealed = await source.inference.captureThought(
      content: sealSecret,
      ventMode: VentMode.vent,
    );
    expect(burned.ventMode, VentMode.vent);
    expect(sealed.ventMode, VentMode.vent);
    expect(burned.emotion, RawEmotion.drained);
    expect(burned.emotionOrigin, EmotionOrigin.user);

    final fixtureThoughts = (await source.thoughts.listThoughts()).where(
      (t) => t.ventMode == VentMode.none,
    );
    final userStateThought = fixtureThoughts.first;
    await source.thoughts.updateThoughtState(
      userStateThought.id,
      ThoughtState.anchor,
    );

    final edges = await source.edges.listEdges();
    await source.edges.decideEdge(edges[0].id, EdgeStatus.accepted);
    await source.edges.decideEdge(edges[1].id, EdgeStatus.rejected);

    final allThoughts = await source.thoughts.listThoughts(
      includeDeleted: true,
    );
    final allEdges = await source.edges.listEdges(includeDeleted: true);
    final exported = codec.encode(
      thoughts: allThoughts,
      edges: allEdges,
      exportedAt: fixedNow,
    );

    expect(exported, isNot(contains(burnSecret)));
    expect(exported, isNot(contains(sealSecret)));
    expect(exported, isNot(contains('zephyr')));
    expect(exported, isNot(contains('quartz')));
    final lines = exported
        .trim()
        .split('\n')
        .map((line) => jsonDecode(line) as Map<String, Object?>)
        .toList();
    expect(lines.first['type'], 'bundle_header');
    expect(lines.last['type'], 'bundle_footer');
    expect(lines.last['thought_count'], 21);
    expect(lines.last['edge_count'], 11);
    expect(lines.first['schema_version'], 3);
    final ventLines = lines.where(
      (line) => line['type'] == 'thought' && line['vent_mode'] == 'vent',
    );
    expect(ventLines, hasLength(2));
    for (final line in ventLines) {
      expect(line.containsKey('content'), isFalse);
      expect(line.containsKey('content_hash'), isFalse);
    }
    final stateLines = lines.where((l) => l['type'] == 'thought_state');
    expect(stateLines, hasLength(1));
    expect(stateLines.single['thought_id'], userStateThought.id);
    expect(stateLines.single['state_origin'], 'user');
    final emotionLines = lines
        .where((l) => l['type'] == 'thought_emotion')
        .toList();
    expect(emotionLines, hasLength(6));
    expect(
      emotionLines.any(
        (l) => l['thought_id'] == burned.id && l['emotion'] == 'drained',
      ),
      isTrue,
    );
    final pulseLines = lines.where((l) => l['type'] == 'vent_pulse').toList();
    expect(pulseLines, hasLength(2));
    // Burned vent has an explicit foggy->drained override; sealed vent is
    // inferred from cue-free text and stays neutral.
    expect(pulseLines.map((l) => l['emotion']).toSet(), {'drained', 'neutral'});
    final allowedTypes = {
      'bundle_header',
      'thought',
      'vent_pulse',
      'thought_emotion',
      'thought_state',
      'edge',
      'bundle_footer',
    };
    expect(
      lines.map((l) => l['type']).toSet().difference(allowedTypes),
      isEmpty,
    );

    final bundle = codec.decode(exported);
    final target = TestEnv();
    addTearDown(target.close);
    final report = await mergeInto(target, bundle);
    expect(report.insertedThoughts, 21);
    expect(report.insertedEdges, 11);
    expect(report.importedPulses, 2);
    expect(report.importedUserStates, 1);
    expect(report.conflicts, 0);
    expect(report.skippedDuplicateThoughts, 0);

    final targetThoughts = await target.thoughts.listThoughts();
    expect(targetThoughts, hasLength(21));
    final restoredBurned = targetThoughts.firstWhere((t) => t.id == burned.id);
    expect(restoredBurned.content, isNull);
    expect(restoredBurned.pulse!.emotion, 'drained');
    expect(restoredBurned.emotion, RawEmotion.drained);
    expect(restoredBurned.emotionOrigin, EmotionOrigin.user);
    final restoredSealed = targetThoughts.firstWhere((t) => t.id == sealed.id);
    expect(restoredSealed.content, isNull);
    expect(restoredSealed.pulse, isNotNull);
    expect(restoredSealed.emotionOrigin, EmotionOrigin.inferred);
    final targetDump = await dumpDatabase(target.db);
    expect(targetDump, isNot(contains(burnSecret)));
    expect(targetDump, isNot(contains(sealSecret)));
    expect(targetDump, isNot(contains('quartz')));

    final restoredState = await target.thoughts.getThought(userStateThought.id);
    expect(restoredState.state, ThoughtState.anchor);
    expect(restoredState.stateOrigin, StateOrigin.user);

    final targetEdges = await target.edges.listEdges();
    expect(targetEdges, hasLength(11));
    final restoredAccepted = targetEdges.firstWhere((e) => e.id == edges[0].id);
    final restoredRejected = targetEdges.firstWhere((e) => e.id == edges[1].id);
    expect(restoredAccepted.status, EdgeStatus.accepted);
    expect(restoredAccepted.decidedAt, isNotNull);
    expect(restoredRejected.status, EdgeStatus.rejected);
    expect(restoredRejected.decidedAt, isNotNull);

    // Local inference rebuilds derived rows/embeddings without losing sticky
    // user decisions or state overrides.
    await target.inference.runInference(now: fixedNow);
    final afterInference = await target.edges.listEdges();
    expect(afterInference, hasLength(11));
    expect(
      (await target.edges.getEdge(edges[0].id)).status,
      EdgeStatus.accepted,
    );
    expect(
      (await target.edges.getEdge(edges[1].id)).status,
      EdgeStatus.rejected,
    );
    expect(
      (await target.thoughts.getThought(userStateThought.id)).stateOrigin,
      StateOrigin.user,
    );
    final embeddings = await target.db
        .select(target.db.thoughtEmbeddings)
        .get();
    expect(embeddings, isNotEmpty);
    expect(
      embeddings.every((e) => e.modelName == 'phase1-deterministic-tfidf'),
      isTrue,
    );
    expect(embeddings.every((e) => e.embeddingVersion == 'v0-rules-1'), isTrue);

    // Re-importing the same bundle is idempotent.
    final secondReport = await mergeInto(target, codec.decode(exported));
    expect(secondReport.insertedThoughts, 0);
    expect(secondReport.insertedEdges, 0);
    expect((await target.thoughts.listThoughts()), hasLength(21));
    expect((await target.edges.listEdges()), hasLength(11));
  });

  test(
    'duplicate content_hash skips insert and remaps edges to alias',
    () async {
      final source = TestEnv();
      addTearDown(source.close);
      const sharedContent = 'A shared synthetic note about morning walks.';
      final incoming = await source.thoughts.insertRawThought(
        content: sharedContent,
        state: ThoughtState.anchor,
        stateConfidence: 0.8,
        inferredTemperature: 4.2,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow.subtract(const Duration(days: 1)),
      );
      final other = await source.thoughts.insertRawThought(
        content: 'Another synthetic note about steady morning walks.',
        state: ThoughtState.anchor,
        stateConfidence: 0.8,
        inferredTemperature: 4.2,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow,
      );
      await source.edges.upsertSuggestions([
        EdgeSuggestion(
          fromThoughtId: incoming.id,
          toThoughtId: other.id,
          kind: EdgeKind.echoes,
          method: 'similarity',
          confidence: 0.66,
          inferenceVersion: inferenceVersion,
          reason: 'Shared synthetic theme.',
          evidence: const {'similarity': 0.66},
        ),
      ], now: fixedNow);
      final exported = codec.encode(
        thoughts: await source.thoughts.listThoughts(),
        edges: await source.edges.listEdges(),
        exportedAt: fixedNow,
      );

      final target = TestEnv();
      addTearDown(target.close);
      final local = await target.thoughts.insertRawThought(
        content: '  a shared synthetic note about   morning walks. ',
        state: ThoughtState.spark,
        stateConfidence: 0.35,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow.subtract(const Duration(days: 2)),
      );
      final report = await mergeInto(target, codec.decode(exported));
      expect(report.skippedDuplicateThoughts, 1);
      expect(report.aliases[incoming.id], local.id);
      expect(report.insertedThoughts, 1);
      expect(report.insertedEdges, 1);

      final active = await target.thoughts.listThoughts();
      expect(active, hasLength(2));
      expect(active.map((t) => t.id), contains(local.id));
      expect(active.map((t) => t.id), isNot(contains(incoming.id)));
      final edges = await target.edges.listEdges();
      expect(edges, hasLength(1));
      expect(edges.single.fromThoughtId, local.id);
      expect(edges.single.toThoughtId, other.id);
    },
  );

  test(
    'same id with different content_hash is a conflict and local wins',
    () async {
      final target = TestEnv();
      addTearDown(target.close);
      final local = await target.thoughts.insertRawThought(
        id: '11111111-1111-4111-8111-111111111111',
        content: 'Local original synthetic note.',
        state: ThoughtState.spark,
        stateConfidence: 0.35,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow.subtract(const Duration(days: 2)),
      );
      final remote = await target.thoughts.insertRawThought(
        id: '22222222-2222-4222-8222-222222222222',
        content: 'Remote conflicting synthetic note.',
        state: ThoughtState.spark,
        stateConfidence: 0.35,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow,
      );
      final encoded = codec.encode(
        thoughts: [
          Thought(
            id: local.id,
            content: remote.content,
            contentHash: remote.contentHash,
            createdAt: remote.createdAt,
            updatedAt: fixedNow.add(const Duration(hours: 1)),
            isDeleted: true,
            source: ThoughtSource.import,
            temperature: 5,
            ventMode: VentMode.none,
            state: ThoughtState.spark,
            stateOrigin: StateOrigin.inferred,
            stateConfidence: 0.35,
            inferredTemperature: 3.0,
            inferenceVersion: inferenceVersion,
            stateUpdatedAt: fixedNow,
          ),
        ],
        edges: const [],
        exportedAt: fixedNow,
      );
      final report = await mergeInto(target, codec.decode(encoded));
      expect(report.conflicts, 1);
      expect(report.conflictDetails, isNotEmpty);
      final kept = await target.thoughts.getThought(local.id);
      expect(kept.content, 'Local original synthetic note.');
      expect(kept.isDeleted, isFalse);
      await target.thoughts.softDeleteThought(remote.id, now: fixedNow);
    },
  );

  test(
    'tombstones merge by newest updated_at (including un-delete older)',
    () async {
      final target = TestEnv();
      addTearDown(target.close);
      final thought = await target.thoughts.insertRawThought(
        id: '33333333-3333-4333-8333-333333333333',
        content: 'Synthetic tombstone candidate note.',
        state: ThoughtState.spark,
        stateConfidence: 0.35,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow.subtract(const Duration(days: 3)),
      );
      final active = await target.thoughts.getThought(thought.id);
      await target.thoughts.softDeleteThought(thought.id, now: fixedNow);

      String encodeDeleted({
        required bool isDeleted,
        required DateTime updatedAt,
      }) {
        return codec.encode(
          thoughts: [
            Thought(
              id: thought.id,
              content: active.content,
              contentHash: active.contentHash,
              createdAt: active.createdAt,
              updatedAt: updatedAt,
              isDeleted: isDeleted,
              source: ThoughtSource.import,
              temperature: active.temperature,
              ventMode: VentMode.none,
              state: active.state,
              stateOrigin: active.stateOrigin,
              stateConfidence: active.stateConfidence,
              inferredTemperature: active.inferredTemperature,
              inferenceVersion: active.inferenceVersion,
              stateUpdatedAt: active.stateUpdatedAt,
            ),
          ],
          edges: const [],
          exportedAt: fixedNow,
        );
      }

      // Older active copy must not resurrect the newer local tombstone.
      await mergeInto(
        target,
        codec.decode(
          encodeDeleted(
            isDeleted: false,
            updatedAt: fixedNow.subtract(const Duration(hours: 1)),
          ),
        ),
      );
      expect((await target.thoughts.listThoughts()), isEmpty);

      // Newer remote tombstone tombstone-izes an active local thought.
      final second = await target.thoughts.insertRawThought(
        id: '44444444-4444-4444-8444-444444444444',
        content: 'Second synthetic tombstone candidate.',
        state: ThoughtState.spark,
        stateConfidence: 0.35,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow.subtract(const Duration(days: 2)),
      );
      await mergeInto(
        target,
        codec.decode(
          codec.encode(
            thoughts: [
              Thought(
                id: second.id,
                content: second.content,
                contentHash: second.contentHash,
                createdAt: second.createdAt,
                updatedAt: fixedNow.add(const Duration(hours: 1)),
                isDeleted: true,
                source: ThoughtSource.import,
                temperature: null,
                ventMode: VentMode.none,
                state: ThoughtState.spark,
                stateOrigin: StateOrigin.inferred,
                stateConfidence: 0.35,
                inferredTemperature: 3.0,
                inferenceVersion: inferenceVersion,
                stateUpdatedAt: fixedNow,
              ),
            ],
            edges: const [],
            exportedAt: fixedNow,
          ),
        ),
      );
      final after = await target.thoughts.listThoughts(includeDeleted: true);
      expect(after.firstWhere((t) => t.id == second.id).isDeleted, isTrue);
    },
  );

  test(
    'edge decisions are sticky and newest decision wins conflicts',
    () async {
      final target = TestEnv();
      addTearDown(target.close);
      final first = await target.thoughts.insertRawThought(
        id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        content: 'Synthetic edge source about quiet mornings.',
        state: ThoughtState.spark,
        stateConfidence: 0.35,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow.subtract(const Duration(days: 2)),
      );
      final second = await target.thoughts.insertRawThought(
        id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
        content: 'Synthetic edge target about quiet mornings.',
        state: ThoughtState.spark,
        stateConfidence: 0.35,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow.subtract(const Duration(days: 1)),
      );
      final third = await target.thoughts.insertRawThought(
        id: 'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
        content: 'Third synthetic edge endpoint about quiet mornings.',
        state: ThoughtState.spark,
        stateConfidence: 0.35,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow,
      );
      const acceptedEdgeId = 'dddddddd-dddd-4ddd-8ddd-dddddddddddd';
      const rejectedEdgeId = 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';
      const suggestedEdgeId = 'ffffffff-ffff-4fff-8fff-ffffffffffff';
      Edge edge({
        required String id,
        required String from,
        required String to,
        required EdgeKind kind,
        required EdgeStatus status,
        required DateTime updatedAt,
        DateTime? decidedAt,
        double confidence = 0.6,
        String reason = 'synthetic',
      }) {
        return Edge(
          id: id,
          fromThoughtId: from,
          toThoughtId: to,
          kind: kind,
          status: status,
          method: 'rule',
          confidence: confidence,
          inferenceVersion: inferenceVersion,
          reason: reason,
          evidence: const {'similarity': 0.5},
          createdAt: fixedNow.subtract(const Duration(days: 1)),
          updatedAt: updatedAt,
          decidedAt: decidedAt,
          isDeleted: false,
        );
      }

      await target.edges.insertEdgeRecord(
        edge(
          id: acceptedEdgeId,
          from: first.id,
          to: second.id,
          kind: EdgeKind.echoes,
          status: EdgeStatus.accepted,
          updatedAt: fixedNow.subtract(const Duration(hours: 3)),
          decidedAt: fixedNow.subtract(const Duration(hours: 3)),
          confidence: 0.7,
        ),
      );
      await target.edges.insertEdgeRecord(
        edge(
          id: rejectedEdgeId,
          from: first.id,
          to: third.id,
          kind: EdgeKind.steadies,
          status: EdgeStatus.rejected,
          updatedAt: fixedNow.subtract(const Duration(hours: 3)),
          decidedAt: fixedNow.subtract(const Duration(hours: 3)),
          confidence: 0.5,
        ),
      );
      final createdSuggested = await target.edges.insertEdgeRecord(
        edge(
          id: suggestedEdgeId,
          from: second.id,
          to: third.id,
          kind: EdgeKind.rubsAgainst,
          status: EdgeStatus.suggested,
          updatedAt: fixedNow.subtract(const Duration(hours: 2)),
          confidence: 0.4,
        ),
      );
      await target.edges.upsertSuggestions([
        EdgeSuggestion(
          fromThoughtId: second.id,
          toThoughtId: third.id,
          kind: EdgeKind.rubsAgainst,
          method: 'rule',
          confidence: 0.45,
          inferenceVersion: inferenceVersion,
          reason: 'first local suggestion',
          evidence: const {'similarity': 0.45},
        ),
      ], now: fixedNow.subtract(const Duration(hours: 1)));

      final bundle = codec.encode(
        thoughts: await target.thoughts.listThoughts(),
        edges: [
          // Suggested update must not touch an accepted local edge.
          edge(
            id: acceptedEdgeId,
            from: first.id,
            to: second.id,
            kind: EdgeKind.echoes,
            status: EdgeStatus.suggested,
            updatedAt: fixedNow.add(const Duration(hours: 2)),
            confidence: 0.95,
            reason: 'stale suggestion',
          ),
          // Newer accepted decision beats older local rejected decision.
          edge(
            id: rejectedEdgeId,
            from: first.id,
            to: third.id,
            kind: EdgeKind.steadies,
            status: EdgeStatus.accepted,
            updatedAt: fixedNow.add(const Duration(hours: 1)),
            decidedAt: fixedNow.add(const Duration(hours: 1)),
            confidence: 0.8,
          ),
          // Newer suggested update while local is suggested.
          edge(
            id: suggestedEdgeId,
            from: second.id,
            to: third.id,
            kind: EdgeKind.rubsAgainst,
            status: EdgeStatus.suggested,
            updatedAt: fixedNow,
            confidence: 0.75,
            reason: 'remote refreshed suggestion',
          ),
        ],
        exportedAt: fixedNow,
      );
      final report = await mergeInto(target, codec.decode(bundle));
      expect(report.updatedEdges, 2);
      expect(report.conflicts, 0);

      final keptAccepted = await target.edges.getEdge(acceptedEdgeId);
      expect(keptAccepted.status, EdgeStatus.accepted);
      expect(keptAccepted.confidence, 0.7);
      expect(keptAccepted.reason, 'synthetic');

      final switched = await target.edges.getEdge(rejectedEdgeId);
      expect(switched.status, EdgeStatus.accepted);
      expect(switched.decidedAt, fixedNow.add(const Duration(hours: 1)));
      expect(switched.confidence, 0.8);

      final refreshed = await target.edges.getEdge(suggestedEdgeId);
      expect(refreshed.status, EdgeStatus.suggested);
      expect(refreshed.confidence, 0.75);
      expect(refreshed.reason, 'remote refreshed suggestion');

      // Older opposite decision must not override the newer local decision.
      final olderRejected = codec.encode(
        thoughts: await target.thoughts.listThoughts(),
        edges: [
          edge(
            id: rejectedEdgeId,
            from: first.id,
            to: third.id,
            kind: EdgeKind.steadies,
            status: EdgeStatus.rejected,
            updatedAt: fixedNow,
            decidedAt: fixedNow,
            confidence: 0.2,
          ),
        ],
        exportedAt: fixedNow,
      );
      await mergeInto(target, codec.decode(olderRejected));
      expect(
        (await target.edges.getEdge(rejectedEdgeId)).status,
        EdgeStatus.accepted,
      );
      expect(createdSuggested.id, suggestedEdgeId);
    },
  );

  test(
    'vented lines with leaked literal text are ignored and warnings fire',
    () async {
      const leaked = 'leaked burn secret marigold';
      final lines = [
        {
          'type': 'bundle_header',
          'schema_version': 1,
          'exported_at': '2026-12-29T12:00:00Z',
          'inference_version': 'v0-rules-1',
          'generator': 'test',
        },
        {
          'type': 'thought',
          'id': '12121212-1212-4121-8121-121212121212',
          'content': leaked,
          'content_hash': '0' * 40,
          'created_at': '2026-12-28T12:00:00Z',
          'updated_at': '2026-12-28T12:00:00Z',
          'is_deleted': false,
          'source': 'fixture',
          'temperature': null,
          'vent_mode': 'burn',
        },
        {
          'type': 'vent_pulse',
          'thought_id': '12121212-1212-4121-8121-121212121212',
          'pulse_at': '2026-12-28T12:00:00Z',
          'emotion': 'heavy',
          'intensity_boost': 0.5,
        },
        {'type': 'bundle_footer', 'thought_count': 1, 'edge_count': 0},
      ];
      final raw = '${lines.map(jsonEncode).join('\n')}\n';
      final bundle = codec.decode(raw);
      expect(bundle.thoughts.single.content, isNull);
      expect(bundle.thoughts.single.contentHash, isNull);
      expect(bundle.warnings.join(), contains('Ignored literal content'));

      final target = TestEnv();
      addTearDown(target.close);
      await mergeInto(target, bundle);
      expect(await dumpDatabase(target.db), isNot(contains(leaked)));
      expect(await dumpDatabase(target.db), isNot(contains('marigold')));
      final restored = await target.thoughts.getThought(
        bundle.thoughts.single.id,
      );
      expect(restored.ventMode, VentMode.vent);
      expect(restored.content, isNull);
      expect(restored.pulse!.emotion, 'drained');
      expect(restored.emotion, RawEmotion.drained);
    },
  );

  test(
    'legacy schema v1 bundle maps temperature and burn/seal to unified',
    () async {
      const calmText = 'A calm legacy synthetic thought.';
      const drainedText = 'A heavy legacy synthetic thought.';
      final lines = [
        {
          'type': 'bundle_header',
          'schema_version': 1,
          'exported_at': '2026-12-29T12:00:00Z',
          'inference_version': 'v0-rules-1',
          'generator': 'driftline-flutter-phase1',
        },
        {
          'type': 'thought',
          'id': '11111111-1111-4111-8111-111111111111',
          'content': calmText,
          'content_hash': contentHash(calmText),
          'created_at': '2026-12-28T12:00:00Z',
          'updated_at': '2026-12-28T12:00:00Z',
          'is_deleted': false,
          'source': 'fixture',
          'temperature': 4,
          'vent_mode': 'none',
        },
        {
          'type': 'thought',
          'id': '22222222-2222-4222-8222-222222222222',
          'created_at': '2026-12-28T13:00:00Z',
          'updated_at': '2026-12-28T13:00:00Z',
          'is_deleted': false,
          'source': 'fixture',
          'temperature': null,
          'vent_mode': 'burn',
        },
        {
          'type': 'thought',
          'id': '33333333-3333-4333-8333-333333333333',
          'created_at': '2026-12-28T14:00:00Z',
          'updated_at': '2026-12-28T14:00:00Z',
          'is_deleted': false,
          'source': 'fixture',
          'temperature': null,
          'vent_mode': 'seal',
        },
        {
          'type': 'thought',
          'id': '44444444-4444-4444-8444-444444444444',
          'content': drainedText,
          'content_hash': contentHash(drainedText),
          'created_at': '2026-12-28T15:00:00Z',
          'updated_at': '2026-12-28T15:00:00Z',
          'is_deleted': false,
          'source': 'fixture',
          'temperature': 2,
          'vent_mode': 'none',
        },
        {'type': 'bundle_footer', 'thought_count': 4, 'edge_count': 0},
      ];
      final raw = '${lines.map(jsonEncode).join('\n')}\n';
      final bundle = codec.decode(raw);
      expect(bundle.header.schemaVersion, 1);
      expect(bundle.warnings, isEmpty);
      expect(bundle.thoughts, hasLength(4));

      final calm = bundle.thoughts[0];
      expect(calm.emotion, RawEmotion.calm);
      expect(calm.emotionOrigin, EmotionOrigin.user);
      expect(calm.ventMode, VentMode.none);
      final burn = bundle.thoughts[1];
      expect(burn.ventMode, VentMode.vent);
      expect(burn.content, isNull);
      expect(burn.emotion, RawEmotion.neutral);
      expect(burn.emotionOrigin, EmotionOrigin.inferred);
      final seal = bundle.thoughts[2];
      expect(seal.ventMode, VentMode.vent);
      expect(seal.content, isNull);
      final drained = bundle.thoughts[3];
      expect(drained.emotion, RawEmotion.drained);
      expect(drained.emotionOrigin, EmotionOrigin.user);
      expect(
        bundle.userEmotions.map((override) => override.thoughtId).toSet(),
        {calm.id, drained.id},
      );

      final target = TestEnv();
      addTearDown(target.close);
      final report = await mergeInto(target, bundle);
      expect(report.insertedThoughts, 4);
      expect(report.conflicts, 0);
      final restoredBurn = await target.thoughts.getThought(burn.id);
      expect(restoredBurn.ventMode, VentMode.vent);
      expect(restoredBurn.content, isNull);
      expect(restoredBurn.contentHash, isNull);
      final restoredCalm = await target.thoughts.getThought(calm.id);
      expect(restoredCalm.emotion, RawEmotion.calm);
      expect(restoredCalm.emotionOrigin, EmotionOrigin.user);
    },
  );

  test('newer user emotion override merges onto existing thought', () async {
    final target = TestEnv();
    addTearDown(target.close);
    final inserted = await target.thoughts.insertRawThought(
      content: 'Synthetic thought for emotion override sync.',
      state: ThoughtState.spark,
      stateConfidence: 0.35,
      inferredTemperature: 3.0,
      inferenceVersion: inferenceVersion,
      emotion: RawEmotion.neutral,
      createdAt: fixedNow.subtract(const Duration(days: 2)),
      updatedAt: fixedNow.subtract(const Duration(days: 2)),
    );
    final newer = inserted.copyWith(
      emotion: RawEmotion.calm,
      emotionOrigin: EmotionOrigin.user,
      updatedAt: fixedNow,
    );
    final report = await mergeInto(
      target,
      codec.decode(
        codec.encode(thoughts: [newer], edges: const [], exportedAt: fixedNow),
      ),
    );
    expect(report.conflicts, 0);
    final after = await target.thoughts.getThought(inserted.id);
    expect(after.emotion, RawEmotion.calm);
    expect(after.emotionOrigin, EmotionOrigin.user);

    final older = newer.copyWith(
      emotion: RawEmotion.sad,
      updatedAt: fixedNow.subtract(const Duration(days: 1)),
    );
    await mergeInto(
      target,
      codec.decode(
        codec.encode(thoughts: [older], edges: const [], exportedAt: fixedNow),
      ),
    );
    final kept = await target.thoughts.getThought(inserted.id);
    expect(kept.emotion, RawEmotion.calm);
    expect(kept.emotionOrigin, EmotionOrigin.user);

    final newest = newer.copyWith(
      emotion: RawEmotion.energized,
      updatedAt: fixedNow.add(const Duration(hours: 1)),
    );
    final newestReport = await mergeInto(
      target,
      codec.decode(
        codec.encode(thoughts: [newest], edges: const [], exportedAt: fixedNow),
      ),
    );
    expect(newestReport.importedUserEmotions, 1);
    final applied = await target.thoughts.getThought(inserted.id);
    expect(applied.emotion, RawEmotion.energized);
    expect(applied.emotionOrigin, EmotionOrigin.user);
    expect(applied.updatedAt, newest.updatedAt);
  });

  test(
    'schema v3 review, park, snooze, lookback, and labels round-trip',
    () async {
      final source = TestEnv();
      addTearDown(source.close);
      final reviewThought = await source.thoughts.insertRawThought(
        content: 'Synthetic thought that will be reviewed.',
        state: ThoughtState.spark,
        stateConfidence: 0.35,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow.subtract(const Duration(days: 2)),
      );
      await source.thoughts.saveBlindReview(
        reviewThought.id,
        emotion: RawEmotion.calm,
        state: ThoughtState.anchor,
        now: fixedNow,
      );
      final parkedSource = await source.thoughts.insertRawThought(
        content: 'Synthetic thought parked for the evening.',
        state: ThoughtState.spark,
        stateConfidence: 0.35,
        inferredTemperature: 3.0,
        inferenceVersion: inferenceVersion,
        createdAt: fixedNow.subtract(const Duration(days: 1)),
      );
      final parkedUntil = fixedNow.add(const Duration(days: 1));
      await source.thoughts.parkThought(
        parkedSource.id,
        parkedUntil: parkedUntil,
        now: fixedNow,
      );
      final snoozedUntil = fixedNow.add(const Duration(days: 7));
      await source.thoughts.saveLoopSnooze(
        clusterKey: 'cluster-synthetic',
        snoozedUntil: snoozedUntil,
        now: fixedNow,
      );
      final checkIn = await source.thoughts.saveLookbackCheckIn(
        targetId: reviewThought.id,
        outcome: LookbackOutcome.resolved,
        checkedAt: fixedNow,
      );
      await source.thoughts.setClusterLabel(
        'cluster-synthetic',
        'Quiet mornings',
        now: fixedNow,
      );

      final exported = codec.encode(
        thoughts: await source.thoughts.listThoughts(),
        edges: const [],
        exportedAt: fixedNow,
        loopSnoozes: await source.thoughts.listLoopSnoozes(),
        lookbackCheckIns: await source.thoughts.getLookbackCheckIns(),
        clusterLabels: await source.thoughts.clusterLabelOverrides(),
      );
      final lines = exported
          .trim()
          .split('\n')
          .map((line) => jsonDecode(line) as Map<String, Object?>)
          .toList();
      final types = lines.map((line) => line['type']).toSet();
      expect(types, contains('loop_snooze'));
      expect(types, contains('lookback_checkin'));
      expect(types, contains('cluster_label'));
      final exportedReviewLine = lines.firstWhere(
        (line) => line['type'] == 'thought' && line['id'] == reviewThought.id,
      );
      expect(exportedReviewLine['review_status'], 'reviewed');
      expect(exportedReviewLine['user_emotion'], 'calm');
      expect(exportedReviewLine['user_state'], 'anchor');
      final exportedParkLine = lines.firstWhere(
        (line) => line['type'] == 'thought' && line['id'] == parkedSource.id,
      );
      expect(exportedParkLine['park_status'], 'parked');
      expect(exportedParkLine['parked_until'], isNotNull);

      final bundle = codec.decode(exported);
      expect(bundle.header.schemaVersion, 3);
      expect(bundle.loopSnoozes, hasLength(1));
      expect(bundle.lookbackCheckIns, hasLength(1));
      expect(bundle.clusterLabels, hasLength(1));

      final target = TestEnv();
      addTearDown(target.close);
      final report = await mergeInto(target, bundle);
      expect(report.insertedThoughts, 2);
      expect(report.importedLoopSnoozes, 1);
      expect(report.importedLookbackCheckIns, 1);
      expect(report.importedClusterLabels, 1);

      final restoredReview = await target.thoughts.getThought(reviewThought.id);
      expect(restoredReview.reviewStatus, ReviewStatus.reviewed);
      expect(restoredReview.reviewedAt, fixedNow);
      expect(restoredReview.userEmotion, RawEmotion.calm);
      expect(restoredReview.userState, ThoughtState.anchor);
      expect(restoredReview.state, ThoughtState.anchor);
      expect(restoredReview.stateOrigin, StateOrigin.user);
      expect(restoredReview.emotion, RawEmotion.calm);
      expect(restoredReview.emotionOrigin, EmotionOrigin.user);

      final restoredParked = await target.thoughts.getThought(parkedSource.id);
      expect(restoredParked.parkStatus, ParkStatus.parked);
      expect(restoredParked.parkedUntil, parkedUntil);

      final restoredSnooze = await target.thoughts.getLoopSnooze(
        'cluster-synthetic',
      );
      expect(restoredSnooze, isNotNull);
      expect(restoredSnooze!.snoozedUntil, snoozedUntil);
      expect(restoredSnooze.updatedAt, fixedNow);

      final restoredCheckIns = await target.thoughts.getLookbackCheckIns(
        targetId: reviewThought.id,
      );
      expect(restoredCheckIns, hasLength(1));
      expect(restoredCheckIns.single.id, checkIn.id);
      expect(restoredCheckIns.single.outcome, LookbackOutcome.resolved);
      expect(restoredCheckIns.single.checkedAt, fixedNow);

      expect(await target.thoughts.clusterLabelOverrides(), {
        'cluster-synthetic': 'Quiet mornings',
      });

      final secondReport = await mergeInto(target, codec.decode(exported));
      expect(secondReport.insertedThoughts, 0);
      expect(secondReport.importedLoopSnoozes, 0);
      expect(secondReport.importedLookbackCheckIns, 0);
      expect(secondReport.importedClusterLabels, 0);
      expect(await target.thoughts.getLookbackCheckIns(), hasLength(1));
      expect(await target.thoughts.listLoopSnoozes(), hasLength(1));
    },
  );

  test('schema v2 bundle remains compatible with v3 defaults', () async {
    const text = 'A v2 synthetic thought without v3 metadata.';
    final lines = [
      {
        'type': 'bundle_header',
        'schema_version': 2,
        'exported_at': '2026-12-29T12:00:00Z',
        'inference_version': 'v0-rules-1',
        'generator': 'driftline-flutter-phase1.5',
      },
      {
        'type': 'thought',
        'id': '55555555-5555-4555-8555-555555555555',
        'content': text,
        'content_hash': contentHash(text),
        'created_at': '2026-12-28T12:00:00Z',
        'updated_at': '2026-12-28T12:00:00Z',
        'is_deleted': false,
        'source': 'fixture',
        'temperature': null,
        'vent_mode': 'none',
        'emotion': 'neutral',
        'emotion_origin': 'inferred',
        'emotion_confidence': 0.5,
      },
      {'type': 'bundle_footer', 'thought_count': 1, 'edge_count': 0},
    ];
    final bundle = codec.decode('${lines.map(jsonEncode).join('\n')}\n');
    expect(bundle.header.schemaVersion, 2);
    final incoming = bundle.thoughts.single;
    expect(incoming.carriesReviewMetadata, isFalse);
    expect(incoming.carriesParkMetadata, isFalse);
    expect(incoming.reviewStatus, ReviewStatus.unreviewed);
    expect(incoming.parkStatus, ParkStatus.none);
    expect(bundle.loopSnoozes, isEmpty);
    expect(bundle.lookbackCheckIns, isEmpty);
    expect(bundle.clusterLabels, isEmpty);

    final target = TestEnv();
    addTearDown(target.close);
    await mergeInto(target, bundle);
    final restored = await target.thoughts.getThought(incoming.id);
    expect(restored.reviewStatus, ReviewStatus.unreviewed);
    expect(restored.parkStatus, ParkStatus.none);
    expect(restored.parkedUntil, isNull);
  });

  test('codec rejects malformed bundles', () {
    expect(() => codec.decode(''), throwsA(isA<BundleFormatException>()));
    expect(
      () => codec.decode('{"type":"thought"}'),
      throwsA(isA<BundleFormatException>()),
    );
    expect(
      () => codec.decode(
        '{"type":"bundle_header","schema_version":4,'
        '"exported_at":"2026-12-29T12:00:00Z"}\n',
      ),
      throwsA(isA<BundleFormatException>()),
    );
    final header = jsonEncode({
      'type': 'bundle_header',
      'schema_version': 1,
      'exported_at': '2026-12-29T12:00:00Z',
      'inference_version': 'v0-rules-1',
      'generator': 'test',
    });
    final wrongHash = jsonEncode({
      'type': 'thought',
      'id': 'x',
      'content': 'Some clean synthetic text.',
      'content_hash': 'f' * 40,
      'created_at': '2026-12-28T12:00:00Z',
      'updated_at': '2026-12-28T12:00:00Z',
      'is_deleted': false,
      'source': 'fixture',
      'temperature': null,
      'vent_mode': 'none',
    });
    expect(
      () => codec.decode('$header\n$wrongHash\n'),
      throwsA(isA<BundleFormatException>()),
    );
    final badType = jsonEncode({'type': 'mystery'});
    expect(
      () => codec.decode('$header\n$badType\n'),
      throwsA(isA<BundleFormatException>()),
    );
    expect(
      () => codec.decode('$header\nnot json\n'),
      throwsA(isA<BundleFormatException>()),
    );
  });
}
