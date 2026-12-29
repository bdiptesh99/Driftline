# Phase 1 Implementation Plan

## Approach

Build the smallest complete vertical slices in this order, keeping every behavior testable locally without Node or network at runtime:

1. **Foundation:** package config, domain models, SQLite repository with migrations, env example, ignore rules, venv/dependencies.
2. **Inference v0:** deterministic state classifier, TF-IDF similarity, rule edge suggestions, no-op LLM adapter, orchestration with suggestion-only upserts.
3. **Capture API + lens projections:** create/list thoughts, edge accept/reject, state override, and four deterministic lens endpoints over a 30-day window.
4. **Fixture data + demo seeding:** synthetic 30-day dataset covering all states, edge kinds, clusters, anchors, and fog loops.
5. **Browser UI:** calm two-section shell, capture form, lens switcher, four renderers (SVG + Three.js), quiet inspector drawer.
6. **Verification:** pytest suite, ruff, fixture run, live local server/browser check, docs/AGENTS update.

## Key Risks

- Lexical similarity gives noisy edges on short text → tune thresholds against fixture and unit cases; cap one suggestion per pair; keep suggestions clearly dotted/unconfirmed.
- Three.js ES module availability/vendor layout → pin a known version and verify files locally; provide graceful fallback if WebGL unavailable.
- No Node test runner for frontend → keep JS dependency-light and verify in the in-app browser plus static/API tests.

## Tasks

- [x] Task: Write Phase 1 spec + plan/todo artifacts
  - Acceptance: `PHASE1_SCOPE.md`, `tasks/plan.md`, `tasks/todo.md` exist with locked decisions and testable criteria.
  - Verify: manual read / `git status`.
  - Files: `PHASE1_SCOPE.md`, `tasks/plan.md`, `tasks/todo.md`
- [x] Task: Repository hygiene and Python project setup
  - Acceptance: `.gitignore` ignores DBs/data/env while keeping `.env.example`; `pyproject.toml` installs package + dev deps; `.venv` created.
  - Verify: `git check-ignore` checks; `.venv\Scripts\python -m pytest --version`.
  - Files: `.gitignore`, `.env.example`, `pyproject.toml` (or requirements)
- [x] Task: Domain + SQLite repository (tests first)
  - Acceptance: thought create/list/state override, SHA-1 content hash, edge upsert suggestion-only, accept/reject protects decisions.
  - Verify: targeted pytest files pass.
  - Files: `src/driftline/domain.py`, `config.py`, `store/repository.py`, tests
- [x] Task: Inference v0 (tests first)
  - Acceptance: state cues + default Spark; TF-IDF similarity; four edge kinds with provenance; no-op LLM adapter; deterministic/idempotent; fixture yields all kinds.
  - Verify: inference pytest files pass.
  - Files: `src/driftline/inference/*.py`, tests, fixture
- [x] Task: Lens projections (tests first)
  - Acceptance: Gravity top clusters/muted noise; Trajectory threads/edges/decisions; Temperature anchors/fog loops; Headspace points/clusters/bridges/z-depth deterministic.
  - Verify: lens pytest files pass.
  - Files: `src/driftline/lenses/*.py`, tests
- [x] Task: FastAPI app + static serving (tests first)
  - Acceptance: thought capture validates; edges accept/reject; state override; lens routes; static index served; validation errors correct.
  - Verify: API pytest files pass.
  - Files: `src/driftline/app.py`, `main.py`, `api/routes.py`, tests
- [x] Task: Fixture + demo seed script
  - Acceptance: seed creates synthetic 30-day DB relative to now; no real data; all states/kinds appear.
  - Verify: fixture test + run seed script.
  - Files: `fixtures/phase1_demo.json`, `scripts/seed_demo.py`
- [x] Task: Browser UI + lenses + inspector
  - Acceptance: two-section UI; capture with optional temp; lens tabs; four visualizations; quiet inspector Accept/Dismiss; state override; no runtime CDN.
  - Verify: in-app browser/local server check, no console errors.
  - Files: `src/driftline/web/**`, vendored Three.js + manifest
- [x] Task: Documentation + final verification
  - Acceptance: README/AGENTS commands updated; full pytest + ruff pass; demo seeded/rendered.
  - Verify: full pytest, ruff, live smoke check.
  - Files: `README.md`, `AGENTS.md`
