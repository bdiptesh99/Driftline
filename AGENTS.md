# AGENTS.md

Project-specific guidance for AI coding agents working on Driftline.

## Project Overview

Driftline is a private-first personal thought repository, inference engine, and interactive 30-day mindspace visualizer intended for later MIT open-source release:

- Capture unstructured thoughts with zero friction.
- Map inferred connections and trajectories between thoughts.
- Trace how fragments crystallize into decisions.
- View emotional regulation patterns when the mind feels foggy.

**Status:** **Flutter-first** Phase 1 implemented (Android pocket capture + PC Web observatory). Track A (Web-first scaffold, Drift schema, deterministic inference/lenses, UI, JSONL sync, tests, Chrome verification) is complete. Track B has audited the generated `android/` config; APK build/device verification is pending the manual Android SDK setup documented in `docs/flutter-pivot-plan.md` §6. The original Python/FastAPI prototype is archived under `archive/python-prototype/` and is not part of the runtime path. All pivot changes are currently uncommitted until the user confirms a commit.

## Current Phase 1.5 Invariants

- **Active spec:** `docs/phase1.5-upgrade-plan.md` is the active spec for
  Phase 1.5 work; the Phase 1 pivot/inference docs are historical, not current.
- **Schema v3:** Drift is at schema v3. Never hand-edit generated `*.g.dart`;
  regenerate with `dart run build_runner build` after schema changes.
- **Reviewed check:** `ReviewStatus.reviewed` is authoritative. An
  emotion-only review can leave `stateOrigin` inferred, so do not use
  `stateOrigin` as a proxy for reviewed status.
- **Emotions / Vent:** one unified 8-value raw-emotion vocabulary and
  single-mode Vent only. No literal vent text is stored or exported.
- **Tests:** keep test output concise; prefer `flutter test -r compact`.
- **No local artifacts in Git:** never commit model binaries
  (`assets/models/*.onnx`, `*.model`, `tokenizer.json`) or machine-local paths.

## Target Stack (Flutter-first)

- **Framework:** Flutter (Dart) targeting **Android** (primary capture + review) and **Web** (PC browser observatory) from one codebase.
- **Storage:** Local-first SQLite via **Drift**; `sqlite3_flutter_libs` on Android; WASM/IndexedDB/OPFS on Web (treat Web storage as cache/view, not the sole vault).
- **Inference:** On-device local ONNX embeddings adapter interface storing `model_name` + `embedding_version`, with a deterministic/fixture-backed fallback for Phase 1. Dart cosine similarity, recency decay, and lightweight clustering. Any future LLM classifier stays behind an optional, no-op-by-default adapter; no paid cloud dependency or default network call.
- **3D:** Headspace uses lightweight `Matrix4` projection + `CustomPainter` (depth-sorted radial gradients, drag orbit, wheel/pinch zoom, raycast hit-testing, focus/dimming) — no heavy WebView; no `flutter_scene` dependency in Phase 1.
- **Presentation/state:** built-in `ChangeNotifier` + `ListenableBuilder` / `InheritedNotifier`; no extra state-management/routing packages. Two-section responsive shell (Capture + Lens); stacked narrow, two-column desktop Web. Sync UI uses Clipboard JSONL dialogs (no file-picker dependency).
- **UI library:** `material_ui` (Flutter 3.50 deprecates `package:flutter/material.dart`); all `lib/` and `test/` imports use `package:material_ui/material_ui.dart`.
- **Sync (Phase 1):** JSONL bundle export/import merged by UUID + `content_hash`; never sync burned `vent` text.

## Guiding Principles

These principles apply to all work on Driftline:

1. **Ask when in doubt.** If requirements, scope, or an approach are unclear, stop and ask clarifying questions instead of guessing.
2. **Confirm before committing.** Never create a git commit or push without explicit user confirmation.
3. **Spec before code.** Non-trivial work follows the spec-driven workflow and gets human approval before implementation.

## Installed Skills

Skills are installed under `.opencode/skills/<skill-name>/SKILL.md` and discovered natively by OpenCode:

- `spec-driven-development` — define what to build; produce a spec before code for non-trivial work.
- `test-driven-development` — prove behavior with tests; red-green-refactor.
- `code-review-and-quality` — review changes before merge.

## Core Rules

- If a task matches an installed skill, invoke it with the `skill` tool before acting, and follow the full workflow — do not partially apply it.
- Do not skip steps a skill requires, such as spec, plan, tests, or verification.
- Update this file as the project evolves: stack, commands, conventions, and boundaries.

## Product Rules (keep intact across the pivot)

- **Capture:** one append-only, zero-friction input; no upfront folders, tags, or required state picker; optional `temperature` 1..5 unset by default; opt-in `vent` flag off by default.
- **Vent:** never silently delete or label "irrational". Burn literal text into a `{timestamp, emotion, intensity_boost}` pulse or seal/redact raw text in a hidden layer while boosting Temperature glow. Burned text is never exported/synced.
- **States:** `spark` (default low-confidence), `tension`, `anchor`, `decision`. User override sets state origin to user and is never overwritten by inference.
- **Edges:** `echoes`, `pulls_toward`, `rubs_against`, `steadies`. Inference only creates/updates `suggested`; Accepted/Dismissed decisions are never silently mutated. Accept/Dismiss controls live only in the quiet inspector/drawer; suggested edges render faint/dotted.
- **Lenses (30-day):** Gravity (top 4–6 recurring clusters, size = recurrence, brightness = recency, muted one-off noise), Trajectory (left-to-right timeline of threads, links, decisions), Temperature (glow contrasting anchor reflections vs fog loops), Headspace (3D bubble clusters: weight-based size, proximity bridges, Z-depth, cluster focus/dimming).
- **Data:** UUID primary IDs, SHA-1 `content_hash`, `created_at`, `updated_at`, `is_deleted` tombstones, `source`, and append-only raw vs derived separation.
- **Nudges:** strictly opt-in, max 1 subtle prompt per session, no pop-up modals or streaks.

## Commands

Flutter 3.50.4 / Dart 3.14.4. If the shell PATH is stale, prepend the local Flutter `bin` directory (not committed).

- **Codegen (Drift):** `dart run build_runner build` (plain build; newer build_runner warns about `--delete-conflicting-outputs`)
- **Format:** `dart format .`
- **Analyze:** `flutter analyze`
- **Test:** `flutter test`
- **Web dev:** `flutter run -d chrome --no-web-resources-cdn` (keeps CanvasKit local)
- **Web release build:** `flutter build web --release --no-web-resources-cdn`
- **Android device (after manual SDK setup):** `flutter run -d <device-id>`
- **Android APK (after manual SDK setup):** `flutter build apk`

Archived Python prototype (reference only; requires the local `.venv` and installing `archive/python-prototype` editable if needed):

- **Archive tests:** `.\.venv\Scripts\python -m pytest -q archive\python-prototype\tests` (adjust `PYTHONPATH` / run from `archive/python-prototype` if the editable install moved)
- **Archive lint:** `.\.venv\Scripts\python -m ruff check archive\python-prototype\src archive\python-prototype\tests archive\python-prototype\scripts`

## Conventions

- **Flutter layout:** `lib/app/` (shell, theme, controller, app), `lib/core/`, `lib/data/` (`db/`, `daos/`, `repositories/`, `platform/`), `lib/domain/`, `lib/inference/`, `lib/lenses/`, `lib/features/` (`capture/`, `lens/`, `inspector/`, `settings/`, `nudges/`), `lib/sync/`; tests under `test/` mirroring `lib/` plus `test/widget_test.dart`. See `docs/flutter-pivot-plan.md` (living plan, keep updated).
- **Generated code:** never hand-edit generated `*.g.dart` (or other build_runner output); regenerate with `dart run build_runner build` after changing Drift tables/annotations. `lib/data/db/app_database.g.dart` is generated.
- **Storage:** Drift tables store raw thoughts separately from derived inference/embedding rows; UUID v4 IDs; SHA-1 `content_hash`; timestamps UTC (stored ISO-8601 text via `DriftDatabaseOptions(storeDateTimeAsText: true)`); tombstones via `is_deleted` (no hard deletes in normal flows). Browser storage is a cache/view; Android is the vault.
- **Web offline assets:** `web/sqlite3.wasm` + `web/drift_worker.js` are vendored (documented in `web/MANIFEST.md`); Roboto fonts are bundled under `assets/fonts/` declared in `pubspec.yaml`; always build/run Web with `--no-web-resources-cdn` so CanvasKit is local. No CDN or runtime network calls.
- **Deterministic fallback:** Phase 1 embeddings and edge suggestions are deterministic and local; see `docs/phase1-inference-reference.md` and `fixtures/phase1_demo.json` (copied to `assets/fixtures/phase1_demo.json`) for the v0 rules and synthetic fixture. `assets/fixtures/phase1_bundle_sample.jsonl` is the synthetic JSONL sample.
- **Strings/UI:** calm two-section app (Capture + Lens); no streaks, modals, or guilt mechanics; accessible labels and focus handling for the inspector drawer.
- **Fixtures/tests:** synthetic data only; no machine paths in committed files; no runtime CDN scripts. Root `.gitignore` anchors `/data/`, `/exports/`, `/personal/`, `/backups/` and allows only `assets/fixtures/*.jsonl` as committed JSONL.

## Git & Privacy Hygiene

- **Never commit:** local SQLite databases or sidecars (`*.db`, `*.db-wal`, `*.db-shm`, `*.sqlite*`), `.env` files (only `.env.example` allowed), API keys/tokens/credentials/keystores, personal JSONL exports/fixtures, real thought content, local machine paths, `IDEA.md`, or `data/`/`exports/`/`personal/`/`backups/` contents.
- **Do not** force-add ignored files or sweep local artifacts into `archive/` or Git history. Ignored local files stay local; archive holds source/docs only.
- **Repo format stays SHA-1.** Do not change Git object format.
- **Synthetic fixtures only:** `fixtures/phase1_demo.json` is synthetic; keep new fixtures synthetic and documented as such.
- **Thoughts are sensitive personal data:** do not log raw thought content or send it to external services. Future network features require explicit opt-in and spec approval.
- Check `git status --ignored` and scan staged files before any commit.

## Boundaries

- **Ask first:** before mutating `pubspec.yaml`, Gradle files, or `android/` configs; before adding dependencies or changing schema/migrations; before any commit or push; before deleting archived code.
- **Never:** commit `.env`, credentials, or other secrets; log raw thought content; send thoughts to external services without spec approval; hand-edit generated `*.g.dart`; hardcode machine paths; add a paid cloud dependency or default network call; use a heavy WebView for Headspace.
- Keep changes small and verifiable; do not add dependencies without a clear need.
- Do not create implementation files before the spec/plan defines what they should do.

## Working Across Sessions

- If `docs/flutter-pivot-plan.md`, `tasks/plan.md`, or `tasks/todo.md` exist, treat them as living documents and update them when scope or decisions change.
- At the start of a new session, read the relevant artifacts and check `git status` before acting.
- Treat recorded test results as a claim about a specific baseline: re-run checks if the code has moved since, or if the recorded baseline is unclear.
