#!/usr/bin/env python3
"""Looks at GitHub's workflows, before they run with Apple's keys.

    python3 scripts/check_workflows.py        run by the Play test workflow

1. Every step borrowed from elsewhere is fixed to one exact copy (a commit of 40 letters and digits), because a version such
   as v7 can be swapped for other code. To take a newer one: git ls-remote https://github.com/actions/checkout 'refs/tags/v7*'
2. Every job that reads one of Apple's keys says "environment: apple". The keys are there, and it opens only for main.
"""
import re
import sys
from pathlib import Path

FOLDER = Path(__file__).resolve().parent.parent / ".github" / "workflows"


def trouble(name: str, text: str) -> list:
    found = []
    for uses in re.findall(r"^[\s-]*uses:\s*([^\s#]+)", text, re.M):
        if not uses.startswith("./") and not re.search(r"@[0-9a-f]{40}$", uses):
            found.append(f"{name}: {uses} isn't fixed to one exact copy")
    jobs = re.split(r"^(?=  [\w-]+:\s*$)", text.partition("\njobs:\n")[2], flags=re.M)
    for job in jobs:
        if re.search(r"secrets(\.|\[['\"])(ASC_|APPLE_)", job) and not re.search(r"^    environment: apple\b", job, re.M):
            found.append(f"{name}: the job {job.partition(':')[0].strip()} reads Apple's keys outside the environment")
    if re.search(r"^  pull_request_target:|^on:.*pull_request_target", text, re.M):
        found.append(f"{name}: pull_request_target would run a stranger's code with our keys")
    return found


def main() -> None:
    assert trouble("a", "\njobs:\n  x:\n    steps:\n      - uses: a/b@v1\n") and trouble("a", "\njobs:\n  x:\n    env:\n      K: ${{ secrets.ASC_KEY_P8 }}\n")
    found = [line for path in sorted(FOLDER.glob("*.y*ml")) for line in trouble(path.name, path.read_text())]
    print("\n".join(found) or "Every borrowed step is fixed, and only the environment has Apple's keys.")
    sys.exit(1 if found else 0)


if __name__ == "__main__":
    main()
