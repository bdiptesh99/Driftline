# Driftline

A local-first personal thought repository, inference engine, and interactive 30-day mindspace visualizer. Capture unstructured thoughts with zero friction, map inferred connections and trajectories, trace how fragments crystallize into decisions, and view emotional regulation patterns when your mind feels foggy.

**Download:** [Get the latest release](https://github.com/bdiptesh99/Driftline/releases/latest).

## Status

Driftline is a **Flutter-first** Phase 1.5 app:

- **Android** - primary pocket capture + review target; signed release APKs are built by GitHub Actions and published on the [latest release page](https://github.com/bdiptesh99/Driftline/releases/latest). Local APK builds can follow `docs/flutter-pivot-plan.md` §6.
- **Web** - PC browser observatory from the same Flutter codebase, verified in Chrome with zero external runtime requests.
- **Local-first SQLite via Drift** (schema v3; `sqlite3_flutter_libs` on Android; locally vendored SQLite WASM + `drift_worker.js` in `web/` for browser IndexedDB/OPFS as a cache/view, not the sole vault).
- **On-device inference** - local multilingual ONNX sentence embeddings (`paraphrase-multilingual-MiniLM-L12-v2`) with deterministic TF-IDF/rule-based fallback when the model is absent; model binaries stay machine-local and are never committed. Optional LLM classification remains no-op by default.
- **Unified emotions** - one 8-value raw-emotion vocabulary (`Anxious`, `Frustrated`, `Drained`, `Sad`, `Neutral`, `Calm`, `Clear`, `Energized`) with zero-shot inference, heuristic fallback, and protected manual overrides.
- **Blind-Until-Reviewed Categorization** - algorithmic state/emotion guesses stay non-authoritative in the lens views; the quiet inspector records explicit review choices, and `review_status = reviewed` is the authoritative check.
- **Overthinking Toolkit** - Park + Daily Unpack Window, 24-hour Loop Detection card, Ground This micro-prompt, and 7-Day Lookback with Trajectory markers. All are quiet, opt-in, notification-free, and modal-free.
- **Headspace 3D** - lightweight `Matrix4` projection + `CustomPainter` bubbles (no WebView, no `flutter_scene` dependency).
- **JSONL sync** - schema v3 bundle export/import merged by UUID + `content_hash`, backward-compatible with v1/v2 bundles; vent privacy is preserved.
- **60-Second Guardrail** - capture remains zero-friction, every toolkit interaction is optional and inline, and the app can be opened, used, and closed within 60 seconds without setup, streaks, or push notifications.

The original Python/FastAPI prototype is archived under `archive/python-prototype/` for reference and is not part of the runtime path. The active Phase 1.5 spec is `docs/phase1.5-upgrade-plan.md`.

## Core Product Rules

- **Capture:** one append-only, zero-friction open-canvas input (no upfront folders/tags), optional 1-tap Mood override, opt-in single-mode Vent flag (off by default).
- **Vent:** one unified single-mode Vent. Release stores only a `{timestamp, emotion, intensity_boost}` pulse and never stores, shows, exports, or syncs literal vent text. Legacy `sealed_vent_text` rows stay dormant locally for zero data loss.
- **Blind-Until-Reviewed Categorization:** inferred state/emotion are guesses (`inferred_*`); unreviewed thoughts render neutrally across lenses. The quiet inspector review writes authoritative `user_state` / `user_emotion`, marks `review_status = reviewed`, and records `reviewed_at`. An emotion-only review may leave state inferred.
- **States:** `Spark` (default low-confidence), `Tension`, `Anchor`, `Decision`; explicit review choices are never overwritten by inference.
- **Edges:** `Echoes`, `Pulls toward`, `Rubs against`, `Steadies` - inference only creates/updates suggestions. Accept/Dismiss live only in the quiet inspector/drawer; accepted/dismissed decisions are sticky and rejected edges never render in lenses.
- **Overthinking Toolkit:** optional `Park` with a Daily Unpack Window (default `18:30` local) and calm `Unpack (N)` pill; Loop Detection quiet card with 24h Next Step/snooze; inspector `Ground this` for reviewed Tension thoughts creating a reviewed Anchor + accepted Steadies edge; 7-Day Lookback card for old heavy Tension clusters/thoughts with persisted `Faded` / `Still active` / `Resolved` outcomes and Trajectory reflections.
- **Lenses (30-day):** Gravity, Trajectory, Temperature, Headspace 3D bubble field, with parked/faded thoughts excluded from active views.
- **Identity:** UUID v4 primary IDs, SHA-1 `content_hash`, UTC `created_at`/`updated_at` tombstones, `source`, raw/derived separation.
- **Sync (schema v3):** JSONL bundle export/import merged by UUID + `content_hash`; accepts v1/v2 bundles, syncs review/park metadata and toolkit state, and never exports literal vent text.
- **Nudges:** strictly opt-in, shared max one subtle Lens card per session, no push notifications, modals, scores, or streaks. The 60-Second Guardrail keeps every interaction one-tap, inline, and dismissible.

## Repository Layout

```text
AGENTS.md                         Agent guidance: stack, rules, commands, guardrails
README.md                         This file
pubspec.yaml / pubspec.lock       Flutter dependencies (Phase 1 resolved)
lib/                              Flutter app (app, core, data, domain, inference, lenses, features, sync)
test/                             Unit, repository, inference, lens, sync, nudge, and widget tests
assets/fixtures/                  Synthetic fixture + sample JSONL sync bundle (committed)
assets/fonts/                     Bundled Roboto fonts + Apache 2.0 license (no font CDN)
web/                              Flutter Web shell, vendored drift_worker.js + sqlite3.wasm, MANIFEST.md
android/                          Generated Android shell audited for com.driftline.app (Track B)
docs/flutter-pivot-plan.md        Approved Phase 1 plan, resolved decisions, status, Android SDK steps
docs/phase1.5-upgrade-plan.md     Active Phase 1.5 spec, toolkit slices, verification results
docs/phase1-inference-reference.md  Deterministic v0 state/edge/cluster/lens scoring notes
scripts/fetch_embedding_model.ps1 Local ONNX model fetch into git-ignored assets/models/
fixtures/phase1_demo.json         Synthetic 30-day fixture (source copied to assets/fixtures/)
archive/python-prototype/         Archived Phase 1 Python/FastAPI prototype (not runtime)
```

## Commands

Requires Flutter 3.50.4 / Dart 3.14.4.

```powershell
flutter pub get
dart run build_runner build          # regenerate Drift code after schema changes
dart format .
flutter analyze
flutter test

# Web (use --no-web-resources-cdn so CanvasKit is local, not fetched from gstatic)
flutter run -d chrome --no-web-resources-cdn
flutter build web --release --no-web-resources-cdn

# Optional local ONNX embedding model (downloads into git-ignored assets/models/)
powershell -ExecutionPolicy Bypass -File scripts/fetch_embedding_model.ps1

# Android (after the manual SDK setup in docs/flutter-pivot-plan.md §6)
flutter run -d <device-id>
flutter build apk --release
flutter install
```

The Web build is self-contained: Roboto is bundled as an app font so Flutter does not fetch a fallback font from `fonts.gstatic.com`, and `--no-web-resources-cdn` keeps CanvasKit local. See `web/MANIFEST.md` for vendored asset provenance and hashes.

Archived Python prototype (reference only; requires the local `.venv` and installing `archive/python-prototype` editable if needed):

```powershell
.\.venv\Scripts\python -m pytest -q archive\python-prototype\tests
.\.venv\Scripts\python -m ruff check archive\python-prototype\src archive\python-prototype\tests archive\python-prototype\scripts
```

## Local-only paths (git-ignored)

`data/`, `*.db*`, `*.sqlite*`, `.env*` except `.env.example`, personal `*.jsonl` exports (the synthetic `assets/fixtures/*.jsonl` sample is the tracked exception), `exports/`, `personal/`, `backups/`, IDE/OS files, `IDEA.md`.

## Privacy

Thoughts are sensitive personal data. Only synthetic fixtures belong in Git. Never commit local databases, `.env` files, credentials, personal JSONL exports, or machine-specific paths. The app makes no runtime network calls by default. See `AGENTS.md` and `.gitignore`.
