"""Open bowl, as an abalone lying on its back: a low garden inside, a high rim with gardens on it all round but in front, and
between them the bare inside of the shell, mauve with some green in it. The holes that an abalone has in a row hold water."""
from clay import *
from scipy.ndimage import gaussian_filter, maximum_filter
from newer import SIZE, _about, _beds, _body, _egg, _off, BROAD, CREAM

AT, BIG = (1.0, 0.0), 1.1  # Where it lies, and how much larger than it was drawn in the plan.
POOLS = [(-10.6, -.8), (-11.2, -4.7), (-10.8, -8.9), (-8.3, -12.5), (-4.8, -15.6)]
WATER = "4fb0c0"
LILAC, GREEN, PEACH = (.44, .63, .70), (.20, .74, .66), (.55, .74, .72)  # As stored: painted heather they are c8a0ca, 8cbab7 and e4bccd.


def _drawn(x, z):
    return (x - AT[0]) / BIG, (z - AT[1]) / BIG


def _out(x, z):
    """How far out a place is, 1 at the rim."""
    u, v = _drawn(x, z)
    return np.hypot(u / 15.5, (v + 7) / 12.4)


def _high(x, z):
    """Its inside, as it was drawn: low in the middle, highest at the back on the right, open in front."""
    u, v = _drawn(x, z); o = np.minimum(_out(x, z), 1)
    front = np.where(v > 0, 1 - .58 * step(0, 4, v), 1)
    h = 7.2 + 6.2 * o ** 3.4 * front + .55 * np.sin(u * .55) * np.cos(v * .5) + 3.2 * np.exp(-((u - 8) / 4.6) ** 2 - ((v + 12) / 4.2) ** 2)
    return h * BIG + .12


def _look(p, n):
    """Rust outside, a cream band under the rim, and inside mother of pearl, which keeps its lights whatever colour the second
    band is painted. The cream is the shell itself, so that painting that shows. Nothing outside is darker than BROAD, or a dark
    paint goes black."""
    x, y, z = p.T; a = np.arctan2(x - AT[0], z + 7.7)
    up = y - _high(x, z) + .5 * np.sin(a * 11)
    c = mix(BROAD, mix(BROAD, CREAM, .18), step(-.4, .6, np.sin(y * 2.3 + .9 * noise(p, 3.0, 9, octaves=1))))  # The rings it grew by.
    c = mix(c, CREAM, .55 * step(.72, 1.0, np.sin(a * 9 + .7 * noise(p, 4, 5, octaves=1))))
    c = mix(c, CREAM, step(-5.0, -4.5, up))
    pearl = mix(LILAC, PEACH, step(.05, .55, noise(p, 3.2, 17, octaves=2)))
    pearl = mix(pearl, GREEN, .75 * step(.16, .50, noise(p, 3.6, 11, octaves=2)))
    for u, v in POOLS:
        pearl = mix(pearl, GREEN, .7 * step(2.5, 1.5, np.hypot(x - u * BIG - AT[0], z - v * BIG - AT[1])))
    return mix(c, pearl, step(-3.7, -3.1, up))


def _grounds(which):
    it = _about(5); s = json.load(open(here + "/../../data/shells.json"))["sizes"][which]["wide"]
    then = it["grows"][which] if which < len(it["grows"]) else list(it["high"])
    return s, {k: it["high"][k] for k in then}, _beds(5)


def shell_bowl(which):
    s, high, (beds, boards) = _grounds(which); at = np.array([0, 9.7, 4.3])
    def top(x, z):
        """How high bare shell lies here: from each garden to the next, and as it was drawn where there is none near."""
        u, v = x / s, (z - at[2]) / s + at[2]
        h = at[1] + (_high(u, v) - at[1]) * s
        over, sum_ = h * .012, .012
        for k, y in high.items():
            w = (np.maximum(np.min([_off(x, z, r) for r in beds[k]], axis=0), 0) + .12) ** -3.0
            over, sum_ = over + w * (y - .04), sum_ + w
        return over / sum_
    pools = []
    for u, v in POOLS:  # Those that no garden lies over.
        x, z = (u * BIG + AT[0]) * s, (v * BIG + AT[1] - at[2]) * s + at[2]
        if min(_off(np.array(x), np.array(z), r) for k in high for r in beds[k]) > 1.5 * s:
            pools.append((x, z, float(top(np.array(x), np.array(z)))))
    def holed(x, z):
        """The same with the holes in it, each with an edge that is as high all round."""
        h = top(x, z)
        for a, b, y in pools:
            d = np.hypot(x - a, z - b) / s
            h = h + (np.maximum(h, y + .10 * s) - h) * step(2.5, 1.75, d)
            h = h + (y - .8 * s - h) * step(1.62, 1.15, d)
        return h
    def shape(P):
        x, y, z = (P[..., i] * s + at[i] * (1 - s) for i in range(3))
        t = holed(x[:, 0], z[:, 0])[:, None]; o = (_out(P[..., 0], P[..., 2]) - 1) * 12 * BIG
        under = 1.4 - P[..., 1] + .145 * np.maximum(o + 5.5, 0) ** 2
        side = -melt(-o * .8, -under * .6, 3)
        d = -melt(-(y - t) * .7 / s, -side, 1.0)
        return melt(d, _egg(P, (0, 4.65, -1.4), (7.3, 4.3, 6.4), 2, 2), 1.6), None  # Round the crab's hole.
    def inside(x, z):
        """What of it stands up once the gardens are cut in, up to the edge of each and close under its lawn. _body asks how
        much higher that is than the highest garden near by, so this works those out as it does."""
        off = np.array([np.min([_off(x, z, r) for r in beds[k] + boards.get(k, [])], axis=0) for k in high])
        own = np.array([np.min([_off(x, z, r) for r in beds[k]], axis=0) for k in high]); ys = np.array(list(high.values()))
        most = gaussian_filter(maximum_filter(ys[np.argmin(off, axis=0)], int(1.9 / SIZE)), .35 / SIZE)
        lawn = ys[np.argmin(own, axis=0)] - .50; near = own.min(axis=0)
        over = 1.5 * step(.90, 1.06, _out(x / s, (z - at[2]) / s + at[2])) * step(.2, 1.4, near)  # Outside it turns down.
        return lawn + (holed(x, z) - over - lawn) * step(.05, .70, near) - most
    parts = _body(5, which, (-18.5, .3, -24.0), (20.0, 15.6, 6.2), shape, _look, ridge=inside, lean=.55)
    for x, z, h in pools:
        a = np.linspace(0, 2 * np.pi, 15)[:-1]; r = 1.6 * s
        p = np.r_[[[x, 0, z]], np.c_[x + r * np.cos(a), a * 0, z + r * np.sin(a)]]; p[:, 1] = h - .22 * s
        f = np.array([[0, 1 + (i + 1) % 14, 1 + i] for i in range(14)])
        parts.append(moved(laid(p, np.tile([0, 1.0, 0], (15, 1)), f, lambda p, n: np.tile(rgb(WATER), (len(p), 1)), "smooth"), size=1 / 1.5))
    return parts


VARIANTS = {"shell_bowl": 5}  # Its sizes, the smallest first.
FAR = {"shell_bowl_" + k: (.5, .14, 900) for k in "abcde"}
