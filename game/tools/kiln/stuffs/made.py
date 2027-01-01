"""Wood, cloth, rope and other things people work with."""
from tiles import *


def _round(d):
    """The top of a rod, 1 along its middle (d = 0) and 0 at its sides (d = 1) and beyond."""
    return np.sqrt(np.clip(1 - d * d, 0, 1))


def _grain(across, seed, bend=0.5, knots=()):
    """Lines cut along the grain: 0 on the flat, 1 at the bottom of a cut. They come and go, and part round knots."""
    u, v = grid()
    f = u * across + bend * noise(2, 1, seed=seed, octaves=2)
    for x, y, push in knots:
        dx, dy = (u - x + 0.5) % 1 - 0.5, (v - y + 0.5) % 1 - 0.5
        r2 = (dx / 0.11) ** 2 + (dy / 0.24) ** 2
        f = f - push * np.tanh(dx / 0.018) * np.exp(-r2) * step(0.5, 0.2, np.abs(dx)) * step(0.5, 0.3, np.abs(dy))
    d = np.abs(f - np.round(f))
    row = np.round(f).astype(int) % across
    r = rng(seed + 50)
    start, much = r.random(across)[row], r.uniform(0.1, 0.5, across)[row]
    come = step(0.0, 0.35, 0.5 + 0.5 * np.cos(2 * np.pi * (v - start)) - much + 0.25)
    wide = (0.045 + 0.055 * come) * across / 10
    return come * np.exp(-(d / wide) ** 2)


def wood():
    cut = _grain(13, 4, 1.2, [(0.28, 0.3, 0.9), (0.77, 0.8, 0.8)])
    h = -0.0045 * cut + 0.001 * noise(5, 1, seed=8, octaves=1)
    return dict(tile=0.7, along=True, relief=0.8, pool=0.5, coat=0.425, height=blur(h, 0.8))


def bark():
    r = rng(5)
    k, m = 7, 3
    at = np.array([((i + 0.5 + r.uniform(-0.4, 0.4)) / k, (j + 0.5 * (i % 2) + r.uniform(-0.38, 0.38)) / m % 1) for i in range(k) for j in range(m)])
    c = Cells(0, points=at, squash=0.30)
    wave = lambda a: warp(a, 0.012 * noise(4, 5, seed=3, octaves=2), 0.0)
    edge = wave(c.edge)
    plate = step(0.0, 0.055, edge)
    crack = _grain(16, 9, 0.8)
    h = 0.013 * plate + 0.006 * step(0.03, 0.10, edge) - 0.004 * crack * plate + 0.004 * wave(c.each(3))
    return dict(tile=0.7, along=True, relief=0.6, pool=0.6, coat=0.275, height=blur(h, 1.0))


def cloth():
    """Twill: each thread goes over two and under two, one step along from its neighbour, so there are no holes."""
    u, v = grid()
    k = 20
    a, b = u * k + 0.12 * noise(4, 3, seed=2, octaves=1), v * k + 0.12 * noise(3, 4, seed=3, octaves=1)
    def thread(across, along, late):
        bow = np.cos(np.pi / 2 * ((along - np.floor(across) - late) % 4 - 1))
        return 0.0045 * bow - 0.0030 * np.abs(2 * (across % 1) - 1) ** 2.4
    h = np.maximum(thread(a, b, 0), thread(b, a, 1))
    return dict(tile=0.5, relief=0.7, pool=0.4, coat=0.13, height=blur(h, 1.2))


def knit():
    k, m = 8, 10
    r = rng(4)
    h = np.zeros((N, N))
    for j in range(m):
        for i in range(k):
            for side in (-1, 1):
                a, w, s = side * (0.50 + 0.05 * r.normal()), 0.036, 0.088
                def one(x, y, a=a, w=w, s=s):
                    p, q = turned(x, y, a)
                    d = np.abs(p) / (w * np.clip(1 - np.abs(q / s) ** 3, 0, 1) + 1e-9)
                    return np.where((np.abs(q) < s) & (d < 1), 0.010 * _round(d) * (1 - 0.35 * (q / s) ** 2) + 0.004 * (q / s), -np.inf)
                stamp(h, ((i + 0.5 + side * 0.245) / k, (j + 0.5) / m), 0.1, one)
    return dict(tile=0.4, relief=0.6, pool=0.5, coat=0.13, height=blur(h, 1.4))


def wicker():
    u, v = grid()
    k, m = 8, 12
    a, b = u * k, v * m + 0.10 * noise(4, 3, seed=2, octaves=1)
    row = np.floor(b).astype(int) % m
    size = rng(3).uniform(0.88, 1.0, m)[row]
    wave = np.cos(np.pi * (a + row))
    y = (2 * (b % 1) - 1) / size
    weaver = 0.011 * _round(y) + 0.008 * wave - 0.0016 * np.exp(-(y / 0.13) ** 2)
    stake = 0.010 * _round((2 * ((a + 0.5) % 1) - 1) / 0.42) - 0.001
    h = np.maximum(np.maximum(np.where(np.abs(y) < 1, weaver, -1), stake), -0.004)
    return dict(tile=0.45, relief=0.65, pool=0.6, coat=0.35, height=blur(h, 1.2))


def rope():
    u, v = grid()
    t = u * 3 + v * 5
    x = 2 * (t % 1) - 1
    yarn = np.cos(2 * np.pi * (u * 12 - v * 4 + 0.25 * x))
    top = _round(x * 0.98)
    h = 0.016 * top + 0.0007 * yarn * step(0.1, 0.6, top)
    return dict(tile=0.2, along=True, relief=0.7, pool=0.95, coat=0.2, height=blur(h, 1.4))


def hair():
    r = rng(6)
    h = np.full((N, N), 0.0)
    for i in range(56):
        w, s, a = r.uniform(0.06, 0.095), r.uniform(0.36, 0.49), r.normal() * 0.05
        up, bow, comb = r.random() * 0.010, r.uniform(-1, 1) * 0.03, r.integers(2, 4)
        def one(x, y, w=w, s=s, a=a, up=up, bow=bow, comb=comb):
            p, q = turned(x, y, a)
            t = q / s
            p = p - bow * np.sin(t * 2.6)
            d = p / (w * np.clip(1 - np.abs(t) ** 2.2, 0, 1) + 1e-9)
            return np.where((np.abs(t) < 1) & (np.abs(d) < 1), up + 0.018 * _round(d) + 0.0010 * np.cos(d * np.pi * comb) - 0.004 * t * t, -np.inf)
        stamp(h, r.random(2), (0.16, s), one)
    return dict(tile=0.42, along=True, relief=0.65, pool=0.6, coat=0.48, height=blur(h, 1.0))


def _straws(count, seed, w, s, lean, deep):
    r = rng(seed)
    h = np.full((N, N), -0.004)
    for i in range(count):
        a, l, k, up = r.normal() * lean, s * r.uniform(0.7, 1.2), w * r.uniform(0.8, 1.2), deep * i / count
        def one(x, y, a=a, l=l, k=k, up=up):
            p, q = turned(x, y, a)
            return np.where((np.abs(q) < l) & (np.abs(p) < k), up + 0.009 * _round(p / k), -np.inf)
        stamp(h, r.random(2), (l * abs(np.sin(a)) + k * 1.5, l), one)
    return h


def straw():
    return dict(tile=0.6, along=True, relief=0.6, pool=0.6, coat=0.225, height=blur(_straws(260, 7, 0.0165, 0.24, 0.13, 0.014), 1.0))


def thatch():
    """Three courses of reed, each hanging over the one below. The picture's down is the roof's down."""
    r = rng(8)
    h = np.full((N, N), -0.03)
    for j in (2, 1, 0):
        for i in range(3 * 40):
            w, end, a = r.uniform(0.012, 0.018), r.normal() * 0.020, r.normal() * 0.05
            up = r.random() * 0.006
            def one(x, y, w=w, end=end, a=a, up=up):
                p, q = turned(x, y, a)
                t = (q - end) / 0.21 + 0.5  # 0 where it goes under the course above, 1 at its cut end.
                return np.where((t < 1) & (t > -0.2) & (np.abs(p) < w), up + 0.007 * _round(p / w) + 0.030 * (t - 0.5), -np.inf)
            stamp(h, ((i % 40 + r.random()) / 40, (j + 0.5) / 3), (0.05, 0.25), one)
    return dict(tile=0.9, relief=0.6, pool=0.55, coat=0.2, height=blur(h, 1.0))


def _slabs(across, down, gap, soft, stagger, seed, tile, tilt):
    """Flat pieces in rows with a gap between: their height from 0 to 1, a number for each, and x and y on each in metres."""
    u, v = grid()
    r = rng(seed)
    bend = 0.0025
    u, v = u + bend * noise(5, seed=seed, octaves=1), v + bend * noise(5, seed=seed + 1, octaves=1)
    row = np.floor(v * down).astype(int) % down
    a = u * across + stagger * (row % 2)
    x, y = ((a % 1) - 0.5) * tile / across, ((v * down % 1) - 0.5) * tile / down
    which = row * across + np.floor(a).astype(int) % across
    n = across * down
    wide, high = tile / across / 2 - gap / 2, tile / down / 2 - gap / 2
    round_ = min(wide, high) * 0.22
    qx, qy = np.abs(x) - wide + round_, np.abs(y) - high + round_
    out = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - round_
    lean = (r.uniform(-1, 1, n)[which] * x / wide + r.uniform(-1, 1, n)[which] * y / high) * tilt
    return step(0, -soft, out), which, lean, n


def brick():
    up, which, lean, n = _slabs(4, 10, 0.013, 0.013, 0.5, 3, 1.0, 0.0012)
    h = up * (0.014 + 0.004 * rng(5).random(n)[which] + lean) + 0.0012 * noise(12, seed=6, octaves=1) * up
    return dict(tile=1.0, relief=0.7, pool=0.5, coat=0.29, ink=1 - up, ink_color="#e0c8a4", inked=0.32, height=blur(h, 0.8))



def glazed_brick():
    return dict(brick(), picture="brick", relief=0.45, pool=0.42, coat=1.1, ink_color="#efe2c4", inked=0.5)


def tiles():
    up, which, lean, n = _slabs(4, 4, 0.014, 0.018, 0.0, 4, 1.1, 0.0022)
    h = up * (0.012 + 0.0035 * rng(6).random(n)[which] + lean)
    return dict(tile=1.1, ground=True, relief=0.8, pool=0.45, coat=0.675, height=blur(h, 0.8))


def plaster():
    r = rng(9)
    h = np.zeros((N, N))
    for i in range(75):  # Each sweep of the trowel lays a flat fan and leaves a lip at its outer edge.
        a, R, w = r.uniform(-0.9, 0.9) + np.pi * r.integers(2), r.uniform(0.16, 0.26), r.uniform(0.07, 0.10)
        x, y = np.meshgrid((np.arange(N) + 0.5) / N, (np.arange(N) + 0.5) / N)
        cx, cy = r.random(2)
        x, y = (x - cx + 0.5) % 1 - 0.5, (y - cy + 0.5) % 1 - 0.5
        p, q = turned(x, y, a)
        d = np.hypot(p, q + R) - R
        inside = step(1.0, 0.75, np.abs(p) / 0.15) * step(0.02, 0.08, q + R) * step(w, w - 0.012, d) * step(-w, -w * 0.4, d)
        h = h * (1 - inside) + inside * (0.0045 * d / w + 0.001 * r.random() + 0.0012 * np.exp(-((d - w + 0.018) / 0.008) ** 2))
    return dict(tile=1.2, relief=0.95, pool=0.3, coat=0.225, height=blur(h, 1.0))


def boards():
    u, v = grid()
    k = 4
    r = rng(12)
    a = u * k + 0.03 * noise(3, 1, seed=3, octaves=1)
    i = np.floor(a).astype(int) % k
    x = np.abs(a % 1 - 0.5) * 2
    joint = np.abs((v - (np.array([0.15, 0.62, 0.38, 0.86]))[i] + 0.5) % 1 - 0.5)
    up = step(0.97, 0.86, x) * step(0.003, 0.012, joint)
    cut = np.stack([_grain(14, 20 + j, 0.7) for j in range(k)])
    cut = np.take_along_axis(cut, i[None], 0)[0]
    h = up * (0.012 + 0.004 * r.permutation(k)[i] / k + 0.002 * (r.uniform(-1, 1, k)[i]) * (a % 1 - 0.5)) - 0.0028 * cut * up
    return dict(tile=0.64, along=True, relief=0.75, pool=0.5, coat=0.4, height=blur(h, 0.8))


def brass():
    c = Cells(72, seed=7, even=0.62)
    d = c.near * 0.5
    h = 5.0 * d ** 2
    return dict(tile=0.5, relief=0.8, pool=0.16, coat=1.2, height=blur(h, 1.5))


# --- Yarns and stitches of what is knitted by hand (data/knitting.json) ---


def tweed_knit():
    """Wool with flecks of other wool spun in."""
    d = knit()
    r = rng(41)
    ink = np.zeros((N, N))
    for _ in range(150):
        a, w, s = r.uniform(-1.2, 1.2), r.uniform(0.006, 0.010), r.uniform(0.010, 0.022)

        def one(x, y, a=a, w=w, s=s):
            p, q = turned(x, y, a)
            return np.where((p / w) ** 2 + (q / s) ** 2 < 1, 1.0, -np.inf)
        stamp(ink, (r.random(), r.random()), 0.03, one)
    return d | dict(ink=blur(np.maximum(ink, 0), 1.0), ink_color="#fbeecb", inked=0.75)


def cable_knit():
    """Two ropes that cross and cross again, with a field of small stitches between."""
    u, v = grid()
    h = 0.3 * knit()["height"]
    for middle in (0.25, 0.75):
        for strand in (0.0, 0.5):
            turn = 2 * np.pi * (2 * v + strand)
            x = middle + 0.070 * np.sin(turn)
            d = np.abs(u - x) / 0.062
            ribs = 0.0016 * np.cos(2 * np.pi * 20 * (v + 1.6 * (u - x)))
            h = np.maximum(h, np.where(d < 1, 0.026 * np.sqrt(np.clip(1 - d ** 2, 0, 1)) + 0.010 * np.cos(turn) + ribs, -np.inf))
        for side in (-0.165, 0.165):
            d = np.abs(u - middle - side) / 0.022
            h = np.maximum(h, np.where(d < 1, 0.012 * np.sqrt(np.clip(1 - d ** 2, 0, 1)), -np.inf))
    return dict(tile=0.4, relief=0.75, pool=0.75, coat=0.13, height=blur(h, 1.6))


def lace_knit():
    """Leaves with rows of small holes along them."""
    u, v = grid()
    d = knit()
    ink = np.zeros((N, N))
    k, m = 4, 3
    for j in range(m):
        for i in range(k):
            for side in (-1, 1):
                for n in range(5):
                    t = n / 5
                    at = ((i + 0.5 + 0.5 * (j % 2) + side * 0.40 * np.sin(np.pi * (t * 0.9 + 0.08))) / k, (j + t) / m)
                    stamp(ink, at, 0.05, lambda x, y: np.where((x / 0.015) ** 2 + (y / 0.018) ** 2 < 1, 1.0, -np.inf))
    ink = blur(np.maximum(ink, 0), 1.6)
    return d | dict(height=blur(0.6 * d["height"] - 0.016 * ink, 1.0), relief=0.7, ink=ink, ink_color="#3b2c33", inked=0.62)


def two_colour_knit():
    """Bands of small figures in a pale wool, stitch by stitch, as on a patterned jumper."""
    figures = ["X.......X.......", ".X.....X.X.....X", "..X...X...X...X.", "...X.X.....X.X..", "....X.......X...", "................",
               "X.X.X.X.X.X.X.X.", "................", "....X.......X...", "...XXX.....XXX..", "..XX.XX...XX.XX.", ".XX...XX.XX...XX",
               "..XX.XX...XX.XX.", "...XXX.....XXX..", "....X.......X...", "................", ".X.X.X.X.X.X.X.X", "................", "................", "................"]
    d = knit()
    u, v = grid()
    m, k = len(figures), len(figures[0])
    row = np.floor(v * m + 0.35 * np.abs(((u * k) % 1) - 0.5)).astype(int) % m
    across = np.floor(u * k).astype(int) % k
    marks = np.array([[c == "X" for c in line] for line in figures], float)
    small = knit()["height"]
    return dict(tile=0.4, relief=0.6, pool=0.5, coat=0.13, height=small, ink=blur(marks[row, across], 1.2), ink_color="#f6ecd6", inked=0.95)


def cotton_knit():
    return knit() | dict(picture="knit", relief=0.85, pool=0.75, coat=0.10)


def merino_knit():
    return knit() | dict(picture="knit", relief=0.34, pool=0.3, coat=0.30)


def alpaca_knit():
    return dict(tile=0.30, relief=0.42, pool=0.35, coat=0.22, picture="fur", height=np.zeros((N, N)), along=True)


def silk_knit():
    return knit() | dict(picture="knit", relief=0.42, pool=0.55, coat=1.05)
