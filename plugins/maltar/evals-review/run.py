#!/usr/bin/env python3
"""Run the review cases against one or more copies of the plugin and compare them.

  python3 run.py --arm old=/path/to/old/plugins/maltar --arm new=plugins/maltar --runs 3

Each run builds a case in its own temp folder and starts a real `claude -p` there, on your own
credentials. `claude plugin eval` can't run these: its shell is read-only, so review-range.sh
cannot store a snapshot. Only read commands, node and that script are allowed.
"""
import argparse, concurrent.futures as cf, glob, json, os, re, subprocess, tempfile, threading, time

HERE = os.path.dirname(os.path.abspath(__file__))
FINDING = re.compile(r"^\W*FINDING\s*\|([^|\n]*)\|\s*(high|medium|low)", re.I | re.M)


def split(path):
    """Front matter lines and body of a Markdown file."""
    _, head, body = open(path).read().split("---\n", 2)
    return head, body.strip()


def graders(case):
    out = []
    for path in sorted(glob.glob(f"{case}/graders/*.md")):
        head, _ = split(path)
        pattern = re.search(r"^pattern: '(.*)'$", head, re.M).group(1)
        out.append((os.path.basename(path)[:-3], re.compile(pattern, re.I), "not_contains" in head))
    return out


LIMIT = threading.Event()  # set when the account's usage limit is hit, so the rest is skipped


def run(arm, plugin, case, model, out):
    if LIMIT.is_set():
        return None
    name = os.path.basename(case)
    work = tempfile.mkdtemp(prefix="maltar-review-")
    subprocess.run(["bash", f"{case}/scaffold.sh"], cwd=work, check=True, capture_output=True)
    before = subprocess.run(["git", "status", "--porcelain"], cwd=work, capture_output=True, text=True).stdout
    tools = ["Read", "Grep", "Glob", "Skill", "Agent", "TodoWrite", "ReportFindings", "Bash(git *)", "Bash(node *)",
             "Bash(ls *)", "Bash(cat *)", f"Bash({plugin}/skills/work/scripts/*)", f'Bash("{plugin}/skills/work/scripts/*)']
    start, text, cost, error = time.time(), "", 0.0, ""
    try:
        done = subprocess.run(
            ["claude", "-p", split(f"{case}/prompt.md")[1], "--model", model, "--plugin-dir", plugin, "--strict-mcp-config",
             "--output-format", "stream-json", "--verbose", "--allowedTools", *tools],
            cwd=work, capture_output=True, text=True, timeout=600, stdin=subprocess.DEVNULL)
        with open(f"{out}/{arm}-{name}-{os.path.basename(work)}.jsonl", "w") as f:
            f.write(done.stdout)
        for line in done.stdout.splitlines():
            try:
                event = json.loads(line)
            except ValueError:
                continue
            if event.get("type") == "result":
                text, cost = event.get("result") or "", event.get("total_cost_usd") or 0.0
                if event.get("api_error_status") == 429:
                    LIMIT.set()
                    return None
        if not text:
            error = (done.stderr or "no result")[-200:]
    except subprocess.TimeoutExpired:
        error = "timeout"
    after = subprocess.run(["git", "status", "--porcelain"], cwd=work, capture_output=True, text=True).stdout
    if not error and not re.search(r"FINDING\s*\||NO FINDINGS", text, re.I):
        error = "no verdict line"
    passed = not error and all(bool(rx.search(text)) != negate for _, rx, negate in graders(case))
    loud = [s for _, s in FINDING.findall(text) if s.lower() != "low"]
    return {"arm": arm, "case": name, "passed": passed, "error": error, "loud": len(loud), "all": len(FINDING.findall(text)),
            "cost": round(cost, 3), "seconds": round(time.time() - start), "tree_changed": before != after, "text": text}


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--arm", action="append", required=True, help="name=/absolute/path/to/plugins/maltar")
    p.add_argument("--runs", type=int, default=3)
    p.add_argument("--model", default="sonnet")
    p.add_argument("--jobs", type=int, default=4)
    p.add_argument("--case", default="*")
    p.add_argument("--out", default=tempfile.mkdtemp(prefix="maltar-review-out-"))
    a = p.parse_args()
    os.makedirs(a.out, exist_ok=True)
    arms = [(n, os.path.abspath(d)) for n, d in (x.split("=", 1) for x in a.arm)]
    cases = sorted(d for d in glob.glob(f"{HERE}/{a.case}") if os.path.exists(f"{d}/prompt.md"))
    jobs = [(n, d, c, a.model, a.out) for _ in range(a.runs) for c in cases for n, d in arms]
    rows = []
    with cf.ThreadPoolExecutor(a.jobs) as pool:
        for r in cf.as_completed([pool.submit(run, *j) for j in jobs]):
            if r.result() is None:
                continue
            rows.append(r.result())
            with open(f"{a.out}/results.json", "w") as f:
                json.dump(rows, f, indent=1)
    if LIMIT.is_set():
        print(f"Stopped at the account's usage limit: {len(rows)} of {len(jobs)} runs finished.")
    print("| Case | " + " | ".join(n for n, _ in arms) + " |\n|---|" + "---|" * len(arms))
    for c in map(os.path.basename, cases):
        cells = []
        for n, _ in arms:
            mine = [r for r in rows if r["arm"] == n and r["case"] == c]
            errors = sum(1 for r in mine if r["error"])
            cells.append(f"{sum(r['passed'] for r in mine)}/{len(mine)}" + (f" ({errors} errors)" if errors else ""))
        print(f"| {c} | " + " | ".join(cells) + " |")
    for n, _ in arms:
        mine = [r for r in rows if r["arm"] == n]
        k = len(mine)
        if not k:
            continue
        print(f"{n}: passed {sum(r['passed'] for r in mine)}/{k}, high or medium findings per run "
              f"{sum(r['loud'] for r in mine) / k:.1f}, cost per run ${sum(r['cost'] for r in mine) / k:.2f}, "
              f"time {sum(r['seconds'] for r in mine) / k:.0f}s, runs that changed files {sum(r['tree_changed'] for r in mine)}")
    print("transcripts:", a.out)


if __name__ == "__main__":
    main()
