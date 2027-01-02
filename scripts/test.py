#!/usr/bin/env python3
"""Plays the game's tests side by side and says which failed and why.

    scripts/test.py                 everything, as the checks on GitHub do (about 20 minutes on four cores)
    scripts/test.py play tide       only the tests with these in their names
    scripts/test.py --failed        only what failed last time
    scripts/test.py --part 2/8      the second of eight shares that take about equally long, for eight machines
    ... | scripts/test.py --learn   how long each takes, from the lines a run printed. See TIMES
    scripts/test.py --soak 4        every played test with four other seeds, each at another time of day
    scripts/test.py --stranger      before a build: touches everything, puts it back, and runs errands ashore (tests/stranger.gd)
    SEED=12 AT=22:00 scripts/test.py play      one of those again, exactly as it went

A test is any game/tests/*_test.gd, and fit.gd and friends_page.gd. A new one is found by its name. A line such as
"## Also run with: VISITS=1" near its top plays it once more that way.

In a test every frame lasts equally long however busy the computer is, the clock starts at a set time, and chance comes
from SEED. So the same code always goes the same way: a failure is there again when you look for it, and it comes from
the change. Starting Godot by hand without --fixed-fps gives that up, and a busy computer then fails tests by itself.
"""
import argparse
import concurrent.futures
import datetime
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TESTS = ROOT / "game/tests"
LOGS = ROOT / "build/tests"
RATE = 160  # Frames a second. core/clock.gd counts by the same number.
LIMIT = 700  # Seconds before a test counts as stuck,
SLOWEST = 4  # or this many times what it usually takes, if that is more. Some of GitHub's machines are three times as slow as most.
DAY = os.environ.get("DAY", "2026-12-23")  # The time of year goes by it: DAY=2027-07-20 is winter. Some tests count on the usual day.
TIMES = TESTS / "times.json"  # Seconds each took on GitHub. Only for sharing them out, so it need not be exact: learn again when the shares drift apart.
NEW = 20  # Seconds a test is taken to need until its time is known.
STRANGER = {"toddler": 3, "undo": 3, "corridor": 5, "crowd": 5, "hearing": 4, "everything": 6, "hasty": 1}  # The runs in tests/stranger.gd, and in how many shares.
HOURS = ["06:30", "13:00", "18:30", "23:00"]


def godot() -> str:
    if os.environ.get("GODOT"):
        return os.environ["GODOT"]
    kept = sorted(Path.home().glob(".cache/shellbound-godot/*/Godot_v*_linux.x86_64"))
    wanted = re.search(r"^version=(\S+)", (ROOT / "scripts/install-godot.sh").read_text(), re.M).group(1)
    for program in kept:
        if program.parent.name == wanted:
            return str(program)
    return subprocess.run([ROOT / "scripts/install-godot.sh"], check=True, capture_output=True, text=True).stdout.split("\n")[-2]


def find() -> list:
    """Every test as (name, script, what it is played with)."""
    out = []
    for path in sorted(TESTS.glob("*.gd")):
        if not path.stem.endswith("_test") and path.stem not in ("fit", "friends_page"):
            continue
        out.append((path.stem, path, {}))
        for also in re.findall(r"^## Also run with: (.+)$", path.read_text(), re.M):
            with_ = dict(pair.split("=", 1) for pair in also.split())
            out.append((path.stem + " " + also.strip(), path, with_))
    took = times()
    return sorted(out, key=lambda t: -took.get(t[0], NEW))  # The longest begin first, so none is left over at the end.


def times() -> dict:
    return json.loads(TIMES.read_text()) if TIMES.exists() else {}


def share(tests: list, one: int, of: int) -> list:
    """The tests of machine `one` of `of`. The longest goes first, each to whoever has the least to do so far, so every
    test is in exactly one share and all machines agree on whose it is."""
    took = times()
    shares, load = [[] for _ in range(of)], [0.0] * of
    for t in tests:
        least = load.index(min(load))
        shares[least].append(t)
        load[least] += took.get(t[0], NEW)
    return shares[one - 1]


def learn(lines) -> None:
    """Keeps the times in lines like "ok   tide_test   41.1 s". Names that are no longer tests are dropped."""
    found = {m[1].strip(): round(float(m[2])) for m in (re.search(r"\bok {6}(\S.*?) +([\d.]+) s$", line.rstrip()) for line in lines) if m}
    known = {**times(), **found}
    kept = {name: known[name] for name, _path, _with in find() if name in known}
    TIMES.write_text(json.dumps(dict(sorted(kept.items())), indent=1) + "\n")
    print(f"{len(found)} times read, {len(kept)} kept in {TIMES.relative_to(ROOT)}")


def is_played(path: Path) -> bool:
    text = path.read_text()
    return "SEED" in text and "main.tscn" in text or 'extends "res://tests/' in text


def play(program: str, name: str, path: Path, with_: dict) -> tuple:
    log = LOGS / (re.sub(r"[^\w=.-]+", "_", name) + ".log")
    at = with_.get("AT", os.environ.get("AT", "10:00"))
    start = datetime.datetime.fromisoformat(f"{DAY}T{at}:00+00:00").timestamp()
    own = tempfile.mkdtemp(prefix="test-home-")  # Each keeps its saves to itself.
    env = {**os.environ, "TZ": "UTC", **with_, "TEST_CLOCK": str(int(start)), "XDG_DATA_HOME": own}
    limit = max(LIMIT, round(SLOWEST * times().get(name, NEW)))
    began = time.time()
    with open(log, "w") as out:
        try:
            code = subprocess.run([program, "--headless", "--fixed-fps", str(RATE), "--path", ROOT / "game", "-s", f"res://tests/{path.name}"],
                                  stdout=out, stderr=subprocess.STDOUT, env=env, timeout=limit).returncode
        except subprocess.TimeoutExpired:
            code = f"stuck for {limit} seconds"
    shutil.rmtree(own, ignore_errors=True)
    return name, code, log, time.time() - began


def why(code, log: Path) -> list:
    """What went wrong, in a few lines, or nothing."""
    lines = log.read_text(errors="replace").splitlines()
    said = []
    for i, line in enumerate(lines):
        # A fault in a script does not stop the game, so it would pass unseen.
        if "SCRIPT ERROR" in line and line not in said:
            said += [line] + [l for l in lines[i + 1:i + 5] if l.startswith("   ")]
    said += [l for l in lines if l.startswith("FAILED") and l not in said]
    if code != 0 and not said:
        said = [f"It ended with {code} and said nothing. Its last lines:"] + lines[-12:]
    return said


def main() -> int:
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("words", nargs="*", help="play only tests with one of these in their names")
    ask.add_argument("--failed", action="store_true", help="only what failed last time")
    ask.add_argument("--part", metavar="I/N", help="play only the Ith of N shares")
    ask.add_argument("--soak", type=int, metavar="N", default=0, help="play each played test with N other seeds")
    ask.add_argument("--stranger", action="store_true", help="the long runs before a build, instead of the tests")
    ask.add_argument("--from", type=int, default=100, dest="first", help="the first seed of a soak")
    ask.add_argument("--jobs", type=int, default=os.cpu_count() or 2, help="how many at once (one for each core)")
    ask.add_argument("--learn", action="store_true", help="read how long tests took from standard input, and play none")
    ask.add_argument("--no-import", action="store_true", help="skip bringing the project's files up to date")
    a = ask.parse_args()

    if a.learn:
        learn(sys.stdin)
        return 0
    LOGS.mkdir(parents=True, exist_ok=True)
    last = LOGS / "failed.json"
    tests = find()
    if a.stranger:
        tests = [(f"stranger {only} {i + 1}/{of}", TESTS / "stranger.gd", {"ONLY": only, "PART": f"{i + 1}/{of}"}) for only, of in STRANGER.items() for i in range(of)]
    if a.soak:
        tests = [(f"{name} SEED={a.first + i} AT={HOURS[i % len(HOURS)]}", path, {**with_, "SEED": str(a.first + i), "AT": HOURS[i % len(HOURS)]})
                 for i in range(a.soak) for name, path, with_ in tests if is_played(path)]
    if a.failed:
        again = json.loads(last.read_text()) if last.exists() else []
        tests = [(name, TESTS / script, with_) for name, script, with_ in again]
    if a.words:
        tests = [t for t in tests if any(w.removesuffix(".gd") in t[0] for w in a.words)]
    if a.part:
        one, of = map(int, a.part.split("/"))
        if not 1 <= one <= of:
            ask.error("--part is I/N, with I from 1 to N")
        tests = share(tests, one, of)
    if not tests:
        print("No test is called that. There are: " + ", ".join(sorted({t[0] for t in find()})) if not a.failed else "Nothing failed last time.")
        return 0 if a.failed else 2

    program = godot()
    if not a.no_import:  # New files and new class names are unknown to Godot until this has run.
        for attempt in range(2):  # It can crash as it closes the first time, with the work done.
            if subprocess.run([program, "--headless", "--path", ROOT / "game", "--import"], capture_output=True).returncode == 0:
                break

    began = time.time()
    failed = []
    with concurrent.futures.ThreadPoolExecutor(max(1, a.jobs)) as pool:
        waiting = {pool.submit(play, program, *t): t for t in tests}
        for done in concurrent.futures.as_completed(waiting):
            name, code, log, took = done.result()
            said = why(code, log)
            bad = code != 0 or bool(said)
            print(f"{'FAILED' if bad else 'ok':<8}{name:<40}{took:6.1f} s", flush=True)
            if bad:
                failed.append((waiting[done], said, log))
    for (name, _path, _with), said, log in failed:
        print(f"\n--- {name} ({log.relative_to(ROOT)})")
        print("\n".join(line[:600] for line in said[:24]) + (f"\n... and {len(said) - 24} more lines" if len(said) > 24 else ""))
    last.write_text(json.dumps([[t[0], t[1].name, t[2]] for t, _, _ in failed]))
    print(f"\n{len(tests) - len(failed)} of {len(tests)} passed in {time.time() - began:.0f} s." + (" Again: scripts/test.py --failed" if failed else ""))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
