class_name CoatModels
extends RefCounted
## Draws the looks in core/coat.gd. A roof of something else is another drawing ("cottage~5^thatch"), with an improved copy of its
## own like any other. Colours are laid over those, so there is nothing more to draw for them.

const MOST := 24  ## Looks kept at a time. Somebody trying them on goes through many.
const LIKE := {"roof": 0.10, "wall": 0.10, "door": 0.10, "cottage_wall": 0.022}  ## How near a colour has to be to count as that part. Window frames are nearly as white as the cottage.

static var _made := {}
static var _order: Array[String] = []
static var _cut := {}


## Whether this drawing has its own roof on.
static func is_roofed(drawn_as: String) -> bool:
	return drawn_as in ["hut", "cottage", "cottage~2", "cottage~5", "cottage~+5"]


## From here up it is roof, and no flowers.
static func _eaves(drawn_as: String) -> float:
	return 1.62 + (BuildModels.STOREY if drawn_as.ends_with("5") else 0.0)


static func _with_roof(drawn_as: String, roof: String, draw: Callable) -> Variant:
	BuildModels.roofed = roof
	var out: Variant = draw.call()
	BuildModels.roofed = ""
	return out


static func _other_roof(drawn_as: String, roof: String) -> bool:
	return is_roofed(drawn_as) and roof != Coat.USUAL[drawn_as.get_slice("~", 0)][0]


static func bare(drawn_as: String, roof: String) -> ArrayMesh:
	if not _other_roof(drawn_as, roof):
		return ObjectModels.get_mesh(drawn_as)
	var key := drawn_as + "^" + roof
	if not _cut.has(key):
		_cut[key] = _with_roof(drawn_as, roof, func() -> ArrayMesh:
			var m := MeshKit.new(hash(drawn_as) % 1000)
			ObjectModels.drawing(drawn_as).call(m)
			return m.mesh())
	return _cut[key]


static func get_mesh(drawn_as: String, skin: String) -> ArrayMesh:
	var key := drawn_as + skin
	if not _made.has(key):
		var id := drawn_as.get_slice("~", 0)
		var coat := Coat.read(id, skin)
		if coat.is_empty():  # Only marked out so far.
			return ObjectModels.get_mesh(drawn_as)
		_made[key] = _painted(bare(drawn_as, coat.roof), drawn_as, id, coat)
		_order.append(key)
		if _order.size() > MOST:
			_made.erase(_order.pop_front())
	return _made[key]


## The pieces it goes up in (ObjectModels.pieces), in this look.
static func pieces(drawn_as: String, skin: String) -> Array:
	var id := drawn_as.get_slice("~", 0)
	var coat := Coat.read(id, skin)
	var all: Array = ObjectModels.pieces(drawn_as) if not _other_roof(drawn_as, coat.roof) else _with_roof(drawn_as, coat.roof, func() -> Array: return ObjectModels._cut(drawn_as))
	return all.map(func(piece: Dictionary) -> Dictionary: return piece.merged({"mesh": _painted(piece.mesh, drawn_as, id, coat)}, true))


static func _painted(mesh: ArrayMesh, drawn_as: String, id: String, coat: Dictionary) -> ArrayMesh:
	var usual: Array = Coat.USUAL[id]
	var roofs: Array = []
	if is_roofed(drawn_as) and coat.tint != first_tint(id, coat.roof):
		roofs = [Color(Coat.TINTS[coat.roof][first_tint(id, coat.roof)]), Color(Coat.TINTS[coat.roof][coat.tint]), LIKE.roof]
	var walls: Array = [] if coat.wall == usual[2] else [Color(Coat.WALLS[id][usual[2]]), Color(Coat.WALLS[id][coat.wall]), LIKE.wall if id == "hut" else LIKE.cottage_wall]
	var doors: Array = [] if coat.door == usual[3] else [Color(Coat.DOORS[usual[3]]), Color(Coat.DOORS[coat.door]), LIKE.door]
	var mossy: Array = []  # A hut's own shingles have some with moss on them.
	if not roofs.is_empty() and drawn_as == "hut" and coat.roof == "shingle":
		mossy = [Color("a5674a").lerp(Color("7f9152"), 0.55), (roofs[1] as Color).lerp(Color("7f9152"), 0.3), LIKE.roof]
	if roofs.is_empty() and walls.is_empty() and doors.is_empty():
		return mesh
	var points: PackedVector3Array = Better.parts_of(mesh)[0][Mesh.ARRAY_VERTEX]
	var eaves := _eaves(drawn_as)
	return Better.repainted(mesh, func(colors: PackedColorArray) -> void:
		for i in colors.size():
			for each: Array in ([roofs, mossy, walls] if points[i].y > eaves else [walls, doors]):
				if each.is_empty():
					continue
				var c := colors[i]
				var from: Color = each[0]
				var top := maxf(c.r, maxf(c.g, c.b))
				var bright := maxf(from.r, maxf(from.g, from.b))
				if top > bright * (0.3 if points[i].y > eaves and each != walls else 0.62) and (Vector3(c.r, c.g, c.b) / top).distance_to(Vector3(from.r, from.g, from.b) / bright) < each[2]:
					var to: Color = each[1]
					var k := top / bright
					colors[i] = Color(minf(to.r * k, 1.0), minf(to.g * k, 1.0), minf(to.b * k, 1.0), c.a)
					break)


## The colour a roof is drawn in: the first of its kind.
static func first_tint(_id: String, roof: String) -> String:
	return Coat.TINTS[roof].keys()[0]


## Everything that needs an improved copy, for tests/collect.gd.
static func make_all() -> void:
	for id: String in Coat.USUAL:
		for drawn_as: String in (["hut"] if id == "hut" else ["cottage", "cottage~2", "cottage~5"]):
			for roof: String in Coat.ROOFS:
				bare(drawn_as, roof)


# --- The roofs ----------------------------------------------------------------------------------------------------------


## A roof over a house whose ridge runs along x: `long` is half its length, `deep` how far the eaves are from the middle, and
## `low` and `high` where the eaves and the ridge are.
static func roof(m: MeshKit, kind: String, long: float, deep: float, low: float, high: float) -> void:
	var tone := Color(Coat.TINTS[kind].values()[0])
	match kind:
		"tile":
			var n := roundi(long * 2.0 / 0.28) + 1
			for s: float in [-1.0, 1.0]:
				for row in 6:
					for i in n:
						var t := row / 6.0
						var x := lerpf(-long, long, i / float(n - 1))
						var y := lerpf(low, high, t)
						var z := s * lerpf(deep, deep * 0.15, t)
						m.tube([Vector3(x, y + 0.05, z + s * 0.10), Vector3(x, y + 0.20, z - s * 0.12)], [0.135, 0.125], m.vary(tone, 0.045), 7, 1)
			m.tube([Vector3(-long - 0.12, high + 0.14, 0), Vector3(long + 0.12, high + 0.14, 0)], [0.10, 0.10], tone.darkened(0.14), 8, 2)
		"shingle":
			var n := roundi(long * 2.0 / 0.29) + 1
			var steep := atan2(high - low, deep * 0.88)
			for s: float in [-1.0, 1.0]:
				for row in 6:
					for i in n:
						var t := row / 6.0
						m.box(Vector3(lerpf(-long, long, i / float(n - 1)) + 0.06 * (row % 2), lerpf(low, high, t) + 0.09, s * lerpf(deep + 0.02, deep * 0.12, t)), Vector3(0.275, 0.045, 0.34),
								m.vary(tone, 0.04), Vector3(s * steep, 0, 0), 0.010)
			m.tube([Vector3(-long - 0.14, high + 0.14, 0), Vector3(long + 0.14, high + 0.14, 0)], [0.07, 0.07], tone.darkened(0.22), 7, 2)
		_:
			var stuff: String = {"thatch": "thatch", "turf": "moss", "copper": "brass"}[kind]
			var thick: float = {"thatch": 0.17, "turf": 0.13, "copper": 0.03}[kind]
			var rows: int = {"thatch": 5, "turf": 3, "copper": 1}[kind]
			var wide := long + 0.10
			var n := roundi(wide * (6.0 if kind != "copper" else 3.0))
			var out := deep + 0.10
			var top := high + 0.13
			var slope := (top - low) / out
			m.stuff = stuff
			for s: float in [-1.0, 1.0]:
				for row in rows:
					var k0 := row / float(rows)
					var k1 := minf((row + (1.15 if rows > 1 else 1.0)) / rows, 1.03)
					# From the ridge down, over the edge and back in under it.
					m.surf(n, 4, func(u: float, v: float) -> Vector3:
						var k := lerpf(k0, k1, minf(v / 0.5, 1.0))
						var x := lerpf(-wide, wide, u if s > 0.0 else 1.0 - u)
						var lump := 0.016 * sin(x * 9.0 + row * 2.0) if kind != "copper" else 0.0
						var down := 0.0 if v <= 0.5 else thick if v <= 0.75 else thick * 1.05
						var back := 0.0 if v <= 0.75 else 0.12
						return Vector3(x, top - k * (top - low) + thick + lump - down + back * slope, s * (k * out - back)),
						func(u: float, v: float, _p: Vector3) -> Color:
							var c := m.vary(tone, 0.05 if kind != "copper" else 0.02)
							return c.darkened(0.16 if v > 0.5 else 0.05 * float(roundi(u * n) % 2)), false, false)
				# The cut ends, which show what it is laid on.
				for e: float in [-1.0, 1.0]:
					var a := Vector3(e * wide, top, 0)
					var b := Vector3(e * wide, low, s * out)
					m.quad(a, b, b + Vector3(0, thick, 0), a + Vector3(0, thick, 0), tone.darkened(0.14), a - Vector3(e, 0, 0))
			if kind == "copper":  # Folded seams, where one sheet meets the next.
				for s: float in [-1.0, 1.0]:
					for i in n + 1:
						var x := lerpf(-wide + 0.02, wide - 0.02, i / float(n))
						m.stick(Vector3(x, top + thick + 0.012, 0), Vector3(x, low + thick + 0.012, s * out), 0.018, tone.darkened(0.08), 4)
			m.tube([Vector3(-wide - 0.02, top + thick * 0.9, 0), Vector3(0, top + thick * 0.9 - 0.01, 0), Vector3(wide + 0.02, top + thick * 0.9, 0)], [0.09, 0.09, 0.09] if kind != "copper" else [0.045, 0.045, 0.045], tone.darkened(0.12), 7, 3)
			m.stuff = ""
