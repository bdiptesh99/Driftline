# Web Assets Manifest

Driftline's Web build is self-contained: no CDN scripts, remote fonts, or runtime
network calls are used. The two runtime files Drift's WASM database needs are
vendored at the `web/` root so `driftDatabase(...)` can load them locally.

| File | Source | Bytes | SHA-256 |
|---|---|---:|---|
| `sqlite3.wasm` | `drift` 2.36.0 pub package, copied from `extension/devtools/build/sqlite3.wasm` | 758,836 | `e7451780e78c56ff864fe9317a0fbcd6aeb2e8de3beba7f5efd963202f7ec3d9` |
| `drift_worker.js` | `drift` 2.36.0 pub package, copied from the package root | 359,033 | `cebb509de894b51b0d3afb424a4c7576de42f0b0929a2f9fa83711fc029ff46d` |

### Bundled app fonts

Roboto is declared under `flutter.fonts` in `pubspec.yaml` so Flutter Web loads
it from the app bundle instead of fetching a fallback font from
`fonts.gstatic.com`. Source: Flutter SDK material fonts (Apache 2.0; license
copied to `assets/fonts/ROBOTO_LICENSE.txt`).

| File | Bytes | SHA-256 |
|---|---:|---|
| `assets/fonts/Roboto-Regular.ttf` | 171,676 | `79e851404657dac2106b3d22ad256d47824a9a5765458edb72c9102a45816d95` |
| `assets/fonts/Roboto-Medium.ttf` | 172,064 | `f205cc511821ea56078a105557fcea6253129404d411c997e1866fbd006abb68` |
| `assets/fonts/Roboto-Bold.ttf` | 170,760 | `7d0b991ee3e0be7af01ad7ea8cd2beea6c00a25e679a0226b6737f079aafff86` |

Build Web with `--no-web-resources-cdn` (`flutter build web --release
--no-web-resources-cdn` / `flutter run -d chrome --no-web-resources-cdn`). That
bundles `canvaskit/**` into the build output so the engine does not load
CanvasKit from `www.gstatic.com`.

Notes:

- Keep APIs/files in sync when upgrading `drift` / `drift_flutter`; re-copy them
  from the resolved package in the local Pub cache and update the hashes here.
- `sqlite3.wasm` is the SQLite WASM module; `drift_worker.js` is the dedicated
  database worker. On Web, browser storage (IndexedDB/OPFS) is treated as a local
  cache/view, not the sole vault. Android is the vault; use JSONL export/import
  in Settings for backup and transfer.
- `favicon.png`, `icons/`, `index.html`, and `manifest.json` are the generated
  Flutter Web shell, branded for Driftline. With the local assets above and the
  build flag, no external URLs are loaded at runtime.
