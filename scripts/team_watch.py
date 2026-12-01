#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Team-board watchdog (docs/team-board.md). Read-only: it changes nothing anywhere.

For each open board row (status todo/doing/review), find the newest GitHub activity that names the row's id:
commits on the default branch (last 100) and PRs (last 50, any state; title, body or branch) in H700, ReduxOS and
Redux. If neither that activity nor the row's own 'Updated' time is newer than --hours, the row is stalled.
Prints one nudge per agent, ready to paste into that agent's chat, or 'OK: nothing stalled'.

Uses `gh api` (REST) so it works behind the agent proxy; falls back to unauthenticated urllib if gh is missing.
Python 3.9+, standard library only. Exit 0 = nothing stalled, 3 = stalled rows found, 1 = error.

  python3 scripts/team_watch.py [--board docs/team-board.md | --board-from-github] [--hours 6] [--now ISO]
"""
import argparse
import base64
import datetime as dt
import json
import pathlib
import re
import shutil
import subprocess
import sys
import urllib.request

OWNER = "wilcox101-maker"
REPOS = ["Allwinner-H700-Custom-Kernel-Research", "ReduxOS-Allwinner-H700", "Anbernic_RG34XXSP_Redux"]
BOARD_PATH = "docs/team-board.md"
OPEN = {"todo", "doing", "review"}
# Board/watchdog upkeep names every id; it is not progress on any of them.
BOARD_SELF = re.compile(r"team[-_ ]board|team[-_ ]watch", re.I)
ET = dt.timezone(dt.timedelta(hours=-5))  # US Eastern standard time; board times are ET


def api(path):
    """GET a GitHub REST path; return parsed JSON or None on 404/any failure."""
    if shutil.which("gh"):
        r = subprocess.run(["gh", "api", path], capture_output=True, text=True)
        if r.returncode == 0:
            return json.loads(r.stdout)
    try:
        req = urllib.request.Request("https://api.github.com/" + path,
                                     headers={"Accept": "application/vnd.github+json"})
        with urllib.request.urlopen(req, timeout=30) as f:
            return json.load(f)
    except Exception:
        return None


def read_board(args):
    if args.board_from_github:
        meta = api(f"repos/{OWNER}/{REPOS[0]}/contents/{BOARD_PATH}")
        if not meta:
            sys.exit("error: cannot read the board from GitHub")
        return base64.b64decode(meta["content"]).decode("utf-8")
    return pathlib.Path(args.board).read_text(encoding="utf-8")


def parse_rows(text):
    m = re.search(r"<!-- team-board:start.*?-->(.*?)<!-- team-board:end -->", text, re.S)
    if not m:
        sys.exit("error: board markers not found")
    rows = []
    for line in m.group(1).splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) != 6 or cells[0] in ("Id", "") or set(cells[0]) <= {"-"}:
            continue
        rid, agent, repo, task, status, updated = cells
        when = dt.datetime.strptime(updated, "%Y-%m-%d %H:%M").replace(tzinfo=ET)
        rows.append({"id": rid, "agent": agent, "repo": repo, "task": task,
                     "status": status.split(":")[0].strip().lower(), "updated": when})
    return rows


def ts(s):
    return dt.datetime.fromisoformat(s.replace("Z", "+00:00"))


def activity():
    """Return (list of (text, time, label), set of unreachable repo names) for recent commits and PRs."""
    out, unreachable = [], set()
    for repo in REPOS:
        commits = api(f"repos/{OWNER}/{repo}/commits?per_page=100")
        if commits is None:
            unreachable.add(repo)
            continue
        for c in commits:
            out.append((c["commit"]["message"], ts(c["commit"]["committer"]["date"]),
                        f"{repo.split('-')[0]} {c['sha'][:7]}"))
        for p in api(f"repos/{OWNER}/{repo}/pulls?state=all&sort=updated&direction=desc&per_page=50") or []:
            text = " ".join([p.get("title") or "", p.get("body") or "", p["head"]["ref"]])
            out.append((text, ts(p["updated_at"]), f"{repo.split('-')[0]} #{p['number']}"))
    return out, unreachable


SHORT = {"H700": REPOS[0], "ReduxOS": REPOS[1], "Redux": REPOS[2]}


def row_repos(field):
    """Board 'Repo' column -> repo names ('all' = every repo)."""
    if field.strip().lower() == "all":
        return set(REPOS)
    return {SHORT[w] for w in re.findall(r"ReduxOS|Redux|H700", field)}


def mentions(text, rid):
    return re.search(r"(?<![A-Za-z0-9])" + re.escape(rid) + r"(?![A-Za-z0-9])", text, re.I) is not None


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--board", default=str(pathlib.Path(__file__).resolve().parent.parent / BOARD_PATH))
    ap.add_argument("--board-from-github", action="store_true")
    ap.add_argument("--hours", type=float, default=6.0)
    ap.add_argument("--now", help="ISO time for tests (default: now)")
    args = ap.parse_args()

    now = dt.datetime.fromisoformat(args.now) if args.now else dt.datetime.now(dt.timezone.utc)
    limit = dt.timedelta(hours=args.hours)
    rows = [r for r in parse_rows(read_board(args)) if r["status"] in OPEN]
    acts, unreachable = activity() if rows else ([], set())
    unknown = []

    stalled = {}
    stalled_ids = []
    for r in rows:
        hits = [(t, label) for text, t, label in acts if mentions(text, r["id"]) and not BOARD_SELF.search(text)]
        last, where = max(hits, default=(r["updated"], "board"))
        if r["updated"] > last:
            last, where = r["updated"], "board"
        if now - last > limit and where == "board" and row_repos(r["repo"]) & unreachable:
            # Can't see the repo the work lives in: say so, never nudge on missing data.
            unknown.append(f"{r['id']} ({r['agent']}; {', '.join(sorted(row_repos(r['repo']) & unreachable))} unreadable)")
            continue
        if now - last > limit:
            age = (now - last).total_seconds() / 3600
            short = r["task"] if len(r["task"]) <= 50 else r["task"][:47].rstrip() + "..."
            stalled.setdefault(r["agent"], []).append(f"{r['id']} ({short}; {age:.0f} h, last: {where})")
            stalled_ids.append(r["id"])

    if unknown:
        print("UNKNOWN (repo unreadable, not nudged): " + "; ".join(unknown))
    if not stalled:
        print(f"OK: nothing stalled ({len(rows)} open rows, limit {args.hours:g} h)")
        return 0
    for agent, items in stalled.items():
        print(f"--- nudge for {agent} ---")
        print(f"From the Manager's team board (H700 docs/team-board.md): no GitHub activity on "
              f"{'; '.join(items)}. Pick up the top one now, name its id in your branch/PR, and end the block "
              f"with a research-sync line. If it's blocked, say why so the Manager can mark it.")
    print("STALLED: " + " ".join(sorted(stalled_ids)))
    return 3


if __name__ == "__main__":
    sys.exit(main())
