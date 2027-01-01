"""Turns score.py into what the game plays: audio/music.json, one file for each sampled note, and the whistle's lines.

python3 music.py                 everything
python3 music.py above_the_water only this piece (its lines and its place in the table)
python3 music.py --hear DIR [pieces]  plays each piece the way the game would, into DIR, and prints what can be measured
"""
import json, os, sys
import numpy as np
import kit as k
import voices as v
import recorded as rec
from score import CHORDS, OPEN, PIECES, ROLLS

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "audio")
LEAD = 0.10
NEAR = dict(seconds=2.3, low=1.05, high=0.40, pre=0.02, bright=5200.0, seed=11)
FAR = dict(seconds=4.6, low=1.1, high=0.42, pre=0.05, bright=3600.0, seed=12)
# Samples a minor third apart: no note is ever played more than a semitone from where it was made.
VOICES = {
    "tine": dict(by=v.Tine(), notes=[51, 54, 58, 60, 63, 66, 70, 72, 75, 78, 82, 84, 87], air=-13, to=-19, rate=22050),
    "pot": dict(by=v.Pot(), notes=[36, 39, 42, 46, 48, 51, 54], air=-20, to=-19, rate=22050, mono=True),
    "cup": dict(by=v.Cup(), notes=[63, 66, 70, 72, 75, 78, 82, 84, 87, 90, 92], air=-9, to=-20, rate=32000),
    "far": dict(by=v.Cup(fall=1.3, wood=0.03), notes=[60, 63, 66, 70, 72, 75, 78, 82, 84, 87, 90], air=0, dry=-7, to=-21, rate=22050, space=FAR),
    "glass": dict(by=v.Glass(), notes=[51, 54, 58, 60, 63, 66, 70, 72, 75], air=-7, to=-21, rate=22050),
    "guitar": dict(by=rec.Held(rec.Nylon(soft=1900, bright=6200), 3.2), notes=range(42, 93, 3), air=-14, to=-20, rate=22050),
    "double_bass": dict(by=rec.Held(rec.Font(32, tail=.6), 2.0), notes=range(36, 57, 3), air=-24, to=-20, rate=22050, mono=True),
    "reed": dict(by=rec.Held(rec.Font(21, tail=.5), 3.4, 1.0, .5), notes=range(57, 76, 3), air=-9, to=-22, rate=22050),
    "piano": dict(by=rec.Held(rec.PIANO(soft=1500, bright=4600), 3.8), notes=range(36, 93, 3), air=-12, to=-20, rate=22050),
    "strings": dict(by=rec.Held(rec.Font(49, tail=2.0), 3.4, 1.3, 2.0), notes=range(57, 76, 3), air=-8, to=-22, rate=22050),
    "harp": dict(by=rec.Held(rec.HARP(soft=2200, bright=6500), 2.8), notes=range(45, 93, 3), air=-12, to=-20, rate=22050),
    "pizzicato": dict(by=rec.Held(rec.Font(45, tail=.8), .6), notes=range(36, 57, 3), air=-14, to=-20, rate=22050, mono=True),
    "celesta": dict(by=rec.Held(rec.Font(8, tail=1.5), 1.8), notes=range(72, 97, 3), air=-9, to=-21, rate=32000),
    "horn": dict(by=rec.Held(rec.Font(60, tail=1.2), 3.2, .9, 1.2), notes=range(57, 76, 3), air=-9, to=-22, rate=22050),
}
# Who plays what. A piece names its band in score.py; each part of the score is handed to the player who has that part.
BANDS = {
    "clay": {},
    "strings": {"whistle": "guitar", "tine": "guitar", "cup": "guitar", "far": "guitar", "pot": "double_bass", "glass": "reed"},
    "piano": {"whistle": "piano", "tine": "piano", "cup": "piano", "far": "piano", "pot": "piano", "glass": "strings"},
    "story": {"whistle": "flute", "tine": "harp", "cup": "celesta", "far": "celesta", "pot": "pizzicato", "glass": "horn"},
}
# How loud each layer is against the tune, in decibels.
BALANCE = {"tune": 0, "roll": -3.5, "bass": -6, "answer": -6, "air": -11}
SAY = {"whistle": -9}
whistle = v.Whistle()


def note_file(voice, m):
    return os.path.join(OUT, "music", "notes", "%s_%d.wav" % (voice, m))


def make_note(voice, m):
    s = VOICES[voice]
    x = s["by"].note(m, 0.6)
    tail = 3.2 if voice == "far" else 0.8 if voice == "glass" else 1.4
    y = np.zeros((k.secs(LEAD + tail) + len(x), 2))
    k.put(y, x, LEAD, k.db(s.get("dry", 0)))
    y += k.pad(k.reverb(k.pad(x, 0, LEAD), k.space(**s.get("space", NEAR))), len(y)) * k.db(s["air"])
    e = np.abs(y).max(1); last = np.nonzero(e > e.max() * k.db(-52))[0][-1]
    y = k.fade(y[:last + 1], 0.0, 0.35)
    # High notes sound louder than low ones of the same measure, so they are set a little lower.
    y *= k.db(s["to"] - max(0, m - 72) * 0.08 - k.loudest(y))
    if voice in ("guitar", "piano", "harp"):  # Some fingers and hammers struck harder than others.
        want = k.loudest(y)
        for _ in range(4): y = k.limit(y * k.db(want - k.loudest(y)), s["to"] + 8, look=0.003, release=0.08)
    k.save(note_file(voice, m), k.mono(y) if s.get("mono") else y, s["rate"])


def tune(text):
    """[(beat, how long, midi)] for each note, given how many beats a bar has."""
    out, at = [], 0.0
    for bar in text.split("|"):
        for word in bar.split():
            n, d = word.rsplit(":", 1)
            if n != "-":
                out.append((at, float(d), k.note(n)))
            at += float(d)
    return out, at


def shaped(notes, bar, base=0.62):
    """Phrases swell towards their highest note and settle at the end, as anybody would hum them."""
    if not notes:
        return []
    lo, hi = min(n[2] for n in notes), max(n[2] for n in notes)
    out = []
    for i, (at, d, m) in enumerate(notes):
        strong = 0.05 if at % bar == 0 else 0.0
        last = i + 1 == len(notes) or notes[i + 1][0] > at + d
        out.append((at, d, m, base + 0.24 * (m - lo) / max(5, hi - lo) + strong - (0.08 if last else 0)))
    return out


def write_line(name, notes, beat, who="whistle"):
    timed = [(at * beat, d * beat * (0.97 if d >= 2 else 1.0), m, loud) for at, d, m, loud in notes]
    x, t0 = rec.flute(timed) if who == "flute" else whistle.line(timed, seed=len(name) + int(notes[0][2]))
    first = notes[0][0] * beat
    y = np.zeros((k.secs(LEAD + 2.6) + len(x), 2))
    k.put(y, x, LEAD + t0 - first)
    y += k.pad(k.reverb(y[:k.secs(LEAD) + len(x)], k.space(**NEAR)), len(y)) * k.db(SAY["whistle"])
    y = k.fade(y, 0.0, 0.8) * k.db(-20.0 - k.lufs(y))
    if k.true_peak(y) > -5: y = k.limit(y, -5)
    k.save(os.path.join(OUT, "music", "lines", name + ".ogg"), y, 32000, 0.1)


def takes(name, p, part, s, r, lines):
    """Every layer of one part, each in several takes: lists of [beat, voice, midi, loud, chance]."""
    bar, beat, band = p["bar"], 60 / p["bpm"], BANDS[p.get("band", "clay")]
    chords = [[k.note(n) for n in CHORDS[c].split()] for c in s["chords"].split()]
    thin, still = s.get("thin"), s.get("still")
    out = {}
    tunes, held = [], []
    for i, text in enumerate(s.get("tune", [])):
        voice, body = text.split(">")
        notes, length = tune(body)
        assert length == bar * len(chords), "%s %s tune %d lasts %s beats, not %s" % (name, part, i, length, bar * len(chords))
        notes = shaped(notes, bar)
        held.append({int(n[0] // bar) for n in notes})
        voice = band.get(voice, voice)
        if voice in ("whistle", "flute"):
            line = "%s_%s%d" % (name, part, i + 1)
            if lines: write_line(line, notes, beat, voice)
            tunes.append([[notes[0][0], "@" + line, 0, 1.0]])
        else:
            tunes.append([[at, voice, m, loud] for at, d, m, loud in notes])
    if tunes: out["tune"] = tunes
    if s.get("answer"):
        out["answer"] = []
        for text in s["answer"]:
            notes, length = tune(text)
            assert length == bar * len(chords), "%s %s answer lasts %s beats, not %s" % (name, part, length, bar * len(chords))
            out["answer"].append([[at, "cup", m, 0.62 - 0.10 * (m > 86), 0.9] for at, d, m in notes])
    rolls = OPEN[bar] if thin else ROLLS[bar]
    out["roll"] = []
    for t in range(3):
        ev, last = [], -1
        for i, (low, *c) in enumerate(chords):
            if still:
                if (i + t) % 2 == 0: ev.append([i * bar + float(r.choice([0, 1.0, bar / 2])), "tine", c[int(r.integers(0, 3))], 0.42, 0.8])
                continue
            deep = low + 12 if low + 12 < c[0] + 3 else low + 12
            ev.append([i * bar, "tine", deep, 0.62 if i % 2 == 0 else 0.55])
            j = int(r.choice([x for x in range(len(rolls)) if x != last])); last = j
            for at, q, loud in rolls[j]:
                m = c[q]
                if m == deep: m = c[(q + 1) % 4]
                ev.append([i * bar + at, "tine", m, loud, 0.92 if at == int(at) else 0.8])
        out["roll"].append(ev)
    out["bass"] = []
    for t in range(2):
        ev = []
        for i, (low, *c) in enumerate(chords):
            if still: 
                if i % 4 == 2 * t: ev.append([i * bar, "pot", low, 0.45, 0.8])
                continue
            if thin and (i + t) % 2: continue
            ev.append([i * bar, "pot", low, 0.62])
            if bar == 6: ev.append([i * bar + 3, "pot", low + 7 if low < 46 else low - 5, 0.42, 0.9])
            elif not thin and (i + t) % 3 == 2: ev.append([i * bar + bar - 1, "pot", low + 7 if low < 46 else low - 5, 0.4, 0.8])
        out["bass"].append(ev)
    if s.get("air"):
        every = 1 if bar * beat > 2.55 else 2
        out["air"] = []
        for t in range(2):
            ev = []
            for i in range(0, len(chords), every):
                here = chords[i][1:]; then = chords[min(i + every - 1, len(chords) - 1)]
                clash = lambda m: any((m - x) % 12 in (1, 11) for x in then)
                good = [m + o for m in here for o in (0, 12) if 57 <= m + o <= 74 and not clash(m)] or [m for m in here if 57 <= m <= 74]
                good = sorted(set(good))
                pick = good[t % 2::2][:3] if len(good) > 3 else good
                pick = [m for n, m in enumerate(pick) if n == 0 or m - pick[n - 1] > 2]
                for m in pick: ev.append([i * bar, "glass", m, 0.55, 0.9])
            out["air"].append(ev)
    for layer, ts in out.items():
        for e in (e for t in ts for e in t): e[1] = band.get(e[1], e[1])
    return out


CHANCE = {"tune": 0.92, "answer": 0.75, "bass": 0.9, "air": 0.85}


def write_piece(name, lines=True):
    p = PIECES[name]; r = np.random.default_rng(sum(map(ord, name)))
    parts = {}
    for part, s in p.items():
        if isinstance(s, dict):
            layers = takes(name, p, part, s, r, lines)
            chance = {l: c for l, c in CHANCE.items() if l in layers}
            if s.get("still"): chance["roll"] = 0.7
            parts[part] = {"bars": len(s["chords"].split()), "layers": layers, "chance": chance}
    piece = {"beat": round(60 / p["bpm"], 5), "bar": p["bar"], "where": p["where"], "light": p["light"], "walking": p.get("walking", False if "sea" in p["where"] else None), "keys": p["keys"], "sway": p.get("sway", 0), "form": p["form"], "parts": parts}
    for flag in ("calm", "rain"):
        if p.get(flag): piece[flag] = True
    if p.get("name"): piece["name"] = p["name"]
    balance(piece, p["loud"])
    for part in parts.values():
        for take in (t for l in part["layers"].values() for t in l):
            take.sort(key=lambda e: e[0])
            for e in take:
                e[0] = round(e[0], 3); e[3] = round(e[3], 3); e[2] = int(e[2])
    return piece


def balance(piece, loud):
    """Set each layer against the tune, and the whole at its loudness, by measuring rather than guessing."""
    beat = piece["beat"]; stems = {}
    for part in piece["parts"].values():
        n = k.secs(part["bars"] * piece["bar"] * beat + 3)
        for layer, ts in part["layers"].items():
            for t in ts[:2]:
                y = np.zeros((n, 2)); play(y, t, 0, beat); stems.setdefault(layer, []).append(y)
    power = {l: k.lufs(np.concatenate(ys)) for l, ys in stems.items()}
    top = power.get("tune", power["roll"] - BALANCE["roll"])
    gain = {l: float(k.db(BALANCE[l] - (p - top))) for l, p in power.items()}
    for part in piece["parts"].values():
        for layer, ts in part["layers"].items():
            for t in ts:
                for e in t: e[3] = e[3] * gain[layer]
    x = perform(piece, 1)[0]
    more = float(k.db(loud - k.lufs(x)))
    for part in piece["parts"].values():
        for ts in part["layers"].values():
            for t in ts:
                for e in t: e[3] = e[3] * more


_files = {}


def sound_of(voice, m):
    """The file and speed the game would use."""
    if voice[0] == "@":
        if voice not in _files: _files[voice] = k.stereo(k.load(os.path.join(OUT, "music", "lines", voice[1:] + ".ogg")))
        return _files[voice]
    near = min(VOICES[voice]["notes"], key=lambda q: abs(q - m)); key = (voice, m)
    if key not in _files:
        x = k.stereo(k.load(note_file(voice, near)))
        if near != m:
            from scipy import signal
            r = 2 ** ((near - m) / 12); x = signal.resample(x, int(len(x) * r))
        _files[key] = x
    return _files[key]


def play(y, take, start, beat, key=0, r=None):
    for e in take:
        if r is not None and len(e) > 4 and r.random() > e[4]: continue
        m = e[2] + key; x = sound_of(e[1], m)
        lead = LEAD if e[1][0] == "@" else LEAD * 2 ** ((min(VOICES[e[1]]["notes"], key=lambda q: abs(q - m)) - m) / 12)
        at = start + e[0] * beat - lead; loud = e[3]
        if r is not None and e[1][0] != "@": at += r.uniform(-.012, .012); loud *= float(k.db(r.uniform(-1.5, 1.5)))
        k.put(y, x, at, loud)


def perform(piece, seed):
    """One performance, chosen the way audio/music.gd chooses. Returns the sound and what was played."""
    r = np.random.default_rng(seed); beat = piece["beat"] * (1 + r.uniform(-1, 1) * piece["sway"]); key = int(r.choice(piece["keys"]))
    steps = [str(r.choice(s)) for s in piece["form"]]; steps = [s for s in steps if s]
    y = np.zeros((k.secs(sum(piece["parts"][s]["bars"] for s in steps) * piece["bar"] * beat + 9), 2)); at = 0.5; told = []; last = {}
    for s in steps:
        part = piece["parts"][s]
        for layer, ts in part["layers"].items():
            if r.random() > part["chance"].get(layer, 1): continue
            pool = [i for i in range(len(ts)) if i != last.get((s, layer))] or [0]
            i = int(r.choice(pool)); last[(s, layer)] = i
            play(y, ts[i], at, beat, key, r); told.append((round(at, 1), s, layer, i))
        at += part["bars"] * piece["bar"] * beat
    e = np.nonzero(np.abs(y).max(1) > 1e-4)[0][-1]
    return y[:e + 1], told


def main():
    args = sys.argv[1:]
    table = os.path.join(OUT, "music.json")
    if args and args[0] == "--hear":
        data = json.load(open(table)); os.makedirs(args[1], exist_ok=True)
        for name in args[2:] or data["pieces"]:
            for seed in (1, 2):
                x, told = perform(data["pieces"][name], seed); q = k.measure(x)
                k.save(os.path.join(args[1], "%s_%d.wav" % (name, seed)), x)
                print("%-18s %d %5.0fs lufs %6.1f loudest %6.1f peak %5.1f centre %4d phone %5.1f mono loss %4.1f click %4.1f" % (name, seed, q["seconds"], q["lufs"], q["loudest"], q["peak"], q["centre_hz"], q["phone"], q["mono_loss_db"], q["click_score"]), flush=True)
        return
    if not args or "--notes" in args:
        for voice, s in VOICES.items():
            for m in s["notes"]:
                if "--new" not in args or not os.path.exists(note_file(voice, m)): make_note(voice, m)
        args = [a for a in args if a[0] != "-"]
        print("notes made", flush=True)
    data = json.load(open(table)) if os.path.exists(table) else {"voices": {}, "pieces": {}}
    data["voices"] = {n: {"notes": list(s["notes"]), "lead": LEAD, "db": 0} for n, s in VOICES.items()}
    for name in args or PIECES:
        data["pieces"][name] = write_piece(name); print(name, flush=True)
    data["pieces"] = {n: p for n, p in data["pieces"].items() if n in PIECES}
    json.dump(data, open(table, "w"), separators=(",", ":"))


if __name__ == "__main__":
    main()
