# Phase 1 Inference & Lens Reference (deterministic v0)

Reusable behavior notes extracted from the archived Python prototype (`archive/python-prototype/src/driftline/`). The Flutter port should preserve these deterministic defaults and rules unless a later spec changes them. Reference fixture: `fixtures/phase1_demo.json` (19 synthetic thoughts, 30-day window, 5 recurring clusters, 11 suggested edges, 2 decisions).

## Vocabulary

- **States:** `spark` | `tension` | `anchor` | `decision` (labels Spark, Tension, Anchor, Decision). Default when no cue matches: `spark`, confidence `0.35`.
- **Edges:** `echoes` (Echoes), `pulls_toward` (Pulls toward), `rubs_against` (Rubs against), `steadies` (Steadies).
- **Edge status:** `suggested` | `accepted` | `rejected`. Inference may create/update only `suggested` edges; accepted/rejected decisions are immutable to inference and rejected edges never render in lenses.
- **State origin:** `inferred` | `user`. User overrides are never overwritten by inference.
- **Content hash:** `sha1(casefold(collapse_whitespace(trim(content))))` lowercase hex; not a security hash, used for bundle merge/identity alongside UUID.
- **Window:** 30-day rolling window ending at "now" (inclusive `now - 30d .. now`).

## 1. Deterministic state classifier

Cue lists are casefolded substring/word-prefix matches (entries with spaces/apostrophes use raw substring; single words use `\b` word-boundary prefix):

- **decision:** decid, decision, choose, chose, chosen, commit, settled on, final answer, final call, going with, going to, plan to, conclusion, resolved to, i'm doing
- **tension:** worr, anxi, tension, tense, stuck, conflict, torn, overwhelm, fog, uncertain, doubt, dread, stress, frustrat, unresolved, should, afraid, fear, guilt, uneasy, heavy, can't, cannot, what if i fail
- **anchor:** anchor, ground, steady, calm, clear, clarity, enough, accept, peace, root, grateful, balance, center, breathe, rested, gentle, ease, settled, present
- **spark:** what if, curious, idea, maybe, wonder, could, imagine, explor, spark, tangent, perhaps, might, question, suppose

Scoring:

1. Collect matched cues per state.
2. No matches → `spark`, confidence `0.35`, no cues.
3. Otherwise pick state with the most matched cues. Tie priority: `tension > decision > anchor > spark`.
4. Confidence = `round(min(0.95, 0.55 + 0.10 * (matches - 1)), 2)`.

## 2. Text similarity

- Lowercase; tokenize `[a-z0-9]+`; drop tokens shorter than 2 chars and stopwords (`archive/python-prototype/src/driftline/inference/similarity.py` is canonical for the list).
- Light stemming: `ies→y` (len>4), strip `ing` (len>5, base len≥3), strip `ed` (len>4, base len≥3), strip trailing `s` (len>3, not `ss`); common words (evening, morning, feeling, etc.) are in `NO_STEM`.
- TF-IDF: `idf = ln((1 + N) / (1 + df)) + 1`; term weight `= (1 + ln(count)) * idf`; cosine similarity rounded to 4 decimals (clamped to 1.0).
- Shared terms ranked by `idf` descending (tie alphabetical), top 5 exposed in evidence.

## 3. Edge suggestions (`INFERENCE_VERSION = "v0-rules-1"`)

Pairs are processed in chronological order `(created_at, id)`; pairs with no shared token are skipped. First matching rule wins per pair:

| Order | Kind | Condition | Direction | Confidence | Rule id |
|---|---|---|---|---|---|
| 1 | `steadies` | earlier `tension`, later `anchor`, gap ≤ 7 days, similarity ≥ 0.05 | later → earlier | `0.55 + 0.35*sim` (+0.08 if both temperatures set and later > earlier) | `anchor_follows_tension` |
| 2 | `pulls_toward` | later `decision`, earlier not `decision`, similarity ≥ 0.12 | earlier → later | `0.52 + 0.35*sim` | `decision_crystallized` |
| 3 | `rubs_against` | conflict cue in either thought, similarity ≥ 0.15 | earlier → later | `0.52 + 0.30*sim + 0.05*min(2, conflict_cues)` | `contrast_cue` |
| 4 | `echoes` | similarity ≥ 0.48 | earlier → later | `0.45 + 0.50*sim` | `strong_similarity` |

- Conflict patterns: `\bbut\b`, `\bhowever\b`, `\binstead\b`, `\balthough\b`, `\bthough\b`, `\byet\b`, `\bon the other hand\b`, `\btrade-?off\b`, `\bconflict\b`, `\btorn between\b`, `\beither\b`, `\bshouldn'?t\b`, `\bshould not\b`, `\bcan'?t\b`, `\bcannot\b`, `\bresist\b`.
- Confidence clamped to `[0.05, 0.95]`, rounded 2 decimals. Sorted by confidence desc, then `from_thought_id`, `to_thought_id`, `kind`. Cap: **36** suggestions per run.
- Evidence stored with each suggestion: `similarity`, `shared_terms`, endpoint `states`, plus rule-specific fields.
- Persistence: unique `(from_thought_id, to_thought_id, kind)`; upsert updates only when existing status is `suggested`.

## 4. Clustering (shared by all lenses)

- Process thoughts chronologically `(created_at, id)`.
- Greedy assignment to the most similar existing cluster **centroid** (cosine on TF-IDF vectors); join if similarity ≥ **0.20**, else start a new cluster. (Centroid is the sum of member vectors, compared by cosine — prevents single-bridge chaining.)
- Groups with **≥ 2 thoughts** are recurring clusters; singletons are unclustered ("resting quietly / drifting").
- Cluster label = top 2 terms by summed `idf` across members, joined with ` · `; top 3 terms kept as `terms`.
- Cluster id = `c-` + first 8 hex chars of SHA-1 of sorted member ids joined by `|`.
- `dominant_state` = majority state, tie priority `tension > decision > anchor > spark`.
- Recency per thought = `clamp(1 - age_days / window_days, 0, 1)`, rounded 3; cluster recency = average over members.
- Sort clusters: size desc, recency desc, label asc, id asc.

## 5. Lens projections

### Gravity
- Top **6** recurring clusters displayed; overflow clusters + unclustered thoughts counted as muted.
- Brightness = `0.35 + 0.65 * recency`. Size = cluster size.

### Trajectory
- Up to **8** recurring clusters become lanes, plus a `Drifting` lane for unclustered thoughts; lanes sorted by `start_day`, label, id.
- Day position = fraction of the 30-day window × 30 (4 decimals).
- Active edges = non-rejected edges with both endpoints in window; edges carry from/to thought, from/to thread, kind, status, confidence.
- Decisions = thoughts with state `decision`; events: `crystallize` for decisions, `merge` for cross-thread active edges.

### Temperature
- User temperature is canonical when set; otherwise inferred (marked `inferred`):
  - Base by state: decision `4.0`, anchor `4.4`, spark `3.0`, tension `2.0`.
  - Add `+0.25 * min(positive_hits, 2)` and `-0.25 * min(negative_hits, 2)` (substring matches).
  - Positive words: calm, clear, steady, grateful, ease, relief, ground, breath, gentle, hope.
  - Negative words: worr, anxi, stuck, fog, overwhelm, dread, stress, fear, tense, tired, heavy.
  - Clamp `1.0..5.0`, round 2.
- Bands: `≤ 2.5` tense, `≥ 3.5` calm, else neutral.
- **Anchor reflections:** any recurring cluster with ≥ 1 `anchor` member. Score = `anchor_count*2 + steadying_edges*1.5 + (avg_temperature - 3.0)`, where `steadying_edges` counts non-rejected `steadies` edges originating in the cluster. Top **6** by score desc, label, id.
- **Fog loops:** recurring cluster with size ≥ 2, ≥ 2 `tension` members, no `decision` member, and no member on the source side of an **accepted** `pulls_toward` edge to a `decision`. Score = `tension_count*1.5 + (3.0 - avg_temperature)`. Top **6** by score desc, label, id.

### Headspace
- Up to **8** recurring clusters. Centers placed on a ring in cluster-id order: `angle = 2π*i/n - π/2`, `x = cos(angle)*0.62`, `y = sin(angle)*0.48`, `z = -0.12 + 0.24*(i % 2)`; single cluster at origin.
- Thought position: cluster center + deterministic jitter seeded from `sha1(thought_id)` (first 16 hex chars) with spread `0.12 + 0.035*min(cluster_size, 6)` (unclustered: origin, spread `0.22`).
- Z adjustment: `+ (recency - 0.5)*0.35`; `+0.18` for tension; `-0.14` for decision/anchor. Clamp each axis to `[-1, 1]`.
- Bridges = non-rejected edges whose endpoints belong to different clusters (or one clustered / one unclustered). For each bridge, both endpoint positions move 26% toward the midpoint of their cluster centers (unclustered center = origin).
- Bubble weight = `clamp(0.55 + 0.25*sqrt(cluster_size) + 0.14*degree, 0.5, 2.2)`.
- Flags: `active` = tension OR (spark AND recency ≥ 0.5); `settled` = decision/anchor; `bridge_count` per thought.

## 6. Fixture-backed fallback for Flutter Phase 1

The Flutter inference layer should expose an embeddings adapter (`embed(text) -> List<double>`, with `model_name` + `embedding_version` stored alongside derived vectors). Phase 1 uses the deterministic/fixture-backed fallback implementing the token/cluster/edge rules above; a local ONNX adapter can replace embeddings later without changing storage contracts. Any LLM classifier stays an optional no-op-by-default adapter.
