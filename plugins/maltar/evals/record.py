#!/usr/bin/env python3
"""Record an eval run in the tracked history and flag regressions.

Usage: python3 plugins/maltar/evals/record.py <results-dir-or-aggregate-result.json> --label <name> [--note <text>]

Writes a summary to evals/history/<date>_<label>.json, rebuilds evals/HISTORY.md and the
results table in the root README.md, and exits 1 when a case that passed in the previous
comparable run (same model and ablation) now fails.
"""
import argparse
import json
import subprocess
import sys
from pathlib import Path

EVALS = Path(__file__).resolve().parent
HISTORY = EVALS / "history"
REPO = EVALS.parents[2]
README = REPO / "README.md"
BEGIN, END = "<!-- eval-history:begin -->", "<!-- eval-history:end -->"


def git(*args):
    try:
        return subprocess.check_output(["git", *args], cwd=REPO, text=True).strip()
    except (OSError, subprocess.CalledProcessError):
        return ""


def summarize(path, label, note, commit):
    if path.is_dir():
        path = path / "aggregate-result.json"
    d = json.loads(path.read_text())
    suite, agg = d["suite"], d["aggregates"]
    cases = {}
    for c in d["cases"]:
        a = c["aggregates"]
        suite_name = c["dir"].split("/")[1] if "/" in c["dir"] else ""
        cases[c["name"]] = {
            "suite": suite_name,
            "passRate": a.get("passRate"),
            "score": a.get("score"),
            "passRateWithout": a.get("passRateWithout"),
            "delta": a.get("delta"),
        }
    return {
        "label": label,
        "note": note,
        "date": d["startedAt"][:10],
        "startedAt": d["startedAt"],
        "commit": commit or git("rev-parse", "--short", "HEAD"),
        "pluginVersion": (suite.get("plugins") or [{}])[0].get("version"),
        "claudeVersion": d.get("claudeVersion"),
        "model": suite.get("modelOverride"),
        "ablation": suite.get("ablation"),
        "partial": d.get("partial", False),
        "costUsd": round(d.get("costUsd", 0), 2),
        "casesTotal": agg.get("casesTotal"),
        "casesPassed": agg.get("casesPassed"),
        "passRate": agg.get("overallPassRate"),
        "score": agg.get("overallScore"),
        "meanDelta": agg.get("meanDelta"),
        "cases": cases,
    }


def load_history():
    runs = [json.loads(p.read_text()) for p in sorted(HISTORY.glob("*.json"))]
    return sorted(runs, key=lambda r: r["startedAt"])


def passed(case):
    return (case.get("passRate") or 0) >= 1


def regressions(prev, cur):
    return sorted(n for n, c in cur["cases"].items()
                  if n in prev["cases"] and passed(prev["cases"][n]) and not passed(c))


def fixes(prev, cur):
    return sorted(n for n, c in cur["cases"].items()
                  if n in prev["cases"] and not passed(prev["cases"][n]) and passed(c))


def previous(runs, cur):
    same = [r for r in runs if r["startedAt"] < cur["startedAt"] and not r["partial"]
            and r["model"] == cur["model"] and r["ablation"] == cur["ablation"]]
    return same[-1] if same else None


def pct(x):
    return "n/a" if x is None else f"{x * 100:.0f}%"


def per_suite(run):
    out = {}
    for c in run["cases"].values():
        s = out.setdefault(c["suite"], [0, 0])
        s[0] += passed(c)
        s[1] += 1
    return ", ".join(f"{k} {v[0]}/{v[1]}" for k, v in sorted(out.items()))


def suite_gain(run, suite):
    ds = [c["delta"] for c in run["cases"].values() if c["suite"] == suite and c["delta"] is not None]
    return f"{sum(ds) / len(ds):+.2f}" if ds and run["ablation"] == "with-without" else "not measured"


def table(runs):
    rows = ["| Date | Run | Model | Cases passed | By suite | Pass rate | Gain, all cases | Gain, outcome cases | Cost |",
            "|---|---|---|---|---|---|---|---|---|"]
    for r in reversed(runs):
        gain = f"{r['meanDelta']:+.2f}" if r["meanDelta"] is not None and r["ablation"] == "with-without" else "not measured"
        flag = " (partial)" if r["partial"] else ""
        rows.append(f"| {r['date']} | {r['label']}{flag} | {r['model']} | {r['casesPassed']} of {r['casesTotal']} | "
                    f"{per_suite(r)} | {pct(r['passRate'])} | {gain} | {suite_gain(r, 'outcome')} | ${r['costUsd']:.2f} |")
    return "\n".join(rows)


def history_md(runs):
    lines = ["# Eval history", "",
             "Every recorded run of the eval suites, newest first. Built by `record.py` from the summaries in `history/`; do not edit by hand.", "",
             "Gain is the mean score difference (0 to 1) between running each case with the plugin and without it (`--ablation with-without`). The triage suite grades a JSON format plain Claude Code does not know, so \"Gain, outcome cases\" is the fairer measure of behaviour.", "",
             table(runs), "", "## Changes between runs", ""]
    for r in reversed(runs):
        lines.append(f"### {r['date']} {r['label']}")
        if r.get("note"):
            lines.append("")
            lines.append(r["note"])
        lines.append("")
        prev = previous(runs, r)
        if not prev:
            lines.append("First comparable run, nothing to compare against.")
        else:
            reg, fix = regressions(prev, r), fixes(prev, r)
            new = sorted(set(r["cases"]) - set(prev["cases"]))
            lines.append(f"Compared with {prev['date']} {prev['label']}.")
            lines.append("")
            lines.append(f"- Regressions (passed before, fail now): {', '.join(reg) if reg else 'none'}")
            lines.append(f"- Fixed (failed before, pass now): {', '.join(fix) if fix else 'none'}")
            lines.append(f"- New cases: {len(new)}")
        failing = sorted(n for n, c in r["cases"].items() if not passed(c))
        lines.append(f"- Failing in this run: {', '.join(failing) if failing else 'none'}")
        lines.append("")
    return "\n".join(lines)


def update_readme(runs):
    text = README.read_text()
    if BEGIN not in text or END not in text:
        print(f"README.md has no {BEGIN} block; skipped", file=sys.stderr)
        return
    head, rest = text.split(BEGIN, 1)
    _, tail = rest.split(END, 1)
    README.write_text(f"{head}{BEGIN}\n{table(runs)}\n{END}{tail}")


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("results")
    ap.add_argument("--label", required=True)
    ap.add_argument("--note", default="")
    ap.add_argument("--commit", default="", help="commit the run tested (default: HEAD)")
    args = ap.parse_args()

    cur = summarize(Path(args.results), args.label, args.note, args.commit)
    HISTORY.mkdir(exist_ok=True)
    (HISTORY / f"{cur['startedAt'][:19].replace(':', '-')}_{args.label}.json").write_text(json.dumps(cur, indent=2) + "\n")

    runs = load_history()
    (EVALS / "HISTORY.md").write_text(history_md(runs))
    update_readme(runs)

    prev = previous(runs, cur)
    print(f"{cur['label']}: {cur['casesPassed']} of {cur['casesTotal']} cases passed, gain {cur['meanDelta']:+.2f}")
    if cur["partial"]:
        print("Partial run: recorded, but leave it out of comparisons.")
    if prev:
        reg = regressions(prev, cur)
        print(f"Compared with {prev['label']}: {len(reg)} regression(s){': ' + ', '.join(reg) if reg else ''}")
        return 1 if reg else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
