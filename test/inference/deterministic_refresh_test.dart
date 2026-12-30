import 'package:driftline/data/db/app_database.dart';
import 'package:driftline/domain/emotion.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
import 'package:driftline/inference/deterministic_embeddings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_env.dart';

void main() {
  test(
    'deterministic refresh re-embeds the corpus and drops stale rows',
    () async {
      final env = TestEnv();
      addTearDown(env.db.close);

      final first = await env.inference.recordThought(
        'Quiet morning walk by the ocean cleared my head.',
        createdAt: fixedNow,
      );
      final second = await env.inference.recordThought(
        'Morning walk by the ocean helped me think clearly.',
        createdAt: fixedNow,
      );
      final vent = await env.thoughts.insertReleasedVent(
        pulse: const VentPulseDraft(emotion: 'drained', intensityBoost: 0.5),
        state: ThoughtState.spark,
        inferredTemperature: 3.0,
        inferenceVersion: env.inference.inferenceVersion,
        createdAt: fixedNow,
      );

      // Seed a stale row from an old model for the first thought.
      final stale = encodeEmbeddingRecord(
        thoughtId: first.id,
        modelName: 'old-model',
        embeddingVersion: '1',
        values: const [0.1, 0.2],
      );
      await env.thoughts.upsertEmbeddings([
        ThoughtEmbeddingsCompanion.insert(
          thoughtId: stale.thoughtId,
          modelName: stale.modelName,
          embeddingVersion: stale.embeddingVersion,
          dimensions: stale.dimensions,
          vector: stale.vector,
          createdAt: fixedNow,
        ),
      ]);

      await env.inference.refreshStaleEmbeddings(now: fixedNow);

      final rows = await env.thoughts.listEmbeddings();
      expect(rows.map((r) => r.thoughtId).toSet(), {first.id, second.id});
      expect(rows.map((r) => r.thoughtId), isNot(contains(vent.id)));
      for (final row in rows) {
        expect(row.modelName, 'phase1-deterministic-tfidf');
        expect(
          row.embeddingVersion,
          DeterministicEmbeddingsAdapter.inferenceVersionString,
        );
      }
      expect((await env.thoughts.getThought(first.id)).content, isNotNull);
    },
  );

  test('user emotion override is stored and never re-inferred', () async {
    final env = TestEnv();
    addTearDown(env.db.close);

    // Text that the heuristic would call anxious; override must win.
    final thought = await env.inference.captureThought(
      content: 'I am worried and anxious about the deadline.',
      emotion: 'calm',
      now: fixedNow,
    );
    expect(thought.emotion, isNot(RawEmotion.anxious));
    expect(thought.emotion, RawEmotion.calm);
    expect(thought.emotionOrigin, EmotionOrigin.user);
    expect(thought.emotionConfidence, isNull);
  });
}
