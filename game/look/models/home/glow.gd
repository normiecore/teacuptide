extends RefCounted
## Things that glow and things that hang, most of them made of something the player made: a lamp on their own pot, a picture
## in sea glass, their own painting in a wide frame, and dried fruit on a rope. See FurnitureModels for what the constants
## here mean, and core/layered.gd for things made of other things.

const Craft := preload("res://look/models/home/craft.gd")
const Show := preload("res://look/models/home/show.gd")

const BACK := -0.41  ## Where a wall has its face. See walls.gd.
const HEIGHT := {"pot_lamp": 0.70, "pot_lamp_off": 0.70, "coloured_window": 1.86, "coloured_window_day": 1.86, "coloured_window_night": 1.86, "framed_painting": 0.92, "hung_framed_painting": 1.92, "fruit_garland": 1.72}
const UNDER := {"pot_lamp": [0.26, 0.26, 0.85], "coloured_window": [], "framed_painting": [0.42, 0.26, 0.6], "hung_framed_painting": [], "fruit_garland": []}
const TOUCH := {"pot_lamp": [Vector3(0, 0.22, 0), Vector3(0, 0.50, 0)], "coloured_window": [Vector3(0, 1.45, BACK), Vector3(0, 1.20, BACK)], "framed_painting": [Vector3(0, 0.48, 0.06)], "hung_framed_painting": [Vector3(0, 1.40, BACK)],
	"fruit_garland": [Vector3(0, 1.36, BACK), Vector3(-0.28, 1.45, BACK), Vector3(0.28, 1.45, BACK)]}
const LAMPS := {"pot_lamp": [Vector3(0, 0.50, 0.08), 0.75]}
const MATTER := {"pot_lamp": "stone", "coloured_window": "wood", "framed_painting": "wood", "hung_framed_painting": "wood", "fruit_garland": "cloth"}

const DESIGNS := ["wave", "shell", "crab", "flower"]  ## The pictures a window can have, in the order a touch brings them.
const SOME_FRUIT := ["starfruit", "mango", "lychee"]  ## On the garland in its picture.
const FOOT_TALL := 0.36  ## A pot is made smaller to be the foot of a lamp, never larger.
const FOOT_WIDE := 0.50
const FOOT_MOST := 930  ## Triangles.
const COPPER := Color("8a5138")
const PAPER := Color("f6e3b6")
const BARK := Color("9a7350")

static var dark := false  ## Whether it is evening, when a window has nothing behind it. Set by play/home/glow.gd.


# --- What is one of a kind ----------------------------------------------------------------------------------------


static func own_look(thing: Dictionary) -> String:
	match Hanging.of(thing.id):
		"pot_lamp", "framed_painting": return Layered.own_look(thing)
		"coloured_window": return design_of(thing) if thing.get("look") is Dictionary and thing.look.has("design") else ""
		"fruit_garland": return ",".join(Dried.on(thing))
	return ""


static func own_mesh(id: String, own: String) -> ArrayMesh:
	if id.begins_with("coloured_window"):
		return _pane(own, id.trim_prefix("coloured_window"))
	if id == "fruit_garland":
		var m := MeshKit.new(4)
		_garland(m, own.split(",", false))
		return m.mesh()
	var from: Variant = JSON.parse_string(own)
	var parts: Array = from.get("parts", []) if from is Dictionary else []
	var part: Dictionary = parts[0] if not parts.is_empty() and parts[0] is Dictionary else {}
	if id.begins_with("pot_lamp"):
		return _lamp(part, id == "pot_lamp")
	return _framed(str(part.look.get("painting", "")) if part.get("look") is Dictionary else "", id.begins_with("hung"))


static func drawn(thing: Dictionary, sim: Sim) -> String:
	if thing.id == "coloured_window":
		return "coloured_window_night" if dark else "coloured_window_day"
	return ObjectModels.shown_as(thing.id, sim.is_on(thing))


static func design_of(thing: Dictionary) -> String:
	var design := str(HomeSet.own(thing, "design", DESIGNS[0]))
	return design if design in DESIGNS else DESIGNS[0]


# --- The lamp -----------------------------------------------------------------------------------------------------


static func _pot_lamp(m: MeshKit) -> void:
	_shade(m, 0.30, 0.08, true)
	_usual_foot(m)


static func _pot_lamp_off(m: MeshKit) -> void:
	_shade(m, 0.30, 0.08, false)
	_usual_foot(m)


## Until there is a real one: a round pot in two glazes.
static func _usual_foot(m: MeshKit) -> void:
	m.part(1, "set")
	m.stuff = "thrown"
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.10], [0.015, 0.115], [0.05, 0.150], [0.10, 0.176], [0.15, 0.180], [0.19, 0.160], [0.23, 0.122], [0.265, 0.092], [0.285, 0.088], [0.300, 0.098], [0.305, 0.088], [0.290, 0.0]],
		func(_u: float, v: float, p: Vector3) -> Color: return Color("f3ead6") if p.y > 0.205 else Color("2f7f8c") if p.y > 0.03 else Color("c9714f"), 24)
	m.stuff = ""


static func _lamp(part: Dictionary, lit: bool) -> ArrayMesh:
	var foot := foot_of(part)
	var box := foot.get_aabb()
	var m := MeshKit.new(4)
	_shade(m, box.end.y, clampf(float(foot.get_meta("mouth", 0.08)), 0.03, 0.15), lit)
	return ClothesModels.joined([m.mesh(), foot])


## The player's own pot as it stands in the garden, empty, not too large to carry a shade, and with fewer triangles.
static func foot_of(part: Dictionary) -> ArrayMesh:
	var id: String = part.get("id", "")
	if id not in Craft.GLAZED and id not in ["clay_pot", "clay_vase"]:
		id = "clay_vase"
	var look: Dictionary = part.look.duplicate() if part.get("look") is Dictionary and part.look.has("rings") else Craft.usual(id)
	for inside: String in ["flower", "stems", "full", "tea"]:
		look.erase(inside)
	var mesh := _rounder(id, look, 16)
	for sides: int in [14, 12, 10]:
		if mesh.surface_get_array_index_len(0) / 3 > FOOT_MOST:
			mesh = _rounder(id, look, sides)
	var box := mesh.get_aabb()
	var k := minf(1.0, minf(FOOT_TALL / box.size.y, FOOT_WIDE / maxf(box.size.x, box.size.z)))
	var out := Craft._moved(_fewer(mesh, FOOT_MOST), Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO))
	var line := Pottery.outline(Pottery.tidy(look).rings, 24)
	out.set_meta("mouth", 0.055 if id in ["clay_teapot", "clay_jar"] else line[-1].x * PotteryModels.grows_of(id) * k - 0.014)
	return out


## A pot off the wheel with so many sides. Thinning one out afterwards would smear what is painted on it.
static func _rounder(id: String, look: Dictionary, sides: int) -> ArrayMesh:
	var tidy := Pottery.tidy(look)
	var makes := Pottery.made_as(id)
	var grows := PotteryModels.grows_of(id)
	var shell := PotteryModels.clay(tidy, {"grows": grows, "sides": sides, "lip": ClayParts.LIP if makes == "jug" else 0.0, "lidded": makes in ["jar", "teapot"]})
	var more := ClayParts.on(makes, tidy, grows, Pottery.FLAT)
	shell = _without_inside(shell)
	return shell if more == null else ClothesModels.joined([shell, _fewer(more, 330)])


## The stopper hides what is inside, so it isn't drawn.
static func _without_inside(shell: ArrayMesh) -> ArrayMesh:
	var arrays := shell.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var low := shell.get_aabb().end.y - 0.05
	var inside := func(k: int) -> bool: return at[k].y < low and (normals[k].x * at[k].x + normals[k].z * at[k].z < -0.001 or normals[k].y > 0.9)
	var tris: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var left := PackedInt32Array()
	for i in range(0, tris.size(), 3):
		if not (inside.call(tris[i]) and inside.call(tris[i + 1]) and inside.call(tris[i + 2])):
			left.append_array([tris[i], tris[i + 1], tris[i + 2]])
	arrays[Mesh.ARRAY_INDEX] = left
	return Better.build(arrays, {})


## The last resort, for one with a great deal drawn on it.
static func _fewer(mesh: ArrayMesh, most: float) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_INDEX].size() / 3 <= most:
		return mesh
	var simpler: Dictionary = Better.thinned(mesh).get_meta("simpler", {})
	var best := -1.0
	for off: float in simpler:
		if simpler[off].size() / 3 <= most and (best < 0.0 or off < best):
			best = off
	if best < 0.0:
		return mesh
	arrays[Mesh.ARRAY_INDEX] = simpler[best]
	return Better.build(arrays, {})


## All that stands on the foot: a stopper of cork, a stem, a candle and a shade of ribbed paper round it.
static func _shade(m: MeshKit, top: float, mouth: float, lit: bool) -> void:
	m.part(2, "set")
	m.stuff = "bark"
	HomeKit.turned(m, Vector3(0, top, 0), [[-0.020, 0.0], [-0.020, mouth * 0.93], [0.012, mouth], [0.020, mouth * 0.90], [0.022, 0.0]], BARK, 12)
	m.stuff = "brass"
	m.tube([Vector3(0, top, 0), Vector3(0, top + 0.075, 0)], [0.012, 0.010], HomeKit.BRASS, 7, 1)
	HomeKit.turned(m, Vector3(0, top + 0.068, 0), [[0.0, 0.0], [0.0, 0.035], [0.010, 0.050], [0.012, 0.0]], HomeKit.BRASS, 9)
	m.stuff = "smooth"
	m.glow = 0.4 if lit else 0.0
	m.tube([Vector3(0, top + 0.075, 0), Vector3(0, top + 0.165, 0)], [0.026, 0.025], Color("f2d58c"), 9, 1)
	m.ball(Vector3(0, top + 0.165, 0), Vector3(0.025, 0.007, 0.025), Color("e8c474"), 9, 3)
	if lit:
		HomeKit.flame(m, Vector3(0, top + 0.168, 0), 0.075)
	m.part(3, "drape")
	var low := top + 0.040
	var tall := 0.275
	var wide := func(v: float) -> float: return lerpf(0.235, 0.115, pow(v, 0.85))
	m.stuff = "smooth"
	for side: float in [1.0, -1.0]:  # Outside, and what is seen of the inside from above.
		m.glow = (0.45 if side > 0.0 else 0.8) if lit else 0.0
		m.surf(24, 5 if side > 0.0 else 1, func(u: float, v: float) -> Vector3:
			var r: float = wide.call(v) + (0.0075 * cos(u * TAU * 12.0) if side > 0.0 else -0.017)
			return Vector3(cos(u * TAU) * r, low + v * tall, sin(u * TAU) * r), func(u: float, v: float, _p: Vector3) -> Color:
				var c := (Color("fde3a8") if lit else PAPER).lerp(Color("f3b878") if lit else Color("e6cd9c"), absf(v - 0.45) * (1.2 if lit else 0.6))
				return c.darkened(0.13) if roundi(u * 24.0) % 2 else c, true, side > 0.0)
	m.glow = 0.0
	m.stuff = "wicker"
	for ring: Array in [[0.0, 0.0105], [1.0, 0.0095]]:
		var r: float = wide.call(ring[0])
		m.tube(range(19).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 18.0) * r, low + ring[0] * tall, sin(i * TAU / 18.0) * r)), range(19).map(func(_i: int) -> float: return ring[1]), Color("a56f3c"), 4, 18)
	for i in 3:  # What holds it: from the candle's dish out to the paper.
		var a := i * TAU / 3.0 + 0.5
		m.stick(Vector3(0, top + 0.074, 0), Vector3(cos(a) * wide.call(0.12), low + 0.12 * tall, sin(a) * wide.call(0.12)), 0.005, HomeKit.BRASS, 4)
	m.stuff = ""


# --- The window ---------------------------------------------------------------------------------------------------


const MIDDLE := Vector3(0, 1.44, BACK + 0.030)
const HALF := Vector2(0.30, 0.35)
const LEAD := 0.0055  ## Half as wide as a strip of copper.


static func _coloured_window(m: MeshKit) -> void: _window(m, DESIGNS[0], "")
static func _coloured_window_day(m: MeshKit) -> void: _window(m, DESIGNS[0], "_day")
static func _coloured_window_night(m: MeshKit) -> void: _window(m, DESIGNS[0], "_night")


static func _pane(design: String, when: String) -> ArrayMesh:
	var m := MeshKit.new(4)
	_window(m, design if design in DESIGNS else DESIGNS[0], when)
	return m.mesh()


## The opening: square below and round above.
static func _opening(out := 0.0) -> PackedVector2Array:
	var line := PackedVector2Array([Vector2(-HALF.x - out, -HALF.y - out), Vector2(HALF.x + out, -HALF.y - out)])
	for i in 13:
		var a := i * PI / 12.0
		line.append(Vector2(cos(a) * (HALF.x + out), HALF.y - HALF.x + sin(a) * (HALF.x + out)))
	return line


static func _window(m: MeshKit, design: String, when: String) -> void:
	m.part(1, "hang")
	m.xf = Transform3D(Basis(), MIDDLE)
	m.stuff = "wood"
	var wood := HomeKit.WOOD.lightened(0.04)
	var ring := _opening(0.028)
	var path := [Vector3(ring[0].x, ring[0].y, 0)]
	for i in range(ring.size() - 1, -1, -1):
		path.append(Vector3(ring[i].x, ring[i].y, 0))
	m.tube(path, path.map(func(_p: Vector3) -> float: return 0.034), wood, 7, path.size() - 1)
	HomeKit.plank(m, Vector3(-HALF.x - 0.10, -HALF.y - 0.045, 0.012), Vector3(HALF.x + 0.10, -HALF.y - 0.045, 0.012), 0.080, 0.045, wood.lightened(0.08), Vector3.UP)
	m.part(2, "light")
	m.stuff = "brass"
	_sheet(m, _opening(0.004), 0.0, COPPER, COPPER, 0.0)
	m.stuff = "smooth"
	m.glow = -2.9 if when != "_night" else -2.25
	var panes := _panes(design)
	for i in panes.size():
		var c: Color = m.vary(panes[i][0], 0.05)
		if when == "_night":
			c = c.darkened(0.42).lerp(Color("24305a"), 0.25)
		for each: PackedVector2Array in Geometry2D.offset_polygon(panes[i][1], -LEAD, Geometry2D.JOIN_MITER):
			_sheet(m, each, 0.009, c.lightened(0.10), c.darkened(0.14), 0.007)
	m.xf = Transform3D.IDENTITY
	if when == "_day":
		m.part(3, "lay")
		m.glow = 0.0
		m.stuff = "smooth"
		for i in panes.size():
			var c: Color = Color(panes[i][0]).lerp(Color("fff6df"), 0.08)
			for each: PackedVector2Array in Geometry2D.offset_polygon(panes[i][1], -LEAD * 1.6, Geometry2D.JOIN_MITER):
				var on := PackedVector2Array()
				for p in each:  # Thrown forward and a little to one side, as the sun does.
					on.append(Vector2(p.x * 1.12 + (p.y + HALF.y) * 0.16 - 0.05, p.y * 1.02))
				_sheet(m, on, 0.0, c, c, 0.0, true)
	m.glow = 0.0
	m.stuff = ""


## A flat shape facing +z with a slanting edge, or lying on the floor in front of the wall. `lift` is how high it is, `edge`
## how far the slant goes in.
static func _sheet(m: MeshKit, shape: PackedVector2Array, lift: float, color: Color, rim: Color, edge: float, floor := false) -> void:
	var line := shape.duplicate()
	if not Geometry2D.is_polygon_clockwise(line):
		line.reverse()
	var n := line.size()
	var tris := Geometry2D.triangulate_polygon(line)
	if n < 3 or tris.is_empty():
		return
	var place := func(p: Vector2, z: float) -> Vector3: return Vector3(p.x, 0.026, 0.09 - p.y) if floor else Vector3(p.x, p.y, z)
	var up := Vector3.UP if floor else Vector3.BACK
	var inner := PackedVector2Array()
	var outs := []
	for i in n:
		var a := (line[i] - line[(i + n - 1) % n]).normalized()
		var b := (line[(i + 1) % n] - line[i]).normalized()
		var out := (Vector2(-a.y, a.x) + Vector2(-b.y, b.x)).normalized()
		outs.append(out)
		inner.append(line[i] - out * edge / maxf(0.5, absf(out.dot(Vector2(-a.y, a.x)))))
	var base := m.points.size()
	for i in n:
		m._point(place.call(inner[i], lift), (up + Vector3(outs[i].x, outs[i].y, 0) * (0.12 if edge > 0.0 else 0.0)), color, 0.0)
	for i in range(0, tris.size(), 3):
		var t := [tris[i], tris[i + 1], tris[i + 2]]
		if (line[t[1]] - line[t[0]]).cross(line[t[2]] - line[t[0]]) > 0.0:
			t.reverse()
		for k: int in t:
			m.indices.append(base + k)
	if edge > 0.0:
		var low := m.points.size()
		for i in n:
			m._point(place.call(inner[i], lift), up + Vector3(outs[i].x, outs[i].y, 0) * 0.9, rim.lightened(0.18), 0.0)
			m._point(place.call(line[i], 0.0), up * 0.5 + Vector3(outs[i].x, outs[i].y, 0), rim, 0.0)
		for i in n:
			var j := (i + 1) % n
			m.indices.append_array([low + i * 2, low + i * 2 + 1, low + j * 2 + 1, low + i * 2, low + j * 2 + 1, low + j * 2])
	m.by_hand(base, m.stuff)


## What a design is made of, as [colour, shape]: every piece cut to the opening, and to what lies over it.
static func _panes(design: String) -> Array:
	var all: Array = {"wave": _wave, "shell": _shell, "crab": _crab, "flower": _flower}[design].call()
	var out := []
	for i in all.size():
		var left: Array = Geometry2D.intersect_polygons(all[i][1], _opening())
		for j in range(i + 1, all.size()):
			var next := []
			for piece: PackedVector2Array in left:
				next.append_array(Geometry2D.clip_polygons(piece, all[j][1]))
			left = next
		for piece: PackedVector2Array in left:
			if not Geometry2D.offset_polygon(piece, -LEAD * 1.8).is_empty():  # Slivers are left to the copper.
				out.append([all[i][0], piece])
	return out


static func _round(middle: Vector2, size: Vector2, count := 16, turn := 0.0) -> PackedVector2Array:
	return PackedVector2Array(range(count).map(func(i: int) -> Vector2: return middle + (Vector2.from_angle(i * TAU / count) * size).rotated(turn)))


## The sky as slices round a point, so that nothing in it is ever a hole in one piece.
static func _slices(from: Vector2, count: int, colours: Array, turn := 0.0) -> Array:
	return range(count).map(func(i: int) -> Array:
		var a := turn + i * TAU / count
		var b := a + TAU / count
		return [Color(colours[i % colours.size()]), PackedVector2Array([from, from + Vector2.from_angle(a) * 1.4, from + Vector2.from_angle((a + b) * 0.5) * 1.6, from + Vector2.from_angle(b) * 1.4])])


## Everything below a rolling line, cut across here and there.
static func _band(high: float, roll: float, phase: float, colours: Array, cuts: Array) -> Array:
	var out := []
	var from := -0.40
	for i in cuts.size() + 1:
		var to: float = cuts[i] if i < cuts.size() else 0.40
		var line := PackedVector2Array([Vector2(to - 0.03, -0.45), Vector2(from - (0.03 if i else 0.0), -0.45)])
		for k in 7:
			var x := lerpf(from, to, k / 6.0)
			line.append(Vector2(x, high + roll * sin(x * 13.0 + phase)))
		out.append([Color(colours[i % colours.size()]), line])
		from = to
	return out


static func _wave() -> Array:
	var sun := Vector2(0.085, 0.115)
	var out := _slices(sun, 9, ["f7c65b", "8fd0de", "f3a07a", "bfe3e0", "f7c65b", "8fd0de", "f6d98a", "a7dbe4", "f3a07a"], 0.2)
	out.append([Color("ee5f3c"), _round(sun, Vector2(0.082, 0.082), 18)])
	out += _band(-0.045, 0.012, 0.0, ["57b7b4", "3f9fb0"], [0.09])
	var curl := PackedVector2Array()  # A wave about to fall over: up its back, round the lip and down its front.
	for p: Array in [[-0.40, -0.20], [-0.40, 0.02], [-0.30, 0.075], [-0.20, 0.105], [-0.10, 0.095], [-0.03, 0.045], [-0.005, -0.015], [-0.045, 0.012], [-0.095, 0.015], [-0.125, -0.02], [-0.115, -0.075], [-0.06, -0.125], [0.03, -0.15], [0.03, -0.24]]:
		curl.append(Vector2(p[0], p[1]))
	out.append([Color("1f7f95"), curl])
	out.append([Color("f6f1e2"), PackedVector2Array([Vector2(-0.31, 0.070), Vector2(-0.20, 0.105), Vector2(-0.10, 0.095), Vector2(-0.03, 0.045), Vector2(-0.005, -0.015), Vector2(-0.05, 0.025), Vector2(-0.11, 0.052), Vector2(-0.20, 0.058)])])
	out += _band(-0.165, 0.018, 1.3, ["1d6d93", "2b8aa6", "1b5f86"], [-0.10, 0.12])
	out += _band(-0.262, 0.012, 3.0, ["f0d08c", "e8b96a"], [0.02])
	return out


static func _shell() -> Array:
	var foot := Vector2(0, -0.155)
	var out := _slices(Vector2(0, 0.02), 8, ["3f9fb0", "7cc7cd", "2f86a3", "9ad6d3"], PI / 8.0)
	out += _band(-0.205, 0.014, 0.6, ["e8b96a", "f0d08c", "e2a95a"], [-0.09, 0.10])
	var ribs := 7
	for i in ribs:  # Each rib is wide and round at its end.
		var line := PackedVector2Array([foot])
		for k in 6:
			var a := PI * 0.5 + (0.5 - (i + k / 5.0) / ribs) * 2.55
			var far := (0.345 - 0.045 * absf(cos(a))) * (1.0 + 0.07 * sin(k / 5.0 * PI))
			line.append(foot + Vector2.from_angle(a) * far)
		out.append([Color(["e8604a", "f6a784", "f9d9b8", "ee7a5c", "f9d9b8", "f6a784", "e8604a"][i]), line])
	out.append([Color("f7c65b"), PackedVector2Array([foot + Vector2(-0.085, -0.052), foot + Vector2(0.085, -0.052), foot + Vector2(0.062, 0.018), foot + Vector2(0, 0.046), foot + Vector2(-0.062, 0.018)])])
	return out


static func _crab() -> Array:
	var out := _slices(Vector2(0, -0.03), 10, ["9ad6d3", "f6d98a", "7cc7cd", "bfe3e0", "8fd0de"], 0.31)
	out += _band(-0.175, 0.012, 0.4, ["f0d08c", "e8b96a", "f3dca4"], [-0.14, 0.13])
	var red := Color("e4573d")
	for s: float in [-1.0, 1.0]:
		for i in 3:  # Legs, with a knee.
			var from := Vector2(s * 0.10, -0.075 - i * 0.012)
			var knee := Vector2(s * (0.225 - i * 0.030), -0.055 - i * 0.055)
			var tip := Vector2(s * (0.262 - i * 0.045), -0.155 - i * 0.052)
			out.append([red.lightened(0.12), PackedVector2Array([from + Vector2(0, 0.020), knee + Vector2(s * 0.012, 0.018), tip, knee + Vector2(-s * 0.014, -0.018), from + Vector2(0, -0.020)])])
		out.append([red.darkened(0.08), PackedVector2Array([Vector2(s * 0.09, -0.03), Vector2(s * 0.185, 0.045), Vector2(s * 0.215, 0.030), Vector2(s * 0.13, -0.065)])])
		var claw := Vector2(s * 0.195, 0.125)  # Two fingers, open at the top.
		out.append([red, PackedVector2Array([claw + Vector2(0, -0.095), claw + Vector2(s * 0.062, -0.050), claw + Vector2(s * 0.074, 0.010), claw + Vector2(s * 0.040, 0.082), claw + Vector2(s * 0.028, 0.020), claw + Vector2(s * 0.004, 0.002)])])
		out.append([red.lightened(0.20), PackedVector2Array([claw + Vector2(0, -0.095), claw + Vector2(s * 0.004, 0.002), claw + Vector2(-s * 0.012, 0.070), claw + Vector2(-s * 0.062, 0.018), claw + Vector2(-s * 0.050, -0.055)])])
		out.append([Color("f6f1e2"), _round(Vector2(s * 0.052, 0.068), Vector2(0.034, 0.036), 10)])
		out.append([Color("2a3350"), _round(Vector2(s * 0.050, 0.070), Vector2(0.019, 0.021), 8)])
	out.append([red, _round(Vector2(0, -0.045), Vector2(0.150, 0.098), 20)])
	out.append([Color("f6a784"), PackedVector2Array(_round(Vector2(0, -0.075), Vector2(0.085, 0.045), 14))])
	return out


static func _flower() -> Array:
	var middle := Vector2(0, 0.090)
	var out := _slices(middle, 9, ["8fd0de", "bfe3e0", "7cc7cd"], 0.17)
	out += _band(-0.270, 0.010, 0.0, ["b07a4a", "c98f58"], [0.0])
	out.append([Color("4f9a4a"), PackedVector2Array([Vector2(-0.014, 0.0), Vector2(0.014, 0.0), Vector2(0.018, -0.30), Vector2(-0.018, -0.30)])])
	for s: float in [-1.0, 1.0]:
		for half in 2:  # A leaf, split along its rib.
			var from := Vector2(s * 0.012, -0.235)
			var tip := Vector2(s * 0.225, -0.075)
			var across := (tip - from).orthogonal().normalized() * (0.062 if half else -0.062)
			out.append([Color("5fae55") if half else Color("3c8a52"), PackedVector2Array([from, from.lerp(tip, 0.28) + across * 0.85, from.lerp(tip, 0.6) + across * 0.85, tip])])
	for i in 8:
		var a := i * TAU / 8.0 + TAU / 16.0
		var way := Vector2.from_angle(a)
		var side := way.orthogonal()
		out.append([Color(["e8506a", "f47f8e"][i % 2]), PackedVector2Array([middle, middle + way * 0.085 + side * 0.052, middle + way * 0.150 + side * 0.062, middle + way * 0.192 + side * 0.030, middle + way * 0.192 - side * 0.030, middle + way * 0.150 - side * 0.062, middle + way * 0.085 - side * 0.052])])
	out.append([Color("f7c65b"), _round(middle, Vector2(0.060, 0.060), 14)])
	return out


# --- The framed painting ------------------------------------------------------------------------------------------


const PICTURE := Vector2(0.62, 0.465)
const FRAME := 0.088  ## How wide its wood is.


static func _framed_painting(m: MeshKit) -> void:
	_shell_frame(m, false)
	_some_picture(m, _stands())


static func _hung_framed_painting(m: MeshKit) -> void:
	_shell_frame(m, true)
	_some_picture(m, _hangs())


static func _stands() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 0.455, 0.065))


static func _hangs() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 1.40, BACK + 0.030))


## Until there is a real one: the sea and an island.
static func _some_picture(m: MeshKit, at: Transform3D) -> void:
	m.part(4, "drape")
	m.xf = at
	m.glow = -2.6
	for p: Array in [[0.120, 0.225, "a9cfd6"], [-0.050, 0.115, "3f74a8"], [-0.170, 0.125, "e6cf95"]]:
		m.box(Vector3(0, p[0], 0.0), Vector3(PICTURE.x, p[1], 0.006), Color(p[2]), Vector3.ZERO, 0.0)
	m.ball(Vector3(-0.13, 0.010, 0.002), Vector3(0.13, 0.058, 0.006), Color("6b9450"), 14, 6)
	m.ball(Vector3(0.16, 0.13, 0.002), Vector3(0.045, 0.045, 0.006), HomeKit.CORAL, 12, 4)
	m.glow = 0.0
	m.xf = Transform3D.IDENTITY


## With nothing in it, as friends see it, there is only the canvas.
static func _framed(painting: String, hung: bool) -> ArrayMesh:
	var m := MeshKit.new(4)
	_shell_frame(m, hung)
	return m.mesh() if Craft.sim == null or Paintings.by_id(Craft.sim, painting).is_empty() else ClothesModels.joined([m.mesh(), Craft._moved(Paintings.mesh(Craft.sim, painting, PICTURE.x, PICTURE.y), _hangs() if hung else _stands())])


static func _shell_frame(m: MeshKit, hung: bool) -> void:
	var half := PICTURE * 0.5 - Vector2.ONE * 0.006  # The wood lies over the edge of the canvas.
	m.part(1, "hang")
	m.xf = _hangs() if hung else _stands()
	m.glow = -2.6
	m.stuff = "cloth"
	m.box(Vector3(0, 0, -0.012), Vector3(PICTURE.x + 0.02, PICTURE.y + 0.02, 0.018), Color("f7efdc"), Vector3.ZERO, 0.0)
	m.glow = 0.0
	m.stuff = "wood"
	var slope := [[0.0, 0.0], [0.0, 0.018], [0.012, 0.028], [0.044, 0.034], [0.074, 0.028], [FRAME, 0.014], [FRAME, -0.022]]
	for side in 4:
		var out: Vector2 = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][side]
		var along := out.orthogonal()
		var reach := absf(out.x) * half.x + absf(out.y) * half.y
		var wide := absf(along.x) * half.x + absf(along.y) * half.y
		var wood := m.vary(HomeKit.PALE_WOOD.lerp(Color("d3a570"), 0.45), 0.05)
		for i in slope.size() - 1:
			var p := []
			for end: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
				var at: Vector2 = out * (reach + slope[end[0]][0]) + along * end[1] * (wide + slope[end[0]][0])
				p.append(Vector3(at.x, at.y, slope[end[0]][1]))
			m.quad(p[0], p[1], p[2], p[3], wood.lightened(0.10) if i == 2 else wood.darkened(0.12) if i in [0, 5] else wood, Vector3(out.x * (reach + 0.044), out.y * (reach + 0.044), -0.05))
	m.part(3, "hang")
	m.stuff = "smooth"
	var to := half + Vector2.ONE * 0.044
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:  # A scallop at each corner, fanning out from it.
			var was := m.xf
			m.xf = was * Transform3D(Basis(Vector3.BACK, -x * PI * 0.25 if y > 0.0 else -x * PI * 0.75), Vector3(x * to.x, y * to.y, 0.034))
			_fan(m, Vector3(0, -0.012, 0), 0.115, Color("f0a184") if x * y > 0.0 else Color("f3d9b4"))
			m.xf = was
	for each: Array in [[-0.19, 1, "e7c2a0"], [0.0, 1, "8fb7bd"], [0.19, 1, "d98a8a"], [-0.19, -1, "d98a8a"], [0.0, -1, "e7c2a0"], [0.19, -1, "8fb7bd"], [0.105, 2, "e7c2a0"], [-0.105, 2, "8fb7bd"], [0.105, -2, "d98a8a"], [-0.105, -2, "e7c2a0"]]:
		var flat: bool = absi(each[1]) == 1
		var at := Vector3(each[0], to.y * each[1], 0.038) if flat else Vector3(to.x * signf(each[1]), each[0], 0.038)
		_cowrie(m, at, 0.034, Color(each[2]), (0.35 if flat else 1.2) * signf(each[0] + 0.05))
	m.xf = Transform3D.IDENTITY
	m.part(2, "rope" if hung else "lay")
	m.stuff = "rope" if hung else "wood"
	if hung:
		var top := 1.40 + PICTURE.y * 0.5 + FRAME - 0.02
		m.tube([Vector3(-0.24, top, BACK + 0.012), Vector3(0, 1.865, BACK + 0.022), Vector3(0.24, top, BACK + 0.012)], [0.009, 0.009, 0.009], HomeKit.ROPE, 5, 2)
		m.stuff = "brass"
		m.ball(Vector3(0, 1.865, BACK + 0.024), 0.022, HomeKit.BRASS, 7, 5)
	else:
		for s: float in [-1.0, 1.0]:
			m.tube([Vector3(s * 0.24, 0.015, 0.215), Vector3(s * 0.24, 0.075, 0.12), Vector3(s * 0.24, 0.12, -0.08), Vector3(s * 0.20, 0.02, -0.26)], [0.024, 0.024, 0.024, 0.022], HomeKit.DARK_WOOD, 5, 4)
			m.stick(Vector3(s * 0.24, 0.02, 0.210), Vector3(s * 0.24, 0.150, 0.238), 0.020, HomeKit.DARK_WOOD, 6)
			m.stick(Vector3(s * 0.20, 0.03, -0.25), Vector3(s * 0.14, 0.62, 0.005), 0.018, HomeKit.DARK_WOOD, 6)
	m.stuff = ""


## Half a scallop, lying on whatever it is set in and facing +z.
static func _fan(m: MeshKit, at: Vector3, size: float, color: Color) -> void:
	m.surf(14, 2, func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.25, 1.25, u)
		var ridge := 0.5 + 0.5 * cos(u * TAU * 7.0)
		var r := v * (1.0 + 0.06 * ridge) * (0.92 + 0.08 * cos(a))
		return at + Vector3(sin(a) * r, cos(a) * r - 0.40, 0.24 * sin(v * PI * 0.92 + 0.10) + 0.06 * ridge * v * (1.0 - v)) * size, func(u: float, v: float, _p: Vector3) -> Color:
			return color.lerp(Color("fff3df"), (0.5 + 0.5 * cos(u * TAU * 7.0)) * 0.6 * v + 0.10), false, true)
	m.ball(at + Vector3(0, -0.40, 0.04) * size, Vector3(0.20, 0.10, 0.11) * size, color.lightened(0.1), 6, 4)


## A small smooth shell with a dark slit.
static func _cowrie(m: MeshKit, at: Vector3, size: float, color: Color, turn: float) -> void:
	var was := m.xf
	m.xf = was * Transform3D(Basis(Vector3.BACK, turn), at)
	m.ball(Vector3.ZERO, Vector3(0.66, 1.0, 0.52) * size, func(_u: float, _v: float, p: Vector3) -> Color: return color.lerp(Color("fff3df"), 0.55 * smoothstep(0.2, 0.5, absf(p.x) / size)), 6, 4)
	m.box(Vector3(0, 0, 0.50) * size, Vector3(0.12, 1.15, 0.10) * size, color.darkened(0.45), Vector3.ZERO, 0.0)
	m.xf = was


# --- The garland --------------------------------------------------------------------------------------------------


static func _fruit_garland(m: MeshKit) -> void:
	_garland(m, SOME_FRUIT)


## Where the rope is, from 0 at the left peg to 1 at the right one.
static func along(t: float) -> Vector3:
	var x := (t - 0.5) * 2.0
	return Vector3(x * 0.41, 1.42 + 0.21 * x * x, BACK + 0.050)


static func _garland(m: MeshKit, fruits: Array) -> void:
	m.part(1, "hang")
	for s: float in [-1.0, 1.0]:
		m.stuff = "wood"
		m.stick(Vector3(s * 0.41, 1.632, BACK - 0.01), Vector3(s * 0.41, 1.645, BACK + 0.085), 0.017, HomeKit.WOOD, 7)
		m.ball(Vector3(s * 0.41, 1.647, BACK + 0.088), Vector3(0.026, 0.026, 0.018), HomeKit.WOOD.lightened(0.1), 7, 4)
		m.stuff = "rope"
		HomeKit.binding(m, Vector3(s * 0.41, 1.632, BACK + 0.050), 0.018, 0.030, 1)
		m.tube([Vector3(s * 0.412, 1.625, BACK + 0.052), Vector3(s * 0.424, 1.54, BACK + 0.050), Vector3(s * 0.420, 1.455, BACK + 0.050)], [0.010, 0.010, 0.010], HomeKit.ROPE, 5, 2)
		m.tube([Vector3(s * 0.420, 1.46, BACK + 0.050), Vector3(s * 0.420, 1.435, BACK + 0.050), Vector3(s * 0.420, 1.385, BACK + 0.050)], [0.010, 0.019, 0.026], HomeKit.ROPE.darkened(0.06), 7, 2)
	m.part(2, "rope")
	m.stuff = "rope"
	m.tube(range(11).map(func(i: int) -> Vector3: return along(i / 10.0)), range(11).map(func(_i: int) -> float: return 0.0115), HomeKit.ROPE, 5, 10)
	m.part(3, "hang")
	fruits = Dried.tidy(fruits)
	for i in fruits.size():
		var middle: float = [0.21, 0.50, 0.79][i]
		for k in 3:  # Three pieces of each fruit, the one in the middle in front and lower.
			var out := k - 1
			var at := along(middle + out * (0.074 if fruits[i] not in ["fig", "lychee"] else 0.070)) + Vector3(0, -0.060 - (0.026 if out == 0 else 0.0), 0.012 + (0.022 if out == 0 else 0.0))
			DriedModels.piece(m, fruits[i], true, Transform3D(Basis(Vector3.BACK, out * 0.22 + 0.1 * sin(i * 2.0 + k)) * Basis(Vector3.UP, 0.18 * out), at), {"lychee": 0.95, "fig": 0.95, "starfruit": 1.15, "banana": 1.15}.get(fruits[i], 1.22), true)
	m.stuff = "smooth"
	for t: float in [0.035, 0.355, 0.645, 0.965]:
		var end := t < 0.1 or t > 0.9
		_fan(m, along(t) + Vector3(0, -0.016, 0.022), 0.082 if end else 0.062, Color("f0b196") if end else Color("f3dfc0"))
	m.stuff = ""


## Every picture a window can have, for tools/improve_meshes.py. What is made of the player's own things is different in
## every home.
static func make_more() -> void:
	for when: String in ["_day", "_night"]:
		for design: String in DESIGNS:
			_pane(design, when)
