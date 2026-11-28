# Build the bundled ladder asset from the burst master.
#
# The full ladder_master.jsonl is 115MB / 15,351 meanings — far too big to ship
# as a Flutter asset. This script cuts an on-device subset that keeps the app
# fully functional offline:
#   1. EVERY meaning referenced by a bundled test-prep key_expression
#      (meaning_id links from TOEIC Q11/Q11x, OPIc, 토스 핵심표현) — so the
#      "사다리 점프" from an exam expression always resolves.
#   2. A stride sample across the rest of the master (domain spread) up to
#      TARGET_ROWS, so the Mock rotation / browsing shows real variety.
#
# Run:  python tool/build_ladder_asset.py   (cwd = app/)
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]  # talkverse-m/
APP = ROOT / "app"
MASTER = ROOT / "grammar_std" / "_out" / "ladder_master.jsonl"
TESTPREP = ROOT / "opic_db" / "testprep_db"
OUT = APP / "assets" / "data" / "ladder_master.jsonl"

TARGET_ROWS = 1200

LINK_SOURCES = [
    "toeic_s_q11_answers.jsonl",
    "toeic_s_q11x_answers.jsonl",
    "opic_answers.jsonl",
    "toeic_speaking_key_expressions.jsonl",
]


def linked_meaning_ids() -> set[int]:
    ids: set[int] = set()
    for name in LINK_SOURCES:
        path = TESTPREP / name
        for line in path.open(encoding="utf-8"):
            row = json.loads(line)
            if "key_expressions" in row:
                for ke in row["key_expressions"]:
                    if ke.get("meaning_id") is not None:
                        ids.add(int(ke["meaning_id"]))
            elif row.get("meaning_id") is not None:
                ids.add(int(row["meaning_id"]))
    return ids


def main() -> None:
    linked = linked_meaning_ids()
    print(f"linked meaning_ids from testprep: {len(linked)}")

    rows: list[str] = []
    total = 0
    with MASTER.open(encoding="utf-8") as f:
        master_lines = f.readlines()
    total = len(master_lines)

    keep: dict[int, str] = {}
    for line in master_lines:
        mid = json.loads(line)["meaning_id"]
        if mid in linked:
            keep[mid] = line

    missing = linked - set(keep)
    if missing:
        print(f"WARNING: {len(missing)} linked ids not in master: {sorted(missing)[:10]}...")

    pad = TARGET_ROWS - len(keep)
    if pad > 0:
        stride = max(1, total // pad)
        for i in range(0, total, stride):
            row = json.loads(master_lines[i])
            mid = row["meaning_id"]
            if mid not in keep:
                keep[mid] = master_lines[i]
            if len(keep) >= TARGET_ROWS:
                break

    OUT.parent.mkdir(parents=True, exist_ok=True)
    with OUT.open("w", encoding="utf-8", newline="\n") as f:
        for mid in sorted(keep):
            f.write(keep[mid].rstrip("\n") + "\n")

    size_mb = OUT.stat().st_size / 1e6
    print(f"wrote {len(keep)} meanings ({size_mb:.1f} MB) -> {OUT}")


if __name__ == "__main__":
    sys.exit(main())
