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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 2;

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
            },
          ),
        );
        await m.createTable(clusterLabels);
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
