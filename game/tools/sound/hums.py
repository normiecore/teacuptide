"""The animals humming the tune of a home: audio/hums.json and audio/small/hum_KIND_NOTE.wav.

python3 hums.py               all of them
python3 hums.py soft reed     only those
python3 hums.py --tune FILE "4 - 7 5 4 - 2 -" soft reed    a tune sung by those, one after the other, to listen to

A tune is hummed note by note (play/home_tune.gd). Every kind of throat has four notes: C and the A above it, each short and
long. Nothing is stretched further than five semitones, so a small throat stays small. Lips are shut, every note opens
slowly and slides up into place a little, as anybody's does who hums to themselves. They come back for months, so they are
softer than a voice that talks, and nothing in them is shrill. No recordings.
"""
import json, os, sys, zlib
import numpy as np
import kit
from kit import SR, secs, db, hz, note
from nature_life import Air, sing, mouth, finish
from speech import AUDIO, RATE

LOUD = -33
SHORT, LONG = 0.50, 1.25  # Seconds. The next note begins after about 0.42, so they lean on each other.
NOTES = {"c": 0, "a": 9}

# The C each sings from, two peaks of the throat, how wide its middle is, breath, roughness and its speed, how it trembles, how fast the higher tones fall.
KINDS = {
    "low": dict(c="C3", throat=((300, 0, 150), (760, -9, 260)), breath=.12, rough=.06, flutter=23, tremble=.004, tilt=.75),
    "soft": dict(c="C4", throat=((330, 0, 190), (1050, -13, 330)), breath=.16, rough=0, flutter=40, tremble=.005, tilt=1.1),
    "round": dict(c="C4", throat=((420, 0, 210), (820, -5, 260)), breath=.05, rough=.16, flutter=31, tremble=.003, tilt=1.0),
    "reed": dict(c="C4", throat=((620, -3, 260), (1350, 0, 380)), breath=.10, rough=.12, flutter=44, tremble=.007, tilt=1.15),
    "pipe": dict(c="C5", throat=((640, 0, 330), (1500, -12, 500)), breath=.09, rough=0, flutter=50, tremble=.006, tilt=1.4),
    "small": dict(c="C5", throat=((760, 0, 300), (1900, -9, 520)), breath=.14, rough=.05, flutter=52, tremble=.004, tilt=1.25),
}


def one(kind, which, long):
    v = KINDS[kind]
    r = np.random.default_rng(zlib.crc32(("%s %s %d" % (kind, which, long)).encode()))
    f = float(hz(note(v["c"]) + NOTES[which]))
    d = LONG if long else SHORT
    peaks = [(max(p, f * .98) if i == 0 else max(p, f * 1.8), g, w) for i, (p, g, w) in enumerate(v["throat"])]
    pitch = [(0, f * .965), (.07, f * 1.001)]
    for i, t in enumerate(np.arange(.14, d, .09)):  # It trembles only once a note has been held.
        pitch.append((t, f * (1 + v["tremble"] * (1 if i % 2 else -1) * min(1, max(0, t - .25) / .4))))
    pitch.append((d + .01, f * .992))
    loud = [(0, 0), (.075, .85), (.16, 1), (d * .6, .78), (d * .85, .34), (d, 0)]
    x = sing(r, pitch, loud, mouth(*peaks, floor=.006), rough=v["rough"], rough_hz=v["flutter"], breath=v["breath"], air=.35, jitter=5, tilt=v["tilt"])
    a = Air(d + .45, "bowl", -17)
    a.add(np.asarray(x, float), .01, 0.0, 6)
    y = kit.mono(finish(a.out(), LOUD))
    return kit.fade(y * db(min(LOUD - kit.loudest(y), -10 - kit.true_peak(y))), .004, .05)


def main(kinds):
    path = os.path.join(AUDIO, "hums.json")
    table = json.load(open(path)) if os.path.exists(path) else {}
    for kind in kinds or KINDS:
        for which in NOTES:
            for long in (False, True):
                what = "hum_%s_%s%s" % (kind, which, "_long" if long else "")
                y = one(kind, which, long)
                kit.save(os.path.join(AUDIO, "small", what + "_1.wav"), y, RATE)
                m = kit.measure(y)
                print("%-20s %5.2fs loud %6.1f peak %6.1f centre %5d phone %5.1f harsh %6.1f click %4.1f" % (what, len(y) / SR, m["loudest"], m["peak"], m["centre_hz"], m["phone"], m["bands"]["3000-6000"], m["click_score"]))
                table[what] = {"files": 1, "db": 0, "gap": 0.0, "spread": 0.003, "loop": False, "at": {}, "as": "", "pitch": 1.0, "from": [], "note": "%s at pitch 1" % (v_name(kind, which))}
    with open(path, "w") as f:
        f.write("{\n" + ",\n".join('"%s": %s' % (n, json.dumps(table[n])) for n in sorted(table)) + "\n}\n")


def v_name(kind, which):
    n = note(KINDS[kind]["c"]) + NOTES[which]
    return "%s%d (%.2f Hz)" % ({0: "C", 9: "A"}[n % 12], n // 12 - 1, float(hz(n)))


def tune(path, notes, kinds):
    """The same sums as in play/home_tune.gd, for hearing a kind without the game."""
    from scipy.signal import resample
    scale, beat = [0, 2, 4, 7, 9, 12, 14, 16], .42
    steps = [None if w == "-" else int(w) for w in notes.split()]
    out = np.zeros(secs((len(steps) * beat + 1.6) * len(kinds)))
    for k, kind in enumerate(kinds):
        for i, s in enumerate(steps):
            if s is None:
                continue
            n = scale[s]
            which = "a" if n > 4 else "c"
            x = one(kind, which, i + 1 < len(steps) and steps[i + 1] is None or i + 1 == len(steps))
            x = resample(x, int(len(x) / 2 ** ((n - NOTES[which]) / 12)))
            kit.put(out, x, k * (len(steps) * beat + 1.6) + i * beat)
    kit.save(path, out)


if __name__ == "__main__":
    if sys.argv[1:2] == ["--tune"]:
        tune(sys.argv[2], sys.argv[3], sys.argv[4:] or list(KINDS))
    else:
        main(sys.argv[1:])
