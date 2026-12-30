import 'package:drift/drift.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Thoughts,
    VentPulses,
    SealedVentTexts,
    ThoughtDerived,
    ThoughtEmbeddings,
    Edges,
    AppSettings,
    ClusterLabels,
    LoopSnoozes,
    LookbackCheckIns,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 3;

  /// Store timestamps as ISO-8601 UTC text so ordering and UTC roundtrips are
  /// lossless on both native SQLite and web WASM.
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createIndexes();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.alterTable(
          TableMigration(
            thoughts,
            newColumns: [
              thoughts.emotion,
              thoughts.emotionOrigin,
              thoughts.emotionConfidence,
            ],
            columnTransformer: {
              thoughts.ventMode: const CustomExpression<String>(
                "CASE WHEN vent_mode IN ('burn', 'seal') "
                "THEN 'vent' ELSE vent_mode END",
              ),
              thoughts.emotion: const CustomExpression<String>(
                'CASE temperature '
                "WHEN 1 THEN 'anxious' "
                "WHEN 2 THEN 'drained' "
                "WHEN 3 THEN 'neutral' "
                "WHEN 4 THEN 'calm' "
                "WHEN 5 THEN 'energized' "
                "ELSE 'neutral' END",
              ),
              thoughts.emotionOrigin: const CustomExpression<String>(
                "CASE WHEN temperature IS NOT NULL "
                "THEN 'user_override' ELSE 'inferred' END",
              ),
              thoughts.emotionConfidence: const CustomExpression<double>(
                'NULL',
              ),
              // The current (v3) table definition is used to recreate the
              // table, so the v3 columns must be supplied explicitly here;
              // the `from < 3` step below then backfills them.
              thoughts.inferredEmotion: const CustomExpression<String>('NULL'),
              thoughts.inferredState: const CustomExpression<String>('NULL'),
              thoughts.userEmotion: const CustomExpression<String>('NULL'),
              thoughts.userState: const CustomExpression<String>('NULL'),
              thoughts.reviewedAt: const CustomExpression<DateTime>('NULL'),
              thoughts.reviewStatus: const CustomExpression<String>(
                "'unreviewed'",
              ),
              thoughts.parkedUntil: const CustomExpression<DateTime>('NULL'),
              thoughts.parkStatus: const CustomExpression<String>("'none'"),
            },
          ),
        );
        await m.createTable(clusterLabels);
        await _createIndexes();
      }
      if (from < 3) {
        // Zero-data-loss: new columns default to unreviewed / none; existing
        // guesses are split into inferred_* and explicit user overrides are
        // copied into user_* and marked reviewed. Nothing is deleted.
        await m.alterTable(
          TableMigration(
            thoughts,
            newColumns: [
              thoughts.inferredEmotion,
              thoughts.inferredState,
              thoughts.userEmotion,
              thoughts.userState,
              thoughts.reviewedAt,
              thoughts.reviewStatus,
              thoughts.parkedUntil,
              thoughts.parkStatus,
            ],
          ),
        );
        await customStatement(
          "UPDATE thoughts SET inferred_emotion = emotion "
          "WHERE emotion_origin = 'inferred' AND emotion IS NOT NULL",
        );
        await customStatement(
          "UPDATE thoughts SET user_emotion = emotion "
          "WHERE emotion_origin = 'user_override' AND emotion IS NOT NULL",
        );
        await customStatement(
          'UPDATE thoughts SET inferred_state = ('
          'SELECT state FROM thought_derived '
          'WHERE thought_derived.thought_id = thoughts.id) '
          "WHERE EXISTS (SELECT 1 FROM thought_derived "
          "WHERE thought_derived.thought_id = thoughts.id "
          "AND thought_derived.state_origin = 'inferred')",
        );
        await customStatement(
          'UPDATE thoughts SET user_state = ('
          'SELECT state FROM thought_derived '
          'WHERE thought_derived.thought_id = thoughts.id) '
          "WHERE EXISTS (SELECT 1 FROM thought_derived "
          "WHERE thought_derived.thought_id = thoughts.id "
          "AND thought_derived.state_origin = 'user')",
        );
        await customStatement(
          "UPDATE thoughts SET review_status = 'reviewed', "
          'reviewed_at = updated_at '
          "WHERE emotion_origin = 'user_override' OR EXISTS ("
          'SELECT 1 FROM thought_derived '
          'WHERE thought_derived.thought_id = thoughts.id '
          "AND thought_derived.state_origin = 'user')",
        );
        await m.createTable(loopSnoozes);
        await m.createTable(lookbackCheckIns);
        await _createIndexes();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_thoughts_created_at '
      'ON thoughts(created_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_thoughts_is_deleted '
      'ON thoughts(is_deleted)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_edges_from ON edges(from_thought_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_edges_to ON edges(to_thought_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_edges_status ON edges(status)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_derived_state '
      'ON thought_derived(state)',
    );
  }
}
