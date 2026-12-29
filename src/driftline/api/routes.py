from __future__ import annotations

from datetime import timedelta
from typing import Annotated, Any

from fastapi import APIRouter, HTTPException, Query, Request, status

from driftline.domain import (
    Edge,
    EdgeStatus,
    Thought,
    ThoughtCreate,
    ThoughtStateUpdate,
    utc_now,
)
from driftline.inference.service import InferenceService
from driftline.lenses.gravity import build_gravity
from driftline.lenses.headspace import build_headspace
from driftline.lenses.temperature import build_temperature
from driftline.lenses.trajectory import build_trajectory
from driftline.store.repository import EdgeNotFound, Repository, ThoughtNotFound

router = APIRouter(prefix="/api")

WindowDays = Annotated[int, Query(ge=1, le=365, description="Lens window in days")]


def _repo(request: Request) -> Repository:
    return request.app.state.repo


def _service(request: Request) -> InferenceService:
    return request.app.state.inference


@router.get("/health")
def health(request: Request) -> dict[str, Any]:
    service = _service(request)
    return {
        "status": "ok",
        "llm_provider": service.enricher.name,
        "inference_version": service.config.inference_version,
        "window_days": service.window_days,
    }


@router.post("/thoughts", response_model=Thought, status_code=status.HTTP_201_CREATED)
def create_thought(request: Request, payload: ThoughtCreate) -> Thought:
    return _service(request).capture_thought(payload.content, payload.temperature)


@router.get("/thoughts", response_model=list[Thought])
def list_thoughts(
    request: Request,
    days: Annotated[int | None, Query(ge=1, le=365)] = None,
) -> list[Thought]:
    repo = _repo(request)
    if days is None:
        thoughts = repo.list_thoughts()
    else:
        now = utc_now()
        thoughts = repo.list_thoughts(since=now - timedelta(days=days), until=now)
    return list(reversed(thoughts))


@router.patch("/thoughts/{thought_id}/state", response_model=Thought)
def update_thought_state(
    request: Request, thought_id: str, payload: ThoughtStateUpdate
) -> Thought:
    repo = _repo(request)
    try:
        thought = repo.update_thought_state(thought_id, payload.state)
    except ThoughtNotFound as exc:
        raise _not_found(exc) from exc
    # Keep suggestions aligned with the new state without touching decided edges.
    _service(request).run_inference()
    return thought


@router.get("/edges", response_model=list[Edge])
def list_edges(
    request: Request,
    status_filter: Annotated[
        EdgeStatus | None,
        Query(alias="status", description="Filter by edge status"),
    ] = None,
) -> list[Edge]:
    return _repo(request).list_edges(status=status_filter)


@router.post("/edges/{edge_id}/accept", response_model=Edge)
def accept_edge(request: Request, edge_id: str) -> Edge:
    return _decide_edge(request, edge_id, EdgeStatus.accepted)


@router.post("/edges/{edge_id}/reject", response_model=Edge)
def reject_edge(request: Request, edge_id: str) -> Edge:
    return _decide_edge(request, edge_id, EdgeStatus.rejected)


def _decide_edge(request: Request, edge_id: str, decision: EdgeStatus) -> Edge:
    try:
        return _repo(request).decide_edge(edge_id, decision)
    except EdgeNotFound as exc:
        raise _not_found(exc) from exc


@router.post("/inference/run")
def run_inference(request: Request) -> dict[str, Any]:
    result = _service(request).run_inference()
    return {
        "thought_count": result.thought_count,
        "suggestion_count": result.suggestion_count,
        "inference_version": result.inference_version,
        "enricher": result.enricher,
    }


@router.get("/lenses/gravity")
def lens_gravity(request: Request, days: WindowDays = 30) -> dict[str, Any]:
    return build_gravity(_repo(request), days=days)


@router.get("/lenses/trajectory")
def lens_trajectory(request: Request, days: WindowDays = 30) -> dict[str, Any]:
    return build_trajectory(_repo(request), days=days)


@router.get("/lenses/temperature")
def lens_temperature(request: Request, days: WindowDays = 30) -> dict[str, Any]:
    return build_temperature(_repo(request), days=days)


@router.get("/lenses/headspace")
def lens_headspace(request: Request, days: WindowDays = 30) -> dict[str, Any]:
    return build_headspace(_repo(request), days=days)


def _not_found(exc: Exception) -> HTTPException:
    return HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))
