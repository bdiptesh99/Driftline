from __future__ import annotations

from collections.abc import Sequence
from typing import Protocol, runtime_checkable

from driftline.domain import EdgeSuggestion, Thought


@runtime_checkable
class InferenceEnricher(Protocol):
    """Optional pass layered on top of deterministic inference.

    Implementations must return suggestions only. They must never mutate
    thoughts, accept/reject edges, or make network calls without explicit
    user opt-in.
    """

    name: str

    def enrich(
        self,
        thoughts: Sequence[Thought],
        suggestions: Sequence[EdgeSuggestion],
    ) -> list[EdgeSuggestion]: ...


class NoOpEnricher:
    """Phase 1 default: deterministic inference only, zero network calls."""

    name = "noop"

    def enrich(
        self,
        thoughts: Sequence[Thought],
        suggestions: Sequence[EdgeSuggestion],
    ) -> list[EdgeSuggestion]:
        return []


def build_enricher(llm_enabled: bool = False) -> InferenceEnricher:
    """Return the configured enricher.

    Phase 1 keeps the boundary in place but never wires a paid cloud provider.
    Even when the flag is set, the no-op adapter is returned until an explicit
    opt-in provider is implemented.
    """

    _ = llm_enabled
    return NoOpEnricher()
