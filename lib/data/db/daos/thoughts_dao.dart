import 'package:drift/drift.dart';

import '../app_database.dart';

class ThoughtsDao {
  ThoughtsDao(this.db);

  final AppDatabase db;

  Future<ThoughtRow?> findThought(String id) {
    return (db.select(
      db.thoughts,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<ThoughtRow>> listThoughts({
    DateTime? since,
    DateTime? until,
    bool includeDeleted = false,
  }) {
    final query = db.select(db.thoughts);
    if (!includeDeleted) {
      query.where((t) => t.isDeleted.equals(false));
    }
    if (since != null) {
      query.where((t) => t.createdAt.isBiggerOrEqualValue(since.toUtc()));
    }
    if (until != null) {
      query.where((t) => t.createdAt.isSmallerOrEqualValue(until.toUtc()));
    }
    query.orderBy([
      (t) => OrderingTerm.asc(t.createdAt),
      (t) => OrderingTerm.asc(t.id),
    ]);
    return query.get();
  }

  Future<int> countActiveThoughts() async {
    final count = db.thoughts.id.count();
    final query = db.selectOnly(db.thoughts)
      ..addColumns([count])
      ..where(db.thoughts.isDeleted.equals(false));
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  Future<void> insertThought(ThoughtsCompanion row) =>
      db.into(db.thoughts).insert(row);

  Future<void> updateThought(String id, ThoughtsCompanion row) async {
    await (db.update(db.thoughts)..where((t) => t.id.equals(id))).write(row);
  }

  Future<void> insertPulse(VentPulsesCompanion row) =>
      db.into(db.ventPulses).insert(row, mode: InsertMode.insertOrReplace);

  Future<VentPulseRow?> findPulse(String thoughtId) {
    return (db.select(
      db.ventPulses,
    )..where((p) => p.thoughtId.equals(thoughtId))).getSingleOrNull();
  }

  Future<Map<String, VentPulseRow>> allPulses() async {
    final rows = await db.select(db.ventPulses).get();
    return {for (final row in rows) row.thoughtId: row};
  }

  Future<void> insertSealed(SealedVentTextsCompanion row) =>
      db.into(db.sealedVentTexts).insert(row, mode: InsertMode.insertOrReplace);

  Future<SealedVentTextRow?> findSealed(String thoughtId) {
    return (db.select(
      db.sealedVentTexts,
    )..where((s) => s.thoughtId.equals(thoughtId))).getSingleOrNull();
  }
}
