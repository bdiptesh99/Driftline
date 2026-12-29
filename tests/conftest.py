from __future__ import annotations

from datetime import datetime, timezone
from pathlib import Path

import pytest

from driftline.demo import seed_fixture
from driftline.store.repository import Repository

REPO_ROOT = Path(__file__).resolve().parents[1]
FIXTURE_PATH = REPO_ROOT / "fixtures" / "phase1_demo.json"


@pytest.fixture
def fixed_now() -> datetime:
    return datetime(2026, 12, 29, 12, 0, tzinfo=timezone.utc)


@pytest.fixture
def seeded_repo(tmp_path, fixed_now) -> Repository:
    db_path = tmp_path / "demo.db"
    seed_fixture(db_path, FIXTURE_PATH, now=fixed_now)
    return Repository(db_path)
