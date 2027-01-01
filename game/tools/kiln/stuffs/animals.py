"""Fur, feathers, scales and shells of living things. What lies along a body has its roots at the top and its tips below."""
from tiles import *


def _lapped(across, down, shape, seed=1, wild=0.0, over=1.0, lift=0.010, size=0.15, reach=(1.1, 1.5), lean=0.0):
    """Rows that hang over one another like roof tiles. `shape(x, t, r)` gives the height of one, from x of -1 to 1 across and t of 0
    at the root to 1 at the tip, or -inf outside it; r is a few random numbers of its own. `over` is how many rows one
    covers, `lift` how far its tip stands above its root, `wild` how far each may stray."""
    h = np.full((N, N), -np.inf)
    r = rng(seed)
    for j in range(down):
        for i in range(across):
            own = r.random(8)
            k = 1 + size * (own[0] * 2 - 1)
            a = lean * (own[1] * 2 - 1)
            at = (i + 0.5 * (j % 2) + 0.25 + wild * (own[2] - 0.5)) / across, (j + 0.5 + wild * (own[3] - 0.5)) / down
            wide, high = 0.5 / across * k, 0.5 * (1 + over) / down * k
            def one(x, y):
                p, q = turned(x, y, a)
                t = q / high * 0.5 + 0.5
                got = shape(p / wide, np.clip(t, 0, 1), own)
                return np.where((t > 0) & (t < 1), got + lift * t, -np.inf)
            stamp(h, at, (wide * reach[0] + high * abs(np.sin(lean)), high * reach[1]), one)
    return np.where(np.isfinite(h), h, h[np.isfinite(h)].min())


def fur():  # Locks, each pressed with two or three strokes of the tool.
    def one(x, t, r):
        x = x + (r[4] - 0.5) * 0.9 * t ** 2
        w = 1.15 * np.sqrt(np.clip(1 - t, 0, 1)) * step(-0.25, 0.3, t) + 1e-6
        d = x / w
        strand = np.cos(d * np.pi * (2.6 + r[5]))
        return np.where(np.abs(d) < 1, 0.006 * np.sqrt(np.clip(1 - d ** 2, 0, 1)) + 0.0012 * strand, -np.inf)
    h = _lapped(7, 5, one, seed=5, wild=0.45, over=1.3, lift=0.012, size=0.2, reach=(1.5, 1.05), lean=0.22)
    return dict(tile=0.42, along=True, relief=0.6, pool=0.55, coat=0.2, height=blur(h, 1.2))


def feather():  # Plump round tips, each standing clear of the next, with one stroke for the quill. Anything finer reads as creases.
    def one(x, t, r):
        end = np.clip((t - 0.50) / 0.50, 0, 1)
        d = np.hypot(x / 1.08, end)
        quill = np.exp(-(x / 0.10) ** 2) * step(0.95, 0.7, t)
        return np.where(d < 1, 0.0085 * (1 - d ** 4) ** 0.6 - 0.0016 * quill, -np.inf)
    h = _lapped(6, 6, one, seed=7, wild=0.06, over=0.85, lift=0.016, size=0.04, reach=(1.2, 1.05), lean=0.04)
    return dict(tile=0.36, along=True, relief=0.85, pool=0.8, coat=0.35, height=blur(h, 1.1))


def scale():
    def one(x, t, r):
        d = np.hypot(x / 1.08, np.clip((t - 0.45) / 0.55, 0, 1))
        return np.where(d < 1, 0.009 * np.sqrt(np.clip(1 - d ** 2, 0, 1)), -np.inf)
    h = _lapped(9, 12, one, seed=3, wild=0.06, over=0.8, lift=0.010, size=0.05, reach=(1.2, 1.05))
    return dict(tile=0.36, along=True, relief=0.9, pool=0.8, coat=0.7, height=blur(h, 1.2))


def wet_skin():  # A frog's back: smooth, with low rounded warts of all sizes here and there.
    r = rng(4)
    h = np.zeros((N, N))
    placed = []
    for s in np.linspace(0.080, 0.018, 24):
        for _ in range(40):
            p = r.random(2)
            if all(np.hypot(*((p - q + 0.5) % 1 - 0.5)) > (s + z) * 1.1 for q, z in placed):
                break
        else:
            continue
        placed.append((p, s))
        stamp(h, p, s, lambda x, y: np.where(np.hypot(x, y) < s, s * 0.085 * (0.5 + 0.5 * np.cos(np.pi * np.hypot(x, y) / s)), -np.inf))
    h = h + 0.0006 * noise(2, seed=2, octaves=2)
    return dict(tile=0.5, relief=0.5, pool=0.24, coat=0.925, height=h)


def crab_shell():  # Low bumps in loose drifts, largest in the middle of a drift, and calm glaze between.
    r = rng(12)
    drift = noise(3, seed=26, octaves=2)
    swell = noise(2, seed=2, octaves=2)
    h = np.zeros((N, N))
    placed = np.zeros((0, 3))
    for s in np.linspace(0.031, 0.009, 2200):
        p = r.random(2)
        here = drift[int(p[1] * N), int(p[0] * N)]
        near = min((here - 0.08) / 0.30, 1)  # 1 in the middle of a drift.
        if near < 0 or s > 0.009 + 0.024 * near:
            continue
        if len(placed) and (np.hypot(*((placed[:, :2] - p + 0.5) % 1 - 0.5).T) < (placed[:, 2] + s) * 1.02).any():
            continue
        placed = np.vstack([placed, [*p, s]])
        k, a = 1 + 0.25 * r.random(), r.random() * np.pi
        def bump(x, y):
            m, q = turned(x, y, a)
            d = np.hypot(m, q * k) / s
            return s * 0.24 * np.clip(1 - d ** 2, 0, 1) ** 1.2
        stamp(h, p, s * 1.1, bump)
    foot = blur((h > 0).astype(float), 5)  # Glaze lies a little deeper round the foot of each.
    h = blur(h, 1.0) - 0.0012 * foot * (h <= 0) + 0.0006 * swell
    return dict(tile=1.25, relief=0.32, pool=0.26, coat=0.7, height=h)


def wing():  # Veins that fan out from the root and fork, and a dark scalloped rim.
    u, v = grid()
    x, y = (u - 0.5) * 2, v
    lines = np.zeros((N, N))
    count = 3
    a = x * (count / 2)  # Veins run at whole numbers and a half; those between them begin further out.
    main = np.abs(a - np.round(a)) / (count / 2)
    fork = np.abs(a - np.floor(a) - 0.5) / (count / 2)
    lines = np.maximum(step(0.035, 0.015, main), step(0.030, 0.012, fork) * step(0.50, 0.56, y))
    bow = y - 0.52 + 0.10 * np.cos(a * 2 * np.pi)
    lines = np.maximum(lines, step(0.016, 0.006, np.abs(bow)))
    rim = step(0.0, 0.02, y - 0.86 + 0.03 * np.cos(a * 4 * np.pi))
    side = step(0.90, 0.94, np.abs(x))
    spot = np.hypot((np.abs(a * 2 - np.round(a * 2))) / 2.6, (y - 0.935) / 0.35) / 0.075
    ink = np.maximum(lines, np.maximum(rim, side)) * (1 - step(1.15, 0.85, spot))
    return dict(tile=1.0, whole=True, relief=0.6, pool=0.4, coat=0.775, height=0.010 * blur(lines, 3), ink=ink, ink_color="#2b2430", inked=0.85)


def spines():  # Stout spines lying back over one another.
    def one(x, t, r):
        x = x + (r[4] - 0.5) * 0.4 * t
        w = 0.80 * (1 - t) ** 0.8 * step(-0.12, 0.40, t) + 1e-6
        d = np.abs(x) / w
        return np.where(d < 1, 0.014 * np.sqrt(np.clip(1 - d ** 2, 0, 1)) * (1 - 0.4 * t) * step(-0.1, 0.35, t) + r[5] * 0.004, -np.inf)
    h = _lapped(6, 4, one, seed=11, wild=0.45, over=1.7, lift=0.026, size=0.18, reach=(1.4, 1.05), lean=0.16)
    low, high = np.percentile(h, [3, 60])
    dark = step(low + 0.30 * (high - low), low, h)  # Deep between them.
    return dict(tile=0.36, along=True, relief=0.6, pool=0.5, coat=0.51, height=blur(h, 1.0), ink=blur(dark, 1.0), ink_color="#33241c", inked=0.6)


def cone_scale():  # Thick plates with a blunt keel and a turned-up lip.
    def one(x, t, r):
        w = 1.18 * np.clip((1 - t) / 0.55, 0, 1) ** 0.62 + 1e-6
        d = np.abs(x) / w
        knob = np.exp(-((x / 0.42) ** 2 + ((t - 0.74) / 0.16) ** 2))
        return np.where(d < 1, 0.012 * (1 - d ** 2.5) + 0.006 * knob + 0.003 * (1 - np.abs(x)), -np.inf)
    h = _lapped(6, 7, one, seed=13, wild=0.12, over=0.9, lift=0.014, size=0.07, reach=(1.25, 1.05), lean=0.06)
    return dict(tile=0.36, along=True, relief=0.6, pool=0.5, coat=0.485, height=blur(h, 1.4))


def turtle_plate():  # Six-sided plates, each stepped up in growth rings to a low crown.
    c = Cells(16, seed=6, even=0.80, squash=1.15)
    e = c.edge * np.sqrt(c.count)
    k = e * 3.6 + 0.10 * noise(3, seed=8, octaves=2)
    ring = np.floor(k) + step(0.0, 0.45, k - np.floor(k))
    h = 0.0035 * np.minimum(ring, 4) + 0.006 * step(0.0, 0.10, e)
    return dict(tile=0.62, relief=0.6, pool=0.45, coat=0.75, height=blur(h, 2.0))


def beetle():  # A hard wing case with fine engraved lines down it.
    u, v = grid()
    w = u * 8 + 0.10 * noise(2, 1, seed=3, octaves=1)
    d = np.abs(w - np.round(w))
    h = -0.0011 * step(0.13, 0.0, d) + 0.0008 * np.sqrt(np.clip(2 * d, 0, 1))
    return dict(tile=0.24, along=True, relief=0.6, pool=0.30, coat=1.3, height=blur(h, 1.5))
