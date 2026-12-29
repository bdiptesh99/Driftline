from __future__ import annotations

import hashlib
import math
import random
from datetime import datetime
from typing import Any

from driftline.domain import EdgeStatus, ThoughtState
from driftline.lenses.common import (
    Cluster,
    cluster_lookup,
    cluster_thoughts,
    get_window,
    recency_score,
)
from driftline.store.repository import Repository

MAX_HEADSPACE_CLUSTERS = 8


def _clamp(value: float, low: float = -1.0, high: float = 1.0) -> float:
    return max(low, min(high, value))


def _cluster_centers(clusters: list[Cluster]) -> dict[str, tuple[float, float, float]]:
    centers: dict[str, tuple[float, float, float]] = {}
    count = len(clusters)
    for index, cluster in enumerate(sorted(clusters, key=lambda item: item.id)):
        if count == 1:
            centers[cluster.id] = (0.0, 0.0, 0.0)
            continue
        angle = 2.0 * math.pi * index / count - math.pi / 2.0
        x = round(math.cos(angle) * 0.62, 4)
        y = round(math.sin(angle) * 0.48, 4)
        z = round(-0.12 + 0.24 * (index % 2), 4)
        centers[cluster.id] = (x, y, z)
    return centers


def _jitter(thought_id: str, spread: float) -> tuple[float, float, float]:
    seed = int(hashlib.sha1(thought_id.encode("utf-8")).hexdigest()[:16], 16)
    rng = random.Random(seed)
    return (
        round((rng.random() - 0.5) * 2.0 * spread, 4),
        round((rng.random() - 0.5) * 2.0 * spread, 4),
        round((rng.random() - 0.5) * 1.2 * spread, 4),
    )


def build_headspace(
    repo: Repository,
    *,
    days: int = 30,
    now: datetime | None = None,
) -> dict[str, Any]:
    _, effective_now, thoughts = get_window(repo, days=days, now=now)
    clustering = cluster_thoughts(thoughts, now=effective_now, window_days=days)
    recurring = clustering.clusters[:MAX_HEADSPACE_CLUSTERS]
    lookup = cluster_lookup(clustering)
    thought_by_id = {thought.id: thought for thought in thoughts}
    centers = _cluster_centers(recurring)

    active_edges = [
        edge
        for edge in repo.list_edges()
        if edge.status is not EdgeStatus.rejected
        and edge.from_thought_id in thought_by_id
        and edge.to_thought_id in thought_by_id
    ]
    degree: dict[str, int] = {thought.id: 0 for thought in thoughts}
    for edge in active_edges:
        degree[edge.from_thought_id] += 1
        degree[edge.to_thought_id] += 1

    positions: dict[str, list[float]] = {}
    cluster_sizes: dict[str, int] = {cluster.id: cluster.size for cluster in recurring}

    for thought in thoughts:
        cluster = lookup.get(thought.id)
        if cluster is not None and cluster.id in centers:
            center = centers[cluster.id]
            cluster_size = cluster.size
            spread = 0.12 + 0.035 * min(cluster_size, 6)
        else:
            center = (0.0, 0.0, 0.0)
            cluster_size = 1
            spread = 0.22
        dx, dy, dz = _jitter(thought.id, spread)
        recency = recency_score(thought, effective_now, days)
        active_boost = (
            0.18
            if thought.state is ThoughtState.tension
            else -0.14
            if thought.state in (ThoughtState.decision, ThoughtState.anchor)
            else 0.0
        )
        z = center[2] + dz + (recency - 0.5) * 0.35 + active_boost
        positions[thought.id] = [
            round(_clamp(center[0] + dx), 4),
            round(_clamp(center[1] + dy), 4),
            round(_clamp(z), 4),
        ]

    bridges: list[dict[str, Any]] = []
    bridge_count: dict[str, int] = {thought.id: 0 for thought in thoughts}
    bridge_edges = []
    for edge in active_edges:
        from_cluster = lookup.get(edge.from_thought_id)
        to_cluster = lookup.get(edge.to_thought_id)
        from_cluster_id = from_cluster.id if from_cluster else None
        to_cluster_id = to_cluster.id if to_cluster else None
        if from_cluster_id == to_cluster_id:
            continue
        bridge_edges.append((edge, from_cluster_id, to_cluster_id))
        bridge_count[edge.from_thought_id] += 1
        bridge_count[edge.to_thought_id] += 1

    # Pull bridging thoughts gently toward the space between their neighborhoods.
    for edge, from_cluster_id, to_cluster_id in bridge_edges:
        first = edge.from_thought_id
        second = edge.to_thought_id
        first_center = centers.get(from_cluster_id or "", (0.0, 0.0, 0.0))
        second_center = centers.get(to_cluster_id or "", (0.0, 0.0, 0.0))
        midpoint = (
            (first_center[0] + second_center[0]) / 2.0,
            (first_center[1] + second_center[1]) / 2.0,
            (first_center[2] + second_center[2]) / 2.0,
        )
        for thought_id in (first, second):
            current = positions[thought_id]
            positions[thought_id] = [
                round(_clamp(current[0] * 0.74 + midpoint[0] * 0.26), 4),
                round(_clamp(current[1] * 0.74 + midpoint[1] * 0.26), 4),
                round(_clamp(current[2] * 0.74 + midpoint[2] * 0.26), 4),
            ]
        bridges.append(
            {
                "edge_id": edge.id,
                "from_thought_id": first,
                "to_thought_id": second,
                "from_cluster_id": from_cluster_id,
                "to_cluster_id": to_cluster_id,
                "kind": edge.kind.value,
                "status": edge.status.value,
            }
        )

    points = []
    for thought in thoughts:
        cluster = lookup.get(thought.id)
        cluster_size = cluster.size if cluster is not None else 1
        weight = round(
            min(
                2.2,
                max(
                    0.5,
                    0.55 + 0.25 * math.sqrt(cluster_size) + 0.14 * degree[thought.id],
                ),
            ),
            3,
        )
        recency = recency_score(thought, effective_now, days)
        position = positions[thought.id]
        points.append(
            {
                "thought_id": thought.id,
                "cluster_id": cluster.id if cluster is not None else None,
                "cluster_label": cluster.label if cluster is not None else None,
                "x": position[0],
                "y": position[1],
                "z": position[2],
                "size": weight,
                "recency": recency,
                "state": thought.state.value,
                "temperature": thought.temperature,
                "active": thought.state is ThoughtState.tension
                or (thought.state is ThoughtState.spark and recency >= 0.5),
                "settled": thought.state in (ThoughtState.decision, ThoughtState.anchor),
                "bridge_count": bridge_count[thought.id],
            }
        )

    clusters = [
        {
            "id": cluster.id,
            "label": cluster.label,
            "size": cluster.size,
            "weight": cluster_sizes[cluster.id],
            "thought_ids": cluster.thought_ids,
            "center": {
                "x": centers[cluster.id][0],
                "y": centers[cluster.id][1],
                "z": centers[cluster.id][2],
            },
        }
        for cluster in recurring
    ]

    return {
        "window_days": days,
        "total_thoughts": len(thoughts),
        "clusters": clusters,
        "points": points,
        "bridges": bridges,
    }
