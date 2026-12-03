#!/usr/bin/env python3
"""Summarise maltar's run records (runs.log) as Markdown.

Usage: report.py <data-folder> [--since YYYY-MM-DD]

Reads <data-folder>/runs.log, one JSON object per line, as written by close-out.
Also counts <data-folder>/triage-corrections.jsonl when it exists.
"""
import datetime
import json
import sys
from collections import Counter
from pathlib import Path

# The stops each track or tier must reach, from "Each track has fixed stops" in
# skills/work/SKILL.md. Gate 0 (approve-triage) is left out: a stated triage
# skips it legitimately, so its absence is not a skip.
FIXED_STOPS = {
    "Fix": ["approve-diff", "approve-close"],
    "Standard": ["approve-plan", "approve-close"],
    "Full": ["approve-spec", "approve-plan", "approve-close"],
    "Project": ["approve-backlog", "approve-start", "approve-close"],
    "Check": ["approve-close"],
    "Ops": ["approve-action", "approve-close"],
}


def load(path, since):
    runs, bad = [], 0
    if not path.exists():
        return runs, bad
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if not line.strip():
            continue
        try:
            run = json.loads(line)
        except ValueError:
            bad += 1
            continue
        if not isinstance(run, dict):
            bad += 1
            continue
        if since and str(run.get("date", "")) < since:
            continue
        runs.append(run)
    return runs, bad


def name(value):
    """Records are written by hand, so accept any case: "build" reads as "Build"."""
    return str(value).strip().capitalize() if value else ""


def number(value):
    try:
        return int(value)
    except (TypeError, ValueError):
        return 0


def kind(run):
    """Fix, Standard, Full or Project for Build runs; the track name otherwise."""
    track = name(run.get("track")) or "Unknown"
    return (name(run.get("tier")) or track) if track == "Build" else track


def missing_stops(run):
    expected = FIXED_STOPS.get(kind(run), [])
    gates = run.get("gates_passed") or []
    if isinstance(gates, str):
        gates = [gates]
    passed = {str(g).strip().lower() for g in gates} if isinstance(gates, list) else set()
    # A run that stopped early never reached its later stops, which is not a skip.
    if str(run.get("outcome", "")).lower() == "stopped":
        return []
    return [g for g in expected if g not in passed]


def table(header, rows):
    out = ["| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    out += ["| " + " | ".join(str(c) for c in r) + " |" for r in rows]
    return "\n".join(out)


def main(argv):
    if not argv or argv[0].startswith("-"):
        sys.exit(__doc__.strip())
    folder = Path(argv[0])
    since = ""
    if "--since" in argv:
        i = argv.index("--since") + 1
        if i >= len(argv):
            sys.exit("report.py: --since needs a date, YYYY-MM-DD")
        try:
            since = datetime.date.fromisoformat(argv[i]).isoformat()
        except ValueError:
            sys.exit(f"report.py: --since {argv[i]} is not a date in the form YYYY-MM-DD")
    runs, bad = load(folder / "runs.log", since)

    print("# maltar run report\n")
    if not runs:
        where = folder / "runs.log"
        print(f"No run records in `{where}`" + (f" since {since}." if since else "."))
        if bad:
            print(f"\n{bad} line(s) could not be read as JSON.")
        return

    dates = sorted(str(r.get("date", "")) for r in runs if r.get("date"))
    span = f"{dates[0]} to {dates[-1]}" if dates else "unknown dates"
    print(f"{len(runs)} runs, {span}.\n")

    kinds = Counter(kind(r) for r in runs)
    reopened = Counter(kind(r) for r in runs if number(r.get("gates_reopened")) > 0)
    skipped = Counter(kind(r) for r in runs if missing_stops(r))
    rows = [(k, n, reopened[k], skipped[k]) for k, n in kinds.most_common()]
    print("## By track and tier\n")
    print(table(["Track or tier", "Runs", "A gate re-opened", "Missed a fixed stop"], rows))

    print("\n## Outcomes\n")
    outcomes = Counter(str(r.get("outcome") or "unknown") for r in runs)
    print(table(["Outcome", "Runs"], outcomes.most_common()))

    misses = [(r.get("date", "?"), kind(r), ", ".join(missing_stops(r))) for r in runs if missing_stops(r)]
    if misses:
        print("\n## Runs that missed a fixed stop\n")
        print("A run that ended without one of its track's fixed stops skipped it. See close-out's signals.\n")
        print(table(["Date", "Track or tier", "Missing"], misses))

    corrections = folder / "triage-corrections.jsonl"
    if corrections.exists():
        n = sum(1 for line in corrections.read_text(encoding="utf-8", errors="replace").splitlines() if line.strip())
        print(f"\n{n} triage correction(s) logged in `{corrections}`.")
    if bad:
        print(f"\n{bad} line(s) in runs.log could not be read as JSON and were left out.")


if __name__ == "__main__":
    main(sys.argv[1:])
