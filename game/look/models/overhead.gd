class_name Overhead
extends RefCounted
## What is over somebody's head indoors, seen from below: the roof that was built there with its rafters, the boards of a
## floor above, a canvas, or nothing but the sky. For the huts and cottages (world/room.gd) and the houses drawn with Build
## (world/house_view.gd).
##
## It is made from squares and from the roofs over them. How high the lining is at a point is the highest of those roofs
## there, so two that meet at a corner meet from below as well. It comes in five parts: the slopes that go down towards
## each of the four sides, and what is flat. The eye is mostly a little outside the room, and looks in past the near ones:
## a part is left out while the eye is behind it.

const LINING := {  ## By the roof: what it shows from below, and its colours. The glass shows the sky, so there are only its bars.
	"shingle": ["boards", ["a9977b", "9d8b70", "b3a288"]], "tile": ["tiles", ["cf9b80", "c48d72", "d9a88d"]], "thatch": ["thatch", ["e9d29a", "dfc68a", "f0dcae"]],
	"shell": ["plaster", ["f3dcc4", "e9b39a"]], "turf": ["boards", ["a58a5f", "97805a", "8f8d5c"]], "copper": ["boards", ["cba684", "c09a78", "d5b292"]], "glass": ["", []],
	"hut": ["boards", ["c39a80", "b88f76", "cda68c"]], "canvas": ["cloth", ["fbf4e4", "f0d39a"]], "floor": ["wood", ["d8bb94", "cfb189", "e0c6a2"]]}
const RAFTER := Color("8a6440")
const WHITE := Color("f2e4c6")
const FINE := 4  ## How many pieces a square is cut into each way.
const EVEN := -2.45  ## Glow. Clear and even like the walls, for it always lies in the shade.
const UNDER := 0.10  ## How far the lining is under the top of its roof.
const FURTHER := 5.5  ## Metres that it goes on past a wall that has been left out for the eye,
const OVER_EYE := 0.75  ## and how far over the walls it still is there.
enum { FLAT = 4 }

const NEARER := 0.25  ## See near_to().


## One roof: `at` is the middle of it, `size` how long and how deep it is, `along` whether its ridge runs along x, `high` how
## far the ridge is over the walls and `half` how far from it the eaves are. `more` is how much further each end goes, into another.
class Lid:
	var at: Vector2
	var size: Vector2
	var along := true
	var high := 1.0
	var half := 1.0
	var more := [0.0, 0.0]
	var round_ := false  ## A turret.
	var sags := 0.0  ## How far cloth hangs in the middle.
	var tint: Variant = null  ## A colour instead of its usual one, as in the `tint` of a cell.

	func over(p: Vector2) -> float:
		var d := p - at
		if round_:
			var k := pow(pow(absf(d.x) / (size.x * 0.5 + 0.30), 6.0) + pow(absf(d.y) / (size.y * 0.5 + 0.30), 6.0), 1.0 / 6.0)
			return maxf(0.0, high * (1.0 - pow(minf(k, 1.0), 1.087)) - 0.14)
		if not along:
			d = Vector2(d.y, d.x)
		var long := size.x if along else size.y
		var deep := size.y if along else size.x
		if d.x < -long * 0.5 - more[0] - 0.001 or d.x > long * 0.5 + more[1] + 0.001 or absf(d.y) > deep * 0.5 + 0.001:
			return -1.0
		var k := absf(d.y) / half
		return maxf(0.0, high * (1.0 - k) - UNDER - sags * sin(minf(k, 1.0) * PI))


## `cells` are the squares: {at: the middle of its floor, tile, kind: a roof of LINING, "floor" or "", wall: [what of, colour]}.
## `tall` is how high the walls are. Gives {parts: [{mesh, out, on}], tris} for up to five parts: the eye sees one while it is
## on the side of `on` that `out` points away from.
static func make(cells: Array, covers: Array, tall: float, seed_value := 1) -> Array:
	var kits: Array[MeshKit] = []
	var on: Array[Vector3] = []
	var out: Array[Vector3] = []
	var much: Array[float] = []
	for i in 5:
		kits.append(MeshKit.new(seed_value + i))
		kits[i].glow = EVEN
		on.append(Vector3.ZERO)
		out.append(Vector3.ZERO)
		much.append(0.0)
	var by := {}
	for c: Dictionary in cells:
		by[c.tile] = c
	var up := func(p: Vector2) -> float:
		var best := 0.0
		for each: Lid in covers:
			best = maxf(best, each.over(p))
		return best
	for c: Dictionary in cells:
		if c.kind == "floor":
			_boards(kits[FLAT], c, tall, by)
			on[FLAT] += c.at + Vector3(0, tall, 0)
			much[FLAT] += 1.0
			continue
		if c.kind == "":
			continue
		var kind: Array = LINING[c.kind]
		var fine := FINE * (4 if covers.any(func(l: Lid) -> bool: return l.round_ and Rect2(l.at - l.size * 0.5, l.size).has_point(Vector2(c.at.x, c.at.z))) else 1)
		var step := 1.0 / fine
		for i in fine:
			for j in fine:
				var x: float = c.at.x - 0.5 + i * step
				var z: float = c.at.z - 0.5 + j * step
				var p := [Vector2(x, z), Vector2(x + step, z), Vector2(x + step, z + step), Vector2(x, z + step)].map(func(q: Vector2) -> Vector3:
					return Vector3(q.x, c.at.y + tall + up.call(q), q.y))
				var face: Vector3 = ((p[2] as Vector3) - p[0]).cross((p[1] as Vector3) - p[3])
				if face.y < 0.0:
					face = -face
				var side := _side(face)
				var middle: Vector3 = (p[0] + p[2]) * 0.5
				out[side] += face
				on[side] += middle * step * step
				much[side] += step * step
				if kind[0] == "":
					continue
				var m := kits[side]
				m.stuff = kind[0]
				# The boards run along the ridge, one under another.
				var lies: int = j if side in [0, 2] else i
				var whole: int = roundi((z if side in [0, 2] else x) / step)
				var tones: Array = kind[1]
				var tone := Color(tones[posmod(whole, tones.size())])
				if c.kind == "canvas":
					tone = Color(tones[posmod(roundi(x / 0.5 - 0.25), 2)])
				elif c.kind == "shell":
					tone = Color(tones[posmod(floori(up.call(Vector2(x + step * 0.5, z + step * 0.5)) * 2.2 + atan2(z + step * 0.5 - covers[0].at.y, x + step * 0.5 - covers[0].at.x) / TAU), 2)])
				if c.get("tint") != null:
					tone = _in(c.tint, tone)
				var k := 1.0 - 0.035 * float((lies + i * 3 + j) % 2) if c.kind != "canvas" else 1.0
				m.quad(p[0], p[1], p[2], p[3], Color(tone.r * k, tone.g * k, tone.b * k), middle + face.normalized())
		_gable_ends(kits, c, by, up, tall, on, out, much)
	for each: Lid in covers:
		if each.sags > 0.0:
			_pole(kits, each, cells[0].at.y + tall)
		elif not each.round_:
			_timbers(kits, each, by, up, tall)
	var parts := []
	for i in 5:
		if kits[i].points.is_empty():
			continue
		kits[i].stuff = ""
		var away := Vector3.UP if i == FLAT else out[i].normalized()
		parts.append({"mesh": _stays(kits[i]), "out": away, "on": on[i] / maxf(much[i], 0.001)})
	_beyond(parts, cells, covers, tall, seed_value)
	return parts


## The eye is mostly outside, where a wall and a slope have been left out for it. What is overhead goes on over it there, as
## if the room were that much larger, or the picture would show a roof with an edge and nothing after it. These parts have a
## `past`: [[a way out, how far along it the eye has to be, whether it has to be further than that]].
static func _beyond(parts: Array, cells: Array, covers: Array, tall: float, seed_value: int) -> void:
	var low := cells.filter(func(c: Dictionary) -> bool: return c.kind == "floor")
	if not low.is_empty():
		var r := Rect2(low[0].at.x - 0.5, low[0].at.z - 0.5, 1, 1)
		for c: Dictionary in low:
			r = r.merge(Rect2(c.at.x - 0.5, c.at.z - 0.5, 1, 1))
		var y: float = low[0].at.y + tall
		var under := {}  # Only for whoever stands under such boards, where part of the house has a roof instead.
		for c: Dictionary in low:
			under[Vector2i(floori(c.at.x), floori(c.at.z))] = true
		for side in 4:
			var m := MeshKit.new(seed_value)
			m.glow = EVEN
			m.stuff = "wood"
			var way := Vector2(Rims.SIDES[side])
			var from := (r.end if way.x + way.y > 0.0 else r.position).dot(way.abs())
			var sign_ := way.x + way.y
			for k in 26:  # Boards as over the room, and beams under them.
				var z := r.position.y - FURTHER + (r.size.y + FURTHER * 2.0) * (k + 0.5) / 26.0 if way.y == 0.0 else from + sign_ * FURTHER * (k + 0.5) / 26.0
				var wide := FURTHER / 26.0 if way.y != 0.0 else (r.size.y + FURTHER * 2.0) / 26.0
				var x0 := r.position.x - FURTHER if way.y != 0.0 else minf(from, from + sign_ * FURTHER)
				var x1 := r.end.x + FURTHER if way.y != 0.0 else maxf(from, from + sign_ * FURTHER)
				m.box(Vector3((x0 + x1) * 0.5, y - 0.02, z), Vector3(x1 - x0, 0.05, wide * 0.95), Color(LINING.floor[1][k % 3]), Vector3.ZERO, 0.0)
			var n := ceili(FURTHER if way.x != 0.0 else r.size.x + FURTHER * 2.0)
			for k in n:
				var x := from + sign_ * (k + 0.5) if way.x != 0.0 else r.position.x - FURTHER + k + 0.5
				var z0 := r.position.y - FURTHER if way.x != 0.0 else minf(from, from + sign_ * FURTHER)
				var z1 := r.end.y + FURTHER if way.x != 0.0 else maxf(from, from + sign_ * FURTHER)
				m.box(Vector3(x, y - 0.11, (z0 + z1) * 0.5), Vector3(0.11, 0.13, z1 - z0), RAFTER, Vector3.ZERO, 0.0)
			m.stuff = ""
			parts.append({"mesh": _stays(m), "out": Vector3.UP, "on": Vector3(0, y, 0), "past": [[Vector3(way.x, 0, way.y), from * sign_, true]], "under": under})
	for c: Lid in covers:
		var kind := ""
		var base := 0.0
		for cell: Dictionary in cells:
			if Rect2(c.at - c.size * 0.5, c.size).has_point(Vector2(cell.at.x, cell.at.z)):
				kind = cell.kind
				base = cell.at.y + tall
				break
		if kind in ["", "floor", "glass"]:
			continue
		if c.round_:  # What is seen past a turret's lining, from outside: its far walls, as if they went on up.
			for side: Vector2i in Rims.SIDES:
				var way := Vector3(side.x, 0, side.y)
				var across := Vector3(way.z, 0, -way.x)
				var at := Vector3(c.at.x, base, c.at.y) + way * (absf(c.size.dot(Vector2(side))) * 0.5 + 0.004)
				var wide := absf(c.size.dot(Vector2(side.y, side.x))) * 0.5 + 0.004
				var m := MeshKit.new(seed_value)
				m.glow = EVEN
				m.stuff = cells[0].wall[0]
				for k in 8:
					var y0 := k * 0.5
					m.quad(at - across * wide + Vector3(0, y0, 0), at + across * wide + Vector3(0, y0, 0), at + across * wide + Vector3(0, y0 + 0.5, 0), at - across * wide + Vector3(0, y0 + 0.5, 0), Color(cells[0].wall[1]).darkened(0.10 + 0.02 * (k % 2)), at + way)
				m.stuff = ""
				parts.append({"mesh": _stays(m), "out": way, "on": at, "over": Rect2(c.at - c.size * 0.5, c.size)})
			continue
		var along := Vector3(1, 0, 0) if c.along else Vector3(0, 0, 1)
		var over := Vector3(0, 0, 1) if c.along else Vector3(1, 0, 0)
		var long := (c.size.x if c.along else c.size.y) * 0.5
		var deep := (c.size.y if c.along else c.size.x) * 0.5
		var middle := Vector3(c.at.x, base, c.at.y)
		var top := (c.high - UNDER)
		var wall: Array = cells[0].wall
		var here := Rect2(c.at - c.size * 0.5, c.size)  # Only for whoever stands under this one, where there are several.
		for s: float in [-1.0, 1.0]:
			var edge := (middle * over * s).dot(Vector3.ONE) + deep
			# The slope on the eye's side, drawn out until it is over the eye.
			var m := MeshKit.new(seed_value)
			_sheet(m, middle, along * (long + FURTHER), over * s * (deep + FURTHER), top, OVER_EYE, kind, c.sags, c.tint)
			var out := (Vector3.UP * (deep + FURTHER) + over * s * (top - OVER_EYE)).normalized()
			parts.append({"mesh": _stays(m), "out": out, "on": middle + Vector3(0, top, 0), "past": [[over * s, edge, true]], "over": here})
			for e: float in [-1.0, 1.0]:
				var end := (middle * along * e).dot(Vector3.ONE) + long
				# Past the end of the ridge the slopes that are seen from below go on.
				var on_ := MeshKit.new(seed_value)
				_sheet(on_, middle + along * e * (long + FURTHER * 0.5), along * FURTHER * 0.5, over * s * deep, top, maxf(0.0, c.high * (1.0 - deep / c.half) - UNDER), kind, c.sags, c.tint)
				var slope := (Vector3.UP * deep + over * s * top).normalized()
				parts.append({"mesh": _stays(on_), "out": slope, "on": middle + Vector3(0, top, 0), "past": [[along * e, end, true]], "over": here})
				# And the end wall goes up to the slope that was drawn out.
				var fill := MeshKit.new(seed_value)
				fill.glow = EVEN
				fill.stuff = wall[0]
				var foot := middle + along * e * (long - 0.004)
				for k in 8:
					var z0 := (deep + 1.0) * k / 8.0
					var z1 := (deep + 1.0) * (k + 1) / 8.0
					var low0 := maxf(0.0, c.high * (1.0 - z0 / c.half) - UNDER - 0.02)
					var low1 := maxf(0.0, c.high * (1.0 - z1 / c.half) - UNDER - 0.02)
					var up0 := lerpf(top, OVER_EYE, z0 / (deep + FURTHER)) + 0.02
					var up1 := lerpf(top, OVER_EYE, z1 / (deep + FURTHER)) + 0.02
					fill.quad(foot + over * s * z0 + Vector3(0, low0, 0), foot + over * s * z1 + Vector3(0, low1, 0), foot + over * s * z1 + Vector3(0, up1, 0), foot + over * s * z0 + Vector3(0, up0, 0), Color(wall[1]).darkened(0.025 * (k % 2)), foot + along * e)
				fill.stuff = ""
				parts.append({"mesh": _stays(fill), "out": Vector3.ZERO, "on": middle, "past": [[over * s, edge, true], [along * e, end, false]], "over": here})


## The floor and the side walls go on past a near wall that has been left out as well, so that no lawn shows in front of the
## room: from inside a house nobody sees the ground outside. `cells` as for make(), with `glass` where the wall is of that. Such a
## part has a `with`: the side of a wall that the person has to be on. It is drawn by near_to().
static func around(cells: Array, tall: float, floor_tones: Array, seed_value := 1) -> Array:
	var parts := []
	var by := {}
	for c: Dictionary in cells:
		by[c.tile] = c
	var has := func(t: Vector2i) -> bool: return by.has(t) and by[t].kind != ""
	for side in 4:
		var way: Vector2i = Rims.SIDES[side]
		var along := Vector2i(absi(way.y), absi(way.x))
		for t: Vector2i in by:
			if not has.call(t) or has.call(t + way) or has.call(t - along) and not has.call(t - along + way):
				continue
			var run: Array[Vector2i] = [t]  # As far as the wall goes in one line.
			while has.call(run[-1] + along) and not has.call(run[-1] + along + way):
				run.append(run[-1] + along)
			var out := Vector3(way.x, 0, way.y)
			var on := Vector3(along.x, 0, along.y)
			var line: float = out.dot(by[t].at) + 0.5
			var m := MeshKit.new(seed_value)
			m.glow = -1.75
			m.stuff = "wood"
			var reach := ceili(FURTHER)
			for i in range(-reach, run.size() + reach):
				var beside := i < 0 or i >= run.size()
				if beside and has.call(run[0 if i < 0 else -1] + along * signi(i)) and has.call(run[0 if i < 0 else -1] + along * signi(i) + way):
					continue  # The house itself goes on there, nearer to the eye.
				for k in range(1, reach + 1):
					if has.call(t + along * i + way * k):
						break
					var at: Vector3 = by[t].at + on * i + out * k
					var tile: Vector2i = t + along * i + way * k
					m.quad(at + Vector3(-0.5, 0, -0.5), at + Vector3(0.5, 0, -0.5), at + Vector3(0.5, 0, 0.5), at + Vector3(-0.5, 0, 0.5), Color(floor_tones[0]).darkened(0.5), at + Vector3.UP)
					for j in 4:
						var z := at + Vector3(0, 0.018, -0.375 + j * 0.25)
						m.quad(z + Vector3(-0.4975, 0, -0.119), z + Vector3(0.4975, 0, -0.119), z + Vector3(0.4975, 0, 0.119), z + Vector3(-0.4975, 0, 0.119), Color(floor_tones[posmod(j + tile.y * 3 + tile.x, floor_tones.size())]), z + Vector3.UP)
			m.stuff = ""
			parts.append({"mesh": _stays(m), "out": Vector3.ZERO, "on": by[t].at, "past": [[out, line, true]], "with": [[out, line]]})
			for e: int in [-1, 1]:
				var last: Dictionary = by[run[0 if e < 0 else -1]]
				if by.has(last.tile + along * e) or last.get("glass", false):
					continue
				var edge: float = (on * e).dot(last.at) + 0.5
				var w := MeshKit.new(seed_value)
				w.glow = EVEN
				w.stuff = last.wall[0]
				for k in reach * 2:
					var a: Vector3 = last.at + on * e * 0.5 + out * (0.5 + k * 0.5)
					var b := a + out * 0.5
					w.quad(a, b, b + Vector3(0, tall, 0), a + Vector3(0, tall, 0), Color(last.wall[1]).darkened(0.025 * (k % 2)), a + on * e)
				w.stuff = ""
				for band: Array in last.get("bands", []):  # Its skirting, and what else runs along it.
					var c: Vector3 = last.at + on * e * 0.49 + out * 0.5
					w.quad(c + Vector3(0, band[0], 0), c + out * reach + Vector3(0, band[0], 0), c + out * reach + Vector3(0, band[1], 0), c + Vector3(0, band[1], 0), band[2], c + on * e)
				parts.append({"mesh": _stays(w), "out": Vector3.ZERO, "on": last.at, "past": [[out, line, true], [on * e, edge, false]], "with": [[out, line]]})
	return parts


## Draws what goes on past a near wall much nearer to the eye and as much smaller. It looks the same, and is before whatever
## stands outside.
static func near_to(part: Dictionary, eye: Vector3, base := Vector3.ZERO) -> void:
	if part.has("with"):
		part.node.scale = Vector3.ONE * NEARER
		part.node.position = eye.lerp(base, NEARER)


## A mesh of what is drawn past a wall. It stays when all else out there sinks away: see g_cut_a in look/shaders/paint.gdshader.
static func _stays(m: MeshKit) -> ArrayMesh:
	m.stuff = ""
	for i in m.extras.size():
		m.extras[i].x = -1.0
	return m.mesh()


## A slope of the roof's own stuff with its rafters, from the ridge at `top` over `middle` out to `to` metres over the walls.
static func _in(tint: Color, tone: Color) -> Color:
	return tint.lerp(tone, 0.25).lightened(0.16)


static func _sheet(m: MeshKit, middle: Vector3, half_long: Vector3, out: Vector3, top: float, to: float, kind: String, sags: float, tint: Variant = null) -> void:
	m.glow = EVEN
	var tones: Array = LINING[kind][1]
	var rows := maxi(4, roundi(out.length() * FINE))
	var cols := maxi(2, roundi(half_long.length() * 4.0)) if kind != "canvas" else roundi(half_long.length() * 4.0)
	var at := func(u: float, v: float) -> Vector3:
		return middle + half_long * (u * 2.0 - 1.0) + out * v + Vector3(0, lerpf(top, to, v) - sags * sin(v * PI), 0)
	m.stuff = LINING[kind][0]
	for i in cols:
		for j in rows:
			var u0 := float(i) / cols
			var v0 := float(j) / rows
			var u1 := float(i + 1) / cols
			var v1 := float(j + 1) / rows
			var k := 1.0 - 0.035 * float((j + i * 3) % 2) if kind != "canvas" else 1.0
			var tone := Color(tones[j % tones.size()] if kind != "canvas" else tones[i % 2])
			if tint != null:
				tone = _in(tint, tone)
			m.quad(at.call(u0, v0), at.call(u1, v0), at.call(u1, v1), at.call(u0, v1), Color(tone.r * k, tone.g * k, tone.b * k), at.call((u0 + u1) * 0.5, (v0 + v1) * 0.5) + Vector3.UP)
	m.stuff = "wood"
	if kind != "canvas":
		var long := half_long.normalized()
		var n := roundi(half_long.length() * 2.0)
		for i in n:
			var a: Vector3 = at.call((i + 0.5) / n, 0.0)
			var b: Vector3 = at.call((i + 0.5) / n, 1.0)
			HomeKit.plank(m, a - Vector3(0, 0.065, 0), b - Vector3(0, 0.065, 0), 0.12, 0.13, RAFTER)
		if kind in ["tile", "thatch", "copper"]:
			for j in range(1, rows, 2):
				HomeKit.plank(m, at.call(0.0, (j + 0.5) / rows) - Vector3(0, 0.025, 0), at.call(1.0, (j + 0.5) / rows) - Vector3(0, 0.025, 0), 0.05, 0.05, RAFTER.lightened(0.12))
	m.stuff = ""


## Whether the eye sees it from below, with the person at `who`, all in the same space.
static func shows(part: Dictionary, eye: Vector3, who: Vector3) -> bool:
	if part.has("over") and not part.over.has_point(Vector2(who.x, who.z)):
		return false
	if part.has("under") and not part.under.has(Vector2i(floori(who.x), floori(who.z))):
		return false
	for with: Array in part.get("with", []):
		if with[0].dot(who) > with[1]:
			return false
	for past: Array in part.get("past", []):
		if (past[0].dot(eye) > past[1]) != past[2]:
			return false
	return part.out == Vector3.ZERO or part.out.dot(eye - part.on) < 0.0


## Which side a slope goes down to, as in Rims.SIDES.
static func _side(face: Vector3) -> int:
	if absf(face.x) > absf(face.z):
		return 1 if face.x > 0.0 else 3
	return 2 if face.z > 0.0 else 0


## The wall goes on up to the roof where that is higher: under the end of a ridge, and beside a room that stands taller.
static func _gable_ends(kits: Array[MeshKit], c: Dictionary, by: Dictionary, up: Callable, tall: float, on: Array[Vector3], out: Array[Vector3], much: Array[float]) -> void:
	for side in 4:
		var next: Dictionary = by.get(c.tile + Rims.SIDES[side], {})
		if not next.is_empty() and next.kind not in ["", "floor"]:
			continue
		var way := Vector3(Rims.SIDES[side].x, 0, Rims.SIDES[side].y)
		var across := Vector3(way.z, 0, -way.x)
		var m := kits[side]
		for i in FINE:
			var a: Vector3 = c.at + way * 0.498 + across * (i / float(FINE) - 0.5)
			var b: Vector3 = a + across / FINE
			var ha: float = up.call(Vector2(a.x, a.z))
			var hb: float = up.call(Vector2(b.x, b.z))
			if maxf(ha, hb) < 0.02:
				continue
			m.stuff = c.wall[0]
			var tone := Color(c.wall[1]).darkened(0.025 * (i % 2))
			var foot := Vector3(0, tall, 0)
			var mid := (a + b) * 0.5 + foot
			m.quad(a + foot, b + foot, b + foot + Vector3(0, hb, 0), a + foot + Vector3(0, ha, 0), tone, mid + way)
			var area := (ha + hb) * 0.5 / FINE
			out[side] += way * area
			on[side] += mid * area
			much[side] += area


## Boards on beams, as they lie over a room.
static func _boards(m: MeshKit, c: Dictionary, tall: float, by: Dictionary) -> void:
	var tones: Array = LINING.floor[1]
	m.stuff = "wood"
	var top: Vector3 = c.at + Vector3(0, tall, 0)
	if c.get("stairs", false):  # Where they go up: the edge of the floor all round, and the room above beyond it.
		for side in 4:
			var turn := Vector3(0, -side * PI * 0.5, 0)
			m.box(top + Basis.from_euler(turn) * Vector3(0, -0.02, -0.47), Vector3(1.0, 0.22, 0.06), Color("8a6a50"), turn, 0.0)
		m.quad(top + Vector3(-0.5, 0.5, -0.5), top + Vector3(0.5, 0.5, -0.5), top + Vector3(0.5, 0.5, 0.5), top + Vector3(-0.5, 0.5, 0.5), Color("6b543c"), top + Vector3(0, 1, 0))
		return
	for i in 5:
		var z := -0.4 + i * 0.2
		m.box(top + Vector3(0, -0.02, z), Vector3(1.0, 0.05, 0.19), m.vary(Color(tones[posmod(i + c.tile.y, 3)]), 0.03), Vector3.ZERO, 0.0)
	m.box(top + Vector3(0, -0.11, 0), Vector3(0.11, 0.13, 1.0), RAFTER, Vector3.ZERO, 0.0)
	for side: int in [0, 2]:  # Along the walls the beams lie on a plate.
		if not by.has(c.tile + Rims.SIDES[side]):
			m.box(top + Vector3(0, -0.10, -0.46 if side == 0 else 0.46), Vector3(1.0, 0.13, 0.08), RAFTER.darkened(0.1), Vector3.ZERO, 0.0)


## Rafters from the walls to the ridge, laths across them, and the beam that they lean on.
static func _timbers(kits: Array[MeshKit], c: Lid, by: Dictionary, up: Callable, tall: float) -> void:
	var long := c.size.x if c.along else c.size.y
	var deep := c.size.y if c.along else c.size.x
	var kind := ""
	var floor_ := 0.0
	for cell: Dictionary in by.values():
		if Rect2(c.at - c.size * 0.5, c.size).has_point(Vector2(cell.at.x, cell.at.z)):
			kind = cell.kind
			floor_ = cell.at.y
			break
	var wood := WHITE if kind == "glass" else RAFTER
	var at := func(x: float, z: float) -> Vector2: return c.at + (Vector2(x, z) if c.along else Vector2(z, x))
	var is_mine := func(p: Vector2) -> bool: return up.call(p) <= c.over(p) + 0.03 and c.over(p) >= 0.0
	var n := int(long)
	for s: float in [-1.0, 1.0]:
		var side := (0 if s < 0.0 else 2) if c.along else (3 if s < 0.0 else 1)
		var m := kits[side]
		m.stuff = "wood"
		for i in n + 1:
			var x := clampf(-long * 0.5 + i, -long * 0.5 + 0.07, long * 0.5 - 0.07)
			var from := -1.0
			var to := -1.0
			for k in 11:
				var z := deep * 0.5 * (1.0 - k / 10.0)
				if is_mine.call(at.call(x, s * z)):
					from = z if from < 0.0 else from
					to = z
			if from >= 0.0 and from - to > 0.1:
				_beam(m, at.call(x, s * from), at.call(x, s * to), c, floor_ + tall, 0.12, 0.13, wood)
		if kind not in ["tile", "thatch", "glass", "copper"]:
			continue
		var laths := maxi(2, roundi(Vector2(deep * 0.5, c.high).length() / (0.42 if kind != "glass" else 0.7)))
		for k in laths:
			var z := s * deep * 0.5 * (k + 0.5) / laths
			for i in n:
				if is_mine.call(at.call(-long * 0.5 + i + 0.5, z)):
					_beam(m, at.call(-long * 0.5 + i, z), at.call(-long * 0.5 + i + 1.0, z), c, floor_ + tall, 0.05, 0.05, wood.lightened(0.12))
	for i in n:  # The ridge goes with the slope that is mostly behind it.
		if is_mine.call(at.call(-long * 0.5 + i + 0.5, 0.0)):
			for s: float in [-1.0, 1.0]:
				var m := kits[(0 if s < 0.0 else 2) if c.along else (3 if s < 0.0 else 1)]
				m.stuff = "wood"
				_beam(m, at.call(-long * 0.5 + i, s * 0.04), at.call(-long * 0.5 + i + 1.0, s * 0.04), c, floor_ + tall, 0.08, 0.20, wood.darkened(0.08))


static func _beam(m: MeshKit, from: Vector2, to: Vector2, c: Lid, base: float, wide: float, thick: float, color: Color) -> void:
	var drop := thick * 0.5
	HomeKit.plank(m, Vector3(from.x, base + c.over(from) - drop, from.y), Vector3(to.x, base + c.over(to) - drop, to.y), wide, thick, color)


## What a canvas hangs over.
static func _pole(kits: Array[MeshKit], c: Lid, base: float) -> void:
	for m: MeshKit in [kits[0], kits[2]]:
		m.stuff = "wood"
		m.stick(Vector3(c.at.x - c.size.x * 0.5, base + c.high - 0.16, c.at.y), Vector3(c.at.x + c.size.x * 0.5, base + c.high - 0.16, c.at.y), 0.055, Color("a98a66"), 7)
