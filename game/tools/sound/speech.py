"""The small voices of everybody who can be talked to: audio/voices.json and audio/small/voice_NAME_1.wav and so on.

python3 speech.py               everybody
python3 speech.py olive sid     only those
python3 speech.py --sheet FILE  all of them one after another, to listen to

Nobody says words. Each has a murmur of two to four syllables, about half a second, made with the voice in nature_life.py;
no recordings. Every one comes in five ways: plain (three takes), ask (two), glad, low and cross. Sound.voice() chooses.
They are heard hundreds of times, so they are soft, short, without hard edges, and nothing in them is shrill.
"""
import json, os, sys, zlib
import numpy as np
import kit
from kit import SR, secs, db, hz, note, filt, noise
from nature_life import Air, sing, mouth, puff, bubble, finish

HERE = os.path.dirname(os.path.abspath(__file__))
AUDIO = os.path.normpath(os.path.join(HERE, "..", "..", "audio"))
RATE = 22050  # Nothing in a voice here is higher than this can hold, and the files are half the size.
WAYS = {"": 3, "ask": 2, "glad": 1, "low": 1, "cross": 1}
MOODS = {  # pitch, how long each syllable, the gap, how far the tune moves, roughness and breath added, loudness
    "": (1.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0),
    "ask": (1.03, 1.0, 1.0, 1.1, 0.0, 0.0, 0.0),
    "glad": (1.12, 0.88, 0.8, 1.5, 0.0, 0.0, 0.5),
    "low": (0.88, 1.35, 1.4, 0.6, 0.0, 0.10, -2.5),
    "cross": (0.95, 0.82, 0.8, 0.8, 0.22, 0.04, 0.5),
}
OO, OH, AH, EH, EE, MM = (330, 800), (460, 900), (720, 1180), (540, 1650), (330, 2050), (260, 950)  # Two peaks of the throat.


def who(pitch, vowels, size=1.0, long=0.13, gap=0.03, beats=(3, 2, 4), swing=0.12, rough=0.0, flutter=45, breath=0.07, tilt=0.9, soft=0.35, extra=None):
    """pitch: a note's name. vowels: taken in turn. size: a small throat has higher peaks. swing: how far the tune goes up and down.
    soft: how slowly each syllable opens. extra: something of their own, given (r, way, take, seconds) and giving [(when, sound)]."""
    return dict(f=float(hz(note(pitch))), vowels=vowels, size=size, long=long, gap=gap, beats=beats, swing=swing, rough=rough, flutter=flutter, breath=breath, tilt=tilt, soft=soft, extra=extra)


def tap(f, loud=0.25, at="after"):
    """A click of claw or beak beside the voice."""
    def add(r, way, take, end):
        n = secs(.05); t = np.arange(n) / SR
        x = loud * np.sin(2 * np.pi * f * t) * np.exp(-t / .009) * (1 - np.exp(-t / .001))
        return [(end + .05, x)] + ([(end + .14, x * .6)] if take % 2 or way == "glad" else []) if at == "after" else [(0, x)]
    return add


def sigh(lo, hi, loud=0.5, d=0.32):
    """A breath out afterwards."""
    return lambda r, way, take, end: [(end + .02, loud * puff(r, d, [(0, 0), (d * .3, 1), (d, 0)], lo, hi))] if way in ("", "low") and take != 1 else []


def pop(f, loud=0.45):
    """A bubble, for somebody who is sitting in water."""
    return lambda r, way, take, end: [(end + .03, loud * bubble(r, f * r.uniform(.9, 1.15), .09, .5))]


EVERYBODY = {
    # People hum, with their lips nearly shut.
    "bartle": who("C3", [MM, OH, MM], .95, .19, .05, (2, 3, 3), .08, breath=.10),
    "nell": who("A3", [MM, AH, EH], 1.1, .12, .02, (4, 3, 4), .16),
    "ines": who("E4", [OO, MM, EH], 1.12, .10, .03, (3, 2, 3), .10, breath=.32, tilt=1.2),
    "olive": who("G3", [MM, OH, AH], 1.08, .15, .03, (3, 2, 3), .13),
    "baker": who("D4", [AH, OH, MM], 1.1, .11, .02, (4, 3, 4), .18),
    "choir_low": who("G2", [OH, OO, MM], .9, .22, .04, (2, 3, 2), .06, tilt=.7),
    "choir_high": who("C5", [OO, EH, OO], 1.2, .17, .03, (3, 2, 3), .15, tilt=1.2, breath=.05),
    "mapmaker": who("E3", [EH, MM, AH], 1.0, .09, .05, (3, 4, 2), .14),
    "postie": who("C4", [EH, AH, EH], 1.1, .08, .02, (4, 3, 4), .17, breath=.18),
    "gardener": who("D3", [MM, OH, MM], 1.05, .17, .04, (2, 3, 3), .11, rough=.14, flutter=28, breath=.12),
    "holiday": who("A2", [MM, AH, MM], .95, .21, .06, (2, 2, 3), .10, breath=.14, extra=sigh(300, 1500, .3)),
    "boat_child": who("G4", [EH, AH, EE], 1.28, .09, .02, (3, 4, 2), .22),
    "p": who("A3", [OO, MM, OH], 1.05, .16, .07, (2, 3, 2), .09, breath=.20),
    "tam": who("C4", [EH, OH, AH], 1.06, .08, .04, (4, 3, 5), .12, breath=.16),
    # Up on the hill.
    "keyholder": who("F3", [MM, EH, MM], 1.02, .10, .06, (2, 3, 2), .09, breath=.16, rough=.10, flutter=30),
    "roofer": who("B2", [AH, OH, AH], .97, .11, .03, (4, 3, 3), .15, rough=.20, flutter=26, breath=.10),
    "pianist": who("B3", [OO, AH, EH], 1.08, .15, .04, (3, 4, 3), .20, breath=.08, tilt=1.1),
    # The four small crabs: the same small pip, told apart by height and hurry.
    "pim": who("G5", [EH, EH, EE], 1.5, .06, .035, (3, 2, 3), .08, tilt=1.3, soft=.25, extra=tap(1500, .12)),
    "bo": who("E5", [AH, EE, AH], 1.45, .08, .02, (3, 4, 2), .30, tilt=1.3),
    "dilly": who("D5", [OO, EH, OO], 1.4, .14, .06, (2, 3, 2), .14, tilt=1.5, breath=.10),
    "tuck": who("C5", [OO, MM], 1.35, .09, .07, (1, 2, 1), .10, tilt=1.6, breath=.22),
    # The neighbours.
    "button": who("A4", [EE, EH, AH], 1.4, .075, .025, (4, 3, 5), .24, rough=.10, flutter=60, breath=.10),
    "walter": who("A2", [OH, AH, OO], .95, .17, .05, (3, 2, 3), .10, rough=.30, flutter=26, breath=.14, extra=pop(420)),
    "pearl": who("E4", [AH, OO, AH], 1.05, .16, .02, (2, 3, 2), .12, breath=.04, tilt=.8, extra=tap(1175, .10)),
    "monty": who("G3", [AH, OH, EE], 1.12, .13, .02, (4, 3, 4), .30, rough=.18, flutter=34, breath=.08),
    "sid": who("D4", [AH, EH, AH], 1.2, .12, .03, (2, 3, 2), .20, rough=.38, flutter=58, breath=.16, tilt=.8),
    "doris": who("C3", [OH, OO, OH], .95, .13, .04, (3, 2, 3), .13, rough=.35, flutter=24, breath=.25),
    "marram": who("F4", [EH, OH, AH], 1.2, .09, .02, (4, 3, 4), .16, breath=.16),
    "nettle": who("A4", [EE, AH, EH], 1.3, .08, .02, (3, 4, 3), .26, rough=.08, flutter=36, breath=.10),
    "norris": who("G4", [EH, OH, EH], 1.15, .13, .03, (3, 2, 3), .15, rough=.28, flutter=38, breath=.10, extra=sigh(500, 1900, .22, .24)),
    "ingrid": who("A4", [AH, EH, AH], 1.15, .10, .015, (3, 4, 3), .26, rough=.24, flutter=48, breath=.08),
    "agnes": who("E2", [OO, OH], .85, .24, .06, (2, 1, 2), .05, rough=.16, flutter=17, breath=.35, tilt=.6, extra=sigh(250, 1200, .34, .32)),
}


def tune(way, n, take, r):
    """How high each syllable is: 0 is their own middle, 1 the furthest they go."""
    t = [r.uniform(-.35, .5) for _ in range(n)]
    if way == "ask":
        t = [-.2 - .1 * i for i in range(n - 1)] + [1.0]
    elif way == "glad":
        t = [(.9 if i % 2 else .1) + .15 * i for i in range(n)]
    elif way == "low":
        t = [.3 - .8 * i for i in range(n)]
    elif way == "cross":
        t = [.5] + [-.3 - .2 * i for i in range(n - 1)]
    elif n > 1:
        t[-1] = -.7
    return t


def murmur(name, way, take):
    v = EVERYBODY[name]
    r = np.random.default_rng(zlib.crc32(("%s %s %d" % (name, way, take)).encode()))
    pitch, long, gap, move, rough, breath, _ = MOODS[way]
    n = {"": v["beats"][take], "ask": 2 + take, "glad": max(3, v["beats"][0]), "low": 2, "cross": 2}[way]
    out, at = [], 0.0
    heights = tune(way, n, take, r)
    for i in range(n):
        last = i == n - 1
        d = v["long"] * long * r.uniform(.88, 1.12) * (1.35 if last else 1.0)
        f = v["f"] * pitch * 2 ** (heights[i] * v["swing"] * move)
        end = f * (1.16 if way == "ask" and last else .90 if last else .97)
        a, b = v["vowels"][(i + take) % len(v["vowels"])]
        s = v["size"]
        low = max(a * s, f * .95)  # A high voice is heard by its own note, so its throat may not sit under it.
        throat = mouth((low, 0, 170 * s), (max(b * s, low * 1.6), -9, 330 * s), (2700 * s, -24, 600), floor=.012)
        loud = (1.0 if i == (0 if way == "cross" else n - 1 if way == "ask" else min(1, n - 1)) else .78)
        x = sing(r, [(0, f * .94), (d * .35, f), (d, end)], [(0, 0), (d * v["soft"], loud), (d * .62, loud * .8), (d, 0)],
                 throat, rough=min(.6, v["rough"] + rough), rough_hz=v["flutter"], breath=v["breath"] + breath, jitter=14, tilt=v["tilt"])
        out.append((at, x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * .12 * loud))
        at += d + v["gap"] * gap * r.uniform(.7, 1.4)
    if v["extra"]:
        out += [(max(0, t), x) for t, x in v["extra"](r, way, take, at)]
    return out


def made(name, way, take):
    parts = murmur(name, way, take)
    a = Air(max(t + len(x) / SR for t, x in parts) + .5, "bowl", -20)
    for t, x in parts:
        a.add(np.asarray(x, float), t + .01, 0.0, 6)
    loud = LOUD + MOODS[way][6]
    y = kit.mono(finish(a.out(), loud))
    return y * db(min(loud - kit.loudest(y), -8 - kit.true_peak(y)))


LOUD = -31


def main(names):
    path = os.path.join(AUDIO, "voices.json")
    table = json.load(open(path)) if os.path.exists(path) else {}
    line = {"db": 0, "gap": 0.35, "spread": 0.025, "loop": False, "at": {}, "as": "", "pitch": 1.0, "from": []}
    for name in names or EVERYBODY:
        for way, takes in WAYS.items():
            what = "voice_" + name + ("_" + way if way else "")
            for k in range(takes):
                y = made(name, way, k)
                kit.save(os.path.join(AUDIO, "small", "%s_%d.wav" % (what, k + 1)), kit.fade(y, .003, .02), RATE)
                m = kit.measure(y)
                print("%-24s %d %5.2fs loud %6.1f peak %6.1f centre %5d phone %5.1f harsh %6.1f click %4.1f" % (what, k + 1, len(y) / SR, m["loudest"], m["peak"], m["centre_hz"], m["phone"], m["bands"]["3000-6000"], m["click_score"]))
            table[what] = {"files": takes} | line
    for way, pitch in (("", 1.0), ("_ask", 1.12), ("_glad", 1.12), ("_low", .89), ("_cross", .94)):  # Nipper has always had his own.
        table["voice_nipper" + way] = {"files": 0} | line | {"as": "chirp", "pitch": pitch}
    with open(path, "w") as f:
        f.write("{\n" + ",\n".join('"%s": %s' % (n, json.dumps(table[n])) for n in sorted(table)) + "\n}\n")


def sheet(path, names=None):
    gap = np.zeros(secs(.35)); out = [gap]
    for name in names or EVERYBODY:
        for way, k in (("", 0), ("ask", 0), ("glad", 0), ("low", 0)):
            out += [made(name, way, k), gap]
        out += [gap, gap]
    kit.save(path, np.concatenate(out))


if __name__ == "__main__":
    if sys.argv[1:2] == ["--sheet"]:
        sheet(sys.argv[2], sys.argv[3:])
    else:
        main(sys.argv[1:])
