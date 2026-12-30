import 'package:driftline/domain/edge.dart';
import 'package:driftline/domain/emotion.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
import 'package:driftline/inference/deterministic_embeddings.dart';
import 'package:driftline/inference/edge_rules.dart';
import 'package:driftline/inference/state_classifier.dart';
import 'package:driftline/inference/similarity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_env.dart';

final DateTime base = DateTime.utc(2026, 12, 1, 9);

Thought _thought(
  String content,
  ThoughtState state,
  double day, {
  String? thoughtId,
  int? temperature,
}) {
  return Thought(
    id: thoughtId ?? content.substring(0, 12),
    content: content,
    contentHash: '0' * 40,
    createdAt: base.add(
      Duration(microseconds: (day * Duration.microsecondsPerDay).round()),
    ),
    updatedAt: base,
    isDeleted: false,
    source: ThoughtSource.fixture,
    temperature: temperature,
    ventMode: VentMode.none,
    state: state,
    stateOrigin: StateOrigin.inferred,
    stateConfidence: 0.7,
    inferredTemperature: 3.0,
    inferenceVersion: inferenceVersion,
    stateUpdatedAt: null,
  );
}

void main() {
  test('tokenize filters stopwords and light stems', () {
    final tokens = tokenize(
      'The mornings are walking through my worries and thoughts.',
    );
    expect(tokens, isNot(contains('the')));
    expect(tokens, contains('morning'));
    expect(tokens, contains('walk'));
    expect(tokens.any((t) => t == 'worry' || t == 'worries'), isTrue);
    expect(tokens, contains('thought'));
  });

  test('similarity index ranks shared theme above unrelated', () {
    final index = SimilarityIndex({
      'a': 'Quiet morning walk by the ocean cleared my head.',
      'b': 'Morning walk by the ocean helped me think clearly.',
      'c': 'The database migration needs a rollback plan.',
    });
    expect(index.cosine('a', 'b'), greaterThan(0.35));
    expect(index.cosine('a', 'c'), 0.0);
    expect(index.cosine('a', 'a'), 1.0);
    final shared = index.sharedTerms('a', 'b');
    expect(shared, containsAll(['morning', 'walk']));
    final forward = index.cosine('b', 'a');
    expect(forward, index.cosine('a', 'b'));
  });

  test('classify state recognizes all four and defaults to spark', () {
    final decision = classifyState(
      'I decided to leave the job and commit to mornings.',
    );
    final tension = classifyState(
      'I am worried and stuck on whether I should take the job.',
    );
    final anchor = classifyState(
      'A calm walk grounded me; I feel clear and steady.',
    );
    final spark = classifyState(
      'What if I tried painting on Sundays? A curious idea.',
    );
    final fallback = classifyState('The sky was grey this afternoon.');
    expect(decision.state, ThoughtState.decision);
    expect(tension.state, ThoughtState.tension);
    expect(anchor.state, ThoughtState.anchor);
    expect(spark.state, ThoughtState.spark);
    expect(fallback.state, ThoughtState.spark);
    expect(fallback.confidence, lessThanOrEqualTo(0.4));
    expect(decision.confidence, greaterThanOrEqualTo(0.55));
  });

  test('edge suggestions cover all four kinds', () {
    final thoughts = [
      _thought(
        'I am worried I will never sleep well before work.',
        ThoughtState.tension,
        0,
      ),
      _thought(
        'A slow evening walk calmed me; I feel clear about sleep.',
        ThoughtState.anchor,
        2,
      ),
      _thought(
        'Maybe I should leave my job for a calmer life.',
        ThoughtState.tension,
        1,
      ),
      _thought(
        'I decided to leave my job and choose a calmer life.',
        ThoughtState.decision,
        4,
      ),
      _thought(
        'I want a quiet morning but I keep checking email.',
        ThoughtState.spark,
        5,
      ),
      _thought(
        'I crave a quiet morning however I still check email.',
        ThoughtState.spark,
        8,
      ),
      _thought(
        'The lighthouse keeps appearing in my dreams by the ocean.',
        ThoughtState.spark,
        10,
      ),
      _thought(
        'A lighthouse by the ocean returned in another dream.',
        ThoughtState.spark,
        12,
      ),
    ];
    final suggestions = generateEdgeSuggestions(
      thoughts,
      config: const InferenceConfig(),
    );
    final kinds = suggestions.map((s) => s.kind).toSet();
    expect(kinds, {
      EdgeKind.echoes,
      EdgeKind.pullsToward,
      EdgeKind.rubsAgainst,
      EdgeKind.steadies,
    });
    for (final suggestion in suggestions) {
      expect(suggestion.inferenceVersion, 'v0-rules-1');
      expect(suggestion.reason, isNotEmpty);
      expect(suggestion.confidence, inInclusiveRange(0, 1));
      expect(suggestion.evidence['similarity'] as num, greaterThanOrEqualTo(0));
      expect(suggestion.fromThoughtId, isNot(suggestion.toThoughtId));
    }
    final steadies = suggestions.firstWhere((s) => s.kind == EdgeKind.steadies);
    expect(steadies.fromThoughtId, thoughts[1].id);
    expect(steadies.toThoughtId, thoughts[0].id);
    final pulls = suggestions.firstWhere((s) => s.kind == EdgeKind.pullsToward);
    expect(pulls.fromThoughtId, thoughts[2].id);
    expect(pulls.toThoughtId, thoughts[3].id);
  });

  test('deterministic TF-IDF embeddings are local and round-trip', () async {
    final adapter = DeterministicEmbeddingsAdapter();
    final first = await adapter.embed('Quiet morning walk by the ocean.');
    final second = await adapter.embed('Quiet morning walk by the ocean.');
    final other = await adapter.embed('Database migration rollback plan.');
    expect(first.length, DeterministicEmbeddingsAdapter.hashedDimensions);
    expect(first, second);
    expect(first, isNot(other));

    final corpus = adapter.embedCorpusWithVocabulary({
      'a': 'Quiet morning walk by the ocean cleared my head.',
      'b': 'Morning walk by the ocean helped me think clearly.',
    });
    expect(corpus.vocabulary, [...corpus.vocabulary]..sort());
    expect(corpus.vectors['a']!.length, corpus.vocabulary.length);
    expect(corpus.vectors['b']!.length, corpus.vocabulary.length);

    final record = encodeEmbeddingRecord(
      thoughtId: 'a',
      modelName: adapter.modelName,
      embeddingVersion: adapter.embeddingVersion,
      values: [0.5, -0.25, 0.125],
    );
    expect(record.dimensions, 3);
    final decoded = decodeEmbeddingVector(record.vector);
    expect(decoded[0], closeTo(0.5, 1e-6));
    expect(decoded[1], closeTo(-0.25, 1e-6));
    expect(decoded[2], closeTo(0.125, 1e-6));
  });

  test('inference service capture defaults and protects decisions', () async {
    final env = TestEnv();
    addTearDown(env.close);
    final first = await env.inference.captureThought(
      content: 'I am worried about the meeting tomorrow.',
      temperature: 2,
    );
    final second = await env.inference.captureThought(
      content: 'Still worried about the meeting tomorrow at work.',
    );
    expect(second.id, isNotEmpty);
    expect(first.state, ThoughtState.tension);
    expect(first.stateOrigin, StateOrigin.inferred);
    expect(first.temperature, 2);
    expect(first.emotion, RawEmotion.drained);
    expect(first.emotionOrigin, EmotionOrigin.user);
    expect(first.contentHash, isNotNull);

    final defaultThought = await env.inference.captureThought(
      content: 'The room was quiet.',
    );
    expect(defaultThought.state, ThoughtState.spark);
    expect(defaultThought.stateConfidence, lessThanOrEqualTo(0.4));
    expect(defaultThought.temperature, isNull);
    expect(defaultThought.emotionOrigin, EmotionOrigin.inferred);

    final edges = await env.edges.listEdges();
    expect(edges, isNotEmpty);
    final edge = edges.first;
    await env.edges.decideEdge(edge.id, EdgeStatus.rejected);
    final result = await env.inference.runInference(now: fixedNow);
    expect(result.thoughtCount, greaterThanOrEqualTo(3));
    expect((await env.edges.listEdges()).length, edges.length);
    final decided = await env.edges.getEdge(edge.id);
    expect(decided.status, EdgeStatus.rejected);
  });

  test(
    'inference service releases a pulse only and never stores vent text',
    () async {
      final env = TestEnv();
      addTearDown(env.close);
      const firstSecret = 'released secret phrase about the lighthouse';
      final released = await env.inference.captureThought(
        content: firstSecret,
        ventMode: VentMode.vent,
        emotion: 'anxious',
      );
      expect(released.content, isNull);
      expect(released.contentHash, isNull);
      expect(released.ventMode, VentMode.vent);
      expect(released.pulse, isNotNull);
      expect(released.pulse!.emotion, 'anxious');
      expect(released.pulse!.intensityBoost, inInclusiveRange(0.2, 0.95));
      expect(released.displayContent, contains('Released vent'));
      expect(released.displayContent, contains('Anxious'));
      expect(await dumpDatabase(env.db), isNot(contains(firstSecret)));
      expect(await dumpDatabase(env.db), isNot(contains('lighthouse')));

      const secondSecret = 'released secret phrase about the quiet kitchen';
      final auto = await env.inference.captureThought(
        content: secondSecret,
        ventMode: VentMode.vent,
      );
      expect(auto.content, isNull);
      expect(auto.contentHash, isNull);
      expect(auto.ventMode, VentMode.vent);
      expect(auto.pulse, isNotNull);
      expect(auto.emotionOrigin, EmotionOrigin.inferred);
      expect(auto.pulse!.emotion, auto.emotion.wire);
      final normalThought = await env.thoughts.getThought(auto.id);
      expect(normalThought.content, isNull);
      final normalDump = await dumpDatabase(env.db);
      expect(normalDump, isNot(contains(secondSecret)));
      expect(normalDump, isNot(contains(firstSecret)));
      expect(await env.db.select(env.db.sealedVentTexts).get(), isEmpty);
      final thoughtsRows = await env.db
          .customSelect('SELECT content, content_hash FROM thoughts')
          .get();
      for (final row in thoughtsRows) {
        expect(row.data['content'], isNull);
        expect(row.data['content_hash'], isNull);
      }
    },
  );
}
