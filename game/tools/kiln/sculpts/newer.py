"""What the shells in data/shells.json have in common: where their gardens lie, and how a body is cut to fit under them.
Metres where the home is, x and z as in Home.at(). Heights come from data/shells.json, squares are Content.TERRACE_RECTS and
LAND_RECTS; tests/shells_test.gd compares them. A body is any solid, cut off level with its lawns."""
from clay import *
from scipy.ndimage import gaussian_filter, minimum_filter, map_coordinates

BEDS = {"terrace_1": (0, 0, 6, 6), "terrace_2": (0, -4, 7, 4), "terrace_3": (-2, -10, 6, 6), "terrace_4": (-3, -14, 12, 4), "terrace_5": (-7, -10, 5, 6),
        "terrace_6": (7, -10, 5, 6), "terrace_7": (9, -4, 4, 6), "terrace_8": (-7, -4, 5, 4), "terrace_9": (9, -14, 4, 4), "terrace_10": (-7, -14, 4, 4),
        "hill_1": (-3, -18, 11, 4), "hill_2": (-3, -24, 8, 6), "hill_3": (-3, -28, 5, 4), "hill_4": (4, -10, 3, 1), "hill_5": (8, 0, 1, 2),
        "hill_6": (13, -12, 4, 10), "hill_7": (12, -10, 1, 6), "hill_8": (-11, -12, 4, 10)}
LAID = {"terrace_1": [(-3, 0, 3, 3), (6, 0, 2, 6)], "terrace_2": [(-2, -4, 2, 4), (7, -4, 2, 4)], "terrace_3": [(4, -9, 3, 5)]}
CREAM, SECOND, BROAD, NARROW, SEAM = "f6ead6", "e6d0ae", "b4513f", "4f8d8c", "a98b72"  # The bands are stored in the first shell's colours: ShellLook.recolour
SIZE = .15


def about(n):
    return json.load(open(here + "/../../data/shells.json"))[str(n)]


def bend(knots, y):
    """Through these points, level at each."""
    k = np.array(sorted(knots), float); y = np.clip(y, k[0, 0], k[-1, 0]); i = np.clip(np.searchsorted(k[:, 0], y, "right") - 1, 0, len(k) - 2)
    return k[i, 1] + (k[i + 1, 1] - k[i, 1]) * step(0, 1, (y - k[i, 0]) / (k[i + 1, 0] - k[i, 0]))


def roll(r, x, z):
    u, v = x + 3.3, z + 1.7
    d = np.maximum(np.abs(u - bend(r["middle"], v)) - r["level"], 0)
    return bend(r["along"], v) - r["down"] * (np.sqrt(d * d + 1) - 1) + (bend(r["across"], u) if "across" in r else 0)


def off(x, z, r):
    a, b, w, h = r; qx, qz = np.abs(x - (a - 3.3 + w / 2)) - w / 2, np.abs(z - (b - 1.7 + h / 2)) - h / 2
    return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0)


def look(far, p, broad=(.10, .26, .44, .58), narrow=(.64, .74, .78, .88), wobble=.025):
    """Bands by how far along the winding a place is, one of each in every whole number."""
    w = np.floor(far); t = far - w
    grow = .5 + .5 * noise(np.stack([far * 16, far * 0, far * 0 + 3.1], -1), 1.0, 2)  # Each season of growth a little lighter or darker.
    c = mix(CREAM, SECOND, .25 + .55 * grow)
    t = t + wobble * noise(p, 2.2, 6, octaves=1)
    c = mix(c, BROAD, (.74 + .2 * grow) * step(broad[0], broad[1], t) * step(broad[3], broad[2], t))
    c = mix(c, NARROW, (.66 + .2 * grow) * step(narrow[0], narrow[1], t) * step(narrow[3], narrow[2], t))
    return mix(c, SEAM, .35 * np.maximum(step(.05, .0, t), step(.95, 1.0, t)))


def box(low, high):
    return space(low, high, SIZE)


def body(n, P, solid, color, above=None, gap=0, tris=15000):
    """The shell: `solid` cut off level with the lawns beside it, `above` standing higher round them from `gap` metres away, and the crab's hole in front."""
    from shell import _lip, _throat
    it = about(n); high = it["high"]; x, y, z = P[..., 0], P[..., 1], P[..., 2]
    X, Z = x[:, 0], z[:, 0]; rolled = roll(it["roll"], X, Z)
    each = {k: np.min([off(X, Z, r) for r in [BEDS[k]] + LAID.get(k, [])], axis=0) for k in high}
    beds = gaussian_filter(np.min([off(X, Z, BEDS[k]) for k in high], axis=0), .4 / SIZE)
    q = np.min(list(each.values()), axis=0)
    near = np.argmin(list(each.values()), axis=0); ground = np.array([high[k] for k in each])[near] + rolled
    soft = gaussian_filter(ground, 1.0 / SIZE); q_ = gaussian_filter(q, .5 / SIZE)
    low = gaussian_filter(minimum_filter(ground, int(2.0 / SIZE)), .3 / SIZE) - .55
    rim = soft + .10 - .16 * np.maximum(q_ - .9, 0) ** 1.7  # Level with the lawn beside it, then over and down.
    d = -melt(-solid, -(y - rim[:, None]) * .8, 1.5)
    if above is not None:
        if gap: above = -melt(-above, -(gap - q_[:, None]) * .75, 1.2)
        d = melt(d, above, .5)
    d = carve(d, np.maximum(beds[:, None] - .30, low[:, None] - y), .22)
    d = carve(d, np.maximum(q_[:, None] - .30, (soft - .16)[:, None] - y), .22)  # Boards can be laid there, so it stays just under them.
    d = np.maximum(d, .5 - y)
    side = step(8.5, 5.5, np.abs(x))
    d = carve(d, (3.75 + 1.2 * (1 - side)) - z, .5)
    d = carve(d, 4.52 - z, .2)
    m = np.hypot(x / 4.75, (y - 4.65) / 3.15)
    d = carve(d, np.maximum((m - 1) * 3.0, -3.6 - z), .3)
    def under(p):  # Well under a lawn.
        at = [(p[:, 0] - P[0, 0, 0, 0]) / SIZE, (p[:, 2] - P[0, 0, 0, 2]) / SIZE]
        return (map_coordinates(beds, at, order=1) < -.5) & (p[:, 1] > 6.5)
    def color_(p, n):
        y_ = p[:, 1]
        return mix(color(p, n), "9c9a72", .8 * step(4.0, 1.4, y_ + .7 * noise(p, 2.4, 3)))  # Weed where the sea reaches.
    parts = [cast(d, P, tris=tris, color=color_, stuff="crab_shell", keep=lambda p, n: (p[:, 1] < .62) | under(p), paint=.9, scale=1.6)]
    parts += [moved(each_, size=1.5) for each_ in [_lip(), _throat()]]
    return [moved(p, size=1 / 1.5) for p in parts]


def egg(P, at, half, flat=2.3, round_=2.5):
    """A swollen solid, squarer the larger `round_` (seen from above) and `flat` (from the side) are."""
    a, b, c = half; k = ((np.abs((P[..., 0] - at[0]) / a) ** round_ + np.abs((P[..., 2] - at[2]) / c) ** round_) ** (flat / round_) + np.abs((P[..., 1] - at[1]) / b) ** flat) ** (1 / flat)
    return (k - 1) * min(half) * .9
