"""The music of the scenes that take the view (play/scene_view.gd), written out, and turned into audio/scene_music.json.

python3 scenes.py                  the table
python3 scenes.py --hear DIR [id]  plays each as the game would, shot by shot, into DIR, and prints what can be measured
AUDIO=FOLDER                       takes the notes from there, and not from game/audio

A piece has one section for each shot and goes on to the next when the shot does, because shots with words last as long as
their words. A section is a list of lines: (voice, when it starts in seconds, seconds a beat, how loud, notes). Notes are as
in score.py, and "C4+E4:2" is two at once. KEEP is a soft chord that comes again every four seconds if a shot runs on.

Everything is made of the tune of the shell chime, C E G C' A G. One high note is a small claw that waves, and the same note
lower is whoever waves back. Only instruments that are in music.py already.
"""
import json, os, sys
import numpy as np
import kit as k
import music
from score import CHORDS, ROLLS

if os.environ.get("AUDIO"): music.OUT = os.environ["AUDIO"]
PAD = .34; KEEP_EVERY = 4.0; MELT = .9


def roll(voice, at, beat, loud, chords, bar=3, seed=0, bass="double_bass"):
    """A rolled chord a bar, as the rest of the music has it."""
    out = []
    for i, name in enumerate(chords.split()):
        low, *c = [k.note(n) for n in CHORDS[name].split()]
        start = at + i * bar * beat
        out.append([start, bass, low, loud * .95])
        for b, n, v in ROLLS[bar][(i + seed) % len(ROLLS[bar])]: out.append([start + b * beat, voice, c[n], loud * v * 1.25])
    return out


def chord(at, names, voice="strings", loud=PAD):
    return (voice, at, 1, loud, names + ":4")


B = 60 / 78
SCENES = {
    # The theme, whole. In the story it isn't heard whole before the teacup.
    "theme": dict(loud=-21, name="The wave", shots=[4 * 3 * B, 8 * 3 * B, 8 * 3 * B, 8 * 3 * B, 8.0], parts=[
        [("cup", .3, B, .55, "G6:3|-:3|G6:3|-:3"), ("piano", .3, B, .6, "-:3|G4:3|-:3|G4:3"), chord(.2, "C4+G4"), chord(.2 + 6 * B, "C4+E4"), ("piano", .3, B, .4, "-:3|C3:3|-:3|C3:3")],
        [("piano", 0, B, .74, "C5:1 E5:1 G5:1|C6:2 A5:1|G5:3|-:3|D5:1 E5:1 G5:1|A5:2 G5:1|E5:3|D5:3"), ("cup", 0, B, .34, "-:3|-:3|-:3|-:1 G6:2|-:3|-:3|-:3|-:1 D6:2"), *[("raw", roll("guitar", 0, B, .42, "C Fmaj7 C/E Am7 Dm7 F6 C/E Gsus"))]],
        [("piano", 0, B, .78, "A5:1 C6:1 E6:1|D6:2 B5:1|C6:1 A5:1 F5:1|G5:3|F5:1 A5:1 C6:1|B5:2 G5:1|A5:1 G5:1 E5:1|D5:3"), ("raw", roll("guitar", 0, B, .44, "Am7 Em7 Fmaj7 C Dm7 Em7 Fmaj7 Gsus", seed=2)),
         *[chord(i * 3 * B, c) for i, c in enumerate(["C4+E4", "B3+D4", "A3+C4", "G4+C5", "A3+F4", "B3+D4", "A3+C4", "C4+D4"])]],
        [("piano", 0, B, .84, "C5:1 E5:1 G5:1|C6:2 D6:1|E6:3|-:1 D6:1 C6:1|A5:2 C6:1|G5:2 E5:1|D5:3|-:3"), ("harp", 0, B, .4, "C4:1 E4:1 G4:1|C5:2 A4:1|G4:3|-:3|-:3|-:3|-:3|-:3"), ("raw", roll("guitar", 0, B, .46, "C Fmaj7 C/E Am7 Fmaj7 C/E Gsus", seed=1)),
         *[chord(i * 3 * B, c, loud=.4) for i, c in enumerate(["C4+G4", "A3+C4", "G4+C5", "C4+E4", "A3+C4", "G4+C5", "C4+D4+G4"])]],
        # The note that was missing.
        [("cup", .5, 1, .8, "C6:3"), ("piano", .5, 1, .5, "C3+G3+E4+C5:4"), ("harp", .5, .16, .36, "C4:1 E4:1 G4:1 C5:1 E5:1 G5:1"), chord(.5, "C4+E4+G4", loud=.42), ("piano", 3.4, 1, .42, "G4:3"), ("cup", 4.6, 1, .32, "G6:3")],
    ]),
    "button": dict(loud=-23, name="No bigger than a button", shots=[5, 5, 5, 5, 5], keep=["C4+G4", "A3+C4", "C4+G4", "C4+E4", "C4+E4+G4"], parts=[
        [chord(.2, "C4+G4"), ("piano", .5, 1, .42, "C3:4"), ("harp", 2.4, 1.1, .36, "E5:1 D5:2"), chord(3.6, "C4+G4", loud=.28)],
        [chord(.2, "A3+C4"), ("piano", .2, 1, .4, "F2:4"), ("celesta", 1.5, .3, .34, "C6:1 D6:1 C6:1 D6:1 E6:2"), chord(3.5, "A3+C4", loud=.26)],
        [("cup", 1.0, 1.8, .74, "G6:1 G6:1"), ("glass", .1, 1, .3, "G4+C5:4")],
        [chord(1.2, "C4+E4", loud=.38), ("piano", 2.0, 1.8, .72, "G4:1 G4:1"), ("piano", 2.0, 1, .45, "C3:4"), ("piano", 3.8, 1, .4, "E3:3")],
        [("harp", .5, .6, .7, "C5:1 E5:1 G5:1 C6:1 A5:1 G5:3"), ("piano", .5, .6, .42, "C3+G3:3 F2+C4:2 C3+E4:4"), ("cup", 1.8, 1, .42, "G6:2"), chord(.3, "C4+E4"), chord(2.2, "A3+C4"), chord(3.4, "C4+E4+G4", loud=.3)],
    ]),
    "somebody_waves": dict(loud=-21.5, name="Somebody waves", shots=[4, 4, 5.6], keep=["G3+C4", "C4+G4", "C4+E4"], parts=[
        [("harp", .4, .4, .76, "C5:1 E5:1 G5:1 C6:1.5 A5:.5 G5:3"), ("pizzicato", .4, .4, .6, "C3:2 G2:1 F2:2 C3:1 G2:2 C3:1"), ("guitar", .4, .4, .42, "-:1 E4+G4:1 E4+G4:1 -:1 C4+A4:1 C4+A4:1 -:1 E4+G4:1 E4+G4:1")],
        [("piano", .5, .5, .8, "C3:1 E3:1 G3:1 C4:1.5 A3:.5 G3:3"), ("double_bass", .5, .5, .6, "C2:3 F2:2 C2:3"), chord(.4, "C4+G4", "horn", .42), ("harp", 2.7, .12, .4, "C6:1 A5:1 G5:1 E5:1 D5:1 C5:1 A4:1 G4:1")],
        [("pizzicato", .4, .4, .55, "C3:2 E3:2 F2:2 G2:2 C3:2"), ("guitar", .4, .4, .5, "E4+G4:2 E4+C5:2 A4+C5:2 D4+B4:2 E4+C5:4"), ("celesta", .8, .4, .5, "G5:2 E5:1 G5:1 A5:2 G5:1 D5:1 C5:3")],
    ]),
    "old_crust": dict(loud=-21.5, name="The old crust comes off", shots=[3, 5, 3, 4], keep=["", "A3+C4+F4", "", "C4+E4+G4"], parts=[
        [("pizzicato", 1.0, .38, .66, "G3:1 E3:1 D3:1 C3:1"), ("guitar", 1.0, .38, .34, "-:3 C4:2")],
        [("piano", .2, .42, .6, "F2:1 C3:1 F2:1 C3:1 F2:1 C3:1"), ("guitar", .2, .42, .4, "A3+C4:1 F4:1 A3+C4:1 G4:1 A3+C4:1 A4:1"), chord(.2, "A3+C4", "horn", .38), ("harp", 2.5, .13, .56, "C6:1 A5:1 G5:1 F5:1 E5:1 D5:1 C5:1 A4:1 G4:1 F4:1"), ("double_bass", 3.9, 1, .85, "F2:3"), ("piano", 3.9, 1, .6, "F2+C3+A3:3"), chord(3.6, "A3+C4+F4", loud=.42)],
        [("cup", 1.5, 1, .7, "E6:2")],
        [chord(.2, "C4+E4+G4", loud=.42), ("piano", .3, 1, .55, "C3+G3:4"), ("harp", .9, .42, .78, "C5:1 D5:1 E5:1 -:1 G5:3"), ("guitar", .9, .42, .42, "-:3 E4:1 -:1 C4:1 G4:2"), ("celesta", 2.9, 1, .32, "G6:2")],
    ]),
    "teapot": dict(loud=-22.5, name="The teapot", shots=[4, 4.5, 4.5, 5, 6, 4, 5], keep=["C4+G4", "C4+G4", "C4+E4", "", "", "", "C4+E4+G4"], air="glass", parts=[
        [("glass", .2, 1, PAD, "C4+G4:4"), ("cup", 1.9, 1, .46, "G6:2")],
        [("tine", .5, .5, .66, "C5:1 E5:1 G5:2 G5:1 G5:1"), ("cup", 3.6, 1, .7, "C6:2"), ("pot", .5, .5, .5, "C3:4 C3:2")],
        [("tine", .5, .5, .66, "A5:1 G5:3"), ("pot", 1.0, 1, .66, "C3:3"), ("tine", 1.0, 1, .4, "E4+G4:3"), ("cup", 1.6, .14, .5, "E6:1 G6:1"), ("glass", .8, 1, .32, "C4+E4:4"), ("tine", 3.1, .45, .4, "E5:1 D5:2")],
        [("cup", .2, .4, .72, "C5:1 E5:1 G5:1 C6:2 A5:1 G5:3 D5:1 G5:2"), ("pot", .2, .4, .7, "C3:3 F2:3 C3:3 G2:3"), ("tine", .2, .4, .42, "-:1 E4:1 G4:1 -:1 A4:1 C5:1 -:1 E4:1 G4:1 -:1 D4:1 G4:1")],
        [("tine", 1.0, .17, .6, "C4:1 D4:1 E4:1 G4:1 A4:1 C5:3"), ("tine", 2.5, .5, .8, "C4:1 E4:1 G4:1 C5:1 A4:1 G4:2"), ("pot", 2.5, .5, .66, "C3:1 G2:1 C3:1 F2:1 C3:1 C3:2"), ("cup", 4.9, 1, .4, "G6:1")],
        [("cup", .2, .36, .74, "C5:1 E5:1 G5:1 C6:1 A5:1 G5:1 D5:1 E5:1 C5:3"), ("tine", .2, .36, .56, "C4:1 E4:1 G4:1 C5:1 A4:1 G4:1 G4:1 G4:1 E4:3"), ("pot", .2, .36, .66, "C3:2 C3:1 F2:2 C3:1 G2:2 C3:3")],
        [("glass", .3, 1, .36, "C4+E4:4"), ("far", 1.4, 1, .5, "G5:2"), ("tine", 1.9, .66, .44, "E5:1 D5:1 C5:2"), ("pot", 3.9, 1, .5, "C3:2"), ("tine", 3.9, 1, .36, "C4+G4:2")],
    ]),
    "whose_hand": dict(loud=-23.5, name="Whose hand it was", shots=[4.5, 5.3, 6.8, 3.2, 3.4, 7.5, 5.5], keep=["C4+E4", "C4+E4", "", "", "A3+C4", "C4+E4+G4", "C4+E4+G4"], parts=[
        [("guitar", .3, 1, .5, "A2:4"), ("guitar", 1.0, 1.15, .64, "C5+E5:1 B4+D5:1 A4+C5:2")],
        [("guitar", .3, 2.5, .42, "F2:1 C3:1"), ("guitar", 1.0, 2.5, .46, "A3+C4:1 E4+G4:1")],
        [("guitar", .3, 2.7, .42, "D3:1 G2:1"), ("guitar", 1.0, 1, .46, "F4+A4:2"), ("guitar", 4.0, 1, .5, "D5:3")],
        [("harp", 1.4, 1, .6, "G5:2")],
        [("harp", .4, .5, .46, "G4:1 A4:1 C5:1 D5:1 E5:2"), ("guitar", .4, 1, .4, "F2:3"), chord(.2, "A3+C4", loud=.28)],
        [chord(.3, "A3+C4", loud=.32), ("guitar", 2.4, 1, .7, "E5+G5:2"), ("guitar", 2.4, 1, .55, "C3+G3:3"), chord(2.0, "C4+E4+G4", loud=.44), ("guitar", 4.8, .55, .7, "C5:1 E5:1 G5:1 C6:2"), ("guitar", 4.8, 1, .46, "A2+E3:2"), chord(4.6, "C4+E4", loud=.38)],
        [("guitar", .4, .6, .66, "A5:1 G5:3"), ("guitar", .4, .6, .46, "F2+C4:1 C3+E4:3"), chord(.3, "A3+C4", loud=.34), ("piano", 2.2, .55, .46, "C4:1 D4:1 E4:1 G4:1"), chord(1.7, "C4+E4+G4", loud=.36), ("guitar", 4.4, 1, .5, "C3+G3+E4+C5:3")],
    ]),
    "ledge_comes_up": dict(loud=-21, name="A ledge comes up", shots=[4, 4, 6, 6], keep=["", "C4+G4", "C4+E4+G4", "C4+E4+G4"], parts=[
        [("pizzicato", .8, .09, .7, "C3:1 E3:1 G3:1"), ("guitar", 1.07, .09, .6, "C4:1 E4:1 G4:1"), ("harp", 1.7, .15, .5, "G4:1 E4:1 D4:1 C4:1 A3:1 G3:1 E3:3"), ("pizzicato", 3.1, 1, .6, "C3:1")],
        [("piano", .4, 1, .55, "C3+G3:4"), chord(.4, "C4+G4", "horn", .4), ("piano", 2.1, .8, .5, "E4:1 D4:2")],
        [("double_bass", .3, 1.5, .8, "F2:1 G2:1 C2:3"), ("harp", .3, .25, .46, "F3:1 A3:1 C4:1 F4:1 A4:1 C5:1 G3:1 C4:1 D4:1 G4:1 C5:1 D5:1 C4:1 E4:1 G4:1 C5:1 E5:1 G5:1 C6:3"), ("horn", .3, .75, .58, "C4:1 F4:1 G4:2 C5:4"), chord(.2, "A3+C4+F4", loud=.4), chord(1.7, "C4+D4+G4", loud=.42), chord(3.2, "C4+E4+G4", loud=.5), ("piano", 3.3, 1, .6, "C3+G3+E4:3")],
        # Four heads, then yours, then the crab's.
        [("harp", .5, .66, .78, "C5:1 E5:1 G5:1 C6:1.5 A5:1.5 G5:3"), ("piano", .5, .66, .46, "C3+E4:3 F2+C4:3 C3+G3+E4:3"), chord(.3, "C4+E4"), chord(2.3, "A3+C4"), ("double_bass", 4.46, 1, .8, "C2:2"), chord(4.1, "C4+E4+G4", loud=.46), chord(4.4, "C4+G4", "horn", .34)],
    ]),
}


def line(voice, at, beat, loud, text):
    out, t = [], 0.0
    for word in text.replace("|", " ").split():
        names, d = word.rsplit(":", 1)
        for n in (names.split("+") if names != "-" else []): out.append([at + t * beat, voice, k.note(n), loud])
        t += float(d)
    return out


def section(parts):
    out = []
    for p in parts: out += p[1] if p[0] == "raw" else line(*p)
    return sorted(out, key=lambda e: e[0])


def table(p):
    air = p.get("air", "strings")
    keep = p.get("keep", [""] * len(p["parts"]))
    return {"name": p["name"], "every": KEEP_EVERY, "sections": [{"notes": section(s), "keep": [[0.0, air, k.note(n), PAD * .8] for n in c.split("+") if n]} for s, c in zip(p["parts"], keep)]}


def perform(piece, shots, r=None):
    """Plays it against shots of these lengths: a note that isn't due before its shot is over isn't played."""
    y = np.zeros((k.secs(sum(shots) + 8), 2)); at = 0.0
    for s, lasts in zip(piece["sections"], shots):
        end = max([e[0] for e in s["notes"]], default=0)
        ev = [list(e) for e in s["notes"] if e[0] < lasts - .02]
        again = end + KEEP_EVERY - 1
        while s["keep"] and again < lasts - 1:
            ev += [[again + e[0]] + e[1:] for e in s["keep"]]; again += KEEP_EVERY
        music.play(y, ev, at, 1.0, 0, r)
        at += lasts
    last = np.nonzero(np.abs(y).max(1) > 1e-4)[0][-1]
    return k.fade(y[:last + 1], 0, .4)


def build():
    out = {}
    for name, p in SCENES.items():
        t = table(p); assert len(t["sections"]) == len(p["shots"]), name
        more = float(k.db(p["loud"] - k.lufs(perform(t, p["shots"]))))
        for s in t["sections"]:
            for e in s["notes"] + s["keep"]: e[0] = round(e[0], 3); e[2] = int(e[2]); e[3] = round(e[3] * more, 3)
        out[name] = t
    return out


def main():
    data = build()
    if "--hear" in sys.argv:
        where, *names = sys.argv[sys.argv.index("--hear") + 1:]
        os.makedirs(where, exist_ok=True)
        for name in names or data:
            shots = SCENES[name]["shots"]
            for tag, lengths in (("", shots), ("_long", [s * 1.5 for s in shots])):
                x = perform(data[name], lengths, np.random.default_rng(3)); q = k.measure(x)
                if k.true_peak(x) > -3: x = k.limit(x, -3)
                k.save(os.path.join(where, name + tag + ".wav"), x)
                # The longest time in which nothing at all sounds.
                e = np.abs(x).max(1); w = k.secs(.1); q["still"] = [max(e[i:i + w]) < .004 for i in range(0, len(e) - w, w)]
                gap = best = 0
                for z in q["still"]: gap = gap + 1 if z else 0; best = max(best, gap)
                print("%-20s %5.1fs lufs %6.1f loudest %6.1f peak %5.1f centre %4d phone %5.1f click %4.1f silent %.1fs" % (name + tag, q["seconds"], q["lufs"], q["loudest"], q["peak"], q["centre_hz"], q["phone"], q["click_score"], best / 10), flush=True)
        return
    json.dump(data, open(os.path.join(music.HERE, "..", "..", "audio", "scene_music.json"), "w"), separators=(",", ":"))


if __name__ == "__main__":
    main()
