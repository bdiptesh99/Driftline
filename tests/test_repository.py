from datetime import datetime, timezone
from uuid import UUID

import pytest

from driftline.domain import (
    EdgeKind,
    EdgeStatus,
    EdgeSuggestion,
    StateOrigin,
    ThoughtState,
    content_hash,
)
from driftline.store.repository import EdgeNotFound, Repository, ThoughtNotFound


def test_content_hash_is_stable_and_normalizes_whitespace_and_case():
    first = content_hash("  A quiet morning\nthought  ")
    second = content_hash("a quiet morning thought")
    assert first == second
    assert len(first) == 40
    assert first != content_hash("a different thought")


def test_insert_and_list_thoughts_returns_persisted_records(tmp_path):
    repo = Repository(tmp_path / "driftline.db")
    earlier = datetime(2026, 11, 1, 9, 0, tzinfo=timezone.utc)
    later = datetime(2026, 11, 2, 9, 0, tzinfo=timezone.utc)

    first = repo.insert_thought(
        content="  Morning walk cleared my head.  ",
        state=ThoughtState.anchor,
        state_origin=StateOrigin.inferred,
        state_confidence=0.82,
        temperature=4,
        created_at=earlier,
    )
    second = repo.insert_thought(
        content="What if I tried a shorter workday?",
        state=ThoughtState.spark,
        state_origin=StateOrigin.inferred,
        state_confidence=0.35,
        temperature=None,
        created_at=later,
    )

    UUID(first.id)
    assert first.content == "Morning walk cleared my head."
    assert first.temperature == 4
    assert first.state_origin is StateOrigin.inferred

    listed = repo.list_thoughts()
    assert [t.id for t in listed] == [first.id, second.id]
    assert repo.get_thought(second.id).content == second.content


def test_state_override_is_user_owned_and_protected_from_inference(tmp_path):
    repo = Repository(tmp_path / "driftline.db")
    thought = repo.insert_thought(
        content="Loose thought",
        state=ThoughtState.spark,
        state_origin=StateOrigin.inferred,
        state_confidence=0.35,
        temperature=None,
    )

    updated = repo.update_thought_state(thought.id, ThoughtState.decision)
    assert updated.state is ThoughtState.decision
    assert updated.state_origin is StateOrigin.user
    assert updated.state_confidence is None
    assert updated.state_updated_at is not None

    unchanged = repo.update_inferred_state(thought.id, ThoughtState.tension, 0.9)
    assert unchanged.state is ThoughtState.decision
    assert unchanged.state_origin is StateOrigin.user


def test_inferred_state_can_update_when_not_overridden(tmp_path):
    repo = Repository(tmp_path / "driftline.db")
    thought = repo.insert_thought(
        content="Loose thought",
        state=ThoughtState.spark,
        state_origin=StateOrigin.inferred,
        state_confidence=0.35,
        temperature=None,
    )
    updated = repo.update_inferred_state(thought.id, ThoughtState.tension, 0.77)
    assert updated.state is ThoughtState.tension
    assert updated.state_confidence == 0.77
    assert updated.state_origin is StateOrigin.inferred


def test_edge_suggestions_are_upserted_without_overwriting_user_decisions(tmp_path):
    repo = Repository(tmp_path / "driftline.db")
    first = repo.insert_thought(
        content="I keep circling the same worry about work.",
        state=ThoughtState.tension,
        state_origin=StateOrigin.inferred,
        state_confidence=0.7,
        temperature=None,
    )
    second = repo.insert_thought(
        content="Work worry echoes again in my journal.",
        state=ThoughtState.tension,
        state_origin=StateOrigin.inferred,
        state_confidence=0.7,
        temperature=None,
    )
    suggestion = EdgeSuggestion(
        from_thought_id=first.id,
        to_thought_id=second.id,
        kind=EdgeKind.echoes,
        method="similarity",
        confidence=0.65,
        inference_version="v0-rules-1",
        reason="shared terms: work, worry",
        evidence={"similarity": 0.65, "shared_terms": ["work", "worry"]},
    )

    repo.upsert_edge_suggestions([suggestion])
    edges = repo.list_edges()
    assert len(edges) == 1
    edge = edges[0]
    assert edge.status is EdgeStatus.suggested
    assert edge.evidence["shared_terms"] == ["work", "worry"]

    # Re-running inference may refresh a still-suggested edge.
    refreshed = EdgeSuggestion(
        **{**suggestion.__dict__, "confidence": 0.81, "reason": "refreshed"}
    )
    repo.upsert_edge_suggestions([refreshed])
    edges = repo.list_edges()
    assert len(edges) == 1
    assert edges[0].confidence == 0.81
    assert edges[0].reason == "refreshed"

    accepted = repo.decide_edge(edge.id, EdgeStatus.accepted)
    assert accepted.status is EdgeStatus.accepted
    assert accepted.decided_at is not None

    # An accepted edge is no longer overwritten by inference.
    repo.upsert_edge_suggestions(
        [EdgeSuggestion(**{**suggestion.__dict__, "confidence": 0.12, "reason": "stale"})]
    )
    edges = repo.list_edges()
    assert len(edges) == 1
    assert edges[0].status is EdgeStatus.accepted
    assert edges[0].confidence == 0.81
    assert edges[0].reason == "refreshed"

    rejected = repo.decide_edge(edge.id, EdgeStatus.rejected)
    assert rejected.status is EdgeStatus.rejected


def test_missing_records_raise_not_found(tmp_path):
    repo = Repository(tmp_path / "driftline.db")
    with pytest.raises(ThoughtNotFound):
        repo.get_thought("missing")
    with pytest.raises(EdgeNotFound):
        repo.decide_edge("missing", EdgeStatus.accepted)
