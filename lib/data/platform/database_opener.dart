import 'package:drift_flutter/drift_flutter.dart';

import '../db/app_database.dart';

/// Opens the local Drift vault.
///
/// - Android/native: a SQLite file in the app documents directory via
///   `drift_flutter` (no hardcoded paths).
/// - Web: WASM SQLite using locally vendored `web/sqlite3.wasm` and
///   `web/drift_worker.js` (browser cache/view, never a CDN).
AppDatabase openAppDatabase() {
  return AppDatabase(
    driftDatabase(
      name: 'driftline',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    ),
  );
}
