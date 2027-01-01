"""Leaves, petals, grass and what grows."""
from tiles import *


def _scatter(across, down, seed, loose=0.38):
    """Points spread evenly but not in rows, as (u, v), in no order."""
    r = rng(seed)
    x, y = np.meshgrid(np.arange(across), np.arange(down))
    x = (x + 0.5 * (y % 2) + 0.25 + (r.random(x.shape) - 0.5) * 2 * loose) / across
    y = (y + 0.5 + (r.random(x.shape) - 0.5) * 2 * loose) / down
    p = np.stack([x, y], -1).reshape(-1, 2) % 1
    r.shuffle(p)
    return p


def _over(old, new):
    """Lays a whole thing on top of what is there, so that nothing pokes through it."""
    return np.where(np.isfinite(new), new, old)


def _tuft(h, at, long, wide, lean, blades, fan, r, base, rise, round_):
    """A tuft: blades that spread from one foot, the middle one longest and on top. Lengths are parts of the picture,
    heights metres."""
    for i in sorted(range(blades), key=lambda i: -abs(i - (blades - 1) / 2)):
        k = (i / (blades - 1) - 0.5) * 2
        s = long * (1 - 0.34 * k * k) * (0.90 + 0.20 * r.random())
        a = lean + k * fan + r.normal() * 0.05
        w = wide * (0.9 + 0.2 * r.random())
        def one(x, y, a=a, s=s, w=w, k=k):
            p, q = turned(x, y, a)
            t = -q / s
            p = p - k * 0.14 * s * t * t  # They curl outwards a little.
            half = w * np.clip(t + 0.3, 0, 1) ** 0.5 * np.clip(1 - t, 0, 1) ** 0.5 * 1.3 + 1e-9
            d = np.abs(p) / half
            return np.where((t > 0) & (t < 1) & (d < 1), base + rise * t + round_ * np.sqrt(np.clip(1 - d * d, 0, 1)), -np.inf)
        stamp(h, at, s * 1.15, one, _over)


def leaf():
    u, v = grid()
    x = np.abs(u - 0.5) * 2
    # Side veins are cut in pairs from a raised rib and bend towards the tip. Between them the leaf swells.
    t = v * 6.0 - 1.5 * x ** 1.2
    f = np.abs(t - np.round(t)) * 2  # 0 on a vein, 1 half way to the next.
    swell = 1 - np.exp(-(f / 0.22) ** 1.6) * step(1.0, 0.8, x)
    side = 0.030 * swell + 0.010 * f - 0.030 * step(0.26, 0.12, x)
    h = np.maximum(side, 0.050 * np.sqrt(np.clip(1 - (x / 0.11) ** 2, 0, 1)))
    return dict(tile=1.0, whole=True, relief=1.0, pool=0.8, coat=0.475, height=blur(h, 1.3))


def petal():
    u, v = grid()
    x = (u - 0.5) * 2
    # A few broad flutes fan out from a deep foot and fade before a rolled edge.
    r = x / (0.5 + 0.5 * v)
    flute = np.abs(np.sin(r * np.pi * 2.5)) ** 0.7
    flute = 1 + (flute - 1) * step(1.0, 0.6, v)
    h = 0.030 * flute - 0.030 * step(0.45, 0.0, v) + 0.014 * step(0.80, 1.0, np.maximum(np.abs(x), v))
    return dict(tile=1.0, whole=True, relief=0.8, pool=0.45, coat=0.49, height=blur(h, 2))


def leaf_clump():
    r = rng(3)
    h = np.full((N, N), -9.0 - 0.012j)  # The first part says what is on top, the second is the height.
    for at in _scatter(6, 9, 11, 0.24):
        a, s = np.clip(r.normal() * 0.42, -0.7, 0.7), 0.118 + 0.022 * r.random()
        bend, over, lift = np.clip(r.normal() * 0.25, -0.4, 0.4), 0.03 * r.normal(), 0.014 * r.random()
        def one(x, y, a=a, s=s, bend=bend, over=over, lift=lift):
            p, q = turned(x, y, a)
            t = q / s * 0.5 + 0.5  # 0 at the stalk, 1 at the tip, which hangs down over the leaf below.
            p = p - bend * s * (t - 0.4) ** 2
            half = 0.72 * s * np.sin(np.pi * np.clip(t, 0, 1) ** 0.75) ** 0.8 + 1e-9
            d = np.abs(p) / half
            z = t * 4.0 - d * 0.8
            vein = np.exp(-((z - np.round(z)) / 0.11) ** 2) * step(0.1, 0.3, d) * step(1.0, 0.7, d)
            rib = step(0.0065, 0.002, np.abs(p)) * step(0.9, 0.6, t)
            up = lift + 0.034 * np.clip(t, 0, 1) ** 1.5 + 0.016 * np.sqrt(np.clip(1 - d ** 2.2, 0, 1)) - 0.0015 * vein - 0.0035 * rib
            return np.where((t > 0) & (t < 1) & (d < 1), y + over + 1j * up, -99.0)
        stamp(h, at, s * 1.2, one, lambda old, new: np.where(new.real > old.real, new, old))
    return dict(tile=0.95, relief=0.8, pool=0.85, coat=0.44, height=blur(h.imag, 0.8))


def grass():
    r = rng(5)
    h = np.zeros((N, N))
    lean = 0.45 * noise(2, seed=8, octaves=2)
    way = lambda at: lean[int(at[1] * N) % N, int(at[0] * N) % N]
    # A quiet bed of short strokes, and tufts standing on it.
    for at in _scatter(20, 20, 7, 0.3):
        _tuft(h, at, 0.050 + 0.012 * r.random(), 0.0062, way(at) + r.normal() * 0.1, 3, 0.35, r, 0.0, 0.004, 0.003)
    for at in _scatter(8, 10, 6, 0.30):
        _tuft(h, at, 0.078 + 0.024 * r.random(), 0.0075, way(at) + r.normal() * 0.12, 5, 0.55, r, 0.002, 0.014, 0.006)
    return dict(tile=2.2, ground=True, relief=0.9, pool=0.48, coat=0.14, height=blur(h, 0.7))


def moss():
    r = rng(4)
    h = np.zeros((N, N))
    # Round cushions side by side, big ones first and smaller ones in the gaps.
    put = []
    for s0, s1, tries in [(0.062, 0.078, 60), (0.044, 0.060, 500), (0.026, 0.042, 2500)]:
        for i in range(tries):
            at, s = r.random(2), s0 + (s1 - s0) * r.random()
            if all(np.hypot(*((at - b + 0.5) % 1 - 0.5)) > (s + z) * 0.84 for b, z in put):
                put.append((at, s))
    for at, s in put:
        a, k = r.random() * 3.14, 1 + 0.12 * r.random()
        def one(x, y, s=s, a=a, k=k):
            p, q = turned(x, y, a)
            return 0.42 * s * np.clip(1 - np.hypot(p / s, q * k / s) ** 2, 0, 1) ** 0.75
        stamp(h, at, s, one)
    d = Cells(1700, seed=5, even=0.6)
    h += 0.0036 * np.sqrt(np.clip(1 - (d.near / 0.0145) ** 2, 0, 1))
    return dict(tile=1.5, ground=True, relief=1.0, pool=0.5, coat=0.14, height=blur(h, 0.7))


def dry_grass():
    r = rng(15)
    h = np.zeros((N, N))
    lean = 0.5 + 0.6 * noise(2, seed=18, octaves=2)
    way = lambda at: lean[int(at[1] * N) % N, int(at[0] * N) % N]
    for at in _scatter(15, 15, 17, 0.3):
        _tuft(h, at, 0.080 + 0.02 * r.random(), 0.0062, way(at) + r.normal() * 0.1, 3, 0.25, r, 0.0, 0.004, 0.003)
    for at in _scatter(6, 8, 16, 0.34):
        _tuft(h, at, 0.120 + 0.035 * r.random(), 0.0068, way(at) + r.normal() * 0.15, 7, 0.62, r, 0.002, 0.014, 0.006)
    return dict(tile=2.0, ground=True, relief=0.9, pool=0.48, coat=0.14, height=blur(h, 0.7))


def frond():
    u, v = grid()
    x = np.abs(u - 0.5) * 2
    # Leaflets in pairs down a stem, each rounded, creased along its middle and cut from the next.
    t = v * 11 - 2.6 * x ** 1.15
    f = np.abs(t - np.floor(t) - 0.5) * 2
    leaflet = np.sqrt(np.clip(1 - f ** 2.6, 0, 1)) - 0.18 * step(0.25, 0.0, f)
    stem = np.sqrt(np.clip(1 - (x / 0.085) ** 2, 0, 1))
    h = np.maximum(0.030 * leaflet * step(0.04, 0.14, x), 0.042 * stem)
    return dict(tile=1.0, whole=True, relief=0.8, pool=0.6, coat=0.475, height=blur(h, 1.0))



def cactus():
    r = rng(21)
    u, v = grid()
    ribs, rows = 4, 4
    wave = 0.006 * np.sin(v * 2 * np.pi) + 0.004 * np.sin(v * 4 * np.pi + 1)
    f = (u + wave) * ribs
    x = (f - np.floor(f) - 0.5) * 2
    h = 0.020 * np.sqrt(np.clip(1 - np.abs(x) ** 2.2, 0, 1))
    ink = np.zeros((N, N))
    for i in range(ribs):
        for j in range(rows):
            y = (j + 0.5 * (i % 2) + 0.25 + 0.10 * (r.random() - 0.5)) / rows
            at = ((i + 0.5) / ribs - (0.006 * np.sin(y * 2 * np.pi) + 0.004 * np.sin(y * 4 * np.pi + 1)), y)
            turn = r.random() * 6.283
            def pad(x, y):
                return 0.020 + 0.005 * dome(np.hypot(x, y) / 0.021)
            def star(x, y, turn=turn):
                d, a = np.hypot(x, y), np.arctan2(y, x) + turn
                ray = step(1.0, 0.4, np.abs((a / (2 * np.pi) * 6) % 1 - 0.5) * 2 * np.pi / 6 * d / 0.0055) * step(0.056, 0.044, d)
                return np.maximum(step(0.027, 0.018, d), ray)
            stamp(h, at, 0.03, pad)
            stamp(ink, at, 0.06, star)
    return dict(tile=0.38, along=True, relief=0.8, pool=0.6, coat=0.46, ink_color="#f3e6c0", inked=0.85, ink=ink, height=blur(h, 1.0))
