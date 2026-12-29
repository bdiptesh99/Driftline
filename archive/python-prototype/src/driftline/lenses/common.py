from __future__ import annotations

import hashlib
import math
from dataclasses import dataclass
from datetime import datetime, timedelta

from driftline.domain import Thought, ThoughtState, ensure_utc, utc_now
from driftline.inference.similarity import SimilarityIndex
from driftline.store.repository import Repository

CLUSTER_THRESHOLD = 0.20
TIE_PRIORITY = (
    ThoughtState.tension,
    ThoughtState.decision,
    ThoughtState.anchor,
    ThoughtState.spark,
)


@dataclass(frozen=True)
class Cluster:
    id: str
    label: str
    terms: list[str]
    thought_ids: list[str]
    size: int
    recency: float
    dominant_state: ThoughtState


@dataclass(frozen=True)
class ClusteringResult:
    clusters: list[Cluster]
    unclustered: list[Thought]
    index: SimilarityIndex


def window_bounds(now: datetime | None, days: int) -> tuple[datetime, datetime]:
    effective_now = ensure_utc(now or utc_now())
    return effective_now - timedelta(days=days), effective_now


def get_window(
    repo: Repository, *, days: int = 30, now: datetime | None = None
) -> tuple[datetime, datetime, list[Thought]]:
    since, effective_now = window_bounds(now, days)
    thoughts = repo.list_thoughts(since=since, until=effective_now)
    return since, effective_now, thoughts


def day_fraction(created_at: datetime, start: datetime, end: datetime) -> float:
    total = (end - start).total_seconds()
    if total <= 0:
        return 0.0
    value = (created_at - start).total_seconds() / total
    return round(max(0.0, min(1.0, value)), 4)


def day_number(thought: Thought, start: datetime, end: datetime, days: int) -> float:
    return round(day_fraction(thought.created_at, start, end) * days, 2)


def recency_score(thought: Thought, now: datetime, window_days: int) -> float:
    age_days = max(0.0, (now - thought.created_at).total_seconds() / 86400.0)
    if window_days <= 0:
        return 0.0
    return round(max(0.0, min(1.0, 1.0 - age_days / window_days)), 3)


def _cluster_id(thought_ids: list[str]) -> str:
    digest = hashlib.sha1("|".join(sorted(thought_ids)).encode("utf-8")).hexdigest()
    return f"c-{digest[:8]}"


def _dominant_state(thoughts: list[Thought]) -> ThoughtState:
    counts = {state: 0 for state in ThoughtState}
    for thought in thoughts:
        counts[thought.state] += 1
    return max(counts, key=lambda state: (counts[state], -TIE_PRIORITY.index(state)))


def _cluster_terms(index: SimilarityIndex, thought_ids: list[str]) -> list[str]:
    weights: dict[str, float] = {}
    for thought_id in thought_ids:
        for token in index.tokens.get(thought_id, []):
            weights[token] = weights.get(token, 0.0) + index.idf.get(token, 1.0)
    ranked = sorted(weights, key=lambda term: (-weights[term], term))
    return ranked[:3]


def cluster_thoughts(
    thoughts: list[Thought],
    *,
    now: datetime,
    window_days: int = 30,
    threshold: float = CLUSTER_THRESHOLD,
) -> ClusteringResult:
    ordered = sorted(thoughts, key=lambda item: (item.created_at, item.id))
    index = SimilarityIndex({thought.id: thought.content for thought in ordered})
    if not ordered:
        return ClusteringResult(clusters=[], unclustered=[], index=index)

    # Greedy chronological assignment against the cluster centroid avoids
    # chaining unrelated themes through a single bridging thought.
    entries: list[tuple[list[Thought], dict[str, float], float]] = []

    for thought in ordered:
        vector = index.vectors.get(thought.id, {})
        norm = index.norms.get(thought.id, 0.0)
        best_index: int | None = None
        best_similarity = 0.0
        if norm > 0.0:
            for entry_index, (_, centroid, centroid_norm) in enumerate(entries):
                if centroid_norm <= 0.0:
                    continue
                dot = sum(weight * centroid.get(term, 0.0) for term, weight in vector.items())
                if dot <= 0.0:
                    continue
                similarity = dot / (norm * centroid_norm)
                if similarity > best_similarity:
                    best_similarity = similarity
                    best_index = entry_index
        if best_index is not None and best_similarity >= threshold:
            members, centroid, _ = entries[best_index]
            members.append(thought)
            for term, weight in vector.items():
                centroid[term] = centroid.get(term, 0.0) + weight
            centroid_norm = math.sqrt(sum(weight * weight for weight in centroid.values()))
            entries[best_index] = (members, centroid, centroid_norm)
        else:
            entries.append(([thought], dict(vector), norm))

    groups = [members for members, _, _ in entries]

    clusters: list[Cluster] = []
    unclustered: list[Thought] = []
    for members in groups:
        if len(members) < 2:
            unclustered.extend(members)
            continue
        thought_ids = [member.id for member in members]
        terms = _cluster_terms(index, thought_ids)
        label = " · ".join(terms[:2]) if terms else "Untitled"
        recency = round(
            sum(recency_score(member, now, window_days) for member in members) / len(members),
            3,
        )
        clusters.append(
            Cluster(
                id=_cluster_id(thought_ids),
                label=label,
                terms=terms,
                thought_ids=thought_ids,
                size=len(members),
                recency=recency,
                dominant_state=_dominant_state(members),
            )
        )
    clusters.sort(key=lambda cluster: (-cluster.size, -cluster.recency, cluster.label, cluster.id))
    unclustered.sort(key=lambda item: (item.created_at, item.id))
    return ClusteringResult(clusters=clusters, unclustered=unclustered, index=index)


def cluster_lookup(clustering: ClusteringResult) -> dict[str, Cluster]:
    lookup: dict[str, Cluster] = {}
    for cluster in clustering.clusters:
        for thought_id in cluster.thought_ids:
            lookup[thought_id] = cluster
    return lookup
