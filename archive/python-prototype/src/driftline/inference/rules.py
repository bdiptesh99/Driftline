from __future__ import annotations

import re
from collections.abc import Sequence
from dataclasses import dataclass, field

from driftline.domain import (
    EdgeKind,
    EdgeSuggestion,
    Thought,
    ThoughtState,
)
from driftline.inference.similarity import SimilarityIndex

INFERENCE_VERSION = "v0-rules-1"

STATE_CUES: dict[ThoughtState, tuple[str, ...]] = {
    ThoughtState.decision: (
        "decid",
        "decision",
        "choose",
        "chose",
        "chosen",
        "commit",
        "settled on",
        "final answer",
        "final call",
        "going with",
        "going to",
        "plan to",
        "conclusion",
        "resolved to",
        "i'm doing",
    ),
    ThoughtState.tension: (
        "worr",
        "anxi",
        "tension",
        "tense",
        "stuck",
        "conflict",
        "torn",
        "overwhelm",
        "fog",
        "uncertain",
        "doubt",
        "dread",
        "stress",
        "frustrat",
        "unresolved",
        "should",
        "afraid",
        "fear",
        "guilt",
        "uneasy",
        "heavy",
        "can't",
        "cannot",
        "what if i fail",
    ),
    ThoughtState.anchor: (
        "anchor",
        "ground",
        "steady",
        "calm",
        "clear",
        "clarity",
        "enough",
        "accept",
        "peace",
        "root",
        "grateful",
        "balance",
        "center",
        "breathe",
        "rested",
        "gentle",
        "ease",
        "settled",
        "present",
    ),
    ThoughtState.spark: (
        "what if",
        "curious",
        "idea",
        "maybe",
        "wonder",
        "could",
        "imagine",
        "explor",
        "spark",
        "tangent",
        "perhaps",
        "might",
        "question",
        "suppose",
    ),
}

TIE_PRIORITY = (
    ThoughtState.tension,
    ThoughtState.decision,
    ThoughtState.anchor,
    ThoughtState.spark,
)

CONFLICT_PATTERNS = (
    r"\bbut\b",
    r"\bhowever\b",
    r"\binstead\b",
    r"\balthough\b",
    r"\bthough\b",
    r"\byet\b",
    r"\bon the other hand\b",
    r"\btrade-?off\b",
    r"\bconflict\b",
    r"\btorn between\b",
    r"\beither\b",
    r"\bshouldn'?t\b",
    r"\bshould not\b",
    r"\bcan'?t\b",
    r"\bcannot\b",
    r"\bresist\b",
)


@dataclass(frozen=True)
class StateClassification:
    state: ThoughtState
    confidence: float
    cues: list[str] = field(default_factory=list)


@dataclass(frozen=True)
class InferenceConfig:
    weak_similarity: float = 0.25
    strong_similarity: float = 0.48
    pull_similarity: float = 0.12
    rub_similarity: float = 0.15
    steady_similarity: float = 0.05
    steady_max_days: int = 7
    max_suggestions: int = 36
    inference_version: str = INFERENCE_VERSION


def _cue_present(text: str, cue: str) -> bool:
    if " " in cue or "'" in cue:
        return cue in text
    return re.search(rf"\b{re.escape(cue)}", text) is not None


def classify_state(content: str) -> StateClassification:
    text = content.casefold()
    scores: dict[ThoughtState, list[str]] = {}
    for state, cues in STATE_CUES.items():
        matched = [cue for cue in cues if _cue_present(text, cue)]
        if matched:
            scores[state] = matched
    if not scores:
        return StateClassification(ThoughtState.spark, 0.35, [])
    best_state = max(
        scores,
        key=lambda state: (len(scores[state]), -TIE_PRIORITY.index(state)),
    )
    best_cues = scores[best_state]
    confidence = round(min(0.95, 0.55 + 0.1 * (len(best_cues) - 1)), 2)
    return StateClassification(best_state, confidence, best_cues)


def _conflict_cues(content: str) -> list[str]:
    text = content.casefold()
    matched: list[str] = []
    for pattern in CONFLICT_PATTERNS:
        found = re.search(pattern, text)
        if found:
            matched.append(found.group(0))
    return matched


def _clamp_confidence(value: float) -> float:
    return round(max(0.05, min(0.95, value)), 2)


def generate_edge_suggestions(
    thoughts: Sequence[Thought],
    *,
    config: InferenceConfig | None = None,
) -> list[EdgeSuggestion]:
    config = config or InferenceConfig()
    ordered = sorted(thoughts, key=lambda item: (item.created_at, item.id))
    if len(ordered) < 2:
        return []
    index = SimilarityIndex({thought.id: thought.content for thought in ordered})
    candidates: list[EdgeSuggestion] = []

    for i, earlier in enumerate(ordered):
        for later in ordered[i + 1 :]:
            similarity = index.cosine(earlier.id, later.id)
            shared = index.shared_terms(earlier.id, later.id)
            if not shared:
                continue
            gap_days = (later.created_at - earlier.created_at).total_seconds() / 86400.0
            base_evidence: dict[str, object] = {
                "similarity": similarity,
                "shared_terms": shared,
                "states": [earlier.state.value, later.state.value],
            }
            suggestion: EdgeSuggestion | None = None

            # Steadies: a later anchor/reflection calms an earlier tension.
            if (
                earlier.state is ThoughtState.tension
                and later.state is ThoughtState.anchor
                and gap_days <= config.steady_max_days
                and similarity >= config.steady_similarity
            ):
                confidence = 0.55 + 0.35 * similarity
                if (
                    earlier.temperature is not None
                    and later.temperature is not None
                    and later.temperature > earlier.temperature
                ):
                    confidence += 0.08
                suggestion = EdgeSuggestion(
                    from_thought_id=later.id,
                    to_thought_id=earlier.id,
                    kind=EdgeKind.steadies,
                    method="rule",
                    confidence=_clamp_confidence(confidence),
                    inference_version=config.inference_version,
                    reason=(
                        f"Anchor reflection within {gap_days:.1f} days of tension; "
                        f"shared: {', '.join(shared[:3])}"
                    ),
                    evidence={
                        **base_evidence,
                        "rule": "anchor_follows_tension",
                        "follows_after_days": round(gap_days, 2),
                    },
                )

            # Pulls toward: an earlier thought feeds a later decision/direction.
            elif (
                later.state is ThoughtState.decision
                and earlier.state is not ThoughtState.decision
                and similarity >= config.pull_similarity
            ):
                confidence = 0.52 + 0.35 * similarity
                suggestion = EdgeSuggestion(
                    from_thought_id=earlier.id,
                    to_thought_id=later.id,
                    kind=EdgeKind.pulls_toward,
                    method="rule",
                    confidence=_clamp_confidence(confidence),
                    inference_version=config.inference_version,
                    reason=(
                        "Earlier thought shares ground with a later decision; "
                        f"shared: {', '.join(shared[:3])}"
                    ),
                    evidence={
                        **base_evidence,
                        "rule": "decision_crystallized",
                        "decision_state": later.state.value,
                    },
                )

            # Rubs against: shared topic plus contrast/trade-off language.
            else:
                earlier_conflicts = _conflict_cues(earlier.content)
                later_conflicts = _conflict_cues(later.content)
                if (
                    (earlier_conflicts or later_conflicts)
                    and similarity >= config.rub_similarity
                ):
                    confidence = 0.52 + 0.3 * similarity + 0.05 * min(
                        2, len(earlier_conflicts) + len(later_conflicts)
                    )
                    suggestion = EdgeSuggestion(
                        from_thought_id=earlier.id,
                        to_thought_id=later.id,
                        kind=EdgeKind.rubs_against,
                        method="rule",
                        confidence=_clamp_confidence(confidence),
                        inference_version=config.inference_version,
                        reason=(
                            "Shared theme with contrast words; "
                            f"shared: {', '.join(shared[:3])}"
                        ),
                        evidence={
                            **base_evidence,
                            "rule": "contrast_cue",
                            "conflict_cues": earlier_conflicts + later_conflicts,
                        },
                    )
                elif similarity >= config.strong_similarity:
                    confidence = 0.45 + 0.5 * similarity
                    suggestion = EdgeSuggestion(
                        from_thought_id=earlier.id,
                        to_thought_id=later.id,
                        kind=EdgeKind.echoes,
                        method="similarity",
                        confidence=_clamp_confidence(confidence),
                        inference_version=config.inference_version,
                        reason=f"Recurring theme; shared: {', '.join(shared[:3])}",
                        evidence={
                            **base_evidence,
                            "rule": "strong_similarity",
                        },
                    )

            if suggestion is not None:
                candidates.append(suggestion)

    candidates.sort(
        key=lambda item: (
            -item.confidence,
            item.from_thought_id,
            item.to_thought_id,
            item.kind.value,
        )
    )
    return candidates[: config.max_suggestions]
