"""Makes the ground of every landing: sand that lies in banks, turf and rock cut in slabs, boards, with stored soft light.
    PYTHON tools/make_ground.py OUT_FOLDER       then
    godot --headless --path game -s res://tools/store_ground.gd -- OUT_FOLDER
Needs `pip install bpy numpy scipy shapely contourpy meshoptimizer`. The layouts are read out of world/shore.gd, and the height in the
middle of every tile is exactly what Shore.tile_height says. Runs in about half a minute.

How: each height is a region of tiles. Its outline is softened into one uneven curve that keeps clear of the middles of
tiles, and a lip and a wall are swept along it. Sand is one sheet instead, that sinks from height to height. The tops are
cut into crisp patches of colour (worn, mossy, wet), and rays from every point work out how open it is to the sky."""
import json, re, struct, sys, time
import bpy  # First: it brings mathutils with it.
import numpy as np, shapely, contourpy
from collections import deque
from pathlib import Path
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import delaunay_2d_cdt

HERE = Path(__file__).resolve().parent.parent
source = (HERE / 'world/shore.gd').read_text()
LAYOUTS = {p: re.findall(r'"([0-9a-z~=]{16})"', body) for p, body in re.findall(r'"(\w+)": \[((?:\s*"[0-9a-z~=]{16}",)+)', source)}
SPOTS = {p: [tuple(map(int, t)) for t in re.findall(r'\[(\d+), (\d+)\]', body)] for p, body in re.findall(r'"(\w+)": \{\s*("entry".*?)\n\t\}', source, re.S)}
# Places with a file of their own (world/places.gd). A chain of them is made in one go with the landing it starts from.
OWN = {f.stem: json.loads(f.read_text()) for f in sorted((HERE / 'data/places').glob('*.json'))}
for p, d in OWN.items():
    LAYOUTS[p] = d['layout'] if 'layout' in d else d['around']; SPOTS[p] = [tuple(t) for t in d.get('ways', [])]
def level(p, c): return (ord(c)-87 if 'g' <= c <= 'z' else int(c, 16))+OWN.get(p, {}).get('base', 0)
def chain(landing):
    out = [landing]
    while (further := [p for p, d in OWN.items() if d.get('behind') == out[0]]): out = further[:1]+out
    return out
STEP, PAD, SIDE_SEA = .05, 3, 4.0        # raster in metres, tiles added round the board, from where the sides are sea
MATT, GLAZED = -1.75, 0.0
INNER = ('green_pool', 'dunes', 'middle', 'burrows', 'terraces', *(p for p, d in OWN.items() if 'behind' in d))      # reached on foot, all of them at one height rule
WIDE = {p: d for p, d in OWN.items() if 'around' in d}         # out at sea, all in one sheet, drawn as large as it is. `corner` is its first tile, and ',' is water to wade through
WADE = -.12                              # as Shore.WADE
ALONE = {'middle': -32, 'burrows': -16, 'terraces': -16}                 # made by themselves: how far in their first row is, moved there at the end
BESIDE = {'far_sand': 'long_sand', 'far_shoulder': 'grass_shoulder'}                      # carries on from the last column of the other, along the shore, and is moved there at the end


def rgb(h): return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)])/255.
def mix(a, b, t):
    t = np.asarray(t, float); t = t[:, None] if t.ndim == 1 else t
    return np.asarray(a)*(1-t)+np.asarray(b)*t
def ramp(a, b, x): x = np.clip((x-a)/(b-a), 0, 1); return x*x*(3-2*x)


# Colours. `turf` low to high, `patch` lies on it in patches, `worn` where feet go, `earth` the layers under the lip.
LOOK = {
    'long_sand': dict(sand='f8d29a', pale='fff0ce', damp='cda674', wet='8c6a48', turf=['b7b76c', 'a3ad60'], patch='c9c56c', worn='f3d79a',
                      rim='d3cf90', drip='7f8a48', earth=['e2b878', 'c99a60', 'd9ab6c'], hard=9.0),
    # The same beach, further along.
    'far_sand': 'long_sand',
    # The same sand, blown paler. What turns green as it comes back is painted over it by the game (TURF in paint.gdshader).
    'dunes': dict(sand='f6d6a2', pale='fff2d6', damp='cda674', wet='8c6a48', turf=['f0cd96', 'eac78e'], patch='f0cd96', worn='f3d79a',
                  rim='fff2d6', drip='b9925c', earth=['e2b878', 'c99a60', 'd9ab6c'], hard=9.0),
    # Grass all the way down, in soft slopes. It is made the way sand is.
    'middle': dict(sand='b3bb78', pale='c1c588', damp='8a8f68', wet='6a7048', turf=['a2b070', '94a668'], patch='a9b574', worn='d3b987',
                   rim='b2bb7c', drip='768450', earth=['8a6a4a', '6b5240', '9c7c56'], hard=9.0),
    # Trodden earth below. What is cut through round the rooms is darker, and the turf over it all is drawn by the game (world/burrows.gd).
    'burrows': dict(sand='c79d72', pale='c79d72', damp='94704e', wet='775840', turf=['d3ad7e', 'd3ad7e', 'cda677', '8c6a50', '83624a'], patch='a9835f', worn='e4c598',
                    rim='a07a58', drip='8f6d4f', earth=['a87c58', '94694a', 'b68c64', '9d7451'], hard=0.),
    'river_mouth': dict(sand='d9be8c', pale='ecd5a0', damp='a48a62', wet='6d5c42', turf=['93a862', '74955a', '5a8350'], patch='5d7f4c', worn='bfa370',
                        rim='b3bf7c', drip='41603a', earth=['7f5f46', '5f4839', '8d6e50'], hard=.4),
    'green_pool': dict(sand='a09a68', pale='a09a68', damp='6a6a48', wet='4a5038', turf=['74975a', '5a8652', '487650'], patch='3f6b45', worn='8a7f5e',
                       rim='98b46a', drip='2c5238', earth=['5c5a50', '474a45', '6c6656'], hard=0., rock=.5),
    'grass_shoulder': dict(sand='e9c194', pale='f8dab0', damp='bd9068', wet='7f5f42', turf=['e2c88c', 'd6ba7c', 'c6ad74'], patch='b59a5e', worn='d9ab7c',
                           rim='f2dfac', drip='85683c', earth=['a57658', '7c5644', 'b98c68'], hard=.4),
    # The same headland, further along.
    'far_shoulder': 'grass_shoulder',
    'terraces': 'grass_shoulder',
    'sounding_caves': dict(sand='dfaa80', pale='f2c496', damp='a26e54', wet='7f4b3e', turf=['bd8262', 'a56c52', '91594a'], patch='9c624c', worn='d59c70',
                           rim='e2b08a', drip='6e3e34', earth=['a5614a', '7a4338', 'c2825c', '8a5242'], hard=.4, rock=1.),
    'washing_cove': dict(sand='f6e2c6', pale='fff8ea', damp='c8a888', wet='85705a', turf=['98b06c', '7f9f62', '698e58'], patch='66875a', worn='eadcbc',
                         rim='c0cb90', drip='4c6b40', earth=['a57c5a', '80604a', 'c09c74'], hard=.4),
}
LOOK.update({p: d['look'] for p, d in OWN.items()})
# Where people live, feet have worn ways to the doors instead, and round the houses (whose middles these are).
DOORS = {'washing_cove': [(2, 7), (12, 8), (13, 4), (2, 3)]}
HOUSES = [(2, 5), (13, 6), (14, 2), (1, 1)]
LOOK = {k: dict(LOOK[v]) if isinstance(v, str) else v for k, v in LOOK.items()}
for each in LOOK.values():
    for k, v in each.items():
        if isinstance(v, str): each[k] = rgb(v)
        elif isinstance(v, list): each[k] = np.array([rgb(c) for c in v])


class Board:
    """One landing, or two that carry on into each other, with everything known about it on a fine raster."""
    def __init__(self, places):
        self.places = places
        self.seed = 7+len(places[0])*13+ord(places[0][0]); self.rng = np.random.default_rng(self.seed)
        self.wide = WIDE.get(places[0]); self.x0, self.z0 = self.wide['corner'] if self.wide else (-8, -8-16*(len(places)-1))
        rows = [r for p in places for r in LAYOUTS[p]]
        self.n, self.w = len(rows), len(rows[0]); self.x1, self.z1 = self.x0+self.w, self.z0+self.n
        self.tile = np.full((self.n, self.w), -9.)
        for y, r in enumerate(rows):
            p, own = (places[0], y-(self.n-16)) if self.wide else (places[y//16], y%16)
            for x, c in enumerate(r):
                if c not in '~=,': self.tile[y, x] = .1+.35*(level(p, c)-1)+(.15 if own < 12 or p in INNER or self.wide else 0)
        self.real = self.tile.copy()
        if places == ['grass_shoulder']:          # the old shell covers this ground, and its stair is built below
            self.tile[1:6, 9:14] = 1.65; self.tile[6:8, 11] = 1.65
        if places[-1] == 'washing_cove': self.tile[-4, 7:9] = .1      # sand under the foot of the jetty
        pads = np.pad(self.tile, PAD, mode='edge')
        first_sea = int(SIDE_SEA-self.z0)
        if places[0] not in ALONE:
            pads[PAD+self.n:] = -9
            if not self.wide: pads[PAD+first_sea:, :PAD] = -9; pads[PAD+first_sea:, PAD+16:] = -9
        self.seams = []                          # sides where another board carries on, which have no wall and no sea of their own
        for here, there in BESIDE.items():
            t = lambda q: np.array([[-9. if c in '~=' else .1+.35*(int(c, 16)-1)+(.15 if y < 12 else 0) for c in r] for y, r in enumerate(LAYOUTS[q])])
            if places[-1] == here: pads[PAD:PAD+16, :PAD] = t(there)[:, -PAD:]; pads[PAD+16:, :PAD] = -9; self.seams.append(-8.)
            if places[-1] == there: pads[PAD+self.n-16:PAD+self.n, PAD+16:] = t(here)[:, :PAD]; self.seams.append(8.)
        self.hems = [] if places == ['burrows'] or self.wide else [(0, -8.), (0, 8.)]+([(1, float(self.z0))] if places != ['grass_shoulder'] and places[0] != 'dunes' else [])
        self.rims = []                           # where the tops end at the edge of the board: axis, value, from, height, to, height, colour
        k = round(1/STEP); self.big = np.kron(pads, np.ones((k, k)))
        self.x = self.x0-PAD+(np.arange(self.big.shape[1])+.5)*STEP; self.z = self.z0-PAD+(np.arange(self.big.shape[0])+.5)*STEP
        self.X, self.Z = np.meshgrid(self.x, self.z)
        self.noise = {s: self._noise(s) for s in (.18, .5, 1.3, 2.6)}
        self.cx, self.cz = np.meshgrid(np.arange(self.w)+self.x0+.5, self.z0+.5+np.arange(self.n))
        self.pools = [p for p in places if p in ('green_pool', 'sounding_caves')]
        self.parts = []
        self.front = 8. if places[0] in ALONE else 8.6         # the next place carries on right there
        if places == ['burrows']:                # the face of the hill, with a way in, and the first row of the land in front
            before = np.array([.1+.35*(int(c, 16)-1)+.15 for c in LAYOUTS['grass_shoulder'][0]])
            self.big = np.where(self.Z > 7.70, np.kron(np.pad(before, PAD, mode='edge'), np.ones(k))[None, :], self.big)

        if places == ['terraces']:               # The foot of the lowest wall, and the first row of the field in front.
            before = np.array([.1+.35*(int(c, 16)-1)+.15 for c in LAYOUTS['far_shoulder'][0]])
            self.big = np.where(self.Z > 7.70, np.kron(np.pad(before, PAD, mode='edge'), np.ones(k))[None, :], self.big)

    def _noise(self, size):
        a = gaussian_filter(np.random.default_rng(self.seed+int(size*100)).normal(size=self.big.shape), size/STEP)
        a /= a.std()
        if self.places[-1] in BESIDE:            # The same as the other board has where they meet, so that nothing steps there.
            with_ = {'long_sand': ['dunes', 'long_sand']}.get(BESIDE[self.places[-1]], [BESIDE[self.places[-1]]])
            deep = len(with_)                    # the other one may be made with what lies behind it: two places, one behind the other
            rows, k = 16*deep+2*PAD, round(1/STEP); wide = 2*PAD*k; seed = 7+len(with_[0])*13+ord(with_[0][0])
            o = gaussian_filter(np.random.default_rng(seed+int(size*100)).normal(size=(rows*k, self.big.shape[1])), size/STEP); o /= o.std()
            o = o[-a.shape[0]:, -wide:]; t = np.clip((np.arange(wide)*STEP-PAD-.3)/2.2, 0, 1); t = t*t*(3-2*t)
            a[:, :wide] = o*(1-t)+a[:, :wide]*t
        return a

    def at(self, field, x, z):
        out = map_coordinates(field, [(np.atleast_1d(z)-self.z[0])/STEP, (np.atleast_1d(x)-self.x[0])/STEP], order=1, mode='nearest')
        return out if np.ndim(x) else out[0]

    def which(self, z): return 0 if self.wide else min(max(int((z-self.z0)//16), 0), len(self.places)-1)
    def look(self, z): return LOOK[self.places[self.which(z)]]

    def region(self, height, soft):
        """The softened outline of every tile at least this high."""
        inside = self.big >= height-1e-4
        rock = LOOK[self.places[0]].get('rock', 0) == 1.
        blur, wobble = (.46, .085) if soft else (.17, .085) if rock else (.33, .08)
        f = gaussian_filter(inside.astype(float), blur/STEP)+wobble*self.noise[.5]+wobble*(.5*self.noise[.18] if not soft else 1.4*self.noise[1.3])
        if self.pools and not soft:              # Banks lean out over a pool, never back from it: its sheet of water ends at the tiles.
            wet = self.big < 0
            if self.places == ['sounding_caves']: wet &= self.Z < 0
            else: wet &= self.Z < -8
            near = np.clip(gaussian_filter(wet.astype(float), .3/STEP)*4, 0, 1); f += .30*near
        reach = .34
        for on in (True, False):
            d = np.full(f.shape, 9.)
            for y in range(self.n):
                for x in range(self.w):
                    if (self.tile[y, x] >= height-1e-4) != on: continue
                    cx, cz = self.cx[y, x], self.cz[y, x]; r = reach
                    if not on and not soft and self.big[int((cz-self.z[0])/STEP), int((cx-self.x[0])/STEP)] < 0 and self.pools: r = .2
                    if self.places == ['sounding_caves'] and (x, y) == (13, 3): r = .56      # what is scratched there stays in view
                    i, j = int((cx-self.x[0])/STEP), int((cz-self.z[0])/STEP); w = 14
                    s = np.s_[max(0, j-w):j+w, max(0, i-w):i+w]
                    d[s] = np.minimum(d[s], np.hypot(self.X[s]-cx, self.Z[s]-cz)/r)
            f = np.maximum(f, 1.02-.5*d) if on else np.minimum(f, .5*d-.02)
        shape = self.outline(f, .5)              # without crumbs that hold no tile
        if not soft: shape = shape.buffer(-.13).buffer(.13).simplify(.01)      # nor thin spurs
        else: shape = shape.buffer(-.16).buffer(.16).simplify(.01)
        own = [Point(x, z) for x, z, h in zip(self.cx.ravel(), self.cz.ravel(), self.tile.ravel()) if h >= height-1e-4]
        return unary_union([g for g in getattr(shape, 'geoms', [shape]) if any(g.contains(p) for p in own)])

    def outline(self, f, level, least=.12, fine=.022):
        f = f.copy(); f[0] = f[-1] = f[:, 0] = f[:, -1] = level-9 if level > -5 else -99
        gen = contourpy.contour_generator(self.x, self.z, f, fill_type='OuterOffset')
        polys = []
        for pts, off in zip(*gen.filled(level, 1e9)):
            rings = [pts[off[i]:off[i+1]] for i in range(len(off)-1)]
            polys.append(Polygon(rings[0], [r for r in rings[1:] if Polygon(r).area > least]).buffer(0))
        whole = unary_union([p for p in polys if p.area > least])
        if whole.is_empty: return Polygon()
        return whole.simplify(fine)

    # --- collecting ---
    def add(self, P, tris, C, glow=MATT, normals=None, flat=False, sway=None, soft=1.):
        P = np.asarray(P, float); tris = np.asarray(tris, int).reshape(-1, 3); C = np.asarray(C, float)
        if C.ndim == 1: C = np.tile(C, (len(P), 1))
        if not len(tris): return
        if flat:
            P, C = P[tris.ravel()], C[tris.ravel()]
            normals = normals[tris.ravel()] if normals is not None else None
            sway = sway[tris.ravel()] if sway is not None else None
            tris = np.arange(len(P)).reshape(-1, 3)
        cross = np.cross(P[tris[:, 2]]-P[tris[:, 0]], P[tris[:, 1]]-P[tris[:, 0]])
        good = np.linalg.norm(cross, axis=1) > 1e-7; tris, cross = tris[good], cross[good]
        if normals is None:
            normals = np.zeros_like(P)
            for k in range(3): np.add.at(normals, tris[:, k], cross)
            normals /= np.linalg.norm(normals, axis=1)[:, None]+1e-12
        self.parts.append(dict(P=P, T=tris, C=np.clip(C, 0, 1), N=normals, X=np.c_[sway if sway is not None else np.zeros(len(P)), np.full(len(P), glow)], soft=soft))


def rings_of(shape):
    for p in (shape.geoms if hasattr(shape, 'geoms') else [shape]):
        if isinstance(p, Polygon) and not p.is_empty:
            yield np.array(p.exterior.coords)
            for r in p.interiors: yield np.array(r.coords)


def lines_of(shape):
    if shape.is_empty: return
    if isinstance(shape, Polygon): yield from rings_of(shape); return
    for g in (shape.geoms if hasattr(shape, 'geoms') else [shape]):
        if hasattr(g, 'geoms') or isinstance(g, Polygon): yield from lines_of(g)
        elif isinstance(g, LineString) and g.length > .05: yield np.array(g.coords)


def sheet(shape, lines, dots):
    """Triangles that fill `shape`, with edges along every line."""
    V, E = [], []
    for l in list(rings_of(shape))+lines:
        k = len(V); V += [Vector(p) for p in l]; E += [(k+i, k+i+1) for i in range(len(l)-1)]
    V += [Vector(p) for p in dots]
    v, _, f, *_ = delaunay_2d_cdt(V, E, [], 0, 2e-3)
    v = np.array([tuple(p) for p in v]); f = np.array([t for t in f if len(t) == 3])
    mid = v[f].mean(1); f = f[shapely.contains_xy(shape, mid[:, 0], mid[:, 1])]
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]                  # all wound the way the game wants an upper side
    turn = (b[:, 0]-a[:, 0])*(c[:, 1]-a[:, 1])-(b[:, 1]-a[:, 1])*(c[:, 0]-a[:, 0])
    f[turn < 0] = f[turn < 0][:, ::-1]
    return v, f


def dots_in(b, shape, gap, away_from):
    x0, y0, x1, y1 = shape.bounds; out = []
    rows = np.arange(y0, y1, gap*.87)
    for i, y in enumerate(rows):
        for x in np.arange(x0+(i%2)*gap/2, x1, gap): out.append((x, y))
    if not out: return []
    p = np.array(out)+b.rng.uniform(-.22, .22, (len(out), 2))*gap
    p = p[shapely.contains_xy(shape, p[:, 0], p[:, 1])]
    if len(p) and away_from:
        d = shapely.distance(shapely.points(p), shapely.MultiLineString([LineString(l) for l in away_from])); p = p[d > gap*.45]
    return [tuple(q) for q in p]


def worn_ways(b):
    """How trodden each point is: along the shortest ways from where you step ashore to everything there is."""
    trod = np.full(b.big.shape, 9.); goals = []
    if b.wide: return np.full(b.big.shape, 9.)
    ways = np.where([[c == '=' for c in r] for p in b.places for r in LAYOUTS[p]], .5, b.real)
    for k, p in enumerate(b.places):
        goals.append([(x, y+16*k) for x, y in DOORS.get(p) or SPOTS.get(p, [])])
    if b.places[-1] == 'washing_cove':
        for x, y in HOUSES: y += b.n-16; ways[y-1:y+2, x-1:x+2] = -9
        goals[-1].insert(0, (7, 11+b.n-16))
    for k, p in enumerate(b.places):             # nobody walks through what stands there
        for x, y in OWN.get(p, {}).get('solid', []): ways[y+16*k, x] = -9
    start = goals[-1][0] if goals[-1] else (7, 10)
    came = {start: None}; q = deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((0, -1), (0, 1), (1, 0), (-1, 0), (1, -1), (-1, -1), (1, 1), (-1, 1)):
            n = (x+dx, y+dy)
            if not (0 <= n[0] < 16 and 0 <= n[1] < b.n) or n in came or ways[n[1], n[0]] < 0 or abs(ways[n[1], n[0]]-ways[y, x]) > .5: continue
            came[n] = (x, y); q.append(n)
    lines = []
    for g in [g for gs in goals for g in gs]:
        way = []; at = g if g in came else None
        while at: way.append((at[0]-7.5, at[1]+.5+b.z0)); at = came[at]
        if len(way) > 2:
            l = np.array(way)
            for _ in range(3): l = np.r_[l[:1], (l[:-1]+l[1:])/2, l[-1:]]
            lines.append(LineString(l))
    if lines:
        d = np.ones(b.big.shape, bool)
        for l in lines:
            for s in np.arange(0, l.length, .04):
                p = l.interpolate(s); d[int((p.y-b.z[0])/STEP), int((p.x-b.x[0])/STEP)] = False
        trod = distance_transform_edt(d)*STEP
        trod = b.at(trod, (b.X+.20*b.noise[1.3]).ravel(), (b.Z+.20*np.roll(b.noise[1.3], 90, 1)).ravel()).reshape(trod.shape)      # nobody walks quite straight
    return trod


def tint(b, P2, c, amount=.045):
    """Broad, uneven light and dark over a colour."""
    n = b.at(b.noise[1.3], P2[:, 0], P2[:, 1])*.6+b.at(b.noise[2.6], P2[:, 0], P2[:, 1])*.5
    return np.clip(c*(1+amount*n[:, None]*np.array([1., .95, .75])), 0, 1)


def pressed(b, P2, much=.07):
    """Tops are not quite flat, so that light moves over them."""
    f = b.noise[.5]*.5+b.noise[1.3]; gz, gx = np.gradient(f, STEP)
    n = np.c_[-much*b.at(gx, P2[:, 0], P2[:, 1]), np.ones(len(P2)), -much*b.at(gz, P2[:, 0], P2[:, 1])]
    return n/np.linalg.norm(n, axis=1)[:, None]


def skirt(b, v, f, y, colour, down=-.35):
    """What closes the sheet where it stops at the edge of the board: a hem (see hem()) where the hill goes on, and otherwise
    a wall straight down."""
    e = np.sort(np.r_[f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]], axis=1); e, n = np.unique(e, axis=0, return_counts=True); e = e[n == 1]
    for axis, value in ((0, -8.), (0, 8.), (1, float(b.z0)))+(((1, 8.),) if b.places == ['middle'] else ()):
        for i, j in e[(np.abs(v[e][:, :, axis]-value) < 1e-3).all(1)]:
            p, q = np.array([v[i, 0], y[i], v[i, 1]]), np.array([v[j, 0], y[j], v[j, 1]])
            here = colour((p[2]+q[2])/2) if callable(colour) else colour
            if (axis, value) in b.hems:
                if axis == 0 and value in b.seams and (p[2]+q[2])/2 > -8: continue
                a, c = (p, q) if v[i, 1-axis] < v[j, 1-axis] else (q, p)
                b.rims.append((axis, value, a[2-2*axis], a[1], c[2-2*axis], c[1], here)); continue
            low = down if b.look(p[2])['hard'] < 9 else -1.0
            if max(p[1], q[1]) < low or (axis == 0 and value in b.seams and p[2] > -8): continue
            earth = b.look((p[2]+q[2])/2)['earth']; marks = [0, .14, .55, 3.5]; from_ = [p, q]
            for k in range(3):
                to = []
                for c in (p, q):
                    d = c.copy(); d[1] = max(low, c[1]-marks[k+1]-.02*b.at(b.noise[.5], c[0], c[2])); to.append(d)
                c = here*.82 if k == 0 else earth[(k-1) % len(earth)]
                quad = np.array([from_[0], from_[1], to[1], to[0]])
                m = quad.mean(0); out = np.zeros(3); out[2 if axis else 0] = np.sign(value) if axis == 0 or value == 8. else -1
                t = [[0, 1, 2], [0, 2, 3]]
                if np.dot(np.cross(quad[2]-quad[0], quad[1]-quad[0]), out) < 0: t = [[0, 2, 1], [0, 3, 2]]
                b.add(quad, t, c, normals=np.tile(out, (4, 1)))
                from_ = to
                if from_[0][1] <= low+1e-6 and from_[1][1] <= low+1e-6: break


def hem(b):
    """The ground runs on past the edge of the board and dips under the hill, so that no cut shows. It starts at the height of the
    tops, evens out the way the hill does (edge_height in make_island.py), and the paint gives both the same colours there."""
    for axis, value in b.hems:
        rims = [r for r in b.rims if r[:2] == (axis, value)]
        if not rims: continue
        cuts = np.unique(np.round([c for r in rims for c in (r[2], r[4])], 3)); line = []; colours = []
        for s0, s1 in zip(cuts[:-1], cuts[1:]):
            if s1-s0 < .004: continue
            best = None
            for r in rims:                        # the highest of what lies there
                if r[2] > s0+.003 or r[4] < s1-.003: continue
                y = np.interp([s0, s1], [r[2], r[4]], [r[3], r[5]])
                if best is None or y.sum() > best[0].sum(): best = (y, r[6])
            if best is None: continue
            y, c = best
            line += [(s0, y[0], s1, y[1])]; colours.append(c)
        # Points one after another, two at the same place where a step comes to the edge.
        s, y, c = [], [], []
        for (s0, y0, s1, y1), col in zip(line, colours):
            if not s or abs(s[-1]-s0) > .003 or abs(y[-1]-y0) > .004: s.append(s0); y.append(y0); c.append(col)
            s.append(s1); y.append(y1); c.append(col)
        s, y, c = np.array(s), np.array(y), np.array(c); n = len(s)
        fine = np.arange(s[0], s[-1], .06); known = np.interp(fine, s+np.arange(n)*1e-7, y); known = np.where(known > .02, known-.02, -1.1)
        def hill(d):
            w = 1/((s[:, None]-fine)**2+d*d)**2; return (w*known).sum(1)/w.sum(1)
        out = np.sign(value) if axis == 0 else -1.; rows = [y, y*.55+hill(.3)*.45, hill(.7)-.02, hill(1.2)-.30]
        P = [np.c_[np.full(n, value+out*d), r, s] if axis == 0 else np.c_[s, r, np.full(n, value+out*d)] for d, r in zip((0, .3, .7, 1.2), rows)]
        i = np.arange(n-1); i = i[(s[1:]-s[:-1] < .003) | (y[:-1] > -.3)]
        T = np.concatenate([np.r_[np.c_[k*n+i, k*n+i+1, k*n+n+i], np.c_[k*n+i+1, k*n+n+i+1, k*n+n+i]] for k in range(3)])
        P = np.concatenate(P); up = np.cross(P[T[:, 2]]-P[T[:, 0]], P[T[:, 1]]-P[T[:, 0]])[:, 1]
        if up.sum() < 0: T = T[:, ::-1]
        lean = np.zeros(3); lean[2*axis] = out*.12
        N = np.tile(np.array([0, 1., 0])+lean, (len(P), 1)); N /= np.linalg.norm(N, axis=1)[:, None]
        b.add(P, T, np.tile(c, (4, 1)), normals=N)


# --- Sand -----------------------------------------------------------------------------------------------------------

_back = []
def back_of_dunes():
    """How high the last edge of the dunes is, where the Middle carries on."""
    if not _back:
        d = Board(['dunes', 'long_sand']); d.trod = worn_ways(d); d.sand_height = None
        make_sand(d, soft_and_hard(d)[0], None)
        row = int(np.argmin(np.abs(d.z-d.z0-STEP/2))); _back.append((d.x.copy(), d.dress[row].copy()))
    return _back[0]


def signed(b, shape):
    """Metres inside (above 0) or outside an outline, on the raster."""
    m = np.zeros(b.big.shape, bool); gen = shapely.contains_xy(shape, b.X.ravel(), b.Z.ravel()).reshape(m.shape)
    return (distance_transform_edt(gen)-distance_transform_edt(~gen))*STEP


def make_sand(b, soft, hard_shape):
    heights = sorted(soft); low = heights[0]
    shore = signed(b, soft[low]); H = np.full(b.big.shape, low)
    for h, under in zip(heights[1:], heights[:-1]):
        d = signed(b, soft[h]); crust = np.clip(b.noise[1.3], -1, 1)*.5+.5             # some lips crisp, some worn down
        wide = .30-.12*crust
        k = np.clip((d+wide)/(wide+.20), 0, 1); H += (h-under)*(k*k*(3-2*k))
    # Down to the water and under it.
    d = shore+.05*b.noise[.5]
    H = np.where(d > -.04, H*np.interp(d, [-.04, .12, .40, .70], [0, .52, .92, 1.]), np.interp(d, [-1.1, -.5, -.04], [-1.3, -.42, 0]))
    if b.places == ['middle']:                  # It goes over into the dunes without a step.
        x, there = back_of_dunes(); t = ramp(7.60, 7.96, b.Z); H = H*(1-t)+np.interp(b.X, x, there)*t
    if b.wide:                                  # A sandbank comes up slowly, and the bottom round it is the sea's own (core/bay.gd).
        d = shore+.10*b.noise[.5]+.16*b.noise[1.3]; rise = np.interp(d, [-.04, .5, 1.3, 2.4], [0, .40, .78, 1.])
        full = np.full(b.big.shape, low)
        for h, under in zip(heights[1:], heights[:-1]):
            k = np.clip((signed(b, soft[h])+1.3)/2.2, 0, 1); full += (h-under)*(k*k*(3-2*k))
        H = np.where(d > -.04, full*rise, np.interp(d, [-1.3, -.04], [-.36, 0]))
    b.sand_height = H
    lines, dry_wave = [], None
    wave = np.zeros(H.shape)
    flat = np.hypot(*np.gradient(gaussian_filter(H, 2), STEP)) < .10
    look = b.look(0)
    inland = signed(b, hard_shape) if hard_shape is not None and not hard_shape.is_empty else np.full(H.shape, -9.)
    is_open = (shore > 1.25) & flat & (inland < -.35)
    if b.wide: is_open &= (b.X > -9) & (b.X < 25) & (b.Z > -9) & (shore > 2.2)        # no ripples where nobody gets near
    is_open &= distance_transform_edt(is_open)*STEP > .0
    trod = b.trod
    calm = gaussian_filter(is_open.astype(float), .16/STEP)+.13*b.noise[1.3]+.10*np.clip(trod-.9, -1, .6)
    rippled = b.outline(np.where(gaussian_filter(is_open.astype(float), .1/STEP) > .55, calm+.16*b.noise[2.6], 0), .98, 1.2, .03)
    phase = (b.Z+.10*b.X+.17*b.noise[1.3]+.05*b.noise[.5])/.43
    if not rippled.is_empty:
        grow = np.clip(signed(b, rippled)/.45, 0, 1); part = phase % 1
        wave = grow*.015*np.where(part < .74, part/.74, (1-part)/.26)
        gen = contourpy.contour_generator(b.x, b.z, phase)
        for k in range(int(phase.min()), int(phase.max())+1):
            for at_, fine in ((k+.74, .012), (k+1., .012)):
                for l in gen.lines(at_):
                    if len(l) < 4: continue
                    for part_ in lines_of(LineString(l).intersection(rippled)):
                        if LineString(part_).length > .3: lines.append(np.array(LineString(part_).simplify(fine).segmentize(.55).coords))
    dress = b.dress = H+wave
    # The board, and a slope that runs on under the sea in front and at the sides.
    tiles = unary_union([box(x+b.x0, y+b.z0, x+1+b.x0, y+1+b.z0) for y in range(b.n) for x in range(b.w) if 0 < b.tile[y, x] < min(b.look(y+b.z0)['hard'], 9)])
    b.sand_area = tiles.buffer(.95, join_style='mitre')
    whole = soft[low].buffer(.8).intersection(b.sand_area).intersection(unary_union([box(b.x0, b.z0, b.x1, b.z1)] if b.places[0] in ALONE or b.wide else [box(-8, b.z0, 8, 8), box(-8 if -8. in b.seams else -9.2, SIDE_SEA, 8 if 8. in b.seams else 9.2, 9.2)]))
    if hard_shape is not None and not hard_shape.is_empty: whole = whole.difference(hard_shape.buffer(-.22))
    whole = whole.simplify(.03).segmentize(.8)
    def along(shape, d, fine=.03): return [np.array(LineString(l).simplify(fine).segmentize(.7).coords) for l in lines_of(shape.buffer(d).boundary.intersection(whole))]
    lines += along(soft[low], -.45)+along(soft[low], -.1)+along(soft[low], .22)
    for h in heights[1:]: lines += along(soft[h], -.17)+along(soft[h], .02)+along(soft[h], .27)+along(soft[h], .6)
    if hard_shape is not None and not hard_shape.is_empty: lines += along(hard_shape, .03)+along(hard_shape, .20)+along(hard_shape, .55)
    # Where the last waves reached. The wet part shines, and ends in an uneven curve.
    # Each wave leaves a rounded tongue, with a point between it and the next.
    tongue = np.minimum(np.abs(gaussian_filter(b.noise[.5], .3/STEP)*2.2+.55*b.noise[1.3]+.35*b.noise[2.6]), 1.15)
    f = shore-.52*tongue+.02*b.noise[.5]
    if not b.wide: f = np.where((b.Z > 8.5) | ((b.X > 8.6) & (8. not in b.seams)) | ((b.X < -8.6) & (-8. not in b.seams)), -2, f)
    dry = b.outline(f-.16, 0., 1., .012); damp_gone = b.outline(f-.30-.16*np.clip(b.noise[2.6]+.4, 0, 1.5), 0., .8, .012)
    dry = dry.buffer(-.13).buffer(.13).simplify(.012); damp_gone = damp_gone.buffer(-.10).buffer(.10).simplify(.012)
    turfy = Polygon()
    if look['hard'] >= 9:                       # low dune turf at the back, in crisp uneven patches
        t = (H-1.16)*1.5+.26*b.noise[.5]+.32*b.noise[1.3]-.55*np.clip(.75-trod, 0, .75)
        turfy = b.outline(t, 0., .35)
    # Paler sand, blown dry and lying in long tongues beside the shore.
    drift = gaussian_filter(np.random.default_rng(b.seed+5).normal(size=H.shape), (.24/STEP, .85/STEP)); drift /= drift.std()
    blown = b.outline(np.where((shore > 1.0) & (inland < -.4) & (b.places[-1] in ('long_sand', 'far_sand', 'river_mouth')), drift+.22*b.noise[.5]-.72, -1), 0., .35, .015)
    if not blown.is_empty: blown = blown.difference(turfy.buffer(.1))
    for s in (dry, damp_gone, turfy, blown):
        lines += [np.array(LineString(l).simplify(.012).segmentize(.6).coords) for l in lines_of(s.boundary.intersection(whole))]
    v, f = sheet(whole, lines, dots_in(b, whole, 1.8 if b.wide else 1.0, lines))
    mid = v[f].mean(1)
    kind = np.zeros(len(f), int)
    if not blown.is_empty: kind[shapely.contains_xy(blown, mid[:, 0], mid[:, 1])] = 1
    if not turfy.is_empty: kind[shapely.contains_xy(turfy, mid[:, 0], mid[:, 1])] = 4
    kind[~shapely.contains_xy(damp_gone, mid[:, 0], mid[:, 1])] = 2
    kind[~shapely.contains_xy(dry, mid[:, 0], mid[:, 1])] = 3
    y = b.at(dress, v[:, 0], v[:, 1])
    smooth = gaussian_filter(H+.3*wave, 1.7)      # full ripples would each catch the sun as a hard white line
    gz, gx = np.gradient(smooth, STEP)
    N = np.c_[-1.15*b.at(gx, v[:, 0], v[:, 1]), np.ones(len(v)), -1.15*b.at(gz, v[:, 0], v[:, 1])]; N += pressed(b, v, .05)-[0, 1, 0]
    N /= np.linalg.norm(N, axis=1)[:, None]
    hump = b.at(H-gaussian_filter(H, .30/STEP), v[:, 0], v[:, 1])           # lips stand out pale, feet of banks dark
    crest = b.at(wave, v[:, 0], v[:, 1])/.015; rip = b.at(gaussian_filter((wave > 0).astype(float), 2), v[:, 0], v[:, 1])
    for k, name in enumerate(['sand', 'pale', 'damp', 'wet', 'turf']):
        t = f[kind == k]
        if not len(t): continue
        used, at_ = np.unique(t, return_inverse=True); t = at_.reshape(-1, 3); p = v[used]
        base = np.array([b.look(z)[name] if name != 'turf' else b.look(z)['turf'][0] for z in p[:, 1]])
        if k == 1: base = np.clip(np.array([b.look(z)['sand'] for z in p[:, 1]])*[1.03, 1.07, 1.12], 0, 1)
        paler = np.array([b.look(z)['pale' if name != 'turf' else 'rim'] for z in p[:, 1]])
        c = tint(b, p, base, .03)
        if k != 3: c = mix(c, paler, np.clip(hump[used]*9, 0, .8)); c = c*(1-np.clip(-hump[used]*5.0, 0, .30))[:, None]
        if k < 2: c = mix(c*(1-.13*(rip[used]*(1-crest[used])))[:, None], paler, .35*rip[used]*crest[used])
        b.add(np.c_[p[:, 0], y[used], p[:, 1]], t, c, GLAZED if k == 3 else MATT, N[used])
    if not b.wide: skirt(b, v, f, y, look['sand'])
    if not turfy.is_empty:                      # blades along the edge of the dune turf
        for l in lines_of(turfy.boundary.intersection(box(-7.9, b.z0+.1, 7.9, 8))):
            l = LineString(l)
            for s in np.arange(.1, l.length, .16):
                if b.rng.random() < .55: q = l.interpolate(s); blades(b, np.array([q.x, float(b.at(H, q.x, q.y))-.01, q.y]), b.rng.uniform(-1, 1, 2), look, 2)


# --- Slabs ----------------------------------------------------------------------------------------------------------

def blades(b, at, way, look, count, size=1.):
    for _ in range(count):
        d = np.array([way[0], 0, way[1]])*b.rng.uniform(.3, 1.1)+np.array([b.rng.normal()*.35, 0, b.rng.normal()*.35]); d /= max(1., np.linalg.norm(d))
        high = b.rng.uniform(.09, .20)*size; o = at+np.array([b.rng.normal()*.05, 0, b.rng.normal()*.05])
        side = np.cross([0, 1, 0], d+[.01, 0, .02]); side /= np.linalg.norm(side); side *= .017
        mid = o+d*high*.35+[0, high*.72, 0]; tip = o+d*high*1.05+[0, high*.86, 0]
        dark, light = look['drip']*1.05, mix(look['rim'], look['turf'][0], b.rng.uniform(0, .7))
        n = np.tile(np.array([d[0]*.4, .9, d[2]*.4]), (5, 1)); n /= np.linalg.norm(n, axis=1)[:, None]
        b.add([o-side, o+side, mid-side*.8, mid+side*.8, tip], [[0, 2, 1], [1, 2, 3], [2, 4, 3]], np.array([dark, dark, mix(dark, light, .6), mix(dark, light, .6), light]), MATT, n,
              sway=np.array([0, 0, .006, .006, .018]))


def pebble(b, at, out, size, c, glow=GLAZED, soft=1.):
    side = np.cross([0, 1, 0], out); side /= np.linalg.norm(side)+1e-9; up = np.cross(out, side); P = [at+out*size*.55]
    turn = b.rng.uniform(0, 6)
    for k in range(6): a = turn+k*np.pi/3; P.append(at-out*size*.15+(side*np.cos(a)*1.25+up*np.sin(a)*.8)*size*b.rng.uniform(.85, 1.1))
    P = np.array(P); T = np.array([[0, k+1, (k+1) % 6+1] for k in range(6)])
    if np.dot(np.cross(P[2]-P[0], P[1]-P[0]), out) < 0: T = T[:, ::-1]
    n = P-(at-out*size*.6); n /= np.linalg.norm(n, axis=1)[:, None]
    b.add(P, T, c, glow, n, soft=soft)


def ring_points(b, ring):
    """One outline as points close together on bends and further apart where it runs straight, with a point exactly on each edge of the board."""
    cuts = [LineString([(-8, -99), (-8, 99)]), LineString([(8, -99), (8, 99)]), LineString([(-99, b.z0), (99, b.z0)])]
    if b.front == 8: cuts.append(LineString([(-99, 8), (99, 8)]))
    for i in range(1, len(b.places)): cuts.append(LineString([(-99, b.z0+16*i), (99, b.z0+16*i)]))
    line = LineString(ring).simplify(.062 if b.pools else .058).segmentize(.8); at = [line.project(Point(p)) for p in line.coords[:-1]]
    for c in cuts:
        for g in getattr(line.intersection(c), 'geoms', [line.intersection(c)]):
            if not g.is_empty and g.geom_type == 'Point': at.append(line.project(g))
    at = np.unique(np.round(at, 4)); keep = [at[0]]
    for s in at[1:]:
        if s-keep[-1] > .07: keep.append(s)
        else:
            p = line.interpolate(s)
            if min(abs(abs(p.x)-8), min(abs(p.y-b.z0-16*i) for i in range(len(b.places))), abs(p.y-b.front)) < 1e-3: keep[-1] = s
    p = np.array([line.interpolate(s).coords[0] for s in keep])
    a = np.sum(p[:, 0]*np.roll(p[:, 1], -1)-np.roll(p[:, 0], -1)*p[:, 1])
    t = np.roll(p, -1, 0)-np.roll(p, 1, 0); t /= np.linalg.norm(t, axis=1)[:, None]
    return p, np.c_[t[:, 1], -t[:, 0]]*np.sign(a)          # points, and which way is out... for a hole the caller turns it round


def make_slabs(b, hard, soft_shape):
    heights = sorted(hard); board = box(-8, b.z0, 8, b.front); tops = {}
    def floor(p):
        """Whatever lies at a point, from the drawn outlines and not from the tiles."""
        for h in reversed(heights):
            if hard_has[h].contains(p): return h
        return None
    hard_has = {h: shapely.prepared.prep(hard[h]) for h in heights}
    gap_to_next = {}
    for k, h in enumerate(heights):
        shape = hard[h]; above = hard[heights[k+1]] if k+1 < len(heights) else Polygon()
        inner = []
        for poly in (shape.geoms if hasattr(shape, 'geoms') else [shape]):
            shells = []
            for r, ring in enumerate([poly.exterior]+list(poly.interiors)):
                p, out = ring_points(b, np.array(ring.coords))
                if r > 0: out = -out
                q = p+out*.05
                if poly.contains(Point(q[len(q)//3])) and poly.contains(Point(q[0])): out = -out
                shells.append(p-out*edge_in(b, p))
                sweep(b, h, p, out, above, floor, soft_shape)
            inner.append(Polygon(shells[0], shells[1:]).buffer(0))
        inner = unary_union(inner).intersection(board)
        if inner.is_empty: continue
        top = inner.difference(above.buffer(-.09 if b.places == ['sounding_caves'] else -.035)).buffer(-.02).buffer(.02, join_style='mitre') if not above.is_empty else inner
        if top.is_empty: continue
        # Patches. Worn earth along the ways people walk, moss or grass of another green elsewhere.
        trod = np.where(np.abs(b.X) > 7.7, 9, b.trod)
        worn = b.outline(gaussian_filter((trod < .30).astype(float), .20/STEP)+.13*b.noise[1.3]+.05*b.noise[.5]-.53, 0., .7, .02).intersection(inner.buffer(-.05))
        if b.places == ['sounding_caves']: worn = Polygon()
        patch = b.outline(b.noise[1.3]*.55+.75*b.noise[.5]+.12*b.noise[.18]-(.9 if 'green_pool' in b.places else .75), 0., .14, .03)
        lines = []
        for s in (worn, patch): lines += [np.array(LineString(l).simplify(.045).segmentize(1.6).coords) for l in lines_of(s.boundary.intersection(top)) if LineString(l).length > .2]
        if not above.is_empty:
            for d in (.04, .26): lines += [np.array(LineString(l).simplify(.045 if d < .1 else .09).segmentize(1.4).coords) for l in lines_of(above.buffer(d).boundary.intersection(top))]
        v, f = sheet(top.segmentize(2.4), lines, dots_in(b, top, 2.6, lines))
        mid = v[f].mean(1); kind = np.zeros(len(f), int)
        if not patch.is_empty: kind[shapely.contains_xy(patch, mid[:, 0], mid[:, 1])] = 1
        if not worn.is_empty: kind[shapely.contains_xy(worn, mid[:, 0], mid[:, 1])] = 2
        N = pressed(b, v, .06)
        edge = shapely.distance(shapely.points(v), inner.boundary)
        for kk in range(3):
            t = f[kind == kk]
            if not len(t): continue
            used, at_ = np.unique(t, return_inverse=True); t = at_.reshape(-1, 3); p = v[used]
            c = np.array([top_colour(b, z, h, kk) for z in p[:, 1]])
            c = tint(b, p, c, .05); rim = np.array([b.look(z)['rim'] for z in p[:, 1]])
            c = mix(c, rim, .06*ramp(.02, 0., edge[used]))
            b.add(np.c_[p[:, 0], np.full(len(p), h), p[:, 1]], t, c, MATT, N[used])
        strokes(b, h, top, patch, worn)
        skirt(b, v, f, np.full(len(v), h), (lambda z: top_colour(b, z, h, 0)) if len(b.places) > 2 else top_colour(b, 0 if len(b.places) == 1 else b.z0, h, 0))


def strokes(b, h, top, patch, worn):
    """Single strokes of a pointed brush: along the edge of every patch, and in small fans on open turf. Pebbles beside the worn ways."""
    if b.places == ['sounding_caves']: return
    room = shapely.prepared.prep(top.buffer(-.10)); P, T, C = [], [], []
    def stroke(x, z, way, long, c, wide=.016):
        d = np.array([np.cos(way), np.sin(way)]); s = np.array([-d[1], d[0]])*wide; tip = np.array([x, z])+d*long
        if not room.contains(Point(tip)) or not room.contains(Point(x, z)): return
        k = len(P); P.extend([[x-s[0], h+.005, z-s[1]], [tip[0], h+.005, tip[1]], [x+s[0], h+.005, z+s[1]]]); T.append([k, k+1, k+2]); C.extend([np.clip(c, 0, 1)]*3)
    pond = 'green_pool' in b.places
    for shape, kind in ((patch, 1), (worn, 0)):       # grass of the patch reaches out, and grass reaches in over the bare earth
        for l in lines_of(shape.boundary.intersection(top)):
            l = LineString(l)
            for s in np.arange(.05, l.length-.05, .24 if not pond else .34):
                s += b.rng.uniform(-.05, .05); q, e = l.interpolate(s), l.interpolate(s+.02); a = np.arctan2(e.y-q.y, e.x-q.x)+np.pi/2
                probe = shape.contains(Point(q.x+.05*np.cos(a), q.y+.05*np.sin(a))); a += np.pi*(probe == (kind == 1))
                a += b.rng.normal()*.45; back = .01
                stroke(q.x-np.cos(a)*back, q.y-np.sin(a)*back, a, b.rng.uniform(.06, .17), top_colour(b, q.y, h, kind), .026)
    x0, z0, x1, z1 = top.bounds; bare = shapely.prepared.prep(worn.buffer(.05)) if not worn.is_empty else None
    for _ in range(int(top.area*(1.1 if not pond else .6))):
        x, z = b.rng.uniform(x0, x1), b.rng.uniform(z0, z1)
        if b.at(b.noise[.5], x, z) < .15 or not room.contains(Point(x, z)) or (bare and bare.contains(Point(x, z))): continue
        look = b.look(z); c = top_colour(b, z, h, 0); c = mix(c, look['rim'], .55) if b.rng.random() < .5 else mix(c, look['drip'], .40); way = b.rng.uniform(0, 6.3)
        for k in range(b.rng.integers(2, 5)): stroke(x, z, way+(k-1.5)*.5+b.rng.normal()*.1, b.rng.uniform(.07, .16), c)
    if P: b.add(P, T, np.array(C), normals=np.tile([0, 1., 0], (len(P), 1)), soft=0.)
    if b.places[-1] == 'washing_cove' and not worn.is_empty:      # white pebbles pressed in on both sides of the way
        for l in lines_of(worn.boundary.intersection(top)):
            l = LineString(l); s = .1
            while s < l.length:
                q = l.interpolate(s); s += b.rng.uniform(.14, .75)
                if room.contains(q): pebble(b, np.array([q.x, h+.002, q.y]), np.array([.01, 1., .02]), b.rng.uniform(.03, .058), mix(rgb('fffaf0'), rgb('b9b4a6'), b.rng.random()**2), MATT, 0.)


def top_colour(b, z, h, kind):
    look = b.look(z); turf = look['turf']; k = np.clip((h-.45-look.get('lies', 0))/look.get('each', .9), 0, len(turf)-1.001); i = int(k)
    base = mix(turf[i], turf[i+1], k-i)
    if kind == 1: return mix(base, look['patch'], .50)
    if kind == 2: return mix(base, look['worn'], .80)
    return base


def edge_in(b, p):
    return np.full((len(p), 1), .13 if b.places == ['sounding_caves'] else .07)


def sweep(b, h, p, out, above, floor, soft_shape):
    n = len(p)
    inside = (np.abs(p[:, 0]) <= 8+1e-3) & (p[:, 1] >= b.z0-1e-3) & (p[:, 1] <= b.front+1e-3)
    shown = np.ones(n, bool)
    if not above.is_empty: shown = ~shapely.contains_xy(above.buffer(.07), p[:, 0], p[:, 1])
    low = np.empty(n)
    for i in range(n):
        q = p[i]+out[i]*.16; g = floor(Point(q)); wet = -1.1
        if g is None:
            g = float(b.at(b.sand_height, q[0], q[1])) if b.sand_height is not None else wet
            if b.sand_height is None or not b.sand_area.contains(Point(q)): g = wet
        low[i] = min(g, h-.1)
    low = np.minimum(low, np.minimum(np.roll(low, 1), np.roll(low, -1)))
    drop = h-low
    ni = b.at(b.noise[.18], p[:, 0], p[:, 1]); nm = b.at(b.noise[.5], p[:, 0], p[:, 1])
    look = [b.look(z) for z in p[:, 1]]; get = lambda name: np.array([l[name] for l in look])
    rocky = np.array([l.get('rock', 0.) for l in look]); is_rock = rocky.mean() > .75
    top = np.array([top_colour(b, z, h, 0) for z in p[:, 1]]); top = tint(b, p, top, .05); rim, drip = get('rim'), get('drip')
    # A step belongs to the ground it is cut from: what it is made of leans towards the colour on top, and nothing on it is near black.
    if not is_rock: drip = mix(drip, top, .30)
    layer = lambda: mix(get('earth'), top[:, None], .0 if is_rock else .30)
    is_pool = 'green_pool' in b.places and p[:, 1].mean() < -8
    P3 = lambda o, y: np.c_[p[:, 0]+out[:, 0]*o, h+y, p[:, 1]+out[:, 1]*o]
    k = np.minimum(1, drop/.35); draw = np.array([shown[i] or shown[(i+1) % n] for i in range(n)]) & inside & np.roll(inside, -1)
    def strip(A, B, ca, cb, glow=MATT, flat=False, normals=None):
        idx = np.arange(n)[draw]; j = (idx+1) % n
        P = np.r_[A, B]; C = np.r_[ca, cb]; T = np.r_[np.c_[idx, j, idx+n], np.c_[j, j+n, idx+n]]
        # turned outward
        c = np.cross(P[T[:, 2]]-P[T[:, 0]], P[T[:, 1]]-P[T[:, 0]]); o = np.r_[out[idx], out[idx]]
        if np.sum(c[:, 0]*o[:, 0]+c[:, 2]*o[:, 1])+np.sum(c[:, 1]*.3) < 0: T = T[:, ::-1]
        used, at_ = np.unique(T, return_inverse=True); 
        if len(used): b.add(P[used], at_.reshape(-1, 3), C[used], glow, None if normals is None else normals[used], flat)
    for i in np.arange(n)[inside & shown]:       # the end of a wall at the edge of the board is closed off
        for axis, edge in ((0, -8.), (0, 8.), (1, float(b.z0))):
            if abs(p[i, axis]-edge) > 1e-3 or (axis == 1 and len(b.places) > 1 and edge != b.z0): continue
            if (axis, edge) in b.hems: continue
            A, B = p[i]-out[i]*.17, p[i]+out[i]*.012; A[axis] = B[axis] = edge; o = np.zeros(3); o[0 if axis == 0 else 2] = np.sign(edge) if axis == 0 else -1
            for y0, y1, c in ((h-.012, h-.14, look[i]['drip']), (h-.14, h-.55, look[i]['earth'][0]), (h-.55, min(-.35, h-.6), look[i]['earth'][1])):
                q = np.array([[A[0], y0, A[1]], [B[0], y0, B[1]], [B[0], y1, B[1]], [A[0], y1, A[1]]]); t = [[0, 1, 2], [0, 2, 3]]
                if np.dot(np.cross(q[2]-q[0], q[1]-q[0]), o) < 0: t = [[0, 2, 1], [0, 3, 2]]
                b.add(q, t, c, normals=np.tile(o, (4, 1)))
    slant = lambda up, away: np.c_[out[:, 0]*away, np.full(n, float(up)), out[:, 1]*away]/np.hypot(up, away)
    if is_rock:
        # Chiselled: a narrow pale bevel, then courses that stand in and out, broken here and there at the corner.
        broken = np.where(ni > 1.1, b.rng.uniform(.05, .10, n), 0.)*k
        A = P3(-.13, np.zeros(n)); B = P3(.015-broken, -.05*k-broken*.9)
        strip(A, B, mix(top, rim, .35), rim, flat=False, normals=np.r_[slant(1, .25), slant(1, .8)])
        most = float(np.max(drop[draw])) if draw.any() else .3; courses = int(np.clip(round(most/.30), 1, 7))
        prev, earth = B, get('earth'); earth = mix(earth, earth.mean(1, keepdims=True), .5); uneven = b.rng.uniform(-.25, .25, 9)/courses
        for c in range(courses):
            t = (c+1.)/courses; y = -.05*k-(drop+.06-.05*k)*np.clip(t+(.22/courses*nm+uneven[c])*(t < 1), 0, 1)
            jut = b.rng.uniform(-.055, .035)+b.rng.uniform(-.045, .045, n)
            C = P3(np.where(t < 1, jut, jut+.03), y); col = earth[:, (c+int(h*7)) % earth.shape[1]]
            strip(prev, C, col*1.06, col*.90, flat=True); prev = C
        return
    # Turf: a rounded lip that hangs a little over, a dark line where the glaze gathers under it, then pressed earth.
    moss = rocky[:, None]
    hang = np.clip(.062+.034*ni+.034*nm+(.05+.07*np.maximum(ni, 0))*rocky, .03, .30)*k
    thin = np.clip(.5+.45*nm, 0, 1)            # pressed flat here, thick there
    r = [(-.07, 0*hang), (.012, -hang*.30), (.024+.014*ni.clip(-1, 1), -hang*.84), (-.012, -hang-.03*k)]
    rows = [P3(o*np.ones(n), y) for o, y in r]
    cols = [mix(top, rim, .08*thin[:, None]), mix(mix(top, drip, .22), rim, .42*thin[:, None]**2), mix(top, drip, .55), mix(drip, layer()[:, 0], .35)*.88]
    norms = [slant(1, .10), slant(1, .75), slant(.05, 1), slant(-.6, 1)]
    for i in range(3): strip(rows[i], rows[i+1], cols[i], cols[i+1], normals=np.r_[norms[i], norms[i+1]])
    dark = rows[3]; hang = hang-.025*k
    most = float(np.max(drop[draw])) if draw.any() else .3; layers = int(np.clip(round((most-.12)/.19), 1, 3 if is_pool else 5)); earth = layer(); prev = dark
    for c in range(layers):
        t = (c+1.)/layers; y = -hang-.055*k-(drop+.05-hang-.055*k)*np.clip(t+.10*nm*(t < 1), 0, 1)
        o = -.02+.045*t+b.rng.uniform(-.018, .018, n)+(.018 if c % 2 else 0)
        C = P3(o, y); col = earth[:, c % earth.shape[1]]
        strip(prev, C, mix(drip, col, .5)*.68 if c == 0 else col*1.08, col*.97, flat=c % 2 == 1); prev = C
    seen = np.arange(n)[draw]
    for i in seen:                                # things set in the earth, and grass along the edge
        j = (i+1) % n; span = np.linalg.norm(p[j]-p[i]); s = b.rng.random(); q = p[i]*(1-s)+p[j]*s; o = out[i]; d = min(drop[i], drop[j])
        o3 = np.array([o[0], 0, o[1]])
        if d > .3 and b.rng.random() < .15*span/.4:
            size = b.rng.uniform(.025, .055); y = h-hang[i]-.06-b.rng.uniform(.25, .8)*(min(d, .7)-hang[i]-.08)
            pebble(b, np.array([q[0], y, q[1]])+o3*.012, o3, size, mix(rgb('d8cdb4'), rgb('8f8a7c'), b.rng.random()))
        if d > .3 and b.rng.random() < .10*span/.4:       # a root end
            a = np.array([q[0], h-hang[i]-.05, q[1]])-o3*.02; side = np.array([-o[1], 0, o[0]])*.011; bend = b.rng.uniform(-.05, .05)
            pts = [a, a+o3*.06+[0, -.05, 0]+side*bend*90, a+o3*.055+[0, -.13-b.rng.uniform(0, .07), 0]+side*bend*200]
            P = np.array([pts[0]-side, pts[0]+side, pts[1]-side*.8, pts[1]+side*.8, pts[2]]); c = mix(look[i]['earth'][2], rgb('cfae84'), .5)
            b.add(P, [[0, 2, 1], [1, 2, 3], [2, 4, 3]], c, MATT, np.tile(o3, (5, 1)))
        thick = b.at(b.noise[1.3], q[0], q[1])
        if d > .12 and thick > -.3 and b.rng.random() < .7*span/.4 and b.at(b.trod, q[0], q[1]) > .5:
            blades(b, np.array([q[0], h-.012, q[1]])-o3*.03, o, look[i], 2)


# --- Boards and steps ------------------------------------------------------------------------------------------------

def block(b, lo, hi, c, bevel=.012, turn=0., glow=GLAZED, wobble=.006, shift=(0, 0, 0), under=False):
    """A sawn or hewn block with a worn edge round its top."""
    lo, hi = np.array(lo, float), np.array(hi, float); m = (lo+hi)/2
    c0 = [(lo[0], lo[2]), (hi[0], lo[2]), (hi[0], hi[2]), (lo[0], hi[2])]; w = b.rng.uniform(-wobble, wobble, (4, 3))
    ring = lambda inset, y: np.array([[x+np.sign(m[0]-x)*inset+w[i, 0], y+w[i, 1], z+np.sign(m[2]-z)*inset+w[i, 2]] for i, (x, z) in enumerate(c0)])
    A, B, C = ring(bevel, hi[1]), ring(0, hi[1]-bevel*.9), ring(0, lo[1])
    if turn:
        r = np.array([[np.cos(turn), 0, np.sin(turn)], [0, 1, 0], [-np.sin(turn), 0, np.cos(turn)]])
        A, B, C = [(q-m)@r.T+m for q in (A, B, C)]
    b.add(A, [[0, 1, 2], [0, 2, 3]], c, glow, np.tile([0, 1., 0], (4, 1)))
    for U, D, k in ((A, B, 1.13), (B, C, .74)):
        for i in range(4):
            j = (i+1) % 4; q = np.array([U[i], U[j], D[j], D[i]]); t = [[0, 1, 2], [0, 2, 3]]
            if np.dot(np.cross(q[2]-q[0], q[1]-q[0]), q.mean(0)-m) < 0: t = [[0, 2, 1], [0, 3, 2]]
            b.add(q, t, np.clip(c*k, 0, 1), glow)


def post(b, x, z, top, r=.075, wet=.16, c=rgb('8a6a4c')):
    """Round, a little crooked, dark up to where the water reaches."""
    a = np.arange(7)*2*np.pi/7+b.rng.uniform(0, 6); lean = b.rng.uniform(-.02, .02, 2)
    marks = [(-1.3, 1.12, rgb('2f2a26')), (wet-.03, 1.06, rgb('2f2a26')), (wet, 1.05, c*.85), (top-.02, .96, c), (top, .80, c*1.25)]
    rows = [np.c_[x+np.cos(a)*r*s+lean[0]*y, np.full(7, y+(.012*np.sin(a*2+x) if y == wet else 0)), z+np.sin(a)*r*s+lean[1]*y] for y, s, _ in marks]
    for i in range(4):
        U, D = rows[i+1], rows[i]; T = [t for k in range(7) for t in ([k, (k+1) % 7, 7+k], [(k+1) % 7, 7+(k+1) % 7, 7+k])]
        P = np.r_[U, D]; cr = np.cross(P[T[0][2]]-P[T[0][0]], P[T[0][1]]-P[T[0][0]])
        if np.dot(cr[[0, 2]], P[T[0][0]][[0, 2]]-[x, z]) < 0: T = [t[::-1] for t in T]
        c0 = marks[i][2] if i != 1 else marks[1][2]*1.15
        b.add(P, T, np.r_[np.tile(marks[i+1][2] if i > 1 else c0, (7, 1)), np.tile(c0, (7, 1))], GLAZED)
    P = np.r_[[[x+lean[0]*top, top+.012, z+lean[1]*top]], rows[4]]; T = np.array([[0, k+1, (k+1) % 7+1] for k in range(7)])
    if np.cross(P[T[0][2]]-P[0], P[T[0][1]]-P[0])[1] < 0: T = T[:, ::-1]
    b.add(P, T, c*1.35, GLAZED)


def boards(b, x0, x1, z0, z1, along, top=.5):
    """A walkway. `along` is the way you walk on it: 0 is x, 1 is z. The boards lie across."""
    wood = [rgb(c) for c in ('c39a68', 'a98255', 'd0aa78', '96734e', 'b98f62')]; lo, hi = ((x0, x1), (z0, z1))[along]; s0, s1 = ((z0, z1), (x0, x1))[along]
    at = lo; last = -1
    while at < hi-.02:
        w = b.rng.uniform(.17, .29); w = hi-at if hi-at-w < .14 else w
        e0, e1 = s0-b.rng.uniform(-.03, .06), s1+b.rng.uniform(-.03, .06); y = top+b.rng.uniform(-.014, .004)
        k = b.rng.integers(5); k = (k+1) % 5 if k == last else k; last = k; c = wood[k]*b.rng.uniform(.94, 1.05)
        a, z = (at+.009, e0), (at+w-.009, e1); lo_ = (a[0], y-.075, a[1]) if along == 0 else (a[1], y-.075, a[0]); hi_ = (z[0], y, z[1]) if along == 0 else (z[1], y, z[0])
        block(b, lo_, hi_, c, .014, b.rng.uniform(-.012, .012), wobble=.004)
        for side in (s0+.17, s1-.17):                # two nails at each end
            for off in (.3, .7):
                q = np.array([at+w*off, y+.0045, side]) if along == 0 else np.array([side, y+.0045, at+w*off]); r = .013
                P = q+np.array([[-r, 0, -r*.4], [r*.2, 0, -r], [r, 0, r*.5], [-r*.3, 0, r]]); b.add(P, [[0, 1, 2], [0, 2, 3]], rgb('3d3431'), GLAZED, np.tile([0, 1., 0], (4, 1)))
        at += w
    for side in (s0+.17, s1-.17):                    # two beams, on posts
        A, B = (lo, top-.21, side-.055), (hi, top-.078, side+.055)
        if along == 1: A, B = (side-.055, top-.21, lo), (side+.055, top-.078, hi)
        block(b, A, B, rgb('7a5c42'), .008)
        for t in np.linspace(lo+.22, hi-.22, max(2, round((hi-lo)/1.6)+1)):
            post(b, *((t, side) if along == 0 else (side, t)), top-.08)


def step_stone(b, x, z, high):
    n = 9; a = np.arange(n)*2*np.pi/n+b.rng.uniform(0, 1); r = b.rng.uniform(.88, 1.08, n); rows = []
    for s, y in ((.70, high), (.93, high-.045), (1.0, high-.13), (.9, high-.5)): rows.append(np.c_[x+np.cos(a)*.46*r*s, np.full(n, y), z+np.sin(a)*.42*r*s])
    stone, wet = rgb('a3a893'), rgb('4c554a'); P = np.r_[[[x, high+.008, z]], rows[0], rows[1], rows[2], rows[3]]; T = []
    for k in range(n):
        j = (k+1) % n; T.append([0, k+1, j+1])
        for q in range(3): u, d = 1+q*n, 1+(q+1)*n; T += [[u+k, d+k, u+j], [u+j, d+k, d+j]]
    T = np.array(T); C = np.r_[np.tile(stone, (n+1, 1)), np.tile(stone*1.12, (n, 1)), np.tile(stone*.72, (n, 1)), np.tile(wet, (n, 1))]
    cr = np.cross(P[T[0][2]]-P[0], P[T[0][1]]-P[0])[1]
    if cr < 0: T = T[:, ::-1]
    C[1:1+n] = mix(C[1:1+n], rgb('6f9a4a'), np.where(np.sin(a+x) > .2, .75, 0))
    b.add(P, T, C, GLAZED)


# --- Everything ------------------------------------------------------------------------------------------------------

def soft_light(b, rays=72, reach=1.6):
    P, T, base = [], [], 0
    for q in b.parts:
        if q['X'][:, 0].max() == 0 and q['soft']: P.append(q['P']); T.append(q['T']+base); base += len(q['P'])
    tree = BVHTree.FromPolygons(np.concatenate(P).tolist(), np.concatenate(T).tolist())
    d = np.random.default_rng(1).normal(size=(rays, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; D = [Vector(x) for x in d]; done = {}
    for q in b.parts:
        o = np.ones(len(q['P']))
        for i, (p, n) in enumerate(zip(q['P'], q['N'])):
            key = (*np.round(p, 3), *np.round(n, 1)); 
            if key in done: o[i] = done[key]; continue
            n = Vector(n); s = Vector(p)+n*.012; total = hit = 0.
            for r in D:
                c = r.dot(n)
                if c < 0: r = -r; c = -c
                if c < .05 : continue
                if r.y < -.25: continue                       # light from below hardly counts, and the ground would always be in its way
                total += c; h = tree.ray_cast(s, r, reach)
                if h[0] is not None: hit += c*(1-.55*h[3]/reach)
            o[i] = done[key] = np.sqrt(max(0, 1-hit/max(total, 1e-6)))
        q['open'] = np.clip(o, .25, 1)


def heights_of(b, hard):
    """What a small thing put down at a point stands on, 8 to a metre."""
    a = -8+(np.arange(128)+.5)/8; X, Z = np.meshgrid(a, b.z0+(np.arange(b.n*8)+.5)/8)
    H = b.at(b.sand_height, X.ravel(), Z.ravel()) if b.sand_height is not None else np.full(X.size, -1.)
    for h in sorted(hard): H[shapely.contains_xy(hard[h].buffer(-.02), X.ravel(), Z.ravel())] = h
    H = H.reshape(X.shape)
    for y in range(b.n):
        for x in range(16):
            s = np.s_[y*8+2:y*8+6, x*8+2:x*8+6]; t = b.real[y, x]
            H[s] = t if t > 0 else (.5 if (LAYOUTS[b.places[y//16]][y%16][x] == '=') else np.minimum(H[s], -.3))
    return np.round(H, 2)


def store_wide(b, folder, t0):
    """All of it is drawn with the first board. The heights are kept for each of the two that can be walked on (Shore.ASIDE)."""
    place = b.places[0]; P, N, C, X, T, base = [], [], [], [], [], 0
    for q in b.parts:
        P.append(q['P']); N.append(q['N']); C.append(np.c_[q['C'], q['open']]); X.append(q['X']); T.append(q['T']+base); base += len(q['P'])
    P, N, C, X, T = map(np.concatenate, (P, N, C, X, T))
    key = np.round(np.c_[P*2000, N*40, C*200, X*1000]).astype('i8'); _, first, at_ = np.unique(key, axis=0, return_index=True, return_inverse=True); T = at_.reshape(-1)[T]
    P, N, C, X = P[first], N[first], C[first], X[first]
    T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
    copies = simpler_copies(P, N, C, X, T); one = T[:1]
    for i, name in enumerate((place, place+'_far')):
        a = (np.arange(128)+.5)/8-8; GX, GZ = np.meshgrid(a+16*i, a); H = np.maximum(b.at(b.sand_height, GX.ravel(), GZ.ravel()), -1).reshape(GX.shape)
        H = np.maximum(H, WADE)                 # whoever wades doesn't sink in further than that
        whole = i == 0; tris = T if whole else np.zeros((1, 3), int); n = len(P) if whole else 1
        with open(Path(folder)/(name+'.bin'), 'wb') as f:
            f.write(struct.pack('II', n, len(tris)*3))
            for a, k in ((P[:n], 'f4'), (N[:n], 'f4'), (C[:n], 'f4'), (X[:n], 'f4'), (tris, 'i4'), (np.round(H, 2), 'f4')): f.write(a.astype(k).tobytes())
            f.write(struct.pack('I', len(copies) if whole else 0))
            for off, I in copies.items() if whole else (): f.write(struct.pack('fI', off, len(I)) + I.astype('i4').tobytes())
    print('%-15s %5d triangles %5d points %.0f s, from afar %s' % (place, len(T), len(P), time.time()-t0, {o: len(I)//3 for o, I in copies.items()}))


def simpler_copies(P, N, C, X, T):
    """The corners of lighter copies for when the landing is seen from the crab's back, by how far off they are in metres."""
    import bake
    m = {'vertex': P, 'normal': N, 'color': C, 'uv2': X, 'index': T.ravel().astype('u4')}
    looks, out, before = bake.Looks(m), {}, T.size
    for off in bake.STEPS:
        I = bake.simpler(m, off, .5)
        if 0 < len(I) < before*.84 and looks.same(I, off, .1): out[off] = I; before = len(I)
    return out


def soft_and_hard(b):
    """The outline of every height, those made of sand and those made of slabs."""
    places = b.places
    limit = {p: LOOK[p]['hard'] for p in places}
    every = sorted(set(np.round(b.tile[b.tile > 0], 4)))
    cut = .4 if 'green_pool' in places else min(limit.values())
    soft = {h: b.region(h, True) for h in every if h < cut}; hard = {h: b.region(h, False) for h in every if h >= cut}
    for tiles in (soft, hard):                  # each one lies inside the one below it
        below = None
        for h in sorted(tiles):
            if below is not None: tiles[h] = tiles[h].intersection(below.buffer(-.015 if tiles is hard else 0)).buffer(0)
            below = tiles[h]
    return soft, hard


def make(places, folder):
    t0 = time.time(); b = Board(places); b.trod = worn_ways(b); b.sand_height = None
    soft, hard = soft_and_hard(b)
    if soft: make_sand(b, soft, hard[min(hard)] if hard else None)
    if hard: make_slabs(b, hard, soft[min(soft)] if soft else None)
    if places[-1] == 'washing_cove': boards(b, -1, 1, 4.0, 8.0, 1)
    if 'river_mouth' in places: boards(b, -1.06, 2.06, -1.0, 1.0, 0); boards(b, -2.04, 5.04, 4.02, 4.98, 0)
    if 'green_pool' in places:
        for x in (-.5, .5, 1.5)[:]: pass
        for y, r in enumerate(LAYOUTS['green_pool']):
            for x, c in enumerate(r):
                if c == '=': step_stone(b, x-7.5, y+.5+b.z0, .505)
    if places == ['grass_shoulder']:            # blocks under the stair up to the old shell
        for i, h in enumerate((3.05, 2.35)):
            for k in range(3):
                z = -1.5+i+.29*k+.02; block(b, (3.5-.53, 1.55, z-.2), (3.5+.53, h-.24*k-.03, z+.22), mix(rgb('c9b79a'), rgb('a4754f'), b.rng.random()*.6), .02, glow=MATT, wobble=.02)
    hem(b); soft_light(b)
    if b.wide: return store_wide(b, folder, t0)
    H = heights_of(b, hard)
    for i, place in enumerate(places):
        z0 = b.z0+16*i; P, N, C, X, T, base = [], [], [], [], [], 0
        for q in b.parts:
            t = q['T']
            if len(places) > 1: mid = q['P'][t][:, :, 2].mean(1); t = t[np.clip((mid-b.z0)//16, 0, len(places)-1) == i]
            if not len(t): continue
            used, at_ = np.unique(t, return_inverse=True)
            P.append(q['P'][used]); N.append(q['N'][used]); C.append(np.c_[q['C'][used], q['open'][used]]); X.append(q['X'][used]); T.append(at_.reshape(-1, 3)+base); base += len(used)
        P, N, C, X, T = map(np.concatenate, (P, N, C, X, T))
        # One point for all that is the same in every way.
        key = np.round(np.c_[P*2000, N*40, C*200, X*1000]).astype('i8'); _, first, at_ = np.unique(key, axis=0, return_index=True, return_inverse=True); T = at_.reshape(-1)[T]
        P, N, C, X = P[first], N[first], C[first], X[first]
        P = P+[16 if place in BESIDE or place == 'terraces' else 0, 0, ALONE.get(place, 0)]
        ok = (T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2]); T = T[ok]
        with open(Path(folder)/(place+'.bin'), 'wb') as f:
            f.write(struct.pack('II', len(P), len(T)*3))
            copies = simpler_copies(P, N, C, X, T)
            for a, k in ((P, 'f4'), (N, 'f4'), (C, 'f4'), (X, 'f4'), (T, 'i4'), (H[i*128:(i+1)*128], 'f4')): f.write(a.astype(k).tobytes())
            f.write(struct.pack('I', len(copies)))
            for off, I in copies.items(): f.write(struct.pack('fI', off, len(I)) + I.astype('i4').tobytes())
        real = b.real[i*16:(i+1)*16]; mid = H[i*128+4:(i+1)*128:8, 4::8]
        assert np.abs((mid-real)[real > 0]).max() < .011, place
        print('%-15s %5d triangles %5d points %.0f s, from afar %s' % (place, len(T), len(P), time.time()-t0, {o: len(I)//3 for o, I in copies.items()}))


if __name__ == '__main__':
    Path(sys.argv[1]).mkdir(parents=True, exist_ok=True)
    for places in (['middle'], ['burrows'], ['dunes', 'long_sand'], ['far_sand'], ['green_pool', 'river_mouth'], ['grass_shoulder'], ['far_shoulder'], ['terraces'], ['sounding_caves'], chain('washing_cove'), *([p] for p in WIDE)):
        if len(sys.argv) < 3 or places[-1] in sys.argv[2:]: make(places, sys.argv[1])
