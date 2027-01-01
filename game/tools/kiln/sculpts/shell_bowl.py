"""Open bowl, as an abalone lying on its back: a low garden in the middle, and a wavy rim that stands up round the gardens
behind it and to both sides. It is open in front, where the crab is."""
from clay import *
from newer import _body, _look as _bands

MIDDLE = (-.3, -8.6)
WIDE, LONG, FRONT = 16.0, 13.0, 13.6


def _round(x, z):
    """How far out a place is, 1 at the rim, and round where."""
    u, v = (x - MIDDLE[0]) / WIDE, z - MIDDLE[1]
    v = np.where(v < 0, v / LONG, v / FRONT); e = np.where(v < 0, 2.9, 2.5)
    return (np.abs(u) ** e + np.abs(v) ** e) ** (1 / e), np.arctan2(u, -v)  # 0 is at the back.


def _wave(a):
    """Scallops round the rim, a few broad and uneven ones."""
    return np.cos(a * 7 + .5 * np.sin(a * 2))


def _out(y, a):
    """How far out its side is at each height: a round belly, and a lip that turns out."""
    up = np.clip((y - .2) / 8.6, 0, 1)
    return .50 + .50 * np.sin(np.pi / 2 * up) ** .8 + .004 * np.maximum(y - 8.8, 0) ** 2 + .022 * _wave(a) * up


def _rim(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    r, a = _round(x, z)
    top = 8.6 + 5.0 * step(2.3, 1.3, np.abs(a)) + .55 * _wave(a)
    return -melt(-(np.abs((r - _out(y, a) + .035) * 13) - .50), -(y - top) * .8, .5)


def _look(p, n):
    """Broad rays from under it up to the rim, and a thin one between."""
    x, y, z = p.T; r, a = _round(x, z)
    far = (a * 7 + .5 * np.sin(a * 2)) / (2 * np.pi) + .06 * np.sin(y * .5) + 20
    c = _bands(far, p, (.16, .36, .64, .84), (.93, .97, .975, .995), .02); c = mix(c, 'a98b72', .22 * step(.55, .95, np.sin(y * 2.6 + .8 * noise(p, 3.0, 9, octaves=1))))  # Rays, and the rings it grew by.
    inside = step(1.0, .96, r) * step(8.8, 10.0, y)
    pearl = mix(mix("e8dfe6", "bfe0d6", step(-.4, .5, noise(p, 2.6, 11, octaves=2))), "e7bfd2", step(.1, .8, noise(p, 3.1, 17, octaves=2)))
    return mix(c, pearl, .9 * inside)


def _shape(P):
    r, a = _round(P[..., 0], P[..., 2])
    return (r - _out(np.minimum(P[..., 1], 10), a)) * 11, _rim(P)


def shell_bowl(which):
    return _body(5, which, (-19.5, .3, -24.5), (18.9, 15.2, 6.2), _shape, _look)


VARIANTS = {"shell_bowl": 5}  # Its sizes, the smallest first.
FAR = {"shell_bowl_" + k: (.5, .14, 900) for k in "abcde"}
