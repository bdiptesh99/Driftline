import 'package:drift/drift.dart';

import '../app_database.dart';

class DerivedDao {
  DerivedDao(this.db);

  final AppDatabase db;

  Future<ThoughtDerivedData?> findDerived(String thoughtId) {
    return (db.select(
      db.thoughtDerived,
    )..where((d) => d.thoughtId.equals(thoughtId))).getSingleOrNull();
  }

  Future<Map<String, ThoughtDerivedData>> allDerived() async {
    final rows = await db.select(db.thoughtDerived).get();
    return {for (final row in rows) row.thoughtId: row};
  }

  Future<void> insertDerived(ThoughtDerivedCompanion row) =>
      db.into(db.thoughtDerived).insert(row);

  Future<void> upsertDerived(ThoughtDerivedCompanion row) =>
      db.into(db.thoughtDerived).insertOnConflictUpdate(row);

  Future<void> updateDerived(
    String thoughtId,
    ThoughtDerivedCompanion row,
  ) async {
    await (db.update(
      db.thoughtDerived,
    )..where((d) => d.thoughtId.equals(thoughtId))).write(row);
  }

  Future<void> replaceEmbeddingsForModel({
    required String modelName,
    required String embeddingVersion,
    required List<ThoughtEmbeddingsCompanion> rows,
  }) async {
    await db.transaction(() async {
      // Replace the active model's rows and drop obsolete derived embeddings
      // from older model names/versions so re-embedding stays bounded.
      await (db.delete(db.thoughtEmbeddings)..where(
            (e) =>
                e.modelName.equals(modelName) &
                e.embeddingVersion.equals(embeddingVersion),
          ))
          .go();
      await (db.delete(db.thoughtEmbeddings)..where(
            (e) =>
                e.modelName.equals(modelName).not() |
                e.embeddingVersion.equals(embeddingVersion).not(),
          ))
          .go();
      if (rows.isNotEmpty) {
        await db.batch((batch) {
          batch.insertAll(db.thoughtEmbeddings, rows);
        });
      }
    });
  }

  Future<void> upsertEmbeddings(List<ThoughtEmbeddingsCompanion> rows) async {
    if (rows.isEmpty) return;
    await db.batch((batch) {
      batch.insertAll(
        db.thoughtEmbeddings,
        rows,
        mode: InsertMode.insertOrReplace,
      );
    });
  }

  Future<void> deleteOtherEmbeddings({
    required String modelName,
    required String embeddingVersion,
  }) async {
    await (db.delete(db.thoughtEmbeddings)..where(
          (e) =>
              e.modelName.equals(modelName).not() |
              e.embeddingVersion.equals(embeddingVersion).not(),
        ))
        .go();
  }

  Future<void> deleteEmbeddingsForThoughtIds(
    Iterable<String> thoughtIds,
  ) async {
    final ids = thoughtIds.toList();
    if (ids.isEmpty) return;
    await (db.delete(
      db.thoughtEmbeddings,
    )..where((e) => e.thoughtId.isIn(ids))).go();
  }

  Future<List<ThoughtEmbeddingRow>> listEmbeddings({
    String? modelName,
    String? embeddingVersion,
  }) {
    final query = db.select(db.thoughtEmbeddings);
    if (modelName != null) {
      query.where((e) => e.modelName.equals(modelName));
    }
    if (embeddingVersion != null) {
      query.where((e) => e.embeddingVersion.equals(embeddingVersion));
    }
    return query.get();
  }

  Future<String?> getSetting(String key) async {
    final row = await (db.select(
      db.appSettings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) => db
      .into(db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion(key: Value(key), value: Value(value)),
      );
}
