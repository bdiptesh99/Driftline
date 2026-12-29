# AGENTS.md

Project-specific guidance for AI coding agents working on Driftline.

## Project Overview

Driftline is a personal thought repository, inference engine, and interactive 1-month mindspace visualizer:

- Capture unstructured thoughts with zero friction.
- Map inferred connections and trajectories between thoughts.
- Trace how fragments crystallize into decisions.
- View emotional regulation patterns when the mind feels foggy.

**Status:** Phase 1 MVP implemented. See `PHASE1_SCOPE.md` and `README.md`. Stack: Python 3.10, FastAPI/Uvicorn/Pydantic, stdlib `sqlite3`, static HTML/CSS/ES modules (no Node build step), Three.js 0.160.0 vendored locally.

## Guiding Principles

These principles apply to all work on Driftline. This list will grow over time.

1. **Ask when in doubt.** If requirements, scope, or an approach are unclear, stop and ask clarifying questions instead of guessing.
2. **Confirm before committing.** Never create a git commit without explicit user confirmation.

## Installed Skills

Skills are installed under `.opencode/skills/<skill-name>/SKILL.md` and discovered natively by OpenCode:

- `spec-driven-development` — define what to build; produce `SPEC.md` before writing code for non-trivial work.
- `test-driven-development` — prove behavior with tests; red-green-refactor.
- `code-review-and-quality` — review changes before merge.

More skills can be added later on demand. Do not install or preload every skill at once.

## Core Rules

- If a task matches an installed skill, invoke it with the `skill` tool before acting, and follow the full workflow — do not partially apply it.
- Do not skip steps a skill requires, such as spec, plan, tests, or verification.
- Update this file as the project evolves: stack, commands, conventions, and boundaries.

## Working Across Sessions

- If `SPEC.md`, `tasks/plan.md`, or `tasks/todo.md` exist, treat them as living documents and update them when scope or decisions change.
- At the start of a new session, read the relevant artifacts and check `git status` before acting.
- Treat recorded test results as a claim about a specific baseline: re-run checks if the code has moved since, or if the recorded baseline is unclear.

## Commands

All commands run from the repository root using the local `.venv` (no global tooling assumed):

- **Install (editable + dev deps):** `.\.venv\Scripts\python -m pip install -e ".[dev]"`
- **Tests:** `.\.venv\Scripts\python -m pytest -q`
- **Lint:** `.\.venv\Scripts\python -m ruff check src tests scripts` (rules: E, F, I, UP, B; line length 100)
- **Seed synthetic demo DB:** `.\.venv\Scripts\python scripts\seed_demo.py --db data\demo.db`
- **Run dev server:** `$env:DRIFTLINE_DB_PATH = "data\demo.db"; .\.venv\Scripts\python -m uvicorn driftline.main:app --host 127.0.0.1 --port 8791`
- **Type-check:** no type checker is configured yet.

Port `8765` is the app's built-in default, but pick another `--port` if it is taken on your machine. Static files are served directly from `src/driftline/web/`; hard-reload the browser after editing CSS/JS.

## Conventions

- **Backend layout:** `domain.py` (Pydantic models), `store/repository.py` (SQLite), `inference/` (deterministic v0), `lenses/` (projections), `api/routes.py` (HTTP), `app.py` (factory).
- **Frontend layout:** `web/index.html` + `styles.css`, `lenses.css`, `inspector.css`; ES modules under `web/js/` with one renderer per lens in `web/js/lenses/`. No bundler, no runtime CDN requests.
- **State and edges:** states are `spark | tension | anchor | decision`; edges are `echoes | pulls_toward | rubs_against | steadies` with status `suggested | accepted | rejected`. Inference only creates or updates `suggested` edges and never mutates accepted/rejected decisions. A user state override sets `state_origin` to user and is never overwritten.
- **IDs and hashes:** thought/edge IDs are UUIDs; `content_hash` is SHA-1 and is the only place SHA-1 is used.
- **Temperature:** optional nullable integer 1..5; unset by default. `1` is heavy/tense, `3` neutral, `5` calm/clear; the lens derives an inferred glow when unset without mutating stored data.
- **Decision UI:** accept/dismiss controls live only in the quiet inspector/drawer. Suggested edges render faint/dotted on canvases.
- **Fixtures/tests:** use synthetic data only (see `fixtures/phase1_demo.json`). Tests use `tmp_path` databases. No machine paths in committed files.
- **Writing tests:** follow test-driven-development; add a failing test before changing behavior, then run pytest and ruff.
- **Dependencies:** `ruff` and `pytest` are configured in `pyproject.toml`; FastAPI/Pydantic/Uvicorn are the only runtime deps. Keep frontend code dependency-free apart from vendored Three.js.

## Boundaries

- Never commit `.env`, credentials, or other secrets (see `.gitignore`).
- Thoughts are sensitive personal data: do not log raw thought content or send it to external services unless the spec explicitly allows it.
- Keep changes small and verifiable; do not add dependencies without a clear need.
- Do not create implementation files before the spec defines what they should do, except throwaway spikes the user explicitly requests.
