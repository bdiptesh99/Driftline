# Driftline Phase 1.5 Upgrade — Spec & Implementation Plan

Status: **Slice 1 and Slice 2 complete and verified (2026-12-30 / 2026-12-31).** Schema v3, Blind-Until-Reviewed Categorization, the full Overthinking Toolkit (Park + Unpack Window, Loop Detection, Ground This, 7-Day Lookback), and v3 JSONL sync compatibility are implemented and tested. See "Slice 2 Verification Results" below.

## Objective

Upgrade Driftline from deterministic Phase 1 inference to a local-first Phase 1.5 experience:

- Real on-device multilingual ONNX sentence embeddings with graceful deterministic fallback.
- One unified 8-emotion vocabulary with zero-shot auto-inference and manual override protection.
- An open-canvas Capture surface and single-mode Vent (no Burn/Seal split).
- In Slice 2, a calm evidence-backed Overthinking Toolkit: Park + Unpack Window, 24-hour Loop Detection card, Ground This micro-prompt, and 7-Day Lookback.

Every new interaction stays non-diagnostic, modal-free, streak-free, notification-free, and fast enough to close the app within 60 seconds.

## Capability Map

| Module | Responsibility | Slice | Depends on |
|---|---|---|---|
| `embeddings` | ONNX model asset loader, XLM-R tokenizer, pooling, fallback engine, stale re-embed migration | 1 | — |
| `emotions` | Unified raw emotions, valence mapping, zero-shot anchors, heuristic fallback, origin protection | 1 | `embeddings` |
| `clustering` | Dense-vector clustering, calibrated thresholds, filler-filtered labels, manual cluster rename | 1 | `embeddings`, `emotions` |
| `capture` | Open-canvas Capture UI, toolbar, Mood picker, single-mode Vent, Park stub | 1 | `embeddings`, `emotions` |
| `sync` | Bundle schema v2 with legacy v1 decode compatibility | 1 | `emotions`, `capture` |
| `park` | Park lifecycle + Daily Unpack Window + triage sheet | 2 | `capture`, `clustering` |
| `loop` | 24h loop detection, quiet Lens card, 24h Next Step decision, 7-day snooze/dim | 2 | `nudge`, `clustering` |
| `ground` | Inspector Ground This prompt -> Anchor thought + accepted Steadies edge | 2 | `inspector`, `emotions` |
| `lookback` | 7-day heavy-cluster lookback card + persisted outcome + Trajectory reflection | 2 | `nudge`, `trajectory` |

## Current Baseline (observed)

- Flutter 3.50.4 / Dart 3.14.4; Drift schema v1; `schemaVersion = 1`, `onCreate` only.
- `Thought` has `temperature` 1..5, `ventMode` (`none`/`burn`/`seal`), hidden `sealed_vent_text` table; Burn/Seal UI is active.
- Embeddings are a Phase 1 TF-IDF adapter; `onnx_embeddings_adapter.dart` is a throwing stub.
- Clustering is token-based TF-IDF with `clusterThreshold = 0.20` and naive top-2 token labels.
- Capture shows a permanent Temperature pill grid and boxed Vent card; settings and JSONL sync exist.
- Existing uncommitted local edits: `.gitignore` (APK/AAB ignores) and `android/app/build.gradle.kts` (`minSdk = flutter.minSdkVersion`). These will be preserved.

## Slice 1 — ONNX Embeddings, Raw Emotions, Capture UX, Single-Mode Vent

### 1. Dependencies, assets, Android

- Add `flutter_onnxruntime: ^1.10.0` and `dart_sentencepiece_tokenizer: ^1.4.4` (resolved compatible versions; `flutter pub get` verified).
- Add `assets/models/*.onnx`, `assets/models/*.model`, `assets/models/tokenizer.json` to `.gitignore`; keep a tracked `assets/models/README.md` so the asset directory exists.
- Create `scripts/fetch_embedding_model.ps1` to download quantized int8 `paraphrase-multilingual-MiniLM-L12-v2` (`onnx/model_quantized.onnx` from `onnx-community` or Qdrant mirror), `tokenizer.json`, and required SentencePiece model into ignored `assets/models/` paths. No binaries committed.
- Add `android/app/proguard-rules.pro` with `-keep class ai.onnxruntime.** { *; }` and wire `proguardFiles` into the release build type (no forced minification change).
- `web/` and tests resolve to `DeterministicEmbeddingsAdapter` when ONNX/model is unavailable; no runtime network calls.

### 2. Embedding engine (`lib/inference/`)

- Split into a pure-Dart testable core and a platform loader:
  - Tokenizer layer reads `tokenizer.json` / SentencePiece model, validates XLM-R special IDs (`<s>=0, <pad>=1, </s>=2, <unk>=3`), applies the Fairseq +1 offset correctly, encodes full raw text (no stopword stripping), adds `<s>`/`</s>`, truncates cleanly to `maxLength = 128`.
  - Runtime layer sends int64 `input_ids` + `attention_mask` (`[1, seqLen]`), adds zeroed `token_type_ids` only when the graph input list requires it, reads `last_hidden_state` (`[1, seqLen, 384]`).
  - Pooling: attention-masked mean pooling over tokens, then L2 normalization to a 384-dim `Float32List`; dispose every `OrtValue` in `finally`.
- `ONNX model_name = 'paraphrase-multilingual-MiniLM-L12-v2-qint8'`, `embedding_version = '2'`; fallback keeps deterministic identity. Adapter exposes active engine (`ONNX` / `Fallback`), model, version, and fallback reason for Settings.
- `InferenceService`:
  - Detect stored embeddings whose model/version differs from active adapter (or missing), re-embed stale/missing thoughts asynchronously via single-flight background task, replace active-model rows, remove obsolete derived rows.
  - Recompute suggestions/clusters/labels without mutating raw thoughts or accepted/rejected edge decisions.
  - Settings shows active engine, `model_name`, and `embedding_version`.

### 3. Clustering + labels (`lib/inference/clustering.dart`)

- Central calibration constants for dense 384-dim vectors: cluster join threshold `0.50` (calibrated in 0.48–0.55 range), dense edge/bridge thresholds defined alongside.
- Dense cosine vector clustering uses existing greedy centroid approach with threshold; fallback path keeps TF-IDF thresholds. Clusters require at least 2 matched thoughts; solo/similarity-below-threshold thoughts remain unclustered solo sparks.
- Label extraction uses a dedicated filler/temporal stoplist (never applied to embedding input): candidate 1–3 word topic phrases from cluster members, scored against cluster centroid with active embedder when available or salience fallback; concise top label selected.
- Persist optional manual cluster names (`cluster_labels` table / local store) so user-chosen names override inferred labels.

### 4. Unified Raw Emotions + Zero-Shot Inference

- Define one 8-value `RawEmotion` vocabulary: `Anxious`, `Frustrated`, `Drained`, `Sad`, `Neutral`, `Calm`, `Clear`, `Energized`, with ordered valence/warmth scores (cool/heavy -> `Neutral` -> warm/steady) feeding Temperature lens.
- Backfill legacy numeric `temperature` 1..5 into mapped emotions with origin `user_override`; keep history; new UI never exposes numeric 1–5 ratings.
- `EmotionInference`: natural multi-phrase anchor sentences per emotion (everyday phrasing, English + Hinglish coverage where reasonable), anchor embeddings cached in memory; assign highest-similarity emotion above confidence floor, else `Neutral`. Lightweight lexicon heuristic fallback when ONNX unavailable.
- Store `emotion`, `emotion_origin` (`inferred` / `user_override`), confidence; re-inference never overwrites user overrides. Vent Release infers emotion in memory unless user chose one.

### 5. Capture, Vent, Lenses, Sync

- Open-canvas Capture: full-height writing surface with quiet `(i)` info tooltip (privacy/Vent copy), no permanent temperature grid or boxed Vent card. Slim bottom toolbar (viewInsets-aware) with:
  - `[ Mood: Auto ]` chip -> compact 1-row 8-emotion strip/tray; optional 1-tap override; shows selected emotion.
  - `[ Vent ]` toggle chip; active state gently tints canvas border/ambient background and switches submit to `Release`.
  - `[ Park ]` chip stubbed cleanly in Slice 1 (subtle hint, no save mutation) until Slice 2 wiring.
  - Primary submit label: `Drop ↑` / `Release` / `Park`.
- Single-mode Vent: remove Burn/Seal split and sealed UI. Release writes only `{id, timestamp, emotion, intensity_boost}` (no literal text anywhere), fades input, shows quiet line `Released · Logged as <Emotion>`. Legacy `sealed_vent_text` table stays dormant for zero data loss, never shown/exported, no new writes.
- Lenses: Temperature consumes emotion valence + pulse boosts; Trajectory renders vent pulses as subtle textless markers; Headspace excludes vent pulses from bubbles/clusters/bridges.
- Sync/fixtures: bump bundle schema to v2 (emotions + unified vent) with decoder accepting legacy v1 (maps legacy `temperature` and `vent_mode` burn/seal to unified emotion/vent); update synthetic fixtures; records user emotion overrides; never exports sealed/vent literal text.

### 6. Slice 1 Verification

- Schema v2 `MigrationStrategy.onUpgrade` with table rebuild/backfill and migration test proving legacy thoughts survive (including legacy vent rows and temperature mapping).
- Unit/widget/integration tests:
  - attention-masked mean pooling + L2 normalization (fake runtime + pure functions), tokenizer special-token ID alignment/truncation;
  - stale-embedding migration trigger and decision preservation;
  - dense clustering thresholds, solo sparks, filler-filtered labels, manual rename override;
  - zero-shot emotion anchors + heuristic fallback + user override protection;
  - single-mode vent zero-text storage and legacy burn/seal migration;
  - legacy JSONL v1 decode + new v2 round-trip;
  - Capture toolbar/mood override/Release toast/vent tint/Park stub;
  - auto-skipped local integration test (`test/integration/`) for English + Hinglish semantic clustering that skips cleanly when `assets/models/` is absent.
- Run `dart format .`, `flutter analyze`, `flutter test`; confirm Web build still compiles with fallback. Stop and ask for go-ahead before Slice 2.

### Slice 1 Verification Results (2026-12-30)

- `dart format .`: formatted 75 files (only the newly added/edited test files changed).
- `flutter analyze`: **No issues found.**
- `flutter test`: **84 passed, 1 skipped, 0 failed.** The single skip is the
  auto-skipping ONNX integration test (`test/integration/onnx_semantic_clustering_test.dart`),
  skipped because `assets/models/` contains only `README.md` (model binaries
  are fetched locally, never committed). New Slice 1 coverage added this pass:
  `test/inference/dense_clustering_test.dart` (0.50 dense threshold, solo
  sparks, filler-filtered labels, manual rename), `test/inference/emotion_inference_test.dart`
  (zero-shot anchors, heuristic/Hinglish fallback, confidence floor, dense-failure
  fallback), `test/inference/engine_fallback_test.dart` (Web + load/tokenizer/session
  failure fallbacks), and `test/inference/deterministic_refresh_test.dart`
  (deterministic stale re-embed + user emotion-override protection). The dense
  `refreshStaleEmbeddings` path was already correct and is proven by
  `test/inference/dense_refresh_test.dart` (missing re-embed, stale/orphan/vent
  cleanup, edge-decision preservation).
- `flutter build web --release --no-web-resources-cdn`: **Built `build/web`**
  successfully (fallback engine; no CDN assets).
- No production-code changes were needed for the new tests — all §6 behaviors
  already held. Changes this pass were test-only, plus the `Wrap` fix for the
  capture mood/toolbar overflow and the injected deterministic engine loader
  in `test/widget_test.dart`.
- Uncommitted working tree only; no commit or push made. **Awaiting explicit
  Slice 2 approval.**

## Slice 2 — Overthinking Toolkit + Docs

### Checkpoint — Slices 2A and 2B complete

- **2A — Schema v3 & repositories:** complete in `13ef96a`
  (feat(phase1.5): schema v3 migration and slice 2 repository layer).
- **2B — Blind-until-reviewed categorization:** complete in:
  - `899ec68` — blind-until-reviewed inspector wiring.
  - `9e47c6d` — Lens `Review (N)` pill.
  - `944cfa6` — neutral unreviewed bubbles in Headspace.
  - `8c37144` — live reviewed emotion breakdown in Temperature.
  - `938dee4` — `ReviewStatus` styling for Gravity and Trajectory
    (neutral unreviewed styling).
  - `cb50512` — focused lens tests covering `ReviewStatus` behavior.
- **2C — Park mode and Daily Unpack Window:** complete in `34a989d`.
- **2D — Silent loop detection and 24h move card:** complete in `583e700`.
- **2E — Inspector Ground This micro-prompt:** complete in `4b1168a`.
- **2F — 7-Day Lookback reality check and Trajectory markers:** complete in
  `63dc419`.
- **2G — JSONL v3 sync compatibility, docs, and final verification:** complete
  in this pass (see verification results below).
- `ReviewStatus.reviewed` is the authoritative reviewed check: an
  emotion-only review can leave `stateOrigin` inferred, so do not use
  `stateOrigin` as a proxy for reviewed status.

### 7. Schema v3 + Park / Unpack Window

- Drift `schemaVersion = 3` with `onUpgrade` from v2.
- Add `thoughts.parked_until` (timestamp nullable) and `thoughts.park_status` (`none`/`parked`/`archived_faded`/`promoted`), plus loop snooze and lookback check-in tables. Add `unpack_window` preference default `18:30` local in Settings.
- `[ Park ]` submit saves `park_status = parked` with `parked_until` = next Daily Unpack Window (if past/inside today's window, clean today/tomorrow choice defaulting to next upcoming). Parked thoughts hidden from all four lenses.
- Subtle `Unpack (N)` pill in Lens when due (never push): calm card-by-card triage sheet with `Lost its charge` -> `archived_faded`, `Still matters` -> `promoted` (enters active graph + inference).

### 8. Silent Loop Detection + 24h Card

- Detect active clusters with 3+ recent thoughts (within 14 days) having `Tension` state or unsettled emotion and no linked `Decision` (member or accepted edge).
- Snooze/dismiss per cluster for 7 days; quiet Lens card uses existing opt-in NudgePolicy budget (max 1 per session, no modal):
  - Copy: `You've circled [label] [N] times in [D] days. Is there a move you can make in the next 24 hours?`
  - `Yes` -> inline 1-line Next Step -> creates `Decision` thought linked with accepted `Pulls toward` / `Steadies` edge to the cluster; closes loop cleanly.
  - `No` -> `Set it down for now` -> 7-day snooze and subtle visual dimming of cluster urgency.

### 9. Ground This

- Quiet inspector shows optional `Ground this` for `Tension` or unsettled emotion thoughts. Compact inline prompt picks one rotating concrete what/how question; submitting creates an `Anchor` thought and an accepted `Steadies` edge to the original thought. Never shown in Capture.

### 10. 7-Day Lookback

- Eligible heavy `Tension` clusters/thoughts created 7+ days ago without a persisted check-in. Shares the max-1-per-session opt-in nudge budget; loop card has higher priority.
- Quiet card: `Last week [label] felt heavy. How does it look now?` with `Faded` / `Still active` / `Resolved` chips. Persist `(cluster_id/thought_id, outcome, checked_at)` in SQLite.
- Trajectory lens visibly softens/settles `Faded`/`Resolved` loops/markers.

### 11. Docs & Final Verification

- Update `IDEA.md` (local, git-ignored), `docs/` (`phase1.5-upgrade-plan.md` + living pivot/inference docs), `README.md`, `AGENTS.md` for ONNX architecture, unified emotions, single-mode Vent, Overthinking Toolkit, and 60-second guardrail.
- Add tests for Park/Unpack, Loop Detection/Decision/snooze, Ground This anchor+edge, Lookback persistence+Trajectory reflection, shared max-1 nudge cap, and v2->v3 migration.
- Run `dart format .`, `flutter analyze`, `flutter test`; report exact PowerShell commands for model fetch, release APK build/install, and model-presence integration test.

### 12. Implemented Phase 1.5 Behavior (Summary)

- **Blind-Until-Reviewed Categorization:** inferred state/emotion live in
  `inferred_state` / `inferred_emotion`; unreviewed thoughts render with
  neutral styling across Gravity, Trajectory, Temperature, and Headspace. The
  quiet inspector review writes authoritative `user_state` / `user_emotion`,
  sets `review_status = reviewed` and `reviewed_at`, and inference only
  refreshes inferred fields. `review_status` is authoritative; an emotion-only
  review can leave state inferred.
- **Overthinking Toolkit:**
  - **Park + Unpack Window:** `Park` stores `park_status = parked` and
    `parked_until` at the next Daily Unpack Window (default `18:30` local, no
    push). Parked/faded thoughts stay out of all lenses. A quiet `Unpack (N)`
    pill appears only when due; each card offers `Lost its charge` ->
    `archived_faded` or `Still matters` -> `promoted` (returns active and
    unreviewed).
  - **Loop Detection:** detects active clusters with 3+ recent (14-day)
    Tension/unsettled thoughts and no linked Decision. Uses the opt-in shared
    quiet-card slot (max 1 per session, no modal) with `Yes` -> inline 1-line
    Next Step creating a Decision linked by an accepted edge, or `No` ->
    `Set it down for now` storing a 7-day cluster snooze.
  - **Ground This:** only for reviewed `Tension` thoughts in the quiet
    inspector (never Capture). A compact inline prompt rotates curated
    concrete what/how questions; saving creates a reviewed `Anchor` thought
    with an accepted `Steadies` edge to the original and refreshes the
    inspector.
  - **7-Day Lookback:** finds heavy Tension clusters or standalone Tension
    thoughts created 7+ days ago with no saved check-in. Shares the Loop
    quiet-card slot (Loop has priority; max 1 card per session), shows
    `Last week [label] felt heavy. How does it look now?` with `Faded` /
    `Still active` / `Resolved` chips, and persists outcomes to
    `lookback_check_ins`. `Faded` and `Resolved` emit Trajectory marker data
    and soften/settle markers on the 30-day timeline.
- **60-Second Guardrail:** zero-friction capture, all toolkit prompts are
  opt-in/inline/one-tap and dismissible, no push notifications, no modals,
  no streaks, and no forced multi-step flows. The app can be opened, a thought
  captured or reviewed, and the app closed within 60 seconds.
- **JSONL sync v3:** bundle schema v3 adds review/park thought metadata,
  `loop_snooze`, `lookback_checkin`, and `cluster_label` lines. Decoder
  accepts v1/v2 bundles with safe defaults (`unreviewed`, `none`), and vent
  lines never export literal text or `content_hash`.

### Slice 2 Verification Results (2026-12-31)

- `dart format .`: 80 files checked, no outstanding formatting changes.
- `flutter analyze`: **No issues found.**
- `flutter test -r compact`: **117 passed, 1 skipped, 0 failed.** The skip is
  the auto-skipping ONNX integration test (`assets/models/` is absent).
- Fixed the two widget-test issues found during the Slice 2 gate: the widget
  test now completes the blind review before exercising full-inspector
  controls, the inspector status row wraps instead of overflowing at narrow
  width, and the Temperature reviewed-emotion rows flex their trailing stats
  so narrow layouts stay within bounds.
- Targeted sync suite `flutter test test/sync/jsonl_bundle_test.dart -r compact`:
  **12/12 passed**, including v1/v2 backward compatibility and v3 review, park,
  snooze, lookback, and cluster-label round-trips.
- Targeted toolkit suites from Slices 2C–2F passed earlier in the pass:
  `park_mode_test.dart`, `loop_detection_test.dart`, `ground_this_test.dart`
  (2/2 focused), and `lookback_test.dart` (6/6 focused).

## Windows Desktop Release Pipeline & Model Fetch Hardening (post-v0.1.4)

### Windows desktop setup
- The Flutter Windows runner is committed under `windows/`, including
  `windows/runner/runner.exe.manifest` (root `.gitignore` keeps the broad
  `*.manifest` rule but allows this runner manifest through).
- Local Windows builds require Flutter 3.50.4 / Dart 3.14.4 and Visual Studio
  2022 with the **Desktop development with C++** workload (MSVC, CMake,
  Windows SDK).
- Build with `flutter build windows --release`; output lands in
  `build/windows/x64/runner/Release/`. The installer bundles the whole Release
  folder (`driftline.exe` needs the bundled DLLs and `data/` assets).
- Local installer builds use Inno Setup 6 (`ISCC.exe`) with
  `installer/driftline.iss`. CI resolves `ISCC.exe` from `PATH`, then falls back
  to `C:\Program Files (x86)\Inno Setup 6\ISCC.exe` (or
  `C:\Program Files\Inno Setup 6\ISCC.exe`), installs Inno Setup via Chocolatey
  if neither is present, and appends its directory to `GITHUB_PATH`.
- End users running the installer need the Microsoft Visual C++
  Redistributable (x64) unless the runtime DLLs (`msvcp140.dll`,
  `vcruntime140*.dll`) are present in the Release folder and bundled by Inno
  Setup.

### Model fetch hardening
- `scripts/fetch_embedding_model.ps1` pins Hugging Face downloads to immutable
  repository commits:
  - ONNX/tokenizer repository: `d4c06bf0d7680171ac30042a1387e1fdb7a90021`
  - SentencePiece repository: `e8f8c211226b894fcb81acc59f3b34ba3efd5f42`
- `Test-Sha256` validates both an existing destination on repeat runs and the
  downloaded `.part` temp file before replacing the destination; checksum
  mismatches throw before replacement. Hardcoded, verified SHA-256 values:
  - `multilingual_minilm_l12_qint8.onnx`: `0029fce9c82365d8a2bf20e03a476e84785a872d8d423c8bac0fd0f350df88dc`
  - `tokenizer.json`: `cad551d5600a84242d0973327029452a1e3672ba6313c2a3c3d69c4310e12719`
  - `sentencepiece.bpe.model`: `cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865`
- Downloads wrap `Invoke-WebRequest` in timeout/retry handling
  (`-MaxAttempts`, `-RetryDelaySeconds`, `-TimeoutSeconds`), and
  `.gitignore` ignores `assets/models/*.part`.
- Both CI workflows call the script with `-SkipSentencePiece`; SentencePiece
  remains an optional local reference asset because runtime reads
  `tokenizer.json`.

### Windows release workflow
- `.github/workflows/release-windows.yml` runs on `windows-latest` with
  `permissions: contents: write`.
- Triggers are pushes of `win-v*` tags and manual `workflow_dispatch`. Android
  continues to use `v*` tags, so the tag namespaces do not collide.
- `Compute version metadata` runs in `bash`:
  - tagged push `win-v1.4.0` -> `tag_name=win-v1.4.0`,
    `build_name=1.4.0`, `prerelease=false`
  - non-tag/manual run -> `win-v<pubspec_base_version>-ci.<run_number>`,
    `prerelease=true`
- The job runs `flutter pub get`, `flutter analyze`, and
  `flutter test -r compact`, fetches the pinned/SHA-256-verified ONNX model and
  tokenizer, runs `flutter build windows --release`, verifies
  `build/windows/x64/runner/Release/driftline.exe`, runs `ISCC.exe` with
  `/DAppVersion` and `/DOutputBaseFilename=Driftline-<tag>-windows-x64-setup`
  on `installer/driftline.iss`, verifies
  `build/windows/Driftline-<tag>-windows-x64-setup.exe` is non-empty, and
  publishes the setup `.exe` through `softprops/action-gh-release@v3`.
- Installer caveats: Inno Setup bundles the full Release directory
  (`driftline.exe`, Flutter/plugin/ONNX Runtime DLLs, `data/` assets including
  the ONNX model and tokenizer, and optional VC++ runtime DLLs if present), so
  the setup `.exe` is large. It is unsigned by default (SmartScreen warnings
  likely), with optional Windows `signtool` code-signing secrets documented in
  workflow comments; it does not install the Microsoft Visual C++
  Redistributable automatically. If the model or native ONNX runtime is
  unavailable at runtime, Driftline still falls back to deterministic local
  embeddings with no network calls.

## Key Assumptions / Decisions (confirm if different)

1. Slice 1 will bump Drift to schema v2; Slice 2 to v3, each with tested `onUpgrade` and no hard deletes.
2. Legacy `sealed_vent_text` remains dormant locally for zero data loss; new vent flow never writes literal text and all new exports emit unified vent pulses only.
3. ONNX runtime is used on native platforms only; Web/tests/CI fall back to deterministic embeddings. Model binaries are never committed.
4. Loop/lookback cards are opt-in via existing Nudge setting; `Unpack (N)` pill is user-triggered and not a push notification.
5. `Park` chip appears in Slice 1 as a clean stub; full persistence/triage lands in Slice 2.
6. Existing uncommitted `.gitignore` and `android/app/build.gradle.kts` edits are preserved.

## Out of Scope (Deferred)

- Cloud/LLM emotion classification or chat-style reassurance.
- Push notifications, streaks, scores, or multi-step capture forms.
- Model binary distribution or auto-downloading at runtime.
