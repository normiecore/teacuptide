"""Flat coil, as a ram's horn lies on its side: a fat tube that winds round once and a half and narrows, so its end tucks in
under its own beginning."""
from clay import *
from newer import _body, _look as _bands

MIDDLE = (-.3, -8.0)
TURNS = 2.4
RIBS = 26  # In each turn.


def _spiral(a):
    """Middle of the tube and its half width, by how far it has wound from the mouth, in turns."""
    k = np.clip(a, 0, TURNS) / TURNS
    return 11.6 * (1 - k) ** .95 * (1 - .10 * np.cos(a * 2 * np.pi) ** 2 * (1 - k)), 5.9 * (1 - k) ** .8 + .6


def _tube(P):
    x, y, z = (P[..., 0] - MIDDLE[0]) / 1.17, P[..., 1], P[..., 2] - MIDDLE[1]
    a = np.mod(np.arctan2(x, z) / (2 * np.pi) + .0, 1); r = np.hypot(x, z); out = None  # 0 in front, then round by the right.
    for n in range(3):
        far = a + n; mid, half = _spiral(far)
        half = half + (.30 * np.abs(np.cos(far * RIBS * np.pi)) ** .7 - .15) * np.clip(half / 5, 0, 1)
        d = (np.sqrt(((r - mid) / 1.0) ** 2 + ((y - 6.0 - .25 * np.minimum(far, 2)) / 1.03) ** 2) - half) * .9
        out = d if out is None else melt(out, d, .3)
    return out


def _look(p, n):
    x, z = (p[:, 0] - MIDDLE[0]) / 1.17, p[:, 2] - MIDDLE[1]
    far = np.mod(np.arctan2(x, z) / (2 * np.pi), 1) * RIBS / 2 + .5
    return _bands(far, p, (.08, .22, .40, .56), (.66, .74, .78, .88), .04)


def _shape(P):
    fill = ((np.hypot((P[..., 0] - MIDDLE[0]) / 1.17, P[..., 2] - MIDDLE[1]) - 12) * .9)
    solid = melt(_tube(P), np.maximum(fill, np.abs(P[..., 1] - 7.0) - 3.5), .6)
    a = np.mod(np.arctan2((P[..., 0] - MIDDLE[0]) / 1.17, P[..., 2] - MIDDLE[1]) / (2 * np.pi), 1)
    above = -melt(-_tube(P), -(P[..., 1] - 8.6 - 4.5 * step(.07, .27, a)) * .8, 1.6)  # It comes up out of the mouth gently.
    return solid, above


def shell_coil(which):
    return _body(6, which, (-20.0, .3, -25.5), (19.5, 13.4, 5.6), _shape, _look, .7)


VARIANTS = {"shell_coil": 5}  # Its sizes, the smallest first.
FAR = {"shell_coil_" + k: (.5, .14, 900) for k in "abcde"}
