"""The larger shell the giant hermit crab moves into: a body it carries, and one piece under each terrace that goes up and
down with it. In metres where the home is, x and z as in Home.at() and the crab's face towards +z. The body is in the crab's own units (1.5 m
each) and stands at its true height; a piece has the grass of its terrace at y 0. tests/shell_look_test.gd compares BEDS and LAID with the game."""
from clay import *
from clay import _part
from shell import _lip, _throat, _barnacle

BEDS = {1: (0, 0, 6, 6), 2: (0, -4, 7, 4), 3: (-2, -10, 6, 6), 4: (-3, -14, 12, 4), 5: (-7, -10, 5, 6), 6: (7, -10, 5, 6),
        7: (9, -4, 4, 6), 8: (-7, -4, 5, 4), 9: (9, -14, 4, 4), 10: (-7, -14, 4, 4)}  # Content.TERRACE_RECTS
LAID = {1: [(-3, 0, 3, 3), (6, 0, 2, 6)], 2: [(-2, -4, 2, 4), (7, -4, 2, 4)], 3: [(4, -9, 3, 5)]}  # Content.LAND_RECTS
HIGH = {1: 9.7, 2: 10.9, 3: 12.6, 4: 16.6, 5: 13.4, 6: 13.9, 7: 10.5, 8: 10.3, 9: 17.4, 10: 15.2}  # Shell.SECOND
BETWEEN = {3: [(4, -10, 3, 1)], 1: [(8, 0, 1, 2)]}  # Gaps between two grounds, filled with shell.
FOOT = 6.2  # Where a piece ends, inside the body.
GOES = 1.3  # And how much further it reaches, for when its terrace is raised.
CREAM, SECOND, BROAD, NARROW = "f6ead6", "ddcfc0", "b4513f", "4f8d8c"  # The two bands are the colours of the first shell. The game paints them over: Shell.paint
TURN = 3.2 / (2 * np.pi)  # The bands climb by one of themselves on their way round, as on anything that is wound.


def _span(r):
    x, y, w, h = r
    return x - 3.3, x - 3.3 + w, y - 1.7, y - 1.7 + h


def _off(x, z, r, grow=0.0):
    """How far outside this ground, below 0 inside."""
    a, b, c, d = _span(r)
    qx, qz = np.abs(x - (a + b) / 2) - (b - a) / 2 - grow, np.abs(z - (c + d) / 2) - (d - c) / 2 - grow
    return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0)


def _all(x, z, rects):
    return np.min([_off(x, z, r) for r in rects], axis=0)


def _wound(x, down, z):
    """How far down in its whorl a place is, 0 to 3.2. Where the round begins and ends, at the back, it meets itself."""
    a = np.arctan2(x - 1.0, z + 6.0)
    return np.mod(down - TURN * a + .12 * np.sin(a * 5 + 1), 3.2)


def _swells(x, down, z):
    """Whorls are round between their seams."""
    return .46 * np.sin(np.pi * _wound(x, down, z) / 3.2) ** .62


def _bands(p, n, high):
    t = _wound(p[:, 0], high - p[:, 1], p[:, 2]); d = t
    rib = .5 + .5 * np.cos(d * 2 * np.pi / .4)
    c = mix(CREAM, SECOND, .35 * rib + .3 * step(.15, .5, t) * step(2.9, 2.3, t))
    c = mix(c, BROAD, .95 * step(.84, .92, t) * step(1.86, 1.78, t))
    c = mix(c, NARROW, .95 * step(2.24, 2.30, t) * step(2.60, 2.54, t))
    c = mix(c, "b99c8a", .55 * np.maximum(step(.14, .0, t), step(3.06, 3.2, t)))
    return c


def _wet(c, p, high=0.0):
    return mix(c, "5c8f5e", .85 * step(4.0, 1.4, p[:, 1] + high + .7 * noise(p, 2.4, 3)))


def _piece(k):
    own = [BEDS[k]] + LAID.get(k, []) + BETWEEN.get(k, []); others = [r for i in BEDS for r in [BEDS[i]] + LAID.get(i, []) + BETWEEN.get(i, []) if i != k]
    deep = HIGH[k] - FOOT + GOES
    spans = np.array([_span(r) for r in own])
    P = space((spans[:, 0].min() - 3.2, -deep, spans[:, 2].min() - 3.2), (spans[:, 1].max() + 3.2, .4, spans[:, 3].max() + 3.2), .11)
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    q = _all(x[:, 0], z[:, 0], own)[:, None]; away = _all(x[:, 0], z[:, 0], others)[:, None]
    down = -y
    out = .62 + .10 * step(.2, 1.4, down) + .17 * np.maximum(down - .6, 0) ** .9 + _swells(x, down, z) * step(.2, .9, down)
    d = np.maximum((q - out) * .95, y + .34)
    rim = np.hypot(q - .70, y + .10) - .19
    d = melt(d, rim, .30)
    d = np.maximum(d, -deep - y)
    d = carve(d, away - .015, .10)
    if k == 1:
        d = carve(d, 4.52 - z, .12)  # The ladder hangs in front of it.
    flat = _span(BEDS[k])
    def color(p, n):
        return mix(_bands(p, n, 0), CREAM, .9 * step(-.42, -.20, p[:, 1]))
    def hidden(p, n):
        a, b, c, e = flat; m = .75
        return ((p[:, 0] > a + m) & (p[:, 0] < b - m) & (p[:, 2] > c + m) & (p[:, 2] < e - m) & (p[:, 1] > -.6)) | (p[:, 1] < -deep + .12)
    big = sum(r[2] * r[3] for r in own)
    parts = [cast(d, P, tris=int(900 + 14 * big), color=color, stuff="spiral_shell", keep=hidden, paint=.30)]
    return parts + [q for f in GROWS.get(k, []) for q in f()]


def _horn(x, z, tall):
    """As a murex has, bent back a little."""
    o = unit(np.array([x - 1.0, 0, z + 6.0])); at = np.array([x, -1.9, z])
    def shape(u, v):
        a = u * 2 * np.pi; mid = at + o * (np.sin(v * 1.9) * .85)[:, None] + np.array([0, 1, 0]) * (v * (tall + 1.0))[:, None]
        r = .95 * (1 - v) ** .8 * (1 + .05 * np.cos(v * 40)) + .03; s = np.cross([0, 1, 0], o)
        return mid + (o * np.cos(a)[:, None] + s * np.sin(a)[:, None]) * r[:, None]
    return [sheet(shape, 12, 12, lambda u, v, p: mix(mix(CREAM, SECOND, .5 + .5 * np.cos(v * 40)), BROAD, .95 * step(.52, .60, v)), "spiral_shell", wrap=True)]


def _cup(x, y, z, r, tall):
    """A barnacle as large as a hut, to build round."""
    def shape(u, v):
        a = u * 2 * np.pi; i = v / .7
        rr = np.where(v < .7, r * (1.45 - .82 * np.minimum(i, 1) ** .8) * (1 + .06 * np.cos(a * 6) * (1 - .4 * i)), r * .63 * (1 - .5 * (v - .7) / .3))
        yy = np.where(v < .7, tall * np.minimum(i, 1), tall * (1 - .55 * (v - .7) / .3))
        return np.array([x, y, z]) + np.stack([np.cos(a) * rr, yy, np.sin(a) * rr], -1)
    return [sheet(shape, 24, 10, lambda u, v, p: mix(mix("c9bfb4", "f2ead9", step(0, .6, v)), "4d6f78", step(.70, .80, v)), "smooth", wrap=True)]


def _spire():
    """Wound on from the highest ground."""
    axis = unit(np.array([.42, .86, -.30])); e1 = unit(np.cross(axis, [0, 0, -1])); e2 = np.cross(e1, axis)
    foot = np.array([9.4, -3.2, -15.6]); long, turns, growth = 13.5, 5.0, np.log(1.75) / (2 * np.pi)
    def way(v): return -turns * 2 * np.pi * (1 - v)
    def shape(u, v):
        th = way(v); k = np.exp(growth * th); ph = u * 2 * np.pi
        o = e1 * np.cos(th)[:, None] + e2 * np.sin(th)[:, None]; fat = 1 + .02 * np.sin(th * 9)
        return foot + axis * (long * (1 - k))[:, None] + o * (2.1 * k)[:, None] + (o * (np.cos(ph) * 3.1)[:, None] + axis * (np.sin(ph) * 3.3)[:, None]) * (k * fat)[:, None]
    def color(u, v, p):
        o = np.cos(u * 2 * np.pi); up = np.sin(u * 2 * np.pi)
        c = mix(CREAM, SECOND, .5 + .5 * np.sin(way(v) * 4.5))
        c = mix(c, BROAD, .95 * step(.02, .10, up) * step(.72, .64, up) * (o > 0))
        return mix(c, NARROW, .95 * step(-.62, -.56, up) * step(-.28, -.34, up) * (o > 0))
    return [sheet(shape, 24, 84, color, "spiral_shell", wrap=True)]


GROWS = {
    5: [lambda: _horn(-11.0, -7.4, 2.4), lambda: _horn(-11.1, -11.2, 2.9)],
    10: [lambda: _horn(-10.4, -16.2, 3.6), lambda: _horn(-7.0, -16.9, 3.2)],
    4: [lambda: _horn(-2.6, -16.9, 3.4), lambda: _horn(2.6, -16.9, 3.0)],
    7: [lambda: _cup(11.0, -2.6, -3.6, .95, 2.6)],
    8: [lambda: _cup(-11.2, -2.4, -3.4, .8, 2.2)],
    9: [_spire],
}


def shell_two_body():
    every = [r for i in BEDS for r in [BEDS[i]] + LAID.get(i, []) + BETWEEN.get(i, [])]
    P = space((-14.5, .2, -20), (14, 9.6, 5.4), .14)
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    q = _all(x[:, 0], z[:, 0], every)
    from scipy.ndimage import gaussian_filter
    q = gaussian_filter(q, 7)[:, None]  # One round outline about all of it.
    t = np.clip((y - 6.0) / 3.4, 0, 1); u = np.clip((6.0 - y) / 5.6, 0, 1)
    out = 2.0 - 1.9 * t ** 2.2 - 6.5 * u ** 2.6 + _swells(x, 9.0 - y, z)
    d = np.maximum((q - out) * .85, y - 8.9)
    d = np.maximum(d, .5 - y)
    near = step(8.5, 5.5, np.abs(x))
    d = carve(d, (3.75 + 1.2 * (1 - near)) - z, .5)  # Its mouth is flat, and the lip goes round it.
    m = np.hypot(x / 4.75, (y - 4.65) / 3.15)
    d = carve(d, np.maximum((m - 1) * 3.0, -3.6 - z), .3)
    def color(p, n):
        return _wet(_bands(p, n, 9.0), p)
    parts = [cast(d, P, tris=4200, color=color, stuff="spiral_shell", keep=lambda p, n: (p[:, 1] < .66), paint=.30)]
    for each in [_lip(), _throat()]:
        parts.append(moved(each, size=1.5))
    for (at, up, size, big) in [((-12.0, 4.2, -2.6), (-1, .1, .1), .75, True), ((-12.1, 5.1, -3.5), (-1, .3, 0), .5, True), ((-11.9, 3.5, -3.8), (-1, -.1, 0), .42, False),
                                ((11.4, 4.4, -4.2), (1, .1, .1), .7, True), ((11.3, 3.7, -5.3), (1, 0, 0), .45, False)]:
        parts.append(_barnacle(np.array(at), unit(np.array(up, float)), size, big))
    return [moved(p, size=1 / 1.5) for p in parts]


def _named(k):
    def make(): return _piece(k)
    make.__module__ = __name__
    return make


for _k in BEDS: globals()["shell_two_%d" % _k] = _named(_k)
FAR = {"shell_two_%s" % k: (.5, .05, 260) for k in ["body", *BEDS]}  # It is the whole picture, and seen whole only from afar.
