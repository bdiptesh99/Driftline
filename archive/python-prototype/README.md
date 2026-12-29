> **Archived Python prototype.** This was the Phase 1 Python/FastAPI implementation. Driftline has pivoted to a Flutter-first architecture (see the repository root `README.md`, `AGENTS.md`, and `docs/`). Kept for reference only; not part of the runtime path.

# Driftline (Python prototype)

A local-first personal thought repository, inference engine, and interactive 30-day mindspace visualizer. Capture unstructured thoughts with zero friction, map inferred connections and trajectories, trace how fragments crystallize into decisions, and view emotional regulation patterns when your mind feels foggy.

Phase 1 MVP: a two-section web app served by a local Python backend.

- **Capture** — one append-only thought input with an optional 1–5 temperature (unset by default). No folders, tags, or required state picker.
- **Lens** — a 30-day observatory with four views:
  - **Gravity**: recurring themes as soft floating clouds; one-off thoughts rest quietly off the map.
  - **Trajectory**: a left-to-right timeline of threads, suggested links, and decisions.
  - **Temperature**: emotional glow contrasting anchor reflections with fog loops.
  - **Headspace**: a 3D bubble field of clusters with focus/dimming, drag, and zoom.
- **Quiet inspector** — open any thought, cluster, or link to see provenance. Suggested links can only be accepted or dismissed here, never silently. You can also override a thought's state; inference never overwrites your choice.

All inferred links are suggestions. There is no paid cloud dependency and no default network call: the default LLM adapter is a no-op, and Three.js is vendored locally.

## Requirements

- Python 3.10+
- Windows PowerShell commands shown below (adapt to your shell elsewhere)

## Setup

```powershell
python -m venv .venv
.\.venv\Scripts\python -m pip install --upgrade pip
.\.venv\Scripts\python -m pip install -e ".[dev]"
```

Copy `.env.example` to `.env` if you want to override settings such as `DRIFTLINE_DB_PATH`, `DRIFTLINE_HOST`, or `DRIFTLINE_PORT`. The app reads environment variables directly; `.env` files are not loaded automatically.

## Run

Seed synthetic demo data (writes to the ignored `data/demo.db`):

```powershell
.\.venv\Scripts\python scripts\seed_demo.py --db data\demo.db
```

Start the local server against that database:

```powershell
$env:DRIFTLINE_DB_PATH = "data\demo.db"
.\.venv\Scripts\python -m uvicorn driftline.main:app --host 127.0.0.1 --port 8791
```

Open <http://127.0.0.1:8791/>. Omit `DRIFTLINE_DB_PATH` to use `data/driftline.db` for real (local-only) thoughts. The built-in default port is `8765`; pass `--port` if that port is already in use.

## Verify

```powershell
.\.venv\Scripts\python -m pytest -q
.\.venv\Scripts\python -m ruff check src tests scripts
```

Tests cover domain/repository behavior, inference, all four lens projections, the HTTP API, fixture seeding, and local-only static asset serving.

## Project Layout

```text
PHASE1_SCOPE.md             Phase 1 spec and acceptance criteria
tasks/                      Plan and checklist
fixtures/phase1_demo.json   Synthetic 30-day demo dataset
scripts/seed_demo.py        Recreate an ignored SQLite DB from the fixture
src/driftline/
  config.py                 Environment-based settings
  domain.py                 Pydantic models: thoughts, edges, states, temperatures
  store/repository.py       SQLite persistence and migrations
  inference/                State classifier, TF-IDF similarity, edge rules, no-op LLM
  lenses/                   Deterministic Gravity, Trajectory, Temperature, Headspace projections
  api/routes.py             FastAPI JSON API under /api
  app.py / main.py          App factory and ASGI entry point
  web/                      Static HTML/CSS/ES modules (no build step)
    vendor/                 Pinned Three.js 0.160.0 + license + manifest
tests/                      Pytest suite
```

## API Overview

- `GET /api/health`
- `POST /api/thoughts`, `GET /api/thoughts?days=30`
- `PATCH /api/thoughts/{id}/state`
- `GET /api/edges?status=suggested|accepted|rejected`
- `POST /api/edges/{id}/accept`, `POST /api/edges/{id}/reject`
- `POST /api/inference/run`
- `GET /api/lenses/{gravity,trajectory,temperature,headspace}?days=30`

## Privacy and Data

- Thought content is sensitive. Nothing is logged or sent to external services; the default inference is local and deterministic.
- Runtime databases (`*.db`) and `data/` are git-ignored. Only synthetic fixtures belong in the repository.
- Three.js is vendored at `src/driftline/web/vendor/three.module.js` with its license and manifest; the UI makes no CDN requests.
