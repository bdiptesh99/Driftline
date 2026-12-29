from __future__ import annotations

import hashlib
import re
from datetime import datetime, timezone
from enum import Enum
from typing import Any

from pydantic import BaseModel, ConfigDict, Field, field_validator


class ThoughtState(str, Enum):
    spark = "spark"
    tension = "tension"
    anchor = "anchor"
    decision = "decision"


class StateOrigin(str, Enum):
    inferred = "inferred"
    user = "user"


class EdgeKind(str, Enum):
    echoes = "echoes"
    pulls_toward = "pulls_toward"
    rubs_against = "rubs_against"
    steadies = "steadies"


class EdgeStatus(str, Enum):
    suggested = "suggested"
    accepted = "accepted"
    rejected = "rejected"


EDGE_LABELS: dict[EdgeKind, str] = {
    EdgeKind.echoes: "Echoes",
    EdgeKind.pulls_toward: "Pulls toward",
    EdgeKind.rubs_against: "Rubs against",
    EdgeKind.steadies: "Steadies",
}

STATE_LABELS: dict[ThoughtState, str] = {
    ThoughtState.spark: "Spark",
    ThoughtState.tension: "Tension",
    ThoughtState.anchor: "Anchor",
    ThoughtState.decision: "Decision",
}


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


def ensure_utc(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc)


def normalize_content(value: str) -> str:
    return value.strip()


def content_hash(value: str) -> str:
    normalized = re.sub(r"\s+", " ", normalize_content(value)).casefold()
    return hashlib.sha1(normalized.encode("utf-8")).hexdigest()


class ThoughtCreate(BaseModel):
    content: str = Field(min_length=1, max_length=4000)
    temperature: int | None = Field(default=None, ge=1, le=5)

    @field_validator("content")
    @classmethod
    def strip_content(cls, value: str) -> str:
        value = normalize_content(value)
        if not value:
            raise ValueError("content must not be blank")
        if len(value) > 4000:
            raise ValueError("content must be at most 4000 characters")
        return value


class ThoughtStateUpdate(BaseModel):
    state: ThoughtState


class Thought(BaseModel):
    model_config = ConfigDict(use_enum_values=False)

    id: str
    content: str
    content_hash: str
    created_at: datetime
    state: ThoughtState
    state_origin: StateOrigin
    state_confidence: float | None = None
    temperature: int | None = None
    state_updated_at: datetime | None = None


class EdgeSuggestion(BaseModel):
    from_thought_id: str
    to_thought_id: str
    kind: EdgeKind
    method: str
    confidence: float = Field(ge=0.0, le=1.0)
    inference_version: str
    reason: str
    evidence: dict[str, Any] = Field(default_factory=dict)


class Edge(BaseModel):
    model_config = ConfigDict(use_enum_values=False)

    id: str
    from_thought_id: str
    to_thought_id: str
    kind: EdgeKind
    status: EdgeStatus
    method: str
    confidence: float
    inference_version: str
    reason: str
    evidence: dict[str, Any]
    created_at: datetime
    decided_at: datetime | None = None
