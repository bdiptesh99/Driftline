from __future__ import annotations

import argparse
from pathlib import Path

from driftline.demo import seed_fixture

REPO_ROOT = Path(__file__).resolve().parents[3]


def main() -> int:
    parser = argparse.ArgumentParser(description="Seed Driftline with synthetic demo data.")
    parser.add_argument(
        "--db",
        default=str(REPO_ROOT / "data" / "demo.db"),
        help="Ignored SQLite path to create (default: data/demo.db).",
    )
    parser.add_argument(
        "--fixture",
        default=str(REPO_ROOT / "fixtures" / "phase1_demo.json"),
        help="Synthetic fixture JSON path.",
    )
    args = parser.parse_args()
    result = seed_fixture(args.db, args.fixture)
    print(
        f"Seeded {result['thoughts']} synthetic thoughts into {args.db} "
        f"with {result['edges']} suggested edges."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
