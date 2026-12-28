"""Fails if any file in assets/ lacks a complete, allowed license record."""

import csv
import sys
from pathlib import Path

ALLOWED = {"Project-owned", "CC0-1.0", "CC-BY-3.0", "CC-BY-4.0", "MIT", "OFL-1.1"}
FIELDS = ("path", "author", "license", "source")


def find_problems(root: Path) -> list[str]:
    record = root / "docs/asset-licenses.csv"
    with record.open(newline="", encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))

    problems = []
    listed = set()
    for number, row in enumerate(rows, start=2):
        missing = [field for field in FIELDS if not (row.get(field) or "").strip()]
        if missing:
            problems.append(f"line {number}: missing {', '.join(missing)}")
            continue
        if row["license"] not in ALLOWED:
            problems.append(f"{row['path']}: license {row['license']!r} is not allowed")
        if row["path"] in listed:
            problems.append(f"{row['path']}: listed twice")
        listed.add(row["path"])

    present = {
        path.relative_to(root).as_posix()
        for path in (root / "assets").rglob("*")
        if path.is_file() and path.suffix not in {".import", ".uid"}
    }
    problems += [f"{path}: no license record" for path in sorted(present - listed)]
    problems += [f"{path}: listed but not in the project" for path in sorted(listed - present)]
    return problems


if __name__ == "__main__":
    found = find_problems(Path(__file__).resolve().parents[1])
    for problem in found:
        print(problem)
    print(f"Asset licenses: {len(found)} problem(s)")
    sys.exit(1 if found else 0)
