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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  /// Store timestamps as ISO-8601 UTC text so ordering and UTC roundtrips are
  /// lossless on both native SQLite and web WASM.
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_thoughts_created_at '
        'ON thoughts(created_at)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_thoughts_is_deleted '
        'ON thoughts(is_deleted)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_edges_from '
        'ON edges(from_thought_id)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_edges_to '
        'ON edges(to_thought_id)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_edges_status ON edges(status)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_derived_state '
        'ON thought_derived(state)',
      );
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
