from __future__ import annotations

from datetime import datetime
from typing import Any

from driftline.domain import EdgeKind, EdgeStatus, Thought, ThoughtState
from driftline.lenses.common import (
    cluster_thoughts,
    day_number,
    get_window,
)
from driftline.store.repository import Repository

STATE_BASE_TEMPERATURE: dict[ThoughtState, float] = {
    ThoughtState.decision: 4.0,
    ThoughtState.anchor: 4.4,
    ThoughtState.spark: 3.0,
    ThoughtState.tension: 2.0,
}

POSITIVE_WORDS = (
    "calm",
    "clear",
    "steady",
    "grateful",
    "ease",
    "relief",
    "ground",
    "breath",
    "gentle",
    "hope",
)
NEGATIVE_WORDS = (
    "worr",
    "anxi",
    "stuck",
    "fog",
    "overwhelm",
    "dread",
    "stress",
    "fear",
    "tense",
    "tired",
    "heavy",
)


def temperature_band(value: float) -> str:
    if value <= 2.5:
        return "tense"
    if value >= 3.5:
        return "calm"
    return "neutral"


def estimate_temperature(thought: Thought) -> float:
    value = STATE_BASE_TEMPERATURE[thought.state]
    text = thought.content.casefold()
    positive = sum(1 for word in POSITIVE_WORDS if word in text)
    negative = sum(1 for word in NEGATIVE_WORDS if word in text)
    value += 0.25 * min(positive, 2) - 0.25 * min(negative, 2)
    return round(max(1.0, min(5.0, value)), 2)


def resolve_temperature(thought: Thought) -> tuple[float, str]:
    if thought.temperature is not None:
        return float(thought.temperature), "user"
    return estimate_temperature(thought), "inferred"


def build_temperature(
    repo: Repository,
    *,
    days: int = 30,
    now: datetime | None = None,
) -> dict[str, Any]:
    start, effective_now, thoughts = get_window(repo, days=days, now=now)
    clustering = cluster_thoughts(thoughts, now=effective_now, window_days=days)
    thought_by_id = {thought.id: thought for thought in thoughts}
    resolved: dict[str, tuple[float, str]] = {
        thought.id: resolve_temperature(thought) for thought in thoughts
    }

    points = []
    for thought in thoughts:
        value, source = resolved[thought.id]
        points.append(
            {
                "thought_id": thought.id,
                "day": day_number(thought, start, effective_now, days),
                "date": thought.created_at.date().isoformat(),
                "value": value,
                "band": temperature_band(value),
                "source": source,
                "state": thought.state.value,
            }
        )

    daily_groups: dict[str, list[float]] = {}
    for point in points:
        daily_groups.setdefault(point["date"], []).append(point["value"])
    daily = [
        {
            "date": date,
            "avg_temperature": round(sum(values) / len(values), 2),
            "band": temperature_band(sum(values) / len(values)),
            "count": len(values),
        }
        for date, values in sorted(daily_groups.items())
    ]

    edges = [
        edge
        for edge in repo.list_edges()
        if edge.status is not EdgeStatus.rejected
        and edge.from_thought_id in thought_by_id
        and edge.to_thought_id in thought_by_id
    ]
    accepted_resolutions = {
        edge.from_thought_id
        for edge in edges
        if edge.kind is EdgeKind.pulls_toward
        and edge.status is EdgeStatus.accepted
        and thought_by_id[edge.to_thought_id].state is ThoughtState.decision
    }

    anchors: list[dict[str, Any]] = []
    fog_loops: list[dict[str, Any]] = []
    for cluster in clustering.clusters:
        members = [thought_by_id[thought_id] for thought_id in cluster.thought_ids]
        anchor_count = sum(1 for item in members if item.state is ThoughtState.anchor)
        tension_count = sum(1 for item in members if item.state is ThoughtState.tension)
        decision_count = sum(1 for item in members if item.state is ThoughtState.decision)
        avg_temperature = round(
            sum(resolved[item.id][0] for item in members) / len(members), 2
        )
        member_ids = set(cluster.thought_ids)
        steadying_edges = sum(
            1
            for edge in edges
            if edge.kind is EdgeKind.steadies
            and edge.from_thought_id in member_ids
            and edge.status is not EdgeStatus.rejected
        )
        if anchor_count > 0:
            anchors.append(
                {
                    "id": cluster.id,
                    "label": cluster.label,
                    "thought_ids": cluster.thought_ids,
                    "size": cluster.size,
                    "anchor_count": anchor_count,
                    "avg_temperature": avg_temperature,
                    "score": round(
                        anchor_count * 2.0
                        + steadying_edges * 1.5
                        + (avg_temperature - 3.0),
                        2,
                    ),
                }
            )
        resolved_to_decision = any(
            thought_id in accepted_resolutions for thought_id in cluster.thought_ids
        )
        if (
            cluster.size >= 2
            and tension_count >= 2
            and decision_count == 0
            and not resolved_to_decision
        ):
            fog_loops.append(
                {
                    "id": cluster.id,
                    "label": cluster.label,
                    "thought_ids": cluster.thought_ids,
                    "size": cluster.size,
                    "tension_count": tension_count,
                    "avg_temperature": avg_temperature,
                    "score": round(tension_count * 1.5 + (3.0 - avg_temperature), 2),
                }
            )

    anchors.sort(key=lambda item: (-item["score"], item["label"], item["id"]))
    fog_loops.sort(key=lambda item: (-item["score"], item["label"], item["id"]))

    return {
        "window_days": days,
        "total_thoughts": len(thoughts),
        "points": points,
        "daily": daily,
        "anchors": anchors[:6],
        "fog_loops": fog_loops[:6],
        "cluster_count": len(clustering.clusters),
        "unclustered_count": len(clustering.unclustered),
    }
