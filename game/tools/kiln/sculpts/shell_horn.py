"""Long horn, as an auger has: whorls in a row, each smaller than the last, with a groove between each pair. It is one piece,
and its gardens lie sunk in its back with the shell's own rim round them. Metres where the home is, x and z as in Home.at().
Heights come from data/shells.json, squares from Content.TERRACE_RECTS and LAND_RECTS; tests/shells_test.gd compares them."""
from clay import *
from shell import _lip, _throat, _barnacle
from scipy.ndimage import gaussian_filter, minimum_filter

BEDS = {"terrace_1": (0, 0, 6, 6), "terrace_2": (0, -4, 7, 4), "terrace_3": (-2, -10, 6, 6), "terrace_4": (-3, -14, 12, 4), "terrace_5": (-7, -10, 5, 6),
        "terrace_6": (7, -10, 5, 6), "terrace_7": (9, -4, 4, 6), "terrace_8": (-7, -4, 5, 4), "horn_1": (-3, -18, 11, 4), "horn_2": (-3, -24, 8, 6), "horn_3": (-3, -28, 5, 4), "horn_4": (4, -10, 3, 1), "horn_5": (8, 0, 1, 2)}
LAID = {"terrace_1": [(-3, 0, 3, 3), (6, 0, 2, 6)], "terrace_2": [(-2, -4, 2, 4), (7, -4, 2, 4)], "terrace_3": [(4, -9, 3, 5)]}
WHORLS = [(-.8, -3.9, 13.0, 9.6, 7.4), (-.2, -15.9, 8.9, 5.5, 6.6), (-2.1, -22.9, 6.5, 4.2, 5.7), (-3.7, -28.1, 4.6, 3.1, 4.7),
          (-4.9, -31.7, 3.0, 2.2, 3.5), (-5.7, -34.0, 1.8, 1.5, 2.3), (-6.2, -35.6, 1.0, 1.1, 1.3)]  # Middle x and z, half as wide, half as long, half as high.
CREAM, SECOND, BROAD, NARROW, SEAM = "f6ead6", "e6d0ae", "b4513f", "4f8d8c", "a98b72"  # The bands are stored in the first shell's colours: ShellLook.recolour
SIZE = .15


def _about():
    return json.load(open(here + "/../../data/shells.json"))["3"]


def _bend(knots, y):
    """Through these points, level at each."""
    k = np.array(sorted(knots), float); y = np.clip(y, k[0, 0], k[-1, 0]); i = np.clip(np.searchsorted(k[:, 0], y, "right") - 1, 0, len(k) - 2)
    return k[i, 1] + (k[i + 1, 1] - k[i, 1]) * step(0, 1, (y - k[i, 0]) / (k[i + 1, 0] - k[i, 0]))


def _roll(x, z):
    r = _about()["roll"]; u, v = x + 3.3, z + 1.7
    d = np.maximum(np.abs(u - _bend(r["middle"], v)) - r["level"], 0)
    return _bend(r["along"], v) - r["down"] * (np.sqrt(d * d + 1) - 1)


def _off(x, z, r):
    a, b, w, h = r; qx, qz = np.abs(x - (a - 3.3 + w / 2)) - w / 2, np.abs(z - (b - 1.7 + h / 2)) - h / 2
    return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0)


def _whorls(x, y, z):
    out = None
    for i, (cx, cz, a, c, b) in enumerate(WHORLS):
        up = y - min(6.3, .6 + b); b2 = np.where(up > 0, b * 1.25, min(5.9, b))
        k = (np.abs((x - cx - .10 * (z - cz)) / a) ** 2.7 + np.abs((z - cz) / c) ** 2.3 + np.abs(up / b2) ** 2.3) ** (1 / 2.3)
        d = (k - 1) * min(a, c, b) * .9
        out = d if out is None else melt(out, d, .55)
    return out


def _across(p):
    """How far along the winding a place is. A band runs once round for each whorl and leans as it goes, so they wind and don't ring."""
    x, y, z = p.T; cx = np.interp(-z, [-4, 16, 23, 28, 36], [-.8, -.2, -2.1, -3.7, -6.2])
    a = np.arctan2(x - cx, y - 4.5) / (2 * np.pi)
    far = np.interp(-z, [-5, 4, 12, 20.6, 26.4, 30.5, 33.3, 36.8], [0, 1, 2, 3, 4, 5, 6, 7])  # Counted in whorls, two for the largest, so that bands narrow with them.
    return far - a * .55 + .035 * noise(p, 5.0, 5, octaves=1)


def _look(p, n):
    far = _across(p); w = np.floor(far); t = far - w
    grow = .5 + .5 * noise(np.stack([far * 16, far * 0, far * 0 + 3.1], -1), 1.0, 2)  # Each season of growth a little lighter or darker.
    c = mix(CREAM, SECOND, .25 + .55 * grow)
    t = t + .025 * noise(p, 2.2, 6, octaves=1)
    c = mix(c, BROAD, (.74 + .2 * grow) * step(.10, .26, t) * step(.58, .44, t))
    c = mix(c, NARROW, (.66 + .2 * grow) * step(.64, .74, t) * step(.88, .78, t))
    c = mix(c, SEAM, .35 * np.maximum(step(.05, .0, t), step(.95, 1.0, t)))
    return c


def shell_horn():
    P = space((-15, .3, -37.5), (13.5, 13.4, 5.6), SIZE); x, y, z = P[..., 0], P[..., 1], P[..., 2]
    X, Z = x[:, 0], z[:, 0]; high = _about()["high"]; roll = _roll(X, Z)
    each = {k: np.min([_off(X, Z, r) for r in [BEDS[k]] + LAID.get(k, [])], axis=0) for k in BEDS}
    beds = gaussian_filter(np.min([_off(X, Z, r) for r in BEDS.values()], axis=0), .4 / SIZE)
    q = np.min(list(each.values()), axis=0)
    near = np.argmin(list(each.values()), axis=0); ground = np.array([high[k] for k in each])[near] + roll
    soft = gaussian_filter(ground, 1.0 / SIZE); q_ = gaussian_filter(q, .5 / SIZE)
    low = gaussian_filter(minimum_filter(ground, int(2.0 / SIZE)), .3 / SIZE) - .55
    # Level with the lawn beside it, then over and down.
    rim = soft + .10 - .16 * np.maximum(q_ - .9, 0) ** 1.7
    d = -melt(-_whorls(x, y, z), -(y - rim[:, None]) * .8, 1.5)
    d = carve(d, np.maximum(beds[:, None] - .30, low[:, None] - y), .22)
    d = carve(d, np.maximum(q_[:, None] - .30, (soft - .16)[:, None] - y), .22)  # Boards can be laid there, so it stays just under them.
    d = np.maximum(d, .5 - y)
    side = step(8.5, 5.5, np.abs(x))
    d = carve(d, (3.75 + 1.2 * (1 - side)) - z + 9 * step(8.6, 8.9, y) * (np.abs(x) > 99), .5)
    d = carve(d, 4.52 - z, .2)
    m = np.hypot(x / 4.75, (y - 4.65) / 3.15)
    d = carve(d, np.maximum((m - 1) * 3.0, -3.6 - z), .3)
    from scipy.ndimage import map_coordinates
    def under(p):  # Well under a lawn.
        at = [(p[:, 0] - P[0, 0, 0, 0]) / SIZE, (p[:, 2] - P[0, 0, 0, 2]) / SIZE]
        return (map_coordinates(beds, at, order=1) < -.5) & (p[:, 1] > 6.5)
    def color(p, n):
        c = _look(p, n); y_ = p[:, 1]
        return mix(c, "5c8f5e", .85 * step(4.0, 1.4, y_ + .7 * noise(p, 2.4, 3)))
    parts = [cast(d, P, tris=15000, color=color, stuff="crab_shell", keep=lambda p, n: (p[:, 1] < .62) | under(p), paint=.9, scale=1.6)]
    parts += [moved(each_, size=1.5) for each_ in [_lip(), _throat()]]
    return [moved(p, size=1 / 1.5) for p in parts]


FAR = {"shell_horn": (.5, .14, 900)}
