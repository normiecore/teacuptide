"""Long horn, as an auger has: whorls in a row, each smaller than the last, with a groove between each pair, lifting to a tip."""
from clay import *
from newer import SIZE, _about, _beds, _body, _look as _bands, _off, gaussian_filter, maximum_filter

WHORLS = [(.8, 3.6, -2.0, 11.7, 7.0, 8.0), (-2.1, 4.6, -12.2, 9.0, 6.2, 4.7), (-5.3, 4.9, -18.3, 7.4, 5.0, 3.6),
          (-7.3, 5.1, -23.0, 5.6, 4.3, 2.9), (-9.2, 5.0, -27.5, 4.5, 3.4, 2.7), (-10.5, 4.9, -31.1, 3.2, 2.5, 2.0)]  # Middle x, y and z, half as wide, high and long.
SEAMS = [5.5, -.6, -5.0, -9.6, -15.3, -20.9, -25.4, -29.7, -34.0]  # Where each band begins, front to tip: three on the largest whorl.
LEDGE = .55  # Metres from one garden to the next.


def _whorls(x, y, z):
    out = None
    for cx, cy, cz, a, b, c in WHORLS:
        k = (np.abs((x - cx - .16 * (z - cz)) / a) ** 2.5 + np.abs((z - cz) / c) ** 2.2 + np.abs((y - cy) / b) ** 2.2) ** (1 / 2.3)
        d = (k - 1) * min(a, b, c) * .9
        out = d if out is None else melt(out, d, .45)
    return out


def _look(p, n):
    """A band runs once round for each whorl and leans as it goes, so they wind and don't ring."""
    x, y, z = p.T; cx = np.interp(-z, [2, 12, 18, 23, 28, 31], [c[0] for c in WHORLS])
    a = np.arctan2(x - cx, y - 4.5) / (2 * np.pi)
    far = np.interp(-z, -np.array(SEAMS), np.arange(len(SEAMS)))
    return _bands(far - a * .40 + .035 * noise(p, 5.0, 5, octaves=1), p, (.10, .22, .42, .54), (.63, .70, .73, .81))


def _shape(P):
    return _whorls(P[..., 0], P[..., 1], P[..., 2]), None


def _floor(z):
    """Well inside each whorl, so that nothing hangs out under them."""
    return np.interp(-z, [-c[2] for c in WHORLS], [c[1] - .15 * c[4] for c in WHORLS])


def _sides(which):
    """What stands between two gardens where one is a good deal higher: a side of bare shell, just under the grass that hangs over it."""
    it = _about(3); there = (it["grows"] + [list(it["high"])])[which]; bed, laid = _beds(3)
    high = {(x + i, y + j): it["high"][k] for k in there for x, y, w, h in bed[k] for i in range(w) for j in range(h)}
    sides = []
    for (x, y), h in high.items():
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if h - high.get((x + a, y + b), h) >= LEDGE:  # It stops short of where the grass rounds off at the rim.
                ends = [-.40 if (x + b * k, y + a * k) not in high or (x + a + b * k, y + b + a * k) not in high else .1 for k in (-1, 1)]
                sides.append((x, y, a, b, h, *ends))
    def up(x, z):
        each = [np.min([_off(x, z, r) for r in bed[k] + laid.get(k, [])], axis=0) for k in there]  # As _body finds what it is counted from.
        ground = np.array([it["high"][k] for k in there])[np.argmin(each, axis=0)]
        top = gaussian_filter(maximum_filter(ground, int(1.9 / SIZE)), .35 / SIZE); out = np.full(x.shape, -9.0)
        for i, j, a, b, h, first, last in sides:
            u, v = x + 3.3 - i - .5, z + 1.7 - j - .5
            off, along = (u * a + v * b) - .5, u * abs(b) + v * abs(a)  # Out over the lower one, and along the edge.
            out = np.where((off > -.55) & (off < .14) & (along > -.5 - first) & (along < .5 + last), np.maximum(out, h - .32 - top), out)
        return out
    return up


def shell_horn(which):
    return _body(3, which, (-16.0, .3, -35.0), (15.0, 13.4, 7.2), _shape, _look, ridge=_sides(which), floor=_floor)


VARIANTS = {"shell_horn": 5}  # Its sizes, the smallest first.
FAR = {"shell_horn_" + k: (.5, .14, 900) for k in "abcde"}
