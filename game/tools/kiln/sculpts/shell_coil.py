"""Flat coil: a broad disc like a ram's horn lying on its side. What it grew shows as one low ridge that winds in from the
front, and its garden is the walk beside that ridge, each stretch a little higher, to a round place in the middle."""
from clay import *
from newer import _body, _egg, _look as _bands

MIDDLE = (0, -7.9)
OUT, IN = 12.6, .42  # How far out the ridge begins, and how much of that is left after each turn.
ENDS = 1.80  # Turns. Then it lets you into the middle.
RIBS = 30
PASSES = [(-10.3, -8.2, 2.2), (-4.3, -6.2, 2.2), (6.7, -7.2, 2.2)]  # Where a ladder goes over the ridge: the middle, and how long. As in tools/shell_gardens.py.


def _turn(x, z):
    return np.mod(np.arctan2(-(x - MIDDLE[0]), z - MIDDLE[1]) / (2 * np.pi), 1)  # 0 in front, then round by the left.


def _ridge(x, z):
    """Highest along its line, and gone half a square and a bit to either side. tests/sharing_out_test.gd knows the same gardens."""
    r, a = np.hypot(x - MIDDLE[0], z - MIDDLE[1]), _turn(x, z); out = np.full(np.shape(x), -9.0)
    for k in range(2):
        off = np.abs(r - OUT * IN ** (a + k)); fades = step(ENDS + .02, ENDS - .10, a + k) * step(-.01, .04, a + k)
        ribs = .05 * np.cos((a + k) * RIBS * 2 * np.pi)
        out = np.maximum(out, np.where(a + k <= ENDS + .02, (.80 + ribs) * fades - .6 * off ** 2 - 4 * np.maximum(off - .55, 0), -9.0))
    for a, b, long in PASSES:
        out = out - 4.0 * step(1.05, .55, np.abs(z - b)) * (np.abs(x - a) < long)
    return out


def _look(p, n):
    x, z = p[:, 0], p[:, 2]; a = _turn(x, z)
    return _bands(a * 13 + .035 * np.hypot(x - MIDDLE[0], z - MIDDLE[1]), p, (.08, .22, .36, .50), (.64, .72, .77, .86), .05)


def _shape(P):
    a = _turn(P[..., 0], P[..., 2])
    d = _egg(P, (MIDDLE[0], 4.6, MIDDLE[1]), (15.2, 5.9, 14.9), 3.2, 2.05)
    low = step(9.0, 6.5, P[..., 1])
    return d - (.16 * np.abs(np.cos(a * RIBS * np.pi)) ** .8 + .5 * (a - .5)) * low, None


def shell_coil(which):
    return _body(6, which, (-17.0, .3, -24.5), (17.0, 13.4, 7.6), _shape, _look, ridge=_ridge)


VARIANTS = {"shell_coil": 5}  # Its sizes, the smallest first.
FAR = {"shell_coil_" + k: (.5, .14, 900) for k in "abcde"}
