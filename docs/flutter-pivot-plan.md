# Flutter Pivot Plan — Phase 1

Status: **Approved — Track A implemented and verified; Track B audit complete, Android APK build pending manual SDK setup.**

Implementation snapshot (2026-12-29):
- Flutter-first scaffold, Drift schema + generated code, deterministic Phase 1 inference, four lenses, Capture/Lens UI, quiet inspector, settings/nudges, and JSONL sync are implemented on `main` (uncommitted).
- `flutter analyze` is clean and the full `flutter test` suite passes (unit, repository, inference, lens, sync, nudge, widget tests).
- Web build verified in Chrome with zero external runtime requests: CanvasKit is bundled locally and Roboto is bundled as an app font; `build web` must pass `--no-web-resources-cdn` (see §5).
- Track B: generated `android/` config audited only (no Gradle/SDK changes made); APK build awaits the manual Android SDK steps in §6.

## 1. Target & Scope

- Flutter (Dart) app from one codebase: **Android** (primary pocket capture/review) and **Web** (PC observatory).
- Two sections: **Capture** (append-only input, optional 1–5 temperature unset by default, opt-in vent off by default) and **Lens** (30-day observatory: Gravity, Trajectory, Temperature, Headspace).
- Local-first storage via Drift/SQLite. Deterministic Phase 1 inference (fixture-backed/TF-IDF fallback) behind an embeddings adapter with `model_name` + `embedding_version`. No runtime network calls, no paid cloud dependency, no CDN.
- Headspace 3D via lightweight `Matrix4` projection + `CustomPainter` bubbles (depth-sorted radial gradients, drag orbit, wheel/pinch zoom, raycast hit-testing, focus/dimming). No WebView. `flutter_scene` can be evaluated later behind a renderer interface if needed.

## 2. `lib/` Layout

```text
lib/
  main.dart                          # bootstrap DB, inference, app
  app/
    driftline_app.dart               # MaterialApp, responsive two-section shell
    theme.dart                       # calm dark palette, typography, motion tokens
  core/
    clock.dart                       # injectable UTC clock
    ids.dart                         # UUID v4 + SHA-1 content_hash (normalized)
    formatting.dart                  # state/edge/temperature/date labels
  domain/
    thought.dart                     # Thought, ThoughtState, StateOrigin, source
    vent.dart                        # VentMode (none/burn/seal), VentPulse
    edge.dart                        # Edge, EdgeKind, EdgeStatus, evidence
    lens_models.dart                 # Gravity/Trajectory/Temperature/Headspace DTOs
  data/
    db/
      tables.dart                    # Drift tables
      app_database.dart              # @DriftDatabase + migrations (generated .g.dart)
      conversions.dart               # enums, UTC converters, JSON codecs
      daos/
        thoughts_dao.dart
        edges_dao.dart
        derived_dao.dart             # state/temperature/embeddings/settings
    repositories/
      thought_repository.dart        # capture, window queries, soft delete, vent burn/seal
      edge_repository.dart           # suggestion upsert only; accept/reject
      lens_repository.dart           # load raw + derived for projections
    sync/
      jsonl_codec.dart               # bundle encode/decode/validate
      bundle_merger.dart             # merge rules (UUID + content_hash, tombstones)
    platform/
      database_opener.dart           # native (Android) vs web WASM opener
  inference/
    embeddings_adapter.dart          # abstract: modelName, embeddingVersion, embed()
    deterministic_embeddings.dart    # Phase 1 TF-IDF fallback (no network)
    onnx_embeddings_adapter.dart     # interface/stub for future local ONNX model
    llm_classifier.dart              # optional classifier + NoOpClassifier
    state_classifier.dart            # cue-word classifier (see docs/phase1-inference-reference.md)
    similarity.dart                  # cosine, shared terms, recency decay
    edge_rules.dart                  # Echoes/Pulls toward/Rubs against/Steadies
    clustering.dart                  # centroid greedy clustering (threshold 0.20)
    inference_service.dart           # orchestrates capture -> derived rows + suggestions
  lenses/
    window.dart                      # 30-day window helpers
    gravity_lens.dart                # top 6 clusters, brightness/recency, muted count
    trajectory_lens.dart             # lanes, edges, decisions, events
    temperature_lens.dart            # user/inferred temp, anchors, fog loops, vent boost
    headspace_lens.dart              # deterministic 3D positions, jitter, bridges, weights
  features/
    capture/
      capture_section.dart           # input, optional temp scale, vent toggle/mode
      capture_controller.dart
    lens/
      lens_section.dart              # observatory shell + lens tabs
      lens_controller.dart
      widgets/
        gravity_view.dart            # CustomPainter soft cloud field
        trajectory_view.dart         # CustomPainter timeline river
        temperature_view.dart        # CustomPainter glow + anchor/fog cards
        headspace_view.dart          # Matrix4 + CustomPainter 3D bubbles
    inspector/
      inspector_sheet.dart           # quiet drawer/bottom sheet for thought/cluster/edge
      edge_actions.dart              # Accept/Dismiss only here
      state_override.dart            # state pills; user origin protected
    nudges/
      nudge_policy.dart              # opt-in, <=1 subtle prompt/session, no modals
  fixtures/
    fixture_loader.dart              # seeds synthetic fixture when DB empty
assets/fixtures/
  phase1_demo.json                   # copied from root fixtures/ (synthetic)
  phase1_bundle_sample.jsonl         # synthetic JSONL round-trip fixture
test/
  core/ domain/ data/ inference/ lenses/ features/ sync/  (mirrors lib/)
```

**Presentation/state:** built-in `ChangeNotifier` controllers + `ListenableBuilder` / `InheritedNotifier`; no extra state-management or routing package in Phase 1. One responsive shell: stacked on narrow phone widths, two-column on desktop Web (≥1040 px, mirroring the prototype).

**Implemented layout note:** the shipped tree follows this structure with consolidated files (`features/capture/capture_panel.dart`, `features/lens/lens_panel.dart`, `features/inspector/inspector_drawer.dart`, `features/settings/settings_dialog.dart`) and adds `lenses/headspace_projection.dart` for projection/raycast hit-testing. Tests mirror `lib/` under `test/`.

## 3. Storage (Drift / SQLite)

Raw/append-only vault is separated from derived rows. All timestamps UTC, stored by Drift as `DateTime` (JSONL uses ISO-8601 UTC). UUIDs are v4 uppercase/lowercase-normalized strings; `content_hash` = SHA-1 hex of `casefold(collapse_whitespace(trim(content)))`.

### Tables

| Table | Columns (key points) |
|---|---|
| `thoughts` | `id TEXT PK` (UUID), `content TEXT NULL` (NULL for burned/sealed vent), `content_hash TEXT NULL`, `created_at`, `updated_at`, `is_deleted INTEGER NOT NULL DEFAULT 0`, `source TEXT NOT NULL` (`capture\|import\|fixture`), `temperature INTEGER NULL CHECK 1..5`, `vent_mode TEXT NOT NULL DEFAULT 'none'` (`none\|burn\|seal`) |
| `vent_pulses` | `thought_id TEXT PK FK thoughts(id)`, `pulse_at`, `emotion TEXT NOT NULL`, `intensity_boost REAL NOT NULL` — the `{timestamp, emotion, intensity_boost}` pulse. For burn: no literal text anywhere. |
| `sealed_vent_text` | `thought_id TEXT PK FK`, `sealed_content TEXT NOT NULL`, `content_hash TEXT NOT NULL`, `sealed_at` — hidden layer; excluded from normal queries, inspector, lenses, and export. |
| `thought_derived` | `thought_id TEXT PK FK`, `state TEXT NOT NULL` (`spark\|tension\|anchor\|decision`), `state_origin TEXT NOT NULL` (`inferred\|user`), `state_confidence REAL NULL`, `inferred_temperature REAL NULL`, `inference_version TEXT NOT NULL`, `updated_at` |
| `thought_embeddings` | `thought_id`, `model_name`, `embedding_version`, `dimensions`, `vector BLOB` (Float32), `created_at`; PK `(thought_id, model_name, embedding_version)` |
| `edges` | `id TEXT PK` (UUID), `from_thought_id`, `to_thought_id`, `kind` (`echoes\|pulls_toward\|rubs_against\|steadies`), `status` (`suggested\|accepted\|rejected`), `method`, `confidence REAL`, `inference_version`, `reason`, `evidence_json`, `created_at`, `updated_at`, `decided_at NULL`, `is_deleted INTEGER NOT NULL DEFAULT 0`; CHECK `from != to`; UNIQUE `(from_thought_id, to_thought_id, kind)` |
| `app_settings` | `key TEXT PK`, `value TEXT NOT NULL` — schema-adjacent prefs (`nudges_opt_in=false`, `llm_enabled=false`, sync metadata, etc.) |

Indexes: `thoughts(created_at)`, `thoughts(is_deleted)`, `edges(from_thought_id)`, `edges(to_thought_id)`, `edges(status)`, `thought_derived(state)`.

### Behavioral guarantees
- **Vent burn:** literal text never reaches SQLite; only pulse metadata (`emotion`, `intensity_boost`, timestamp) is stored. Temperature lens adds `intensity_boost` to glow for that pulse.
- **Vent seal:** literal text only in hidden `sealed_vent_text`; normal repository queries return no content; UI shows a sealed marker/pulse; no export of sealed text.
- **State overrides:** `thought_derived.state_origin='user'` rows are never overwritten by inference; inference only updates rows where origin is `inferred`.
- **Edges:** inference upserts only when existing status is `suggested`; accepted/rejected edges are sticky. Rejected edges never appear in lenses. Accept/Dismiss exists only in the inspector.
- **Tombstones:** `is_deleted=1` hides rows from lenses/inspector lists; merged with `updated_at` last-write-wins on import.
- **Headless derived rows:** `thought_embeddings` and lens projections are rebuildable; export excludes them.

### Platform storage
- **Android:** `NativeDatabase` in app-support directory via `sqlite3_flutter_libs` + `path_provider` (no hardcoded paths).
- **Web:** `WasmDatabase.open` with locally vendored `web/sqlite3.wasm` + `web/drift_worker.js` (documented in a vendor manifest; no CDN). Treated as cache/view; UI notes the Android app as the vault, with JSONL bundle export/import for backup/transfer.

## 4. Phase 1 JSONL Bundle Format

UTF-8, newline-delimited JSON, deterministic ordering. One bundle file per export/backup.

```jsonl
{"type":"bundle_header","schema_version":1,"exported_at":"2026-12-29T12:00:00Z","inference_version":"v0-rules-1","generator":"driftline-flutter-phase1"}
{"type":"thought","id":"<uuid>","content":"...","content_hash":"<sha1>","created_at":"...Z","updated_at":"...Z","is_deleted":false,"source":"capture","temperature":null,"vent_mode":"none"}
{"type":"vent_pulse","thought_id":"<uuid>","pulse_at":"...Z","emotion":"heavy","intensity_boost":0.6}
{"type":"thought_state","thought_id":"<uuid>","state":"tension","state_origin":"user","state_confidence":null,"inferred_temperature":2.0,"inference_version":"v0-rules-1","updated_at":"...Z"}
{"type":"edge","id":"<uuid>","from_thought_id":"<uuid>","to_thought_id":"<uuid>","kind":"pulls_toward","status":"suggested","method":"rule","confidence":0.64,"inference_version":"v0-rules-1","reason":"...","evidence":{},"created_at":"...Z","updated_at":"...Z","decided_at":null,"is_deleted":false}
{"type":"bundle_footer","thought_count":19,"edge_count":11}
```

Rules:
- **Vent privacy:** `vent_mode` `burn` never has literal text anywhere. Bundles for vented thoughts (`burn` or `seal`) omit `content` and `content_hash`; they carry only the `thought` stub (`vent_mode`, timestamps, etc.) + `vent_pulse`. Import rejects/ignores any unexpected `content` on burn/seal lines. Sealed text never exports.
- **Excluded from bundle:** `thought_embeddings`, cluster/lens projections, `sealed_vent_text`. Importers mark embeddings dirty and recompute locally.
- **Merge (UUID + `content_hash`):**
  1. Match `thought` by `id`. If id exists and `content_hash` matches (or both null for same vent id): idempotent; apply newer `updated_at` tombstone/metadata only; never change raw `content`/`content_hash`.
  2. If id is new but a non-vent active thought with the same `content_hash` already exists: treat as duplicate capture — skip insert, record alias `incoming_id -> existing_id`, remap bundle edges to the existing id.
  3. If id exists with a different `content_hash`: conflict — keep local raw row, report conflict, do not overwrite.
  4. `vent_pulse` merged by `thought_id`; `thought_state` imported only when `state_origin='user'` (newer `updated_at` wins); inferred state/temperature recomputed locally.
  5. `edge` upsert by `id` or `(from, to, kind)`: accepted/rejected decisions are sticky (never regress to `suggested`); if both sides decided differently, newest `decided_at` wins; `suggested` updates only while local edge is still `suggested`.
  6. Tombstones: newest `updated_at` decides `is_deleted`.
- **Fixture loader:** `assets/fixtures/phase1_demo.json` seeds the DB on first run (empty DB + synthetic `source='fixture'`, `days_ago` mapped relative to injectable clock), producing the same demo state as the Python prototype (19 thoughts, 5 clusters, 11 suggested edges, 2 decisions, 1 anchor cluster, 2 fog loops, 1 Headspace bridge). `fixtures/phase1_demo.json` stays at repo root as the single source; scaffold copies it into `assets/fixtures/`.

## 5. Resolved `pubspec.yaml`

The authoritative dependencies are in the repo-root `pubspec.yaml` / `pubspec.lock`; this reflects the resolved Phase 1 set (Flutter 3.50.4 / Dart 3.14.4):

```yaml
name: driftline
description: Local-first thought repository, inference engine, and 30-day mindspace observatory.
publish_to: 'none'
version: 0.1.0+1

environment:
  sdk: ^3.14.4

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  material_ui: ^1.1.0
  drift: ^2.24.0          # resolved 2.36.0
  drift_flutter: ^0.3.1
  sqlite3: ^3.9.4
  sqlite3_flutter_libs: ^0.6.0+eol
  uuid: ^4.5.1
  crypto: ^3.0.6
  vector_math: ^2.1.4
  path_provider: ^2.1.5
  path: ^1.9.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  build_runner: ^2.4.13
  drift_dev: ^2.24.0

flutter:
  uses-material-design: true
  assets:
    - assets/fixtures/phase1_demo.json
    - assets/fixtures/phase1_bundle_sample.jsonl
  fonts:
    - family: Roboto
      fonts:
        - asset: assets/fonts/Roboto-Regular.ttf
          weight: 400
        - asset: assets/fonts/Roboto-Medium.ttf
          weight: 500
        - asset: assets/fonts/Roboto-Bold.ttf
          weight: 700
```

Notes:
- `drift_flutter` handles native DB file placement; explicit `sqlite3_flutter_libs`/`sqlite3`/`path_provider`/`path` support Android native + Web WASM.
- `material_ui` is the Material 3 widget library for Flutter 3.50 (the framework deprecated importing `package:flutter/material.dart`); all app/test imports use `package:material_ui/material_ui.dart`.
- Roboto is bundled locally (Apache 2.0 license in `assets/fonts/ROBOTO_LICENSE.txt`) and set as the theme font. CanvasKit otherwise fetches Roboto fallback from `fonts.gstatic.com` at runtime.
- Web resources: vendor `web/sqlite3.wasm` + `web/drift_worker.js` (see `web/MANIFEST.md`) and build with `flutter build web --release --no-web-resources-cdn` so CanvasKit is served locally with no CDN request.
- No `flutter_scene` dependency in Phase 1 (lightweight `Matrix4` + `CustomPainter` chosen and implemented).
- No network/LLM packages; no `google_fonts`; no runtime CDN/font fetch.

## 6. Exact `android/` & Scaffold Changes

Scaffold command (in-place at repo root, preserving existing docs/archive):

```powershell
flutter create --org com.driftline --project-name driftline --platforms=android,web .
```

Applied scaffold changes:
- **Generated shell:** `lib/main.dart`, `test/widget_test.dart`, `android/**`, `web/**`, `analysis_options.yaml`, `pubspec.lock` (commit lock for app), root `.metadata`.
- **`android/app/build.gradle.kts`:** set namespace/applicationId `com.driftline.app` (approved; patch from the generated `com.driftline.driftline` default and move `MainActivity.kt` to package `com.driftline.app`), set `minSdk = 23` (required for SQLite libs/modern Drift), use Flutter-provided `compileSdk`/`targetSdk`/`ndkVersion`, Java/Kotlin toolchain defaults.
- **`android/app/src/main/AndroidManifest.xml`:** `android:label="Driftline"`; no `INTERNET` permission in the release manifest (local-first; debug/profile Flutter manifests keep dev-only network as generated).
- **`android/settings.gradle.kts`, `android/build.gradle.kts`, `android/gradle.properties`, `android/gradle/wrapper/*`:** keep Flutter-generated plugin/AGP/Gradle versions and standard JVM args; no machine paths; only adjust if `flutter build apk` requires a plugin-compatible version.
- **Never committed:** `android/local.properties` (Flutter SDK/SDK paths), `android/.gradle/`, keystores/`key.properties` — already covered by root `.gitignore`.
- **`web/`:** generated `index.html`, `manifest.json` (name Driftline, theme color aligned to palette), local icons; add vendored `web/sqlite3.wasm` and `web/drift_worker.js` (documented in a vendor manifest with source/version/hash). No CDN references.
- **Signing:** debug builds only in Phase 1; release signing deferred.
- **Scaffold guardrail:** if `flutter create .` touches root `README.md`, `.gitignore`, or `AGENTS.md`, restore those files (we keep the repo-level ones).

### Environment readiness (from `flutter doctor`)
- Flutter **3.50.4 stable** (Dart 3.14.4) is installed and available on PATH; `flutter doctor` confirms Flutter is green.
- Chrome is green; Web target is ready.
- Connected devices include an Android phone (Android 12, API 31), Chrome, Edge, and Windows.
- **Android toolchain X:** only `cmdline-tools` is missing; Flutter currently detects the Android SDK directory as the WinGet `Google.PlatformTools` package directory (`platform-tools`/adb only — no `build-tools` or `platforms` found). `ANDROID_HOME` / `ANDROID_SDK_ROOT` are not set.
- **Visual Studio X:** Windows desktop C++ workload missing; not needed for Android + Web targets.
- JDK 27 is installed and `JAVA_HOME` is configured in the user environment (the shell used for `flutter doctor` had a stale PATH); Gradle/JDK alignment will be checked once `cmdline-tools` is available.

### Exact steps to clear Android toolchain blockers (Track B, manual, no machine paths committed)
1. **Install Android command-line tools:** download "Command line tools only" for Windows, extract so `sdkmanager.bat` lives under `%LOCALAPPDATA%\Android\Sdk\cmdline-tools\latest\bin\sdkmanager.bat` (the version directory must be named `latest`).
2. Set user env `ANDROID_HOME=%LOCALAPPDATA%\Android\Sdk` (and `ANDROID_SDK_ROOT` to the same); add `%ANDROID_HOME%\cmdline-tools\latest\bin` and `%ANDROID_HOME%\platform-tools` to `PATH`; open a new shell.
3. Accept licenses and install packages (versions matching `flutter doctor -v` / generated Gradle config, e.g.):
   ```powershell
   sdkmanager --licenses
   flutter doctor --android-licenses
   sdkmanager "platform-tools" "platforms;android-35" "build-tools;35.0.0"
   ```
4. Verify: `flutter doctor -v` → Flutter, Android toolchain, and Chrome all green. (`android/local.properties` will be generated locally; never commit it.)
5. If Gradle reports a JDK compatibility issue, align Gradle/AGP or `JAVA_HOME`; no JDK changes are made by this repository.

### Track B audit result

- `android/app/build.gradle.kts`: namespace/applicationId `com.driftline.app`, `minSdk = 23`, Flutter-provided compile/target SDK, Java/Kotlin 17; release build uses debug signing for Phase 1 (release signing deferred).
- `android/app/src/main/AndroidManifest.xml`: `android:label="Driftline"`; **no `INTERNET` permission** in the release manifest. `src/debug` and `src/profile` keep Flutter's dev-only `INTERNET` permission for hot reload/observatory.
- `MainActivity.kt`: package `com.driftline.app`, plain `FlutterActivity`.
- No machine paths, secrets, or keystores in tracked Android files (`android/local.properties`, `.gradle/`, wrapper scripts/jar, IDE `*.iml`, and `GeneratedPluginRegistrant.java` are ignored by the generated `android/.gitignore`/root ignores).
- No Android SDK/env/Gradle changes were made; `flutter build apk` has not been run because `cmdline-tools` and the SDK packages are still absent locally.

## 7. Build Order & Status

1. **Track A - Web-first scaffold & core (done):** scaffold Flutter, add dependencies/assets, Drift tables + generated code (`dart run build_runner build`), deterministic inference + clustering + lens projections with tests ported from `docs/phase1-inference-reference.md` and `fixtures/phase1_demo.json`.
2. **Track A - UI (done):** two-section Capture + Lens shell, capture with optional temperature and opt-in vent (burn = pulse only, seal = hidden layer), fixture loader, four lens views (Gravity/Trajectory/Temperature/Headspace), quiet inspector with Accept/Dismiss + state override, JSONL export/import + tests, nudge policy tests.
3. **Verify (done):** `dart format .`, `flutter analyze`, `flutter test` all green; built Web app verified in Chrome with zero external network requests, fixture rendering, capture, lens switching, inspector, export, and bundle import.
4. **Track B - Android readiness (audit done; build pending):** generated `android/` config audited; clean machine paths/secrets/main-manifest network permission. `flutter doctor` / `flutter build apk` still require the manual SDK setup above.

## 8. Resolved Decisions

1. **Headspace renderer:** lightweight `Matrix4` projection + `CustomPainter` bubbles implemented for Phase 1; no `flutter_scene` dependency. Can be revisited later behind the renderer boundary.
2. **Android application ID:** `com.driftline.app` applied to Gradle namespace/applicationId and `MainActivity.kt`.
3. **Vent UX:** opt-in vent toggle with **Burn** default (stores only `{timestamp, emotion, intensity_boost}`; literal text never stored) and **Seal** (literal text only in hidden `sealed_vent_text`, never shown/exported).
4. **Nudge storage:** opt-in preference persisted in `app_settings` (`nudges_opt_in=false` default); session counter kept in memory only (max 1 subtle prompt/session, no modals).
5. **Android toolchain blocker:** Track A was completed Web-first; Track B is audit + documented manual setup only (per user instruction not to modify the local SDK/environment automatically).
