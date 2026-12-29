"""Makes the island: its heights, its mesh in pieces, its picture seen from above, and where everything on it grows.
Run from the top of the repository, with Python that has numpy, scipy and PIL, and the path of Godot:
    python game/tools/make_island.py WORK_FOLDER GODOT
It reads the landings' tiles from world/shore.gd, so run it again whenever those change. Takes about three minutes.
"""
import glob, json, os, re, subprocess, sys
import numpy as np
import river
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import Delaunay, cKDTree

WORK, GODOT = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
QUICK = "quick" in sys.argv
os.makedirs(WORK, exist_ok=True)
ORDER = ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove"]
SHORE_AT, HALF, STEP, FLOOR = 136.0, 160.0, 0.25, -4.0
N = int(HALF * 2 / STEP) + 1
rng = np.random.default_rng(5)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, k):
    return a + (b - a) * k


def perlin(x, z, seed):
    r = np.random.default_rng(seed)
    a = r.random((256, 256)) * 2 * np.pi
    gx, gz = np.cos(a).astype("f4"), np.sin(a).astype("f4")
    ix, iz = np.floor(x).astype(int), np.floor(z).astype(int)
    fx, fz = (x - ix).astype("f4"), (z - iz).astype("f4")
    ux, uz = fx * fx * fx * (fx * (fx * 6 - 15) + 10), fz * fz * fz * (fz * (fz * 6 - 15) + 10)
    out = 0
    for dz in (0, 1):
        for dx in (0, 1):
            i, j = (ix + dx) & 255, (iz + dz) & 255
            out = out + (gx[j, i] * (fx - dx) + gz[j, i] * (fz - dz)) * (ux if dx else 1 - ux) * (uz if dz else 1 - uz)
    return out * 1.5


def fbm(x, z, size, seed, octaves=4, gain=0.5):
    out, amp, k = 0, 1.0, 1.0 / size
    for o in range(octaves):
        out = out + amp * perlin(x * k + 17.3 * o, z * k - 9.1 * o, seed + o)
        amp *= gain
        k *= 2.03
    return out


# --- The landings -------------------------------------------------------------------------------------------------

OWN = {os.path.basename(f)[:-5]: json.load(open(f)) for f in sorted(glob.glob("game/data/places/*.json"))}  # Places with a file of their own (world/places.gd).


def high_up(place, c):
    return (ord(c) - 87 if "g" <= c <= "z" else int(c, 16)) + OWN.get(place, {}).get("base", 0)


def layouts():
    text = open("game/world/shore.gd").read()
    out = {}
    for m in re.finditer(r'\t"(\w+)": \[\n((?:\t\t"[^"]{16}",\n)+)', text):
        rows = re.findall(r'"([^"]{16})"', m.group(2))
        if len(rows) == 16 and m.group(1) not in out:
            out[m.group(1)] = rows
    return out | {p: d["layout"] for p, d in OWN.items()}


LAYOUTS = layouts()


INLAND = {"river_mouth": ["green_pool"], "long_sand": ["middle", "dunes"], "grass_shoulder": ["burrows"], "washing_cove": ["hill_town", "hill_terraces", "hill_path"]}  # What is reached on foot from each, behind its first row, the furthest in first.


def tiles(place):
    """Heights of the tiles as an array [row, column], and where the first row begins."""
    rows = LAYOUTS[place]
    deep = 16 * len(INLAND.get(place, []))
    first = -8.0 - deep
    rows = [r for p in INLAND.get(place, []) for r in LAYOUTS[p]] + rows
    of = [p for p in INLAND.get(place, []) + [place] for _ in range(16)]
    out = np.zeros((len(rows), 16))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            in_pool = y < deep
            local = y - deep
            out[y, x] = -1.0 if c == "~" else 0.5 if c == "=" else 0.1 + 0.35 * (high_up(of[y], c) - 1) + (0.15 if in_pool or local < 12 else 0.0)
    return out, first


def frame(place, x, z):
    a = ORDER.index(place) * 2 * np.pi / 5
    return x * np.cos(a) - z * np.sin(a), x * np.sin(a) + z * np.cos(a) - SHORE_AT


def outwards(place, lx, lz):
    a = ORDER.index(place) * 2 * np.pi / 5
    lz = lz + SHORE_AT
    return lx * np.cos(a) + lz * np.sin(a), -lx * np.sin(a) + lz * np.cos(a)


TILES = {p: tiles(p) for p in ORDER}
ASIDE = {"long_sand": "far_sand", "grass_shoulder": "far_shoulder"}  # The rest of a long beach: 16 more columns after its last, beside its own rows only.


ABOVE = {"grass_shoulder": "terraces"}  # Terraces cut into the hill behind the rest of a landing: the same columns, 16 rows further in.


def far_side(place):
    return 24.0 if place in ASIDE else 8.0


def beyond(place, lx, lz):
    """How far a point is from the tiles of a place, 0 on them."""
    first = TILES[place][1]
    e = np.hypot(np.maximum(np.abs(lx) - 8.0, 0), np.maximum(np.maximum(first - lz, lz - 8.0), 0))
    if place in ASIDE:
        e = np.minimum(e, np.hypot(np.maximum(np.abs(lx - 16.0) - 8.0, 0), np.maximum(np.abs(lz) - 8.0, 0)))
    if place in ABOVE:
        e = np.minimum(e, np.hypot(np.maximum(np.abs(lx - 16.0) - 8.0, 0), np.maximum(np.abs(lz + 16.0) - 8.0, 0)))
    return e


def ground_heights():
    """What the ground of each place really is, 8 to a metre: its banks slope and its outlines are rounded."""
    import json
    file = os.path.join(WORK, "edges.json")
    subprocess.run([GODOT, "--headless", "--path", "game", "-s", "res://tests/ground_edges.gd", "--", os.path.abspath(file)], check=True, stdout=subprocess.DEVNULL)
    all_ = {p: np.array(h).reshape(128, 128) for p, h in json.load(open(file)).items()}
    return {p: np.concatenate([all_[q] for q in INLAND.get(p, []) + [p]]) for p in ORDER} | {q: all_[q] for q in list(ASIDE.values()) + list(ABOVE.values())}


GROUND = ground_heights()


def edge_height(place, lx, lz):
    """How high the outermost tiles are near a point outside them: exact at the edge, evened out further away."""
    t, first = GROUND[place], TILES[place][1]
    rows = len(t)
    zs = (np.arange(rows) + 0.5) / 8 + first
    xs = (np.arange(128) + 0.5) / 8 - 8.0
    P = np.concatenate([np.c_[np.full(rows, -8.0), zs], np.c_[np.full(rows, 8.0), zs], np.c_[xs, np.full(128, first)], np.c_[xs, np.full(128, 8.0)]])
    V = np.concatenate([t[:, 0], t[:, 127], t[0], t[-1]])
    if place in ASIDE:  # Without the side where the two meet.
        keep = ~((P[:, 0] == 8.0) & (P[:, 1] > -8.0))
        u, zs = GROUND[ASIDE[place]], (np.arange(128) + 0.5) / 8 - 8.0
        P = np.concatenate([P[keep], np.c_[np.full(128, 24.0), zs], np.c_[xs + 16, np.full(128, -8.0)], np.c_[xs + 16, np.full(128, 8.0)]])
        V = np.concatenate([V[keep], u[:, 127], u[0], u[-1]])
    if place in ABOVE:  # Its own sides instead of the ones it covers.
        keep = ~((P[:, 0] == 8.0) & (P[:, 1] < -8.0)) & ~((P[:, 1] == -8.0) & (P[:, 0] > 8.0))
        u, zs = GROUND[ABOVE[place]], (np.arange(128) + 0.5) / 8 - 24.0
        P = np.concatenate([P[keep], np.c_[np.full(128, 24.0), zs], np.c_[xs + 16, np.full(128, -24.0)]])
        V = np.concatenate([V[keep], u[:, 127], u[0]])
    V = np.where(V > 0.02, V - 0.02, -1.1)
    out = np.empty(lx.size)
    for at in range(0, lx.size, 20000):
        s = slice(at, at + 20000)
        d2 = (lx[s, None] - P[:, 0]) ** 2 + (lz[s, None] - P[:, 1]) ** 2
        w = 1.0 / (d2 * d2 + 1e-5)
        out[s] = (w * V).sum(1) / w.sum(1)
    return out


# --- The shape ----------------------------------------------------------------------------------------------------

STREAM = np.array([[-22.4, 0.0], [-27, 0.4], [-34, 2.6], [-42, 1.2], [-50, -0.6], [-54, -0.4], [-62, -3.5], [-74, -1.0], [-88, 4.0], [-104, 2.0]])


def stream_x(lz):
    return np.interp(-lz, -STREAM[:, 0], STREAM[:, 1])


def stream_y(lz):
    """Height of the river's bed: gentle, then the high fall 52 m in, then steep again."""
    return np.interp(-lz, [0, 21.5, 23, 50, 52.5, 60, 100], [0.0, 1.0, 5.2, 8.2, 19.5, 21.0, 37.0])


def terrace(h, size, sharp):
    k = np.floor(h / size)
    f = h / size - k
    return (k + mix(f, smooth(0.5 - 0.5 * (1 - sharp), 0.5 + 0.5 * (1 - sharp), f), 1.0)) * size


def shape(x, z):
    r = np.hypot(x, z)
    a = np.arctan2(x, z)
    gap = 2 * np.pi / 5
    w = {}
    for i, p in enumerate(ORDER):
        off = np.abs((a - i * gap + np.pi) % (2 * np.pi) - np.pi)
        w[p] = 1 - smooth(np.radians(22), np.radians(50), off)
    total = sum(w.values())
    for p in ORDER:
        w[p] = mix(0.2, w[p] / total, smooth(22, 62, r))  # In the middle they all run together.
    side = np.abs((a + gap / 2) % gap - gap / 2) * r
    wob = fbm(x, z, 34, 21, 4)
    # Coast: small bays and points, quiet beside each landing.
    free = smooth(12, 30, side)
    R = 143.0 + free * (np.clip(9.0 * fbm(x, z, 30, 31, 3) - 3.0 + 3.0 * np.cos(a * 15 + 1.0), -14, 6.0))
    d = R - r
    rocky = np.clip(smooth(0.08, 0.30, fbm(x, z, 26, 41, 2)) * free * (1 - smooth(0.2, 0.6, w["long_sand"])) * (1 - 0.6 * w["washing_cove"]) + smooth(13, 24, side) * smooth(0.45, 0.8, w["grass_shoulder"] + w["sounding_caves"]), 0, 1)
    beach = 0.10 + 0.045 * np.clip(d, 0, 20)
    inside = np.clip(d, 0, None)
    ext = {}
    # Long Sand: dunes in lines along the shore, then a soft hill.
    crest = inside + 5.0 * fbm(x, z, 22, 51, 2)
    phase = crest / 13.0
    f = phase - np.floor(phase)
    ridge = np.where(f < 0.68, smooth(0, 0.68, f), smooth(1.0, 0.68, f))
    dune = ridge * (2.3 + 1.6 * fbm(x, z, 17, 55, 2)) * smooth(11, 17, inside) * (1 - smooth(40, 54, inside))
    ext["long_sand"] = beach + 3.2 * smooth(14, 44, inside) + np.clip(dune, 0, None) + 21 * smooth(36, 104, inside) * (1 + 0.35 * wob)
    # River Mouth: a steep wooded valley round the stream.
    lx, lz = frame("river_mouth", x, z)
    across = np.abs(lx - stream_x(lz)) + 2.0 * fbm(x, z, 14, 61, 3)
    bed = stream_y(np.minimum(lz, 0))
    wall = 24 * smooth(4, 50, across) * smooth(-6, -46, lz) + 9 * smooth(8, 30, across) * smooth(12, -20, lz)
    bed = mix(bed, 3 + 22 * smooth(-10, -100, lz), smooth(7, 16, across))
    ext["river_mouth"] = np.maximum(beach, bed) + wall * (1 + 0.25 * wob) + 7 * smooth(20, 50, across) * smooth(6, 30, inside)
    # Grass Shoulder: a bare rounded headland that ends in cliffs.
    ext["grass_shoulder"] = beach * (1 - rocky) + rocky * smooth(-1, 2.5, d) * 6.5 + 4.0 * smooth(6, 22, inside) + 6.5 * smooth(14, 52, inside) + 8 * smooth(50, 110, inside) + 2.0 * wob * smooth(12, 30, inside)
    # Sounding Caves: flat-topped steps of banded rock.
    base = beach * (1 - rocky) + rocky * smooth(-1, 2, d) * 5.5 + 31 * smooth(12, 78, inside) + 7 * fbm(x, z, 40, 65, 2) * smooth(8, 26, inside) + 1.1 * fbm(x, z, 9, 66, 2) * smooth(14, 26, inside)
    ext["sounding_caves"] = mix(base, terrace(base, 6.4, 0.86) + 0.07 * base, smooth(8, 18, inside) * 0.95)
    # Washing Cove: a green hillside; the terraces are cut later.
    ext["washing_cove"] = beach + 4.0 * smooth(10, 26, inside) + 20 * smooth(20, 96, inside) * (1 + 0.25 * wob) + 1.0 * wob * smooth(12, 30, inside)
    h = sum(ext[p] * w[p] for p in ORDER)
    h = np.maximum(h, h + rocky * smooth(-1.5, 1.6, d) * (2.4 + 1.8 * fbm(x, z, 9, 71, 3)) * (1 - w["grass_shoulder"]) * (1 - smooth(4, 14, d) * 0.6))
    # One high peak off the middle with a notch, a shoulder beside it, and a lower one towards Long Sand.
    for ang, dist, high, wide, rough in [(112, 40, 62, 74, 1.0), (80, 20, 47, 60, 0.8), (352, 34, 33, 58, 0.5), (262, 44, 38, 52, 0.7)]:
        px, pz = np.sin(np.radians(ang)) * dist, np.cos(np.radians(ang)) * dist
        q = np.hypot(x - px, z - pz) + 9 * rough * fbm(x, z, 38, 81, 4)
        rib = 1 - np.abs(fbm(x, z, 30, 91, 4)) * 1.1
        m = high * np.clip(1 - q / wide, 0, 1) ** 1.25 * (0.82 + 0.2 * rib)
        if high == 62:
            u = (x - px) * np.cos(np.radians(20)) + (z - pz) * np.sin(np.radians(20)) - 5.5
            m -= 13 * np.exp(-(u / 3.6) ** 2) * smooth(24, 8, q)
        h = np.log(np.exp(h / 5) + np.exp(m / 5)) * 5 - 5 * np.log(2) * np.exp(-np.abs(h - m) / 5) * 0.6
    # Under water.
    deep = -FLOOR * smooth(0.5, 13, -d) + rocky * 1.2 * smooth(0, 2.5, -d)
    h = np.where(d < 0, np.minimum(h, 0.1) - deep, h)
    limit = np.where(r < 147, 99.0, mix(9.0, -1.8, smooth(147, 152, r)))
    return np.minimum(np.maximum(h, FLOOR), limit), dict(w=w, d=d, side=side, rocky=rocky, r=r, a=a)


def erode(h, cell, steps, k, keep):
    """Water runs off and wears valleys: more where more of it comes together."""
    n = h.shape[0]
    h = h + rng.normal(size=h.shape) * 0.05
    off = [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)]
    index = np.arange(n * n).reshape(n, n)
    for _ in range(steps):
        best = np.zeros_like(h)
        to = index.copy()
        gap = np.full(h.shape, cell)
        for dz, dx in off:
            dist = cell * np.hypot(dz, dx)
            other = np.roll(h, (-dz, -dx), (0, 1))
            s = (h - other) / dist
            better = s > best
            best = np.where(better, s, best)
            to = np.where(better, np.roll(index, (-dz, -dx), (0, 1)), to)
            gap = np.where(better, dist, gap)
        flat, down = h.ravel(), to.ravel().tolist()
        order = np.argsort(-flat).tolist()
        water = [cell * cell] * (n * n)
        for i in order:
            j = down[i]
            if j != i:
                water[j] += water[i]
        f = (k * np.sqrt(np.array(water)) / gap.ravel()).tolist()
        new = flat.tolist()
        for i in reversed(order):
            j = down[i]
            if j != i:
                new[i] = (new[i] + f[i] * new[j]) / (1 + f[i])
        worn = np.array(new).reshape(n, n)
        worn = mix(worn, nd.gaussian_filter(worn, 0.8), 0.25)
        h = mix(h, worn, keep)
    return h


axis = np.linspace(-HALF, HALF, N)
X, Z = np.meshgrid(axis, axis)
H, about = shape(X, Z)


def seen_from_the_crab():
    """How high the land may be so that somebody between the crab's eyes still sees the next landing's landmark."""
    cap = np.full((N, N), 99.0)
    for i, p in enumerate(ORDER):
        for q in (ORDER[(i + 1) % 5], ORDER[i - 1]):
            ax, az = outwards(p, 0.0, 27.0)
            bx, bz = outwards(q, -19.0, 15.0)
            ex, ez = bx - ax, bz - az
            long = np.hypot(ex, ez)
            t = ((X - ax) * ex + (Z - az) * ez) / long
            s = ((X - ax) * ez - (Z - az) * ex) / long
            if s[N // 2, N // 2] < 0:
                s = -s  # Positive towards the middle of the island.
            line = mix(9.0, 5.5, np.clip(t / long, 0, 1)) + 0.62 * np.clip(s - 3.0, 0, None)
            cap = np.minimum(cap, np.where((t > 8) & (t < long - 4), line, 99.0))
    return cap


CAP = seen_from_the_crab()
print("shape", H.max())
# Valleys, worn on a coarser copy and laid over the fine one.
coarse = 6
hc = H[::coarse, ::coarse]
dc = about["d"][::coarse, ::coarse]
worn = erode(hc + 1.3 * fbm(X[::coarse, ::coarse], Z[::coarse, ::coarse], 13, 95, 3) * smooth(18, 40, dc), STEP * coarse, 26, 0.020, smooth(16, 34, dc) * (1 - 0.6 * about["w"]["sounding_caves"][::coarse, ::coarse]))
H = H + nd.zoom(nd.gaussian_filter(worn - hc, 0.9), N / hc.shape[0], order=1, grid_mode=False)[:N, :N]


H = -np.logaddexp(-H / 0.8, -(CAP + 0.7 * fbm(X, Z, 12, 97, 3)) / 0.8) * 0.8


# No steep bank close behind a landing, so that whoever turns round sees up the hill. The caves keep their cliffs.
for p in ORDER:
    if p == "sounding_caves":
        continue
    t, first = TILES[p]
    lx, lz = frame(p, X, Z)
    e = beyond(p, lx, lz)
    roof = np.median(t[0][t[0] > 0]) + 0.6 + 0.26 * e + 0.6 * fbm(X, Z, 11, 135, 2) + 0.011 * np.clip(e - 18, 0, None) ** 2
    lowered = -np.logaddexp(-H / 0.7, -roof / 0.7) * 0.7
    here = smooth(13, 3, lz) * (smooth(8, 14, np.abs(lx)) * smooth(-20, -8, lz) if p == "river_mouth" else 1.0)
    H = np.where(e < 80, mix(H, lowered, here), H)


# The footpath from landing to landing.
def path_line():
    ends = {"long_sand": 1.0, "river_mouth": 0.5, "grass_shoulder": 0.5, "sounding_caves": 4.5, "washing_cove": 1.5}
    parts = []
    for i, p in enumerate(ORDER):
        q = ORDER[(i + 1) % 5]
        x0, z0 = outwards(p, np.array([7.7, 11.0]) + far_side(p) - 8.0, np.array([ends[p], ends[p] - 0.6]))
        x1, z1 = outwards(q, np.array([-11.0, -7.7]), np.array([ends[q] - 0.6, ends[q]]))
        a0, a1 = np.arctan2(x0[-1], z0[-1]), np.arctan2(x1[0], z1[0])
        t = np.linspace(0, 1, 60)
        a = a0 + ((a1 - a0) % (2 * np.pi)) * t
        r = mix(np.hypot(x0[-1], z0[-1]), np.hypot(x1[0], z1[0]), t)
        want = 126 + 4.0 * np.sin(a * 31) + 3.0 * np.sin(a * 17 + 2)
        # Stay on land.
        for k in range(60):
            for _ in range(20):
                u = nd.map_coordinates(H, [[(np.cos(a[k]) * (want[k] + 5) + HALF) / STEP], [(np.sin(a[k]) * (want[k] + 5) + HALF) / STEP]], order=1)[0]
                if u > 0.6:
                    break
                want[k] -= 1.0
        want = nd.gaussian_filter1d(want, 2.5)
        r = mix(r, want, smooth(0, 0.14, t) * smooth(1, 0.86, t))
        parts.append(np.r_[np.c_[x0[:1], z0[:1]], np.c_[np.sin(a) * r, np.cos(a) * r], np.c_[x1[1:], z1[1:]]])
    return parts


PATH = path_line()
fine = []
for line in PATH:
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(line, axis=0).T))]
    t = np.arange(0, s[-1], 0.3)
    fine.append(np.c_[np.interp(t, s, line[:, 0]), np.interp(t, s, line[:, 1])])


def at_grid(field, x, z, order=1):
    return nd.map_coordinates(field, [(z + HALF) / STEP, (x + HALF) / STEP], order=order, mode="nearest")


walk, walk_h = [], []
for line in fine:
    walk.append(line)
    walk_h.append(nd.gaussian_filter1d(np.maximum(at_grid(nd.gaussian_filter(H, 6), line[:, 0], line[:, 1]), 0.35), 14))
walk, walk_h = np.concatenate(walk), np.concatenate(walk_h)
near = cKDTree(walk)
gap, which = near.query(np.c_[X.ravel(), Z.ravel()], distance_upper_bound=9)
gap = gap.reshape(N, N)
level = np.where(np.isfinite(gap), np.r_[walk_h, 0][np.minimum(which, len(walk_h))].reshape(N, N), 0)
k = np.where(np.isfinite(gap), 1 - smooth(1.0, 5.0, np.where(np.isfinite(gap), gap, 99)), 0)
H = mix(H, level - 0.10 * (gap < 0.9), k * (H > -0.3))

# Old fields cut into the hillside over Washing Cove.
W = about["w"]
lx, lz = frame("washing_cove", X, Z)
fields = smooth(0.6, 0.85, W["washing_cove"]) * smooth(-13, -16, lz + 0.05 * np.abs(lx)) * smooth(-78, -70, lz) * smooth(46, 38, np.abs(lx + 3 * np.sin(lz * 0.11)))
calm = nd.gaussian_filter(H, 9)
STEP_UP = 1.35
cut = (np.floor(calm / STEP_UP) + smooth(0.86, 1.0, calm / STEP_UP - np.floor(calm / STEP_UP))) * STEP_UP
H = mix(H, cut, fields * 0.97)

# The stream lies in its bed, down to the pool.
rx, rz = frame("river_mouth", X, Z)
wet = (rz < -24.0) & (rz > -100)
beside = np.abs(rx - stream_x(rz))
bed = stream_y(rz)
k = np.where(wet, 1 - smooth(1.2, 5.0, beside), 0)
H = mix(H, bed + 0.35 * smooth(0.8, 2.2, beside), k)

# Finer relief: ledges on steep rock, small unevenness on earth.
gz, gx = np.gradient(nd.gaussian_filter(H, 4), STEP)
steep = np.hypot(gx, gz)
rock = smooth(0.75, 1.15, steep) * smooth(0.2, 1.2, H) * (1 - 0.8 * smooth(0.3, 0.6, W["river_mouth"]))
warp = H + 1.8 * fbm(X, Z, 14, 101, 3)
H = mix(H, H + (terrace(warp, 2.8, 0.75) - warp) * mix(0.5, 0.9, W["grass_shoulder"]), rock * (about["side"] > 0))
H = H + rock * 0.55 * fbm(X, Z, 4.5, 111, 3) + 0.14 * fbm(X, Z, 5, 121, 2) * smooth(0.6, 1.5, H) * (1 - k) * (gap > 1.6)

# How each landing meets the land: level with its outermost tiles, and running on from there.
under = np.zeros((N, N), bool)
near_landing = np.full((N, N), 99.0)
for p in ORDER:
    t, first = TILES[p]
    lx, lz = frame(p, X, Z)
    e = beyond(p, lx, lz)
    near_landing = np.minimum(near_landing, e)
    pick = (e < 17) & (e > 0)
    E = edge_height(p, lx[pick], lz[pick])
    reach = np.where(lz[pick] > 7.0, 7.0, 15.0)
    if p == "sounding_caves":  # Rock stands close behind the caves.
        reach = np.where(lz[pick] < -3, 9.0, reach)
    kk = smooth(0.0, 1.0, e[pick] / reach)
    target = H[pick]
    H[pick] = mix(E, target, kk) + 0.10 * fbm(X[pick], Z[pick], 3.0, 131, 2) * smooth(0.6, 3, e[pick]) * (E > 0)
    under |= e <= 0
    mine = (np.abs(lx) <= 8.0) & (lz >= first) & (lz <= 8.0)
    col = np.clip(np.floor(lx + 8).astype(int), 0, 15)
    row = np.clip(np.floor(lz - first).astype(int), 0, len(t) - 1)
    low = nd.minimum_filter(t, 3)
    H[mine] = np.where(low > 0, low - 0.8, -1.4)[row, col][mine]
    # The first metre under the ground of a place stays just below it, so that the hill doesn't dip where the two meet.
    inside = np.minimum(np.minimum(8.0 - np.abs(lx), lz - first), 9.0)
    rim = mine & (inside < 1.0)
    g = nd.minimum_filter(GROUND[p], 7)
    at_ = g[np.clip(((lz[rim] - first) * 8).astype(int), 0, len(g) - 1), np.clip(((lx[rim] + 8) * 8).astype(int), 0, 127)]
    H[rim] = np.where(at_ > 0.02, at_ - 0.05, H[rim])
    if p in ASIDE:
        t, g = tiles(ASIDE[p])[0], nd.minimum_filter(GROUND[ASIDE[p]], 7)
        mine = (np.abs(lx - 16.0) <= 8.0) & (np.abs(lz) <= 8.0) & (lx > 8.0)
        low = nd.minimum_filter(t, 3)
        H[mine] = np.where(low > 0, low - 0.8, -1.4)[np.clip(np.floor(lz + 8).astype(int), 0, 15), np.clip(np.floor(lx - 8).astype(int), 0, 15)][mine]
        rim = mine & (np.minimum(np.minimum(24.0 - lx, lz + 8.0), 9.0) < 1.0)
        at_ = g[np.clip(((lz[rim] + 8) * 8).astype(int), 0, 127), np.clip(((lx[rim] - 8) * 8).astype(int), 0, 127)]
        H[rim] = np.where(at_ > 0.02, at_ - 0.05, H[rim])
    if p in ABOVE:
        t, g = tiles(ABOVE[p])[0], nd.minimum_filter(GROUND[ABOVE[p]], 7)
        mine = (np.abs(lx - 16.0) <= 8.0) & (np.abs(lz + 16.0) <= 8.0) & (lx > 8.0) & (lz < -8.0)
        low = nd.minimum_filter(t, 3)
        H[mine] = (low - 0.8)[np.clip(np.floor(lz + 24).astype(int), 0, 15), np.clip(np.floor(lx - 8).astype(int), 0, 15)][mine]
        rim = mine & (np.minimum(24.0 - lx, lz + 24.0) < 1.0)
        at_ = g[np.clip(((lz[rim] + 24) * 8).astype(int), 0, 127), np.clip(((lx[rim] - 8) * 8).astype(int), 0, 127)]
        H[rim] = at_ - 0.05
# The land goes under the water with a clear edge, not in a wide shelf that is neither.
H = H - 0.6 * smooth(0.16, 0.0, nd.gaussian_filter(H, 4)) * smooth(0.6, 2.5, near_landing) * (H < 0.5)
# No scraps of land in the shallows, too thin to be anything.
land_ = (H > -0.15) | under
disc = np.hypot(*np.mgrid[-7:8, -7:8]) <= 7
scrap = land_ & ~nd.binary_dilation(nd.binary_opening(land_, disc), iterations=2) & (near_landing > 0.6)
H = np.where(scrap, np.minimum(H, -0.9), H)
print("heights", H.max(), (H > 0).mean() * (2 * HALF) ** 2)


# --- What each spot is made of ---------------------------------------------------------------------------------------

gz, gx = np.gradient(nd.gaussian_filter(H, 3), STEP)
SLOPE = np.hypot(gx, gz)
hollow = np.clip((nd.gaussian_filter(H, 6) - H) * 0.55, -0.5, 1) + np.clip((nd.gaussian_filter(H, 24) - H) * 0.10, -0.4, 0.8)
OPEN = np.clip(1.0 - 0.75 * np.clip(hollow, 0, 1), 0.35, 1.0)
R, SIDE, COAST = about["r"], about["side"], about["d"]
grove = fbm(X, Z, 26, 141, 3)
BEACH = smooth(1.9, 0.9, H + 0.5 * fbm(X, Z, 5, 151, 3)) * smooth(26, 16, COAST) * (1 - W["river_mouth"] * 0.4)
dunes = smooth(0.55, 0.8, W["long_sand"]) * smooth(52, 40, COAST + 6 * grove)
WOOD = np.clip(smooth(0.3, 0.7, W["river_mouth"]) * smooth(16, 30, COAST) * smooth(-0.55, -0.15, grove) + smooth(0.05, 0.3, grove) * smooth(26, 40, COAST) * (W["long_sand"] + W["washing_cove"]) * 0.8, 0, 1) * smooth(46, 30, H) * smooth(1.3, 0.8, SLOPE)

# --- Where things grow ----------------------------------------------------------------------------------------------

KINDS = ["palm_tall", "palm_lean", "broadleaf", "tree_fern", "banksia", "shrub", "shrub_flower", "boulder", "clump", "wall", "hut", "mouth"]
TALL = {"palm_tall": 1.0, "palm_lean": 1.0, "broadleaf": 1.5, "tree_fern": 0.8, "banksia": 1.2}
things = []


def grow(kind, count, chance, apart, sizes, sink=0.1, seed=0, clear=14.0):
    """Puts down up to `count`, more of them where `chance` (a field from 0 to 1) is high, never closer than `apart`."""
    r = np.random.default_rng(900 + seed)
    cells = {}
    done = 0
    free = chance * (H > 0.35) * ((kind not in TALL) | (H < CAP - 3.0)) * (near_landing > clear) * (gap_ok > (2.0 if kind in TALL else 1.2)) * (beside_ok > 2.4)
    for p in ORDER:  # Leave room for the camera when somebody ashore looks out to sea.
        if kind in TALL or kind in ("hut",):
            lx, lz = frame(p, X, Z)
            free = free * ~((np.abs(lx) < 7) & (lz > TILES[p][1] - 12) & (lz < 9))
            if p in ASIDE:
                free = free * ~((np.abs(lx - 16) < 8) & (lz > -20) & (lz < 9))
    flat = free.ravel()
    if flat.sum() <= 0:
        return
    picks = r.choice(flat.size, size=min(count * 30, (flat > 0).sum()), replace=False, p=flat / flat.sum())
    for i in picks:
        x, z = X.flat[i] + r.uniform(-0.1, 0.1), Z.flat[i] + r.uniform(-0.1, 0.1)
        c = (int(x // apart), int(z // apart))
        if any((x - q[0]) ** 2 + (z - q[1]) ** 2 < apart ** 2 for a in (-1, 0, 1) for b in (-1, 0, 1) for q in cells.get((c[0] + a, c[1] + b), [])):
            continue
        cells.setdefault(c, []).append((x, z))
        size = r.uniform(*sizes)
        things.append([KINDS.index(kind), x, H.flat[i] - sink * size, z, r.uniform(0, 2 * np.pi), size])
        done += 1
        if done >= count:
            break
    print("%5d %s" % (done, kind))


gap_ok = np.where(np.isfinite(gap), gap, 99.0)
beside_ok = np.where(wet, beside, 99.0)
gentle = smooth(0.95, 0.6, SLOPE - 0.4 * smooth(0.3, 0.6, W["river_mouth"]))
low_land = smooth(44, 28, H)
gL, gR, gG, gS, gC = [smooth(0.35, 0.75, W[p]) for p in ORDER]
edge = smooth(9, 13, COAST)
grow("palm_tall", 46, gL * smooth(0.02, 0.35, grove) * smooth(22, 34, COAST) * smooth(96, 70, COAST) * gentle + 0.10 * gC * edge * smooth(30, 18, COAST) * gentle * (grove > 0.1), 3.0, (1.1, 1.9), seed=1)
grow("palm_lean", 26, gL * smooth(0.0, 0.3, grove) * edge * smooth(42, 26, COAST) * gentle + 0.35 * gC * edge * smooth(24, 14, COAST) * gentle * (grove > 0.0), 3.0, (1.0, 1.6), seed=2)
grow("broadleaf", 120, gentle * low_land * edge * (gR * smooth(16, 26, COAST) * smooth(-0.35, 0.1, grove) * 1.6 + 0.6 * gC * smooth(0.1, 0.4, grove) * smooth(18, 30, COAST) * (1 - fields) + 0.3 * smooth(0.1, 0.4, grove) * smooth(50, 66, COAST) * (1 - gG) * (1 - gS)), 3.1, (0.95, 1.7), seed=3)
grow("tree_fern", 26, gR * smooth(12, 5, beside) * (rz < -30) * gentle + 0.05 * gR * edge * gentle, 2.2, (0.9, 1.4), seed=4)
grow("banksia", 38, gentle * edge * (gG * smooth(0.2, 0.5, grove) * smooth(14, 24, COAST) + gS * smooth(-0.1, 0.3, grove) * smooth(14, 22, COAST) + 0.10 * gC * edge), 3.4, (0.9, 1.6), seed=5)
grow("shrub", 150, gentle * edge * (smooth(-0.15, 0.25, grove) * (1 - 0.6 * gS) * smooth(70, 40, COAST) + 0.3 * gL), 1.5, (0.7, 1.5), 0.05, seed=6, clear=11)
grow("shrub_flower", 60, gentle * edge * smooth(62, 34, COAST) * smooth(0.0, 0.3, fbm(X, Z, 15, 161, 2)) * (gC + 0.7 * gG + 0.4 * gL + 0.5 * gR), 1.6, (0.7, 1.2), 0.05, seed=7, clear=11)
foot = smooth(0.4, 1.0, nd.maximum_filter(SLOPE, 17) - SLOPE) * smooth(0.9, 0.5, SLOPE)
grow("boulder", 95, foot * smooth(4, 8, COAST) * (0.35 + gS + gG) + 0.02 * edge * gG, 2.4, (0.45, 1.5), 0.25, seed=8, clear=12)
# The dunes behind Long Sand: flowers, driftwood-grey stones and a few more palms.
behind = gL * smooth(16, 20, near_landing) * smooth(60, 48, near_landing) * gentle
grow("shrub_flower", 34, behind * smooth(-0.1, 0.3, fbm(X, Z, 9, 181, 2)), 1.7, (0.7, 1.3), 0.05, seed=22)
grow("boulder", 12, behind, 5.0, (0.5, 1.3), 0.3, seed=23)
grow("clump", 540, gentle * smooth(6, 12, COAST) * smooth(60, 34, COAST) * smooth(-0.1, 0.4, fbm(X, Z, 7, 171, 3)) * (1.2 * gG + 0.7 * gC + 0.9 * dunes + 0.4 * (gC + gS + gR) + 2.0 * smooth(18, 6, near_landing) * (gC + gG + 0.5 * gS + 0.4 * gR)) * (1 - 0.6 * WOOD), 0.8, (0.8, 1.6), 0.03, seed=9, clear=3)

# Stones along the front of each old field.
rise = calm / STEP_UP
tread = np.floor(rise + 0.06)
line = (tread != np.roll(tread, 2, 0)) | (tread != np.roll(tread, 2, 1))
cand = np.argwhere(line & (fields > 0.9) & (gap_ok > 1.3) & (beside_ok > 3))
r9 = np.random.default_rng(77)
cz, cx = np.gradient(calm, STEP)
CP = np.c_[X[cand[:, 0], cand[:, 1]], Z[cand[:, 0], cand[:, 1]]]
tree = cKDTree(CP)
left = np.ones(len(CP), bool)
walls = 0
for start in r9.permutation(len(CP)):  # Follow each line from stone to stone, so that a wall runs on.
    at = start
    while left[at]:
        left[tree.query_ball_point(CP[at], 1.95)] = False
        x, z = CP[at]
        if fbm(np.array([x]), np.array([z]), 13, 181, 2)[0] < 0.42:  # Some of it has fallen down.
            j, i = cand[at]
            g = np.array([cx[j, i], cz[j, i]])
            g /= np.linalg.norm(g) + 1e-9
            # The wall faces downhill, its foot on the lower field.
            base = at_grid(H, np.array([x - g[0] * 1.1]), np.array([z - g[1] * 1.1]))[0]
            things.append([KINDS.index("wall"), x - g[0] * 0.4, base - 0.05, z - g[1] * 0.4, np.arctan2(-g[0], -g[1]), 1.0])
            walls += 1
        near_ = [q for q in tree.query_ball_point([x, z], 2.5) if left[q]]
        if not near_:
            break
        at = min(near_, key=lambda q: np.hypot(*(CP[q] - [x, z])))
print("%5d wall" % walls)
for x, z, turn, size in [(19, -34.0, -0.35, 1.05), (23, -58, 0.2, 1.2), (-22, -48.5, -0.2, 1.0), (-7, -67, 0.1, 1.0)]:
    a, b = outwards("washing_cove", np.array([float(x)]), np.array([float(z)]))
    y = at_grid(H, a, b)[0]
    things.append([KINDS.index("hut"), a[0], y - 0.15, b[0], ORDER.index("washing_cove") * 2 * np.pi / 5 + turn, size])
    things[:] = [t for t in things if t[0] == KINDS.index("hut") or np.hypot(t[1] - a[0], t[3] - b[0]) > (4.2 if KINDS[int(t[0])] in TALL else 2.4)]
# Dark mouths in the cliffs round the Sounding Caves, at the foot of a steep face.
face_ = smooth(1.3, 2.0, nd.gaussian_filter(SLOPE, 4)) * (gS > 0.9) * (H > 1.5) * (near_landing > 12)
low_, high_ = nd.minimum_filter(H, 21), nd.maximum_filter(H, 21)
for i in np.random.default_rng(12).permutation(np.flatnonzero((face_ > 0.6) & (high_ - low_ > 4.6) & (COAST < 75))):
    x, z = X.flat[i], Z.flat[i]
    if any(t[0] == KINDS.index("mouth") and np.hypot(t[1] - x, t[3] - z) < 15 for t in things):
        continue
    j, k = np.unravel_index(i, H.shape)
    sz, sx = nd.gaussian_filter(H, 6)[j - 1:j + 2, k - 1:k + 2][[0, 2], 1] @ [-1, 1], nd.gaussian_filter(H, 6)[j - 1:j + 2, k - 1:k + 2][1, [0, 2]] @ [-1, 1]
    g = np.array([sx, sz]) / (np.hypot(sx, sz) + 1e-9)
    if (g @ [x, z]) > 0:  # Only those that look out to sea.
        continue
    things.append([KINDS.index("mouth"), x - g[0] * 0.9, at_grid(H, np.array([x - g[0] * 2.2]), np.array([z - g[1] * 2.2]))[0] - 0.3, z - g[1] * 0.9, np.arctan2(-g[0], -g[1]), np.random.default_rng(i).uniform(0.8, 1.25)])
    if sum(t[0] == KINDS.index("mouth") for t in things) >= 9:
        break
things = np.array(things, "f4")

# --- The kayak's river ------------------------------------------------------------------------------------------------
# After everything has been planted, so that nothing on the rest of the island moves: the old bed is filled, the new one is
# dug, its banks are laid down to the water, and whatever stood in the way is taken out. The course itself is in river.py.
river.keep("game/data/river.json")
LINE = river.course()
rx, rz = frame("river_mouth", X, Z)
spot = (rz < -23.9) & (rz > -112) & (rx > -26) & (rx < 34)
flow_gap, flow_y = np.full((N, N), 99.0), np.zeros((N, N))  # From the water's edge, below nought in it, and how high the water is there.
bank_y = np.zeros((N, N))
bx, bz = rx[spot], rz[spot]
d2 = (bx[:, None] - LINE[:, 0]) ** 2 + (bz[:, None] - LINE[:, 1]) ** 2
first_ = d2.argmin(1)
flow_gap[spot] = (np.sqrt(d2) - LINE[:, 3]).min(1)
near_w, wide_w = 1 / (d2 + 0.2) ** 4, 1 / (d2 + 6.0) ** 3
flow_y[spot] = (near_w * LINE[:, 2]).sum(1) / near_w.sum(1)
bank_y[spot] = (wide_w * LINE[:, 2]).sum(1) / wide_w.sum(1)
rough = fbm(X, Z, 5, 311, 3)
land_y = np.hypot(rx - river.LANDING[0], rz - river.LANDING[1])
side_y = mix(bank_y + 0.55 + 0.25 * rough + 0.16 * np.clip(flow_gap, 0, 6), H, smooth(2.5, 10.0, flow_gap + 1.5 * rough))
new = mix(flow_y - 0.20 - 0.65 * smooth(0.0, -1.1, flow_gap), np.maximum(side_y, flow_y + 0.30), smooth(0.05, 0.85, flow_gap))
# The landing: level ground beside the still pool, for the rope, the boathouse and two kayaks.
new = mix(new, LINE[0, 2] + 0.42, smooth(4.6, 2.9, land_y) * smooth(0.0, 0.7, flow_gap))
k = smooth(12.0, 8.0, flow_gap) * smooth(0.0, 1.0, near_landing) * spot
H_before = H
H = mix(H, new, k)
gz, gx = np.gradient(nd.gaussian_filter(H, 3), STEP)
SLOPE = mix(SLOPE, np.hypot(gx, gz), np.clip(k * 3, 0, 1))
OPEN = mix(OPEN, 1.0, k * 0.6)
WOOD = WOOD * smooth(0.5, 3.0, flow_gap)
rope_x = np.interp(-rz, [12.0, 52.5, 97.0], [-6.9, -6.5, -6.2])  # Nothing tall under the rope the basket goes up by (look/models/rope_models.gd).
rope_gap = np.where((rz < -24) & (rz > -100), np.abs(rx - rope_x), 99.0)
stay = []
for t in things:
    g_ = at_grid(np.minimum(flow_gap, land_y - 4.4), np.array([t[1]]), np.array([t[3]]))[0]
    if g_ < (2.6 if KINDS[int(t[0])] in TALL else 0.4 + 1.6 * t[5]):
        continue
    if g_ < 16 and KINDS[int(t[0])] == "boulder" and at_grid(SLOPE, np.array([t[1]]), np.array([t[3]]))[0] > 0.9:
        continue  # A great stone halfway up a cliff.
    if KINDS[int(t[0])] in TALL and at_grid(rope_gap, np.array([t[1]]), np.array([t[3]]))[0] < 3.6:
        continue
    t[2] += (at_grid(H, np.array([t[1]]), np.array([t[3]])) - at_grid(H_before, np.array([t[1]]), np.array([t[3]])))[0]
    stay.append(t)
print("%5d things stood in the river" % (len(things) - len(stay)))
things = np.array(stay, "f4")

# --- Rock standing in the sea --------------------------------------------------------------------------------------------


def skin(f, low, cell):
    """The surface where a field on a grid passes nought, as points and triangles."""
    inside = f < 0
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    shape_ = tuple(n - 1 for n in f.shape)
    cut = lambda a, c: a[c[0]:c[0] + shape_[0], c[1]:c[1] + shape_[1], c[2]:c[2] + shape_[2]]
    total, count = np.zeros(shape_ + (3,)), np.zeros(shape_)
    for a in corners:
        for ax in range(3):
            if a[ax]:
                continue
            b = tuple(1 if i == ax else a[i] for i in range(3))
            va, vb = cut(f, a), cut(f, b)
            cross = cut(inside, a) != cut(inside, b)
            t = np.where(cross, va / np.where(cross, va - vb, 1), 0)
            for i in range(3):
                total[..., i] += cross * (a[i] + (t if i == ax else 0))
            count += cross
    has = count > 0
    number = np.full(shape_, -1)
    number[has] = np.arange(has.sum())
    points = (np.argwhere(has) + total[has] / count[has][:, None]) * cell + low
    quads = []
    for ax in range(3):
        u, v = [(1, 2), (2, 0), (0, 1)][ax]
        a = np.moveaxis(inside, ax, 0)
        change = np.moveaxis(a[:-1] != a[1:], 0, ax)
        for at in np.argwhere(change):
            if at[u] == 0 or at[v] == 0 or at[u] >= shape_[u] or at[v] >= shape_[v] or at[ax] >= shape_[ax]:
                continue
            q = []
            for du, dv in ((0, 0), (1, 0), (1, 1), (0, 1)):
                c = at.copy()
                c[u] -= du
                c[v] -= dv
                q.append(number[tuple(c)])
            quads.append(q if inside[tuple(at)] else q[::-1])
    return points, np.array(quads)


def fewer(points, quads, target):
    import bpy
    me = bpy.data.meshes.new("rock")
    me.from_pydata(points.tolist(), [], quads.tolist())
    ob = bpy.data.objects.new("rock", me)
    bpy.context.collection.objects.link(ob)
    mod = ob.modifiers.new("fewer", "DECIMATE")
    mod.ratio = min(1.0, target / (len(quads) * 2))
    done = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    done.calc_loop_triangles()
    v = np.array([p.co[:] for p in done.vertices])
    t = np.array([q.vertices[:] for q in done.loop_triangles])
    bpy.data.objects.remove(ob)
    return v, t


def carve(line, radii, target, seed, layer=1.5, rough=1.0, cell=0.45, flat=None):
    """Rock along a line of points in the world, thick as `radii`, worn in layers by the sea."""
    line, radii = np.array(line, float), np.array(radii, float)
    low = line.min(0) - radii.max() * 1.5
    high = line.max(0) + radii.max() * 1.5
    low[1] = max(low[1], -1.6)
    g = [np.arange(low[i], high[i] + cell, cell) for i in range(3)]
    x, y, z = np.meshgrid(*g, indexing="ij")
    best = np.full(x.shape, 1e9)
    bulge = np.random.default_rng(seed).uniform(-0.17, 0.17, 40)
    k = (y + 0.5 * perlin(x * 0.12 + seed, z * 0.12, 5) + 4) / layer
    ledge = bulge[np.clip(np.floor(k).astype(int), 0, 39)] - 0.10 * smooth(0.2, 0.0, k - np.floor(k))
    n = 0.30 * perlin(x * 0.21 + y * 0.13 + seed, z * 0.21 - y * 0.11, 7) + 0.16 * perlin(x * 0.5 - y * 0.06, z * 0.5 + y * 0.05 + seed, 8)
    for a, b, ra, rb in zip(line[:-1], line[1:], radii[:-1], radii[1:]):
        e = b - a
        t = np.clip(((x - a[0]) * e[0] + (y - a[1]) * e[1] + (z - a[2]) * e[2]) / (e @ e), 0, 1)
        d = np.sqrt((x - a[0] - e[0] * t) ** 2 + (0.8 * (y - a[1] - e[1] * t)) ** 2 + (z - a[2] - e[2] * t) ** 2)
        best = np.minimum(best, d - mix(ra, rb, t) * (1 + rough * (ledge + n)))
    if flat is not None:
        best = np.maximum(best, y - flat - 0.35 * perlin(x * 0.3 + seed, z * 0.3, 9))
    v, q = skin(best, np.array([g[0][0], g[1][0], g[2][0]]), cell)
    return fewer(v, q, target)


def round_from(place, degrees, r):
    a = ORDER.index(place) * 2 * np.pi / 5 + np.radians(degrees)
    return np.array([np.sin(a) * r, 0, np.cos(a) * r])


def stack(at, wide, high, target, seed, **more):
    at = np.array(at, float)
    lean = np.array([0.08 * high, 0, 0]) * np.sin(seed)
    up = lambda y: np.array([0, y, 0]) + lean * max(y, 0) / high
    return carve([at + up(-3), at + up(high * 0.45), at + up(high)], [wide * 1.1, wide * 0.9, wide * 0.78], target, seed, flat=high, **more)


def join(parts):
    v, t, n = [], [], 0
    for a, b in parts:
        v.append(a)
        t.append(b + n)
        n += len(a)
    return np.concatenate(v), np.concatenate(t)


up = lambda y: np.array([0, y, 0.0])
rocks = {}
P0, P1 = round_from("grass_shoulder", 15.5, 142.5), round_from("grass_shoulder", 22.5, 147.5)
rocks["grass_shoulder"] = join([
    carve([P0 + up(-3), P0 + up(5), mix(P0, P1, 0.22) + up(10.4), mix(P0, P1, 0.62) + up(11.0), mix(P0, P1, 0.95) + up(6.5), P1 + up(-3)], [4.4, 3.7, 2.5, 2.1, 2.5, 3.2], 620, 11, rough=0.9),
    stack(round_from("grass_shoulder", 26, 147.5), 2.0, 6.0, 170, 12)])
rocks["sounding_caves"] = join([stack(round_from("sounding_caves", d, r), w, h, n, i + 20) for i, (d, r, w, h, n) in enumerate([(17, 147, 2.7, 12.5, 300), (20.5, 145.5, 1.9, 7.0, 170), (24, 148, 2.3, 9.5, 220), (-25, 144.5, 2.2, 5.0, 170)])])
ISLETS = [(33, 262, 15, 13, "arch"), (52, 300, 9, 17, ""), (118, 285, 17, 9, "door"), (186, 268, 8, 21, "nest"), (252, 300, 20, 8, "lamp"), (322, 275, 11, 14, "")]
parts = []
for i, (deg, r, w, h, top) in enumerate(ISLETS):
    c = np.array([np.sin(np.radians(deg)) * r, 0, np.cos(np.radians(deg)) * r])
    side_ = np.array([np.cos(np.radians(deg) + 0.4), 0, -np.sin(np.radians(deg) + 0.4)])
    big = dict(layer=2.2, cell=0.8)
    if top == "arch":
        parts.append(carve([c - side_ * w + up(-4), c - side_ * w * 0.8 + up(h * 0.5), c - side_ * w * 0.3 + up(h * 0.9), c + side_ * w * 0.35 + up(h * 0.8), c + side_ * w * 0.8 + up(h * 0.35), c + side_ * w * 0.9 + up(-4)], [6.0, 5.2, 3.6, 2.6, 2.8, 3.6], 420, 31, **big))
        parts.append(stack(c + side_ * w * 1.5, 2.6, h * 0.5, 120, 32, **big))
    elif top == "door":
        parts += [stack(c - side_ * 5, w * 0.60, h * 0.5, 220, 41, **big), stack(c, w * 0.42, h, 220, 42, **big)]
    elif top == "nest":
        parts += [stack(c, w * 0.62, h, 300, 43, **big), stack(c + side_ * w * 1.2, 2.2, h * 0.3, 90, 44, **big)]
    elif top == "lamp":
        parts += [stack(c - side_ * 4, w * 0.55, h * 0.55, 240, 45, **big), stack(c, w * 0.32, h, 200, 46, **big), stack(c - side_ * w, 2.4, h * 0.35, 90, 47, **big)]
    else:
        parts += [stack(c, w * 0.50, h, 260, 48 + i, **big), stack(c - side_ * w * 0.85, w * 0.32, h * 0.6, 140, 58 + i, **big), stack(c + side_ * w * 0.9, w * 0.24, h * 0.3, 90, 68 + i, **big)]
rocks["out at sea"] = join(parts)
for name, (v, t) in rocks.items():
    print("%5d triangles %s" % (len(t), name))

# --- The picture ----------------------------------------------------------------------------------------------------

SIZE = 2048
SPAN = 154.0  # Metres each way the picture covers.


def hexes(*names):
    return np.array([[int(n[i:i + 2], 16) for i in (0, 2, 4)] for n in names], "f4")


GRASS = {"long_sand": hexes("6a7a48", "879355", "b1b071"), "river_mouth": hexes("3f5639", "536c45", "7a8a57"), "grass_shoulder": hexes("a08a48", "bfa757", "dac67d"),
    "sounding_caves": hexes("8f8447", "ad9553", "c9ad69"), "washing_cove": hexes("5c7a42", "7a9850", "9cab62")}
ROCK = {"long_sand": hexes("a8947a")[0], "river_mouth": hexes("8d8f80")[0], "grass_shoulder": hexes("b98f6c")[0], "sounding_caves": hexes("b8704a")[0], "washing_cove": hexes("9c9486")[0]}
SAND = {"long_sand": hexes("ecd6a2")[0], "river_mouth": hexes("c9b287")[0], "grass_shoulder": hexes("dcb98a")[0], "sounding_caves": hexes("d3a077")[0], "washing_cove": hexes("e6d6b2")[0]}
TILE = {"long_sand": hexes("f3deae", "ecd79c", "b9c274"), "river_mouth": hexes("cdb98a", "8fae62", "5f9a55"), "grass_shoulder": hexes("dcb487", "b5a968", "a3a564"),
    "sounding_caves": hexes("cf9a6c", "b98058", "a86c4a"), "washing_cove": hexes("ead7ac", "93b866", "7aa85a")}


def paint_from_above():
    ax = ((np.arange(SIZE) + 0.5) / SIZE * 2 - 1) * SPAN
    x, z = np.meshgrid(ax.astype("f4"), ax.astype("f4"))
    q = [((z + HALF) / STEP), ((x + HALF) / STEP)]
    at = lambda f: nd.map_coordinates(f.astype("f4"), q, order=1, mode="nearest")
    h, slope, opened, coast, wood, path_gap, landing = at(H), at(SLOPE), at(OPEN), at(COAST), at(WOOD), at(np.minimum(gap_ok, 20)), at(near_landing)
    weights = {p: at(W[p]) for p in ORDER}
    # Brush strokes: grains of paint pulled along the fall of the ground, and round in swirls where it is flat.
    sx, sz = at(gx), at(gz)
    swirl = fbm(x, z, 24, 201, 2) * 4
    dx, dz = sx * 2 + 0.35 * np.cos(swirl), sz * 2 + 0.35 * np.sin(swirl)
    long = np.hypot(dx, dz) + 1e-6
    dx, dz = dx / long, dz / long
    grain = nd.gaussian_filter(np.random.default_rng(3).normal(size=(SIZE, SIZE)).astype("f4"), 0.85)
    jj, ii = np.mgrid[0:SIZE, 0:SIZE].astype("f4")
    stroke = np.zeros((SIZE, SIZE), "f4")
    for k in range(-7, 8):
        stroke += nd.map_coordinates(grain, [jj + dz * k * 1.1, ii + dx * k * 1.1], order=1, mode="wrap") * (1 - abs(k) / 9)
    stroke /= stroke.std()
    patch = fbm(x, z, 11, 211, 4)
    broad = fbm(x, z, 32, 221, 3)
    tone = np.clip(0.5 + 0.10 * stroke + 0.42 * patch + 0.30 * broad, 0, 1)
    tone = mix(tone, smooth(0.34, 0.37, tone) * 0.36 + smooth(0.62, 0.65, tone) * 0.36 + 0.12, 0.75)[..., None]  # Flat dabs with edges, not a smear.
    ramp = lambda c: np.where(tone < 0.5, mix(c[0], c[1], smooth(0.1, 0.5, tone)), mix(c[1], c[2], smooth(0.5, 0.92, tone)))
    col = sum(ramp(GRASS[p]) * weights[p][..., None] for p in ORDER)
    lay = lambda c, k: mix(col, c, np.clip(k, 0, 1)[..., None])
    # High up the grass is thin and dry.
    col = lay(ramp(hexes("7d7d52", "989364", "b8ad7c")), smooth(24, 40, h + 5 * patch) * 0.8)
    # Under trees: dark, brown and green.
    col = lay(ramp(hexes("394f2f", "4a5d35", "67663c")), smooth(0.46, 0.54, wood + 0.10 * stroke + 0.35 * patch) * 0.85)
    # Rock where it is steep.
    rocky = sum(ROCK[p] * weights[p][..., None] for p in ORDER)
    bare = smooth(0.72, 0.95, slope * (1 - 0.7 * at(fields)) - 0.45 * smooth(0.3, 0.6, weights["river_mouth"]) + 0.10 * stroke + 0.15 * patch) * (h > 0.1)
    col = lay(rocky * (0.86 + 0.13 * np.clip(stroke, -1.5, 1.5) * 0.7 + 0.1 * patch)[..., None], bare)
    # Sand: dry, then wet where the sea has been, with the lines it leaves.
    sand = sum(SAND[p] * weights[p][..., None] for p in ORDER) * (1.0 + 0.025 * np.clip(stroke, -2, 2) + 0.05 * (patch > 0.1) - 0.04 * (patch < -0.25))[..., None]
    beach = at(BEACH)
    dune = at(dunes)
    col = lay(sand, np.maximum(smooth(0.44, 0.52, beach + 0.07 * stroke + 0.2 * patch) * (1 - smooth(0.8, 1.0, slope)), dune * smooth(0.06, 0.12, 0.30 - 0.9 * patch + 0.10 * stroke + 0.35 * slope)))
    tide = h + 0.10 * patch + 0.03 * stroke
    col = col * mix(1.0, np.array([0.70, 0.66, 0.62]), (smooth(0.10, 0.04, tide) * (1 - bare))[..., None])
    for line, dark in ((0.13, 0.82), (0.42, 0.88)):
        col = col * (1 - (1 - dark) * smooth(0.035, 0.012, np.abs(tide - line)) * (1 - bare))[..., None]
    # Old fields: each a slightly different green, mown in lines.
    f = at(fields) * (1 - bare)
    t = np.floor(at(calm) / STEP_UP + 0.06)
    tilled = np.array([[0.92, 0.98, 0.80], [1.10, 1.06, 0.84], [1.0, 1.0, 1.0], [1.16, 1.02, 0.74]])[(t.astype(int) * 7 + np.floor(nd.map_coordinates(frame("washing_cove", X, Z)[0].astype("f4"), q, order=1) / 13 + 100).astype(int) * 3) % 4]
    mown = 0.94 + 0.10 * (np.sin(at(calm) * 2 * np.pi / STEP_UP * 5) > 0)
    col = col * mix(1.0, tilled * mown[..., None], smooth(0.8, 0.95, f)[..., None])
    # The path: pale and worn in the middle, darker where the grass hangs over it.
    wide = 0.62 + 0.22 * fbm(x, z, 3.0, 251, 2) + 0.05 * stroke
    col = col * (1 - 0.30 * smooth(wide + 0.55, wide + 0.05, path_gap) * (h > 0.3))[..., None]
    col = lay(hexes("efdcb0")[0] * mix(1.0, sum(SAND[p] * weights[p][..., None] for p in ORDER) / 220, 0.6) * (0.98 + 0.03 * np.clip(stroke, -2, 2))[..., None], smooth(wide + 0.08, wide - 0.08, path_gap) * (h > 0.25))
    # The stream, white where it runs fast.
    rx2, rz2 = frame("river_mouth", x, z)
    b2, wet_y = at(np.minimum(flow_gap, 9)) + 0.25 * fbm(x, z, 2.5, 261, 2), at(flow_y)
    in_bed = (rz2 < -23.4) & (rz2 > -108)
    fast = smooth(0.012, 0.05, np.hypot(*np.gradient(wet_y)) * smooth(1.0, 0.0, b2))
    col = np.where((in_bed & (b2 < 0.35))[..., None], col * 0.62, col)
    water = mix(hexes("3f7f86")[0], hexes("e9f3ee")[0], np.clip(smooth(0.35, 0.9, 0.35 * stroke + 1.5 * fast), 0, 1)[..., None])
    col = np.where((in_bed & (b2 < -0.45))[..., None], water, col)
    # Next to a landing the ground has the colours of its tiles.
    for p in ORDER:
        level = np.clip((h - 0.15) / 0.35, 0, 1.7 if p == "long_sand" else 9)[..., None]
        c = mix(mix(TILE[p][0], TILE[p][1], np.clip(level * 0.6, 0, 1)), TILE[p][2], np.clip(level * 0.5 - 0.8, 0, 1)) * (1.0 + 0.03 * np.clip(stroke, -2, 2) + 0.05 * (patch > 0.1) - 0.04 * (patch < -0.25))[..., None]
        k = smooth(4.2, 0.6, landing + 1.2 * stroke * smooth(0.5, 3, landing)) * (weights[p] > 0.6) * (1 - bare)
        k = k * (1 - smooth(wide + 0.08, wide - 0.08, path_gap)) * smooth(0.02, 0.08, tide)
        col = lay(c, k)
    # The turf on the banks of a long beach runs on up the hill, thinner and in patches, and doesn't stop where the tiles do.
    for p in ASIDE:
        lx, lz = frame(p, x, z)
        out = np.hypot(np.maximum(np.abs(lx - 16.0) - 8.0, 0), np.maximum(np.abs(lz) - 8.0, 0))
        k = smooth(-0.05, 0.05, (np.minimum(h, 1.7) - 1.14) * 1.5 + 0.10 * stroke + 0.5 * patch - 0.13 * np.clip(out - 1.0, 0, None) + 0.35 * smooth(1.2, 0.0, out))
        turf = {"long_sand": hexes("b7b76c", "a9ad60"), "grass_shoulder": hexes("d6ba7c", "c6ad74")}[p]
        k = k * (weights[p] > 0.6) * (1 - smooth(wide + 0.08, wide - 0.08, path_gap)) * (h > 0.9)
        col = lay(mix(turf[0], turf[1], smooth(-0.2, 0.3, patch)[..., None]) * (1.0 + 0.03 * np.clip(stroke, -2, 2))[..., None], k)
    # Whatever grows on top of the rocks in the sea.
    per = SIZE / (2 * SPAN)
    for p in ("grass_shoulder", "sounding_caves"):
        v = rocks[p][0]
        for q_ in v[v[:, 1] > 4]:
            a, b = int((q_[2] + SPAN) * per), int((q_[0] + SPAN) * per)
            col[a - 9:a + 10, b - 9:b + 10] = (ramp(GRASS[p]) * 0.95)[a - 9:a + 10, b - 9:b + 10]
    # Soft shade in hollows, and under every tree and stone.
    dark = np.ones((SIZE, SIZE), "f4")
    per = SIZE / (2 * SPAN)
    for t in things:
        kind = KINDS[int(t[0])]
        reach = {"wall": 0.0, "mouth": 0.0, "hut": 2.2, "clump": 0.45, "boulder": 1.35, "shrub": 0.85, "shrub_flower": 0.85}.get(kind, 0.95) * t[5]
        if reach <= 0:
            continue
        cx2, cz2 = (t[1] + SPAN) * per, (t[3] + SPAN) * per
        n = int(reach * per) + 2
        a, b, c, d = max(0, int(cz2) - n), min(SIZE, int(cz2) + n), max(0, int(cx2) - n), min(SIZE, int(cx2) + n)
        if a < b and c < d:
            dd = np.hypot(ii[a:b, c:d] - cx2, jj[a:b, c:d] - cz2) / per / reach
            dark[a:b, c:d] = np.minimum(dark[a:b, c:d], 1 - 0.55 * smooth(1.0, 0.25, dd))
    col = col * (dark * mix(0.62, 1.0, np.clip((opened - 0.35) / 0.65, 0, 1)))[..., None]
    return np.clip(col, 0, 255).astype("u1")


def shade_from_above():
    """Where leaves are, seen from above. The game slides it along with the sun."""
    n = 1024
    per = n / (2 * SPAN)
    out = np.zeros((n, n), "f4")
    jj, ii = np.mgrid[0:n, 0:n].astype("f4") + 0.5
    for t in things:
        kind = KINDS[int(t[0])]
        reach = {"palm_tall": 1.9, "palm_lean": 1.9, "broadleaf": 1.9, "tree_fern": 1.6, "banksia": 1.5}.get(kind, 0) * t[5]
        if reach <= 0:
            continue
        cx2, cz2 = (t[1] + SPAN) * per, (t[3] + SPAN) * per
        m = int(reach * per) + 2
        a, b, c, d = max(0, int(cz2) - m), min(n, int(cz2) + m), max(0, int(cx2) - m), min(n, int(cx2) + m)
        dx, dy = ii[a:b, c:d] - cx2, jj[a:b, c:d] - cz2
        way = np.arctan2(dy, dx) + t[4]
        edge_ = 1 + (0.22 * np.cos(way * 8) if "palm" in kind or kind == "tree_fern" else 0.10 * np.cos(way * 5 + 1))
        out[a:b, c:d] = np.maximum(out[a:b, c:d], smooth(1.0, 0.75, np.hypot(dx, dy) / per / reach / edge_))
    return (out * 255).astype("u1")


def picture(name, h, col, sun=(-0.6, 0.55, -0.6)):
    q = np.linspace(0, N - 1, 1400)
    a, b = np.meshgrid(q, q, indexing="ij")
    gz, gx = np.gradient(nd.map_coordinates(h, [a, b], order=1), HALF * 2 / 1400)
    nrm = np.stack([-gx, np.ones_like(gx), -gz], -1)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    s = np.array(sun) / np.linalg.norm(sun)
    lit = 0.35 + 0.75 * np.clip(nrm @ s, 0, 1)
    base = np.zeros((1400, 1400, 3)) + (60, 90, 150)
    u = ((a / (N - 1) * 2 - 1) * HALF / SPAN * 0.5 + 0.5) * SIZE
    v = ((b / (N - 1) * 2 - 1) * HALF / SPAN * 0.5 + 0.5) * SIZE
    ok = (nd.map_coordinates(h, [a, b], order=1) > 0) & (u >= 0) & (v >= 0) & (u < SIZE) & (v < SIZE)
    base[ok] = col[u[ok].astype(int), v[ok].astype(int)]
    Image.fromarray(np.clip(base * lit[..., None], 0, 255).astype("u1")).save(os.path.join(WORK, name))


colour = paint_from_above()
picture("hill.png", H, colour)
if QUICK:
    sys.exit()
Image.fromarray(colour).save("game/look/tex/land.png")
Image.fromarray(shade_from_above()).save("game/look/tex/land_shade.png")

# --- The mesh ---------------------------------------------------------------------------------------------------------


def triangles(budget):
    """Points where they matter most: finely beside landings and along the water, coarsely on top."""
    pts = [np.array([[-HALF, -HALF], [HALF, -HALF], [-HALF, HALF], [HALF, HALF]])]
    vals = [np.full(4, FLOOR)]
    fixed = []
    edges = [(p, None, *TILES[p], along, ends, line, 0.0) for p in ORDER for first in [TILES[p][1]]
        for along, ends, line in [("z", (first, 8.0), -8.0), ("z", (first, -8.0 if p in ASIDE else 8.0), 8.0), ("x", (-8.0, 8.0), first), ("x", (-8.0, 8.0), 8.0)]]
    for p, q in ASIDE.items():
        edges += [(p, q, *tiles(q), along, ends, line, 16.0) for along, ends, line in [("z", (-8.0, 8.0), 8.0), ("x", (-8.0, 8.0), -8.0), ("x", (-8.0, 8.0), 8.0)] if not (p in ABOVE and along == "x" and line == -8.0)]
    for p, q in ABOVE.items():
        edges += [(p, q, tiles(q)[0], -24.0, along, ends, line, 16.0) for along, ends, line in [("z", (-24.0, -8.0), 8.0), ("x", (-8.0, 8.0), -24.0)]]
    for p, q, t, first, along, ends, line, shift in edges:
        rows = len(t)
        s = np.arange(ends[0], ends[1] + 0.01, 1.0)
        s = np.unique(np.r_[s - 0.06, s + 0.06, s[:-1] + 0.5])
        s = s[(s >= ends[0]) & (s <= ends[1])]
        for out, drop in ((0.03, 0.0), (-0.30, 0.6)):
            w = line + np.sign(line - (0 if along == "z" else (first + 8) / 2)) * out
            lx, lz = (np.full(len(s), w), s) if along == "z" else (s, np.full(len(s), w))
            # What the ground really is at its edge, and not the heights of the tiles, which would leave a stair along it.
            g = GROUND[q or p]
            a, b = np.clip(((lx + 8) * 8).astype(int), 0, 127), np.clip(((lz - first) * 8).astype(int), 0, len(g) - 1)
            v = g[b, a]
            lx, lz = outwards(p, lx + shift, lz)
            fixed.append(np.c_[lx, lz])
            pts.append(np.c_[lx, lz])
            vals.append(np.where(v > 0, v - 0.05, -1.1) - drop)
    pts, vals = np.concatenate(pts), np.concatenate(vals)
    j, i = np.mgrid[0:N:2, 0:N:2]
    j, i = j.ravel(), i.ravel()
    keep = (H[j, i] > -2.6) & ~under[j, i]
    j, i = j[keep], i[keep]
    P, V = np.c_[X[j, i], Z[j, i]], H[j, i]
    fine = 0.055 + 0.40 * smooth(6, 70, near_landing[j, i]) + 0.25 * smooth(40, 90, near_landing[j, i])
    fine = np.where(np.abs(V) < 0.5, np.minimum(fine, 0.16), fine)
    fine = np.where(V < -0.8, 0.6, fine)
    fine = np.where(flow_gap[j, i] < 1.6, np.minimum(fine, 0.13), fine)  # Or the ground would come up through the river.
    # A thin even net first, so that nothing big is missed.
    sel = np.random.default_rng(1).random(len(P)) < 0.004
    pts, vals = np.concatenate([pts, P[sel]]), np.concatenate([vals, V[sel]])
    for go in range(40):
        d = Delaunay(pts)
        s = d.find_simplex(P)
        ok = s >= 0
        T = d.transform[s]
        b = np.einsum("nij,nj->ni", T[:, :2], P - T[:, 2])
        c = np.c_[b, 1 - b.sum(1)]
        guess = (vals[d.simplices[s]] * c).sum(1)
        err = np.where(ok, np.abs(guess - V) / fine, 0)
        order = np.lexsort((-err, s))
        first_of = np.r_[True, s[order][1:] != s[order][:-1]]
        worst = order[first_of]
        worst = worst[err[worst] > 1.0]
        room = budget - len(pts)
        print("  %2d: %d points, %d still off" % (go, len(pts), len(worst)), flush=True)
        if len(worst) == 0 or room <= 0:
            break
        worst = worst[np.argsort(-err[worst])][:min(room, max(1200, len(worst) // 2))]
        pts, vals = np.concatenate([pts, P[worst]]), np.concatenate([vals, V[worst]])
    return pts, vals, Delaunay(pts).simplices


pts, vals, tris = triangles(22000)
mid = pts[tris].mean(1)
high = vals[tris].max(1)
inside_ = at_grid(under.astype("f4"), pts[:, 0], pts[:, 1], 0) > 0.5
tris = tris[(high > -0.7) & ~(inside_[tris].all(1) & (at_grid(near_landing, mid[:, 0], mid[:, 1]) <= 0) & (at_grid(nd.binary_erosion(under, iterations=3).astype("f4"), mid[:, 0], mid[:, 1], 0) > 0.5))]
V3 = np.c_[pts[:, 0], vals, pts[:, 1]].astype("f4")
face = np.cross(V3[tris[:, 1]] - V3[tris[:, 0]], V3[tris[:, 2]] - V3[tris[:, 0]])
turn = face[:, 1] < 0
tris[turn] = tris[turn][:, [0, 2, 1]]
face[turn] *= -1
face /= np.linalg.norm(face, axis=1, keepdims=True) + 1e-9
soft_z, soft_x = np.gradient(nd.gaussian_filter(H, 1.5), STEP)
earth = np.c_[-at_grid(soft_x, pts[:, 0], pts[:, 1]), np.ones(len(pts)), -at_grid(soft_z, pts[:, 0], pts[:, 1])]
earth /= np.linalg.norm(earth, axis=1, keepdims=True)
# Beside a landing the slope at a point includes the drop under the tiles, which nobody sees.
beside_tiles = at_grid(near_landing, pts[:, 0], pts[:, 1]) < 0.8
earth[beside_tiles] = np.array([0, 1.0, 0]) * 0.8 + earth[beside_tiles] * 0.2
earth /= np.linalg.norm(earth, axis=1, keepdims=True)
mid = pts[tris].mean(1)
stony = (face[:, 1] < 0.80 - 0.18 * smooth(0.3, 0.6, at_grid(W["river_mouth"], mid[:, 0], mid[:, 1]))) & (at_grid(near_landing, mid[:, 0], mid[:, 1]) > 1.2)
rock_col = sum(ROCK[p][None] / 255 * at_grid(W[p], pts[:, 0], pts[:, 1])[:, None] for p in ORDER)
rock_col = mix(rock_col, np.array([0.47, 0.49, 0.32]), at_grid(fields, pts[:, 0], pts[:, 1])[:, None])  # The banks between the old fields are earth.
open_ = at_grid(OPEN, pts[:, 0], pts[:, 1])
print("%d points, %d triangles, %d of them rock" % (len(pts), len(tris), stony.sum()))

ang = np.arctan2(*pts[tris].mean(1).T)
rad = np.hypot(*pts[tris].mean(1).T)
gap5 = 2 * np.pi / 5
near_i = np.round(ang / gap5).astype(int) % 5
off = (ang - near_i * gap5 + np.pi) % (2 * np.pi) - np.pi
piece = np.where(rad < 84, 10 + near_i, np.where(np.abs(off) < np.radians(13), near_i, 5 + np.where(off > 0, near_i, (near_i - 1) % 5)))
# The rocks in the sea count as land for whoever asks how high the ground is, so that the sea breaks round them.
KNOWN = H.copy()
for p in ("grass_shoulder", "sounding_caves"):
    v = rocks[p][0]
    foot_ = v[(v[:, 1] > -0.6) & (v[:, 1] < 0.7)]
    for q_ in foot_:
        KNOWN[np.hypot(X - q_[0], Z - q_[2]) < 0.8] = 0.6


def put_piece(f, v, n, c, idx):
    np.array([len(v), idx.size], "<u4").tofile(f)
    for a in (v, n, c):
        a.astype("<f4").tofile(f)
    idx.astype("<u4").tofile(f)


with open(os.path.join(WORK, "land.bin"), "wb") as f:
    small = KNOWN[::2, ::2].astype("<f2")
    np.array([small.shape[0], 15 + len(rocks), len(things)], "<u4").tofile(f)
    small.tofile(f)
    for p in range(15):
        t, s = tris[piece == p], stony[piece == p]
        fn = face[piece == p]
        soil = t[~s]
        used, back = np.unique(soil, return_inverse=True)
        rk = t[s].ravel()
        sharp = np.repeat(fn[s], 3, 0) * 0.8 + earth[rk] * 0.2
        sharp /= np.linalg.norm(sharp, axis=1, keepdims=True) + 1e-9
        v = np.r_[V3[used], V3[rk]]
        n = np.r_[earth[used], sharp]
        c = np.c_[np.r_[rock_col[used], rock_col[rk]], np.r_[open_[used], open_[rk]]]
        idx = np.r_[back.ravel(), len(used) + np.arange(len(rk))].reshape(-1, 3)[:, [0, 2, 1]]
        put_piece(f, v, n, c, idx)
    for name, (v, t) in rocks.items():
        a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
        fn = np.cross(b - a, c - a)
        fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-9
        vn = np.zeros_like(v)
        for i in range(3):
            np.add.at(vn, t[:, i], fn)
        vn /= np.linalg.norm(vn, axis=1, keepdims=True) + 1e-9
        p = v[t].reshape(-1, 3)
        n = np.repeat(fn, 3, 0) * 0.75 + vn[t].reshape(-1, 3) * 0.25
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        open_ = np.clip(0.62 + 0.38 * n[:, 1] + 0.05 * p[:, 1], 0.45, 1.0) * mix(0.6, 1.0, smooth(0.2, 1.6, p[:, 1]))
        col = np.tile((ROCK[name] if name in ROCK else hexes("948673")[0]) / 255, (len(p), 1))
        put_piece(f, p, n, np.c_[col, open_], np.arange(len(p)).reshape(-1, 3)[:, [0, 2, 1]])
    things.astype("<f4").tofile(f)
if GODOT:
    subprocess.run([GODOT, "--headless", "--path", "game", "-s", "res://tests/store_island.gd", "--", os.path.abspath(os.path.join(WORK, "land.bin"))], check=True)
