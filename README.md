<p align="center">
  <img src="https://capsule-render.vercel.app/api?type=waving&height=190&color=0:0A1115,45:111A20,78:1E2A4A,100:3F4C8A&text=Driftline&fontSize=68&fontColor=E8F0F1&fontAlignY=38&desc=Thoughts%20drift%20in.%20Lines%20form%20between%20them.&descSize=16&descColor=A4B5BB&descAlignY=58&animation=fadeIn" alt="Driftline — Thoughts drift in. Lines form between them." width="100%">
</p>

<!-- Verify the capsule-render banner renders crisply once pushed. -->

<p align="center">
  <img alt="Flutter 3.50.4" src="https://img.shields.io/badge/Flutter-3.50.4-02569B?style=flat-square&logo=flutter&logoColor=white&labelColor=0A1115">
  <img alt="Dart 3.14.4" src="https://img.shields.io/badge/Dart-3.14.4-0175C2?style=flat-square&logo=dart&logoColor=white&labelColor=0A1115">
  <img alt="Targets: Android and Web" src="https://img.shields.io/badge/Targets-Android%20%7C%20Web-3DDC84?style=flat-square&logo=android&logoColor=white&labelColor=0A1115">
  <img alt="Local-first, zero cloud" src="https://img.shields.io/badge/Local--First-Zero%20Cloud-8FC7B0?style=flat-square&labelColor=0A1115">
  <img alt="Offline on-device ONNX" src="https://img.shields.io/badge/On--Device-ONNX%20Offline-7FB5D6?style=flat-square&labelColor=0A1115">
  <img alt="Private development repository" src="https://img.shields.io/badge/Repo-Private%20Development-263740?style=flat-square&logo=github&logoColor=white&labelColor=0A1115">
  <img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-3DA639?style=flat-square&logo=opensourceinitiative&logoColor=white&labelColor=0A1115">
</p>

<!--
Uncomment once Driftline is public and <GITHUB_USERNAME> is filled in
<p align="center">
  <a href="https://github.com/<GITHUB_USERNAME>/Driftline/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/<GITHUB_USERNAME>/Driftline?style=flat-square&label=latest%20release&color=8FC7B0"></a>
  <a href="https://github.com/<GITHUB_USERNAME>/Driftline/actions/workflows/release-apk.yml"><img alt="Release APK workflow" src="https://github.com/<GITHUB_USERNAME>/Driftline/actions/workflows/release-apk.yml/badge.svg"></a>
  <img alt="Release downloads" src="https://img.shields.io/github/downloads/<GITHUB_USERNAME>/Driftline/total?style=flat-square&label=release%20downloads&color=7FB5D6">
</p>
-->

<p align="center">
  <a href="#features"><b>Features</b></a> ·
  <a href="#tech-stack"><b>Tech Stack</b></a> ·
  <a href="#getting-started"><b>Getting Started</b></a> ·
  <a href="#automated-releases"><b>Automated Releases</b></a> ·
  <a href="#privacy"><b>Privacy</b></a>
</p>

<!-- Demo GIF placeholder: add a screen recording of the 30-day Lenses view later.
<p align="center">
  <img src="docs/assets/driftline-demo.gif" alt="Driftline 30-day Lenses demo" width="720">
</p>
-->

---

## About Driftline

```yaml
driftline:
  tagline: "Thoughts drift in. Lines form between them."
  philosophy: "The app holds the fog; you do the clearing."
  platforms:
    android: "Primary pocket capture and review"
    web: "PC browser observatory"
  storage: "Local-first SQLite via Drift; thoughts stay on-device unless you export a JSONL bundle"
  inference: "On-device quantized multilingual ONNX embeddings with automatic deterministic fallback"
  schema: "Drift schema v3 · JSONL bundle schema v3"
  repo_status: "Private development · SHA-1 · LICENSE present (MIT)"
```

Driftline is a private-first personal thought repository, inference engine, and interactive 30-day mindspace visualizer. Capture fragments with zero friction, watch connections crystallize, and step back to see emotional patterns when the mind feels foggy.

The original Python/FastAPI prototype is archived under `archive/python-prototype/` and is not part of the runtime path.

---

## Features

Phase 1.5 Slice 1 and Slice 2 are complete and verified. The active implementation spec is `docs/phase1.5-upgrade-plan.md`.

### Implemented

| Area | What ships |
| --- | --- |
| **Two-section shell** | Open-canvas **Capture** for zero-friction input and **Lenses** for the 30-day observatory; stacked on narrow screens, two-column on desktop Web. |
| **Capture** | Append-only input with no upfront folders or tags, optional 1-tap mood override, and an opt-in Vent toggle that is off by default. |
| **Single-mode Vent** | Release writes only a textless `{timestamp, emotion, intensity_boost}` pulse. Literal vent text is never stored, shown, exported, or synced; legacy `sealed_vent_text` rows remain dormant locally for zero data loss. |
| **Unified emotions** | One 8-value raw vocabulary: `Anxious`, `Frustrated`, `Drained`, `Sad`, `Neutral`, `Calm`, `Clear`, `Energized` with zero-shot inference, heuristic fallback, and protected manual overrides. |
| **Blind-Until-Reviewed** | Inferred state/emotion are guesses. Unreviewed thoughts stay neutral across lenses, the `Review (N)` pill invites self-categorization, and the quiet inspector writes authoritative reviewed values. Temperature shows a live reviewed-emotion breakdown. |
| **30-Day Lenses** | **Gravity** (recurring clusters), **Trajectory** (timeline, links, decisions, vent pulses), **Temperature** (anchor reflections vs. fog loops), and **Headspace 3D** (lightweight `Matrix4` + `CustomPainter` bubbles; no WebView). |
| **Overthinking Toolkit** | **Park + Daily Unpack Window** (default 18:30 local, quiet `Unpack (N)` pill), **24-Hour Loop Detection** (quiet Next Step / 7-day snooze card), **Ground This** (reviewed Tension → Anchor + accepted Steadies edge), **7-Day Lookback** (`Faded` / `Still active` / `Resolved` outcomes and Trajectory markers), and the **60-Second Guardrail**. All toolkit interactions are opt-in, inline, and dismissible. |
| **On-device inference** | Local quantized multilingual ONNX sentence embeddings (`paraphrase-multilingual-MiniLM-L12-v2-qint8`) with XLM-R tokenizer, masked mean pooling, L2 normalization, stale re-embedding, and deterministic fallback when the model or native runtime is unavailable. No runtime network call. |
| **Nudges** | Shared opt-in quiet-card budget of at most one prompt per session. No push notifications, modals, scores, or streaks. |
| **JSONL sync v3** | Export/import bundles merge by UUID + `content_hash`; decoder accepts v1/v2 bundles and syncs review, park, loop-snooze, lookback, and cluster-label metadata. Vent pulses never export literal text. |
| **Automated releases** | GitHub Actions builds signed Android release APKs and publishes them with generated release notes. |

### Planned / Deferred

| Area | Status |
| --- | --- |
| **Public source release** | Repository is currently private development; the `LICENSE` file is present (MIT) and public open-source publication is planned. |
| **Cloud / LLM classification** | Intentionally out of scope. No paid cloud dependency and no default network calls. |
| **Push notifications, streaks, scores, multi-step capture** | Intentionally excluded by the product rules. |
| **Bundled or runtime-downloaded models** | Intentionally excluded. Model binaries stay gitignored locally or are fetched in CI; the deterministic fallback covers absent models. |

---

## Tech Stack

<p align="center">
  <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/flutter/flutter-original.svg" alt="Flutter" title="Flutter" height="36">
  <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/dart/dart-original.svg" alt="Dart" title="Dart" height="36">
  <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/android/android-original.svg" alt="Android" title="Android" height="36">
  <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/sqlite/sqlite-original.svg" alt="SQLite via Drift" title="SQLite via Drift" height="36">
  <img src="https://cdn.simpleicons.org/onnx/005CED" alt="ONNX Runtime" title="ONNX Runtime" height="36">
  <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/powershell/powershell-original.svg" alt="PowerShell" title="PowerShell" height="36">
  <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/githubactions/githubactions-original.svg" alt="GitHub Actions" title="GitHub Actions" height="36">
  <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/wasm/wasm-original.svg" alt="Web / WebAssembly" title="Web / WebAssembly" height="36">
</p>

<p align="center">
  Flutter 3.50.4 · Dart 3.14.4 · Drift / SQLite · ONNX Runtime · WebAssembly · GitHub Actions
</p>

---

## Getting Started

### Prerequisites

- **Flutter 3.50.4 / Dart 3.14.4** (matches the release workflow).
- **Java 21 LTS** for Android builds.
- **Chrome** for the Web observatory.
- Android SDK setup notes live in `docs/flutter-pivot-plan.md` §6.

### 1. Get the code

```bash
git clone https://github.com/<GITHUB_USERNAME>/Driftline.git
cd Driftline
```

### 2. Fetch dependencies

```bash
flutter pub get
```

### 3. Optional: fetch the on-device embedding model

The quantized multilingual MiniLM model, tokenizer, and SentencePiece assets are gitignored and live under `assets/models/` (see `assets/models/README.md`).

```powershell
pwsh -File scripts/fetch_embedding_model.ps1
```

When the model or native ONNX runtime is absent, Driftline automatically uses the deterministic local embeddings adapter; the ONNX integration test skips cleanly instead of failing.

### 4. Run, analyze, and test

```bash
flutter analyze
flutter test -r compact

# Web observatory — keeps CanvasKit local, with bundled Roboto fonts
flutter run -d chrome --no-web-resources-cdn

# Release APK (local builds without android/key.properties use debug signing)
flutter build apk --release
```

For schema changes, regenerate Drift code before analyzing:

```bash
dart run build_runner build
```

---

## Automated Releases

The signed Android APK pipeline lives at `.github/workflows/release-apk.yml`. It runs on `ubuntu-latest` and publishes `Driftline-<tag>.apk` as a GitHub Release asset.

| Stage | Workflow behavior |
| --- | --- |
| **Triggers** | Pushes to `main` touching `lib/**`, `android/**`, `assets/**`, `web/**`, `pubspec.yaml`, `pubspec.lock`, or `scripts/**`; tag pushes matching `v*`; manual `workflow_dispatch`. |
| **Toolchain** | Temurin **Java 21 LTS** with Gradle cache; **Flutter 3.50.4 stable** via `subosito/flutter-action@v2`. There is no separate NDK setup step; Android builds use the Flutter/Android toolchain configuration. |
| **Quality gate** | `flutter pub get`, `flutter analyze`, and `flutter test -r compact` must pass before a build is released. |
| **Model fetch** | Runs `scripts/fetch_embedding_model.ps1` with PowerShell after tests, so the ONNX model ships in the release APK. |
| **Signing** | Decodes the release keystore from repository secrets and writes temporary signing files; an `if: always()` cleanup step removes them even if the build or publish step fails. |
| **Versioning** | A tag `vX.Y.Z` produces a stable `vX.Y.Z` release. Branch/manual runs read the base version from `pubspec.yaml`: if that version's tag does not exist yet, they publish a stable `v<version>` release; otherwise they publish a prerelease `v<version>-ci.<run_number>`. Build number is `10 + GITHUB_RUN_NUMBER`. |
| **Publish** | Builds with `flutter build apk --release`, renames the output to `Driftline-<tag>.apk`, and publishes through `softprops/action-gh-release@v3` with generated release notes, prerelease flag, and the triggering commit pinned via `target_commitish`. |

### Required repository secrets

Configure these under **Settings → Secrets and variables → Actions**:

- `ANDROID_KEYSTORE_BASE64`
- `KEYSTORE_PASSWORD`
- `KEY_ALIAS`
- `KEY_PASSWORD`

### Cutting a release

1. Bump the version in `pubspec.yaml` and push to `main` for an automatic stable release when that version tag does not exist yet, or create a tag explicitly:

   ```bash
   git tag -a v0.1.0 -m "Driftline v0.1.0"
   git push origin v0.1.0
   ```

2. Or trigger manually from **Actions → Release Android APK → Run workflow**. Manual runs follow the same version rule: stable when the version tag is new, otherwise a `-ci.<run_number>` prerelease.

3. **Installing over an older local build:** uninstall any earlier locally built debug-signed APK once before installing the first CI-signed release APK. After that, future CI-signed releases update in place.

---

<a id="privacy"></a>

## Privacy, Data & Sync Hygiene

| Surface | Guarantee |
| --- | --- |
| **Thoughts** | Stored locally in SQLite via Drift. No runtime network calls by default; thoughts leave the device only when you explicitly export a JSONL bundle. |
| **Vent** | Single-mode zero-text pulse. Literal vent text is never stored, shown, exported, or synced; legacy sealed rows stay dormant locally for zero data loss. |
| **Sync** | Verified JSONL bundle schema **v3** (backward-compatible with v1/v2), merged by UUID + `content_hash`, including review, park, snooze, lookback, and cluster-label metadata. |
| **Model binaries** | `assets/models/` contains only the tracked README; fetched `*.onnx`, `*.model`, and `tokenizer.json` files are gitignored. |
| **Signing files** | `*.jks`, `*.keystore`, and `android/key.properties` are gitignored; CI decodes temporary signing files from encrypted repository secrets and cleans them up. |
| **Local-only data** | `data/`, `exports/`, `personal/`, `backups/`, personal `*.jsonl` exports, `.env*` (except `.env.example`), and `IDEA.md` are gitignored. Only synthetic fixtures belong in Git. |

Thoughts are sensitive personal data. Do not log raw thought content or send it to external services. See `AGENTS.md` and `.gitignore` for the full repository hygiene rules.

---

<p align="center">
  <img src="https://capsule-render.vercel.app/api?type=waving&section=footer&height=100&color=0:0A1115,45:111A20,78:1E2A4A,100:3F4C8A&animation=fadeIn" alt="Driftline footer wave" width="100%">
</p>
