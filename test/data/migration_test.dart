import 'package:drift/native.dart';
import 'package:driftline/core/clock.dart';
import 'package:driftline/data/db/app_database.dart';
import 'package:driftline/data/repositories/thought_repository.dart';
import 'package:driftline/domain/emotion.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
import 'package:flutter_test/flutter_test.dart';

const _v1Schema = [
  '''
CREATE TABLE thoughts (
  id TEXT NOT NULL,
  content TEXT NULL,
  content_hash TEXT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  is_deleted INTEGER NOT NULL DEFAULT FALSE,
  source TEXT NOT NULL,
  temperature INTEGER NULL,
  vent_mode TEXT NOT NULL DEFAULT 'none',
  PRIMARY KEY (id),
  CHECK (vent_mode IN ('none', 'burn', 'seal')),
  CHECK (temperature IS NULL OR (temperature BETWEEN 1 AND 5))
)
''',
  '''
CREATE TABLE vent_pulses (
  thought_id TEXT NOT NULL,
  pulse_at TEXT NOT NULL,
  emotion TEXT NOT NULL,
  intensity_boost REAL NOT NULL,
  PRIMARY KEY (thought_id),
  FOREIGN KEY (thought_id) REFERENCES thoughts (id),
  CHECK (intensity_boost >= 0 AND intensity_boost <= 1)
)
''',
  '''
CREATE TABLE sealed_vent_text (
  thought_id TEXT NOT NULL,
  sealed_content TEXT NOT NULL,
  content_hash TEXT NOT NULL,
  sealed_at TEXT NOT NULL,
  PRIMARY KEY (thought_id),
  FOREIGN KEY (thought_id) REFERENCES thoughts (id)
)
''',
  '''
CREATE TABLE thought_derived (
  thought_id TEXT NOT NULL,
  state TEXT NOT NULL,
  state_origin TEXT NOT NULL,
  state_confidence REAL NULL,
  inferred_temperature REAL NULL,
  inference_version TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  PRIMARY KEY (thought_id),
  FOREIGN KEY (thought_id) REFERENCES thoughts (id),
  CHECK (state IN ('spark', 'tension', 'anchor', 'decision')),
  CHECK (state_origin IN ('inferred', 'user'))
)
''',
  '''
CREATE TABLE thought_embeddings (
  thought_id TEXT NOT NULL,
  model_name TEXT NOT NULL,
  embedding_version TEXT NOT NULL,
  dimensions INTEGER NOT NULL,
  vector BLOB NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (thought_id, model_name, embedding_version),
  FOREIGN KEY (thought_id) REFERENCES thoughts (id)
)
''',
  '''
CREATE TABLE edges (
  id TEXT NOT NULL,
  from_thought_id TEXT NOT NULL,
  to_thought_id TEXT NOT NULL,
  kind TEXT NOT NULL,
  status TEXT NOT NULL,
  method TEXT NOT NULL,
  confidence REAL NOT NULL,
  inference_version TEXT NOT NULL,
  reason TEXT NOT NULL,
  evidence_json TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  decided_at TEXT NULL,
  is_deleted INTEGER NOT NULL DEFAULT FALSE,
  PRIMARY KEY (id),
  FOREIGN KEY (from_thought_id) REFERENCES thoughts (id),
  FOREIGN KEY (to_thought_id) REFERENCES thoughts (id),
  CHECK (from_thought_id <> to_thought_id),
  CHECK (kind IN ('echoes', 'pulls_toward', 'rubs_against', 'steadies')),
  CHECK (status IN ('suggested', 'accepted', 'rejected')),
  CHECK (confidence >= 0 AND confidence <= 1)
)
''',
  '''
CREATE TABLE app_settings (
  key TEXT NOT NULL,
  value TEXT NOT NULL,
  PRIMARY KEY (key)
)
''',
];

void _seedLegacyV1(dynamic raw) {
  for (final statement in _v1Schema) {
    raw.execute(statement);
  }
  raw.execute('PRAGMA user_version = 1');
  const created = '2026-12-20T10:00:00.000Z';
  const updated = '2026-12-20T11:00:00.000Z';

  // Plain thought with legacy numeric temperature 4 -> Calm, user_override.
  raw.execute(
    'INSERT INTO thoughts (id, content, content_hash, created_at, updated_at, '
    "is_deleted, source, temperature, vent_mode) VALUES "
    "('plain', 'Legacy calm morning', 'hash-plain', '$created', '$updated', 0, "
    "'capture', 4, 'none')",
  );
  raw.execute(
    'INSERT INTO thought_derived (thought_id, state, state_origin, '
    'state_confidence, inferred_temperature, inference_version, updated_at) '
    "VALUES ('plain', 'anchor', 'inferred', 0.8, 4.2, 'v0-rules-1', '$updated')",
  );

  // Legacy burned vent (pulse only) with no temperature.
  raw.execute(
    'INSERT INTO thoughts (id, content, content_hash, created_at, updated_at, '
    "is_deleted, source, temperature, vent_mode) VALUES "
    "('burned', NULL, NULL, '$created', '$created', 0, 'capture', NULL, 'burn')",
  );
  raw.execute(
    'INSERT INTO vent_pulses (thought_id, pulse_at, emotion, intensity_boost) '
    "VALUES ('burned', '$created', 'heavy', 0.55)",
  );
  raw.execute(
    'INSERT INTO thought_derived (thought_id, state, state_origin, '
    'state_confidence, inferred_temperature, inference_version, updated_at) '
    "VALUES ('burned', 'spark', 'inferred', 0.35, 3.0, 'v0-rules-1', '$created')",
  );

  // Legacy sealed vent with temperature 2 and hidden sealed content.
  raw.execute(
    'INSERT INTO thoughts (id, content, content_hash, created_at, updated_at, '
    "is_deleted, source, temperature, vent_mode) VALUES "
    "('sealed', NULL, NULL, '$created', '$created', 0, 'capture', 2, 'seal')",
  );
  raw.execute(
    'INSERT INTO vent_pulses (thought_id, pulse_at, emotion, intensity_boost) '
    "VALUES ('sealed', '$created', 'drained', 0.4)",
  );
  raw.execute(
    'INSERT INTO sealed_vent_text (thought_id, sealed_content, content_hash, '
    "sealed_at) VALUES ('sealed', 'LEGACY SECRET TEXT', 'secret-hash', "
    "'$created')",
  );
  raw.execute(
    'INSERT INTO thought_derived (thought_id, state, state_origin, '
    'state_confidence, inferred_temperature, inference_version, updated_at) '
    "VALUES ('sealed', 'tension', 'inferred', 0.5, 2.0, 'v0-rules-1', '$created')",
  );

  // Legacy unrated plain thought with no temperature -> Neutral inferred.
  raw.execute(
    'INSERT INTO thoughts (id, content, content_hash, created_at, updated_at, '
    "is_deleted, source, temperature, vent_mode) VALUES "
    "('unrated', 'No rating here', 'hash-unrated', '$created', '$updated', 0, "
    "'capture', NULL, 'none')",
  );
  raw.execute(
    'INSERT INTO thought_derived (thought_id, state, state_origin, '
    'state_confidence, inferred_temperature, inference_version, updated_at) '
    "VALUES ('unrated', 'spark', 'inferred', 0.35, 3.0, 'v0-rules-1', '$updated')",
  );

  // Existing accepted edge decision must survive migration untouched.
  raw.execute(
    'INSERT INTO edges (id, from_thought_id, to_thought_id, kind, status, '
    'method, confidence, inference_version, reason, evidence_json, created_at, '
    'updated_at, decided_at, is_deleted) VALUES '
    "('edge-1', 'plain', 'unrated', 'echoes', 'accepted', 'similarity', 0.72, "
    "'v0-rules-1', 'legacy reason', '{}', '$created', '$updated', "
    "'$updated', 0)",
  );

  // Obsolete deterministic embeddings row survives until re-embed migration.
  raw.execute(
    'INSERT INTO thought_embeddings (thought_id, model_name, '
    'embedding_version, dimensions, vector, created_at) VALUES '
    "('plain', 'phase1-deterministic-tfidf', 'v0-rules-1', 1, X'00000000', "
    "'$updated')",
  );
  raw.execute(
    "INSERT INTO app_settings (key, value) VALUES ('nudges_opt_in', 'true')",
  );
}

void main() {
  test('schema v1 opens as v2 and preserves all legacy data', () async {
    final executor = NativeDatabase.memory(setup: _seedLegacyV1);
    final db = AppDatabase(executor);
    addTearDown(db.close);
    final repository = ThoughtRepository(
      db,
      FixedClock(DateTime.utc(2026, 12, 29)),
    );

    expect(db.schemaVersion, 2);

    final thoughts = await repository.listThoughts(includeDeleted: true);
    expect(thoughts.map((t) => t.id).toSet(), {
      'plain',
      'burned',
      'sealed',
      'unrated',
    });

    final plain = thoughts.firstWhere((t) => t.id == 'plain');
    expect(plain.content, 'Legacy calm morning');
    expect(plain.contentHash, 'hash-plain');
    expect(plain.temperature, 4);
    expect(plain.ventMode, VentMode.none);
    expect(plain.emotion, RawEmotion.calm);
    expect(plain.emotionOrigin, EmotionOrigin.user);
    expect(plain.state, ThoughtState.anchor);
    expect(plain.stateOrigin, StateOrigin.inferred);

    final unrated = thoughts.firstWhere((t) => t.id == 'unrated');
    expect(unrated.emotion, RawEmotion.neutral);
    expect(unrated.emotionOrigin, EmotionOrigin.inferred);

    final burned = thoughts.firstWhere((t) => t.id == 'burned');
    expect(burned.ventMode, VentMode.vent);
    expect(burned.content, isNull);
    expect(burned.emotionOrigin, EmotionOrigin.inferred);
    expect(burned.pulse?.emotion, 'heavy');
    expect(burned.isVent, isTrue);

    final sealed = thoughts.firstWhere((t) => t.id == 'sealed');
    expect(sealed.ventMode, VentMode.vent);
    expect(sealed.content, isNull);
    expect(sealed.temperature, 2);
    expect(sealed.emotion, RawEmotion.drained);
    expect(sealed.emotionOrigin, EmotionOrigin.user);
    expect(sealed.pulse?.emotion, 'drained');

    // Legacy hidden layer is retained dormant, never surfaced in Thought.
    final sealedRows = await db.select(db.sealedVentTexts).get();
    expect(sealedRows.single.thoughtId, 'sealed');
    expect(sealedRows.single.sealedContent, 'LEGACY SECRET TEXT');

    // Edge decision, settings and old embedding rows survive untouched.
    final edges = await db.select(db.edges).get();
    expect(edges.single.status, 'accepted');
    expect(edges.single.reason, 'legacy reason');
    expect(await repository.getSetting('nudges_opt_in'), 'true');
    final embeddings = await db.select(db.thoughtEmbeddings).get();
    expect(embeddings.single.modelName, 'phase1-deterministic-tfidf');

    // Cluster labels table exists and is writable.
    expect(await repository.clusterLabelOverrides(), isEmpty);
    await repository.setClusterLabel('c-1', 'Work loop');
    expect(await repository.clusterLabelOverrides(), {'c-1': 'Work loop'});
    await repository.clearClusterLabel('c-1');
    expect(await repository.clusterLabelOverrides(), isEmpty);
  });
}
