#!/usr/bin/env python3
"""Does every place still look like part of one island? A picture of each by day and by night, and what is in it.

    scripts/one_look.py build/one-look              about four minutes on four cores. Look at all.jpg as well.
    scripts/one_look.py build/one-look --keep       the look has changed on purpose: remember this one from now on

What is measured is the land in the middle of the picture, without sea, sky or signs:
    light    how light it usually is, 0 to 100
    colour   how strong its colours usually are
    loudest  how strong the strongest twentieth is
    black    the share of it that is nearly black, in hundredths
Every place has to lie inside LIMITS, and near what scripts/one_look.json remembers of it. A new place needs a view here.
Needs what places.py needs, and numpy.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from seen import lab  # noqa: E402
from test import ROOT  # noqa: E402

VIEWS = {
    "long_sand": "beach_ashore_x4y4_t0", "far_sand": "beach_ashore_x26y5_t0", "dunes": "dunes_1_x3y-6_t0", "middle": "middle_x4y-22_t0",
    "river_mouth": "river_ashore_x4y5_t0", "green_pool": "pool_near_x3y-7_t0", "grass_shoulder": "grass_ashore_x5y7_t0",
    "far_shoulder": "grass_ashore_x25y7_t0", "terraces": "grass_ashore_x24y-5_t0", "sounding_caves": "caves_ashore_x5y8_t180", "washing_cove": "cove_ashore_x4y7_t180",
    "hill_path": "hill_ashore_x7y-6_t0", "hill_terraces": "hill_ashore_x7y-22_t0", "hill_town": "hill_ashore_x8y-39_t0",
}
INDOORS = {"burrows"}  # Rooms have a look of their own.
LIMITS = {
    "day": {"light": (27, 67), "colour": (20, 44), "loudest": (0, 68), "black": (0, 10)},
    "night": {"light": (11, 31), "colour": (11, 29), "loudest": (0, 61), "black": (0, 23)},
}
DRIFT = {"light": 3.0, "colour": 3.0, "loudest": 6.0, "black": 4.0}
KEPT = Path(__file__).with_suffix(".json")


def measure(picture: Path) -> dict:
    a = lab(picture)[90:660]  # Below the line at the top and above Nipper's words.
    strong = np.hypot(a[..., 1], a[..., 2])
    land = a[..., 2] >= 0  # Sea and sky are blue.
    return {"light": round(float(np.median(a[..., 0][land])), 1), "colour": round(float(np.median(strong[land])), 1),
            "loudest": round(float(np.percentile(strong[land], 95)), 1), "black": round(float((a[..., 0][land] < 5).mean() * 100), 1)}


def main() -> int:
    out = Path(sys.argv[1]).resolve()
    layouts = (ROOT / "game/world/shore.gd").read_text().split("static var LAYOUTS", 1)[1].split("\n}", 1)[0]
    layouts += "".join(f'\n\t"{p.stem}": [' for p in sorted((ROOT / "game/data/places").glob("*.json")))
    wrong = [f"{place}: has no view in one_look.py" for place in re.findall(r'^\t"(\w+)": \[', layouts, re.M) if place not in VIEWS and place not in INDOORS]
    names = {(place, hour): f"{view}_{hour}" for place, view in VIEWS.items() for hour in LIMITS}
    subprocess.run([sys.executable, ROOT / "scripts/places.py", out, *names.values()], check=True)
    kept = json.loads(KEPT.read_text()) if KEPT.exists() else {}
    found = {}
    print(f"\n{'':<24}" + "".join(f"{what:>18}" for what in DRIFT))
    for (place, hour), name in names.items():
        now = found[f"{place} {hour}"] = measure(out / f"{name}.png")
        was = kept.get(f"{place} {hour}", {})
        print(f"{place + ' ' + hour:<24}" + "".join(f"{now[what]:>10}" + (f"{'(' + str(was[what]) + ')':>8}" if was else " " * 8) for what in DRIFT))
        for what, value in now.items():
            least, most = LIMITS[hour][what]
            if not least <= value <= most:
                wrong.append(f"{place} by {hour}: {what} is {value}, and the island lies between {least} and {most}")
            elif was and abs(value - was[what]) > DRIFT[what] and "--keep" not in sys.argv:
                wrong.append(f"{place} by {hour}: {what} was {was[what]} and is {value}")
    if "--keep" in sys.argv:
        KEPT.write_text(json.dumps(found, indent=1) + "\n")
    print("\n" + ("\n".join(wrong) or "Every place looks like part of one island."))
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
