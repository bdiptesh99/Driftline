<p align="center">
  <img src="https://capsule-render.vercel.app/api?type=waving&height=190&color=0:0A1115,45:111A20,78:1E2A4A,100:3F4C8A&text=Driftline&fontSize=68&fontColor=E8F0F1&fontAlignY=38&desc=Thoughts%20drift%20in.%20Lines%20form%20between%20them.&descSize=16&descColor=A4B5BB&descAlignY=58&animation=fadeIn" alt="Driftline — Thoughts drift in. Lines form between them." width="100%">
</p>

<!-- Verify the capsule-render banner renders crisply once pushed. -->

<p align="center">
  <img alt="Flutter 3.50.4" src="https://img.shields.io/badge/Flutter-3.50.4-02569B?style=flat-square&logo=flutter&logoColor=white&labelColor=0A1115">
  <img alt="Dart 3.14.4" src="https://img.shields.io/badge/Dart-3.14.4-0175C2?style=flat-square&logo=dart&logoColor=white&labelColor=0A1115">
  <img alt="Targets: Android, Windows, and Web" src="https://img.shields.io/badge/Targets-Android%20%7C%20Windows%20%7C%20Web-3DDC84?style=flat-square&logo=android&logoColor=white&labelColor=0A1115">
  <img alt="Local-first, zero cloud" src="https://img.shields.io/badge/Local--First-Zero%20Cloud-8FC7B0?style=flat-square&labelColor=0A1115">
  <img alt="Offline on-device ONNX" src="https://img.shields.io/badge/On--Device-ONNX%20Offline-7FB5D6?style=flat-square&labelColor=0A1115">
  <img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-3DA639?style=flat-square&logo=opensourceinitiative&logoColor=white&labelColor=0A1115">
</p>

<p align="center">
  <a href="#latest-release"><b>Latest Release</b></a> ·
  <a href="#features"><b>Features</b></a> ·
  <a href="#tech-stack"><b>Tech Stack</b></a> ·
  <a href="#getting-started"><b>Getting Started</b></a> ·
  <a href="#automated-releases"><b>Automated Releases</b></a> ·
  <a href="#privacy"><b>Privacy</b></a> ·
  <a href="#changelog"><b>Changelog</b></a>
</p>

<!-- Demo GIF placeholder: add a screen recording of the 30-day Lenses view later.
<p align="center">
  <img src="docs/assets/driftline-demo.gif" alt="Driftline 30-day Lenses demo" width="720">
</p>
-->

---

## Latest Release

<p align="center">
  <a href="https://github.com/bdiptesh99/Driftline/releases/latest">
    <img alt="Latest release: v0.1.4" src="https://img.shields.io/badge/Latest%20release-v0.1.4-8FC7B0?style=for-the-badge&logo=android&logoColor=white&labelColor=0A1115">
  </a>
  <img alt="App version: 0.1.4" src="https://img.shields.io/badge/App%20version-0.1.4-7FB5D6?style=for-the-badge&labelColor=0A1115">
  <a href="https://github.com/bdiptesh99/Driftline/releases/tag/win-v0.1.4">
    <img alt="Windows desktop release: win-v0.1.4 (version 0.1.4)" src="https://img.shields.io/badge/Desktop%20release-win--v0.1.4-0078D4?style=for-the-badge&logo=windows&logoColor=white&labelColor=0A1115">
  </a>
</p>

- **Latest release:** [Driftline v0.1.4](https://github.com/bdiptesh99/Driftline/releases/latest)
- **Download APK:** [Get the latest Android release](https://github.com/bdiptesh99/Driftline/releases/latest)
- **Windows desktop release:** [Driftline win-v0.1.4](https://github.com/bdiptesh99/Driftline/releases/tag/win-v0.1.4) (version `0.1.4`)
- **Download Windows installer:** [Driftline-win-v0.1.4-windows-x64-setup.exe](https://github.com/bdiptesh99/Driftline/releases/download/win-v0.1.4/Driftline-win-v0.1.4-windows-x64-setup.exe)
- **App version:** `0.1.4`

---

## About Driftline

> **Thoughts drift in. Lines form between them.**
>
> *The app holds the fog; you do the clearing.*

Driftline is a private-first personal thought repository, inference engine, and interactive 30-day mindspace visualizer. Capture fragments with zero friction, watch connections crystallize, and step back to see emotional patterns when the mind feels foggy.

- **Platforms:** Android (primary pocket capture and review), Windows desktop (`.exe` installer), and Web (PC browser observatory).
- **Storage:** Local-first SQLite via Drift; thoughts stay on-device unless you export a JSONL bundle.
- **Inference:** On-device quantized multilingual ONNX embeddings with automatic deterministic fallback.
- **Schema:** Drift schema v3 · JSONL bundle schema v3.
- **Repository status:** Private development · SHA-1 · LICENSE present (MIT).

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
| **Automated releases** | GitHub Actions builds signed Android release APKs on `v*` tags and unsigned Windows desktop `.exe` installers on `win-v*` tags, publishing both with generated release notes. |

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

- **Flutter 3.50.4 / Dart 3.14.4** (matches the release workflows).
- **Java 21 LTS** for Android builds.
- **Visual Studio 2022** with the **Desktop development with C++** workload (MSVC, CMake, Windows SDK) for Windows desktop builds; the Windows runner under `windows/` is committed.
- **Inno Setup 6** (`ISCC.exe`) for local Windows installer builds. CI resolves it from `PATH`, falls back to `C:\Program Files (x86)\Inno Setup 6\ISCC.exe` (or `C:\Program Files\Inno Setup 6\ISCC.exe`), installs Inno Setup via Chocolatey if neither is present, then appends its directory to `GITHUB_PATH`.
- **Microsoft Visual C++ Redistributable (x64)** on machines running the Windows installer unless the runtime DLLs are bundled in the installer payload.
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

The quantized multilingual MiniLM model, tokenizer, and optional SentencePiece reference asset are gitignored and live under `assets/models/` (see `assets/models/README.md`). The fetch script pins Hugging Face downloads to immutable revisions, verifies every file against a hardcoded SHA-256 hash (`Test-Sha256`), re-downloads truncated or mismatched files, and retries transient downloads with a timeout. A checksum mismatch throws before replacing the destination.

```powershell
pwsh -File scripts/fetch_embedding_model.ps1

# Skip the optional SentencePiece reference asset (used by CI):
pwsh -File scripts/fetch_embedding_model.ps1 -SkipSentencePiece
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

# Windows desktop release (on Windows with the C++ workload; output in build\windows\x64\runner\Release)
flutter build windows --release

# Local Windows installer (.exe) using Inno Setup 6 (ISCC from PATH or the standard install folder)
ISCC.exe /DAppVersion=0.1.4 /DOutputBaseFilename=Driftline-win-v0.1.4-windows-x64-setup installer\driftline.iss
```

For schema changes, regenerate Drift code before analyzing:

```bash
dart run build_runner build
```

---

## Automated Releases

Two independent GitHub Actions pipelines publish Android and Windows artifacts without sharing tag namespaces.

### Android APK

The signed Android APK pipeline lives at `.github/workflows/release-apk.yml`. It runs on `ubuntu-latest` and publishes `Driftline-<tag>.apk` as a GitHub Release asset.

| Stage | Workflow behavior |
| --- | --- |
| **Triggers** | Pushes to `main` touching `lib/**`, `android/**`, `assets/**`, `web/**`, `pubspec.yaml`, `pubspec.lock`, or `scripts/**`; tag pushes matching `v*`; manual `workflow_dispatch`. |
| **Toolchain** | Temurin **Java 21 LTS** with Gradle cache; **Flutter 3.50.4 stable** via `subosito/flutter-action@v2`. There is no separate NDK setup step; Android builds use the Flutter/Android toolchain configuration. |
| **Quality gate** | `flutter pub get`, `flutter analyze`, and `flutter test -r compact` must pass before a build is released. |
| **Model fetch** | Runs `scripts/fetch_embedding_model.ps1 -SkipSentencePiece` with PowerShell after tests, so the pinned, SHA-256-verified ONNX model and tokenizer ship in the release APK without the optional SentencePiece reference asset. |
| **Signing** | Decodes the release keystore from repository secrets and writes temporary signing files; an `if: always()` cleanup step removes them even if the build or publish step fails. |
| **Versioning** | A tag `vX.Y.Z` produces a stable `vX.Y.Z` release. Branch/manual runs read the base version from `pubspec.yaml`: if that version's tag does not exist yet, they publish a stable `v<version>` release; otherwise they publish a prerelease `v<version>-ci.<run_number>`. Build number is `10 + GITHUB_RUN_NUMBER`. |
| **Publish** | Builds with `flutter build apk --release`, renames the output to `Driftline-<tag>.apk`, and publishes through `softprops/action-gh-release@v3` with generated release notes, prerelease flag, and the triggering commit pinned via `target_commitish`. |

### Windows desktop installer (.exe)

The Windows pipeline lives at `.github/workflows/release-windows.yml`. It runs on `windows-latest` and publishes the Inno Setup installer `Driftline-<tag>-windows-x64-setup.exe`.

| Stage | Workflow behavior |
| --- | --- |
| **Triggers** | Tag pushes matching `win-v*`; manual `workflow_dispatch`. These tags are separate from the Android `v*` namespace. |
| **Toolchain** | `windows-latest` with the Visual Studio Desktop C++ workload; **Flutter 3.50.4 stable** via `subosito/flutter-action@v2`; Inno Setup 6 `ISCC.exe` resolved from `PATH`, then `C:\Program Files (x86)\Inno Setup 6\ISCC.exe` / `C:\Program Files\Inno Setup 6\ISCC.exe` (or installed via Chocolatey if missing), with its directory appended to `GITHUB_PATH`. |
| **Quality gate** | `flutter pub get`, `flutter analyze`, and `flutter test -r compact` must pass before the model fetch and Windows build. |
| **Model fetch** | Runs `scripts/fetch_embedding_model.ps1 -SkipSentencePiece`; downloads are pinned to immutable Hugging Face revisions and verified by SHA-256 before packaging. At runtime, an absent model or native ONNX runtime still falls back to deterministic local embeddings with no network calls. |
| **Versioning** | A tag `win-vX.Y.Z` publishes a stable `win-vX.Y.Z` release with `prerelease=false`. Manual runs read the base version from `pubspec.yaml` and publish `win-v<version>-ci.<run_number>` with `prerelease=true`. |
| **Build & package** | Runs `flutter build windows --release`, verifies `build/windows/x64/runner/Release/driftline.exe`, then runs `ISCC.exe` with `/DAppVersion` and `/DOutputBaseFilename` on `installer/driftline.iss` to bundle the full Release directory into `build/windows/Driftline-<tag>-windows-x64-setup.exe` (verified non-empty before publishing). |
| **Publish** | Publishes the setup `.exe` through `softprops/action-gh-release@v3` with generated release notes, prerelease flag, and the triggering commit pinned via `target_commitish`. |
| **Installer caveats** | The Inno Setup installer bundles the whole Release directory: `driftline.exe`, Flutter/plugin/ONNX Runtime DLLs, `data/` assets (including the ONNX model and tokenizer), and optional VC++ runtime DLLs if present. The installer is unsigned by default, so Windows SmartScreen may warn on first launch; optional Windows code-signing secrets can be wired in with `signtool` before packaging. If VC++ runtime DLLs are not bundled, install the Microsoft Visual C++ Redistributable (x64). |

---

<a id="privacy"></a>

## Privacy, Data & Sync Hygiene

| Surface | Guarantee |
| --- | --- |
| **Thoughts** | Stored locally in SQLite via Drift. No runtime network calls by default; thoughts leave the device only when you explicitly export a JSONL bundle. |
| **Vent** | Single-mode zero-text pulse. Literal vent text is never stored, shown, exported, or synced; legacy sealed rows stay dormant locally for zero data loss. |
| **Sync** | Verified JSONL bundle schema **v3** (backward-compatible with v1/v2), merged by UUID + `content_hash`, including review, park, snooze, lookback, and cluster-label metadata. |
| **Model binaries** | `assets/models/` contains only the tracked README; fetched `*.onnx`, `*.model`, `tokenizer.json`, and `*.part` files are gitignored. The fetch script pins immutable revisions and rejects SHA-256 mismatches. |
| **Signing files** | `*.jks`, `*.keystore`, and `android/key.properties` are gitignored; CI decodes temporary signing files from encrypted repository secrets and cleans them up. |
| **Local-only data** | `data/`, `exports/`, `personal/`, `backups/`, personal `*.jsonl` exports, `.env*` (except `.env.example`), and `IDEA.md` are gitignored. Only synthetic fixtures belong in Git. |

Thoughts are sensitive personal data. Do not log raw thought content or send it to external services. See `AGENTS.md` and `.gitignore` for the full repository hygiene rules.

---

## Changelog

Every feature and release is recorded here.

### Unreleased
- Added the Windows desktop release workflow on `win-v*` tags and manual CI runs, packaging the full Release directory as an Inno Setup `.exe` installer with code-signing and VC++ Redistributable guidance.
- Pinned ONNX model and tokenizer downloads to immutable Hugging Face revisions with SHA-256 verification, retries/timeouts, and `-SkipSentencePiece` CI fetches.
- Added the Windows runner manifest exception and `assets/models/*.part` ignore rule to `.gitignore`.

### v0.1.4
- Fixed lens count labels and accessibility semantics to pluralize correctly and match reviewed decision counts.
- Thread crossings now show both the source and target thought so duplicate-looking rows are distinguishable.

### v0.1.3
- Fixed Android testing issues across Capture, Lens, Blind-Until-Reviewed, Temperature, Headspace, and edge suggestions.
- Added the capture info sheet, moved the Review pill into the Lens header, added a Review now link, and removed decorative arrows and the permanent privacy footer.
- Improved clustering and solo-spark placement, anchored cluster labels to centroids, made suggested bridges more visible, tightened Pulls toward suggestions, and fixed edge card overflow.
- Added schema v3 tombstone/override regression coverage with a synthetic JSONL fixture.

### v0.1.2
- First launch now opens with a blank vault; the synthetic demo fixture is no longer auto-seeded.

### v0.1.1
- Replaced the default Flutter launcher icon with the Driftline logo across Android (including adaptive icons) and Web.
- Added automatic release builds on changes to main and version bumps.

### v0.1.0
- Initial signed Android APK release.
- Completed Phase 1.5: on-device ONNX embeddings with deterministic fallback, unified 8 raw emotions, single-mode zero-text Vent, Blind-Until-Reviewed categorization, the 30-day Lenses, the full Overthinking Toolkit, and JSONL schema v3 sync.
- Added the GitHub Actions signing and release workflow.

---

<p align="center">
  <img src="https://capsule-render.vercel.app/api?type=waving&section=footer&height=100&color=0:0A1115,45:111A20,78:1E2A4A,100:3F4C8A&animation=fadeIn" alt="Driftline footer wave" width="100%">
</p>
