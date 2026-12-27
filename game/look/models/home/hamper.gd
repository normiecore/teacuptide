extends RefCounted
## See FurnitureModels for what the constants here mean, and core/layered.gd for things made of other things.
## The hamper is drawn from what went into it: the colours of its cloth (core/weaving.gd), and two pieces off the wheel.

const HEIGHT := {"picnic_hamper": 0.80, "picnic_hamper_off": 0.41}
const UNDER := {"picnic_hamper": [0.40, 0.32, 0.85]}
const TOUCH := {"picnic_hamper": [Vector3(0, 0.26, 0), Vector3(0, 0.56, -0.26)]}
const MATTER := {"picnic_hamper": "cloth"}
const STARTS_OFF := {"picnic_hamper": true}

const CANE := Color("c99a5b")
const EDGE := Color("8a5c34")
const STRAP := Color("7a4a30")
const LONG := 0.335  ## Half its length, and
const DEEP := 0.225  ## half its depth, at the rim.
const RIM := 0.325
const FLOOR := 0.10  ## How high its lining lies.
const OPENS := deg_to_rad(108.0)
const PLAIN_CLOTH := ["pigface", "white"]  ## In its picture.
const WIDE := Vector2(1.42, 1.16)  ## The cloth on the ground.


static func own_look(thing: Dictionary) -> String:
	var parts := Layered.parts(thing).filter(func(p: Variant) -> bool: return p is Dictionary and p.get("id") is String).slice(0, 2)
	var woven := Weaving.tidy(thing.get("woven"))
	if parts.is_empty() and woven.is_empty():
		return ""
	return JSON.stringify({"woven": woven, "parts": parts.map(func(p: Dictionary) -> Dictionary: return {"id": p.id, "look": p.look if p.get("look") is Dictionary else {}})})


static func own_mesh(id: String, own: String) -> ArrayMesh:
	var from: Dictionary = JSON.parse_string(own)
	var m := MeshKit.new(hash("picnic_hamper") % 1000)
	_hamper(m, not id.ends_with("_off"), from.woven if not from.woven.is_empty() else PLAIN_CLOTH, from.parts)
	return Better.thinned(m.mesh())


static func _picnic_hamper(m: MeshKit) -> void: _hamper(m, true, PLAIN_CLOTH, [{"id": "clay_cup"}, {"id": "clay_plate"}])
static func _picnic_hamper_off(m: MeshKit) -> void: _hamper(m, false, PLAIN_CLOTH, [])


## The colours of a cloth from one side to the other. One colour gets a paler thread beside it, as everything woven does.
static func tones(woven: Array) -> Array:
	var out := woven.map(func(s: String) -> Color: return Pottery.colour(s))
	if out.size() == 1:
		out.append((out[0] as Color).lerp(HomeKit.CREAM, 0.62) if woven[0] != Pottery.WHITE else (out[0] as Color).darkened(0.16))
	return out


## A point round it: `a` in turns, and how far out it is each way. It is a box with round corners.
static func _round(a: float, y: float, out := 1.0) -> Vector3:
	var c := cos(a * TAU)
	var s := sin(a * TAU)
	return Vector3(signf(c) * pow(absf(c), 0.45) * LONG * out, y, signf(s) * pow(absf(s), 0.45) * DEEP * out)


static func _ring(m: MeshKit, y: float, out: float, thick: float, color: Color) -> void:
	m.tube(range(17).map(func(i: int) -> Vector3: return _round(i / 16.0, y, out)), range(17).map(func(_i: int) -> float: return thick), color, 4, 16)


static func _hamper(m: MeshKit, open: bool, woven: Array, dishes: Array) -> void:
	var colors := tones(woven)
	m.part(1, "shape")
	m.stuff = "wicker"
	m.surf(20, 3, func(u: float, v: float) -> Vector3: return _round(u, 0.012 + (RIM - 0.012) * v, 0.88 + 0.12 * v), func(u: float, v: float, _p: Vector3) -> Color:
		return CANE.lightened(0.05) if (roundi(u * 20.0) + roundi(v * 3.0)) % 2 else CANE.darkened(0.12), true)
	_ring(m, 0.026, 0.90, 0.016, EDGE)
	_ring(m, RIM, 1.0, 0.018, EDGE)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * LONG, 0.245, -0.075), Vector3(s * (LONG + 0.055), 0.285, -0.055), Vector3(s * (LONG + 0.055), 0.285, 0.055), Vector3(s * LONG, 0.245, 0.075)], [0.014, 0.015, 0.015, 0.014], EDGE, 4, 6)
	if open:
		m.part(2, "drape")
		m.stuff = "cloth"
		m.surf(20, 1, func(u: float, v: float) -> Vector3: return _round(u, lerpf(RIM + 0.012, FLOOR, v), 0.965 - 0.09 * v), func(u: float, _v: float, _p: Vector3) -> Color:
			return colors[roundi(u * 20.0) % 20 / 2 % colors.size()].darkened(0.10), true, false)
		m.surf(20, 1, func(u: float, v: float) -> Vector3: return _round(u, FLOOR, 0.875 * v), (colors[0] as Color).darkened(0.16), true, false)
		_end_of_cloth(m, colors, -0.25, 0.25, 0.165)
		m.part(3, "set")
		for i in mini(dishes.size(), 2):
			_dish(m, dishes[i], Vector3(-0.150 + 0.300 * i, FLOOR, 0.0))
	else:
		m.part(2, "drape")
		m.stuff = "cloth"
		_end_of_cloth(m, colors, 0.045, 0.255, 0.150)
	m.part(4, "lay")
	var hinge := Vector3(0, RIM + 0.016, -DEEP)
	m.xf = Transform3D(Basis(Vector3.RIGHT, -OPENS if open else 0.0), hinge)
	var lid := func(u: float, r: float, y: float) -> Vector3: return _round(u, y, r) + Vector3(0, 0, DEEP)
	m.stuff = "wicker"
	m.surf(20, 2, func(u: float, v: float) -> Vector3: return lid.call(u, 1.03 * (1.0 - v), 0.012 + 0.045 * (1.0 - pow(1.0 - v, 2.2))), func(u: float, v: float, _p: Vector3) -> Color:
		return CANE.lightened(0.07) if (roundi(u * 20.0) + roundi(v * 2.0)) % 2 else CANE.darkened(0.08), true)
	if open:
		m.stuff = "cloth"
		m.surf(20, 1, func(u: float, v: float) -> Vector3: return lid.call(u, 0.97 * v, 0.004), func(_u: float, v: float, _p: Vector3) -> Color: return (colors[-1] as Color).lerp(colors[0], 0.25 * v), true)
		m.stuff = "wicker"
	m.tube(range(17).map(func(i: int) -> Vector3: return lid.call(i / 16.0, 1.03, 0.010)), range(17).map(func(_i: int) -> float: return 0.015), EDGE, 4, 16)
	m.stuff = ""
	# The strap that holds it shut, and its button.
	m.tube([Vector3(-0.17, 0.052, DEEP * 1.55), Vector3(-0.17, 0.034, DEEP * 2.0 + 0.012), Vector3(-0.17, -0.030, DEEP * 2.0 + 0.026), Vector3(-0.17, -0.105, DEEP * 2.0 + 0.016)], [0.013, 0.014, 0.014, 0.011], STRAP, 4, 6)
	m.xf = Transform3D.IDENTITY
	m.stuff = "brass"
	m.ball(Vector3(-0.17, 0.232, DEEP + 0.014), Vector3(0.020, 0.020, 0.012), Color("c98a4a"), 6, 4)
	m.stuff = ""


## The cloth over its front edge, a stripe at a time so that they stay crisp, with a fringe of the last colour.
static func _end_of_cloth(m: MeshKit, colors: Array, from: float, to: float, long: float) -> void:
	var many := maxi(4, colors.size() * 2) if to - from > 0.3 else maxi(3, colors.size())
	var way := [Vector2(RIM + 0.014, DEEP * 0.90), Vector2(RIM + 0.034, DEEP + 0.004), Vector2(RIM - 0.010, DEEP + 0.034), Vector2(RIM - long * 0.6, DEEP + 0.024), Vector2(RIM - long, DEEP + 0.030)]
	for i in many:
		m.surf(1, 4, func(u: float, v: float) -> Vector3:
			var p: Vector2 = way[roundi(v * 4.0)]
			var x := lerpf(from, to, (i + u) / many)
			return Vector3(x, p.x - v * 0.012 * sin(x * 31.0), p.y + v * 0.008 * sin(x * 40.0 + 1.0)), colors[i % colors.size()], false, false)


## One of the player's own, as plain as it can be and still be that one: its shape, its glaze and its bands.
static func _dish(m: MeshKit, part: Dictionary, at: Vector3) -> void:
	var look: Dictionary = Pottery.tidy(part.look) if part.get("look") is Dictionary and part.look.has("rings") else Pottery.tidy(preload("res://look/models/home/craft.gd").usual(part.id))
	var is_plate: bool = part.id == "clay_plate"
	var line := Pottery.outline(look.rings, 5)
	var tall: float = line[-1].y
	var grows := minf(Pottery.GROWS, (0.150 if is_plate else 0.125) / Pottery.widest(look.rings))
	var coat := Color(Wares.all()[look.ware].coat) if look.has("ware") and look.ware != Wares.PLAIN and Wares.all().get(look.ware, {}).has("coat") else Pottery.colour(look.glaze)
	var shape := [[0.0, 0.0]]
	var paint := [coat]
	for k in line.size():
		var up := line[k].y / tall
		shape.append([line[k].y * (Pottery.FLAT if is_plate else 1.0), line[k].x])
		var here := coat
		for band: Array in look.bands:
			if absf(up - band[0]) <= 0.11:
				here = Pottery.colour(band[1])
		paint.append(here)
	var inside := line[-1].x - Pottery.WALL * 1.4
	shape.append_array([[shape[-1][0], inside], [shape[1][0] + 0.03, inside * 0.82], [shape[1][0] + 0.03, 0.0]])
	paint.append_array([coat.lightened(0.12), coat.darkened(0.12), coat.darkened(0.06)])
	m.stuff = "smooth"
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * grows), Vector3(at.x, maxf(at.y, RIM + 0.085 - tall * grows), at.z + 0.02))  # High enough to be seen over the edge.
	if is_plate:  # On its edge against the back, with its face to whoever looks in.
		m.xf = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(66.0)) * Basis.from_scale(Vector3.ONE * grows), at + Vector3(0, 0.185, -0.105))
	HomeKit.turned(m, Vector3.ZERO, shape, func(_u: float, v: float, _p: Vector3) -> Color: return paint[clampi(roundi(v * (paint.size() - 1)), 0, paint.size() - 1)], 12)
	if part.id == "clay_cup":
		var r := Pottery.wide_at(line, tall * 0.55)
		m.tube([Vector3(r, tall * 0.76, 0), Vector3(r + 0.062, tall * 0.70, 0), Vector3(r + 0.056, tall * 0.42, 0), Vector3(r - 0.004, tall * 0.32, 0)], [0.013, 0.014, 0.014, 0.012], coat, 4, 5)
	m.xf = Transform3D.IDENTITY


static var _spread := {}


## The open hamper and its cloth on the ground in front of it, in one mesh, so that the two cost no more than one to draw.
## The cloth follows the ground: `high` gives its height at a point in the hamper's own space, and `front` is how far off the
## middle of the cloth lies.
static func spread(thing: Dictionary, dye: String, high: Callable, front: float) -> Mesh:
	var woven := Weaving.tidy(thing.get("woven"))
	var key := "%s %s" % [dye, range(9).map(func(i: int) -> float: return snappedf(high.call((i % 3 - 1) * WIDE.x * 0.5, front + (i / 3 - 1) * WIDE.y * 0.5), 0.01))]
	if _spread.has(key):
		return _spread[key]
	var colors := tones(woven if not woven.is_empty() else PLAIN_CLOTH)
	var m := MeshKit.new(12)
	m.stuff = "cloth"
	var many := colors.size() * (4 if colors.size() < 3 else 2)
	for i in many:
		m.surf(1, 8, func(u: float, v: float) -> Vector3:
			var x := ((i + u) / many - 0.5) * WIDE.x
			var z := (v - 0.5) * WIDE.y
			var edge := smoothstep(0.40, 0.5, maxf(absf(x) / WIDE.x, absf(z) / WIDE.y))
			return Vector3(x, high.call(x, front + z) + 0.032 - 0.018 * edge + 0.007 * sin(x * 7.0 + z * 4.0) * (1.0 - edge), front + z + 0.012 * sin(x * 9.0)), colors[i % colors.size()], false, false)
	if _spread.size() > 20:
		_spread.clear()
	_spread[key] = ClothesModels.joined([ObjectModels.get_mesh("picnic_hamper", dye), m.mesh()])
	return _spread[key]
