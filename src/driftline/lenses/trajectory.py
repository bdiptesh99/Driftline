from __future__ import annotations

from datetime import datetime
from typing import Any

from driftline.domain import EDGE_LABELS, EdgeStatus, Thought
from driftline.lenses.common import (
    Cluster,
    cluster_lookup,
    cluster_thoughts,
    day_number,
    get_window,
)
from driftline.store.repository import Repository

DRIFTING_ID = "drifting"
MAX_TRAJECTORY_THREADS = 8


def build_trajectory(
    repo: Repository,
    *,
    days: int = 30,
    now: datetime | None = None,
) -> dict[str, Any]:
    start, effective_now, thoughts = get_window(repo, days=days, now=now)
    clustering = cluster_thoughts(thoughts, now=effective_now, window_days=days)
    lookup = cluster_lookup(clustering)
    thought_by_id = {thought.id: thought for thought in thoughts}
    thought_days = {
        thought.id: day_number(thought, start, effective_now, days) for thought in thoughts
    }

    recurring = clustering.clusters[:MAX_TRAJECTORY_THREADS]
    threads: list[dict[str, Any]] = []
    for cluster in recurring:
        threads.append(
            _build_thread(
                cluster.id,
                cluster.label,
                cluster.thought_ids,
                thought_by_id,
                thought_days,
            )
        )
    if clustering.unclustered:
        threads.append(
            _build_thread(
                DRIFTING_ID,
                "Drifting",
                [thought.id for thought in clustering.unclustered],
                thought_by_id,
                thought_days,
            )
        )
    threads.sort(
        key=lambda thread: (
            thread["start_day"],
            thread["label"],
            thread["id"],
        )
    )

    def thread_id_for(thought_id: str) -> str:
        cluster: Cluster | None = lookup.get(thought_id)
        return cluster.id if cluster is not None else DRIFTING_ID

    active_edges = [
        edge
        for edge in repo.list_edges()
        if edge.status is not EdgeStatus.rejected
        and edge.from_thought_id in thought_by_id
        and edge.to_thought_id in thought_by_id
    ]
    edges = [
        {
            "id": edge.id,
            "from_thought_id": edge.from_thought_id,
            "to_thought_id": edge.to_thought_id,
            "from_thread_id": thread_id_for(edge.from_thought_id),
            "to_thread_id": thread_id_for(edge.to_thought_id),
            "kind": edge.kind.value,
            "label": EDGE_LABELS[edge.kind],
            "status": edge.status.value,
            "confidence": edge.confidence,
        }
        for edge in active_edges
    ]

    decisions = [
        {
            "thought_id": thought.id,
            "thread_id": thread_id_for(thought.id),
            "day": thought_days[thought.id],
            "state_origin": thought.state_origin.value,
        }
        for thought in thoughts
        if thought.state.value == "decision"
    ]

    events: list[dict[str, Any]] = [
        {
            "type": "crystallize",
            "day": decision["day"],
            "thought_id": decision["thought_id"],
            "thread_id": decision["thread_id"],
            "label": "Crystallizing into a decision",
        }
        for decision in decisions
    ]
    for edge in active_edges:
        from_thread = thread_id_for(edge.from_thought_id)
        to_thread = thread_id_for(edge.to_thought_id)
        if from_thread == to_thread:
            continue
        events.append(
            {
                "type": "merge",
                "day": max(thought_days[edge.from_thought_id], thought_days[edge.to_thought_id]),
                "edge_id": edge.id,
                "from_thread_id": from_thread,
                "to_thread_id": to_thread,
                "kind": edge.kind.value,
                "label": f"{EDGE_LABELS[edge.kind]} across threads",
            }
        )
    events.sort(key=lambda event: (event["day"], event["type"], event.get("label", "")))

    return {
        "window_days": days,
        "total_thoughts": len(thoughts),
        "threads": threads,
        "edges": edges,
        "decisions": decisions,
        "events": events,
    }


def _build_thread(
    thread_id: str,
    label: str,
    thought_ids: list[str],
    thought_by_id: dict[str, Thought],
    thought_days: dict[str, float],
) -> dict[str, Any]:
    points = []
    for thought_id in thought_ids:
        thought = thought_by_id[thought_id]
        points.append(
            {
                "thought_id": thought_id,
                "day": thought_days[thought_id],
                "date": thought.created_at.date().isoformat(),
                "state": thought.state.value,
                "state_origin": thought.state_origin.value,
                "temperature": thought.temperature,
            }
        )
    points.sort(key=lambda point: (point["day"], point["thought_id"]))
    days_list = [point["day"] for point in points]
    return {
        "id": thread_id,
        "label": label,
        "thought_ids": thought_ids,
        "points": points,
        "start_day": min(days_list),
        "end_day": max(days_list),
    }
