extends RefCounted
## Making your own: a bench, an easel, a loom and a potter's wheel, and what comes off them. See FurnitureModels for what
## these constants mean.

const HEIGHT := {"workbench": 1.02, "easel": 1.52, "loom": 1.50, "potters_wheel": 0.58, "clay_pot": 0.26, "clay_vase": 0.50, "bouquet": 0.79, "clay_bowl": 0.28, "clay_plate": 0.08, "clay_nest": 0.36, "clay_cup": 0.19, "clay_jug": 0.45, "clay_jar": 0.53, "clay_teapot": 0.35, "clay_tile": 0.05, "clay_great_jar": 0.98, "clay_fountain": 0.82, "painting": 0.86, "small_woven_rug": 0.05, "large_woven_rug": 0.05, "woven_rug": 0.06}
const SEATS := {
	"small_woven_rug": [[Vector3(0, -0.23, 0), 0.0, "floor"]], "large_woven_rug": [[Vector3(0, -0.23, 0), 0.0, "floor"]], "potters_wheel": [[Vector3(-0.66, 0.155, 0), PI * 0.5, "sit"]],
	"woven_rug": [[Vector3(0, -0.23, 0), 0.0, "floor"]],  # Measured from the middle of whichever tile of it they sit on.
}
const UNDER := {"small_woven_rug": [], "large_woven_rug": [], "workbench": [[-0.74, 0, 0.22, 0.42, 0.7], [0.74, 0, 0.22, 0.42, 0.7], [0, 0, 0.8, 0.34, 0.45]], "easel": [0.42, 0.40, 0.55], "loom": [[-0.72, 0, 0.20, 0.42, 0.7], [0.72, 0, 0.20, 0.42, 0.7], [0, 0.05, 0.7, 0.26, 0.4]],
	"potters_wheel": [[-0.66, 0, 0.30, 0.30, 0.8], [0.18, 0, 0.44, 0.42, 0.75], [0.74, 0, 0.22, 0.26, 0.7]], "clay_pot": [0.36, 0.36, 0.85], "clay_vase": [0.30, 0.30, 0.85], "bouquet": [0.20, 0.20, 0.7], "clay_bowl": [0.34, 0.34, 0.85], "clay_plate": [0.35, 0.35, 0.7], "clay_nest": [0.42, 0.42, 0.85], "clay_cup": [0.18, 0.15, 0.7], "clay_jug": [0.30, 0.27, 0.8], "clay_jar": [0.33, 0.33, 0.85], "clay_teapot": [0.36, 0.28, 0.8], "clay_tile": [0.62, 0.62, 0.35], "clay_great_jar": [0.46, 0.46, 0.9], "clay_fountain": [0.72, 0.72, 0.85], "painting": [0.36, 0.24, 0.6], "woven_rug": []}
const TOUCH := {"workbench": [Vector3(-0.5, 0.8, 0), Vector3(0.5, 0.8, 0)], "loom": [Vector3(-0.4, 0.8, 0), Vector3(0.4, 0.8, 0), Vector3(0, 0.4, 0.1)],
	"potters_wheel": [Vector3(-0.56, 0.4, 0), Vector3(0.18, 0.6, 0), Vector3(0.74, 0.5, 0)], "clay_pot": [Vector3(0, 0.22, 0)], "clay_vase": [Vector3(0, 0.3, 0)], "bouquet": [Vector3(0, 0.35, 0), Vector3(0, 0.55, 0)], "clay_bowl": [Vector3(0, 0.18, 0)], "clay_plate": [Vector3(0, 0.06, 0)], "clay_nest": [Vector3(0, 0.22, 0)],
	"clay_cup": [Vector3(0, 0.08, 0)], "clay_jug": [Vector3(0, 0.2, 0)], "clay_jar": [Vector3(0, 0.22, 0)], "clay_teapot": [Vector3(0, 0.16, 0)], "clay_great_jar": [Vector3(0, 0.3, 0), Vector3(0, 0.75, 0)], "clay_fountain": [Vector3(0, 0.35, 0), Vector3(0.45, 0.35, 0), Vector3(-0.45, 0.35, 0), Vector3(0, 0.75, 0)]}
const PAINT := {"workbench": HomeKit.CORAL, "easel": HomeKit.SEA, "potters_wheel": HomeKit.SEA}
const MOVES := {"potters_wheel": {"head": Vector3(0.18, 0, 0)}, "loom": {"shuttle": Vector3(0.52, 0.42, 0.20)}}
const MATTER := {"small_woven_rug": "cloth", "large_woven_rug": "cloth", "workbench": "wood", "easel": "wood", "loom": "wood", "potters_wheel": "stone", "clay_pot": "stone", "clay_vase": "stone", "bouquet": "cloth", "clay_bowl": "stone", "clay_plate": "stone", "clay_nest": "stone", "clay_cup": "stone", "clay_jug": "stone", "clay_jar": "stone", "clay_teapot": "stone", "clay_tile": "stone", "clay_great_jar": "stone", "clay_fountain": "stone", "painting": "wood", "woven_rug": "cloth"}
const WATER := {"clay_fountain": 0.80}  ## In its small bowl, which is where a frog would sit.
const OFF_THE_WHEEL := ["clay_pot", "clay_vase", "clay_bowl", "clay_plate", "clay_nest", "clay_cup", "clay_jug", "clay_jar", "clay_teapot", "clay_tile", "clay_great_jar", "clay_fountain", Bouquets.ID]  ## And a bouquet, which is drawn from its look as they are.

const HEAD := Vector3(0.18, 0.565, 0)  ## The middle of the wheel, where the clay sits.
const BENCH := Vector3(-0.16, 0.805, -0.02)  ## Where on the workbench something is made.
const SOME_VASE := {"rings": [[0.0, 0.100], [0.040, 0.142], [0.084, 0.164], [0.130, 0.158], [0.180, 0.126], [0.232, 0.096], [0.282, 0.084], [0.324, 0.100]], "glaze": "white", "bands": [[0.36, "coast_rosemary"]]}
const RUGS := {"woven_rug": Vector2(0.90, 0.80), "small_woven_rug": Vector2(0.405, 0.405), "large_woven_rug": Vector2(1.38, 1.28)}  ## Half of how long and wide each is.
const SOME_STRIPES := ["ginger", "white", "sea_daisy"]  ## The rug in its picture.

static var sim: Sim  ## Whose paintings are hung where no home is given: in the hand and in the satchel.


# --- What is one of a kind ----------------------------------------------------------------------------------------


static func own_look(thing: Dictionary) -> String:
	var look: Variant = thing.get("look")
	if look is Dictionary and not look.is_empty():
		if thing.id in OFF_THE_WHEEL:
			return JSON.stringify(look)
		match thing.id:
			"woven_rug", "small_woven_rug", "large_woven_rug": return ",".join(stripes_of(look))
			"painting": return "%s %s" % [look.get("painting", ""), "hung" if look.get("hung", false) else "stood"]
	return ""


## A painting with only `part` of its dabs on, from 0 to 1. Every dab is two triangles, and they go on here and there.
static func begun(of: Sim, id: String, part: float) -> ArrayMesh:
	var whole := Paintings.mesh(of, id, CANVAS.x, CANVAS.y)
	if part >= 1.0:
		return whole
	var arrays := whole.surface_get_arrays(0)
	var tris: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var dabs := range(tris.size() / 6)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in range(dabs.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var was: int = dabs[i]
		dabs[i] = dabs[j]
		dabs[j] = was
	var some := PackedInt32Array()
	for i in maxi(1, int(dabs.size() * part)):
		some.append_array(tris.slice(dabs[i] * 6, dabs[i] * 6 + 6))
	arrays[Mesh.ARRAY_INDEX] = some
	return Better.build(arrays, {})


static func own_mesh(id: String, own: String) -> ArrayMesh:
	if id in OFF_THE_WHEEL:
		return PotteryModels.made(id, JSON.parse_string(own))
	match id:
		"woven_rug", "small_woven_rug", "large_woven_rug":
			var m := MeshKit.new(4)
			_rug(m, own.split(","), RUGS[id])
			return m.mesh()
	return _with_picture(own.get_slice(" ", 0), own.ends_with("hung"))


static func room(thing: Dictionary) -> Vector2:
	match thing.id:
		"clay_pot": return Pottery.room(thing.get("look"))
		"clay_great_jar": return Pottery.room(shape_of(thing), PotteryModels.grows_of(thing.id))
	return Vector2(0, 1)


const GLAZED := {"clay_great_jar": "", "clay_teapot": "coast_rosemary", "clay_jar": "beach_glory", "clay_jug": "sea_daisy"}  ## The later pieces as they are in their pictures, and one with nothing of its own.
const BANDED := {"clay_cup": [[0.5, "pigface"]], "clay_great_jar": [[0.7, "white"]]}


static func usual(id: String) -> Dictionary:
	return {"rings": Pottery.form(Pottery.made_as(id)), "glaze": GLAZED.get(id, "white"), "bands": BANDED.get(id, [])}


## What is saved about how it was made, or the usual one.
static func shape_of(thing: Dictionary) -> Dictionary:
	return thing.look if thing.get("look") is Dictionary and thing.look.has("rings") else usual(thing.id)


## Only colours there are, and no more than fit.
static func stripes_of(look: Variant) -> Array:
	var from: Variant = look.get("stripes") if look is Dictionary else null
	return from.filter(func(s: Variant) -> bool: return s is String and (s == Pottery.WHITE or Wardrobe.dyes().has(s))).slice(0, 5) if from is Array else []


static func state(thing: Dictionary, of: Sim) -> String:
	if thing.id == "clay_nest":
		return Blankets.code_on(of, int(thing.get("uid", 0)))
	return str(thing.get("look", "")) if thing.id in ["potters_wheel", "loom", "easel"] else ""


static func dress(node: Node3D, thing: Dictionary, look: Look, of: Sim) -> void:
	if thing.id == "clay_nest":
		BlanketModels.dress(node, thing, look, of)
	if thing.id == ClayThings.FOUNTAIN:
		_let_it_run(node, thing, look)
	var own: Variant = thing.get("look")
	if not own is Dictionary:
		return
	match thing.id:
		"potters_wheel":
			if own.has("clay"):
				var clay := Pottery.tidy(own.clay)
				var part := look.put_mesh(PotteryModels.draw(clay.rings, clay.glaze, clay.bands, {"open": float(own.get("open", 1.0))}), node.get_node("head"), Vector3(0, HEAD.y, 0))
				part.name = "clay"
		"loom":
			if not stripes_of(own).is_empty():
				var cloth := look.put_mesh(on_loom(stripes_of(own), 1.0), node)
				cloth.name = "cloth"
		"easel":
			if own.has("painting"):
				var picture := look.put_mesh(Paintings.mesh(of, own.painting, CANVAS.x, CANVAS.y), node)
				picture.transform = canvas()
				picture.name = "picture"


# --- The bench ----------------------------------------------------------------------------------------------------


## A thick top on heavy legs, a vice at one end, and a boat that has been nearly finished for a while.
static func _workbench(m: MeshKit) -> void:
	var top := 0.76
	m.part(1, "post")
	for x: float in [-0.76, 0.76]:
		for z: float in [-0.25, 0.25]:
			m.tube([Vector3(x * 1.04, 0, z * 1.12), Vector3(x, top - 0.04, z)], [0.066, 0.058], m.vary(HomeKit.DARK_WOOD), 9, 2)
	m.part(2, "lay")
	for z: float in [-0.27, 0.27]:
		HomeKit.plank(m, Vector3(-0.76, 0.24, z), Vector3(0.76, 0.24, z), 0.05, 0.09, HomeKit.DARK_WOOD)
	HomeKit.boards(m, Vector3(0, 0.29, 0), Vector2(1.44, 0.50), 4, 0.03, HomeKit.WOOD)
	m.part(3, "lay")
	for i in 3:
		var z := -0.24 + i * 0.24
		m.surf(12, 14, func(u: float, v: float) -> Vector3:  # Planks with soft edges.
			var a := u * TAU
			var k := pow(pow(absf(cos(a)), 6.0) + pow(absf(sin(a)), 6.0), -1.0 / 6.0)
			var end := 1.0 if v > 0.02 and v < 0.98 else 0.0
			v = clampf((v - 1.0 / 14.0) / (12.0 / 14.0), 0.0, 1.0)
			return Vector3(lerpf(-0.92, 0.92, v) + 0.012 * sin(i * 3.0), top + 0.045 * k * sin(a) * end, z + 0.112 * k * cos(a) * end), m.vary(Color("d8b985"), 0.03), true)
	m.part(4, "hang")  # The vice: a jaw, a brass screw and its bar.
	m.box(Vector3(-0.62, top - 0.05, 0.395), Vector3(0.30, 0.17, 0.05), HomeKit.CORAL, Vector3.ZERO, 0.006)
	m.tube([Vector3(-0.62, top - 0.07, 0.36), Vector3(-0.62, top - 0.07, 0.475)], [0.026, 0.026], HomeKit.BRASS, 9, 1)
	m.stick(Vector3(-0.73, top - 0.07, 0.468), Vector3(-0.51, top - 0.07, 0.468), 0.013, HomeKit.IRON, 6)
	m.part(5, "hang")  # The boat, on its side in a cradle of shavings.
	var hull := Vector3(0.34, top + 0.055, 0.02)
	m.surf(16, 9, func(u: float, v: float) -> Vector3:
		var x := lerpf(-0.27, 0.27, u)
		var beam := 0.105 * pow(maxf(0.0, 1.0 - pow(absf(u - 0.45) / 0.56, 2.4)), 0.7) + 0.004
		var a := lerpf(-PI * 0.5, PI * 0.5, v)
		return hull + Vector3(x, 0.10 - cos(a) * 0.10 * (0.55 + 0.45 * beam / 0.109) + 0.035 * pow(absf(u - 0.5) * 2.0, 3.0), sin(a) * beam), HomeKit.CORAL, false, true)
	m.surf(16, 3, func(u: float, v: float) -> Vector3:
		var beam := 0.105 * pow(maxf(0.0, 1.0 - pow(absf(u - 0.45) / 0.56, 2.4)), 0.7) + 0.004
		return hull + Vector3(lerpf(-0.26, 0.26, u), 0.088 + 0.035 * pow(absf(u - 0.5) * 2.0, 3.0), (v - 0.5) * 2.0 * beam), HomeKit.WOOD, false, false)
	m.stick(hull + Vector3(-0.03, 0.08, 0), hull + Vector3(-0.03, 0.29, 0), 0.010, HomeKit.DARK_WOOD, 6)
	m.quad(hull + Vector3(-0.015, 0.12, 0.004), hull + Vector3(0.16, 0.12, 0.012), hull + Vector3(-0.015, 0.275, 0.004), hull + Vector3(-0.015, 0.275, 0.004), HomeKit.CREAM, hull + Vector3(0, 0.1, -1))
	for i in 7:
		var a := i * 2.4
		m.ball(Vector3(0.34 + cos(a) * 0.24, top + 0.052, 0.02 + sin(a) * 0.15), Vector3(0.036, 0.014, 0.026), m.vary(Color("f3dfb2"), 0.04), 6, 4)
	m.part(6, "hang")  # A mallet on the shelf below, out of the way of whatever is being made, and a pot of pencils and brushes.
	m.stick(Vector3(-0.34, 0.375, 0.16), Vector3(-0.02, 0.365, 0.03), 0.018, HomeKit.PALE_WOOD, 7)
	m.tube([Vector3(-0.375, 0.375, 0.085), Vector3(-0.31, 0.375, 0.245)], [0.062, 0.062], HomeKit.DARK_WOOD, 12, 1)
	HomeKit.turned(m, Vector3(-0.74, top + 0.045, -0.20), [[0.0, 0.05], [0.01, 0.062], [0.12, 0.066], [0.115, 0.054], [0.03, 0.05], [0.03, 0.0]], HomeKit.SEA, 12)
	for i in 4:
		var a := i * 1.7
		var to := Vector3(-0.74 + cos(a) * 0.055, top + 0.23 + 0.02 * (i % 2), -0.20 + sin(a) * 0.055)
		m.stick(Vector3(-0.74 + cos(a) * 0.02, top + 0.09, -0.20 + sin(a) * 0.02), to, 0.010, [HomeKit.GOLD, HomeKit.PALE_WOOD, HomeKit.LEAF, HomeKit.DARK_WOOD][i], 6)
		m.ball(to, Vector3(0.013, 0.022, 0.013), [HomeKit.IRON, HomeKit.CORAL, HomeKit.IRON, HomeKit.CREAM][i], 6, 4)
	m.part(7, "lay")  # What is left over, underneath.
	for i in 5:
		m.tube([Vector3(-0.55 + 0.01 * i, 0.35 + 0.075 * (i / 3), -0.16 + 0.115 * (i % 3) + 0.05 * (i / 3)), Vector3(0.16 - 0.05 * i, 0.35 + 0.075 * (i / 3), -0.14 + 0.115 * (i % 3) + 0.05 * (i / 3))], [0.044, 0.038], m.vary(HomeKit.PALE_WOOD, 0.07), 8, 1)
	HomeKit.turned(m, Vector3(0.46, 0.305, 0.0), [[0.0, 0.12], [0.02, 0.15], [0.17, 0.165], [0.19, 0.175], [0.18, 0.15], [0.12, 0.145], [0.13, 0.0]], Color("caa66a"), 14)


# --- The easel ----------------------------------------------------------------------------------------------------


const CANVAS := Vector2(0.76, 0.57)


## Where the middle of the picture is, leaning back a little.
static func canvas() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -0.17), Vector3(0, 0.985, 0.140))


static func _easel(m: MeshKit) -> void:
	m.part(1, "post")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.37, 0, 0.27), Vector3(s * 0.085, 1.44, -0.035)], [0.034, 0.028], m.vary(HomeKit.WOOD), 8, 2)
	m.part(2, "post")
	m.tube([Vector3(0, 0, -0.42), Vector3(0, 1.40, -0.06)], [0.032, 0.027], HomeKit.DARK_WOOD, 8, 2)
	m.ball(Vector3(0, 1.43, -0.045), Vector3(0.125, 0.045, 0.05), HomeKit.DARK_WOOD, 10, 6)
	m.part(3, "lay")
	m.box(Vector3(0, 0.665, 0.195), Vector3(0.86, 0.045, 0.17), HomeKit.WOOD, Vector3.ZERO, 0.006)
	m.box(Vector3(0, 0.695, 0.275), Vector3(0.86, 0.03, 0.02), HomeKit.DARK_WOOD, Vector3.ZERO, 0.004)
	m.part(4, "drape")  # The canvas, on its stretcher.
	m.xf = canvas()
	m.glow = -2.6
	m.box(Vector3(0, 0, -0.022), Vector3(CANVAS.x + 0.03, CANVAS.y + 0.03, 0.036), Color("fbf3e0"), Vector3.ZERO, 0.003)
	m.glow = 0.0
	m.xf = Transform3D.IDENTITY
	m.box(Vector3(0, 1.295, 0.055), Vector3(0.11, 0.06, 0.13), HomeKit.DARK_WOOD, Vector3(-0.17, 0, 0), 0.005)
	m.part(5, "hang")  # Pots of colour on the ledge, and a brush across two of them.
	var paints := [HomeKit.SEA, HomeKit.CORAL, HomeKit.GOLD, HomeKit.LEAF]
	for i in 4:
		var at := Vector3(-0.33 + i * 0.105 + (0.34 if i > 1 else 0.0), 0.688, 0.232)
		HomeKit.turned(m, at, [[0.0, 0.032], [0.008, 0.040], [0.052, 0.042], [0.050, 0.034], [0.046, 0.0]], HomeKit.CREAM, 10)
		m.ball(at + Vector3(0, 0.049, 0), Vector3(0.036, 0.013, 0.036), paints[i], 9, 4)
	m.part(6, "hang")  # A rag that has cleaned a good many brushes.
	m.surf(8, 8, func(u: float, v: float) -> Vector3:
		return Vector3(0.355 + 0.10 * (u - 0.5) * (1.0 - 0.3 * v), 0.65 - 0.22 * v, 0.290 + 0.014 * sin(u * 9.0) * (0.3 + v) - 0.02 * v), func(u: float, v: float, _p: Vector3) -> Color:
			return paints[int(u * 2.9 + v * 2.0) % 4] if sin(u * 11.0) * sin(v * 9.0 + 1.0) > 0.45 else HomeKit.CANVAS, false, false)


# --- A painting ---------------------------------------------------------------------------------------------------


static func _painting(m: MeshKit) -> void:
	_frame(m, false)
	m.part(3, "drape")  # Until there is a real one: the sea, an island and the sun.
	m.xf = _stands()
	m.glow = -2.6
	for p: Array in [[0.0, 0.135, 0.70, 0.26, "a9cfd6", 0.0], [0.0, -0.055, 0.70, 0.13, "3f74a8", 0.0], [0.0, -0.19, 0.70, 0.15, "e6cf95", 0.0], [0.05, -0.105, 0.60, 0.035, "f4ead6", -0.05], [-0.12, -0.03, 0.22, 0.018, "8fbcd0", 0.0], [0.14, -0.06, 0.16, 0.014, "8fbcd0", 0.0]]:
		m.box(Vector3(p[0], p[1], -0.004 if p[2] > 0.65 else 0.001), Vector3(p[2], p[3], 0.006), Color(p[4]), Vector3(0, 0, p[5]), 0.002)
	m.ball(Vector3(0.17, 0.15, 0.0), Vector3(0.058, 0.058, 0.008), HomeKit.CORAL, 12, 4)
	m.ball(Vector3(-0.16, 0.012, 0.0), Vector3(0.15, 0.065, 0.007), Color("6b9450"), 14, 6)
	m.glow = 0.0
	m.xf = Transform3D.IDENTITY


## The frame, leaning on a peg behind it or hung from a cord between two posts.
static func _frame(m: MeshKit, hung: bool) -> void:
	var wide := 0.74
	var tall := 0.57
	m.part(1, "lay")
	m.xf = _hangs() if hung else _stands()
	m.box(Vector3(0, 0, -0.02), Vector3(wide - 0.02, tall - 0.02, 0.03), Color("fbf3e0"), Vector3.ZERO, 0.002)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(-wide * 0.5, s * tall * 0.5, 0), Vector3(wide * 0.5, s * tall * 0.5, 0)], [0.030, 0.030], HomeKit.GOLD, 8, 1)
		m.tube([Vector3(s * wide * 0.5, -tall * 0.5, 0), Vector3(s * wide * 0.5, tall * 0.5, 0)], [0.030, 0.030], HomeKit.GOLD, 8, 1)
		for t: float in [-1.0, 1.0]:
			m.ball(Vector3(s * wide * 0.5, t * tall * 0.5, 0.004), 0.040, HomeKit.GOLD.lightened(0.12), 8, 6)
	m.xf = Transform3D.IDENTITY
	m.part(2, "lay")
	if hung:
		for s: float in [-1.0, 1.0]:
			m.stick(Vector3(s * 0.445, 0, -0.02), Vector3(s * 0.43, 1.22, -0.02), 0.030, HomeKit.WOOD, 8)
			m.ball(Vector3(s * 0.43, 1.235, -0.02), 0.042, HomeKit.DARK_WOOD, 8, 6)
			m.tube([Vector3(s * 0.43, 1.15, -0.02), Vector3(s * 0.33, 1.07, 0.0), Vector3(s * 0.27, 0.985, 0.012)], [0.010, 0.010, 0.010], HomeKit.ROPE, 5, 4)
		m.stick(Vector3(-0.44, 1.17, -0.02), Vector3(0.44, 1.17, -0.02), 0.024, HomeKit.WOOD, 7)
	else:
		for s: float in [-1.0, 1.0]:
			m.tube([Vector3(s * 0.24, 0.015, 0.20), Vector3(s * 0.24, 0.10, 0.12), Vector3(s * 0.24, 0.16, -0.08), Vector3(s * 0.20, 0.02, -0.26)], [0.026, 0.026, 0.026, 0.024], HomeKit.DARK_WOOD, 7, 8)
			m.ball(Vector3(s * 0.24, 0.13, 0.215), 0.030, HomeKit.DARK_WOOD, 7, 5)
			m.stick(Vector3(s * 0.24, 0.02, 0.195), Vector3(s * 0.24, 0.13, 0.215), 0.022, HomeKit.DARK_WOOD, 6)
		m.stick(Vector3(-0.24, 0.12, 0.10), Vector3(0.24, 0.12, 0.10), 0.022, HomeKit.DARK_WOOD, 6)


static func _stands() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 0.475, 0.065))


static func _hangs() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -0.03), Vector3(0, 0.70, 0.03))


static func _with_picture(id: String, hung: bool) -> ArrayMesh:
	var m := MeshKit.new(4)
	_frame(m, hung)
	return ClothesModels.joined([m.mesh(), _moved(Paintings.mesh(sim, id, 0.70, 0.53), _hangs() if hung else _stands())])


static func _moved(mesh: Mesh, to: Transform3D) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	a[Mesh.ARRAY_VERTEX] = to * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	a[Mesh.ARRAY_NORMAL] = Transform3D(to.basis, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	return Better.build(a, {})


# --- The loom -----------------------------------------------------------------------------------------------------


const WEB := Rect2(-0.56, 0.24, 1.12, 1.0)  ## Across and up the loom, where the cloth is made.


## A point on the slope of the threads.
static func _on_web(x: float, y: float, off := 0.0) -> Vector3:
	return Vector3(x, y, lerpf(0.20, -0.13, (y - 0.2) / 1.2) + off)


static func _loom(m: MeshKit) -> void:
	m.part(1, "post")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.74, 0, 0.27), Vector3(s * 0.74, 1.46, -0.16)], [0.056, 0.046], m.vary(HomeKit.WOOD), 9, 3)
		m.ball(Vector3(s * 0.74, 1.465, -0.16), 0.060, HomeKit.CORAL, 9, 6)
		m.tube([Vector3(s * 0.74, 0, -0.40), Vector3(s * 0.74, 1.12, -0.07)], [0.046, 0.040], HomeKit.DARK_WOOD, 8, 2)
		m.stick(Vector3(s * 0.74, 0.16, 0.22), Vector3(s * 0.74, 0.16, -0.35), 0.032, HomeKit.DARK_WOOD, 7)
	m.part(2, "lay")
	m.tube([Vector3(-0.84, 0.19, 0.215), Vector3(0.84, 0.19, 0.215)], [0.058, 0.058], HomeKit.DARK_WOOD, 10, 2)
	m.part(3, "lay")
	m.tube([Vector3(-0.86, 1.31, -0.125), Vector3(0.86, 1.31, -0.125)], [0.058, 0.058], HomeKit.DARK_WOOD, 10, 2)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.87, 1.31, -0.125), Vector3(0.03, 0.072, 0.072), HomeKit.GOLD, 9, 6)
		m.ball(Vector3(s * 0.85, 0.19, 0.215), Vector3(0.03, 0.072, 0.072), HomeKit.GOLD, 9, 6)
	m.part(4, "rope")  # The warp, wound over both beams.
	m.glow = -2.55  # No specks: they are bigger than the thread.
	for i in 20:
		var x := lerpf(WEB.position.x + 0.02, WEB.end.x - 0.02, i / 19.0)
		var top := _on_web(x, 1.36, 0.02)
		var low := _on_web(x, 0.19, 0.055)
		for z: float in [0.0, -0.10]:  # Seen from both sides.
			m.surf(1, 1, func(u: float, v: float) -> Vector3: return low.lerp(top, v) + Vector3((u - 0.5) * 0.017, 0, z * 1.05), HomeKit.CREAM, false, false)
	m.glow = 0.0
	m.part(5, "lay")  # The rod that parts the threads.
	m.stick(_on_web(-0.66, 1.18, 0.055), _on_web(0.66, 1.18, 0.055), 0.024, HomeKit.WOOD, 8)
	m.part(6, "hang")  # Balls of wool in a basket at one side.
	HomeKit.turned(m, Vector3(0.40, 0.0, 0.345), [[0.0, 0.10], [0.02, 0.125], [0.12, 0.140], [0.14, 0.148], [0.13, 0.125], [0.08, 0.0]], Color("caa66a"), 14)
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var at := Vector3(0.40 + cos(a) * 0.062, 0.155, 0.345 + sin(a) * 0.055)
		m.ball(at, 0.066, [HomeKit.CORAL, HomeKit.SEA, HomeKit.GOLD][i], 9, 7)


static func _loom__shuttle(m: MeshKit) -> void:
	var at: Vector3 = MOVES.loom.shuttle
	m.surf(12, 8, func(u: float, v: float) -> Vector3:
		var r := 0.040 * pow(sin(v * PI), 0.7)
		return at + Vector3((v - 0.5) * 0.27, cos(u * TAU) * r * 0.75, sin(u * TAU) * r), HomeKit.DARK_WOOD, true)
	m.ball(at + Vector3(0, 0.010, 0.022), Vector3(0.062, 0.026, 0.026), HomeKit.CREAM, 9, 5)


const ROWS_EACH := 6  ## Rows of thread in each stripe on the loom.


## The cloth as far as it has been woven: whole stripes from the bottom, and `last` of the newest, from 0 to 1.
static func on_loom(stripes: Array, last: float) -> ArrayMesh:
	var m := MeshKit.new(3)
	m.glow = -2.6
	var each := WEB.size.y * 0.86 / 5.0
	for k in stripes.size():
		var color := Pottery.colour(stripes[k])
		var done := roundi(ROWS_EACH * (last if k == stripes.size() - 1 else 1.0))
		for row in done:
			var y := WEB.position.y + 0.02 + (k + row / float(ROWS_EACH)) * each
			var high := each / ROWS_EACH
			var shade := m.vary(color, 0.025)
			m.surf(20, 3, func(u: float, v: float) -> Vector3:  # One thread, over and under.
				var x := lerpf(WEB.position.x, WEB.end.x, u)
				return _on_web(x, y + v * high, 0.056 + 0.020 * sin(v * PI) + 0.004 * sin(u * 60.0 + row * PI)), func(_u: float, v: float, _p: Vector3) -> Color:
					return shade.darkened(0.22 * pow(absf(v - 0.5) * 2.0, 2.0)), false, false)
	if m.points.is_empty():  # Nothing yet, but something has to be there to change.
		m.ball(Vector3(0, 0.19, 0.2), 0.001, HomeKit.CREAM, 3, 2)
	return m.mesh()


# --- The rug ------------------------------------------------------------------------------------------------------


static func _woven_rug(m: MeshKit) -> void:
	_rug(m, SOME_STRIPES, RUGS.woven_rug)


static func _small_woven_rug(m: MeshKit) -> void:
	_rug(m, SOME_STRIPES, RUGS.small_woven_rug)


static func _large_woven_rug(m: MeshKit) -> void:
	_rug(m, SOME_STRIPES, RUGS.large_woven_rug)


## The stripes in the order they were laid, and back again from the middle, so whatever is chosen comes out even.
static func _rug(m: MeshKit, stripes: Array, half: Vector2) -> void:
	var bands := stripes.duplicate()
	var again := stripes.duplicate()
	again.reverse()
	if stripes.size() == 2:
		bands += stripes + [stripes[0]]
	else:
		bands += again.slice(1)
	if bands.is_empty():
		bands = [Pottery.WHITE]
	m.part(1, "rope")
	m.glow = -2.6
	var each := half.x * 2.0 / bands.size()
	for k in bands.size():  # Each stripe is some rows of thread, and a thin pale line lies between two of them.
		var color := Pottery.colour(bands[k])
		var pale := color.lerp(Color("fff4dc"), 0.75) if bands[k] != Pottery.WHITE else Color("cbb98f")
		var rows := maxi(3, roundi(each / (0.065 if half.x < 1.0 else 0.11)))  # A large one is woven from thicker threads.
		for row in rows:
			var x0 := -half.x + each * (k + row / float(rows))
			var x1 := x0 + each / rows
			var shade := m.vary(color, 0.02)
			var line: bool = bands.size() == 1 and row % 5 == 2 or k > 0 and row == 0
			m.surf(2, 16, func(u: float, v: float) -> Vector3:
				var z := lerpf(-half.y, half.y, v)
				return Vector3(lerpf(x0, x1, u) + 0.008 * sin(z * 7.0), 0.030 + 0.015 * sin(u * PI) + 0.004 * sin(z * 5.0 + x0 * 4.0), z), func(u: float, v: float, _p: Vector3) -> Color:
					var at := pale if line else shade
					return at.darkened(0.16 * pow(absf(u - 0.5) * 2.0, 2.0) + 0.05 * float(int(v * 16.0) % 2)), false, false)
	m.glow = 0.0
	m.part(2, "hang")
	var threads := mini(18, roundi((half.y - 0.05) * 14.0 / 0.75))
	for i in threads + 1:
		for s: float in [-1.0, 1.0]:
			var z := lerpf(0.05 - half.y, half.y - 0.05, i / float(threads))
			m.tube([Vector3(s * (half.x - 0.01), 0.030, z), Vector3(s * (half.x + 0.05), 0.026, z + 0.008), Vector3(s * minf(half.x + 0.095, half.x * 1.2), 0.012, z + 0.02 * sin(i * 2.0))], [0.012, 0.013, 0.017], HomeKit.CREAM, 5, 3)


# --- The wheel ----------------------------------------------------------------------------------------------------


## A stool, a wheel in a splashed tray that a foot keeps going, and a shelf with water, a sponge and more clay.
static func _potters_wheel(m: MeshKit) -> void:
	m.part(1, "set")  # The stool.
	m.xf = Transform3D(Basis.IDENTITY, Vector3(-0.735, 0, 0))
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		m.tube([Vector3(cos(a) * 0.24, 0, sin(a) * 0.24), Vector3(cos(a) * 0.15, 0.36, sin(a) * 0.15)], [0.036, 0.034], HomeKit.DARK_WOOD, 8, 2)
	HomeKit.turned(m, Vector3(0, 0.345, 0), [[0.0, 0.0], [0.0, 0.200], [0.03, 0.235], [0.060, 0.225], [0.082, 0.18], [0.075, 0.0]], Color("c9a36c"), 18)
	m.xf = Transform3D.IDENTITY
	m.part(2, "post")  # Three legs and the tray on them.
	for p: Vector2 in [Vector2(0.08, -0.40), Vector2(0.08, 0.40), Vector2(0.56, 0.0)]:
		m.tube([Vector3(p.x, 0, p.y), Vector3(lerpf(p.x, 0.18, 0.10), 0.50, p.y * 0.92)], [0.050, 0.042], m.vary(HomeKit.WOOD), 9, 2)
	m.part(3, "shape")
	m.surf(30, 6, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var p: Vector2 = [Vector2(0.08, 0.455), Vector2(0.33, 0.445), Vector2(0.405, 0.47), Vector2(0.435, 0.56), Vector2(0.420, 0.565), Vector2(0.385, 0.49), Vector2(0.06, 0.475)][roundi(v * 6)]
		if p.x > 0.35 and cos(a) < -0.55:  # Cut low where the potter's knees are.
			var near := smoothstep(0.55, 0.8, -cos(a))
			p = Vector2(p.x - 0.075 * near, lerpf(p.y, minf(p.y, 0.50), near))
		return Vector3(0.18 + cos(a) * p.x, p.y, sin(a) * p.x), HomeKit.SEA, true)
	m.part(4, "post")  # The shelf at the far side.
	m.tube([Vector3(0.78, 0, 0), Vector3(0.78, 0.44, 0)], [0.07, 0.055], HomeKit.DARK_WOOD, 9, 2)
	m.ball(Vector3(0.78, 0.015, 0), Vector3(0.17, 0.035, 0.17), HomeKit.DARK_WOOD, 12, 5)
	HomeKit.turned(m, Vector3(0.79, 0.44, 0), [[0.0, 0.0], [0.0, 0.17], [0.018, 0.195], [0.036, 0.19], [0.04, 0.0]], Color("c9a36c"), 18)
	m.part(5, "hang")
	HomeKit.turned(m, Vector3(0.76, 0.48, 0.075), [[0.0, 0.045], [0.012, 0.062], [0.06, 0.088], [0.075, 0.090], [0.072, 0.078], [0.055, 0.070], [0.055, 0.0]], HomeKit.CREAM, 14)
	m.ball(Vector3(0.76, 0.537, 0.075), Vector3(0.070, 0.004, 0.070), Color("8fc4cc"), 12, 4)
	m.ball(Vector3(0.80, 0.515, -0.085), Vector3(0.080, 0.050, 0.068), Pottery.CLAY, 11, 7, 0.10)
	m.ball(Vector3(0.885, 0.500, 0.03), Vector3(0.036, 0.026, 0.044), HomeKit.GOLD, 8, 6, 0.08)


## What turns: the heavy round a foot pushes, the shaft, and the plate on top.
static func _potters_wheel__head(m: MeshKit) -> void:
	HomeKit.turned(m, Vector3(0.18, 0.075, 0), [[0.0, 0.0], [0.0, 0.28], [0.02, 0.315], [0.075, 0.315], [0.095, 0.28], [0.095, 0.0]], func(u: float, _v: float, _p: Vector3) -> Color:
		return HomeKit.STONE if int(u * 8.0) % 4 else HomeKit.DARK_STONE, 24)
	m.stick(Vector3(0.18, 0.02, 0), Vector3(0.18, 0.53, 0), 0.034, HomeKit.IRON, 9)
	HomeKit.turned(m, Vector3(0.18, 0.525, 0), [[0.0, 0.0], [0.0, 0.225], [0.012, 0.240], [0.030, 0.240], [0.040, 0.228], [0.040, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return HomeKit.PALE_WOOD.darkened(0.10 * float(int(v * 20.0) % 3 == 0)), 26)


# --- Pots ---------------------------------------------------------------------------------------------------------


static func _clay_pot(m: MeshKit) -> void:
	_drawn(m, {"rings": Pottery.lump()})


static func _clay_vase(m: MeshKit) -> void:
	_drawn(m, SOME_VASE)


static func _bouquet(m: MeshKit) -> void:
	_drawn(m, BouquetModels.SOME, Bouquets.ID)


static func _clay_bowl(m: MeshKit) -> void:
	_drawn(m, {"rings": Pottery.low(Pottery.lump()), "glaze": "white", "bands": [[0.66, "pigface"]]}, "clay_bowl")


static func _clay_plate(m: MeshKit) -> void:
	_drawn(m, {"rings": Pottery.form("plate"), "glaze": "white", "ware": Wares.PLAIN}, "clay_plate")


static func _clay_nest(m: MeshKit) -> void:
	_drawn(m, {"rings": Pottery.low(Pottery.lump()), "bands": [[0.66, "white"]]}, "clay_nest")


static func _clay_cup(m: MeshKit) -> void:
	_drawn(m, usual("clay_cup"), "clay_cup")


static func _clay_jug(m: MeshKit) -> void:
	_drawn(m, usual("clay_jug"), "clay_jug")


static func _clay_jar(m: MeshKit) -> void:
	_drawn(m, usual("clay_jar"), "clay_jar")


static func _clay_teapot(m: MeshKit) -> void:
	_drawn(m, usual("clay_teapot"), "clay_teapot")


static func _clay_tile(m: MeshKit) -> void:
	_drawn(m, usual("clay_tile"), "clay_tile")


static func _clay_great_jar(m: MeshKit) -> void:
	_drawn(m, usual("clay_great_jar"), "clay_great_jar")


static func _clay_fountain(m: MeshKit) -> void:
	_drawn(m, usual("clay_fountain"), "clay_fountain")


static var _flows: ShaderMaterial


## The water that falls in a fountain moves, so it is never joined with the rest. It has no shadow and is one drawing.
static func _let_it_run(node: Node3D, thing: Dictionary, look: Look) -> void:
	if not ClayThings.runs(thing):
		return
	if _flows == null:
		_flows = ShaderMaterial.new()
		_flows.shader = load("res://look/shaders/fountain.gdshader")
	var holder := Node3D.new()
	holder.name = "water"
	holder.set_meta("stays", true)
	node.add_child(holder)
	look.put_mesh(PotteryModels.falling(shape_of(thing)), holder, Vector3.ZERO, false).material_override = _flows


## How far out from the middle of a fountain its rim is, how high that is and how high the water, for whoever comes to bathe.
static func rim_of(thing: Dictionary) -> Vector3:
	var size := PotteryModels.size_of(thing.id, shape_of(thing))
	return Vector3(size.x - 0.05, size.y, size.y * 0.80 + 0.01)


## Puts a finished pot into a drawing of the usual kind.
static func _drawn(m: MeshKit, look: Dictionary, id := "clay_pot") -> void:
	m.part(1, "shape")
	m.keep_shape = true
	var a := (PotteryModels.shell_of(id, look) if id not in ["clay_tile", "clay_fountain", Bouquets.ID] else PotteryModels.made(id, look)).surface_get_arrays(0)
	m.points = a[Mesh.ARRAY_VERTEX]
	m.normals = a[Mesh.ARRAY_NORMAL]
	m.colors = a[Mesh.ARRAY_COLOR]
	m.extras = a[Mesh.ARRAY_TEX_UV2]
	m.uvs = a[Mesh.ARRAY_TEX_UV]
	m.stuffs.resize(m.points.size())
	m.stuffs.fill(Stuffs.number("smooth" if look.has("ware") else "thrown"))
	m.indices = a[Mesh.ARRAY_INDEX]
