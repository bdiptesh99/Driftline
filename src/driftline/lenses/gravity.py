from __future__ import annotations

from datetime import datetime
from typing import Any

from driftline.lenses.common import cluster_thoughts, get_window
from driftline.store.repository import Repository

MAX_GRAVITY_CLUSTERS = 6


def build_gravity(
    repo: Repository,
    *,
    days: int = 30,
    now: datetime | None = None,
) -> dict[str, Any]:
    _, effective_now, thoughts = get_window(repo, days=days, now=now)
    clustering = cluster_thoughts(thoughts, now=effective_now, window_days=days)
    shown = clustering.clusters[:MAX_GRAVITY_CLUSTERS]
    hidden_clusters = clustering.clusters[MAX_GRAVITY_CLUSTERS:]
    muted_thought_count = len(clustering.unclustered) + sum(
        cluster.size for cluster in hidden_clusters
    )

    clusters = [
        {
            "id": cluster.id,
            "label": cluster.label,
            "terms": cluster.terms,
            "thought_ids": cluster.thought_ids,
            "size": cluster.size,
            "recency": cluster.recency,
            "brightness": round(0.35 + 0.65 * cluster.recency, 3),
            "dominant_state": cluster.dominant_state.value,
        }
        for cluster in shown
    ]
    return {
        "window_days": days,
        "total_thoughts": len(thoughts),
        "clusters": clusters,
        "recurring_cluster_count": len(clustering.clusters),
        "muted_thought_count": muted_thought_count,
        "muted_thought_ids": [
            *[thought.id for thought in clustering.unclustered],
            *[
                thought_id
                for cluster in hidden_clusters
                for thought_id in cluster.thought_ids
            ],
        ],
    }
