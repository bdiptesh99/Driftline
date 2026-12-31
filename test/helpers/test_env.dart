import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:driftline/core/clock.dart';
import 'package:driftline/data/db/app_database.dart';
import 'package:driftline/data/repositories/edge_repository.dart';
import 'package:driftline/data/repositories/thought_repository.dart';
import 'package:driftline/inference/inference_service.dart';

final DateTime fixedNow = DateTime.utc(2026, 12, 29, 12);

AppDatabase openMemoryDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

class TestEnv {
  TestEnv({DateTime? now}) : clock = FixedClock(now ?? fixedNow) {
    db = openMemoryDatabase();
    thoughts = ThoughtRepository(db, clock);
    edges = EdgeRepository(db, clock);
    inference = InferenceService(
      thoughts: thoughts,
      edges: edges,
      clock: clock,
    );
  }

  final FixedClock clock;
  late final AppDatabase db;
  late final ThoughtRepository thoughts;
  late final EdgeRepository edges;
  late final InferenceService inference;

  Future<void> close() => db.close();
}

String readFixtureJson() =>
    File('fixtures/phase1_demo.json').readAsStringSync();

const String schemaV3FixturePath =
    'assets/fixtures/phase1_schema_v3_sample.jsonl';

/// Reads the synthetic 19-thought schema v3 JSONL fixture. Pass
/// `tombstones: false` to clone it with `is_deleted` cleared.
String readSchemaV3FixtureJsonl({bool tombstones = true}) {
  final raw = File(schemaV3FixturePath).readAsStringSync();
  if (tombstones) return raw;
  return raw.replaceAll('"is_deleted":true', '"is_deleted":false');
}

/// Dumps every table/column so tests can prove secret text was not persisted.
Future<String> dumpDatabase(AppDatabase db) async {
  final tables = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%'",
      )
      .get();
  final buffer = StringBuffer();
  for (final table in tables) {
    final name = table.read<String>('name');
    final rows = await db.customSelect('SELECT * FROM "$name"').get();
    for (final row in rows) {
      buffer.writeln('$name: ${row.data}');
    }
  }
  return buffer.toString();
}

QueryExecutor memoryExecutor() => NativeDatabase.memory();
