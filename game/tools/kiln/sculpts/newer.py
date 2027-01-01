"""What the shells in data/shells.json have in common: where their gardens lie, and how a body is cut to fit under them.
Metres where the home is, x and z as in Home.at(). Heights come from data/shells.json, squares are Content.TERRACE_RECTS and
LAND_RECTS; tests/shells_test.gd compares them. A body is any solid, cut off level with its lawns."""
from clay import *
from scipy.ndimage import gaussian_filter, maximum_filter, minimum_filter, map_coordinates

BEDS = {"terrace_1": (0, 0, 6, 6), "terrace_2": (0, -4, 7, 4), "terrace_3": (-2, -10, 6, 6), "terrace_4": (-3, -14, 12, 4), "terrace_5": (-7, -10, 5, 6),
        "terrace_6": (7, -10, 5, 6), "terrace_7": (9, -4, 4, 6), "terrace_8": (-7, -4, 5, 4), "terrace_9": (9, -14, 4, 4), "terrace_10": (-7, -14, 4, 4),
        "hill_1": (-3, -18, 11, 4), "hill_2": (-3, -24, 8, 6), "hill_3": (-3, -28, 5, 4), "hill_4": (4, -10, 3, 1), "hill_5": (8, 0, 1, 2),
        "hill_6": (13, -12, 4, 10), "hill_7": (12, -10, 1, 6), "hill_8": (-11, -12, 4, 10)}
LAID = {"terrace_1": [(-3, 0, 3, 3), (6, 0, 2, 6)], "terrace_2": [(-2, -4, 2, 4), (7, -4, 2, 4)], "terrace_3": [(4, -9, 3, 5)]}
CREAM, SECOND, BROAD, NARROW, SEAM = "f6ead6", "e6d0ae", "b4513f", "4f8d8c", "a98b72"  # The bands are stored in the first shell's colours: ShellLook.recolour
SIZE = .15
TRIS = [6000, 7500, 9500, 13000, 15000]  # For each size.


def _about(n):
    return json.load(open(here + "/../../data/shells.json"))[str(n)]


def _beds(n):
    """{garden: its rectangles} and the same for what can be laid beside them. Those of some shells have shapes of their own."""
    it = _about(n)
    if "parts" not in it:
        return {k: [v] for k, v in BEDS.items()}, LAID
    return {"terrace_1": [BEDS["terrace_1"]], **it["parts"]}, it["land"]


def _bend(knots, y):
    """Through these points, level at each."""
    k = np.array(sorted(knots), float); y = np.clip(y, k[0, 0], k[-1, 0]); i = np.clip(np.searchsorted(k[:, 0], y, "right") - 1, 0, len(k) - 2)
    return k[i, 1] + (k[i + 1, 1] - k[i, 1]) * step(0, 1, (y - k[i, 0]) / (k[i + 1, 0] - k[i, 0]))


def _roll(r, x, z):
    u, v = x + 3.3, z + 1.7
    d = np.maximum(np.abs(u - _bend(r["middle"], v)) - r["level"], 0)
    return _bend(r["along"], v) - r["down"] * (np.sqrt(d * d + 1) - 1) + (_bend(r["across"], u) if "across" in r else 0)


def _off(x, z, r):
    a, b, w, h = r; qx, qz = np.abs(x - (a - 3.3 + w / 2)) - w / 2, np.abs(z - (b - 1.7 + h / 2)) - h / 2
    return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0)


def _look(far, p, broad=(.10, .26, .44, .58), narrow=(.64, .74, .78, .88), wobble=.025):
    """Bands by how far along the winding a place is, one of each in every whole number."""
    w = np.floor(far); t = far - w
    grow = .5 + .5 * noise(np.stack([far * 16, far * 0, far * 0 + 3.1], -1), 1.0, 2)  # Each season of growth a little lighter or darker.
    c = mix(CREAM, SECOND, .25 + .55 * grow)
    t = t + wobble * noise(p, 2.2, 6, octaves=1)
    c = mix(c, BROAD, (.74 + .2 * grow) * step(broad[0], broad[1], t) * step(broad[3], broad[2], t))
    c = mix(c, NARROW, (.66 + .2 * grow) * step(narrow[0], narrow[1], t) * step(narrow[3], narrow[2], t))
    return mix(c, SEAM, .35 * np.maximum(step(.05, .0, t), step(.95, 1.0, t)))


def _body(n, which, low, high, shape, color, gap=0, ridge=None, floor=None, lean=.20):
    """The shell in one of its sizes, the smallest first ("sizes" in data/shells.json). shape(P) gives a solid, which is cut off
    level with the lawns beside it, and what stands higher round them from `gap` metres away, or None. ridge(x, z) says how many metres
    bare shell stands up between two gardens, over the higher of them, and is well under 0 elsewhere. floor(z) is how low
    the shell put under each garden may reach, where the shape itself hangs higher, and `lean` is how fast it gets narrower, in
    metres for each metre down. Then comes the crab's hole."""
    from shell import _lip, _throat
    all_ = json.load(open(here + "/../../data/shells.json")); it = all_[str(n)]; size = all_["sizes"][which]; s = size["wide"]
    then = it["grows"][which] if which < len(it.get("grows", [])) else size.get("ground") if "grows" not in it else None
    ground_ = {k: h for k, h in it["high"].items() if then is None or k in then}; bed, laid = _beds(n)
    at = np.array([0, 9.7, 4.3])  # Smaller towards here: the front of its first garden, which lies as high in every size.
    first = [-7.6, 9.7 - 9.4 * s, -6.0]; last = [7.6, 9.8, 5.0]  # Round the first garden, at least.
    low = np.minimum(at + (np.array(low) - at) * s, first); high = np.maximum(at + (np.array(high) - at) * s, last); high[1] = max(high[1], 13.4)
    P = space(tuple(low), tuple(high), SIZE); Q = at + (P - at) / s
    x, y, z = P[..., 0], P[..., 1], P[..., 2]; x_, y_, z_ = Q[..., 0], Q[..., 1], Q[..., 2]
    solid, above = shape(Q); solid = solid * s; above = None if above is None else above * s
    X, Z = x[:, 0], z[:, 0]; rolled = _roll(it["roll"], X, Z) if "roll" in it else X * 0
    each = {k: np.min([_off(X, Z, r) for r in bed[k] + laid.get(k, [])], axis=0) for k in ground_}
    beds = gaussian_filter(np.min([_off(X, Z, r) for k in ground_ for r in bed[k]], axis=0), .4 / SIZE)
    q = np.min(list(each.values()), axis=0)
    near = np.argmin(list(each.values()), axis=0); ground = np.array([ground_[k] for k in each])[near] + rolled
    soft = gaussian_filter(ground, 1.0 / SIZE); q_ = gaussian_filter(q, .5 / SIZE)
    under_ = gaussian_filter(minimum_filter(ground, int(2.0 / SIZE)), .3 / SIZE) - .55
    if "parts" in it:  # However small it still is, there is shell under each of its gardens.
        under_each = (q_[:, None] - .75 + lean * (soft[:, None] - y)) * .9
        solid = melt(solid, under_each if floor is None else np.maximum(under_each, (floor(z_) - y_) * s), .7)
    rim = soft + .10 - .16 * np.maximum(q_ - .9, 0) ** 1.7  # Level with the lawn beside it, then over and down.
    d = -melt(-solid, -(y - rim[:, None]) * .8, 1.5 * s)
    if above is not None:
        if gap: above = -melt(-above, -(gap - q_[:, None]) * .75, 1.2)
        d = melt(d, above, .5)
    d = carve(d, np.maximum(beds[:, None] - .30, under_[:, None] - y), .22)
    d = carve(d, np.maximum(q_[:, None] - .30, (soft - .16)[:, None] - y), .22)  # Boards can be laid there, so it stays just under them.
    if ridge is not None:
        top = gaussian_filter(maximum_filter(ground, int(1.9 / SIZE)), .35 / SIZE)
        up = (y - (top + ridge(X, Z))[:, None]) * .75
        d = melt(d, np.maximum(up, solid - .2), .18)
    d = np.maximum(d, (.5 - y_) * s)
    side = step(8.5, 5.5, np.abs(x_))
    d = carve(d, (3.75 + 1.2 * (1 - side) - z_) * s, .5)
    d = carve(d, (4.52 - z_) * s, .2)
    m = np.hypot(x_ / 4.75, (y_ - 4.65) / 3.15)
    d = carve(d, np.maximum((m - 1) * 3.0, -3.6 - z_) * s, .3)
    def under(p):  # Well under a lawn. The outside of a shell that leans out lies there too: that looks down, and stays.
        i = [(p[:, 0] - P[0, 0, 0, 0]) / SIZE, (p[:, 2] - P[0, 0, 0, 2]) / SIZE]
        return (map_coordinates(beds, i, order=1) < -.5) & (at[1] + (p[:, 1] - at[1]) / s > 6.5)
    def color_(p, n):
        r = at + (p - at) / s
        return mix(color(r, n), "9c9a72", (.8 if s == 1 else 0) * step(4.0, 1.4, p[:, 1] + .7 * noise(p, 2.4, 3)))  # Weed where the sea reaches.
    parts = [cast(d, P, tris=TRIS[which], color=color_, stuff="crab_shell", keep=lambda p, n: (at[1] + (p[:, 1] - at[1]) / s < .62) | (under(p) & (n[:, 1] > -.15)), paint=.9, scale=1.6)]
    parts += [moved(each_, at=tuple(at * (1 - s)), size=1.5 * s) for each_ in [_lip(), _throat()]]
    return [moved(p, size=1 / 1.5) for p in parts]


def _egg(P, at, half, flat=2.3, round_=2.5):
    """A swollen solid, squarer the larger `round_` (seen from above) and `flat` (from the side) are."""
    a, b, c = half; k = ((np.abs((P[..., 0] - at[0]) / a) ** round_ + np.abs((P[..., 2] - at[2]) / c) ** round_) ** (flat / round_) + np.abs((P[..., 1] - at[1]) / b) ** flat) ** (1 / flat)
    return (k - 1) * min(half) * .9
