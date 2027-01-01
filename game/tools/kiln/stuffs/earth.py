"""Stone, sand, soil and shells."""
from tiles import *


def _lines(around, seed, wide=0.25, turn=None, lean=0.0, rounds=40, sharp=2.5):
    """Lines that wander, fork and join, as wind draws in sand: -1 in the furrows, 1 on the ridges. `around` is how many
    cross the picture. With `turn` (radians) they mostly lie level, within that much. Without it they go every way."""
    f = np.fft.fftfreq(N, 1 / N)
    kx, ky = np.meshgrid(f, f)
    k = np.hypot(kx, ky)
    keep = np.exp(-((k - around) / (around * wide)) ** 2)
    if turn is not None:
        a = np.arctan2(kx, ky) - lean
        a = (a + np.pi / 2) % np.pi - np.pi / 2
        keep = keep * np.exp(-(a / turn) ** 2)
    x = rng(seed).normal(size=(N, N))
    for _ in range(rounds):
        x = np.fft.ifft2(np.fft.fft2(x) * keep).real
        x = np.tanh(sharp * x / x.std())
    x = np.fft.ifft2(np.fft.fft2(x) * keep).real
    return x / np.percentile(np.abs(x), 97)


def _scatter(count, apart, seed, room=1.0):
    """Points no nearer to each other than `apart` (a number, or one for each point, largest first)."""
    r = rng(seed)
    apart = np.broadcast_to(apart, count)
    at, size = np.zeros((0, 2)), np.zeros(0)
    for s in apart:
        for _ in range(60):
            p = r.random(2)
            d = np.abs(at - p); d = np.minimum(d, 1 - d)
            if not len(at) or (np.hypot(d[:, 0], d[:, 1]) > (size + s) * 0.5 * room).all():
                at, size = np.vstack([at, p]), np.append(size, s)
                break
    return at, size


def _planes(points, seed, tilt, bow):
    """Cuts of a chisel, nearly flat, that meet in straight edges: one for each point. `bow` is how hollow each is and
    `tilt` how far it tips. Keep tilt under a quarter of bow, or they no longer meet at the edges of the picture."""
    r = rng(seed)
    u, v = grid()
    best = np.full((N, N), np.inf)
    lean = np.clip(r.normal(size=(len(points), 2)), -1.6, 1.6) * tilt
    for p, tip in zip(points, lean):
        x, y = (u - p[0] + 0.5) % 1 - 0.5, (v - p[1] + 0.5) % 1 - 0.5
        best = np.minimum(best, bow * (x * x + y * y) + tip[0] * x + tip[1] * y)
    return best


def _pebbles(at, size, seed, long=(1.0, 1.5), square=2.0, flat=0.6):
    """Pebbles lying together. Gives height in parts of the picture, and a number from 0 to 1 for each pebble."""
    r = rng(seed)
    h, who = np.zeros((N, N)), np.zeros((N, N))
    for p, s in zip(at, size):
        a, k, one, e, q = r.random() * np.pi, r.uniform(*long), r.random(), square + r.random() * 0.8, r.normal(size=2) * 0.12
        half = s * 0.5
        new = np.full((N, N), -np.inf)
        def shape(x, y):
            m, n = turned(x, y, a)
            m, n = m / (half * k ** 0.5), n / (half / k ** 0.5)
            n = n * (1 + q[0] * m)
            d = (np.abs(m) ** e + np.abs(n) ** e) ** (1 / e)
            return np.where(d < 1, half * flat * (1 - np.clip(d, 0, 1) ** 2.6) ** 0.6 * (1 + q[1] * m), -np.inf)
        stamp(new, p, half * 1.7, shape)
        who = np.where(new > h, one, who); h = np.maximum(h, new)
    return h, who


def stone():
    # One stone, dressed with a chisel: broad flat cuts that meet in soft edges.
    at, _ = _scatter(22, 0.18, 3)
    h = _planes(at, 5, 0.14, 0.75)
    return dict(tile=1.0, relief=0.95, pool=0.25, coat=0.41, height=blur(h, 1.8))


def rock():
    # Beds of stone laid down one on another, thick and thin. Each leans out over the one below, and some thin away to
    # nothing.
    u, v = grid()
    thick = np.array([1.7, 0.7, 1.2, 2.0, 0.6, 1.4, 0.8, 1.8])
    many = len(thick)
    top = np.concatenate([[0], np.cumsum(thick / thick.sum())])
    wave = 0.030 * noise(2, 1, seed=5, octaves=2)[0]
    line = np.array([top[i] + wave + 0.030 * noise(2, 1, seed=40 + i, octaves=3)[0] for i in range(many)])
    line[1] = line[2] - np.clip(line[2] - line[1] - 0.030, 0, 1); line[4] = line[5] - np.clip(line[5] - line[4] - 0.022, 0, 1)
    line = np.maximum.accumulate(line, 0)
    line = np.vstack([line, np.maximum(line[0] + 1, line[-1])])
    r = rng(6)
    outs = np.array([0.4, -0.7, 0.2, 0.9, -0.8, 0.5, -0.3, 0.0])
    h = np.zeros((N, N))
    w = (v - line[0]) % 1 + line[0]
    for i in range(many):
        tall = np.maximum(line[i + 1] - line[i], 1e-4)
        t = (w - line[i]) / tall
        down = (1 - t) * tall  # How far above its lower lip.
        knots = np.sort((np.arange(5) + r.uniform(0.1, 0.9, 5)) / 5)  # Its face is broken in flat pieces, side by side.
        face = np.interp(u[0], knots, r.uniform(-1, 1, 5), period=1) * 0.022
        bed = 0.012 * outs[i] + face + 0.030 * t - 0.020 * step(0.018, 0.0, t * tall) - 0.010 * step(0.012, 0.0, down)
        if thick[i] > 1.1:  # A fine seam runs along part of the thick ones.
            seam = r.uniform(0.35, 0.65) + 0.10 * noise(3, 1, seed=90 + i, octaves=2)[9]
            part = step(0.25, 0.05, np.abs((u - r.random() + 0.5) % 1 - 0.5))
            bed = bed - 0.010 * part * step(0.008, 0.0, np.abs(t - seam) * tall)
        h = np.where((w >= line[i]) & (w < line[i + 1]), bed, h)
    return dict(tile=2.8, relief=0.9, pool=0.4, coat=0.34, height=blur(h, 1.5))


def shingle():
    # Sea-worn pebbles, lying close.
    r = rng(4)
    size = np.sort(np.concatenate([r.uniform(0.062, 0.082, 130), r.uniform(0.042, 0.058, 200), r.uniform(0.026, 0.036, 260)]))[::-1]
    at, size = _scatter(len(size), size, 5, 0.92)
    h, who = _pebbles(at, size, 6, long=(1.0, 1.35), flat=0.8)
    h = np.sqrt(h) * 0.16
    pale = step(0.45, 1.0, who) * step(0.012, 0.022, h)
    return dict(tile=2.0, ground=True, relief=0.5, pool=0.45, coat=0.375, height=blur(h, 1.0) * 2.0, ink=pale, ink_color="#f4ead6", inked=0.35)


def _ripples(around, seed, lean):
    a = _lines(around, seed, wide=0.2, turn=0.5, rounds=14)
    a = a / np.sqrt(blur(a * a, N / around * 0.8) + 0.02)  # Even all over, also where two lines join.
    a = warp(a, 0.02 * noise(2, seed=seed + 1, octaves=1), 0.03 * noise(2, seed=seed + 2, octaves=2))
    return warp(a / 1.4, 0 * a, lean * np.clip(a, -1, 1) / around)  # The lee side is steeper.


def sand():
    a = _ripples(20, 3, 0.10)
    h = 0.0065 * a
    at, _ = _scatter(46, 0.09, 21)
    crumbs = np.zeros((N, N)); r = rng(5)
    for p in at:
        s = r.uniform(0.0022, 0.0042)
        stamp(crumbs, p, s * 2, lambda x, y: step(1.2, 0.7, np.hypot(x, y) / s))
    return dict(tile=2.6, ground=True, relief=1.0, pool=0.2, coat=0.12, height=h + 0.003 * crumbs, ink=crumbs, ink_color="#fff2d8", inked=0.6)


def wet_sand():
    # The same ripples, so that they run on past the tide line, smoothed by the sea and shining.
    a = blur(_ripples(20, 3, 0.10), 3)
    return dict(tile=2.6, ground=True, relief=0.28, pool=0.22, coat=0.55, height=0.0075 * a)


def soil():
    # Turned earth: crumbs and small clods.
    r = rng(14)
    size = np.sort(np.concatenate([r.uniform(0.036, 0.050, 240), r.uniform(0.022, 0.034, 500), r.uniform(0.013, 0.019, 900)]))[::-1]
    at, size = _scatter(len(size), size, 15, 0.86)
    h, who = _pebbles(at, size, 16, long=(1.0, 1.25), square=1.6, flat=0.8)
    h = np.sqrt(h) * 0.13 + 0.004 * who * (h > 0)
    return dict(tile=1.4, ground=True, relief=0.7, pool=0.4, coat=0.14, height=blur(h, 0.9) * 1.4)


def spiral_shell():
    # Rounded cords that wind round it, crossed by fine lines of growth.
    u, v = grid()
    p = v * 9 + 0.10 * noise(2, 3, seed=2, octaves=2)
    t = p % 1
    cord = np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1))
    q = u * 26 + 0.35 * np.sin(t * np.pi) + 0.25 * noise(4, 9, seed=3, octaves=1)
    rib = 0.5 + 0.5 * np.cos(q * 2 * np.pi)
    h = 0.010 * cord + 0.0022 * rib * cord
    return dict(tile=0.5, relief=0.7, pool=0.4, coat=0.67, height=blur(h, 1.2))


def coral():
    # Brain coral: round ridges that wander, with furrows between.
    a = _lines(9, 8, wide=0.3, rounds=10)
    return dict(tile=0.45, relief=0.7, pool=0.5, coat=0.36, height=0.010 * step(-0.9, 0.7, a))


def ice():
    # Broken in clean planes, with a few white cracks inside.
    at, _ = _scatter(12, 0.24, 4)
    h = _planes(at, 6, 0.16, 0.65)
    r = rng(3)
    crack = np.zeros((N, N))
    for p in _scatter(5, 0.35, 9)[0]:
        a = r.random() * np.pi
        for _ in range(3):
            long, b = r.uniform(0.05, 0.10), a + r.uniform(-0.35, 0.35)
            to = p + np.array([np.cos(b), np.sin(b)]) * long
            def line(x, y):
                s, t = turned(x, y, b)
                return step(0.006, 0.001, np.abs(t)) * step(long, long * 0.6, np.abs(s))
            stamp(crack, (p + to) / 2, long * 1.2, line)
            p, a = to, b
    return dict(tile=1.6, relief=0.7, pool=0.3, coat=1.2, height=blur(h, 1.0) * 1.8, ink=crack, ink_color="#ffffff", inked=0.45)
