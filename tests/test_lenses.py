from __future__ import annotations

from datetime import timedelta

from driftline.domain import EdgeKind, EdgeStatus, StateOrigin, ThoughtState
from driftline.inference.rules import classify_state
from driftline.inference.service import InferenceService
from driftline.lenses.gravity import build_gravity
from driftline.lenses.headspace import build_headspace
from driftline.lenses.temperature import (
    build_temperature,
    estimate_temperature,
    resolve_temperature,
)
from driftline.lenses.trajectory import build_trajectory
from driftline.store.repository import Repository


def test_gravity_returns_recurring_clusters_and_mutes_one_off_noise(seeded_repo, fixed_now):
    gravity = build_gravity(seeded_repo, now=fixed_now)
    assert 4 <= len(gravity["clusters"]) <= 6
    assert gravity["total_thoughts"] == 19
    assert gravity["muted_thought_count"] == 2
    sizes = [cluster["size"] for cluster in gravity["clusters"]]
    assert sizes == sorted(sizes, reverse=True)
    for cluster in gravity["clusters"]:
        assert cluster["size"] >= 2
        assert cluster["label"]
        assert 0.0 < cluster["recency"] <= 1.0
        assert 0.0 <= cluster["brightness"] <= 1.0
        assert cluster["dominant_state"] in {state.value for state in ThoughtState}
        assert set(cluster["thought_ids"]).isdisjoint(gravity["muted_thought_ids"])
    assert build_gravity(seeded_repo, now=fixed_now) == gravity


def test_trajectory_has_threads_edges_decisions_and_events(seeded_repo, fixed_now):
    trajectory = build_trajectory(seeded_repo, now=fixed_now)
    assert trajectory["total_thoughts"] == 19
    assert len(trajectory["threads"]) == 6  # 5 clusters + drifting lane
    assert trajectory["decisions"]
    assert len(trajectory["decisions"]) == 2
    for thread in trajectory["threads"]:
        assert thread["points"]
        for point in thread["points"]:
            assert 0 <= point["day"] <= 30
            assert point["state"] in {state.value for state in ThoughtState}
    edge_kinds = {edge["kind"] for edge in trajectory["edges"]}
    assert edge_kinds == {kind.value for kind in EdgeKind}
    event_types = {event["type"] for event in trajectory["events"]}
    assert {"crystallize", "merge"} <= event_types

    rejectable = next(
        edge for edge in trajectory["edges"] if edge["kind"] == EdgeKind.echoes.value
    )
    seeded_repo.decide_edge(rejectable["id"], EdgeStatus.rejected)
    after = build_trajectory(seeded_repo, now=fixed_now)
    assert rejectable["id"] not in {edge["id"] for edge in after["edges"]}
    assert rejectable["id"] not in {
        event.get("edge_id") for event in after["events"]
    }


def test_temperature_highlights_anchors_and_fog_loops(seeded_repo, fixed_now):
    temperature = build_temperature(seeded_repo, now=fixed_now)
    assert len(temperature["points"]) == 19
    assert {point["source"] for point in temperature["points"]} == {"user", "inferred"}
    assert {point["band"] for point in temperature["points"]} <= {"tense", "neutral", "calm"}
    assert temperature["anchors"]
    assert len(temperature["fog_loops"]) == 2
    for loop in temperature["fog_loops"]:
        assert loop["tension_count"] >= 2
        assert loop["size"] >= 2
    assert all(point["date"] for point in temperature["points"])
    assert temperature["daily"]


def test_temperature_user_value_wins_over_inferred_estimate(tmp_path):
    repo = Repository(tmp_path / "driftline.db")
    thought = repo.insert_thought(
        content="Calm, clear, steady, grounded.",
        state=ThoughtState.anchor,
        state_origin=StateOrigin.inferred,
        state_confidence=0.8,
        temperature=1,
    )
    value, source = resolve_temperature(thought)
    assert (value, source) == (1.0, "user")
    thought_without_temp = thought.model_copy(update={"temperature": None})
    inferred, inferred_source = resolve_temperature(thought_without_temp)
    assert inferred_source == "inferred"
    assert inferred > 3.0
    assert estimate_temperature(thought_without_temp) == inferred


def test_headspace_builds_deterministic_bubbles_clusters_and_bridges(seeded_repo, fixed_now):
    headspace = build_headspace(seeded_repo, now=fixed_now)
    assert len(headspace["clusters"]) == 5
    assert len(headspace["points"]) == 19
    assert headspace["bridges"], "fixture cross-cluster edge should create a bridge"
    for bridge in headspace["bridges"]:
        assert bridge["from_cluster_id"] != bridge["to_cluster_id"]
        assert bridge["status"] != EdgeStatus.rejected.value
    for point in headspace["points"]:
        assert -1.0 <= point["x"] <= 1.0
        assert -1.0 <= point["y"] <= 1.0
        assert -1.0 <= point["z"] <= 1.0
        assert 0.5 <= point["size"] <= 2.2
        assert 0.0 <= point["recency"] <= 1.0
        assert isinstance(point["active"], bool)
        assert isinstance(point["settled"], bool)
    linked_ids = {
        thought_id
        for bridge in headspace["bridges"]
        for thought_id in (bridge["from_thought_id"], bridge["to_thought_id"])
    }
    for point in headspace["points"]:
        if point["thought_id"] in linked_ids:
            assert point["bridge_count"] >= 1
    assert build_headspace(seeded_repo, now=fixed_now) == headspace


def test_fixture_covers_all_states_and_kinds_and_preserves_user_decisions(
    seeded_repo, fixed_now
):
    thoughts = seeded_repo.list_thoughts()
    assert {thought.state for thought in thoughts} == set(ThoughtState)
    edges = seeded_repo.list_edges()
    assert {edge.kind for edge in edges} == set(EdgeKind)
    assert {edge.status for edge in edges} == {EdgeStatus.suggested}

    accepted = edges[0]
    rejected = edges[1]
    seeded_repo.decide_edge(accepted.id, EdgeStatus.accepted)
    seeded_repo.decide_edge(rejected.id, EdgeStatus.rejected)

    service = InferenceService(seeded_repo)
    service.run_inference(now=fixed_now)

    current = {edge.id: edge for edge in seeded_repo.list_edges()}
    assert set(current) == {edge.id for edge in edges}
    assert current[accepted.id].status is EdgeStatus.accepted
    assert current[rejected.id].status is EdgeStatus.rejected
    assert current[accepted.id].confidence == accepted.confidence
    assert current[rejected.id].confidence == rejected.confidence


def test_trajectory_marks_decisions_from_fixture_content_classification(tmp_path, fixed_now):
    repo = Repository(tmp_path / "driftline.db")
    service = InferenceService(repo)
    thought = service.record_thought(
        "I decided to commit to a morning walk before sunrise.",
        created_at=fixed_now - timedelta(hours=1),
    )
    assert classify_state(thought.content).state is ThoughtState.decision
    trajectory = build_trajectory(repo, now=fixed_now)
    assert [decision["thought_id"] for decision in trajectory["decisions"]] == [thought.id]
