class_name ObjectModels
extends RefCounted
## The things you can make. Each is drawn around the middle of its tiles, facing +z. Anything unknown is a covered crate.

const WOOD := Color("a98a66")
const DARK_WOOD := Color("7f624c")
const ROPE := Color("e2cfa4")
const CLOTH := Color("e9b44c")
const STONE := Color("b8b2a6")

## Things to sit or lie on: where the person goes, measured from the middle of the thing, which way they face, and how.
## tests/fit.gd checks that nobody ends up inside the furniture.
## The colour in each of these that a flower can change.
const PAINT := {"tarp_shelter": Color("d9694a"), "rug": Color("d9694a"), "small_rug": Color("d9694a"), "large_rug": Color("d9694a"), "hammock": Color("6fa0a8")}

const SEATS := {
	"bench": [Vector3(0, 0.18, 0.15), 0.0, "sit"],
	"short_bench": [Vector3(0, 0.18, 0.15), 0.0, "sit"],
	"long_bench": [Vector3(0, 0.18, 0.15), 0.0, "sit"],
	"tarp_shelter": [Vector3(0, -0.16, 0.29), 0.0, "floor"],
	"hammock": [Vector3(0.78, 0.80, 0), PI * 0.5, "lie"],
	"rug": [Vector3(0, 0.275, 0.7), 0.0, "lie"],  # The first morning.
	"small_rug": [Vector3(0, -0.23, 0), 0.0, "floor"],
	"large_rug": [Vector3(0, -0.23, 0), 0.0, "floor"],
	"patchwork": [Vector3(0.78, -0.20, 0.78), PI * 1.25, "floor"],  # The first corner, facing the middle. See Sewing.
	"rug:sit": [Vector3(0, -0.23, 0), 0.0, "floor"],  # Measured from the middle of whichever tile of it they sit on.
	"flat_stone": [Vector3(0, -0.09, 0), 0.0, "floor"],
}

static func is_seat(id: String) -> bool:
	return SEATS.has(id) or BuildModels.SEATS.has(id) or SharedModels.SEATS.has(id) or FurnitureModels.fact("SEATS", id) != null


static func seat(id: String) -> Array:
	var later: Variant = FurnitureModels.fact("SEATS", id)
	if later != null:
		return later[0]
	return SEATS[id] if SEATS.has(id) else (BuildModels.SEATS[id] if BuildModels.SEATS.has(id) else SharedModels.SEATS[id])


## Whether a seat has something overhead, close to a hat. People sit still there, see PersonModel.low_roof.
static func roofed(id: String) -> bool:
	if not is_seat(id):
		return false
	var one := seat(id)
	return one[2] != "lie" and whole(id).get_aabb().end.y > (one[0] as Vector3).y + 1.2


## Every place somebody can take on a thing, for when there is company. Someone alone sits in the middle.
static func seats(id: String) -> Array:
	var later: Variant = FurnitureModels.fact("SEATS", id)
	if later != null:
		return later
	var one := seat(id)
	if id == "feast_table":
		var out := []
		for side: float in [1.0, -1.0]:
			for x: float in SharedModels.CUSHIONS:
				out.append([Vector3(x, one[0].y, one[0].z * side), one[1] if side > 0.0 else 0.0, one[2]])
		return out
	if id == "patchwork":
		return range(4).map(func(i: int) -> Array: return [(one[0] as Vector3).rotated(Vector3.UP, i * PI * 0.5), one[1] + i * PI * 0.5, one[2]])
	if id in ["bench", "tarp_shelter"]:  # The log is thicker at its ends.
		return [-0.45, 0.45].map(func(x: float) -> Array: return [one[0] + Vector3(x, 0.035 if id == "bench" else 0.0, 0), one[1], one[2]])
	if id == "long_bench":
		return [0.0, -0.92, 0.92].map(func(x: float) -> Array: return [one[0] + Vector3(x, 0.035 if x != 0.0 else 0.0, 0), one[1], one[2]])
	return [one]


static var _sizes := {}  ## Of things that are only staked out, which are as large as whatever they will be.


static func drawing(id: String) -> Callable:
	if PartBuilt.draws(id):
		return PartBuilt.drawing(id)
	if "~" in id:  # A piece that joins its neighbours, or one of several ways a thing can look.
		return Joins.drawing(id)
	if Sites.is_site(id):
		return SiteModels.draw.bind(id, Vector2(_sizes.get(id, Vector2i(3, 3))))
	if CupModels.has(id):
		return Callable(CupModels, "_" + id)
	if FurnitureModels.script_for(id) != null:
		return Callable(FurnitureModels.script_for(id), "_" + id)
	if id == "knitting_basket": return KnittingModels._knitting_basket
	return Callable(BuildModels if BuildModels.has(id) else (SharedModels if SharedModels.has(id.trim_suffix("_off")) else ObjectModels), "_" + id)


static var _made := {}
static var _pieces := {}


## `dye` is the flower whose colour it has been given, if any.
static func get_mesh(id: String, dye := "") -> ArrayMesh:
	if dye != "":
		var key := id + ":" + dye
		if not _made.has(key):
			_made[key] = _dyed(get_mesh(id), id, dye)
		return _made[key]
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		var draw := drawing(id)
		if draw.is_valid():
			draw.call(m)
		else:
			_crate(m)
		_made[id] = m.mesh()
	return _made[id]


## What a flower's colour does to a mesh of this thing.
static func _dyed(mesh: ArrayMesh, id: String, dye: String) -> ArrayMesh:
	if dye.begins_with("~"):  # One of a kind, see FurnitureModels.
		return FurnitureModels.script_for(id.get_slice("~", 0)).own_mesh(id, dye.substr(1))
	if dye == FurnitureModels.SANDSTONE:
		return Better.repainted(mesh, _to_sandstone)
	if dye == FurnitureModels.PLANKS:
		return Better.repainted(mesh, _to_planks)
	if dye == FurnitureModels.BRICKS:
		return Better.repainted(mesh, _to_bricks)
	var of := id.get_slice("~", 0).get_slice("__", 0).trim_suffix("_off").trim_suffix("_lit").trim_suffix("_shut")
	if dye.begins_with(FurnitureModels.BANDS):
		return _woven(mesh, of, dye.trim_prefix(FurnitureModels.BANDS).split(","))
	var own := id.get_slice("~", 0).get_slice("__", 0).trim_suffix("_off").trim_suffix("_lit")
	var from: Variant = paint(own)
	if from != null and TwoShades.has(own) and Wardrobe.dyes().has(dye):
		return TwoShades.repaint(mesh, own, from, Color(Wardrobe.dyes()[dye]))
	return ClothesModels._repaint(mesh, from, Color(Wardrobe.dyes()[dye])) if from != null and Wardrobe.dyes().has(dye) else mesh


const BANDED := ["curtains", "bunting", "kite"]  ## With corners enough to show every colour of the cloth in bands. The rest keep the pattern they were drawn with, in its first two.
const TIMES := 2  ## How often the colours of a cloth come round in one thing.


## The cloth in a thing gets the colours of the cloth it was made of, in bands along it. Wood, pillows and trimmings stay.
static func _woven(mesh: ArrayMesh, of: String, stripes: PackedStringArray) -> ArrayMesh:
	var from: Variant = paint(of)
	if from == null:
		return mesh
	var way: Variant = FurnitureModels.WOVEN.get(of)
	var along: Vector3 = way if way != null else Vector3.RIGHT
	var points: PackedVector3Array = Better.parts_of(mesh)[0][Mesh.ARRAY_VERTEX]
	var box := mesh.get_aabb()
	var tones := Array(stripes).map(func(s: String) -> Color: return Pottery.colour(s))
	if tones.size() == 1:  # One colour gets a pale thread beside it, or nobody would see that it is woven.
		tones.append((tones[0] as Color).lerp(HomeKit.CREAM, 0.62) if stripes[0] != Pottery.WHITE else (tones[0] as Color).darkened(0.16))
	var bright := maxf(from.r, maxf(from.g, from.b))
	var hue := Vector3(from.r, from.g, from.b) / bright
	return Better.repainted(mesh, func(colors: PackedColorArray) -> void:
		for i in colors.size():
			var c := colors[i]
			var top := maxf(c.r, maxf(c.g, c.b))
			if of not in BANDED and stripes.size() > 1 and c.s < 0.23 and c.s > 0.03 and top > 0.84 and c.h > 0.07 and c.h < 0.18:  # The pale half of its pattern.
				colors[i] = Color(tones[1] * minf(top / 0.96, 1.0), c.a)
				continue
			if top <= 0.0 or (Vector3(c.r, c.g, c.b) / top).distance_to(hue) > 0.17:
				continue
			if of not in BANDED:
				colors[i] = Color(tones[0] * minf(top / bright, 1.2), c.a)
				continue
			var at := (points[i] - box.position) / box.size.max(Vector3.ONE * 0.01)
			var k := at.dot(along) if along != Vector3.ZERO else atan2(points[i].z, points[i].x) / TAU + 0.5
			var tone: Color = tones[posmod(floori(k * tones.size() * TIMES * 0.999), tones.size())]
			colors[i] = Color(tone * minf(top / bright, 1.2), c.a))


## Bleached driftwood turns to sawn wood, as light or dark as it was. Rope, cream, paint and leaves stay.
static func _to_planks(colors: PackedColorArray) -> void:
	for i in colors.size():
		var c := colors[i]
		if c.h > 0.04 and c.h < 0.13 and c.s > 0.12 and c.s < 0.52 and c.v < 0.84:
			var new := Color.from_hsv(0.083, 0.60, clampf(c.v * 1.16, 0.0, 0.92))
			colors[i] = Color(new, c.a)


## Whatever is grey or nearly so turns to brick.
static func _to_bricks(colors: PackedColorArray) -> void:
	for i in colors.size():
		var c := colors[i]
		if c.s < 0.24 and c.v > 0.2 and c.v < 0.92:
			colors[i] = Color(Color("b5573c") * clampf(c.v / 0.66, 0.6, 1.25), c.a)


## Whatever is grey or nearly so turns to sandstone, as light or dark as it was. Leaves, wood and light stay.
static func _to_sandstone(colors: PackedColorArray) -> void:
	for i in colors.size():
		var c := colors[i]
		var top := maxf(c.r, maxf(c.g, c.b))
		var grey := 1.0 - smoothstep(0.24, 0.34, c.s) if top > 0.2 else 0.0
		if grey > 0.0:
			var new := Color("dcaa72") * minf(top / 0.78, 1.12)
			colors[i] = Color(lerpf(c.r, new.r, grey), lerpf(c.g, new.g, grey), lerpf(c.b, new.b, grey), c.a)


## The colour in a thing that a flower can change, or null.
static func paint(id: String) -> Variant:
	return FurnitureModels.fact("PAINT", id) if FurnitureModels.has(id) else PAINT.get(id)


## The whole of a thing in one mesh, with whatever moves on it.
static func whole(id: String, dye := "") -> ArrayMesh:
	if id == "%s~%d" % [Loft.HOUSE, Loft.ROOF]:
		return ClothesModels.joined([get_mesh(id), BuildModels.vane(BuildModels.VANE)])
	return get_mesh(id, dye) if FurnitureModels.moves(id.get_slice("~", 0) if PartBuilt.draws(id) else id).is_empty() else FurnitureModels.whole(id, dye)


## The same thing cut into the pieces it is put together from, in order: {how, mesh, box}. How each piece goes in:
## post (stood up and knocked in), lay (wood), set (stone), rope (drawn out sideways), drape (cloth), hang (small),
## shape (pressed out of a lump) and light. Mark them with part() where they are drawn.
static func pieces(id: String) -> Array:
	if not _pieces.has(id):
		_pieces[id] = _cut(id)
		var of := id.get_slice("~", 0) if PartBuilt.draws(id) and "~+" not in id else id
		for name: String in FurnitureModels.moves(of):  # What moves goes on last.
			_pieces[id].append_array(_cut(PartBuilt.part_of(id, name)))
	return _pieces[id]


static func _cut(id: String) -> Array:
	var m := MeshKit.new(hash(id) % 1000)
	m.part(0, "set")
	var draw := drawing(id)
	if draw.is_valid():
		draw.call(m)
	else:
		_crate(m)
	return m.split()


## Where the light is, for things that give light. Vector3.INF if it gives none.
static func lamp_point(id: String) -> Vector3:
	if FurnitureModels.fact("LAMPS", id) != null:
		return FurnitureModels.fact("LAMPS", id)[0]
	return {"lantern": Vector3(0.18, 1.12, 0), "tarp_shelter": Vector3(0, 1.35, 0.35), "fire_ring": Vector3(0, 0.35, 0), "hut": Vector3(0.78, 1.05, 1.5), "cottage": Vector3(0.65, 1.05, 1.6)}.get(id, SharedModels.lamp_point(id))


static func lamp_strength(id: String) -> float:
	var later: Variant = FurnitureModels.fact("LAMPS", id)
	return later[1] if later != null else (1.0 if id == "lantern" else 0.55)


## How high up a plant stands in something it can be planted in.
static func soil(id: String) -> float:
	var later: Variant = FurnitureModels.fact("SOIL", id)
	return later if later != null else 0.36


const LINES := {"short_washing_line": [0.88, 2, 0.66], "washing_line": [1.38, 4, 0.6624], "long_washing_line": [1.88, 6, 0.61]}  ## Where the posts are, how many pegs, and how far apart those are.


## Where peg `i` of a washing line is.
static func peg(i: int, id := "washing_line") -> Vector3:
	var line: Array = LINES.get(id, LINES.washing_line)
	return _line_at(0.5 + (i - (line[1] - 1) * 0.5) * line[2] / (2.0 * line[0]), line[0])


## Where finds stand on a thing that has places for some (core/shelf.gd).
static func shelf(id: String) -> Array:
	if BESIDE.has(id):
		return BESIDE[id]
	var later: Variant = FurnitureModels.fact("SHELF", id)
	return later if later != null else BuildModels.SHELF.get(id, [])


## Where the thing on a table stands.
const PLATE := Vector3(-0.16, 0.56, -0.06)
const BESIDE := {"table": [Vector3(0.27, 0.53, -0.22), Vector3(-0.26, 0.53, 0.25), Vector3(0.16, 0.53, 0.26)],  ## And finds round it.
	"long_table": [Vector3(0.44, 0.53, -0.20), Vector3(-0.44, 0.53, 0.20), Vector3(0.44, 0.53, 0.20), Vector3(-0.44, 0.53, -0.20), Vector3(0.80, 0.53, 0.0), Vector3(-0.80, 0.53, 0.0)]}


static func plate(id: String) -> Vector3:
	return Vector3(0, PLATE.y, 0) if id == "long_table" else PLATE


## The points by which a thing is known to be touched: its middle, or several for something wide.
static func touch_points(id: String) -> Array[Vector3]:
	if LINES.has(id):
		var out: Array[Vector3] = []
		for i: int in LINES[id][1]:
			out.append(peg(i, id) - Vector3(0, 0.32, 0))
		return out
	if FurnitureModels.fact("TOUCH", id) != null:
		var points: Array[Vector3] = []
		points.assign(FurnitureModels.fact("TOUCH", id))
		return points
	if BuildModels.DOORS.has(id):  # The door, the window and the roof.
		return [BuildModels.DOORS[id] + Vector3(0, 0.7, 0), BuildModels.PANES[id][0][0], Vector3(0, height(id) * 0.7, 0)]
	return [Vector3(0, height(id) * 0.5, 0)]


const LIT := {"fire_ring": "fire_ring_lit"}
const UNLIT := {"lantern": "lantern_off", "lantern_string": "lantern_string_off", "small_lantern_string": "small_lantern_string_off", "half_shell": "half_shell_off", "door_lamp": "door_lamp_off", "guest_book": "guest_book_off"}


## A thing that is switched on or off looks different.
static func shown_as(id: String, on: bool) -> String:
	if FurnitureModels.has(id):
		return id if on or not FurnitureModels.has(id + "_off") else id + "_off"
	return LIT.get(id, id) if on else UNLIT.get(id, id)


static func height(id: String) -> float:
	return {"tarp_shelter": 2.1, "lantern": 1.3, "washing_line": 1.7, "short_washing_line": 1.7, "long_washing_line": 1.7, "pot": 0.5, "hammock": 1.0, "bench": 0.6, "short_bench": 0.6, "long_bench": 0.6, "table": 0.6, "long_table": 0.6,
		"fence": 0.6, "water_bowl": 0.35, "fire_ring": 0.95, "sewing_basket": 0.45, "knitting_basket": 0.6,
		"crab_nook": 0.62, "shell_smooth": 0.45, "shell_ridged": 0.45}.get(id, BuildModels.HEIGHT.get(id, SharedModels.HEIGHT.get(id, FurnitureModels.fact("HEIGHT", id) if FurnitureModels.has(id) else CupModels.HEIGHT.get(id, 0.15))))


## The same for one that stands somewhere, which may have been built higher.
static func height_of(thing: Dictionary) -> float:
	var rises: Variant = FurnitureModels.fact("RISES", thing.id)
	return height(thing.id) + BuildModels.lift(thing) + (0.0 if rises == null else float(rises[clampi(Stages.built(thing), 1, rises.size()) - 1]))


static func _tarp_shelter(m: MeshKit) -> void:
	for x: float in [-0.88, 0.88]:
		m.part(1 if x < 0.0 else 2, "post")
		m.stick(Vector3(x, 0, 0.72), Vector3(x * 0.96, 2.02, 0.66), 0.045, WOOD)
		m.stick(Vector3(x, 0, -0.8), Vector3(x * 0.96, 1.26, -0.78), 0.045, WOOD)
	m.part(3, "lay")
	m.stick(Vector3(-0.94, 1.99, 0.66), Vector3(0.94, 1.99, 0.66), 0.035, WOOD)
	m.part(4, "drape")
	m.surf(12, 10, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 1.96
		var sag := 0.13 * sin(u * PI) * sin(v * PI)
		return Vector3(x, lerpf(2.07, 1.26, v) - sag + 0.04 * sin(u * 9.0) * v, lerpf(0.86, -0.92, v)),
		func(u: float, v: float, _p: Vector3) -> Color:
			var stripe := smoothstep(0.35, 0.45, absf(fposmod(u * 5.0, 1.0) - 0.5) * 2.0)
			return Color("d9694a").lerp(Color("f2e4c6"), stripe).darkened(0.08 * v), false, false)
	m.surf(8, 5, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 1.9, lerpf(1.24, 0.0, v), -0.86 - 0.05 * v + 0.03 * sin(u * 14.0)), Color("c9b48a"), false, false)
	m.part(5, "rope")
	m.surf(6, 8, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 1.1, 0.10 + 0.05 * sin(v * PI), lerpf(0.55, -0.6, v)), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("6fa0a8") if fposmod(v * 4.0, 1.0) > 0.25 else Color("f2e4c6"), false, false)
	m.ball(Vector3(0, 0.16, -0.45), Vector3(0.34, 0.10, 0.16), Color("f6ecd8"), 9, 6)
	m.part(6, "light")
	m.glow = 1.0
	m.ball(Vector3(0.0, 1.80, 0.64), Vector3(0.06, 0.09, 0.06), Color("f3dfae"), 7, 5)
	m.glow = 0.0


static func _bench(m: MeshKit) -> void:
	_log(m, 0.85, [-0.6, 0.6])


static func _short_bench(m: MeshKit) -> void:
	_log(m, 0.43, [-0.27, 0.27])


static func _long_bench(m: MeshKit) -> void:
	_log(m, 1.36, [-1.08, 0.0, 1.08])


## A log to sit on and a thinner one to lean on, each as far as `half` to both sides.
static func _log(m: MeshKit, half: float, legs: Array) -> void:
	m.part(3, "lay")
	m.tube([Vector3(-half, 0.40, 0.05), Vector3(0, 0.36, 0.02), Vector3(half, 0.42, 0.04)], [0.13, 0.16, 0.12], Color("c4b193"), 8, 8)
	m.part(4, "lay")
	m.tube([Vector3(0.05 - half, 0.72, -0.24), Vector3(0, 0.68, -0.22), Vector3(half - 0.05, 0.76, -0.26)], [0.06, 0.08, 0.05], Color("c4b193"), 7, 8)
	for x: float in legs:
		m.part(1 if x < 0.0 else 2, "post")
		m.stick(Vector3(x, 0, 0.1), Vector3(x, 0.36, 0.03), 0.075, DARK_WOOD)
		m.stick(Vector3(x * 1.05, 0, -0.18), Vector3(x, 0.78, -0.25), 0.05, DARK_WOOD)


static func _lantern_off(m: MeshKit) -> void:
	_lantern(m, false)


static func _lantern(m: MeshKit, lit := true) -> void:
	m.ball(Vector3(0, 0.05, 0), Vector3(0.20, 0.12, 0.18), STONE, 8, 5, 0.08)
	m.part(1, "post")
	m.tube([Vector3(0, 0, 0), Vector3(-0.03, 0.8, 0), Vector3(0.0, 1.32, 0), Vector3(0.18, 1.36, 0)], [0.045, 0.04, 0.03, 0.02], WOOD, 6, 8)
	m.part(2, "hang")
	m.stick(Vector3(0.18, 1.36, 0), Vector3(0.18, 1.25, 0), 0.01, Color("4a4550"), 4)
	m.box(Vector3(0.18, 1.25, 0), Vector3(0.20, 0.03, 0.20), Color("4a4550"))
	m.box(Vector3(0.18, 0.98, 0), Vector3(0.20, 0.03, 0.20), Color("4a4550"))
	m.part(3, "light")
	m.glow = 1.0 if lit else 0.0
	m.ball(Vector3(0.18, 1.115, 0), Vector3(0.085, 0.12, 0.085), Color("f3dfae") if lit else Color("8f9a9c"), 8, 6)
	m.glow = 0.0


static func _washing_line(m: MeshKit) -> void:
	_line(m, "washing_line")


static func _short_washing_line(m: MeshKit) -> void:
	_line(m, "short_washing_line")


static func _long_washing_line(m: MeshKit) -> void:
	_line(m, "long_washing_line")


static func _line(m: MeshKit, id: String) -> void:
	var end: float = LINES[id][0]
	var a := Vector3(-end, 0, 0)
	var b := Vector3(end, 0, 0)
	for p: Vector3 in [a, b]:
		m.part(1 if p == a else 2, "post")
		m.tube([p, p + Vector3(0, 1.75, 0)], [0.055, 0.045], WOOD, 6, 1)
		m.stick(p + Vector3(0, 1.62, -0.24), p + Vector3(0, 1.62, 0.24), 0.035, WOOD, 5)
	m.part(3, "rope")
	m.tube([0.0, 0.25, 0.5, 0.75, 1.0].map(_line_at.bind(end)), [0.012, 0.012, 0.012, 0.012, 0.012], ROPE, 4, 8)
	for i: int in LINES[id][1]:  # Two pegs to a place, waiting for something to hold.
		m.part(4 + i, "hang")
		for side: float in [-0.05, 0.05]:
			m.box(peg(i, id) + Vector3(side, -0.005, 0), Vector3(0.028, 0.09, 0.04), ROPE)


static func _line_at(t: float, end: float) -> Vector3:
	return Vector3(lerpf(-end, end, t), 1.64 - 0.5 * t * (1.0 - t), 0)


## A round basket with its lid leaning on the back, thread, and a cloth hanging over the side.
static func _sewing_basket(m: MeshKit) -> void:
	var cane := Color("c99a5b")
	var weave := func(u: float, v: float, _p: Vector3) -> Color: return cane.darkened(0.16 if (int(u * 23.9) + int(v * 7.9)) % 2 else 0.0)
	m.part(1, "shape")
	m.surf(24, 8, func(u: float, v: float) -> Vector3:
		var r := 0.30 + 0.045 * sin(v * PI)
		return Vector3(cos(u * TAU) * r, 0.02 + 0.26 * v, sin(u * TAU) * r * 0.9), weave, true)
	m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 12.0) * 0.305, 0.285, sin(i * TAU / 12.0) * 0.275)), range(13).map(func(_i: int) -> float: return 0.024), DARK_WOOD, 6, 24)
	m.ball(Vector3(0, 0.23, 0), Vector3(0.285, 0.05, 0.255), Color("f2e4c6"), 12, 5)
	m.part(2, "lay")
	m.xf = Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(0, 0.33, -0.30))
	m.ball(Vector3.ZERO, Vector3(0.31, 0.055, 0.28), weave, 20, 7)
	m.xf = Transform3D.IDENTITY
	m.part(3, "hang")
	for t: Array in [[Vector3(-0.13, 0.31, 0.04), Color("d9694a")], [Vector3(0.02, 0.31, -0.08), Color("4f7f86")], [Vector3(0.14, 0.31, 0.02), Color("e9b44c")]]:
		m.tube([t[0] - Vector3(0, 0.055, 0), t[0] + Vector3(0, 0.055, 0)], [0.055, 0.055], t[1], 9, 1)
		m.ball(t[0] + Vector3(0, 0.065, 0), Vector3(0.062, 0.014, 0.062), Color("f2e4c6"), 9, 4)
	m.part(4, "drape")
	m.surf(5, 7, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 0.26 + 0.02, 0.31 - 0.24 * v * v, 0.20 + 0.15 * smoothstep(0.0, 0.5, v) + 0.012 * sin(u * 9.0)),
		func(u: float, _v: float, _p: Vector3) -> Color: return Color("7fb0a8") if int(u * 4.99) % 2 else Color("f2e4c6"), false, false)


static func _fire_ring(m: MeshKit) -> void:
	_fire(m, false)


static func _fire_ring_lit(m: MeshKit) -> void:
	_fire(m, true)


## Stones in a ring, three legs over them, and a pot that always hangs there.
static func _fire(m: MeshKit, lit: bool) -> void:
	m.ball(Vector3(0, 0.0, 0), Vector3(0.30, 0.05, 0.30), Color("4a4340"), 12, 5, 0.05)
	m.part(1, "set")
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		m.ball(Vector3(cos(a) * 0.36, 0.06, sin(a) * 0.36), Vector3(0.115, 0.095, 0.105), m.vary(STONE, 0.05), 8, 5, 0.06)
	m.part(2, "lay")
	for i in 4:
		var a := i * TAU / 4.0 + 0.5
		m.stick(Vector3(cos(a) * 0.25, 0.05, sin(a) * 0.25), Vector3(-cos(a) * 0.03, 0.17, -sin(a) * 0.03), 0.04, Color("5f4a3c") if lit else WOOD)
	m.part(3, "post")
	for i in 3:
		var a := i * TAU / 3.0 + PI / 6.0
		m.stick(Vector3(cos(a) * 0.40, 0, sin(a) * 0.40), Vector3(-cos(a) * 0.05, 1.02, -sin(a) * 0.05), 0.026, DARK_WOOD)
	m.ball(Vector3(0, 0.93, 0), Vector3(0.06, 0.05, 0.06), ROPE, 7, 5)
	m.part(4, "hang")
	var iron := Color("4b5560")
	m.stick(Vector3(0, 0.93, 0), Vector3(0, 0.76, 0), 0.010, iron, 4)
	m.tube([Vector3(-0.195, 0.60, 0), Vector3(-0.12, 0.72, 0), Vector3(0, 0.765, 0), Vector3(0.12, 0.72, 0), Vector3(0.195, 0.60, 0)], [0.012, 0.012, 0.012, 0.012, 0.012], iron, 5, 12)
	m.surf(16, 9, func(u: float, v: float) -> Vector3:
		var r: float = [0.0, 0.11, 0.175, 0.205, 0.205, 0.195, 0.22, 0.19, 0.18, 0.0][roundi(v * 9)]
		var y: float = [0.36, 0.37, 0.41, 0.47, 0.53, 0.58, 0.605, 0.60, 0.565, 0.565][roundi(v * 9)]
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
			return (Color("c9853f") if lit else Color("7f8f94")) if v > 0.95 else iron, true)
	if lit:
		m.glow = 1.0
		for i in 9:
			var a := i * TAU / 9.0
			var r := 0.14 if i % 2 else 0.07
			var high := 0.30 if i % 2 else 0.36
			m.surf(5, 6, func(u: float, v: float) -> Vector3:
				var w := 0.075 * sin(PI * pow(v, 0.6)) + 0.002
				return Vector3(cos(a) * r + cos(u * TAU) * w, 0.05 + high * v, sin(a) * r + sin(u * TAU) * w),
				func(_u: float, v: float, _p: Vector3) -> Color: return Color("fff0a8").lerp(Color("f2772e"), smoothstep(0.1, 0.8, v)), true, true,
				func(_u: float, v: float) -> float: return v * v * 0.10)
		m.glow = 0.0


static func _water_bowl(m: MeshKit) -> void:
	m.part(1, "shape")
	m.surf(16, 7, func(u: float, v: float) -> Vector3:
		var r: float = [0.18, 0.30, 0.38, 0.40, 0.34, 0.32, 0.30, 0.0][roundi(v * 7)]
		var y: float = [0.0, 0.08, 0.18, 0.24, 0.24, 0.20, 0.19, 0.19][roundi(v * 7)]
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("8cc4cf") if v > 0.8 else Color("b8b2a6"), true)
	m.part(2, "hang")
	m.ball(Vector3(0.1, 0.20, 0.05), Vector3(0.09, 0.008, 0.08), Color("5fa05a"), 8, 4)


static func _flat_stone(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.06, 0), Vector3(0.42, 0.13, 0.36), m.vary(STONE), 10, 6, 0.06)
	m.part(1, "set")
	m.ball(Vector3(0.2, 0.05, 0.26), Vector3(0.12, 0.07, 0.10), STONE.darkened(0.1), 7, 5)


static func _path(m: MeshKit) -> void:
	for p: Vector3 in [Vector3(-0.2, 0, -0.22), Vector3(0.22, 0, -0.05), Vector3(-0.12, 0, 0.26)]:
		m.part(1 + int(p.z > -0.1) + int(p.z > 0.0), "set")
		m.ball(p + Vector3(0, 0.005, 0), Vector3(0.23, 0.045, 0.19), m.vary(Color("c9c1b0")), 9, 4, 0.05)


static func _fence(m: MeshKit) -> void:
	for x: float in [-0.42, 0.42]:
		m.part(1 if x < 0.0 else 2, "post")
		m.tube([Vector3(x, 0, 0), Vector3(x + 0.02, 0.58, 0)], [0.05, 0.042], Color("d8cbb0"), 6, 1)
		m.ball(Vector3(x + 0.02, 0.44, 0), Vector3(0.065, 0.045, 0.065), ROPE, 7, 5)
	m.part(3, "rope")
	m.tube([Vector3(-0.5, 0.42, 0), Vector3(-0.2, 0.32, 0), Vector3(0.2, 0.32, 0), Vector3(0.5, 0.42, 0)], [0.022, 0.022, 0.022, 0.022], ROPE, 5, 9)


static func _pot(m: MeshKit) -> void:
	m.part(1, "shape")
	m.surf(14, 6, func(u: float, v: float) -> Vector3:
		var r: float = [0.24, 0.33, 0.38, 0.41, 0.41, 0.35, 0.0][roundi(v * 6)]
		var y: float = [0.0, 0.14, 0.30, 0.34, 0.40, 0.36, 0.36][roundi(v * 6)]
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("6f5040") if v > 0.8 else (Color("e9a079") if v > 0.45 else Color("d08058")), true)


## Flat pieces one over another, so that every line of the pattern stays sharp. They all follow the same soft folds.
static func _rug(m: MeshKit) -> void:
	_rug_of(m, Vector2(0.9, 0.8))


static func _small_rug(m: MeshKit) -> void:
	_rug_of(m, Vector2(0.42, 0.42))


static func _large_rug(m: MeshKit) -> void:
	_rug_of(m, Vector2(1.38, 1.30))


static func _rug_of(m: MeshKit, half: Vector2) -> void:
	m.part(1, "rope")
	m.stuff = "cloth"
	var lie := func(x: float, z: float, up: float) -> Vector3:
		return Vector3(x * half.x, 0.030 + 0.005 * sin((x * half.x / 0.9 + 1.0) * 4.0 + z * half.y / 0.8 * 2.5) + up, z * half.y)
	for each: Array in [[1.0, Color("4f7f86"), 0.0], [0.86, Color("d9694a"), 0.008]]:
		m.surf(12, 8, func(u: float, v: float) -> Vector3: return lie.call((u * 2.0 - 1.0) * each[0], (v * 2.0 - 1.0) * each[0], each[2]), each[1], false, false)
	for each: Array in [[0.80, Color("f2e4c6"), 0.015], [0.58, Color("d9694a"), 0.021], [0.34, Color("e9b44c"), 0.026]]:  # Diamonds, on their points.
		m.surf(8, 8, func(u: float, v: float) -> Vector3: return lie.call((u + v - 1.0) * each[0], (v - u) * each[0], each[2]), each[1], false, false)
	m.stuff = ""
	m.part(2, "hang")
	var threads := roundi((half.y - 0.06) * 2.0 / 0.114) + 1
	for i in threads:
		var z := lerpf(0.06 - half.y, half.y - 0.06, i / float(threads - 1))
		for s: float in [-1.0, 1.0]:
			m.stick(Vector3(s * half.x, 0.03, z), Vector3(s * (half.x + minf(0.1, half.x * 0.14)), 0.015, z), 0.012, Color("f2e4c6"), 4)


static func _table(m: MeshKit) -> void:
	m.part(1, "lay")
	m.box(Vector3(0, 0.25, 0), Vector3(0.72, 0.44, 0.62), WOOD)
	for y: float in [0.13, 0.30]:
		m.part(2 if y < 0.2 else 3, "lay")
		m.box(Vector3(0, y, 0), Vector3(0.75, 0.05, 0.65), DARK_WOOD)
	m.part(4, "lay")
	m.box(Vector3(0, 0.50, 0), Vector3(0.84, 0.06, 0.74), Color("c4a77f"))


## Two crates pushed together under one top.
static func _long_table(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 3, "lay")
		m.box(Vector3(s * 0.48, 0.25, 0), Vector3(0.72, 0.44, 0.62), WOOD)
		m.part(2 if s < 0.0 else 4, "lay")
		for y: float in [0.13, 0.30]:
			m.box(Vector3(s * 0.48, y, 0), Vector3(0.75, 0.05, 0.65), DARK_WOOD)
	for i in 2:
		m.part(5 + i, "lay")
		m.box(Vector3(0, 0.50, (i - 0.5) * 0.375), Vector3(1.88, 0.06, 0.365), Color("c4a77f") if i else Color("bd9f76"))


static func _hammock(m: MeshKit) -> void:
	for x: float in [-1.36, 1.36]:
		m.part(1 if x < 0.0 else 2, "post")
		m.tube([Vector3(x * 0.94, 0, 0), Vector3(x * 1.02, 1.15, 0)], [0.07, 0.055], WOOD, 7, 1)
	m.part(3, "rope")
	m.surf(18, 8, func(u: float, v: float) -> Vector3:
		var t := (u - 0.5) * 2.0
		var w := 0.36 * (1.0 - pow(absf(t), 3.0)) + 0.02
		return Vector3(t * 1.33, 0.38 + 0.64 * t * t + 0.16 * pow(absf(v - 0.5) * 2.0, 2.0), (v - 0.5) * 2.0 * w),
		func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("f2e4c6") if fposmod(v * 5.0, 1.0) > 0.5 else Color("6fa0a8"), false, false, func(_u: float, _v: float) -> float: return 0.012)
	m.part(4, "hang")
	m.ball(Vector3(-0.86, 0.72, 0), Vector3(0.13, 0.07, 0.17), CLOTH, 8, 6)


## Where small crabs rest: two pots on their sides, half sunk in a bed of sand, under a bent piece of driftwood.
static func _crab_nook(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.0, 0), Vector3(0.47, 0.07, 0.42), Color("ead4a4"), 14, 5, 0.04)
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "set")
		var clay := Color("c9714f") if s < 0.0 else Color("6fa0a8")
		var turn := Transform3D(Basis(Vector3.UP, s * 0.28) * Basis(Vector3.RIGHT, PI * 0.5 - 0.12), Vector3(s * 0.21, 0.15, -0.20))
		var was := m.xf
		m.xf = was * turn
		var line := [[0.0, 0.0], [0.13, 0.01], [0.19, 0.10], [0.185, 0.24], [0.155, 0.31], [0.185, 0.35], [0.15, 0.345], [0.13, 0.28], [0.0, 0.10]]
		m.surf(12, 8, func(u: float, v: float) -> Vector3:
			var i := roundi(v * 8.0)
			return Vector3(cos(u * TAU) * line[i][0], line[i][1], sin(u * TAU) * line[i][0]),
			func(_u: float, v: float, _p: Vector3) -> Color:
				return Color("4a3230") if v > 0.8 else (clay.lightened(0.30) if v > 0.55 else clay), true)
		m.xf = was
	m.part(3, "lay")
	m.tube([Vector3(-0.45, 0.02, -0.06), Vector3(-0.40, 0.36, -0.10), Vector3(-0.05, 0.55, -0.13), Vector3(0.36, 0.42, -0.08), Vector3(0.46, 0.03, -0.02)],
			[0.055, 0.045, 0.050, 0.040, 0.045], Color("c4b193"), 7, 12)
	m.part(4, "set")
	for p: Array in [[-0.34, 0.24, 0.055, "f4ead2"], [0.30, 0.28, 0.065, "e9a58f"], [0.02, 0.33, 0.045, "b8b2a6"]]:
		m.ball(Vector3(p[0], 0.05, p[1]), Vector3(p[2], p[2] * 0.7, p[2]), Color(p[3]), 7, 4)


## Big empty shells, for a small crab that has outgrown its own.
static func _shell_smooth(m: MeshKit) -> void:
	_big_shell(m, false)


static func _shell_ridged(m: MeshKit) -> void:
	_big_shell(m, true)


static func _big_shell(m: MeshKit, ridged: bool) -> void:
	m.part(1, "set")
	m.xf = Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0, 0.03, 0.02))
	var main := Color("e8b8a0") if ridged else Color("f3e2c4")
	var second := Color("b9654f") if ridged else Color("d99a6a")
	m.surf(16, 9, func(u: float, v: float) -> Vector3:
		var a := v * 2.0
		var r := 0.33 * sin(a) * (1.0 + (0.11 * (1.0 if roundi(u * 16.0) % 2 else -0.5) * smoothstep(0.1, 0.4, v) if ridged else 0.05 * sin(u * TAU + v * 13.0)))
		return Vector3(cos(u * TAU) * r, 0.16 + 0.26 * cos(a), sin(u * TAU) * r),
		func(u: float, v: float, _p: Vector3) -> Color:
			if ridged:
				return main if roundi(u * 16.0) % 2 else second
			return main.lerp(second, 0.5 + 0.5 * sin(u * TAU + v * 13.0)), true)
	m.surf(12, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.285 * v, 0.065, sin(u * TAU) * 0.285 * v), Color("5a3a38"), false, false)
	var lip := []
	for i in 13:
		lip.append(Vector3(cos(i / 12.0 * TAU) * 0.30, 0.055, sin(i / 12.0 * TAU) * 0.30))
	m.tube(lip, lip.map(func(_p: Vector3) -> float: return 0.024), Color("e9bd58") if not ridged else Color("fbeedd"), 5, 12)
	m.ball(Vector3(0.03, 0.42, 0), Vector3(0.07, 0.055, 0.07), second, 7, 4)
	m.xf = Transform3D.IDENTITY


static func _crate(m: MeshKit) -> void:
	m.box(Vector3(0, 0.32, 0), Vector3(0.74, 0.62, 0.74), WOOD)
	m.surf(8, 8, func(u: float, v: float) -> Vector3:
		var p := Vector2(u - 0.5, v - 0.5) * 1.1
		var edge := maxf(absf(p.x), absf(p.y))
		return Vector3(p.x * (0.95 if edge > 0.4 else 1.0), 0.68 - 0.34 * smoothstep(0.38, 0.55, edge), p.y), Color("d8cdb0"), false, false)
