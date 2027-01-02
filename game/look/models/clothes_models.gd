class_name ClothesModels
extends RefCounted
## Clothes, both as worn and as they hang on a line. A garment is drawn once in its own colour. Dyeing repaints that
## finished mesh, so a dyed one keeps the same rounded shape and stored light as a plain one.

const SKIN := Color("ecbd98")
const HAIR := Color("5a3b33")
const CREAM := Color("f2e6cc")
const DENIM := Color("3f5672")
const RED := Color("c9543f")
const COLLAR := Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.975, 0.03))  ## Where a bow or a neckerchief goes round a person.
const HAT_BRIM := Vector3(0, 1.46, -0.02)  ## Where a hat's own middle sits on a person.

const EARTH := Color("7d5535")
const SAND := Color("e3c993")

const FLIES := [0.135, 0.095, 0.060, 0.030]  ## How far a hem goes, dry to dripping: see lift().
const INDOORS := 0.010  ## On a rail there is only a draught.

static var _made := {}
static var _knitted: Array[String] = []  ## Which of them are knitted or of cloth somebody wove, the oldest first. No two pieces are alike, so only some are kept.
const MOST_KNITTED := 60

## What a garment is made of, if it isn't cloth. Oilskin is as shiny as a glazed pot.
const STUFFS := {"straw_hat": "straw", "yellow_coat": "smooth", "rain_hat": "smooth", "rain_boots": "smooth", "sandals": "smooth", "walking_boots": "smooth", "shell_hat": "spiral_shell",
	"woolly_hat": "knit", "fishers_jumper": "knit", "scarf": "knit", "shawl": "knit", "gumnut_hat": "smooth", "night_cap": "knit", "odd_socks": "knit"}


## What colours a body garment gives the arms and legs: [sleeve, trousers]. Sleeves of the garment's own colour are dyed with it.
static func limbs(id: String) -> Array:
	match id:
		"yellow_coat": return [Color("f2b632"), DENIM]
		"striped_shirt": return [CREAM, DENIM]
		"patchwork_jacket": return [Color("7d9a78"), DENIM]
		"dungarees": return [CREAM, Color("557d9c")]
		"apron": return [CREAM, DENIM]
		"sun_dress": return [SKIN, SKIN]
		"night_shirt": return [Color("8fa9d6"), SKIN]
		"fishers_jumper": return [Color("9c3b4a"), DENIM]
		"knit_jumper", "knit_patterned", "knit_cable": return [Color(Wardrobe.about(id).base), DENIM]
		"knit_poncho": return [CREAM, DENIM]
		"knit_robe": return [Color(Wardrobe.about(id).base), SKIN]
		"winter_coat": return [Color(Wardrobe.about(id).base), DENIM]
	return [SKIN, DENIM]


# --- Meshes -----------------------------------------------------------------------------------------------------------


## The body in this garment, without the head (see HeadModels). An empty id is a plain vest.
static func torso(id: String, dye := "") -> Mesh:
	return _keep("torso:" + id, id, dye, func(m: MeshKit) -> void: _torso(m, id), 9)


static func hat(id: String, dye := "") -> Mesh:
	return _keep("hat:" + id, id, dye, func(m: MeshKit) -> void: _hat(m, id), 9)


static func neck(id: String, dye := "") -> Mesh:
	return _keep("neck:" + id, id, dye, func(m: MeshKit) -> void: _neck(m, id), 9)


## Any other piece of a garment, in the colour it has been dyed.
static func drawn(key: String, id: String, dye: String, draw: Callable) -> Mesh:
	return _keep(key, id, dye, draw, 9)


const SHOES := ["sandals", "slippers"]  ## In place of the usual shoe. Anything else for the feet goes over it.


## What is on one foot, for PersonModel: [the shoe, what goes over it or null].
static func on_foot(worn: Variant, skin: Color) -> Array:
	if worn == null:
		return [shoe(), null]
	var made := as_it_is(boot(worn.id, worn.dye), worn)
	return [on_skin(made, skin), null] if worn.id in SHOES else [shoe(), made]


## A bag at the hip, with its strap over the other shoulder.
## It hangs over a poncho, which is wider than anything else.
static func side(id: String, dye := "", over := "") -> Mesh:
	var wide := over == "knit_poncho"
	return _keep("side:" + id + (":wide" if wide else ""), id, dye, func(m: MeshKit) -> void: _bag(m, 1.0 if wide else 0.0), 9)


## Over the shoe of one leg.
static func boot(id: String, dye := "") -> Mesh:
	return _keep("boot:" + id, id, dye, func(m: MeshKit) -> void: _footwear(m, id), 9)


static func _footwear(m: MeshKit, id: String) -> void:
	match id:
		"odd_socks": _sock(m)
		"sandals": _sandal(m)
		"slippers": _slipper(m)
		"walking_boots": _walking_boot(m)
		_: _boot(m)


## Hanging from a peg at its own middle, facing +z.
static func hung(id: String, dye := "") -> Mesh:
	return _keep("hung:" + id, id, dye, func(m: MeshKit) -> void: _hung(m, id), 9)


static func arm(id: String, dye: String, side: float) -> Mesh:
	return _keep("arm:%s:%d" % [id, side], id, dye if limbs(id)[0] == Color(Wardrobe.about(id).base) else "", func(m: MeshKit) -> void:
		if Knitted.is_knitted(id) and limbs(id)[0] != CREAM:
			if id == "knit_robe":
				TaughtModels.robe_sleeve(m, side)
			else:
				KnittedModels.sleeve(m, side)
		elif id == "winter_coat":
			ClothModels.sleeve(m, side)
		else:
			_arm(m, limbs(id)[0], side, limbs(id)[0] != SKIN), 9)


static func leg(id: String, dye: String) -> Mesh:
	return _keep("leg:" + id, id, dye if limbs(id)[1] == Color(Wardrobe.about(id).base) else "", func(m: MeshKit) -> void: _leg(m, limbs(id)[1]), 9)


## The shoe of one leg, drawn as the leg is.
static func shoe() -> Mesh:
	return _keep("shoe", "", "", func(m: MeshKit) -> void: _shoe(m, Color("d9694a")), 9)


## The same garment with somebody else's skin where it shows.
static func on_skin(mesh: Mesh, skin: Color) -> Mesh:
	if skin.is_equal_approx(SKIN):
		return mesh
	var key := "skin:%d/%s" % [mesh.get_instance_id(), skin.to_html(false)]
	if not _made.has(key):
		_made[key] = _repaint(mesh, SKIN, skin)
	return _made[key]


## Warm cheeks, laid over the usual ones after a meal.
static func cheeks() -> Mesh:
	return _keep("cheeks", "", "", func(m: MeshKit) -> void:
		m.glow = -2.62
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.19, 1.168, 0.228), Vector3(0.068, 0.042, 0.024), Color("f0705c"), 10, 6), 9)


static func _keep(key: String, id: String, dye: String, draw: Callable, seed_value: int) -> Mesh:
	if Knitted.is_knitted(id) and not Knitted.is_code(dye):
		dye = Knitted.PLAIN
	if ClothModels.is_layered(id) and not Tailoring.is_code(dye):
		dye = ClothModels.PLAIN
	var full := key + "/" + dye
	if not _made.has(full):
		if Knitted.is_code(dye):
			var wool := key + "/wool"
			if not _made.has(wool):
				var m := MeshKit.new(seed_value)
				m.usual = "cloth"
				draw.call(m)
				_made[wool] = m.mesh()
			_made[full] = KnittedModels.paint(_made[wool], id, dye)
			_keep_some(full)
		elif Tailoring.is_code(dye):
			var raw := key + "/cloth"
			if not _made.has(raw):
				var m := MeshKit.new(seed_value)
				m.usual = STUFFS.get(id, "cloth")
				draw.call(m)
				_made[raw] = m.mesh()
			_made[full] = ClothModels.paint(_made[raw], id, dye, ClothModels.HUNG_HAT if key.begins_with("hung:") and Wardrobe.about(id).slot == "head" else Vector3.UP)
			_keep_some(full)
		elif dye == "" or not Wardrobe.dyes().has(dye):
			var m := MeshKit.new(seed_value)
			m.usual = STUFFS.get(id, "smooth" if key == "shoe" else "cloth")
			draw.call(m)
			_made[full] = m.mesh()
		else:
			_made[full] = _repaint(_keep(key, id, "", draw, seed_value), Color(Wardrobe.about(id).base), Color(Wardrobe.dyes()[dye]))
	return _made[full]


## There are as many looks as pieces, so only the newest are kept.
static func _keep_some(full: String) -> void:
	_knitted.append(full)
	if _knitted.size() > MOST_KNITTED:
		_made.erase(_knitted.pop_front())


## The same piece with what the day left on it, and as wet as it is. `worn` is what Wardrobe.look_of() gives. Earth and sand lie
## along the lowest part, thinning out upwards. It is the same mesh in other colours, so it costs nothing more to draw.
static func as_it_is(mesh: Mesh, worn: Dictionary, marked := true) -> Mesh:
	var wet := clampi(int(worn.get("wet", 0)), 0, 3)
	var marks: String = str(worn.get("marks", "")) if marked else ""
	if mesh == null or wet == 0 and marks == "":
		return mesh
	var key := "is:%d/%d/%s" % [mesh.get_instance_id(), wet, marks]
	if not _made.has(key):
		var at: PackedVector3Array = Better.parts_of(mesh)[0][Mesh.ARRAY_VERTEX]
		var box := mesh.get_aabb()
		_made[key] = Better.repainted(mesh, func(colors: PackedColorArray) -> void:
			for i in colors.size():
				var c := colors[i]
				if marks != "":
					var p := at[i]
					var patch := 0.5 + 0.27 * sin(p.x * 23.0 + p.z * 17.0) + 0.23 * sin(p.x * 41.0 - p.z * 31.0 + 1.7)
					var high := (p.y - box.position.y) / maxf(box.size.y, 0.01)
					var k := smoothstep(0.24 + 0.34 * patch, 0.06, high) * (0.60 + 0.38 * patch)
					var dirt := SAND if marks == "sand" else EARTH
					c = Color(lerpf(c.r, dirt.r, k), lerpf(c.g, dirt.g, k), lerpf(c.b, dirt.b, k), c.a)
				var dark := wet / 3.0
				colors[i] = Color(c.r * (1.0 - 0.46 * dark), c.g * (1.0 - 0.40 * dark), c.b * (1.0 - 0.32 * dark), c.a))
	return _made[key]


## The same piece as it hangs in the wind. The paint does the moving (paint.gdshader), so nothing is done for it each frame
## and it is still joined with what stands round it. The whole garment goes by how far down it is, buttons and all.
static func blowing(mesh: Mesh, far: float) -> Mesh:
	var key := "blowing:%d/%.3f" % [mesh.get_instance_id(), far]
	if not _made.has(key):
		_made[key] = Better.swaying(mesh, func(p: Vector3) -> float: return far * pow(clampf((-p.y - 0.03) / 0.7, 0.0, 1.1), 1.6))
	return _made[key]


## How far the wind takes the hem of something this wet on a line, against everything else in the garden. Dripping it is
## heavy, and dry it flies.
static func lift(wet: int, calm := false) -> float:
	return FLIES[clampi(wet, 0, 3)] * (0.25 if calm else 1.0)


## Every shade of one colour becomes the same shade of another. Skin, hair and trimmings are left alone.
static func _repaint(mesh: Mesh, from: Color, to: Color) -> Mesh:
	var bright := maxf(from.r, maxf(from.g, from.b))
	var hue := Vector3(from.r, from.g, from.b) / bright
	return Better.repainted(mesh, func(colors: PackedColorArray) -> void:
		for i in colors.size():
			var c := colors[i]
			var top := maxf(c.r, maxf(c.g, c.b))
			if top <= 0.0:
				continue
			var like := 1.0 - smoothstep(0.10, 0.17, (Vector3(c.r, c.g, c.b) / top).distance_to(hue))
			if like > 0.0:
				var new := to * minf(top / bright, 1.25)
				colors[i] = Color(lerpf(c.r, new.r, like), lerpf(c.g, new.g, like), lerpf(c.b, new.b, like), c.a))


## Several meshes as one, so somebody in a scarf costs no more to draw than somebody without.
static func joined(meshes: Array) -> Mesh:
	if meshes.size() == 1:
		return meshes[0]
	var j := Join.new()
	for mesh: Mesh in meshes:
		j.add(mesh)
	return j.mesh()


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all() -> void:
	Outfit.make_all()
	LentCoat.torso()
	for s: float in [-1.0, 1.0]:
		LentCoat.arm(s)
	cheeks()
	shoe()
	torso("")
	for id: String in Wardrobe.garments():
		hung(id)
		match Wardrobe.about(id).slot:
			"head": hat(id)
			"neck": neck(id)
			"feet": boot(id)
			"side":
				side(id)
				side(id, "", "knit_poncho")
			"body": torso(id)
	for id: String in [""] + Wardrobe.garments().keys().filter(func(g: String) -> bool: return Wardrobe.about(g).slot == "body"):
		leg(id, "")
		for s: float in [-1.0, 1.0]:
			arm(id, "", s)


# --- On a person ------------------------------------------------------------------------------------------------------


static func _cone(m: MeshKit, top: float, bottom: float, narrow: float, wide: float, color: Variant, nu := 14, nv := 9, puff := 0.0) -> void:
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var r := lerpf(narrow, wide, pow(v, 0.8)) + puff * absf(sin(v * PI * 4.0)) * absf(sin(u * TAU * 4.0))
		return Vector3(cos(u * TAU) * r, lerpf(top, bottom, v), sin(u * TAU) * r * 0.85), color, true)


static func _hips(m: MeshKit, color: Color) -> void:
	m.ball(Vector3(0, 0.48, 0), Vector3(0.235, 0.12, 0.20), color, 12, 7)


static func _torso(m: MeshKit, id: String) -> void:
	if Knitted.is_knitted(id):
		KnittedModels.torso(m, id)
		return
	match id:
		"winter_coat":
			ClothModels.coat(m)
		"yellow_coat":
			_cone(m, 0.98, 0.36, 0.17, 0.34, Color("f2b632"))
		"striped_shirt":
			_cone(m, 0.98, 0.50, 0.17, 0.285, func(_u: float, v: float, _p: Vector3) -> Color:
				return Color("3f918f") if roundi(v * 12) % 3 == 1 else CREAM, 16, 12)
			_hips(m, DENIM)
		"patchwork_jacket":
			var patches := [Color("7d9a78"), RED, Color("7d9a78"), Color("e9b44c"), Color("7d9a78"), Color("6f8fa8"), Color("7d9a78"), CREAM]
			_cone(m, 1.0, 0.44, 0.19, 0.345, func(u: float, v: float, _p: Vector3) -> Color:
				return patches[(int(u * 7.99) * 3 + int(v * 3.99) * 5) % 8], 24, 16, 0.022)
			_hips(m, DENIM)
			m.tube([Vector3(-0.19, 0.98, 0.06), Vector3(0, 0.95, 0.2), Vector3(0.19, 0.98, 0.06)], [0.06, 0.065, 0.06], CREAM, 7, 8)
		"dungarees":
			_cone(m, 0.98, 0.62, 0.17, 0.25, CREAM)
			_cone(m, 0.72, 0.40, 0.235, 0.29, Color("557d9c"), 14, 6)
			m.surf(6, 5, func(u: float, v: float) -> Vector3:
				var a := (u - 0.5) * 1.5
				var r := lerpf(0.225, 0.262, v)
				return Vector3(sin(a) * r, lerpf(0.90, 0.68, v), cos(a) * r * 0.87), Color("557d9c"), false, false)
			for s: float in [-1.0, 1.0]:
				m.tube([Vector3(s * 0.125, 0.89, 0.175), Vector3(s * 0.14, 0.985, 0.06), Vector3(s * 0.12, 0.90, -0.15), Vector3(s * 0.08, 0.70, -0.215)], [0.022, 0.022, 0.022, 0.022], Color("557d9c"), 5, 9)
				m.ball(Vector3(s * 0.125, 0.875, 0.195), 0.026, Color("f3d078"), 7, 5)
		"apron":
			var green := Color("6fa56a")
			_cone(m, 0.98, 0.50, 0.17, 0.275, CREAM)
			_hips(m, DENIM)
			m.surf(12, 7, func(u: float, v: float) -> Vector3:
				var a := (u - 0.5) * 2.7
				var r := lerpf(0.252, 0.325, v)
				return Vector3(sin(a) * r, lerpf(0.68, 0.38, v), cos(a) * r * 0.87 + 0.004), green, false, false)
			m.surf(6, 5, func(u: float, v: float) -> Vector3:
				var a := (u - 0.5) * 1.4
				var r := lerpf(0.218, 0.262, v)
				return Vector3(sin(a) * r, lerpf(0.91, 0.67, v), cos(a) * r * 0.90 + 0.004), green, false, false)
			m.surf(18, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.266, 0.705 - v * 0.04, sin(u * TAU) * 0.237), CREAM.darkened(0.12), true, false)
			m.box(Vector3(0, 0.55, 0.268), Vector3(0.17, 0.095, 0.02), Color("f3d078"), Vector3(-0.16, 0, 0), 0.004)
			for s: float in [-1.0, 1.0]:
				m.tube([Vector3(s * 0.120, 0.90, 0.170), Vector3(s * 0.135, 0.985, 0.055), Vector3(s * 0.05, 1.00, -0.14)], [0.018, 0.018, 0.018], green, 5, 7)
				m.ball(Vector3(s * 0.045, 0.685, -0.238), Vector3(0.05, 0.032, 0.022), CREAM.darkened(0.12), 7, 5)
		"sun_dress":
			var gold := Color("f2a03c")
			m.ball(Vector3(0, 0.915, 0), Vector3(0.195, 0.085, 0.165), SKIN, 12, 7)
			_cone(m, 0.90, 0.66, 0.205, 0.235, gold)
			m.surf(28, 8, func(u: float, v: float) -> Vector3:
				var r := lerpf(0.225, 0.345, pow(v, 0.75)) * (1.0 + 0.035 * v * cos(u * TAU * 8.0))
				return Vector3(cos(u * TAU) * r, lerpf(0.68, 0.37, v), sin(u * TAU) * r * 0.87), func(_u: float, v: float, _p: Vector3) -> Color:
					return CREAM if v > 0.86 else gold, true)
			m.surf(20, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.242, 0.70 - v * 0.045, sin(u * TAU) * 0.212), Color("4f7f86"), true, false)
			for s: float in [-1.0, 1.0]:
				m.tube([Vector3(s * 0.11, 0.88, 0.165), Vector3(s * 0.135, 0.985, 0.04), Vector3(s * 0.10, 0.88, -0.155)], [0.020, 0.022, 0.020], gold, 5, 8)
			for i in 9:
				var a := i * 2.4
				var r := 0.262 + 0.052 * float(i % 3)
				m.ball(Vector3(cos(a) * r, [0.60, 0.53, 0.46][i % 3], sin(a) * r * 0.87), Vector3(0.022, 0.022, 0.018), CREAM, 6, 4)
		"night_shirt":
			var blue := Color("8fa9d6")
			_cone(m, 0.98, 0.36, 0.17, 0.335, func(u: float, _v: float, _p: Vector3) -> Color:
				return CREAM if roundi(u * 24) % 4 == 0 else blue, 24, 9)
			m.tube([Vector3(-0.17, 0.985, 0.07), Vector3(0, 0.955, 0.19), Vector3(0.17, 0.985, 0.07)], [0.036, 0.042, 0.036], CREAM, 7, 8)
			for i in 3:
				m.ball(Vector3(0, 0.86 - i * 0.085, 0.178 + i * 0.022), Vector3(0.019, 0.019, 0.012), Color("f3d078"), 7, 4)
		"fishers_jumper":
			var wool := Color("9c3b4a")
			_cone(m, 0.99, 0.47, 0.185, 0.305, func(u: float, v: float, _p: Vector3) -> Color:
				if roundi(v * 14) == 4 or roundi(v * 14) == 6:
					return CREAM
				if roundi(v * 14) == 5:
					return CREAM if roundi(u * 28) % 2 else wool
				return wool.darkened(0.14) if roundi(u * 28) % 2 else wool, 28, 14, 0.008)
			m.surf(24, 6, func(u: float, v: float) -> Vector3:
				var a := v * TAU
				return Vector3(cos(u * TAU) * (0.292 + 0.026 * cos(a)), 0.475 + 0.040 * sin(a), sin(u * TAU) * (0.248 + 0.026 * cos(a))), wool.darkened(0.10), true)
			_hips(m, DENIM)
			m.surf(20, 7, func(u: float, v: float) -> Vector3:
				var a := v * TAU
				return Vector3(cos(u * TAU) * (0.180 + 0.045 * cos(a)), 0.985 + 0.052 * sin(a), 0.015 + sin(u * TAU) * (0.160 + 0.045 * cos(a))), wool, true)
		_:
			_cone(m, 0.98, 0.52, 0.165, 0.255, CREAM)
			_hips(m, DENIM)
	if id == "yellow_coat":
		m.tube([Vector3(-0.2, 0.98, 0.09), Vector3(0, 0.955, 0.2), Vector3(0.2, 0.98, 0.09)], [0.06, 0.07, 0.06], RED, 7, 8)


static func _hat(m: MeshKit, id: String) -> void:
	if Knitted.is_knitted(id):
		KnittedModels.hat(m, id)
		return
	m.glow = -2.62
	match id:
		"straw_hat":
			var straw := Color("e6cf8e")
			var woven := func(_u: float, v: float, _p: Vector3) -> Color: return straw.darkened(0.10 if roundi(v * 10) % 2 else 0.0)
			m.surf(20, 10, func(u: float, v: float) -> Vector3:
				var a := v * PI * 0.5
				return Vector3(cos(u * TAU) * 0.355 * pow(sin(a), 0.7), 0.04 + 0.21 * cos(a), sin(u * TAU) * 0.335 * pow(sin(a), 0.7) - 0.01), woven, true)
			m.surf(28, 5, func(u: float, v: float) -> Vector3:
				var r := 0.33 + v * 0.225
				return Vector3(cos(u * TAU) * r, 0.045 - v * 0.03 + 0.022 * sin(u * TAU * 2.0 + 0.6) * v, sin(u * TAU) * r), woven, true, false)
			m.surf(24, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.362, 0.05 + v * 0.065, -0.008 + sin(u * TAU) * 0.342), Color("4f7f86"), true, false)
		"woolly_hat":
			var wool := RED
			m.ball(Vector3(0, 0.03, -0.035), Vector3(0.375, 0.235, 0.345), func(u: float, _v: float, _p: Vector3) -> Color:
				return wool.darkened(0.10) if roundi(u * 24) % 2 else wool, 24, 10)
			m.surf(24, 8, func(u: float, v: float) -> Vector3:
				var a := v * TAU
				return Vector3(cos(u * TAU) * (0.352 + 0.036 * cos(a)), 0.02 + 0.062 * sin(a), -0.03 + sin(u * TAU) * (0.325 + 0.036 * cos(a))), CREAM, true)
			m.ball(Vector3(0, 0.255, -0.05), 0.074, CREAM, 10, 8, 0.10)
		"shell_hat":  # Somebody's old home, upside down, a little to one side.
			var shell := Color("e08a6e")
			var bands := func(u: float, v: float, _p: Vector3) -> Color: return Color("f6e3cf") if roundi(u * 20) % 5 == 0 else shell.darkened(0.10 * v)
			m.surf(24, 9, func(u: float, v: float) -> Vector3:
				var a := v * PI * 0.5
				var ribs := 1.0 + 0.035 * cos(u * TAU * 10.0) * v
				return Vector3(cos(u * TAU) * 0.385 * sin(a) * ribs, 0.0 + 0.215 * cos(a), sin(u * TAU) * 0.365 * sin(a) * ribs - 0.01), bands, true)
			m.surf(24, 6, func(u: float, v: float) -> Vector3:
				var a := v * TAU
				return Vector3(cos(u * TAU) * (0.378 + 0.030 * cos(a)), 0.004 + 0.030 * sin(a), -0.01 + sin(u * TAU) * (0.358 + 0.030 * cos(a))), Color("f6e3cf"), true)
			m.tube(range(20).map(func(i: int) -> Vector3:
				var t := i / 19.0
				return Vector3(0.03 + cos(t * TAU * 1.75) * 0.120 * (1.0 - t), 0.195 + 0.17 * t, -0.02 + sin(t * TAU * 1.75) * 0.120 * (1.0 - t))),
				range(20).map(func(i: int) -> float: return lerpf(0.078, 0.018, i / 19.0)), func(_u: float, v: float, _p: Vector3) -> Color:
					return Color("f6e3cf") if roundi(v * 19) % 5 == 4 else shell, 9, 28)
		"flower_crown":
			var petal := Color("e58ab0")
			var ring := func(a: float) -> Vector3: return Vector3(cos(a) * 0.318, 0.035 - 0.03 * sin(a), -0.05 + sin(a) * 0.315)
			m.tube(range(13).map(func(i: int) -> Vector3: return ring.call(i * TAU / 12.0)), range(13).map(func(_i: int) -> float: return 0.026), Color("6f9a50"), 5, 24)
			for i in 9:
				var a := i * TAU / 9.0 + PI * 0.5
				var p: Vector3 = ring.call(a)
				var out := Vector3(cos(a), 0.75, sin(a)).normalized()
				var side := Vector3(-sin(a), 0, cos(a))
				var up := side.cross(out)
				for k in 5:
					var b := k * TAU / 5.0
					m.ball(p + out * 0.028 + (side * cos(b) + up * sin(b)) * 0.044, Vector3(0.034, 0.030, 0.034), petal if i % 3 else petal.lightened(0.18), 6, 4)
				m.ball(p + out * 0.055, 0.026, Color("f6d36b"), 6, 4)
		"gumnut_hat":  # The cap of a gum blossom: a smooth cup with a point.
			var nut := Color("8f9a52")
			m.surf(20, 9, func(u: float, v: float) -> Vector3:
				var a := v * PI * 0.5
				var r := 0.395 * pow(sin(a), 0.85)
				return Vector3(cos(u * TAU) * r, 0.235 * cos(a) - 0.005, sin(u * TAU) * r * 0.95 - 0.01), func(_u: float, v: float, _p: Vector3) -> Color:
					return nut.lightened(0.14 * (1.0 - v)), true)
			m.surf(20, 6, func(u: float, v: float) -> Vector3:
				var a := v * TAU
				return Vector3(cos(u * TAU) * (0.390 + 0.034 * cos(a)), 0.036 * sin(a), sin(u * TAU) * (0.370 + 0.034 * cos(a)) - 0.01), Color("7f5a3c"), true)
			m.tube([Vector3(0, 0.20, -0.01), Vector3(0.008, 0.29, -0.015), Vector3(0.035, 0.37, -0.03)], [0.060, 0.034, 0.024], Color("7f5a3c"), 7, 5)
		"paper_hat":  # Folded, as a boat is.
			var paper := Color("f2ead6")
			for s: float in [-1.0, 1.0]:
				m.surf(14, 4, func(u: float, v: float) -> Vector3:  # The brim, turned up.
					var a := u * PI
					var x := -cos(a) * (0.47 + 0.02 * v)
					return Vector3(x, 0.0 + 0.135 * v + 0.045 * pow(absf(x) / 0.49, 2.0), s * (sin(a) * (0.375 + 0.020 * v) + 0.004) - 0.01), func(_u: float, v: float, _p: Vector3) -> Color:
						return Color("6f8fa8") if roundi(v * 4) == 3 else paper, false, false)
				m.surf(8, 5, func(u: float, v: float) -> Vector3:  # The point.
					var a := lerpf(0.16, 0.84, u) * PI
					return Vector3(-cos(a) * 0.45 * (1.0 - v), 0.05 + 0.32 * v, s * (sin(a) * 0.355 * (1.0 - v) + 0.006) - 0.01), paper.darkened(0.05), false, false)
		"night_cap":
			var blue := Color("8fa9d6")
			m.surf(20, 10, func(u: float, v: float) -> Vector3:  # Round over the hair, and no higher than the woolly hat.
				var a := v * PI * 0.5
				var r := 0.378 * pow(sin(a), 0.8)
				return Vector3(cos(u * TAU) * r, 0.005 + 0.30 * cos(a), -0.02 + sin(u * TAU) * r * 0.95), func(_u: float, v: float, _p: Vector3) -> Color:
					return CREAM if roundi(v * 10) % 3 == 0 else blue, true)
			var tail := [Vector3(0.04, 0.16, -0.06), Vector3(0.18, 0.175, -0.11), Vector3(0.32, 0.145, -0.14), Vector3(0.425, 0.05, -0.15)]
			m.tube(tail, [0.13, 0.115, 0.085, 0.045], func(_u: float, v: float, _p: Vector3) -> Color:
				return CREAM if roundi(v * 9) % 3 == 0 else blue, 12, 9)
			m.surf(20, 6, func(u: float, v: float) -> Vector3:
				var a := v * TAU
				return Vector3(cos(u * TAU) * (0.358 + 0.036 * cos(a)), 0.01 + 0.055 * sin(a), -0.02 + sin(u * TAU) * (0.338 + 0.036 * cos(a))), CREAM, true)
			m.ball(Vector3(0.44, 0.00, -0.15), 0.070, CREAM, 9, 7, 0.10)
		_:
			var coat := Color("f2b632")
			m.ball(Vector3(0, 0.03, -0.01), Vector3(0.36, 0.20, 0.34), coat, 18, 9)
			m.surf(24, 3, func(u: float, v: float) -> Vector3:
				var r := 0.33 + v * 0.155
				return Vector3(cos(u * TAU) * r, 0.04 - v * 0.05 + 0.02 * sin(u * TAU * 3.0) * v, sin(u * TAU) * r),
				func(_u: float, v: float, _p: Vector3) -> Color: return coat.darkened(0.10 * v), true, false)
			m.surf(24, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.352, 0.05 + v * 0.055, -0.005 + sin(u * TAU) * 0.335), RED, true, false)
	m.glow = 0.0


static func _neck(m: MeshKit, id: String) -> void:
	if Knitted.is_knitted(id):
		KnittedModels.neck(m, id)
		return
	match id:
		"scarf": _scarf_worn(m)
		"shawl": _shawl_worn(m)
		_:  # Drawn for an animal's neck, and as good round a collar.
			m.xf = COLLAR * Transform3D(Basis.from_scale(Vector3(0.232, 0.222, 0.212)), Vector3.ZERO)
			Outfit._band(m, id)
			m.xf = COLLAR * Transform3D(Basis.from_scale(Vector3.ONE * 0.205), Vector3(0, -0.035, 0.212))
			Outfit._front(m, id)
			m.xf = Transform3D.IDENTITY


static func _scarf_color(v: float) -> Color:
	return CREAM if v > 0.66 and v < 0.80 or v > 0.88 else Color("d9694a")


static func _scarf_worn(m: MeshKit) -> void:
	# Round the neck, fat enough to cover the collar of a coat, with one end hanging down the front.
	m.surf(20, 8, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		var fat := 0.078 + 0.010 * sin(u * TAU * 3.0)
		return Vector3(cos(u * TAU) * (0.205 + fat * cos(a)), 0.965 + 0.012 * cos(u * TAU * 2.0) + fat * 0.85 * sin(a), 0.03 + sin(u * TAU) * (0.185 + fat * cos(a))), Color("d9694a"), true)
	m.ball(Vector3(0.12, 0.94, 0.245), Vector3(0.075, 0.065, 0.05), Color("d9694a"), 9, 6)
	m.surf(4, 10, func(u: float, v: float) -> Vector3:
		return Vector3(0.10 + (u - 0.5) * (0.12 + 0.03 * v) + 0.05 * v, 0.93 - 0.38 * v, 0.262 + 0.085 * v + 0.012 * cos((u - 0.5) * PI)),
		func(_u: float, v: float, _p: Vector3) -> Color: return _scarf_color(v), false, false, func(_u: float, v: float) -> float: return v * v * 0.03)


## Round the shoulders like a blanket, crossed over at the front, with a point down the back and a fringe.
static func _shawl_worn(m: MeshKit) -> void:
	var wool := Color("8a6fb5")
	var hem := func(u: float) -> float: return 0.70 - 0.05 * pow(maxf(0.0, -sin(u * TAU)), 2.0) - 0.05 * pow(maxf(0.0, sin(u * TAU)), 4.0)
	var at := func(u: float, v: float) -> Vector3:
		var r := lerpf(0.185, 0.335, pow(v, 0.62))
		return Vector3(cos(u * TAU) * r, lerpf(1.0, hem.call(u), v), 0.005 + sin(u * TAU) * r * (0.88 if u < 0.5 else 0.80))  # Close at the back, for chairs.
	m.surf(28, 9, at, func(_u: float, v: float, _p: Vector3) -> Color:
		return CREAM if roundi(v * 9) == 7 else wool, true)
	m.surf(20, 7, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		return Vector3(cos(u * TAU) * (0.185 + 0.042 * cos(a)), 0.99 + 0.040 * sin(a), 0.01 + sin(u * TAU) * (0.165 + 0.042 * cos(a))), wool, true)
	for i in 14:
		var p: Vector3 = at.call(i / 14.0, 1.0)
		m.stick(p + Vector3(0, 0.012, 0), p + Vector3(p.x * 0.05, -0.050, p.z * 0.05), 0.011, CREAM, 5)
	m.ball(Vector3(0, 0.90, 0.232), Vector3(0.042, 0.042, 0.022), Color("f3d078"), 9, 6)


static func _boot(m: MeshKit) -> void:
	var rubber := Color("f2b632")
	# Flat at the back, so that sitting on the floor they lie on it.
	m.tube([Vector3(0, -0.335, 0.010), Vector3(0, -0.24, 0.010), Vector3(0, -0.15, 0.012)], [0.098, 0.100, 0.104], rubber, 12, 4)
	m.ball(Vector3(0, -0.345, 0.059), Vector3(0.113, 0.080, 0.166), rubber, 12, 7)
	m.surf(14, 6, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		return Vector3(cos(u * TAU) * (0.112 + 0.014 * cos(a)), -0.155 + 0.018 * sin(a), 0.018 + sin(u * TAU) * (0.101 + 0.012 * cos(a))), CREAM, true)
	m.ball(Vector3(0, -0.402, 0.060), Vector3(0.118, 0.022, 0.166), Color("7f624c"), 12, 4)


## A bare foot on a sole, with a band over the toes and one round the heel.
static func _sandal(m: MeshKit) -> void:
	m.stuff = "skin"
	m.ball(Vector3(0, -0.362, 0.045), Vector3(0.082, 0.052, 0.132), SKIN, 10, 6)
	m.tube([Vector3(0, -0.36, 0.0), Vector3(0, -0.29, 0.0)], [0.066, 0.062], SKIN, 9, 1)
	for i in 3:  # Toes.
		m.ball(Vector3((i - 1) * 0.045, -0.380, 0.172 - 0.014 * absf(i - 1.0)), Vector3(0.026, 0.024, 0.026), SKIN, 6, 4)
	m.stuff = ""
	_sandal_alone(m)


static func _sandal_alone(m: MeshKit) -> void:
	var strap := Color(Wardrobe.about("sandals").base)
	m.surf(16, 4, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var b := v * TAU
		var r := 1.0 + 0.10 * cos(b)
		return Vector3(cos(a) * 0.088 * r, -0.408 + 0.013 * sin(b), 0.052 + sin(a) * 0.150 * r), Color("7a4a30"), true)
	m.ball(Vector3(0, -0.408, 0.052), Vector3(0.090, 0.012, 0.152), Color("c79a68"), 14, 4)
	for band: Array in [[0.098, 0.084, 0.060], [0.020, 0.082, 0.066]]:  # Over the toes, and over the top of the foot.
		_hoop(m, band[0], band[1], band[2], strap)
	m.tube([Vector3(-0.076, -0.345, 0.005), Vector3(-0.050, -0.325, -0.066), Vector3(0, -0.320, -0.086), Vector3(0.050, -0.325, -0.066), Vector3(0.076, -0.345, 0.005)], [0.013, 0.014, 0.014, 0.014, 0.013], strap, 5, 8)
	m.ball(Vector3(0.060, -0.322, 0.020), Vector3(0.016, 0.018, 0.018), Color("f3d078"), 7, 4)


## A band over a foot, from one side of the sole to the other.
static func _hoop(m: MeshKit, z: float, wide: float, high: float, color: Color) -> void:
	m.surf(8, 4, func(u: float, v: float) -> Vector3:
		var a := PI * u
		var b := v * TAU
		return Vector3(cos(a) * (wide + 0.008 * cos(b)), -0.402 + sin(a) * (high + 0.040 + 0.008 * cos(b)), z + 0.024 * sin(b)), color, true)


## Soft and low, with a cream lining that shows at the heel and a tuft on the toes.
static func _slipper(m: MeshKit) -> void:
	var felt := Color(Wardrobe.about("slippers").base)
	m.ball(Vector3(0, -0.352, 0.052), Vector3(0.108, 0.070, 0.160), felt, 14, 8)
	m.surf(16, 6, func(u: float, v: float) -> Vector3:  # The lining, rolled over.
		var a := v * TAU
		return Vector3(cos(u * TAU) * (0.082 + 0.021 * cos(a)), -0.300 + 0.022 * sin(a) - 0.030 * maxf(0.0, sin(u * TAU)), 0.012 + sin(u * TAU) * (0.086 + 0.021 * cos(a))), CREAM, true)
	m.ball(Vector3(0, -0.284, 0.150), 0.032, CREAM, 9, 6, 0.10)
	m.ball(Vector3(0, -0.408, 0.054), Vector3(0.106, 0.014, 0.158), felt.darkened(0.30), 12, 4)


## To just over the ankle, with a thick sole, a padded edge and laces up the front.
static func _walking_boot(m: MeshKit) -> void:
	var hide := Color(Wardrobe.about("walking_boots").base)
	m.tube([Vector3(0, -0.335, 0.008), Vector3(0, -0.28, 0.006), Vector3(0, -0.225, 0.008)], [0.098, 0.097, 0.099], hide, 12, 4)
	m.ball(Vector3(0, -0.345, 0.059), Vector3(0.113, 0.080, 0.164), hide, 14, 8)
	m.ball(Vector3(0, -0.362, 0.150), Vector3(0.092, 0.052, 0.080), hide.darkened(0.22), 11, 6)  # The toe cap.
	m.surf(14, 6, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		return Vector3(cos(u * TAU) * (0.100 + 0.014 * cos(a)), -0.222 + 0.019 * sin(a), 0.010 + sin(u * TAU) * (0.098 + 0.014 * cos(a))), CREAM, true)
	m.ball(Vector3(0, -0.400, 0.060), Vector3(0.122, 0.024, 0.172), Color("4a3a34"), 14, 4)
	for i in 3:
		var at := [Vector3(0, -0.245, 0.112), Vector3(0, -0.285, 0.132), Vector3(0, -0.302, 0.166)][i] as Vector3
		m.tube([at + Vector3(-0.042, 0, -0.016), at, at + Vector3(0.042, 0, -0.016)], [0.009, 0.010, 0.009], Color("f3d078"), 5, 4)


## Pulled up over the trousers, in the stripes they had on the line.
static func _sock(m: MeshKit) -> void:
	var wool := Color(Wardrobe.about("odd_socks").base)
	# Forward at the top, so that the edge of a seat has room behind it.
	m.tube([Vector3(0, -0.34, 0.012), Vector3(0, -0.27, 0.010), Vector3(0, -0.20, 0.014), Vector3(0, -0.150, 0.018)], [0.092, 0.090, 0.091, 0.092],
		func(_u: float, v: float, _p: Vector3) -> Color: return CREAM if fposmod(v * 3.0, 1.0) > 0.62 else wool, 14, 18)
	m.ball(Vector3(0, -0.350, 0.052), Vector3(0.108, 0.080, 0.160), func(_u: float, _v: float, p: Vector3) -> Color:
		return CREAM if p.z > 0.150 or p.z > 0.045 and p.z < 0.080 else wool, 16, 12)
	m.surf(14, 6, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		return Vector3(cos(u * TAU) * (0.094 + 0.008 * cos(a)), -0.156 + 0.016 * sin(a), 0.020 + sin(u * TAU) * (0.092 + 0.008 * cos(a))), CREAM, true)


const BAG := Vector3(-0.205, 0.560, 0.215)  ## Its middle, in front of the hip, where the arm beside it swings free.


## The strap lies a little off any coat, as that of a pack does.
static func _bag(m: MeshKit, wide := 0.0) -> void:
	var cloth := Color(Wardrobe.about("small_bag").base)
	var strap := [BAG + Vector3(-0.075, 0.055, -0.045), Vector3(-0.268, 0.66, 0.050), Vector3(-0.240, 0.74, -0.105), Vector3(-0.110, 0.86, -0.200), Vector3(0.050, 0.965, -0.140), Vector3(0.140, 1.000, -0.010), Vector3(0.118, 0.935, 0.125), Vector3(0.020, 0.800, 0.218), Vector3(-0.085, 0.690, 0.250), BAG + Vector3(0.062, 0.060, 0.015)]
	var out := func(p: Vector3) -> Vector3:
		var k := 1.0 + wide * 0.34 * smoothstep(1.00, 0.72, p.y)
		return Vector3(p.x * k, p.y + wide * 0.02, p.z * k)
	m.stuff = "smooth"
	m.tube(strap.map(out), [0.014, 0.015, 0.016, 0.016, 0.016, 0.017, 0.016, 0.016, 0.015, 0.014], Color("7a4a30"), 5, 26)
	_pouch(m, Transform3D(Basis(Vector3.UP, -0.62), out.call(BAG)), cloth)
	m.stuff = ""


## The bag itself: a round pouch with a flap, a cream edge and one button.
static func _pouch(m: MeshKit, at: Transform3D, cloth: Color) -> void:
	m.xf = at
	m.stuff = "cloth"
	m.ball(Vector3.ZERO, Vector3(0.100, 0.088, 0.050), cloth, 16, 10)
	m.surf(14, 8, func(u: float, v: float) -> Vector3:  # The flap, over the top and half way down.
		var x := (u - 0.5) * 2.0
		var a := lerpf(-0.75, 1.75 - 0.55 * x * x, v)
		return Vector3(x * 0.094 * (1.0 - 0.10 * v), cos(a) * 0.095 * sqrt(1.0 - 0.55 * x * x), sin(a) * 0.060 * sqrt(1.0 - 0.45 * x * x)), func(_u: float, v: float, _p: Vector3) -> Color:
			return CREAM if v > 0.90 else cloth.darkened(0.16), false, false)
	m.stuff = "smooth"
	m.ball(Vector3(0, -0.006, 0.062), Vector3(0.019, 0.019, 0.010), Color("f3d078"), 9, 5)
	m.xf = Transform3D.IDENTITY


static func _arm(m: MeshKit, sleeve: Color, s: float, sleeved: bool) -> void:
	var own := Color("7d9a78") == sleeve
	var thick := [0.082, 0.080, 0.078] if sleeved else [0.072, 0.066, 0.060]
	m.tube([Vector3(0, 0.08, 0), Vector3(0, 0.068, 0), Vector3(0, 0.04, 0), Vector3(0, 0.0, 0), Vector3(s * 0.05, -0.10, 0.0), Vector3(s * 0.1, -0.2, 0.0), Vector3(s * 0.108, -0.28, 0.015), Vector3(s * 0.11, -0.36, 0.03)],
			[0.004, thick[0] * 0.6, thick[0] * 0.9, thick[0], thick[0], thick[1], thick[1], thick[2]], sleeve, 9, 14)
	m.ball(Vector3(s * 0.11, -0.41, 0.03), Vector3(0.058, 0.068, 0.062), SKIN, 9, 6)
	m.ball(Vector3(s * 0.075, -0.405, 0.070), Vector3(0.024, 0.034, 0.024), SKIN, 7, 5)  # A thumb.
	if own:  # Turned-back cuffs, the only part of a jacket's sleeve that is a patch.
		m.tube([Vector3(s * 0.108, -0.31, 0.022), Vector3(s * 0.111, -0.37, 0.031)], [0.092, 0.092], Color("e9b44c"), 8, 1)


static func _leg(m: MeshKit, trousers: Color) -> void:
	m.tube([Vector3(0, 0.02, 0), Vector3(0, -0.08, 0), Vector3(0, -0.165, 0), Vector3(0, -0.24, 0), Vector3(0, -0.31, 0)], [0.085, 0.085, 0.082, 0.080, 0.078], trousers, 9, 8)


## The sole is at -0.42, below the hip it hangs from.
static func _shoe(m: MeshKit, color: Color) -> void:
	m.ball(Vector3(0, -0.35, 0.05), Vector3(0.1, 0.075, 0.15), color, 11, 7)


# --- On a line --------------------------------------------------------------------------------------------------------


static func _sheet(m: MeshKit, nu: int, nv: int, shape: Callable, color: Variant) -> void:
	m.surf(nu, nv, func(u: float, v: float) -> Vector3: return shape.call(u, v) + Vector3(0, 0, 0.03 * sin(u * 7.0 + v * 2.0) * v), color, false, false,
		func(_u: float, v: float) -> float: return v * v * 0.10)


## A top with its arms out along the line, pegged at the shoulders.
static func _top(m: MeshKit, wide: float, long: float, color: Variant, sleeve: Color, flare := 0.08) -> void:
	_sheet(m, 8, 12, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * (wide + flare * v), -0.02 - long * v - 0.03 * sin(u * PI) * (1.0 - v), 0), color)
	for s: float in [-1.0, 1.0]:
		_sheet(m, 3, 5, func(u: float, v: float) -> Vector3:
			return Vector3(s * (wide * 0.5 - 0.02 + v * 0.10 + (u - 0.5) * 0.13), -0.04 - v * 0.36 + (u - 0.5) * -0.03 * s, -0.012), sleeve)
		m.box(Vector3(s * wide * 0.36, 0.01, 0), Vector3(0.03, 0.09, 0.04), Color("e2cfa4"))


static func _hung(m: MeshKit, id: String) -> void:
	if Linen.PIECES.has(id):
		LinenModels.hung(m, id)
		return
	if Knitted.is_knitted(id) and Wardrobe.about(id).slot != "head":
		KnittedModels.hung(m, id)
		return
	match id:
		"winter_coat":
			ClothModels.coat_hung(m)
		"yellow_coat":
			_top(m, 0.34, 0.68, Color("f2b632"), Color("f2b632"), 0.14)
			for i in 3:
				m.ball(Vector3(0, -0.16 - i * 0.15, 0.022), Vector3(0.022, 0.022, 0.012), Color("7f624c"), 6, 4)
			m.tube([Vector3(-0.09, -0.035, 0.015), Vector3(0, -0.075, 0.02), Vector3(0.09, -0.035, 0.015)], [0.03, 0.035, 0.03], RED, 6, 6)
		"striped_shirt":
			_top(m, 0.34, 0.54, func(_u: float, v: float, _p: Vector3) -> Color: return Color("3f918f") if roundi(v * 12) % 3 == 1 else CREAM, CREAM)
		"patchwork_jacket":
			var patches := [Color("7d9a78"), RED, Color("7d9a78"), Color("e9b44c"), Color("7d9a78"), Color("6f8fa8"), Color("7d9a78"), CREAM]
			_top(m, 0.36, 0.58, func(u: float, v: float, _p: Vector3) -> Color: return patches[(int(u * 3.99) * 3 + int(v * 3.99) * 5) % 8], Color("7d9a78"), 0.10)
			m.tube([Vector3(-0.09, -0.035, 0.015), Vector3(0, -0.075, 0.02), Vector3(0.09, -0.035, 0.015)], [0.035, 0.04, 0.035], CREAM, 6, 6)
		"dungarees":
			var blue := Color("557d9c")
			_sheet(m, 4, 4, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * (0.20 + 0.12 * v), -0.10 - 0.20 * v, 0), blue)
			for s: float in [-1.0, 1.0]:
				_sheet(m, 4, 9, func(u: float, v: float) -> Vector3: return Vector3(s * (0.085 + 0.035 * v) + (u - 0.5) * 0.165, -0.29 - 0.46 * v, 0.004), blue)
				m.stick(Vector3(s * 0.09, 0.01, 0), Vector3(s * 0.085, -0.12, 0.01), 0.018, blue, 5)
				m.ball(Vector3(s * 0.085, -0.13, 0.022), 0.022, Color("f3d078"), 6, 4)
				m.box(Vector3(s * 0.09, 0.02, 0), Vector3(0.03, 0.08, 0.04), Color("e2cfa4"))
		"apron":
			var green := Color("6fa56a")
			_sheet(m, 4, 4, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * (0.20 + 0.06 * v), -0.11 - 0.20 * v, 0), green)
			_sheet(m, 8, 8, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * (0.40 + 0.08 * v), -0.30 - 0.36 * v, 0.004), green)
			_sheet(m, 4, 4, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.17, -0.39 - 0.12 * v, 0.022), Color("f3d078"))
			for s: float in [-1.0, 1.0]:
				m.stick(Vector3(s * 0.09, 0.01, 0), Vector3(s * 0.085, -0.13, 0.008), 0.014, green, 5)
				m.tube([Vector3(s * 0.20, -0.31, 0.0), Vector3(s * 0.25, -0.42, 0.01), Vector3(s * 0.24, -0.58, 0.015)], [0.012, 0.012, 0.012], CREAM.darkened(0.12), 5, 6)
				m.box(Vector3(s * 0.09, 0.02, 0), Vector3(0.03, 0.08, 0.04), Color("e2cfa4"))
		"sun_dress":
			var gold := Color("f2a03c")
			_sheet(m, 10, 16, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * (0.25 + 0.30 * smoothstep(0.34, 1.0, v)), -0.10 - 0.61 * v, 0),
				func(_u: float, v: float, _p: Vector3) -> Color: return CREAM if v > 0.92 else Color("4f7f86") if roundi(v * 16) in [5, 6] else gold)
			for s: float in [-1.0, 1.0]:
				m.stick(Vector3(s * 0.09, 0.01, 0), Vector3(s * 0.09, -0.12, 0.006), 0.014, gold, 5)
				m.box(Vector3(s * 0.09, 0.02, 0), Vector3(0.03, 0.08, 0.04), Color("e2cfa4"))
		"night_shirt":
			var blue := Color("8fa9d6")
			_top(m, 0.34, 0.74, func(u: float, _v: float, _p: Vector3) -> Color: return CREAM if roundi(u * 8) % 3 == 0 else blue, blue, 0.16)
			for i in 3:
				m.ball(Vector3(0, -0.13 - i * 0.10, 0.022), Vector3(0.018, 0.018, 0.010), Color("f3d078"), 6, 4)
		"fishers_jumper":
			var wool := Color("9c3b4a")
			_top(m, 0.38, 0.54, func(u: float, v: float, _p: Vector3) -> Color:
				var row := roundi(v * 12)
				return CREAM if row in [3, 5] or row == 4 and roundi(u * 8) % 2 else wool, wool, 0.03)
			m.tube([Vector3(-0.10, -0.035, 0.012), Vector3(0, -0.07, 0.02), Vector3(0.10, -0.035, 0.012)], [0.040, 0.044, 0.040], wool, 7, 6)
		"shawl":
			var wool := Color("8a6fb5")
			_sheet(m, 10, 10, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.66 * (1.0 - 0.86 * v), 0.0 - 0.56 * v - 0.05 * sin(u * PI), 0),
				func(u: float, v: float, _p: Vector3) -> Color: return CREAM if roundi(v * 10) == 3 or absf(u - 0.5) > 0.44 else wool)
			for s: float in [-1.0, 1.0]:
				m.box(Vector3(s * 0.26, 0.0, 0), Vector3(0.03, 0.09, 0.05), Color("e2cfa4"))
		"rain_boots":  # Upside down, so they drain.
			for s: float in [-1.0, 1.0]:
				m.xf = Transform3D(Basis(Vector3.BACK, PI) * Basis(Vector3.UP, 0.15 * s), Vector3(s * 0.150, -0.46, 0.02))
				_boot(m)
				m.xf = Transform3D.IDENTITY
				m.box(Vector3(s * 0.150, -0.02, 0.02), Vector3(0.03, 0.11, 0.05), Color("e2cfa4"))
		"sandals", "slippers", "walking_boots":  # By the heel, soles to the back.
			for s: float in [-1.0, 1.0]:
				m.xf = Transform3D(Basis(Vector3.BACK, 0.12 * s) * Basis(Vector3.RIGHT, 1.35), Vector3(s * 0.125, -0.16, 0.06)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.36, 0))
				if id == "sandals":
					_sandal_alone(m)
				elif id == "slippers":
					_slipper(m)
				else:
					_walking_boot(m)
				m.xf = Transform3D.IDENTITY
				m.box(Vector3(s * 0.125, -0.02, 0.02), Vector3(0.03, 0.11, 0.05), Color("e2cfa4"))
		"small_bag":
			_pouch(m, Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3(0, -0.46, 0.03)), Color(Wardrobe.about(id).base))
			m.stuff = "smooth"
			m.tube([Vector3(-0.17, -0.38, 0.02), Vector3(-0.13, -0.18, 0.01), Vector3(0, 0.0, 0), Vector3(0.13, -0.18, 0.01), Vector3(0.17, -0.38, 0.02)], [0.018, 0.018, 0.018, 0.018, 0.018], Color("7a4a30"), 6, 20)
			m.stuff = ""
			m.box(Vector3(0, 0.02, 0), Vector3(0.03, 0.09, 0.05), Color("e2cfa4"))
		"odd_socks":
			for s: float in [-1.0, 1.0]:
				Cove.sock(m, Vector3(s * 0.085, -0.03, 0.0), Color(Wardrobe.about(id).base), 1.35)
		"scarf":
			for side: Array in [[0.03, 0.78], [-0.025, 0.56]]:
				_sheet(m, 3, 12, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.17 + side[0] * 0.8, 0.012 - side[1] * v, side[0]),
					func(_u: float, v: float, _p: Vector3) -> Color: return _scarf_color(v))
			m.box(Vector3(0, 0.02, 0), Vector3(0.03, 0.09, 0.05), Color("e2cfa4"))
		"bow", "neckerchief", "bell_ribbon":
			m.xf = Transform3D(Basis(Vector3.RIGHT, 0.35).scaled(Vector3(0.20, 0.20, 0.10)), Vector3(0, -0.21, 0))
			Outfit._band(m, id)
			m.xf = Transform3D(Basis.from_scale(Vector3.ONE * 0.20), Vector3(0, -0.245, 0.095))
			Outfit._front(m, id)
			m.xf = Transform3D.IDENTITY
			m.box(Vector3(0, 0.01, -0.02), Vector3(0.03, 0.09, 0.05), Color("e2cfa4"))
		_:  # Hats hang by the brim, crown to the front.
			m.xf = Transform3D(Basis(Vector3.RIGHT, 1.25).scaled(Vector3.ONE * 0.72), Vector3(0, {"woolly_hat": -0.26, "flower_crown": -0.25, "straw_hat": -0.40, "shell_hat": -0.30, "gumnut_hat": -0.30, "paper_hat": -0.34, "night_cap": -0.28, "knit_hat": -0.26, "knit_bobble": -0.26, "knit_ears": -0.26, "knit_long_cap": -0.27, "knit_flat_cap": -0.33}.get(id, -0.35), 0.04))
			_hat(m, id)
			m.xf = Transform3D.IDENTITY
			m.box(Vector3(0, 0.01, 0.01), Vector3(0.03, 0.09, 0.05), Color("e2cfa4"))
