"""Winged conch: one great whorl with a row of knobs round its shoulder, a short spire behind on the left, and on the right a
wing that flares out and turns up at its edge in broad fingers."""
from clay import *
from newer import _body, _egg, _look as _bands

WHORL = ((-.6, 5.6, -7.4), (13.6, 8.2, 13.2))
WING = (6.0, -8.2)  # Where it fans out from.


def _wing(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    r, a = np.hypot(x - WING[0], z - WING[1]), np.arctan2(z - WING[1], x - WING[0])
    away = step(1.2, 2.3, np.abs(a))
    edge = (12.6 + .9 * np.cos(a * 4.0 + .5) * (1 - away)) * (1 - .55 * away)  # Fingers, and none towards the spire and the crab.
    k = r / edge
    middle = 7.7 + .10 * np.minimum(r, 9) + 2.9 * step(.72, 1.05, k) + .35 * np.cos(a * 4 + .5) * step(.6, 1, k) * (1 - away)
    thick = 2.5 - 1.2 * step(.5, .95, k)
    return (np.sqrt((np.abs(y - middle) / thick) ** 2 + k ** 14) - 1) * thick * .7


def _spire(P):
    out = None
    for at, half in [((-2.4, 8.2, -19.8), (6.6, 6.2, 4.6)), ((-4.3, 9.9, -23.6), (4.4, 4.4, 3.2)), ((-5.7, 11.3, -26.3), (2.9, 3.0, 2.3)), ((-6.8, 12.4, -28.3), (1.8, 1.9, 1.6)), ((-7.6, 13.2, -29.8), (1.0, 1.1, 1.2))]:
        d = _egg(P, at, half, 2.2, 2.3); out = d if out is None else melt(out, d, .35)
    return out


def _knobs(P):
    out = None
    for a in [2.05, 2.5, 2.95, 3.4, 3.85]:  # Round the left shoulder.
        x, z = WHORL[0][0] + 12.9 * np.cos(a), WHORL[0][2] - 12.4 * np.sin(a) * -1
        d = limb(P, [(x * .9, 6.6, z), (x * 1.08, 8.7, z), (x * 1.14, 9.9, z)], [1.9, 1.2, .35]); out = d if out is None else melt(out, d, .5)
    return out


def _look(p, n):
    """Flames from the spire to the lip, and the wing pink where it turns up."""
    x, y, z = p.T
    a = np.arctan2(x + 1.0, y - 5.0) / (2 * np.pi)
    far = np.interp(-z, [-5, 4, 13, 20, 24, 27, 31], [0, .8, 1.7, 2.7, 3.7, 4.7, 6]) - a * .8 + .05 * noise(p, 4.0, 5, octaves=1)
    c = _bands(far, p, (.06, .30, .36, .62), (.68, .76, .80, .90), .05)
    return mix(c, "e9a99a", .55 * step(11.5, 15.5, x))


def _shape(P):
    solid = melt(_egg(P, *WHORL), _wing(P), 1.4)
    solid = melt(solid, melt(_egg(P, (3.0, 5.8, -13.8), (10.6, 7.6, 9.4)), _egg(P, (-4.8, 6.0, -11.0), (9.4, 7.4, 8.4)), .8), 1.2)  # Under the corners on both sides of the spire.
    solid = melt(solid, _spire(P), .6)
    return solid, melt(melt(_wing(P), _spire(P), .5), _knobs(P), .4)


def shell_conch(which):
    return _body(4, which, (-16.5, .3, -31.5), (21.3, 15.2, 6.2), _shape, _look, .35)


VARIANTS = {"shell_conch": 5}  # Its sizes, the smallest first.
FAR = {"shell_conch_" + k: (.5, .14, 900) for k in "abcde"}
