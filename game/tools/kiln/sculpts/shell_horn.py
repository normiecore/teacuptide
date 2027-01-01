"""Long horn, as an auger has: whorls in a row, each smaller than the last, with a groove between each pair."""
from clay import *
from newer import _body, _look as _bands

WHORLS = [(-.6, -4.4, 13.3, 10.3, 7.4), (-.2, -15.9, 8.9, 5.5, 6.6), (-2.1, -22.9, 6.5, 4.2, 5.7), (-3.7, -28.1, 4.6, 3.1, 4.7),
          (-4.9, -31.7, 3.0, 2.2, 3.5), (-5.7, -34.0, 1.8, 1.5, 2.3), (-6.2, -35.6, 1.0, 1.1, 1.3)]  # Middle x and z, half as wide, half as long, half as high.


def _whorls(x, y, z):
    out = None
    for i, (cx, cz, a, c, b) in enumerate(WHORLS):
        up = y - min(6.3, .6 + b); b2 = np.where(up > 0, b * 1.25, min(5.9, b))
        k = (np.abs((x - cx - .10 * (z - cz)) / a) ** 2.7 + np.abs((z - cz) / c) ** 2.3 + np.abs(up / b2) ** 2.3) ** (1 / 2.3)
        d = (k - 1) * min(a, c, b) * .9
        out = d if out is None else melt(out, d, .55)
    return out


def _look(p, n):
    """A band runs once round for each whorl and leans as it goes, so they wind and don't ring."""
    x, y, z = p.T; cx = np.interp(-z, [-4, 16, 23, 28, 36], [-.8, -.2, -2.1, -3.7, -6.2])
    a = np.arctan2(x - cx, y - 4.5) / (2 * np.pi)
    far = np.interp(-z, [-5, 4, 12, 20.6, 26.4, 30.5, 33.3, 36.8], [0, 1, 2, 3, 4, 5, 6, 7])  # Counted in whorls, two for the largest, so that bands narrow with them.
    return _bands(far - a * .55 + .035 * noise(p, 5.0, 5, octaves=1), p)


def _shape(P):
    return _whorls(P[..., 0], P[..., 1], P[..., 2]), None


def shell_horn(which):
    return _body(3, which, (-15, .3, -37.5), (13.8, 13.4, 5.6), _shape, _look)


VARIANTS = {"shell_horn": 5}  # Its sizes, the smallest first.
FAR = {"shell_horn_" + k: (.5, .14, 900) for k in "abcde"}
