import 'package:driftline/core/clock.dart';
import 'package:driftline/data/db/app_database.dart';
import 'package:driftline/data/repositories/edge_repository.dart';
import 'package:driftline/data/repositories/thought_repository.dart';
import 'package:driftline/domain/edge.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
import 'package:driftline/inference/deterministic_embeddings.dart';
import 'package:driftline/inference/embeddings_adapter.dart';
import 'package:driftline/inference/inference_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_env.dart';

class _FakeDenseAdapter extends EmbeddingsAdapter {
  @override
  String get modelName => 'fake-dense';

  @override
  String get embeddingVersion => '2';

  @override
  String get engineLabel => 'ONNX';

  @override
  bool get isDense => true;

  var embedCalls = 0;

  @override
  Future<List<double>> embed(String text) async {
    embedCalls++;
    var hash = 0;
    for (final unit in text.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return <double>[
      (hash % 97 + 1) / 97,
      ((hash ~/ 97) % 89 + 1) / 89,
      ((hash ~/ 89) % 83 + 1) / 83,
      ((hash ~/ 83) % 79 + 1) / 79,
    ];
  }
}

ThoughtEmbeddingsCompanion _row({
  required String thoughtId,
  required String modelName,
  required String version,
}) {
  final record = encodeEmbeddingRecord(
    thoughtId: thoughtId,
    modelName: modelName,
    embeddingVersion: version,
    values: const [0.1, 0.2, 0.3, 0.4],
  );
  return ThoughtEmbeddingsCompanion.insert(
    thoughtId: record.thoughtId,
    modelName: record.modelName,
    embeddingVersion: record.embeddingVersion,
    dimensions: record.dimensions,
    vector: record.vector,
    createdAt: fixedNow,
  );
}

void main() {
  test('dense refresh re-embeds missing, drops stale/orphan/vent rows, '
      'preserves edge decisions', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final thoughts = ThoughtRepository(db, FixedClock(fixedNow));
    final edges = EdgeRepository(db, FixedClock(fixedNow));
    final fake = _FakeDenseAdapter();
    final service = InferenceService(
      thoughts: thoughts,
      edges: edges,
      clock: FixedClock(fixedNow),
      embeddings: fake,
    );

    final first = await service.recordThought(
      'Quiet morning walk by the ocean cleared my head.',
      createdAt: fixedNow,
    );
    final second = await service.recordThought(
      'Morning walk by the ocean helped me think clearly.',
      createdAt: fixedNow,
    );
    final vent = await thoughts.insertReleasedVent(
      pulse: const VentPulseDraft(emotion: 'drained', intensityBoost: 0.5),
      state: ThoughtState.spark,
      inferredTemperature: 3.0,
      inferenceVersion: service.inferenceVersion,
      createdAt: fixedNow,
    );

    await edges.upsertSuggestions([
      EdgeSuggestion(
        fromThoughtId: second.id,
        toThoughtId: first.id,
        kind: EdgeKind.steadies,
        method: 'test',
        confidence: 0.9,
        inferenceVersion: service.inferenceVersion,
        reason: 'seeded for refresh test',
      ),
    ], now: fixedNow);
    final decided = (await edges.listEdges()).single;
    await edges.decideEdge(decided.id, EdgeStatus.accepted);

    // Seed stale (old model) and vent rows; the deleted thought below
    // becomes the orphan (its embedding outlives its active row).
    await thoughts.upsertEmbeddings([
      _row(thoughtId: first.id, modelName: 'old-model', version: '1'),
      _row(thoughtId: vent.id, modelName: fake.modelName, version: '2'),
    ]);
    final deleted = await service.recordThought(
      'A thought that will be deleted before refresh.',
      createdAt: fixedNow,
    );
    await thoughts.upsertEmbeddings([
      _row(thoughtId: deleted.id, modelName: fake.modelName, version: '2'),
    ]);
    await thoughts.softDeleteThought(deleted.id, now: fixedNow);

    await service.refreshStaleEmbeddings(now: fixedNow);

    final remaining = await thoughts.listEmbeddings();
    expect(remaining.map((r) => r.thoughtId).toSet(), {first.id, second.id});
    for (final row in remaining) {
      expect(row.modelName, fake.modelName);
      expect(row.embeddingVersion, fake.embeddingVersion);
    }
    expect((await edges.getEdge(decided.id)).status, EdgeStatus.accepted);
    expect((await thoughts.getThought(first.id)).content, isNotNull);
  });
}
