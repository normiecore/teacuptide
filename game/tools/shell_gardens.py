"""Where the gardens of a shell in game/data/shells.json lie, square by square. A garden ("part") is one level of any shape.
  python3 game/tools/shell_gardens.py NUMBER          shows a map and the counts
  python3 game/tools/shell_gardens.py NUMBER write    puts high, parts, land and grows into data/shells.json
Each shell has a function here that returns {square: garden or None for bare shell}, {garden: height}, what it has in each
size but the last, and how far past its gardens boards may lie. Squares count as in Content.TERRACE_RECTS: a square's corner
is at x - 3.3, y - 1.7 in metres. The first garden, terrace_1, is always (0..5, 0..5) at 9.7 m. Rules (sharing_out_test and
shells_test check them): at least 252 squares, 6 in each garden, every garden reached on foot from the first with no more than
0.8 m between neighbours, and about 52 squares round them for boards. What is neither garden nor bare can't be walked on."""
import json, math, os, sys

FILE = os.path.normpath(os.path.dirname(os.path.abspath(__file__)) + "/../data/shells.json")
FIRST = {(x, y) for x in range(6) for y in range(6)}


# Where a ladder goes over the ridge of the Flat coil: two squares of it lie level with the higher garden.
PASSES = {"coil_5": [(-8, -7), (-7, -7)], "coil_7": [(-2, -5), (-1, -5)], "coil_6": [(9, -6), (10, -6)]}


def coil():
    """One walk beside a ridge that winds in, a log spiral. tools/kiln/sculpts/shell_coil.py draws the same ridge."""
    cx, cy, out, each, ends, half, edge = 3.3, -6.2, 12.6, .42, 1.80, .5, 13
    at = lambda dx, dy: (math.hypot(dx, dy), math.atan2(-dx, dy) / math.tau % 1)  # 0 in front, then round by the left.
    squares = {}
    for y in range(-21, 5):
        for x in range(-12, 19):
            r, a = at(x + .5 - cx, y + .5 - cy)
            if r > edge or y >= 4 and not -3 <= x <= 9:
                continue
            near = [at(x + i / 4 - cx, y + j / 4 - cy) for i in range(5) for j in range(5)]
            if any(k + b <= ends and abs(q - out * each ** (k + b)) < half for q, b in near for k in range(2)):
                squares[x, y] = None
                continue
            turns = a + sum(k + a <= ends and r < out * each ** (a + k) for k in range(2)) + (a + 1 > ends and r < out * each ** (a + 1))
            squares[x, y] = "coil_%d" % [1, 1, 2, 3, 4, 5, 6, 6, 7][min(int(turns * 4), 8)]
    for garden, across in PASSES.items():
        for square in across: squares[square] = garden
    high = dict(coil_1=8.8, coil_2=9.1, coil_3=9.4, coil_4=10.0, coil_5=10.3, coil_6=10.6, coil_7=10.9)
    sizes = [[4], [3, 4], [2, 3, 4, 5], [2, 3, 4, 5, 6, 7]]
    return squares, high, [["coil_%d" % i for i in s] for s in sizes], lambda x, y: math.hypot(x + .5 - cx, y + .5 - cy) < edge + .84 and y < 3

CONCH = """
-22        +ii+
-21      +iiii+
-20      iiiii+
-19     +iiiii+
-18     +iiiii
-17      iiiiii
-16    +eeeeeeee   ++++++ggg+
-15    +eeeeeeee  +ggggggggg+
-14    +eeeeeeee###gggggggggg
-13    +eeeeeeee####ggggggggggg
-12    +eeee##cc###########gggggggg
-11    +eeee##ccc########ddddddd#bb
-10    +eeee##ccc####ddddddddddd#bb
 -9   kkeeee##ccc####ddddddddddd#bb
 -8  +kk#cccccccc####ddddddddddd#bb
 -7  +kk#cccccccc####ddddddddddd#bb
 -6  +kk#cccccccc####ddddddddddd#bb
 -5  +kkccccccccc#####dddddd####bbb
 -4  +kk#ccccccc######qqqq###bbbb##
 -3  +kk#ccccccc######qqqq###bbb###
 -2  +kk##########ssbbbbbbbbbbbb#nn
 -1  +kkkkkk######ssbbbbbbbbbbbb#nn
  0   kkkkkk......ssbbbbbbbbbbbb#nn
  1    +kkkk......ssbbbbbbbbbbbbooo
  2     ++++......++++++++++++++ooo
  3                             oo
"""


def conch():
    """Drawn square by square from the plan's picture: a high back, a low dip behind the field, and a wing that turns up at its tip.
    A letter is a garden, # bare shell, + where boards may lie, . the first garden. tools/kiln/sculpts/shell_conch.py has the same."""
    squares, lay = {}, set()
    for line in CONCH.strip("\n").split("\n"):
        y = int(line[:3])
        for i, c in enumerate(line[4:]):
            at = (i - 8, y)
            if c == "+": lay.add(at)
            elif c == "#": squares[at] = None
            elif c not in " .": squares[at] = "conch_%d" % ("ksecbqdgion".index(c) + 1)
    high = dict(zip(["conch_%d" % i for i in range(1, 12)], [10.4, 8.9, 11.0, 11.6, 8.1, 7.3, 6.5, 7.3, 10.4, 8.9, 9.5]))
    sizes = [[1], [1, 2, 3], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5, 6, 7, 8, 9]]
    return squares, high, [["conch_%d" % i for i in s] for s in sizes], lambda x, y: (x, y) in lay


def bowl():
    """A low garden with a high rim round it, open in front. The squares are those of the plan, a row for each from the back (-20)
    and a letter for each garden from x = -13, with a few more where somebody has to pass. The walk up goes by h, i and j at the back
    on the right to k, and from there both ways round on the rim. What stays bare is the inside of the shell, with five pools in it."""
    rows = """
        ..............qqqpp
        ..........rqqqqqqppppp
        ........rrrqqqqqq.ppkk..ooo
        ......rrrr.....qq...kkk.oooo
        .....rrrr.......iii..kkk.ooooo
        ....rrr.........iiii..kk..ooooo
        ...rrr............iii.kkk.oooooo
        ..rrr.............iiijjkk..ooooo
        ..rrr......bbbbbbbhhijjkkknnnoooo
        .rrr.......bbbbbbbhh.jjkkknnnnooo
        .ss........bbbbbbbhh...kkklll..oo
        sss........bbbbbbbbbb.....llll
        sss....bbbbbbbbbbbbbbb.....llllll
        sss....bbbbbbbbbbbbbbbb.gg....llll
        sss....bbbbbbbbbbbbbbbb.gg....llll
        ss.....bbbbbbbbbbbbbbbb..gg.llllll
        ss.....bbbbbbbbbbbbbbbb..gggllllll
        .tt.....cccccccccccddddddggg..llll
        .ttt....cccccccccccddddddggg..mmm
        ..tt.....ccccccccccddddddggg..mmm
        ..tt......cccaaaaaaddddddgg..mmm
        ...t.......ccaaaaaaddddddgg.mmm
        ...........eeaaaaaafffffff..mm
        ..........eeeaaaaaaffffffff
        ..........eeeaaaaaaffffffff
        .............aaaaaa""".split("\n")[1:]
    squares = {}
    for j, row in enumerate(rows):
        for i, c in enumerate(row.strip()):
            if c not in ".a": squares[i - 13, j - 20] = "bowl_%d" % (ord(c) - 97)
    high = dict(zip(["bowl_%d" % i for i in range(1, 20)], [8.5, 9.2, 9.3, 9.9, 10.3, 9.6, 9.2, 9.9, 10.7, 11.5, 11.8, 12.6, 12.6, 13.4, 12.1, 12.7, 12.2, 12.9, 12.2]))
    sizes = [[2], [1, 2, 3], [1, 2, 3, 4, 5, 6, 7], [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 15, 16]]
    rim = lambda x, y: math.hypot((x - 3.8) / 18.0, (y + 6.5) / 14.4) < 1 and y < 3 and math.hypot((x - 3.8) / 15, (y + 6.5) / 11.8) > 1 and y > -19
    return squares, high, [["bowl_%d" % i for i in s] for s in sizes], rim


HORN = """
 -31   .mmm
 -30   .mmmm
 -29   .mmm
 -28    iiiii
 -27   .iiiiii
 -26    iiiiii
 -25    .nnn###
 -24    .nnn####
 -23     dddddddd.
 -22     dddddddd.
 -21     dddddddd.
 -20    .dddddddddd
 -19    .kkkccccccc
 -18    .kkkkccccccll.
 -17    .kkkkccccccll.
 -16     .kkkccccccll.
 -15      kkkccccccll
 -14      .eeebbbbbbbb
 -13       .eeebbbbbbbb.
 -12      .eeeebbbbbbbgg.
 -11      .eeeebbbbbbbggg.
 -10      .eeeebbbbbbbggg.
  -9       .eeebbbbbbbggg.
  -8       .eeegggggggggg.
  -7       .fffffgggggggggg.
  -6       .fffffgggggggggggjj.
  -5      .ffffffgggggggggggjjj.
  -4       .fffffaaaaaaaaaaajjj.
  -3       .fffffaaaaaaaaaaajjj.
  -2       .fffffaaaaaaaaaaajjj.
  -1       .fffffaaaaaaaaaaajjj.
   0        .ffff......hhhhhjj.
   1         .fff......hhhhhjj.
   2           f.......hhhhh..
   3                   hhhh.
"""


def horn():
    """Hills in a row with lower ground between and beside them, going down to the tip. The map is the plan's own, moved so that the
    front garden lies where it has to, with its bare squares given to the garden they lie beside.
    A dot is shell where boards may lie, and # bare shell."""
    squares, round_ = {}, set()
    for row in HORN.strip("\n").split("\n"):
        for i, c in enumerate(row[5:]):
            if c == ".": round_.add((i - 12, int(row[:4])))
            elif c != " ": squares[i - 12, int(row[:4])] = c
    ids = {c: "horn_%d" % (i + 1) for i, c in enumerate("hafgjebkcldnim")}
    high = dict(h=9.7, a=10.2, f=9.3, g=9.6, j=9.0, e=10.0, b=10.7, k=9.5, c=10.0, l=9.6, d=8.8, n=8.2, i=7.6, m=6.9)
    sizes = ["ha", "hafg", "hafgjeb", "hafgjebkcl"]
    return {s: ids.get(c) for s, c in squares.items()}, {ids[c]: high[c] for c in ids}, [[ids[c] for c in s] for s in sizes], lambda x, y: (x, y) in round_


SHELLS = {3: horn, 4: conch, 5: bowl, 6: coil}


def rects(cells):
    """The fewest it finds by always taking the largest that is left."""
    cells, out = set(cells), []
    while cells:
        best = None
        for x, y in cells:
            wide = 99
            for h in range(1, 40):
                if (x, y + h - 1) not in cells: break
                k = 0
                while k < wide and (x + k, y + h - 1) in cells: k += 1
                wide = k
                if best is None or (wide * h, -y, -x) > (best[2] * best[3], -best[1], -best[0]): best = [x, y, wide, h]
        out.append(best)
        cells -= {(best[0] + i, best[1] + j) for i in range(best[2]) for j in range(best[3])}
    return out


def main(n, write):
    squares, high, sizes, round_ = SHELLS[n]()
    squares = {k: v for k, v in squares.items() if k not in FIRST}
    def reached():
        grid = {**{s: 9.7 for s in FIRST}, **{s: high[v] for s, v in squares.items() if v}}
        seen, go = set(), [(0, 5)]
        while go:
            s = go.pop()
            if s in seen: continue
            seen.add(s)
            go += [b for b in ((s[0] + 1, s[1]), (s[0] - 1, s[1]), (s[0], s[1] + 1), (s[0], s[1] - 1)) if b in grid and abs(grid[b] - grid[s]) <= .801]
        return sorted(set(grid) - seen)
    lost = reached()
    print("left out, because nobody could walk there:", lost or "nothing")
    squares = {s: g for s, g in squares.items() if s not in lost}
    parts = {g: [s for s in squares if squares[s] == g] for g in high}
    land = {}
    xs, ys = [s[0] for s in squares], [s[1] for s in squares]
    for y in range(min(ys) - 2, max(ys) + 3):
        for x in range(min(xs) - 2, max(xs) + 3):
            if (x, y) in squares or (x, y) in FIRST or not round_(x, y): continue
            for g in high:
                if any(squares.get(b) == g for b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
                    land.setdefault(g, []).append((x, y))
                    break
    mark = {g: "bcdefghijklmnopqrstuvwxyz"[i] for i, g in enumerate(high)}; lies = {s for v in land.values() for s in v}
    for y in range(min(ys) - 2, 7):
        print("%4d " % y + "".join("A" if (x, y) in FIRST else "+" if (x, y) in lies else " " if (x, y) not in squares else "#" if squares[x, y] is None else mark[squares[x, y]] for x in range(min(xs) - 2, max(xs) + 3)))
    print({mark[g]: (g, len(parts[g]), high[g]) for g in high})
    print("%d squares, %d to lay" % (len(FIRST) + sum(map(len, parts.values())), len(lies)))
    if not write: return
    all_ = json.load(open(FILE)); it = all_[str(n)]
    it = {k: v for k, v in it.items() if k not in ("high", "roll", "parts", "land", "grows")} | {"high": {"terrace_1": 9.7, **high},
        "parts": {g: rects(parts[g]) for g in high}, "land": {g: rects(land[g]) for g in land}, "grows": [["terrace_1"] + s for s in sizes]}
    raw = open(FILE).read(); a = raw.index(' "%d": {' % n); b = raw.index("\n }", a)
    small = [k for k in it if k not in ("parts", "land", "grows", "ways")]
    text = ' "%d": {\n  ' % n + ", ".join(json.dumps(k) + ": " + json.dumps(it[k]) for k in small if k != "high") + ',\n' + ('  "ways": ' + json.dumps(it["ways"]) + ",\n" if "ways" in it else "") + '  "high": ' + json.dumps(it["high"]) + ",\n"
    for k in ("parts", "land"):
        text += '  "%s": {\n' % k + ",\n".join("   %s: %s" % (json.dumps(g), json.dumps(v)) for g, v in it[k].items()) + "\n  },\n"
    open(FILE, "w").write(raw[:a] + text + '  "grows": ' + json.dumps(it["grows"]) + raw[b:])
    json.load(open(FILE))


if __name__ == "__main__":
    main(int(sys.argv[1]), "write" in sys.argv)
