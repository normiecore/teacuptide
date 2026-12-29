"""The river the kayak goes down: from its landing high in the valley, round bend after bend, to the lip of the fall over the Green Pool.

Everything is in the frame of River Mouth, in metres: across, along (inland is negative), and the height of the water.
make_island.py lays it into the land and writes it to game/data/river.json, and the game draws and rides exactly that.
"""
import json

import numpy as np

LIP = (0.0, -22.7, 5.42)  # Shore.FALL: where it goes over into the Green Pool.
TOP = (0.0, -95.0, 35.2)  # The still pool beside the landing.
LANDING = (-5.7, -98.4)
BENDS = 2.5  # Whole swings from one side to the other and back.
GAP = 0.5  # Metres between the points that are kept.
# How the water falls, [part of the way, height]: still pools with rapids between them, and one long slide a good half way down.
FALLS = [[0.000, 35.2], [0.051, 35.15], [0.087, 33], [0.105, 32.9], [0.123, 31.4], [0.195, 31.25], [0.238, 29.4], [0.310, 29.2], [0.350, 26.4], [0.426, 26.2],
    [0.469, 23.4], [0.505, 23.2], [0.527, 22.2], [0.570, 22.05], [0.697, 13.2], [0.758, 13], [0.801, 10.9], [0.881, 10.7], [0.924, 8.5], [0.968, 8.2], [1.000, 5.42]]
WIDE = [[0.000, 3.6], [0.051, 3.4], [0.094, 2.3], [0.159, 3.1], [0.217, 2.2], [0.282, 3.3], [0.332, 2.2], [0.390, 3.1], [0.448, 2.2], [0.491, 2.8], [0.520, 2.3],
    [0.556, 3], [0.592, 2.4], [0.686, 2.5], [0.729, 3.4], [0.780, 2.2], [0.845, 3.1], [0.903, 2.2], [0.946, 2.4], [0.982, 1.6], [1.000, 1.35]]


def _line(turn, long, lean):
    """A meander: the heading swings from side to side, and the bank it swings from follows by itself."""
    n = 3000
    s = (np.arange(n) + 0.5) / n
    ends = np.clip(s / 0.07, 0, 1) * np.clip((1 - s) / 0.07, 0, 1)
    head = -turn * np.cos(2 * np.pi * BENDS * s) * ends + lean
    x, z = np.cumsum(np.sin(head)) * long / n, np.cumsum(np.cos(head)) * long / n
    return x, z


def course(turn=1.62):
    """[across, along, height of the water, half its width] every GAP metres."""
    dx, dz = LIP[0] - TOP[0], LIP[1] - TOP[1]
    long, lean = 130.0, 0.0
    for _ in range(60):  # As long and as slanted as it must be to end at the lip.
        x, z = _line(turn, long, lean)
        long *= dz / z[-1]
        lean += 0.5 * (dx - x[-1]) / dz
    x, z = np.r_[0, x] + TOP[0], np.r_[0, z] + TOP[1]
    s = np.linspace(0, 1, len(x))
    t = np.linspace(0, 1, int(long / GAP) + 1)
    soft = lambda table: np.convolve(np.pad(np.interp(t, *np.array(table).T), 4, mode="edge"), np.hanning(11)[1:-1] / np.hanning(11).sum(), "valid")
    y = np.minimum.accumulate(soft(FALLS))
    return np.c_[np.interp(t, s, x), np.interp(t, s, z), y, soft(WIDE)]


def keep(where):
    line = course()
    with open(where, "w") as f:
        json.dump({"_": "Made by tools/river.py through tools/make_island.py. [across, along, height of the water, half its width], every %.1f m, in the frame of River Mouth." % GAP,
            "gap": GAP, "landing": list(LANDING), "line": [[round(float(v), 2) for v in p] for p in line]}, f, separators=(",", ":"))
        f.write("\n")
