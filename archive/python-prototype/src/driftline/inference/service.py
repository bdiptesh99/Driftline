from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime, timedelta

from driftline.domain import (
    EdgeSuggestion,
    StateOrigin,
    Thought,
    ThoughtCreate,
    ThoughtState,
    ensure_utc,
    utc_now,
)
from driftline.inference.llm import InferenceEnricher, NoOpEnricher
from driftline.inference.rules import (
    InferenceConfig,
    classify_state,
    generate_edge_suggestions,
)
from driftline.store.repository import Repository


@dataclass(frozen=True)
class InferenceRunResult:
    thought_count: int
    suggestion_count: int
    inference_version: str
    enricher: str


class InferenceService:
    def __init__(
        self,
        repo: Repository,
        *,
        config: InferenceConfig | None = None,
        window_days: int = 30,
        enricher: InferenceEnricher | None = None,
    ) -> None:
        self.repo = repo
        self.config = config or InferenceConfig()
        self.window_days = window_days
        self.enricher = enricher or NoOpEnricher()

    def _record(
        self,
        content: str,
        temperature: int | None,
        *,
        created_at: datetime,
    ) -> Thought:
        payload = ThoughtCreate(content=content, temperature=temperature)
        classification = classify_state(payload.content)
        return self.repo.insert_thought(
            content=payload.content,
            state=classification.state,
            state_origin=StateOrigin.inferred,
            state_confidence=classification.confidence,
            temperature=payload.temperature,
            created_at=ensure_utc(created_at),
        )

    def capture_thought(
        self,
        content: str,
        temperature: int | None = None,
        *,
        now: datetime | None = None,
    ) -> Thought:
        effective_now = ensure_utc(now or utc_now())
        thought = self._record(content, temperature, created_at=effective_now)
        self.run_inference(now=effective_now)
        return self.repo.get_thought(thought.id)

    def record_thought(
        self,
        content: str,
        temperature: int | None = None,
        *,
        created_at: datetime,
    ) -> Thought:
        """Record a thought without running inference (used by fixture seeding)."""

        return self._record(content, temperature, created_at=created_at)

    def run_inference(self, *, now: datetime | None = None) -> InferenceRunResult:
        effective_now = ensure_utc(now or utc_now())
        since = effective_now - timedelta(days=self.window_days)
        thoughts = self.repo.list_thoughts(since=since, until=effective_now)
        suggestions = generate_edge_suggestions(thoughts, config=self.config)

        extra = self.enricher.enrich(thoughts, suggestions)
        if extra:
            merged: dict[tuple[str, str, str], EdgeSuggestion] = {
                (item.from_thought_id, item.to_thought_id, item.kind.value): item
                for item in suggestions
            }
            for item in extra:
                if item.from_thought_id == item.to_thought_id:
                    continue
                if item.confidence < 0 or item.confidence > 1:
                    continue
                key = (item.from_thought_id, item.to_thought_id, item.kind.value)
                current = merged.get(key)
                if current is None or item.confidence > current.confidence:
                    merged[key] = item
            suggestions = list(merged.values())

        if suggestions:
            self.repo.upsert_edge_suggestions(suggestions, now=effective_now)
        return InferenceRunResult(
            thought_count=len(thoughts),
            suggestion_count=len(suggestions),
            inference_version=self.config.inference_version,
            enricher=self.enricher.name,
        )

    @staticmethod
    def states_in_window(thoughts: list[Thought]) -> dict[ThoughtState, int]:
        counts: dict[ThoughtState, int] = {state: 0 for state in ThoughtState}
        for thought in thoughts:
            counts[thought.state] += 1
        return counts
