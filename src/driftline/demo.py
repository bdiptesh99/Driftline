from __future__ import annotations

import json
from datetime import datetime, timedelta
from pathlib import Path

from driftline.domain import ensure_utc, utc_now
from driftline.inference.service import InferenceService
from driftline.store.repository import Repository


def seed_fixture(
    db_path: str | Path,
    fixture_path: str | Path,
    *,
    now: datetime | None = None,
) -> dict[str, int]:
    """Recreate a SQLite database from a synthetic JSON fixture."""

    path = Path(db_path)
    if path.exists():
        path.unlink()
    then = ensure_utc(now or utc_now())
    repo = Repository(path)
    service = InferenceService(repo)
    with Path(fixture_path).open(encoding="utf-8") as handle:
        fixture = json.load(handle)
    for item in fixture["thoughts"]:
        created_at = then - timedelta(days=float(item["days_ago"]))
        service.record_thought(
            item["content"],
            temperature=item.get("temperature"),
            created_at=created_at,
        )
    result = service.run_inference(now=then)
    return {
        "thoughts": len(repo.list_thoughts()),
        "edges": len(repo.list_edges()),
        "suggestions": result.suggestion_count,
    }
