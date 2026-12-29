from __future__ import annotations

import json
import sqlite3
from collections.abc import Iterator
from contextlib import contextmanager
from datetime import datetime
from pathlib import Path
from uuid import uuid4

from driftline.domain import (
    Edge,
    EdgeKind,
    EdgeStatus,
    EdgeSuggestion,
    StateOrigin,
    Thought,
    ThoughtState,
    content_hash,
    ensure_utc,
    normalize_content,
    utc_now,
)

THOUGHTS_SCHEMA = """
CREATE TABLE IF NOT EXISTS thoughts (
    id TEXT PRIMARY KEY,
    content TEXT NOT NULL,
    content_hash TEXT NOT NULL,
    created_at TEXT NOT NULL,
    state TEXT NOT NULL,
    state_origin TEXT NOT NULL,
    state_confidence REAL,
    temperature INTEGER CHECK (temperature IS NULL OR (temperature BETWEEN 1 AND 5)),
    state_updated_at TEXT
);
CREATE INDEX IF NOT EXISTS idx_thoughts_created_at ON thoughts(created_at);
"""

EDGES_SCHEMA = """
CREATE TABLE IF NOT EXISTS edges (
    id TEXT PRIMARY KEY,
    from_thought_id TEXT NOT NULL REFERENCES thoughts(id) ON DELETE CASCADE,
    to_thought_id TEXT NOT NULL REFERENCES thoughts(id) ON DELETE CASCADE,
    kind TEXT NOT NULL,
    status TEXT NOT NULL,
    method TEXT NOT NULL,
    confidence REAL NOT NULL,
    inference_version TEXT NOT NULL,
    reason TEXT NOT NULL,
    evidence_json TEXT NOT NULL,
    created_at TEXT NOT NULL,
    decided_at TEXT,
    CHECK (from_thought_id <> to_thought_id),
    UNIQUE (from_thought_id, to_thought_id, kind)
);
CREATE INDEX IF NOT EXISTS idx_edges_from ON edges(from_thought_id);
CREATE INDEX IF NOT EXISTS idx_edges_to ON edges(to_thought_id);
"""


class RepositoryError(Exception):
    """Base error for repository failures."""


class ThoughtNotFound(RepositoryError):
    """Raised when a thought id does not exist."""


class EdgeNotFound(RepositoryError):
    """Raised when an edge id does not exist."""


def _to_iso(value: datetime) -> str:
    return ensure_utc(value).isoformat()


def _from_iso(value: str) -> datetime:
    return ensure_utc(datetime.fromisoformat(value))


def _row_to_thought(row: sqlite3.Row) -> Thought:
    return Thought(
        id=row["id"],
        content=row["content"],
        content_hash=row["content_hash"],
        created_at=_from_iso(row["created_at"]),
        state=ThoughtState(row["state"]),
        state_origin=StateOrigin(row["state_origin"]),
        state_confidence=row["state_confidence"],
        temperature=row["temperature"],
        state_updated_at=_from_iso(row["state_updated_at"]) if row["state_updated_at"] else None,
    )


def _row_to_edge(row: sqlite3.Row) -> Edge:
    try:
        evidence = json.loads(row["evidence_json"])
    except json.JSONDecodeError:
        evidence = {}
    return Edge(
        id=row["id"],
        from_thought_id=row["from_thought_id"],
        to_thought_id=row["to_thought_id"],
        kind=EdgeKind(row["kind"]),
        status=EdgeStatus(row["status"]),
        method=row["method"],
        confidence=row["confidence"],
        inference_version=row["inference_version"],
        reason=row["reason"],
        evidence=evidence if isinstance(evidence, dict) else {},
        created_at=_from_iso(row["created_at"]),
        decided_at=_from_iso(row["decided_at"]) if row["decided_at"] else None,
    )


class Repository:
    def __init__(self, db_path: str | Path) -> None:
        self.db_path = Path(db_path) if str(db_path) != ":memory:" else db_path
        if self.db_path != ":memory:":
            Path(self.db_path).parent.mkdir(parents=True, exist_ok=True)
        self._init_schema()

    @contextmanager
    def _connect(self) -> Iterator[sqlite3.Connection]:
        conn = sqlite3.connect(str(self.db_path))
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA foreign_keys = ON")
        try:
            with conn:
                yield conn
        finally:
            conn.close()

    def _init_schema(self) -> None:
        with self._connect() as conn:
            conn.executescript(THOUGHTS_SCHEMA)
            conn.executescript(EDGES_SCHEMA)

    def insert_thought(
        self,
        *,
        content: str,
        state: ThoughtState,
        state_origin: StateOrigin,
        state_confidence: float | None,
        temperature: int | None,
        created_at: datetime | None = None,
        thought_id: str | None = None,
    ) -> Thought:
        clean = normalize_content(content)
        thought = Thought(
            id=thought_id or str(uuid4()),
            content=clean,
            content_hash=content_hash(clean),
            created_at=ensure_utc(created_at or utc_now()),
            state=state,
            state_origin=state_origin,
            state_confidence=state_confidence,
            temperature=temperature,
            state_updated_at=None,
        )
        with self._connect() as conn:
            conn.execute(
                """
                INSERT INTO thoughts (
                    id, content, content_hash, created_at, state, state_origin,
                    state_confidence, temperature, state_updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    thought.id,
                    thought.content,
                    thought.content_hash,
                    _to_iso(thought.created_at),
                    thought.state.value,
                    thought.state_origin.value,
                    thought.state_confidence,
                    thought.temperature,
                    None,
                ),
            )
        return thought

    def get_thought(self, thought_id: str) -> Thought:
        with self._connect() as conn:
            row = conn.execute("SELECT * FROM thoughts WHERE id = ?", (thought_id,)).fetchone()
        if row is None:
            raise ThoughtNotFound(f"Thought not found: {thought_id}")
        return _row_to_thought(row)

    def list_thoughts(
        self,
        *,
        since: datetime | None = None,
        until: datetime | None = None,
    ) -> list[Thought]:
        clauses: list[str] = []
        params: list[object] = []
        if since is not None:
            clauses.append("created_at >= ?")
            params.append(_to_iso(since))
        if until is not None:
            clauses.append("created_at <= ?")
            params.append(_to_iso(until))
        where = f"WHERE {' AND '.join(clauses)}" if clauses else ""
        with self._connect() as conn:
            rows = conn.execute(
                f"SELECT * FROM thoughts {where} ORDER BY created_at ASC, id ASC",
                params,
            ).fetchall()
        return [_row_to_thought(row) for row in rows]

    def update_thought_state(self, thought_id: str, state: ThoughtState) -> Thought:
        now = utc_now()
        with self._connect() as conn:
            cursor = conn.execute(
                """
                UPDATE thoughts
                SET state = ?, state_origin = ?, state_confidence = NULL, state_updated_at = ?
                WHERE id = ?
                """,
                (state.value, StateOrigin.user.value, _to_iso(now), thought_id),
            )
            if cursor.rowcount == 0:
                raise ThoughtNotFound(f"Thought not found: {thought_id}")
        return self.get_thought(thought_id)

    def update_inferred_state(
        self, thought_id: str, state: ThoughtState, confidence: float
    ) -> Thought:
        with self._connect() as conn:
            cursor = conn.execute(
                """
                UPDATE thoughts
                SET state = ?, state_confidence = ?
                WHERE id = ? AND state_origin = ?
                """,
                (state.value, confidence, thought_id, StateOrigin.inferred.value),
            )
            if cursor.rowcount == 0:
                exists = conn.execute(
                    "SELECT 1 FROM thoughts WHERE id = ?", (thought_id,)
                ).fetchone()
                if exists is None:
                    raise ThoughtNotFound(f"Thought not found: {thought_id}")
        return self.get_thought(thought_id)

    def upsert_edge_suggestions(
        self, suggestions: list[EdgeSuggestion], *, now: datetime | None = None
    ) -> None:
        created_at = _to_iso(now or utc_now())
        with self._connect() as conn:
            thought_ids = {
                row["id"] for row in conn.execute("SELECT id FROM thoughts").fetchall()
            }
            for suggestion in suggestions:
                if suggestion.from_thought_id == suggestion.to_thought_id:
                    raise ValueError("Edges cannot connect a thought to itself")
                if (
                    suggestion.from_thought_id not in thought_ids
                    or suggestion.to_thought_id not in thought_ids
                ):
                    raise ThoughtNotFound("Edge endpoint thought does not exist")
                evidence = json.dumps(
                    suggestion.evidence, sort_keys=True, separators=(",", ":")
                )
                conn.execute(
                    """
                    INSERT INTO edges (
                        id, from_thought_id, to_thought_id, kind, status, method,
                        confidence, inference_version, reason, evidence_json,
                        created_at, decided_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
                    ON CONFLICT(from_thought_id, to_thought_id, kind) DO UPDATE SET
                        method = excluded.method,
                        confidence = excluded.confidence,
                        inference_version = excluded.inference_version,
                        reason = excluded.reason,
                        evidence_json = excluded.evidence_json
                    WHERE edges.status = 'suggested'
                    """,
                    (
                        str(uuid4()),
                        suggestion.from_thought_id,
                        suggestion.to_thought_id,
                        suggestion.kind.value,
                        EdgeStatus.suggested.value,
                        suggestion.method,
                        suggestion.confidence,
                        suggestion.inference_version,
                        suggestion.reason,
                        evidence,
                        created_at,
                    ),
                )

    def list_edges(self, *, status: EdgeStatus | None = None) -> list[Edge]:
        with self._connect() as conn:
            if status is None:
                rows = conn.execute(
                    "SELECT * FROM edges ORDER BY created_at ASC, id ASC"
                ).fetchall()
            else:
                rows = conn.execute(
                    "SELECT * FROM edges WHERE status = ? ORDER BY created_at ASC, id ASC",
                    (status.value,),
                ).fetchall()
        return [_row_to_edge(row) for row in rows]

    def get_edge(self, edge_id: str) -> Edge:
        with self._connect() as conn:
            row = conn.execute("SELECT * FROM edges WHERE id = ?", (edge_id,)).fetchone()
        if row is None:
            raise EdgeNotFound(f"Edge not found: {edge_id}")
        return _row_to_edge(row)

    def decide_edge(
        self, edge_id: str, status: EdgeStatus, *, now: datetime | None = None
    ) -> Edge:
        if status not in {EdgeStatus.accepted, EdgeStatus.rejected}:
            raise ValueError("Edge decision must be accepted or rejected")
        with self._connect() as conn:
            cursor = conn.execute(
                "UPDATE edges SET status = ?, decided_at = ? WHERE id = ?",
                (status.value, _to_iso(now or utc_now()), edge_id),
            )
            if cursor.rowcount == 0:
                raise EdgeNotFound(f"Edge not found: {edge_id}")
        return self.get_edge(edge_id)
