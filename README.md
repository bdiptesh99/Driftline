# Driftline

A local-first personal thought repository, inference engine, and interactive 30-day mindspace visualizer. Capture unstructured thoughts with zero friction, map inferred connections and trajectories, trace how fragments crystallize into decisions, and view emotional regulation patterns when your mind feels foggy.

## Status

Driftline is a **Flutter-first** Phase 1 app:

- **Android** - primary pocket capture + review target (generated `android/` audited; APK build awaits local Android SDK setup - see `docs/flutter-pivot-plan.md` §6).
- **Web** - PC browser observatory from the same Flutter codebase, verified in Chrome with zero external runtime requests.
- **Local-first SQLite via Drift** (`sqlite3_flutter_libs` on Android; locally vendored SQLite WASM + `drift_worker.js` in `web/` for browser IndexedDB/OPFS as a cache/view, not the sole vault).
- **On-device inference** - deterministic TF-IDF/rule-based embeddings and edge suggestions for Phase 1 behind a local ONNX embeddings adapter interface; optional LLM classifier stays no-op by default.
- **Headspace 3D** - lightweight `Matrix4` projection + `CustomPainter` bubbles (no WebView, no `flutter_scene` dependency in Phase 1).
- **JSONL sync** - export/import bundles merged by UUID + `content_hash`, with vent privacy preserved.
- **Nudges** - strictly opt-in, persisted preference, at most one subtle line per session, no modals or streaks.

The original Python/FastAPI prototype is archived under `archive/python-prototype/` for reference and is not part of the runtime path. The approved living plan is `docs/flutter-pivot-plan.md`.

## Core Product Rules

- **Capture:** one append-only, zero-friction input (no upfront folders/tags), optional `temperature` 1-5 (unset by default), opt-in `vent` flag (off by default).
- **Vent:** off by default. **Burn** stores only a `{timestamp, emotion, intensity_boost}` pulse and never stores literal text. **Seal** keeps literal text only in the hidden local `sealed_vent_text` layer, never shown/exported/synced.
- **States:** `Spark` (default low-confidence), `Tension`, `Anchor`, `Decision`; a user override sets `state_origin=user` and is never overwritten by inference.
- **Edges:** `Echoes`, `Pulls toward`, `Rubs against`, `Steadies` - inference only creates/updates suggestions. Accept/Dismiss live only in the quiet inspector/drawer; accepted/dismissed decisions are sticky and rejected edges never render in lenses.
- **Lenses (30-day):** Gravity, Trajectory, Temperature, Headspace 3D bubble field.
- **Identity:** UUID v4 primary IDs, SHA-1 `content_hash`, UTC `created_at`/`updated_at`, `is_deleted` tombstones, `source`, raw/derived separation.
- **Phase 1 sync:** JSONL bundle export/import merged by UUID + `content_hash`; burned/sealed literal text is never exported.
- **Nudges:** strictly opt-in, max one subtle prompt per session, no modals or streaks.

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
docs/flutter-pivot-plan.md        Approved plan, resolved decisions, status, Android SDK steps
docs/phase1-inference-reference.md  Deterministic v0 state/edge/cluster/lens scoring notes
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

# Android (after the manual SDK setup in docs/flutter-pivot-plan.md §6)
flutter run -d <device-id>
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
