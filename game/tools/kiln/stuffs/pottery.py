"""Plain glazed clay and its cousins."""
from tiles import *


def _dents(count, seed, even, wide):
    """Shallow hollows side by side, as a thumb or a hammer leaves. 0 in the middle of each and about 1 on the soft ridges."""
    c = Cells(count, seed=seed, even=even)
    size = 1 / np.sqrt(c.count)
    low = (c.each(seed + 1) - 0.5) * 0.3
    h = np.minimum((c.near / size / 0.62) ** 2 + low, (c.next / size / 0.62) ** 2 + low)
    return blur(h, wide)


def clay():  # Pressed out by thumb.
    h = 0.0022 * _dents(20, 5, 0.45, 9) + 0.0016 * noise(2, seed=1, octaves=2)
    return dict(tile=0.8, relief=0.5, pool=0.16, coat=0.57, height=h)


def smooth():
    return dict(tile=1.0, relief=0.5, pool=0.06, coat=0.58, height=0.0006 * noise(2, seed=3, octaves=2))


def thrown():  # The rings a potter's fingers leave on the wheel, no two the same width.
    u, v = grid()
    r = rng(4)
    wide = np.array([1.0, 0.62, 1.35, 0.8, 1.15, 0.55, 1.4, 0.9]); wide /= wide.sum()
    deep = np.array([0.9, 0.5, 1.0, 0.65, 1.0, 0.45, 0.85, 0.7])
    at = np.concatenate([[0], np.cumsum(wide)])
    w = (v + 0.010 * noise(1, 1, seed=4, octaves=2)) % 1
    i = np.clip(np.searchsorted(at, w, side="right") - 1, 0, len(wide) - 1)
    t = (w - at[i]) / wide[i]
    h = -0.0040 * deep[i] * np.sin(np.pi * t) ** 0.9
    return dict(tile=0.42, relief=0.8, pool=0.42, coat=1.0, height=blur(h, 2.5))


def _lines(ids, wide):
    """1 along the borders of the numbered patches, `wide` pixels across."""
    e = (ids != np.roll(ids, 1, 0)) | (ids != np.roll(ids, 1, 1))
    d = nd.distance_transform_edt(~np.tile(e, (3, 3)))[N:2 * N, N:2 * N]
    return step(wide * 0.5 + 1, wide * 0.5, d)


def crackle():  # Large cracks first, then finer ones that stop where they meet them.
    big = Cells(20, seed=8, even=0.35)
    bend = 0.012 * noise(4, seed=21, octaves=2), 0.012 * noise(4, seed=22, octaves=2)
    n = np.arange(N)
    y, x = np.meshgrid(n, n, indexing="ij")
    y, x = np.round(y + bend[1] * N).astype(int) % N, np.round(x + bend[0] * N).astype(int) % N
    first = big.id[y, x]
    second = np.zeros((N, N), int)
    kinds = [Cells(70 + 15 * k, seed=30 + k, even=0.3, squash=[1.0, 0.6, 1.7, 1.0][k]).id[y, x] for k in range(4)]
    for k in range(4):
        second = np.where(first % 4 == k, kinds[k], second)
    fine = _lines(second + first * 1000, 0.8)
    main = _lines(first, 2.2)
    line = np.maximum(main, 0.6 * fine)
    h = 0.0007 * noise(2, seed=1, octaves=2) - 0.0007 * blur(line, 1.2)
    return dict(tile=0.5, relief=0.8, pool=0.12, coat=1.0, height=h, ink=line, ink_color="#3a2a20", inked=0.75)


def skin():
    return dict(tile=0.4, relief=0.3, pool=0.04, coat=0.3, height=0.0008 * noise(4, seed=12, octaves=2))


def eye():
    return dict(tile=1.0, relief=0.0, pool=0.0, coat=1.25, height=np.zeros((N, N)))


def iron():  # Cast, then beaten: broad hammer marks that meet in soft edges.
    h = 0.0026 * _dents(48, 14, 0.5, 1.8)
    return dict(tile=0.48, relief=1.0, pool=0.10, coat=0.525, height=h)
