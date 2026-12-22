#!/usr/bin/env python3
"""content-check: code may be committed here, user content may not.

The repository's `content-policy` file says what may be committed:

    allow templates/**          a path may be committed if an allow line matches it
    deny  **/*.db               ... and no deny line does

Anything no allow line names is refused, so new kinds of files are user content until
someone says otherwise. User content belongs in the private content repository
(named at the top of content-policy), not in this public one.

    content-check.py --staged             what is about to be committed (the pre-commit hook)
    content-check.py --range A..B         what a push or a pull request adds (CI)
    content-check.py --all                everything tracked
    content-check.py PATH...              these paths

Only files that are added, copied, renamed or changed are checked; taking a file out
is always allowed. Exit 1 if any path is refused. Standard library only.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path
from typing import Iterable, List, Tuple

POLICY = "content-policy"


def pattern(glob: str) -> re.Pattern:
    """A glob where * stays within a folder and ** crosses folders."""
    out, i = "", 0
    while i < len(glob):
        if glob.startswith("**/", i):
            out, i = out + "(?:.*/)?", i + 3
        elif glob.startswith("**", i):
            out, i = out + ".*", i + 2
        elif glob[i] == "*":
            out, i = out + "[^/]*", i + 1
        elif glob[i] == "?":
            out, i = out + "[^/]", i + 1
        else:
            out, i = out + re.escape(glob[i]), i + 1
    return re.compile(out + r"\Z")


def policy(root: Path) -> List[Tuple[str, str, re.Pattern]]:
    rules = []
    for n, line in enumerate((root / POLICY).read_text(encoding="utf-8").splitlines(), 1):
        line = line.split("#", 1)[0].strip()
        if not line:
            continue
        kind, _, glob = line.partition(" ")
        if kind not in ("allow", "deny") or not glob.strip():
            sys.exit(f"{POLICY}:{n}: expected 'allow GLOB' or 'deny GLOB', found {line!r}")
        rules.append((kind, glob.strip(), pattern(glob.strip())))
    return rules


def verdict(path: str, rules) -> Tuple[bool, str]:
    denied = next((g for k, g, p in rules if k == "deny" and p.match(path)), None)
    if denied:
        return False, f"user content ({denied})"
    if any(k == "allow" and p.match(path) for k, g, p in rules):
        return True, ""
    return False, "not named in content-policy"


def git(root: Path, *args: str) -> List[str]:
    out = subprocess.run(["git", "-c", "core.quotepath=off", *args], cwd=root, check=True,
                         capture_output=True, text=True).stdout
    return [x for x in out.split("\0") if x]


def changed(root: Path, *diff: str) -> Iterable[str]:
    return git(root, "diff", "--name-only", "-z", "--no-renames", "--diff-filter=ACMR", *diff)


def main(argv=None) -> int:
    a = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    a.add_argument("--staged", action="store_true")
    a.add_argument("--range", default="")
    a.add_argument("--all", action="store_true")
    a.add_argument("paths", nargs="*")
    args = a.parse_args(argv)
    root = Path(git(Path.cwd(), "rev-parse", "--show-toplevel")[0].strip())
    rules = policy(root)
    if args.staged:
        paths = changed(root, "--cached")
    elif args.range:
        paths = changed(root, args.range)
    elif args.all:
        paths = git(root, "ls-files", "-z")
    else:
        paths = args.paths
    refused = [(p, why) for p in paths for ok, why in [verdict(p, rules)] if not ok]
    for p, why in refused:
        print(f"refused: {p}: {why}", file=sys.stderr)
    if refused:
        print(f"\n{len(refused)} path(s) are user content, or not named in {POLICY}. User content goes in the "
              "private content repository (see the top of content-policy). If a path is code, add an allow line.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
