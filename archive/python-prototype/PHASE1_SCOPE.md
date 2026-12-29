# Spec: Driftline — Phase 1 MVP (V1)

Status: Approved for implementation

## Objective

Build a local-first, two-section web app for a single user's private thoughts:

1. **Capture:** One append-only, zero-friction thought input with optional temperature. No required folders, tags, or state picker.
2. **Lens:** A calm 30-day observatory with four lenses:
   - **Gravity:** Top 4–6 recurring clusters as soft floating clouds; size = recurrence, brightness = recency; one-off noise muted.
   - **Trajectory:** 30-day left-to-right timeline river of threads, edges, and decisions.
   - **Temperature:** Emotional glow highlighting anchor reflections vs. fog loops.
   - **Headspace:** 3D bubble field with auto-inferred clusters, weight-based size, proximity bridges, recency-driven depth, and cluster focus/dimming.

Inferred links are always suggestions. The user remains the author: suggested edges can only be accepted or dismissed through a quiet inspector/drawer, never applied silently or shown as confirmed truth on the main canvas.

## Tech Stack

- Python 3.10, local `.venv`, pip
- Backend: FastAPI, Uvicorn, Pydantic v2, stdlib `sqlite3`
- Frontend: static HTML/CSS/ES modules served by the same Python backend
- 3D: Three.js pinned and vendored locally under `src/driftline/web/vendor/` with license and manifest; no runtime CDN
- Tests: pytest, httpx via FastAPI `TestClient`

## Commands

```powershell
# Setup
python -m venv .venv
.venv\Scripts\python -m pip install -e ".[dev]"

# Test
.venv\Scripts\python -m pytest

# Lint
.venv\Scripts\python -m ruff check src tests scripts

# Seed synthetic demo data (ignored DB)
.venv\Scripts\python scripts\seed_demo.py --db data\demo.db

# Run demo
$env:DRIFTLINE_DB_PATH="data\demo.db"; .venv\Scripts\python -m uvicorn driftline.main:app --port 8765

# Run against local personal DB (ignored)
$env:DRIFTLINE_DB_PATH="data\driftline.db"; .venv\Scripts\python -m uvicorn driftline.main:app --port 8765
```

## Project Structure

```text
src/driftline/
  main.py                 # app entry point
  app.py                  # FastAPI factory + static serving
  config.py               # env-driven settings, no machine paths
  domain.py               # enums, Pydantic models, validation
  store/repository.py     # SQLite schema + append-only repository
  inference/similarity.py # deterministic TF-IDF / cosine utilities
  inference/rules.py      # state classification + edge heuristics
  inference/llm.py        # provider adapter protocol + no-op default
  inference/service.py    # inference orchestration
  lenses/                 # gravity, trajectory, temperature, headspace projections
  api/routes.py           # /api endpoints
  web/                    # index.html, styles.css, js modules, vendored Three.js
fixtures/phase1_demo.json # synthetic ~30-day thoughts, no real personal data
scripts/seed_demo.py      # seeds fixture into an ignored DB path
tests/                    # unit + API + fixture integration tests
data/                     # ignored runtime databases only
```

## Data Contract

### Thought

| Field | Type | Rules |
|---|---|---|
| `id` | UUID string, PK | Stable primary identifier |
| `content` | text | Required, trimmed, 1–4000 chars, append-only |
| `content_hash` | SHA-1 hex | Of normalized content; dedupe/integrity/provenance only, non-unique |
| `created_at` | UTC ISO-8601 | Capture time |
| `state` | `spark \| tension \| anchor \| decision` | Effective display state |
| `state_origin` | `inferred \| user` | User override never overwritten by inference |
| `state_confidence` | float 0..1 or null | Present for inferred states |
| `temperature` | int 1..5 or null | Optional self-report, unset by default; 1 = tense/heavy, 3 = neutral, 5 = clear/calm |

### Edge

| Field | Type | Rules |
|---|---|---|
| `id` | UUID string, PK | |
| `from_thought_id`, `to_thought_id` | FK → thoughts | No self-edges |
| `kind` | `echoes \| pulls_toward \| rubs_against \| steadies` | Display labels Echoes / Pulls toward / Rubs against / Steadies |
| `status` | `suggested \| accepted \| rejected` | Inference only writes `suggested` |
| `method` | `similarity \| rule \| llm:<model> \| user` | Provenance |
| `confidence` | float 0..1 | |
| `inference_version` | string | e.g. `v0-rules-1` |
| `reason` | text | Human-readable explanation |
| `evidence_json` | JSON object | Shared terms, similarity, cues |
| `created_at`, `decided_at` | UTC ISO-8601 / nullable | |

Direction:
- `echoes`, `rubs_against`: symmetric; canonicalized to one unordered pair row.
- `pulls_toward`: earlier thought → later decision/direction.
- `steadies`: steadying anchor/reflection → tension it calms.

Uniqueness: one row per `(from_thought_id, to_thought_id, kind)`. Re-running inference updates only rows still in `suggested`; accepted/rejected rows are never overwritten.

Clusters and lens geometries are derived per request in Phase 1. No persistent cluster table until pin/rename exists.

## Inference v0 Boundary

- Deterministic, local-only, no network calls; runs after capture and via manual `POST /api/inference/run`.
- **Similarity:** normalize/tokenize with small English stopword list, TF-IDF cosine over the 30-day window. Initial thresholds are tunable constants in inference config.
- **Rules:** cue-lexicon state classification (default low-confidence `spark`) and heuristics for all four edge kinds. Every output carries confidence, reason, evidence, and `inference_version = "v0-rules-1"`.
- **LLM:** `InferenceEnricher` protocol with a no-op default. No provider wired; no paid cloud dependency. Future provider must be explicitly opt-in and suggestion-only.
- **Derived temperature:** user `temperature` is canonical; when absent, lens C derives a clearly marked inferred glow from state and language cues without mutating the stored thought.

## Testing Strategy

- Unit tests for hashing, state rules, similarity, edge heuristics, and each lens projection.
- Integration tests through FastAPI `TestClient` with temporary SQLite DBs.
- Fixture test with frozen clock asserting all states and all four edge kinds appear, outputs are deterministic, and user decisions survive re-inference.
- Manual/browser check of static UI with seeded demo DB.

## Boundaries

- **Always:** Keep personal data out of Git; seed only synthetic fixtures; never auto-accept inferred links; protect user overrides; run tests before completion; update AGENTS.md commands as the project evolves.
- **Ask first:** Adding dependencies beyond the approved minimal set; schemas beyond this contract; committing/pushing (always confirm explicitly).
- **Never:** Commit `.env`, keys, DBs, personal journals, or hardcoded machine paths; fetch remote scripts at runtime; silently mutate thought content; add streaks or modal nudges.

## Success Criteria

- Capture API/UI accepts a thought with optional temperature and no required state/tag/folder.
- Blank content and out-of-range temperatures are rejected; valid capture persists and classifies state automatically.
- Suggested edges from inference never overwrite accepted/rejected decisions; re-running inference is idempotent for user decisions.
- All four lens endpoints return useful 30-day data for the synthetic fixture, and all four lenses render in the browser switcher.
- Quiet inspector allows viewing a suggested edge and Accept/Dismiss actions, plus user state override.
- `.gitignore` blocks DBs, runtime data, env files; only synthetic fixture is tracked.
- Tests pass; lint passes.

## Out of Scope (Deferred)

- Optional cluster pin/rename persistence — later; Phase 1 derives clusters.
- Real LLM provider — adapter/no-op only; wire only after schema/lenses prove out.
- Desktop/exe packaging — browser UI first.
- Nudges UI beyond opt-in default-off setting — reserved setting only.
- Multi-user/auth/sync, imports, exports, reminders, streaks — not local single-user Phase 1.

## Open Questions

None blocking. Resolved in plan approval: Option A Python-only stack, Three.js vendored/pinned, optional 1..5 temperature, auto-inferred state with later user override, no-op LLM adapter, UUID IDs + SHA-1 content hash, inspector-only edge decisions.
