#!/usr/bin/env python3
"""The speed pass before a major release: measures what the game costs, against the limits and against the last release.

    scripts/speed.py                       about fifteen minutes on four cores; writes build/speed/speed.json
    scripts/speed.py --before OLD.json     the same, beside an earlier one
    scripts/speed.py --only garden script  only these parts: places, ride, garden, script, growth, size

It counts and never plays on a phone, so it can say that something got dearer and not that it runs at 60 a second. Script
times depend on the computer: compare them only with others from the same kind of machine. Needs what places.py needs.
"""
import argparse
import concurrent.futures
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from places import GROUPS, MOST_DRAWS, MOST_TRIANGLES, take  # noqa: E402
from test import ROOT, godot  # noqa: E402

OUT = ROOT / "build/speed"
FULL = [["full_day", "full_dusk", "full_night"]]  # A home after sixty days.
GARDENS = {"every square planted": [], "one of everything": ["things"], "rooms": ["houses"], "rooms with a floor above": ["tall"]}
SCRIPT = ["home_day", "full_day", "beach_ashore_day", "pool_near_day", "cove_ashore_day", "caves_ashore_night"]
JOBS = max(1, (os.cpu_count() or 2) * 3 // 4)
PARTS = ["places", "ride", "garden", "script", "growth", "size"]


def play(program: str, script: str, args: list, drawn: bool) -> str:
    """What a script in game/tests prints."""
    env = {**os.environ, "TZ": "UTC", "TEST_CLOCK": "1798020000"}
    if "VK_ICD_FILENAMES" not in env and Path("/opt/lavapipe/lvp_icd.json").exists():
        env["VK_ICD_FILENAMES"] = "/opt/lavapipe/lvp_icd.json"
    screen = ["xvfb-run", "-a", "-s", "-screen 0 390x844x24"] if drawn else []
    how = ["--rendering-driver", "vulkan", "--rendering-method", "mobile", "--resolution", "390x844"] if drawn else ["--headless"]
    with tempfile.TemporaryDirectory() as own:
        run = subprocess.run([*screen, program, "--path", ROOT / "game", *how, "--audio-driver", "Dummy", "-s", f"res://tests/{script}", "--", *map(str, args)],
                             capture_output=True, text=True, env={**env, "XDG_DATA_HOME": own}, timeout=3600)
    if "SCRIPT ERROR" in run.stdout + run.stderr:
        raise SystemExit(f"{script} {args} went wrong:\n" + "\n".join((run.stdout + run.stderr).splitlines()[-25:]))
    return run.stdout


def main() -> int:
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("--before", type=Path)
    ask.add_argument("--only", nargs="+", choices=PARTS, default=PARTS)
    a = ask.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    program = godot()
    for attempt in range(2):
        if subprocess.run([program, "--headless", "--path", ROOT / "game", "--import"], capture_output=True).returncode == 0:
            break
    rows, over = {}, []  # rows: name to [number, unit].

    def note(name: str, number: float, unit: str, most=None) -> None:
        rows[name] = [number, unit]
        if most is not None and number > most:
            over.append(f"{name}: {number:g} {unit}, and the limit is {most:g}")

    if "places" in a.only:
        groups = GROUPS + FULL
        with concurrent.futures.ThreadPoolExecutor(JOBS) as pool:
            taken = list(pool.map(lambda group: take(program, ROOT / "game", OUT, group), groups))
        for group, found in zip(groups, taken):
            for name in group:
                if name not in found:
                    over.append(f"{name}: could not be measured")
                    continue
                note(f"{name}: draws", found[name][0], "", MOST_DRAWS)
                note(f"{name}: triangles", found[name][1], "", MOST_TRIANGLES)
    if "ride" in a.only:  # Up the rope and down again, with every shore in view from above.
        with concurrent.futures.ThreadPoolExecutor(JOBS) as pool:
            texts = list(pool.map(lambda part: play(program, "ride_test.gd", [OUT, part], True), ["up", "turned", "down"]))
        seen = [(n, int(d), float(t)) for n, d, t in re.findall(r"^(\S+): (\d+) draws, ([\d.]+)k triangles", "\n".join(texts), re.M)]
        if not seen:
            raise SystemExit("The ride could not be measured. Is there a Vulkan driver?")
        note("the ride: draws at worst", max(s[1] for s in seen), "", MOST_DRAWS)
        note("the ride: triangles at worst", max(s[2] for s in seen) * 1000, "", MOST_TRIANGLES)
    if "garden" in a.only:
        with concurrent.futures.ThreadPoolExecutor(JOBS) as pool:
            full = pool.map(lambda args: play(program, "garden_cost.gd", [OUT, *args], True), GARDENS.values())
            said = pool.map(lambda args: play(program, "garden_cost.gd", [OUT, *args, "budget"], True), GARDENS.values())
            both = list(zip(GARDENS, full, said))
        # The limits are for what a player gets, where the game leaves detail out by itself (look/budget.gd). What it would
        # cost in full has none, but when that grows, a full home loses more of its detail.
        for name, in_full, text in both:
            views, whole = ([(int(d), int(t)) for d, t in re.findall(r"^VIEW \S+ +(\d+) +(\d+)", x, re.M)] for x in [text, in_full])
            if not views or not whole:
                raise SystemExit("The garden could not be measured. Is there a Vulkan driver?")
            note(f"garden, {name}: draws at worst", max(v[0] for v in views), "", MOST_DRAWS)
            note(f"garden, {name}: triangles at worst", max(v[1] for v in views), "", MOST_TRIANGLES)
            note(f"garden, {name}: views over a limit, of {len(views)}", sum(v[0] > MOST_DRAWS or v[1] > MOST_TRIANGLES for v in views), "", 0)
            note(f"garden, {name}: triangles in full detail", max(v[1] for v in whole), "")
    if "script" in a.only:  # One at a time and with nothing else running, or the times mean nothing. A usual frame has no limit,
        # because this computer is not a phone: look at what changed since last time.
        for name, usual, rare, worst, change in re.findall(r"^(\S+) +([\d.]+) ms usually, +([\d.]+) ms one frame in 100, +([\d.]+) ms at worst, +([\d.]+) ms after", play(program, "perf.gd", SCRIPT, False), re.M):
            note(f"{name}: script, a usual frame", float(usual), "ms")
            note(f"{name}: script, one frame in 100", float(rare), "ms", 8.0)  # Half of a frame.
    if "growth" in a.only:
        good = subprocess.run([sys.executable, ROOT / "scripts/test.py", "--no-import", "long_test"]).returncode == 0
        note("a long sitting piles nothing up (0 is good)", int(not good), "", 0)
    if "size" in a.only:
        pack = OUT / "game.zip"
        subprocess.run([program, "--headless", "--path", ROOT / "game", "--export-pack", "iOS", pack], capture_output=True, timeout=600)
        note("the game's own files, packed", round(pack.stat().st_size / 1e6, 1), "MB")
        pack.unlink()

    was = json.loads(a.before.read_text()) if a.before else {}
    print()
    for name, (number, unit) in rows.items():
        old = was.get(name, [None])[0]
        print(f"{name:<62}{number:>9g} {unit:<3}" + ("" if old is None else f"{old:>9g}" + (f"  {100 * (number - old) / old:+.0f}%" if old else "")))
    (OUT / "speed.json").write_text(json.dumps(rows, indent=1) + "\n")
    print("\n" + ("Over a limit:\n  " + "\n  ".join(over) if over else "Everything is inside its limits.") + f"\nKept in {OUT.relative_to(ROOT)}/speed.json")
    return 1 if over else 0


if __name__ == "__main__":
    sys.exit(main())
