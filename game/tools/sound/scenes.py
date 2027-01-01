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

# The rest of the story. Where it says nothing, nothing is heard on purpose.
SCENES.update({
    "fall": dict(loud=-23, name="The fall", shots=[5, 3, 3, 5, 4.5], keep=["A3+C4", "", "", "", "A3+C4"], parts=[
        [("harp", .4, .42, .66, "C5:1 E5:1 G5:1 C6:2 D6:1 E6:3"), ("guitar", .4, .42, .46, "C3+G3:3 F2+C4:3 C3+E4:3"), chord(.3, "C4+E4", loud=.28)],
        [("guitar", .5, 1, .44, "A2:2"), ("harp", 1.6, 1, .36, "B4:1")],
        [],
        [("piano", .2, .3, .56, "A2:1 E3:1 A3:1 C4:1 A3:1 E3:1 F2:1 C3:1 F3:1 A3:1 F3:1 C3:1"), chord(.2, "A3+C4", loud=.38), ("double_bass", .2, 1.8, .5, "A2:1 F2:1")],
        [("guitar", .5, .8, .56, "C5:1 E5:1 G5:3"), ("guitar", .5, 1, .42, "F2+A3:3"), chord(.3, "A3+C4", loud=.34)],
    ]),
    "the_bath": dict(loud=-22.5, name="The bath", air="glass", shots=[4, 6, 5, 5, 5], keep=["C4+G4", "C4+E4", "A3+C4", "", "C4+G4"], parts=[
        [("glass", .2, 1, PAD, "C4+G4:4"), ("far", 1.2, 1.1, .5, "G6:1 E6:1")],
        [("far", .3, .46, .74, "C5:1 E5:1 G5:1 C6:2 A5:1 G5:3 D5:1 G5:2"), ("pot", .3, .46, .6, "C3:2 C3:1 F2:2 F2:1 C3:2 C3:1 G2:3"), ("glass", .3, 1, .3, "C4+E4:3"), ("glass", 3.1, 1, .3, "C4+G4:3")],
        [("tine", .5, .5, .5, "A4:1 C5:1 D5:1"), ("cup", 2.4, .22, .46, "G6:1 A6:1 G6:1"), ("glass", .3, 1, .3, "A3+C4:4"), ("pot", .5, 1, .5, "F2:3")],
        [("tine", .5, .3, .66, "C4:1 D4:1 E4:1 G4:1 A4:1 C5:1 D5:1 E5:3"), ("pot", 2.6, 1, .8, "C3:2"), ("tine", 2.6, 1, .5, "G4:2"), ("cup", 3.0, .1, .46, "C6:1 A5:1 G5:1 E5:1 D5:1 C5:1")],
        [("pot", .4, .5, .6, "C3:1 G2:1 C3:1 G2:1 C3:4"), ("tine", .4, .5, .46, "C4:1 E4:1 G4:1 C5:1 A4:1 G4:3"), ("glass", 2.2, 1, .3, "C4+G4:3")],
    ]),
    # A step that is long, and one that is short.
    "button_walks": dict(loud=-22, name="Button walks", shots=[4, 7, 5, 5, 4], keep=["C4+E4", "", "", "A3+C4", "C4+E4+G4"], parts=[
        [("harp", .5, .34, .66, "C5:1 E5:1 G5:2 -:2 G5:1 E5:1 G5:2"), ("guitar", .5, .68, .44, "C3+E4:3 C3+G4:2")],
        [("guitar", .4, .44, .66, "C4:2 E4:1 G4:2 E4:1 D4:2 F4:1 E4:3 C4:2 E4:1 G4:3"), ("pizzicato", .4, .44, .6, "C3:3 C3:3 G2:3 C3:3 C3:3"), ("celesta", 4.4, .44, .34, "-:1 C6:2 G5:3")],
        [("pizzicato", .6, .8, .4, "C3:1 -:1 C3:1"), ("guitar", 3.4, .2, .44, "E4:1 G4:1 C5:1")],
        [("guitar", .5, 1, .5, "A2+E3:2"), ("guitar", 1.0, .9, .56, "A4:1 C5:1 G4:2"), chord(.3, "A3+C4", loud=.34)],
        [("harp", .3, .42, .8, "C5:1 E5:1 G5:1 C6:1 A5:1 G5:3"), ("guitar", .3, .42, .5, "C3+E4:3 F2+C4:1 C3+G3+E4:4"), chord(.2, "C4+E4+G4", loud=.42)],
    ]),
    "neighbours_lift": dict(loud=-21, name="The neighbours lift", shots=[4, 4, 7, 5, 5], keep=["C4+E4", "", "", "C4+G4", "C4+E4+G4"], parts=[
        [("guitar", .3, .5, .5, "C3:1 G3:1 C4:1 E4:1 G4:2"), ("pizzicato", .3, .5, .5, "C3:3 G2:3")],
        [("celesta", .6, .3, .5, "G5:1 G5:1 C6:3"), ("pizzicato", 2.6, .5, .6, "G2:1 G2:1")],
        # Up, one end too far, and put right.
        [("double_bass", .3, 1.4, .8, "F2:1 G2:1 A2:1 C2:2"), ("piano", .3, .7, .6, "F3+A3:1 C4:1 G3+B3:1 D4:1 A3+C4:1 E4:1 C3+G3+E4:3"), ("horn", .3, .7, .56, "C4:1 F4:1 D4:1 G4:1 E4:1 A4:1 G4:3"), chord(.2, "A3+C4", loud=.36), chord(1.6, "D4+G4", loud=.38), chord(3.0, "C4+E4", loud=.4), chord(4.5, "C4+E4+G4", loud=.48)],
        [("double_bass", 1.8, 1, .85, "C2:3"), ("piano", 1.8, 1, .6, "C3+G3+C4:3"), chord(.2, "C4+G4", "horn", .36)],
        [("harp", .3, .44, .78, "C5:1 E5:1 G5:1 C6:1.5 A5:1.5 G5:3"), ("guitar", .3, .44, .46, "C3+E4:3 F2+C4:3 C3+G3+E4:3"), chord(.2, "C4+E4"), chord(2.8, "C4+E4+G4", loud=.42)],
    ]),
    "out_of_the_bath": dict(loud=-23.5, name="Out of the bath", shots=[4, 6, 3, 7], keep=["", "A3+C4", "", "C4+E4"], parts=[
        [("piano", .5, 1.1, .5, "A2+E3:1 G3:1")],
        [("piano", .4, .55, .5, "A3:1 C4:1 D4:1 E4:1 G4:1 A4:1 C5:3"), ("double_bass", .4, 1.65, .5, "A2:1 F2:1"), chord(.3, "A3+C4", loud=.3)],
        [("guitar", .6, .5, .5, "E4:1 G4:3"), ("guitar", .6, 1, .4, "C3:2")],
        # Two tickets.
        [("piano", .8, 1, .56, "E4:2"), ("piano", 2.8, 1, .6, "E4+G4:3"), ("piano", 2.8, 1, .44, "C3:3"), chord(2.5, "C4+G4", loud=.36), ("piano", 4.8, .6, .5, "F4+A4:1 E4+G4:3"), ("piano", 4.8, .6, .4, "F2:1 C3:3")],
    ]),
    "the_bell": dict(loud=-22.5, name="The bell", air="glass", shots=[5, 5, 6, 5, 9], keep=["C4+G4", "", "A3+C4", "C4+E4", ""], parts=[
        [("glass", .2, 1, .36, "C4+G4:4"), ("far", 1.6, .7, .56, "C5:1 E5:1 G5:3")],
        [("pot", .5, .8, .6, "C3:2 G2:1 C3:2"), ("tine", .5, .8, .5, "C4:1 E4:1 G4:1 E4:2"), ("far", 2.9, 1, .6, "C6:2")],
        [("piano", .4, 1.2, .5, "F2:2 A2:2"), ("piano", .4, .6, .56, "-:1 A4:1 C5:2 -:1 G4:1 E4:2"), chord(.3, "A3+C4", "strings", .34)],
        [("piano", .5, .75, .6, "D4:1 E4:1 G4:3"), ("piano", .5, 1, .42, "C3:3"), chord(.3, "C4+E4", "strings", .32)],
        # The tune, and one note short.
        [("piano", .3, .62, .74, "C5:1 E5:1 G5:1 C6:2 D6:1 A5:2 G5:1 E5:1 D5:3"), ("piano", .3, .62, .44, "C3+G3:3 F2+C4:3 A2+E4:3 G2+D4:3"), ("far", 4.4, 2.0, .4, "G6:1 G6:1"), chord(.2, "C4+E4", "strings"), chord(2.1, "A3+C4", "strings"), chord(5.3, "C4+D4", "strings", .3)],
    ]),
    "two_please": dict(loud=-24, name="Two, please", shots=[6, 6, 9, 6, 5, 8], keep=["", "", "", "", "", "C4+E4"], parts=[[], [], [], [], [],
        [("piano", 5.2, .9, .56, "E4+G4:3"), ("piano", 5.2, 1, .42, "C3:3"), chord(5.0, "C4+E4", loud=.34)]]),
    "the_slope": dict(loud=-22.5, name="The slope", shots=[5, 5, 5, 5], keep=["C4+G4", "C4+E4", "", "C4+E4+G4"], parts=[
        # Three notes of her song.
        [("far", .5, .95, .66, "G4:1 E5:1 C5:2"), ("glass", .2, 1, .34, "C4+G4:4"), ("far", 3.9, .95, .3, "G4:1")],
        [("harp", .4, .5, .6, "G4:1 E5:1 C5:2 G5:1 E5:1 C6:3"), ("guitar", .4, .5, .44, "C3+E4:4 F2+A3:2 C3+E4:3"), chord(.3, "C4+E4")],
        [("horn", .5, 1, .46, "G4:2"), ("piano", .5, 1, .46, "C3+G3:3"), ("cup", 2.6, 1, .4, "G6:1")],
        [("guitar", .3, .32, .56, "C4:1 D4:1 E4:1 G4:1 A4:1 C5:1 D5:1 E5:1 G5:3"), ("guitar", .3, 1, .42, "C3:3"), chord(2.0, "C4+E4+G4", loud=.4)],
    ]),
    "nobody_came": dict(loud=-25, name="Nobody came", shots=[5, 6, 5, 6, 8, 4, 4, 4], keep=["A3+E4", "", "A3+E4", "", "A3+C4", "", "", ""], parts=[
        [chord(.3, "A3+E4", loud=.3), ("piano", 1.0, 1.3, .5, "A4:1 E4:2")],
        [("piano", .8, 1.6, .5, "E5:1 E5:1 D5:1")],
        [chord(.3, "A3+E4", loud=.3), ("piano", 1.0, 1.3, .42, "A4:1 E4:2")],
        [("piano", 1.0, 1.4, .44, "D4:1 C4:1 A3:2")],
        # Something very low, twice, for whoever listens.
        [chord(.3, "A3+C4", loud=.28), ("double_bass", 4.0, .5, .5, "C2:1 C2:3"), ("double_bass", 6.0, .5, .55, "C2:1 C2:1 E2:3")],
        [], [], [],
    ]),
    "ninth_door": dict(loud=-23, name="The ninth door", shots=[6, 5, 6, 7, 5, 6], keep=["", "", "A3+C4", "A3+C4", "", "C4+E4+G4"], parts=[
        [("pizzicato", .6, .5, .6, "C3:1 C3:1 C3:2 G2:1 C3:1 G2:1"), ("guitar", 2.6, .5, .4, "E4:1 D4:1 E4:2")],
        [("guitar", .4, .26, .5, "G3:1 A3:1 C4:1 A3:1 G3:1 A3:1 C4:1 A3:1 G3:1 A3:1 C4:3")],
        [("guitar", .6, 1.2, .46, "F2:1 A3+C4:2"), chord(.4, "A3+C4", loud=.3)],
        [("guitar", .6, 1.2, .46, "A2:1 C4+E4:2"), chord(.4, "A3+C4", loud=.34), ("guitar", 4.4, .8, .46, "G4:1 E4:2")],
        # A plate, and another next to it.
        [("cup", 1.6, 1.8, .66, "C5:1 E5:2"), ("guitar", .5, 1, .4, "C3:3")],
        [("guitar", .4, .6, .64, "E4+G4:1 F4+A4:1 G4+C5:4"), ("guitar", .4, .6, .46, "C3:1 F2:1 C3:4"), chord(.3, "C4+G4"), chord(2.8, "C4+E4+G4", loud=.36)],
    ]),
    "front_door": dict(loud=-22, name="The front door", shots=[4, 5, 6, 6, 5, 4], keep=["C4+G4", "", "", "", "", "C4+G4"], parts=[
        [("piano", .2, .28, .6, "C4:1 E4:1 G4:1 C5:2 A4:1 G4:1 C5:1 E5:1 G5:2"), ("piano", .2, 1, .42, "C3:3"), chord(.2, "C4+G4", loud=.3)],
        # As somebody knocks: three, a gap and one.
        [("guitar", .4, .5, .46, "C3+E4:4"), ("pizzicato", 2.4, .3, .7, "C3:1 C3:1 C3:2 C3:2")],
        [("harp", .4, .36, .6, "G4:1 C5:1 E5:1 D5:1 C5:1 D5:1 G5:3"), ("guitar", .4, .36, .46, "C3+E4:3 G2+D4:3 C3+E4:4"), ("harp", 4.0, .4, .5, "C6:1 E6:2")],
        [("double_bass", .3, 1.5, .8, "F2:1 G2:1 C2:3"), ("piano", .3, .75, .66, "C4:1 E4:1 G4:1 C5:1 A4:1 G4:3"), ("horn", .3, .75, .46, "C4:2 D4:2 E4:3"), chord(.2, "A3+C4", loud=.38), chord(1.7, "D4+G4", loud=.38), chord(3.1, "C4+E4+G4", loud=.48)],
        [("piano", .4, 1, .46, "A2+E3:3"), ("harp", 1.6, .16, .44, "A5:1 G5:1 E5:1 D5:1"), ("cup", 3.4, 1, .6, "C6:2")],
        [("piano", .4, .9, .5, "G4:1 E4:1 D4:3"), ("piano", .4, 1, .4, "G2:3"), chord(.3, "C4+G4", loud=.3)],
    ]),
    "moving_day": dict(loud=-20.5, name="Moving day", shots=[5, 6, 7, 8, 5, 9], keep=["", "C4+G4", "C4+G4", "", "", "C4+E4+G4"], parts=[
        [("harp", .5, .44, .66, "C5:1 D5:1 E5:1 -:1 G5:3"), ("pizzicato", .5, .44, .56, "C3:2 G2:2 C3:2")],
        [chord(.3, "C4+G4", loud=.42), ("double_bass", .3, 1, .6, "C2:3"), chord(3.4, "C4+G4", loud=.38)],
        [chord(.3, "C4+G4", loud=.3), ("celesta", 1.4, .8, .46, "G5:1 E5:1 D5:1 C5:3")],
        [("pizzicato", .5, .7, .6, "G2:1 A2:1 C3:1 -:1 A2:1 C3:1"), ("guitar", .5, .7, .44, "B3:1 C4:1 D4:1 -:1 C4:1 D4:1"), ("double_bass", 5.6, 1, .9, "C2:3"), ("piano", 5.6, 1, .66, "C3+G3+E4:3"), chord(5.4, "C4+G4", "horn", .42)],
        [("cup", 1.0, 1, .6, "G6:1"), ("piano", 2.0, .5, .6, "G4:1 C5:3"), ("piano", 2.0, 1, .44, "C3:3")],
        [("double_bass", .3, 1.5, .8, "C2:1 F2:1 G2:1 C2:3"), ("harp", .3, .25, .44, "C3:1 G3:1 C4:1 E4:1 G4:1 C5:1 F3:1 A3:1 C4:1 F4:1 A4:1 C5:1 G3:1 C4:1 D4:1 G4:1 C5:1 D5:1 C4:1 E4:1 G4:1 C5:1 E5:1 G5:1 C6:4"), ("piano", .3, .75, .84, "C5:1 E5:1 G5:1 C6:1 A5:1 D5:1 G5:5"), ("horn", .3, 1.5, .5, "C4:1 C4:1 D4:1 E4:3"), chord(.2, "C4+E4", loud=.42), chord(1.7, "A3+C4", loud=.42), chord(3.2, "C4+D4+G4", loud=.44), chord(4.7, "C4+E4+G4", loud=.54)],
    ]),
    "first_window": dict(loud=-23.5, name="The first window", shots=[5, 4, 5, 6], keep=["A3+E4", "", "C4+E4", "C4+G4"], parts=[
        [("piano", .5, 1.2, .5, "A4:1 G4:1 E4:2"), ("piano", .5, 1, .4, "A2:3"), chord(.3, "A3+E4", loud=.3)],
        [("celesta", 1.2, .3, .44, "G5:1 C6:3"), ("glass", 1.2, 1, .3, "C4+E4:3")],
        [("harp", .5, .5, .66, "C5:1 E5:1 G5:1 C6:4"), ("piano", .5, 1, .48, "F2+C4:3"), chord(.3, "C4+E4", loud=.44)],
        # The rest of it, more slowly.
        [("piano", .5, 1.3, .6, "A4:1 G4:3"), ("piano", .5, 1.3, .44, "F2+C4:1 C3+E4:3"), chord(.3, "A3+C4", loud=.3), chord(1.7, "C4+G4", loud=.32)],
    ]),
    "first_crossing": dict(loud=-21.5, name="The first crossing", shots=[5, 5, 7, 6, 7, 5], keep=["C4+G4", "", "", "", "C4+E4", "C4+E4+G4"], parts=[
        [("glass", .2, 1, .34, "C4+G4:4"), ("cup", 1.5, 1.2, .5, "G5:1 G5:2")],
        [("double_bass", .4, 1.4, .6, "C2:1 D2:1 F2:1"), ("piano", .4, .7, .5, "G3:1 C4:1 A3:1 D4:1 C4:1 F4:2")],
        [("double_bass", .3, 1.2, .8, "F2:1 G2:1 C2:3"), ("harp", .3, .2, .46, "F3:1 A3:1 C4:1 F4:1 A4:1 C5:1 G3:1 B3:1 D4:1 G4:1 B4:1 D5:1 C4:1 E4:1 G4:1 C5:1 E5:1 G5:1 C6:3"), ("horn", .3, .6, .5, "C4:2 D4:2 E4:3"), chord(2.5, "C4+E4+G4", loud=.46), ("celesta", 4.6, .5, .5, "C6:1 C6:2")],
        [("guitar", .2, .31, .74, "C5:2 E5:1 G5:3 C6:2 A5:1 G5:3 D5:2 E5:1 G5:3"), ("pizzicato", .2, .31, .6, "C3:3 G2:3 F2:3 C3:3 G2:3 G2:3"), ("guitar", .2, .31, .42, "-:2 E4:1 G4:2 E4:1 -:2 A4:1 C4:2 E4:1 -:2 D4:1 G4:2 D4:1")],
        [("cup", 1.2, 1.4, .66, "G6:1 G6:1"), ("guitar", .3, .31, .46, "C3:3 E4+G4:3 C3:3 E4+G4:3 F2:3 C4+A4:3 C3:3 E4+G4:3"), ("guitar", 5.0, .5, .56, "G4:1 C5:2"), chord(.2, "C4+E4", loud=.3)],
        [("piano", .5, .8, .7, "G3:1 G3:1"), ("double_bass", .5, 1, .6, "C2:3"), ("harp", 2.3, .3, .6, "C5:1 E5:1 G5:1 C6:1 A5:1 G5:3"), chord(.3, "C4+E4+G4", loud=.36)],
    ]),
    "hello_kenneth": dict(loud=-23.5, name="Hello, Kenneth", shots=[6, 4, 6, 7, 6, 6], keep=["", "", "", "A3+C4", "", "C4+E4+G4"], parts=[
        [("pizzicato", .6, .8, .5, "C4:1 A3:1 G3:1 E3:1 D3:1"), ("guitar", .6, 1.6, .36, "E4:1 D4:1 C4:1")],
        [("pizzicato", .8, 1, .6, "C3:2")],
        [],
        [("guitar", 1.0, 1.6, .5, "A4:1 G4:1 E4:2"), ("guitar", 1.0, 1.6, .42, "F2:1 C3:1 A2:2"), chord(.6, "A3+C4", loud=.28)],
        [("guitar", .8, 1.1, .5, "D4:1 E4:1 G4:2")],
        # Two waves at the same height, and then the large one.
        [("harp", .5, 1, .7, "G5:2"), ("piano", 1.3, 1, .6, "G5:2"), ("piano", 2.5, 1, .6, "G3+C3:3"), ("double_bass", 2.5, 1, .6, "C2:3"), chord(.3, "C4+E4"), chord(2.3, "C4+E4+G4", loud=.46), ("harp", 3.3, .28, .5, "C5:1 E5:1 G5:1 C6:1 A5:1 G5:3")],
    ]),
    # Only the sea, until the claw is in the cup. That is the note that was missing, and the tune goes on from it to its end.
    "teacup": dict(loud=-22, name="The teacup", shots=[6, 6, 5, 5, 6, 7, 8, 6, 7, 6], keep=["", "", "", "", "", "", "C4+E4+G4", "C4+E4", "C4+E4", "C4+E4+G4"], parts=[[], [], [], [], [], [],
        [("cup", 5.0, 1, .85, "C6:3"), ("piano", 5.0, 1, .5, "C3+G3+E4+C5:4"), ("harp", 5.25, .2, .44, "C4:1 E4:1 G4:1 C5:1 E5:1 G5:3"), chord(5.0, "C4+E4+G4", loud=.42)],
        [("piano", .5, 1.1, .5, "G4:1 A4:1 G4:2"), ("piano", .5, 2.2, .4, "F2+C4:1 C3+E4:2"), chord(.3, "A3+C4", loud=.3), chord(2.4, "C4+E4", loud=.34)],
        [("piano", .4, .72, .7, "C5:1 E5:1 G5:1 C6:2 A5:1 G5:3"), ("guitar", .4, .36, .4, "C3:1 G3:1 C4:1 E4:1 G4:1 E4:1 F2:1 C3:1 A3:1 C4:1 A4:1 C4:1 C3:1 G3:1 C4:1 E4:1 G4:2"), chord(.2, "C4+E4"), chord(2.4, "A3+C4"), chord(4.5, "C4+E4", loud=.38)],
        # High and low at once.
        [("cup", .6, 1.5, .7, "G6:1 G6:1"), ("piano", .6, 1.5, .66, "G4:1 G4:1"), ("harp", 3.5, .15, .46, "C4:1 E4:1 G4:1 C5:1 E5:1 G5:1 C6:3"), ("piano", 3.5, 1, .56, "C3+G3+E4:4"), ("double_bass", 3.5, 1, .6, "C2:3"), chord(.3, "C4+E4", loud=.38), chord(3.3, "C4+E4+G4", loud=.5)]]),
    # The line of the four, and the gap in it.
    "place_in_line": dict(loud=-21.5, name="The place in the line", shots=[5.5, 7.2, 6, 5, 5], keep=["C4+E4", "", "C4+G4", "", "C4+E4+G4"], parts=[
        [("harp", .5, .5, .7, "C5:1 D5:1 E5:1 -:1 G5:3"), ("pizzicato", .5, .5, .5, "C3:4 C3:2"), chord(.3, "C4+E4", loud=.28)],
        [("harp", .6, .7, .5, "G4:1 C5:1 E5:1 G5:1 C6:3"), ("guitar", .6, 2.1, .42, "C3+E4:1 A2+E4:1"), ("guitar", 5.0, .6, .42, "D4:1 G4:2")],
        [("double_bass", .5, 1.1, .7, "C2:1 D2:1 E2:1 F2:2"), ("piano", .5, 1.1, .6, "C3:1 D3:1 E3:1 F3:2"), chord(.3, "C4+G4", "horn", .34)],
        [("guitar", .6, .7, .5, "A3+C4:1 G3+D4:3"), ("guitar", .6, .7, .42, "F2:1 G2:3")],
        [("harp", .5, .55, .8, "C5:1 D5:1 E5:1 -:1 G5:3"), ("piano", 2.15, 1, .8, "F2+F3:.6"), ("double_bass", 2.15, 1, .7, "F2:.6"), ("piano", 2.7, 1, .5, "C3+G3+E4:3"), chord(.3, "C4+G4"), chord(2.6, "C4+E4+G4", loud=.44)],
    ]),
    "wet_day": dict(loud=-23.5, name="The wet day", shots=[5, 6, 5, 6, 4, 4, 4], keep=["A3+C4", "", "A3+C4", "", "", "", "C4+E4"], parts=[
        [("piano", .3, .4, .5, "E5:1 C5:1 A4:2 D5:1 B4:1 G4:2 C5:3"), ("piano", .3, 1.6, .4, "F2+C3:1 C3+G3:1 A2+E3:1"), chord(.3, "A3+C4", loud=.26)],
        [("pizzicato", .3, .5, .5, "A2:1 C3:1 E3:1 -:1 F2:1 A2:1 C3:1 -:1 D3:1"), ("piano", .3, .5, .42, "-:2 C5:1 B4:1 -:2 A4:1 G4:1 -:1 F4:2")],
        [("piano", .5, .9, .46, "E4:1 D4:1 C4:2"), ("piano", .5, 1, .38, "A2:3"), chord(.3, "A3+C4", loud=.26)],
        [("piano", .6, 1, .46, "G3:1"), ("piano", 2.2, .36, .6, "C4:1 D4:1 E4:1 G4:1 A4:1 C5:1 D5:1 E5:3"), ("double_bass", 2.2, 1.4, .5, "F2:1 G2:1")],
        [("harp", .4, .9, .6, "G5:1 C6:2"), ("piano", .4, .9, .46, "G2+D4:1 C3+E4:2")],
        [],
        [("guitar", .4, .5, .6, "C5:1 E5:1 G5:1 C6:3"), ("guitar", .4, 1, .42, "C3+G3:3"), chord(.3, "C4+E4", loud=.34)],
    ]),
    "sign": dict(loud=-20.5, name="The sign", shots=[6, 6, 6, 8, 9, 10], keep=["C4+G4", "", "", "C4+E4", "C4+E4+G4", ""], parts=[
        [("piano", .5, 1.3, .5, "C4:1 E4:1 G4:2"), chord(.3, "C4+G4", loud=.3), ("cup", 4.4, 1, .5, "G6:1")],
        # Six people who aren't in step.
        [("pizzicato", .3, .44, .6, "C3:2 C3:1 G2:2 C3:2 G2:1 C3:2 C3:2"), ("guitar", .5, .44, .5, "E4:1 G4:2 E4:1 D4:2 F4:1 E4:2 G4:1 C5:2"), ("harp", .4, .66, .44, "-:2 C5:1 E5:1 G5:1 C6:1 A5:1")],
        [("celesta", .8, .5, .46, "G5:1 E5:3"), ("pizzicato", 3.0, .5, .54, "E3:1 G3:2"), ("guitar", 4.6, .5, .44, "D4+G4:2")],
        [("piano", .6, .9, .74, "C5:1 E5:1 G5:1 C6:2 D6:1 E6:2"), ("guitar", .6, .45, .42, "C3:1 G3:1 C4:1 E4:1 G4:1 E4:1 F2:1 C3:1 A3:1 C4:1 A4:1 C4:1 C3:1 G3:1 E4:2"), chord(.3, "C4+E4"), chord(3.2, "A3+C4", loud=.38), chord(5.9, "C4+G4", loud=.42)],
        [("double_bass", .3, 1.6, .85, "F2:1 G2:1 A2:1 C2:3"), ("harp", .3, .2667, .46, "F3:1 A3:1 C4:1 F4:1 A4:1 C5:1 G3:1 B3:1 D4:1 G4:1 B4:1 D5:1 A3:1 C4:1 E4:1 A4:1 C5:1 E5:1 C4:1 E4:1 G4:1 C5:1 E5:1 G5:1 C6:4"), ("piano", .3, .8, .84, "A5:1 C6:1 B5:1 D6:1 C6:1 E6:1 C6:4"), ("horn", .3, 1.6, .54, "C4:1 D4:1 E4:1 G4:3"), chord(.2, "A3+C4", loud=.44), chord(1.8, "D4+G4", loud=.46), chord(3.4, "C4+E4", loud=.48), chord(5.0, "C4+E4+G4", loud=.58)],
        [],
    ]),
    "label": dict(loud=-23.5, name="The cup comes up", shots=[4, 3, 3, 5], keep=["", "", "", ""], parts=[
        [("piano", .4, .6, .7, "C2:1 E2:1 G2:1 C3:2 A2:1"), ("double_bass", .4, 1, .4, "C2:3")],
        [("pizzicato", .6, .3, .6, "G2:1 G2:3 G2:2")],
        [("piano", .5, .7, .46, "D3:1 E3:2")],
        [("piano", .5, .9, .6, "C3:1 E3:1 G3:1 C4:3"), ("glass", .3, 1, .34, "C4+G4:4"), ("cup", 3.6, 1, .4, "D6:2")],
    ]),
    "is_that_a_cake": dict(loud=-22, name="Is that a cake?", shots=[6.2, 4, 5, 6, 4], keep=["", "", "", "A3+C4", ""], parts=[
        [("celesta", .5, .36, .6, "G5:1 C6:1 G5:1 E5:1 G5:3 -:1 C6:1 D6:1 C6:3"), ("pizzicato", .5, .72, .5, "C3:1 G2:1 C3:1 G2:1 C3:2")],
        [("pizzicato", .4, .36, .7, "C3:1 E3:1 D3:1 F3:1 E3:1 G3:1 -:1 C3:1"), ("guitar", .4, .72, .4, "G4:1 G4:1 C5:1")],
        [("pizzicato", .4, .36, .66, "G3:1 F3:1 E3:1 D3:1 C3:1 D3:1 E3:1 F3:1 G3:2"), ("celesta", 1.1, .72, .42, "E5:1 D5:1 C5:1 D5:1")],
        [("piano", 1.0, 1.3, .5, "A4:1 G4:1 E4:2"), ("piano", 1.0, 1, .4, "F2+C4:3"), chord(.8, "A3+C4", loud=.3)],
        [("celesta", .6, .36, .5, "G5:1 C6:1 E6:3"), ("piano", 2.2, 1, .46, "A2+E4:2")],
    ]),
    "norris_says_so": dict(loud=-23.5, name="Norris says so", shots=[6, 5, 5, 5, 4], keep=["", "", "", "", "C4+E4+G4"], parts=[
        [("pizzicato", .6, .7, .5, "C3:1 E3:1 D3:1 F3:1 E3:2"), ("guitar", .6, 1.4, .4, "G4:1 A4:1 G4:2")],
        [],
        [("piano", 1.5, 1, .4, "A3+D4:2")],
        [("guitar", 1.0, .4, .46, "C4:1 E4:1 G4:2"), ("guitar", 3.2, .8, .44, "A3+C4:2")],
        [("guitar", .4, .5, .64, "C5:1 E5:1 G5:3"), ("guitar", .4, 1, .46, "C3+G3+E4:3"), chord(.3, "C4+E4+G4", loud=.38)],
    ]),
    "opening_night": dict(loud=-21.5, name="Opening night", shots=[6, 5, 6, 7, 5, 6.6, 4.5, 5, 4], keep=["", "", "", "", "", "", "", "C4+E4+G4", ""], parts=[
        [("guitar", .4, .5, .6, "C3:1 E4+G4:1 E4+G4:1 F2:1 C4+A4:1 C4+A4:1 G2:1 D4+G4:1 D4+G4:1"), ("celesta", .4, .5, .56, "G5:2 E5:1 A5:2 C6:1 B5:3")],
        [("pizzicato", .6, .6, .5, "C3:1 D3:1 E3:1"), ("guitar", 3.0, 1, .4, "G4:2")],
        [("harp", .4, .16, .6, "C4:1 E4:1 G4:1 C5:1 E5:1 G5:1 -:3 C6:3"), ("piano", 1.9, 1, .5, "C3+G3+E4:3")],
        [], [], [], [],
        [("guitar", .4, .5, .66, "C5:1 E5:1 G5:1 C6:2 A5:1 G5:3"), ("guitar", .4, 1.5, .46, "C3+E4:1 F2+C4:1 C3+G3:1"), chord(.3, "C4+E4"), chord(3.2, "C4+E4+G4", loud=.38)],
        [("guitar", .6, 1, .4, "C4:2")],
    ]),
    "the_way_up": dict(loud=-23, name="The way up", shots=[5, 6, 4, 5, 5], keep=["", "A3+E4", "", "C4+E4", ""], parts=[
        [("guitar", .3, .4, .6, "C3:1 G3:1 C4:1 D4:1 E4:1 G4:1 A4:1 C5:1 D5:3")],
        [("guitar", .6, 1.3, .46, "A4:1 E4:1 D4:2"), ("guitar", .6, 2.6, .4, "A2:1 F2:1"), chord(.4, "A3+E4", loud=.26)],
        [("cup", .8, 1.5, .56, "G5:1 E5:1")],
        [("guitar", .5, .8, .5, "C4+E4:1 D4+F4:1 C4+E4:2"), ("guitar", .5, 1.6, .42, "C3:1 C3:2"), chord(.3, "C4+G4", loud=.28)],
        # Somebody has come.
        [("cup", .6, 1.6, .56, "G5:1 C6:3"), ("guitar", 2.2, 1, .46, "F2+C4+E4:3"), ("guitar", 2.2, 1, .4, "A4:2")],
    ]),
})
SCENES["hello_bartle"] = SCENES["hello_kenneth"]  # The same scene with other words.
SCENES["norris_says_so_doors"] = SCENES["norris_says_so"]  # The same scene at another place.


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
