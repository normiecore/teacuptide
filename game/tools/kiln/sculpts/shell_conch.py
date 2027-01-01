"""Winged conch: a great whorl that is high at the back and has the stump of its spire low behind on the left, and on the right a
broad wing with a hollow in it. The wing has a rim of its own, which turns up at the tip."""
from clay import *
from newer import _body, _egg, _look as _bands

# Where bare shell stands up between two gardens, in squares as in tools/shell_gardens.py: round the hollow, and beside the tip.
RIDGES = [[(16.5, -4.45), (19.4, -4.45)], [(20.5, -5.7), (20.5, -11.2)], [(20.5, -2.2), (20.5, .8)]]


def _ridge(x, z):
    out = np.full(np.shape(x), np.inf); p = np.stack([x + 3.3, z + 1.7], -1)
    up = .15 + .25 * step(-4.5, -3.2, z + 1.7) * step(19.4, 20, x + 3.3)
    for line in RIDGES:
        for a, b in zip(line[:-1], line[1:]):
            a, b = np.array(a, float), np.array(b, float); t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
            out = np.minimum(out, np.linalg.norm(p - a - t[..., None] * (b - a), axis=-1))
    return up - .5 * out ** 2 - 4 * np.maximum(out - .55, 0)


def _look(p, n):
    """Sand below and blush above and on the wing's edge, in flames that run from the spire to the lip."""
    x, y, z = p.T
    a = np.arctan2(x + 1.0, y - 5.0) / (2 * np.pi)
    far = np.interp(-z, [-5, 4, 13, 20, 27], [0, .8, 1.7, 2.7, 3.7]) - a * .8 + .06 * noise(p, 4.0, 5, octaves=2)
    flames = .5 + .5 * np.cos(far * 2 * np.pi * 1.5)
    k = np.clip(step(4.6, 7.6, y + 1.5 * flames + .4 * noise(p, 3.0, 2)) + step(16.8, 20.0, x), 0, 1)
    c = mix(CREAM_, SAND, .80 * step(.50, .30, k) * (.93 + .07 * np.cos(far * 60)))  # The two never lie over each other, or they turn grey.
    return mix(c, BLUSH, .64 * step(.50, .85, k) * (.72 + .28 * flames))


CREAM_, BLUSH, SAND = "f6ead6", "b4513f", "4f8d8c"  # Stored in the first shell's colours, as in newer.py.


def _shape(P, wing):
    """`wing`: whether it has grown wide enough to turn up at its edge."""
    solid = _egg(P, (-.2, 5.6, -7.2), (12.9, 8.2, 13.0))
    solid = melt(solid, _egg(P, (-2.3, 6.4, -17.0), (6.9, 6.0, 7.9), 2.3, 2.6), 1.6)  # The high back runs out into a tail.
    for at, half in [((-7.3, 7.0, -20.0), (2.9, 2.9, 2.6)), ((-9.0, 6.8, -21.4), (1.7, 1.7, 1.5)), ((-10.1, 6.6, -22.4), (.9, .9, .8))]:
        solid = melt(solid, _egg(P, at, half, 2.2, 2.3), .35)  # What is left of its spire.
    solid = melt(solid, _egg(P, (9.3, 6.4, -8.1), (11.6, 3.5, 11.2), 2.6, 4.2), 2.2)  # The wing.
    if not wing:
        return solid, None
    edge = limb(P, [(20.3, 7.7, -13.4), (20.55, 8.1, -7.5), (20.6, 9.5, -4.2), (20.5, 9.5, -.8), (20.2, 8.5, 2.2)], [.5, .8, .95, .95, .6])
    return melt(solid, edge, .8), edge


def shell_conch(which):
    """The block it is cut from has to hold its gardens too, which reach out past it while it is small."""
    s = json.load(open(here + "/../../data/shells.json"))["sizes"][which]["wide"]; z, x = [(-10, 8), (-19, 8), (-19, 21.2), (-25.5, 22), (-25.5, 22)][which]
    low, high = (min(-14.5, -11.2 / s), .3, 4.3 + (z - 4.3) / s), (max(22.0, x / s), 13.4, 6.2)
    return _body(4, which, (low[0], low[1], min(low[2], -25.5)), high, lambda P: _shape(P, which > 2), _look, .25, ridge=_ridge if which > 2 else None, lean=.5)


VARIANTS = {"shell_conch": 5}  # Its sizes, the smallest first.
FAR = {"shell_conch_" + k: (.5, .14, 900) for k in "abcde"}
