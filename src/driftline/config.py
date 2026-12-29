from __future__ import annotations

import os
from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path


def _env_bool(env: Mapping[str, str], name: str, default: bool = False) -> bool:
    raw = env.get(name)
    if raw is None:
        return default
    return raw.strip().lower() in {"1", "true", "yes", "on"}


@dataclass(frozen=True)
class Settings:
    db_path: Path = Path("data/driftline.db")
    llm_enabled: bool = False
    nudges_opt_in: bool = False
    host: str = "127.0.0.1"
    port: int = 8765

    @classmethod
    def from_env(cls, environ: Mapping[str, str] | None = None) -> Settings:
        env = os.environ if environ is None else environ
        raw_port = env.get("DRIFTLINE_PORT", "8765")
        try:
            port = int(raw_port)
        except ValueError as exc:
            raise ValueError("DRIFTLINE_PORT must be an integer") from exc
        return cls(
            db_path=Path(env.get("DRIFTLINE_DB_PATH", "data/driftline.db")),
            llm_enabled=_env_bool(env, "DRIFTLINE_LLM_ENABLED", False),
            nudges_opt_in=_env_bool(env, "DRIFTLINE_NUDGES_OPT_IN", False),
            host=env.get("DRIFTLINE_HOST", "127.0.0.1"),
            port=port,
        )
