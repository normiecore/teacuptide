class_name FolkModels
extends RefCounted
## The people met ashore. Each is a PersonModel with clothes of their own, put together from the same few parts as the
## player: a coat or a dress, something on the head, a way of holding themselves, and one thing they are never without.


const ALL := ["bartle", "nell", "ines", "baker", "mapmaker", "choir_low", "choir_high", "postie", "gardener", "boat_child", "holiday", "p", "olive", "tam", "keyholder", "roofer", "pianist"]


## Somebody by name. A name it doesn't know gives a plain person.
static func make(look: Look, id: String) -> PersonModel:
	var p := FolkPerson.new()
	become(p, look, id)
	return p


static func become(p: PersonModel, look: Look, id: String) -> void:
	if id in ALL:
		Callable(FolkModels, "_" + id).call(p, look)
	else:
		p.build(look)


static func nell(look: Look) -> PersonModel:
	return make(look, "nell")


## Nell when she was small, or half grown, for what is remembered of her. `tall` is 0.56 for the smallest.
static func young_nell(look: Look, tall := 0.56) -> PersonModel:
	var p := FolkPerson.new()
	_young_nell(p, look, tall)
	return p


static func young_bartle(look: Look) -> PersonModel:
	var p := FolkPerson.new()
	_bartle(p, look, true)
	return p


static func ines(look: Look) -> PersonModel:
	return make(look, "ines")


## What has changed about somebody since they were first met: Fitch once his glasses are back, and Dot on the day somebody
## else has her bag.
static func today(p: PersonModel, id: String, sim: Sim) -> PersonModel:
	if id == "mapmaker" and Favours.is_told(sim, "m_fitch_glasses"):
		p.keeps[-1].at = {"": ["head", _at(0, 1.438, 0.0, Vector3(0, 0, 0.05))]}
	elif id == "postie" and Favours.is_told(sim, "m_dot_off") and not Favours.is_told(sim, "m_dot_same"):
		p.keeps[0].at = {}
	return p


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all(look: Look) -> void:
	for id: String in ALL:
		make(look, id).queue_free()
	for tall: float in [0.56, 0.78]:
		young_nell(look, tall).queue_free()


static var _made := {}


static func _keep(key: String, draw: Callable, seed_value := 9) -> Mesh:
	if not _made.has(key):
		var m := MeshKit.new(seed_value)
		m.usual = "cloth"
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


## Puts somebody together. `own` is what PersonModel.build_own takes, without the arms, and with: skin, outline, deep,
## face, hair, back and brows (meshes for the head), things (joint name to mesh) and keeps (see FolkPerson).
static func _fit(p: PersonModel, look: Look, own: Dictionary) -> void:
	p.rig.free()
	var rig := FolkRig.new()
	p.rig = rig
	rig.lighten_shadow()
	for part: Array in [["face", "head"], ["hair", "head"], ["back", "tail"], ["brows", "brows"]]:
		if own.has(part[0]):
			rig.head.append([own[part[0]], part[1]])
	if own.has("face"):
		var eye: Color = Color(HeadModels.EYES.get(own.looks.get("eyes", "dark"), HeadModels.EYES.dark))
		var size: float = own.get("eye", 1.0)
		rig.head.append_array([[_head("%s %.2f" % [eye.to_html(false), size], "eyes", FolkHeads.eyes.bind(eye, size)), "eyes"],
			[_head("all", "shut", FolkHeads.shut), "shut"], [_head("all", "smile", FolkHeads.smile), "smile"], [_head("all", "mouth", FolkHeads.mouth), "mouth"]])
	rig.things = own.get("things", {})
	p.build_own(look, own)
	if p is FolkPerson:
		p.keeps = own.get("keeps", [])
		p.stoop = own.get("stoop", 0.0)
		p.outline = own.outline
		p.deep = own.get("deep", 0.86)
		p.forward = own.get("forward", maxf(0.0, FolkClothes.girth(own.outline, 0.62) * p.deep * own.get("broad", 1.0) - 0.25))


static func _head(who: String, part: String, draw: Callable) -> Mesh:
	return _keep(who + " " + part, func(m: MeshKit) -> void:
		m.glow = -2.62  # Keeps faces out of deep shade.
		m.stuff = {"hat": "cloth", "face": "", "hair": "hair", "brows": "hair", "tail": "hair", "bun": "hair", "eyes": "eye", "glasses": "smooth"}.get(part, "skin")
		draw.call(m))


static func _at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


# --- Three who have been here from the start ----------------------------------------------------------------------


## Bartle waits for a ferry in a blue coat, a flat cap and a white beard. The ticket is in the band of his cap, to be sure.
## `young` is him on his first crossing: dark hair, and nothing on his lip yet.
static func _bartle(p: PersonModel, look: Look, young := false) -> void:
	var skin := Color("ecbd98")
	var coat := Color("3f74a0")
	var white := Color("4a352a") if young else Color("ece7dd")
	var who := "young_bartle" if young else "bartle"
	var tweed := Color("8a7460")
	var outline := [[0.985, 0.150], [0.92, 0.210], [0.78, 0.255], [0.62, 0.285], [0.48, 0.312], [0.372, 0.325], [0.358, 0.29]]
	_fit(p, look, {"looks": {"eyes": "blue"}, "outline": outline,
		"torso": _keep("bartle", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, coat)
			FolkClothes.strap(m, outline, 0.86, [[PI * 0.5, 0.84], [PI * 0.5, 0.60], [PI * 0.5, 0.372]], 0.010, coat.darkened(0.30), 0.004)
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, 0.86, 0.965, 0.80, Vector2(0.24, 0.10), coat.darkened(0.16), 0.022, PI * 0.5 + s * 0.40, 6, 5)
				FolkClothes.panel(m, outline, 0.86, 0.560, 0.505, Vector2(0.24, 0.24), coat.darkened(0.16), 0.020, PI * 0.5 + s * 0.78, 6, 3)
				for i in 3:
					FolkClothes.button(m, outline, 0.86, PI * 0.5 + s * 0.24, 0.745 - i * 0.105, 0.026, Color("e2bc62"))),
		"hat": _head("bartle", "hat", func(m: MeshKit) -> void:
			m.ball(Vector3(0, 0.075, -0.020), Vector3(0.372, 0.115, 0.350), func(u: float, v: float, _p: Vector3) -> Color:
				return tweed.lightened(0.10) if (roundi(u * 16.0) + roundi(v * 7.0)) % 2 else tweed, 16, 7)
			m.ball(Vector3(0, 0.012, 0.275), Vector3(0.225, 0.030, 0.150), tweed.darkened(0.16), 12, 5)
			m.ball(Vector3(0, 0.190, -0.02), 0.024, tweed.darkened(0.16), 6, 4)
			FolkClothes.block(m, Vector3(0.265, 0.105, 0.225), Vector3(0.058, 0.040, 0.010), Color("fbf1da"), Vector3(-0.25, 0.85, 0.20), 0.25, 8, 4)
			FolkClothes.block(m, Vector3(0.272, 0.107, 0.232), Vector3(0.018, 0.041, 0.010), Color("d9573f"), Vector3(-0.25, 0.85, 0.20), 0.25, 8, 4)),
		"face": _head(who, "face", func(m: MeshKit) -> void:
			FolkHeads.face(m, skin, Vector3(0.044, 0.042, 0.044), 1.0, true)
			if not young:
				FolkHeads.beard(m, white)
				FolkHeads.moustache(m, white.lightened(0.10), 0.100, 0.032)),
		"hair": _head(who, "hair", func(m: MeshKit) -> void: FolkHeads.short(m, white, false, true)),
		"brows": _head(who, "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, white, 0.020, 0.090, -0.004, 0.012)),
		"arm": func(s: float) -> Mesh: return _keep("bartle arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, coat.darkened(0.16))),
		"leg": _keep("bartle leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("6b5a4c"))),
		"shoe": _keep("bartle shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("5d4a40"), Color("3f332e")))})


## Rolled sleeves, a red scarf over her hair, and a blue apron with a pocket full of pegs.
static func _nell(p: PersonModel, look: Look) -> void:
	var skin := Color("f2cda4")
	var dress := Color("f0dfbd")
	var apron := Color("3f83a8")
	var red := Color("d2513f")
	var sand := Color("d6a862")
	var outline := [[0.985, 0.145], [0.92, 0.205], [0.78, 0.245], [0.68, 0.252], [0.54, 0.300], [0.375, 0.345], [0.360, 0.31]]
	_fit(p, look, {"looks": {"eyes": "green"}, "outline": outline,
		"torso": _keep("nell", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, func(u: float, _v: float, _p: Vector3) -> Color: return dress.darkened(0.12) if roundi(u * 18.0) % 2 else dress, 0.86, 18)
			FolkClothes.panel(m, outline, 0.86, 0.72, 0.400, Vector2(1.05, 1.20), apron, 0.022)
			FolkClothes.panel(m, outline, 0.86, 0.900, 0.68, Vector2(0.55, 0.72), apron, 0.020, PI * 0.5, 8, 4)
			FolkClothes.strap(m, outline, 0.86, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.705]), 0.018, apron.darkened(0.18), 0.014, 4, 13)
			for i in 4:  # The pegs, and the pocket in front of them.
				var at := FolkClothes.on(outline, 0.86, PI * 0.5 + (i - 1.5) * 0.19, 0.625, 0.032)
				m.tube([at - Vector3(0, 0.05, 0), at + Vector3((1.5 - i) * -0.010, 0.040, 0)], [0.017, 0.015], Color("e8bf7c"), 5, 1)
			FolkClothes.panel(m, outline, 0.86, 0.620, 0.485, Vector2(0.50, 0.46), apron.lightened(0.22), 0.026, PI * 0.5, 8, 4, 0.022)
			FolkClothes.collar(m, dress.darkened(0.06), 0.155, 0.032)),
		"hat": _head("nell", "hat", func(m: MeshKit) -> void:
			m.ball(Vector3(0, -0.015, -0.055), Vector3(0.366, 0.222, 0.325), func(u: float, v: float, _p: Vector3) -> Color:
				return Color("f7efdf") if roundi(u * 20.0) % 4 == (0 if roundi(v * 10.0) % 4 == 1 else 2) and roundi(v * 10.0) % 2 else red, 20, 10)
			for s: float in [-1.0, 1.0]:
				m.ball(Vector3(s * 0.090, 0.215, 0.060), Vector3(0.095, 0.052, 0.046), red, 9, 5)
			m.ball(Vector3(0, 0.205, 0.070), 0.044, red.darkened(0.14), 7, 5)),
		"face": _head("nell", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.032, 0.026, 0.028), 1.02, true, false, 1.15)),
		"hair": _head("nell", "hair", func(m: MeshKit) -> void: FolkHeads.bob(m, sand, true)),
		"brows": _head("nell", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, sand.darkened(0.25), 0.012)),
		"arm": func(s: float) -> Mesh: return _keep("nell arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, dress, skin, true, dress.darkened(0.10))),
		"leg": _keep("nell leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("6d7f86"))),
		"shoe": _keep("nell shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("8a4f3c"), Color("5d4034"))),
		"things": {"sheet": _keep("nell sheet", FolkThings.sheet)},
		"keeps": [{"thing": "sheet", "at": {"fold": ["hands", Transform3D.IDENTITY]}, "stir": _folded}]})


## The same hair, a coat that was bought to grow into, boots, and a scarf as long as she is.
static func _young_nell(p: PersonModel, look: Look, tall: float) -> void:
	var skin := Color("f2cda4")
	var coat := Color("3f83a8")
	var red := Color("d2513f")
	var sand := Color("e0b46e")
	var size := "young %.2f" % tall
	var outline := [[0.985, 0.160], [0.92, 0.235], [0.78, 0.290], [0.62, 0.315], [0.48, 0.345], [0.40, 0.350], [0.370, 0.315], [0.360, 0.25]]
	_fit(p, look, {"looks": {"eyes": "green"}, "eye": 1.12, "tall": tall, "broad": lerpf(0.76, 0.88, inverse_lerp(0.56, 0.78, tall)), "head": lerpf(0.86, 0.92, inverse_lerp(0.56, 0.78, tall)), "outline": outline, "deep": 0.90,
		"torso": _keep("young_nell", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, coat, 0.90, 18, 12)
			for i in 3:
				FolkClothes.button(m, outline, 0.90, PI * 0.5, 0.80 - 0.13 * i, 0.028, Color("e8bf7c"))
			FolkClothes.collar(m, red, 0.200, 0.075)
			for tail in 2:  # Down the front, and it reaches the boots.
				var a := PI * 0.5 + 0.42 + 0.22 * tail
				m.surf(4, 8, func(u: float, v: float) -> Vector3:
					return FolkClothes.on(outline, 0.90, a + (u - 0.5) * 0.36, lerpf(0.96, 0.44 + 0.12 * tail, v), 0.030 + 0.012 * tail), func(_u: float, v: float, _p: Vector3) -> Color: return Color("f3e3c4") if roundi(v * 8.0) in [6, 8] else red, false, false)),
		"face": _head("young_nell", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.028, 0.020, 0.022), 1.03, false, true, 1.15)),
		"hair": _head("young_nell", "hair", func(m: MeshKit) -> void: FolkHeads.bob(m, sand)),
		"brows": _head("young_nell", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, sand.darkened(0.25), 0.011, 0.070, 0.018)),
		"arm": func(s: float) -> Mesh: return _keep("%s arm %d" % [size, s], func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, coat.darkened(0.14), 1.0, null, tall)),
		"leg": _keep("young_nell leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("6d7f86"))),
		"shoe": null,
		"over": _keep("young_nell boot", func(m: MeshKit) -> void: FolkClothes.boot(m, Color("b9573f"), Color("e8dcc0"), Color("5d4034"), -0.250))})


## Washing as it is opened out, brought together and folded over between two hands.
static func _folded(p: FolkPerson) -> Transform3D:
	var k := fposmod(p.habit_t, 6.0)
	var over := maxf(1.0 - smoothstep(0.1, 0.9, k), smoothstep(3.1, 4.0, k))
	return Transform3D(Basis.from_scale(Vector3(lerpf(0.44, 1.0, p.open_wide()), lerpf(1.0, 0.46, over), lerpf(1.0, 2.2, over))), Vector3.ZERO)


## Round, in a bathing robe with wide blue stripes, a towel wound about her head and another on her shoulder. All dry.
static func _olive(p: PersonModel, look: Look) -> void:
	var skin := Color("b97a56")
	var cream := Color("f6eedb")
	var blue := Color("3f78b0")
	var coral := Color("e58a6c")
	var hair := Color("8f8a88")
	var outline := [[0.985, 0.150], [0.92, 0.225], [0.78, 0.280], [0.64, 0.305], [0.50, 0.330], [0.330, 0.345], [0.315, 0.31]]
	_fit(p, look, {"looks": {"eyes": "brown"}, "tall": 0.96, "broad": 1.12, "outline": outline,
		"torso": _keep("olive", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, func(u: float, _v: float, _p: Vector3) -> Color: return blue if roundi(u * 20.0) % 4 < 2 else cream, 0.86, 20)
			FolkClothes.strap(m, outline, 0.86, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.640]), 0.026, coral, 0.014, 5, 13)
			FolkClothes.strap(m, outline, 0.86, [[PI * 0.5 + 0.10, 0.63], [PI * 0.5 + 0.16, 0.54], [PI * 0.5 + 0.14, 0.45]], 0.020, coral, 0.022)
			FolkClothes.strap(m, outline, 0.86, [[PI * 0.5 - 0.10, 0.63], [PI * 0.5 - 0.14, 0.56], [PI * 0.5 - 0.20, 0.50]], 0.020, coral, 0.022)
			for s: float in [-1.0, 1.0]:
				FolkClothes.strap(m, outline, 0.86, [[PI * 0.5 + s * 0.62, 0.965], [PI * 0.5 + s * 0.32, 0.82], [PI * 0.5 + s * 0.04, 0.68]], 0.030, cream, 0.010)
			FolkClothes.panel(m, outline, 0.86, 0.975, 0.63, Vector2(0.27, 0.27), coral.lightened(0.10), 0.034, PI * 0.5 - 0.86, 6, 6)
			FolkClothes.panel(m, outline, 0.86, 0.700, 0.665, Vector2(0.275, 0.275), cream, 0.040, PI * 0.5 - 0.86, 6, 2)
			FolkClothes.collar(m, cream, 0.170, 0.046)),
		"hat": _head("olive", "hat", func(m: MeshKit) -> void:
			var towel := func(u: float, v: float, _p: Vector3) -> Color: return cream if roundi((u + v * 0.35) * 24.0) % 4 else coral
			m.stuff = "cloth"
			m.ball(Vector3(0, 0.050, -0.045), Vector3(0.372, 0.205, 0.338), towel, 22, 10)
			m.ball(Vector3(0.02, 0.255, -0.060), Vector3(0.215, 0.130, 0.200), towel, 18, 8)
			m.tube([Vector3(0.20, 0.10, 0.17), Vector3(0.02, 0.200, 0.215), Vector3(-0.15, 0.285, 0.08), Vector3(-0.10, 0.355, -0.08)], [0.030, 0.052, 0.046, 0.018], cream.darkened(0.06), 7, 9)
			m.stuff = ""),
		"face": _head("olive", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.036, 0.030, 0.032), 1.06, true, false, 1.2)),
		"hair": _head("olive", "hair", func(m: MeshKit) -> void: FolkHeads.short(m, hair, true, true)),
		"brows": _head("olive", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, hair.darkened(0.25), 0.013, 0.085, 0.010)),
		"arm": func(s: float) -> Mesh: return _keep("olive arm %d" % s, func(m: MeshKit) -> void:
			m.usual = "smooth"
			FolkClothes.arm(m, s, blue, skin, true, cream, 1.12)),
		"leg": _keep("olive leg", func(m: MeshKit) -> void:
			m.usual = "smooth"
			FolkClothes.leg(m, skin)),
		"shoe": _keep("olive shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, coral, Color("f6eedb"))),
		"things": {"sheet": _keep("nell sheet", FolkThings.sheet)},
		"keeps": [{"thing": "sheet", "at": {"fold": ["hands", Transform3D.IDENTITY]}, "stir": _folded}]})


## A long green coat, large round glasses and short dark hair. The notebook goes everywhere with her.
static func _ines(p: PersonModel, look: Look) -> void:
	var skin := Color("dca67a")
	var coat := Color("6b8f4a")
	var brass := Color("e2bc62")
	var hair := Color("2f2831")
	var outline := [[0.985, 0.145], [0.92, 0.200], [0.78, 0.240], [0.64, 0.255], [0.48, 0.290], [0.352, 0.325], [0.338, 0.29]]
	_fit(p, look, {"looks": {"eyes": "brown"}, "tall": 1.02, "broad": 0.96, "outline": outline,
		"torso": _keep("ines", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, coat)
			FolkClothes.strap(m, outline, 0.86, [[PI * 0.5, 0.86], [PI * 0.5, 0.60], [PI * 0.5, 0.352]], 0.009, coat.darkened(0.30), 0.004)
			for i in 3:
				FolkClothes.button(m, outline, 0.86, PI * 0.5 - 0.12, 0.82 - i * 0.125, 0.024, brass)
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, 0.86, 0.560, 0.455, Vector2(0.27, 0.27), coat.darkened(0.15), 0.022, PI * 0.5 + s * 0.74, 6, 4)
			FolkClothes.collar(m, Color("e8b04a"), 0.160, 0.052)
			m.ball(Vector3(0.075, 0.925, 0.215), Vector3(0.048, 0.060, 0.034), Color("e8b04a"), 7, 5)),
		"face": _head("ines", "face", func(m: MeshKit) -> void:
			FolkHeads.face(m, skin, Vector3(0.028, 0.022, 0.024), 0.97)
			for s: float in [-1.0, 1.0]:
				m.tube(range(9).map(func(i: int) -> Vector3:
					var a := i * TAU / 8.0
					return Vector3(s * 0.115 + cos(a) * 0.082, 1.240 + sin(a) * 0.082, 0.316 - 0.03 * absf(cos(a) * s + 0.4))), range(9).map(func(_i: int) -> float: return 0.0115), brass, 4, 14)
				m.tube([Vector3(s * 0.195, 1.25, 0.285), Vector3(s * 0.285, 1.245, 0.15), Vector3(s * 0.318, 1.225, 0.02)], [0.009, 0.009, 0.009], brass, 4, 3)
			m.tube([Vector3(-0.037, 1.250, 0.303), Vector3(0, 1.262, 0.310), Vector3(0.037, 1.250, 0.303)], [0.009, 0.009, 0.009], brass, 4, 2)),
		"hair": _head("ines", "hair", func(m: MeshKit) -> void:
			FolkHeads.bob(m, hair)
			m.xf = Transform3D(Basis.from_euler(Vector3(-0.30, 1.75, 0)), Vector3(0.02, 1.560, -0.12)).scaled_local(Vector3(1, 1, 3.0))
			FolkThings.pencil(m)  # One is always up here, forgotten.
			m.xf = Transform3D.IDENTITY),
		"brows": _head("ines", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, hair, 0.012, 0.080, 0.014)),
		"arm": func(s: float) -> Mesh: return _keep("ines arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, coat.darkened(0.15), 0.96)),
		"leg": _keep("ines leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("4c4a52"))),
		"shoe": _keep("ines shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("8c4f42"))),
		"things": {"book": _keep("ines book", FolkThings.book), "pencil": _keep("mapmaker pencil", FolkThings.pencil)},
		"keeps": [
			{"thing": "book", "a": Vector3(-0.125, -0.045, 0.030), "at": {"": _at(-0.03, 0.745, 0.405, Vector3(0.55, 0, 0)), "eat": ["ground", _at(-0.55, 0.03, 0.15)]}},
			{"thing": "pencil", "at": {"": ["hand_b", _at(-0.030, -0.055, 0.0, Vector3(PI * 0.75, 0, 0))]}}]})


# --- The baker ----------------------------------------------------------------------------------------------------


## Broad and in no hurry: a cream apron over a shirt the colour of crust, sleeves rolled up, dark hair to the
## jaw under a soft cap, flour on both hands and one cheek, and a flat round basket on the hip with a cloth over what is in it.
static func _baker(p: PersonModel, look: Look) -> void:
	var skin := Color("c68a5e")
	var shirt := Color("b5573a")
	var cream := Color("f6ecd6")
	var flour := Color("fbf6ea")
	var dark := Color("4a3026")
	var outline := [[0.99, 0.150], [0.92, 0.215], [0.78, 0.280], [0.62, 0.318], [0.50, 0.322], [0.40, 0.305], [0.365, 0.285], [0.355, 0.24]]
	var deep := 0.93
	_fit(p, look, {"looks": {"eyes": "brown"}, "tall": 0.98, "broad": 1.16, "outline": outline, "deep": deep,
		"torso": _keep("baker", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, shirt, deep)
			FolkClothes.panel(m, outline, deep, 0.75, 0.405, Vector2(1.10, 1.32), cream, 0.024)
			FolkClothes.panel(m, outline, deep, 0.925, 0.70, Vector2(0.62, 0.80), cream, 0.022, PI * 0.5, 8, 4)
			FolkClothes.panel(m, outline, deep, 0.60, 0.50, Vector2(0.42, 0.42), cream.darkened(0.10), 0.016, PI * 0.5, 6, 4, 0.024)
			FolkClothes.strap(m, outline, deep, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.735]), 0.020, cream.darkened(0.16), 0.014, 4, 13)
			for s: float in [-1.0, 1.0]:
				FolkClothes.strap(m, outline, deep, [[PI * 0.5 + s * 0.50, 0.90], [PI * 0.5 + s * 0.72, 0.97]], 0.018, cream.darkened(0.10), 0.014)
			FolkClothes.collar(m, shirt.darkened(0.12), 0.165, 0.036)),
		"hat": _head("baker", "hat", func(m: MeshKit) -> void:
			m.ball(Vector3(0.02, 0.135, -0.030), Vector3(0.345, 0.125, 0.315), cream, 17, 7, 0.03)
			m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 12.0) * 0.315, 0.045, -0.035 + sin(i * TAU / 12.0) * 0.285)), range(13).map(func(_i: int) -> float: return 0.040), cream.darkened(0.09), 5, 14)),
		"face": _head("baker", "face", func(m: MeshKit) -> void:
			FolkHeads.face(m, skin, Vector3(0.036, 0.028, 0.030), 1.05, true, false, 1.15)
			m.ball(Vector3(0.205, 1.205, 0.222), Vector3(0.056, 0.036, 0.018), flour, 8, 4)),
		"hair": _head("baker", "hair", func(m: MeshKit) -> void: FolkHeads.bob(m, dark, true)),
		"brows": _head("baker", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, dark, 0.013, 0.085, 0.006, 0.008)),
		"arm": func(s: float) -> Mesh: return _keep("baker arm %d" % s, func(m: MeshKit) -> void:
			FolkClothes.arm(m, s, shirt, skin, true, shirt.lightened(0.14), 1.10, skin.lerp(flour, 0.72))),
		"leg": _keep("baker leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("6a5a52"))),
		"shoe": _keep("baker shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("8a5a3c"), Color("5d4034"))),
		"things": {"basket": _keep("baker basket", FolkThings.basket)},
		"keeps": [{"thing": "basket", "a": Vector3(-0.185, 0.0, -0.150), "pole_a": Vector3(-1.0, 0.0, -0.8), "at": {
			"": _at(-0.430, 0.655, 0.375, Vector3(0.08, 0.0, 0.06)), "offer": _at(-0.06, 0.70, 0.575, Vector3(0.24, 0.5, 0)),
			"sit": _at(-0.02, 0.60, 0.575), "floor": _at(-0.02, 0.62, 0.575), "eat": ["ground", _at(-0.62, 0.065, 0.12)]}}]})


# --- The mapmaker -------------------------------------------------------------------------------------------------


## Tall and thin in a long mustard coat, curls standing up, a map tube longer than an arm across the back.
static func _mapmaker(p: PersonModel, look: Look) -> void:
	var skin := Color("80523a")
	var coat := Color("d79a34")
	var leather := Color("8a3f34")
	var brass := Color("e2bc62")
	var hair := Color("2f2831")
	var outline := [[0.985, 0.140], [0.92, 0.195], [0.78, 0.232], [0.62, 0.240], [0.46, 0.275], [0.345, 0.312], [0.332, 0.28]]
	var deep := 0.86
	_fit(p, look, {"looks": {"eyes": "dark"}, "tall": 1.16, "broad": 0.92, "outline": outline, "deep": deep, "forward": 0.16,
		"torso": _keep("mapmaker", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, coat, deep)
			FolkClothes.panel(m, outline, deep, 0.95, 0.80, Vector2(0.34, 0.10), Color("f6ecd6"), 0.012, PI * 0.5, 6, 3)
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, deep, 0.965, 0.77, Vector2(0.17, 0.15), coat.lightened(0.10), 0.020, PI * 0.5 + s * 0.44, 6, 5)
				FolkClothes.panel(m, outline, deep, 0.565, 0.47, Vector2(0.30, 0.30), coat.darkened(0.13), 0.022, PI * 0.5 + s * 0.72, 6, 4)
			FolkClothes.strap(m, outline, deep, [[PI * 0.5, 0.79], [PI * 0.5, 0.60], [PI * 0.5, 0.345]], 0.009, coat.darkened(0.28), 0.004)
			for i in 3:
				FolkClothes.button(m, outline, deep, PI * 0.5 - 0.10, 0.745 - i * 0.095, 0.021, brass)
			FolkClothes.strap(m, outline, deep, [[PI * 0.5 + 1.15, 0.975], [PI * 0.5 + 0.55, 0.865], [PI * 0.5 - 0.35, 0.715], [PI * 0.5 - 1.25, 0.600]], 0.020, leather, 0.012, 5)
			FolkClothes.collar(m, Color("3f7f86"), 0.150, 0.044)),
		"face": _head("mapmaker", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.040, 0.030, 0.030), 0.95)),
		"hair": _head("mapmaker", "hair", func(m: MeshKit) -> void: FolkHeads.curls(m, hair, 0.03)),
		"brows": _head("mapmaker", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, hair, 0.013, 0.090, 0.012, 0.018)),
		"arm": func(s: float) -> Mesh: return _keep("mapmaker arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, coat.darkened(0.13), 0.92)),
		"leg": _keep("mapmaker leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("3c5560"))),
		"shoe": _keep("mapmaker shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("6b4334"), Color("46302a"))),
		"more": [[_keep("mapmaker tube", func(m: MeshKit) -> void:
			var from := Vector3(0.40, 0.46, -0.335)
			var to := Vector3(-0.56, 1.06, -0.335)
			m.tube([from, to], [0.068, 0.068], leather, 10, 1)
			for k: float in [0.0, 1.0]:
				m.tube([from.lerp(to, k - 0.016), from.lerp(to, k + 0.016)], [0.078, 0.078], brass, 10, 1)
			m.tube([from.lerp(to, 1.0), from.lerp(to, 1.075)], [0.050, 0.046], Color("fbf3dc"), 8, 1)), "chest"]],
		"things": {"board": _keep("mapmaker board", FolkThings.board), "pencil": _keep("mapmaker pencil", FolkThings.pencil), "glasses": _head("mapmaker", "glasses", FolkThings.round_glasses)},
		"keeps": [
			{"thing": "board", "a": Vector3(-0.155, -0.015, 0.030), "at": {
				"": _at(-0.375, 0.500, 0.045, Vector3(0.0, 0.0, -PI * 0.5)), "measure": _at(-0.09, 0.835, 0.375, Vector3(0.45, 0.1, 0.1)),
				"note": _at(-0.015, 0.880, 0.385, Vector3(0.62, 0, 0)), "ear": _at(-0.05, 0.855, 0.385, Vector3(0.55, 0, 0.05)),
				"sit": _at(-0.02, 0.80, 0.400, Vector3(0.5, 0, 0)), "floor": _at(-0.02, 0.80, 0.400, Vector3(0.5, 0, 0)), "eat": ["ground", _at(-0.55, 0.03, 0.15)]}},
			{"thing": "pencil", "at": {"": ["head", _at(0.362, 1.44, 0.10, Vector3(0.25, -0.05, 0))],
				"note": ["hand_b", _at(-0.035, -0.055, 0.005, Vector3(PI * 0.75, 0, 0))], "measure": ["hand_b", _at(-0.035, -0.055, 0.005, Vector3(PI * 0.75, 0, 0))]}},
			{"thing": "glasses", "at": {}}]})


## Fitch's, grown up: the same curls, less tidy, a plum coat that is better than anything else on the island, and a mug.
static func _tam(p: PersonModel, look: Look) -> void:
	var skin := Color("946247")
	var coat := Color("7c3558")
	var lining := Color("f0c8a0")
	var hair := Color("33272c")
	var outline := [[0.985, 0.140], [0.92, 0.198], [0.78, 0.236], [0.62, 0.246], [0.46, 0.284], [0.300, 0.330], [0.286, 0.29]]
	var deep := 0.86
	_fit(p, look, {"looks": {"eyes": "dark"}, "tall": 1.06, "broad": 0.94, "outline": outline, "deep": deep, "stoop": 0.03,
		"torso": _keep("tam", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, coat, deep)
			FolkClothes.panel(m, outline, deep, 0.96, 0.76, Vector2(0.30, 0.09), Color("e9e2cf"), 0.012, PI * 0.5, 6, 3)
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, deep, 0.970, 0.735, Vector2(0.17, 0.17), lining, 0.022, PI * 0.5 + s * 0.42, 6, 5)
				FolkClothes.panel(m, outline, deep, 0.550, 0.505, Vector2(0.24, 0.24), coat.darkened(0.22), 0.018, PI * 0.5 + s * 0.78, 6, 3)
				for i in 3:
					FolkClothes.button(m, outline, deep, PI * 0.5 + s * 0.22, 0.690 - i * 0.105, 0.026, Color("e2bc62"))
			FolkClothes.strap(m, outline, deep, [[PI * 0.5 - 0.04, 0.735], [PI * 0.5 - 0.04, 0.52], [PI * 0.5 - 0.04, 0.300]], 0.009, coat.darkened(0.30), 0.004)
			FolkClothes.collar(m, coat.darkened(0.12), 0.176, 0.062, 1.000)),
		"face": _head("tam", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.034, 0.026, 0.027), 0.96)),
		"hair": _head("tam", "hair", func(m: MeshKit) -> void:
			FolkHeads.curls(m, hair)
			for at: Vector3 in [Vector3(-0.10, 1.500, 0.235), Vector3(0.03, 1.525, 0.245), Vector3(0.15, 1.480, 0.215)]:  # Into the eyes, nearly.
				m.ball(at, Vector3(0.088, 0.072, 0.074), hair, 8, 5)),
		"brows": _head("tam", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, hair, 0.013, 0.082, 0.010, -0.012)),
		"arm": func(s: float) -> Mesh: return _keep("tam arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, lining, 0.95)),
		"leg": _keep("tam leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("3a4258"))),
		"shoe": null,
		"over": _keep("tam boot", func(m: MeshKit) -> void: FolkClothes.boot(m, Color("d79a34"), Color("e9b95a"), Color("4a3a2e"))),
		"things": {"mug": _keep("tam mug", FolkThings.mug)},
		"keeps": [{"thing": "mug", "a": Vector3(-0.085, -0.015, 0.010), "at": {
			"": _at(-0.13, 0.735, 0.390), "sip": _at(-0.045, 1.030, 0.440, Vector3(-0.42, 0, 0)), "eat": ["ground", _at(-0.55, 0.075, 0.15)]}}]})


# --- The choir ----------------------------------------------------------------------------------------------------


## The low voice: short, round and rosy in a deep green coat, bald on top.
static func _choir_low(p: PersonModel, look: Look) -> void:
	var skin := Color("f7d9c0")
	var coat := Color("2f6b4c")
	var grey := Color("b9b2a8")
	var outline := [[0.985, 0.150], [0.93, 0.235], [0.80, 0.320], [0.64, 0.358], [0.50, 0.340], [0.41, 0.292], [0.378, 0.262], [0.366, 0.22]]
	var deep := 0.95
	_fit(p, look, {"looks": {"eyes": "blue"}, "tall": 0.84, "broad": 1.16, "head": 1.0, "outline": outline, "deep": deep,
		"torso": _keep("choir_low", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, coat, deep, 18)
			FolkClothes.strap(m, outline, deep, [[PI * 0.5, 0.86], [PI * 0.5, 0.66], [PI * 0.5, 0.50], [PI * 0.5, 0.372]], 0.011, coat.darkened(0.30), 0.004)
			for i in 4:
				FolkClothes.button(m, outline, deep, PI * 0.5 - 0.13, 0.80 - i * 0.105, 0.026, Color("e2bc62"))
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, deep, 0.575, 0.525, Vector2(0.22, 0.22), coat.darkened(0.16), 0.020, PI * 0.5 + s * 0.90, 6, 3)
			FolkThings.scarf(m, outline, deep, -1.0, 0.195, 0.56)),
		"face": _head("choir_low", "face", func(m: MeshKit) -> void:
			FolkHeads.face(m, skin, Vector3(0.050, 0.044, 0.046), 1.08, true, false, 1.25, true)),
		"hair": _head("choir_low", "hair", func(m: MeshKit) -> void: FolkHeads.ring(m, grey, 0.100)),
		"brows": _head("choir_low", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, grey.darkened(0.10), 0.024, 0.095, 0.010, 0.014)),
		"arm": func(s: float) -> Mesh: return _keep("choir_low arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, coat.darkened(0.16), 1.10)),
		"leg": _keep("choir_low leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("5a4a44"))),
		"shoe": _keep("choir_low shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("3d2f2e")))})


## The high voice: tall and narrow in a plum coat, white hair piled up as high as it goes, gold at the ears.
static func _choir_high(p: PersonModel, look: Look) -> void:
	var skin := Color("6a4330")
	var coat := Color("8a3f72")
	var white := Color("ece7dd")
	var outline := [[0.985, 0.140], [0.92, 0.195], [0.78, 0.222], [0.64, 0.222], [0.48, 0.262], [0.350, 0.318], [0.336, 0.29]]
	var deep := 0.86
	_fit(p, look, {"looks": {"eyes": "dark"}, "tall": 1.20, "broad": 0.86, "head": 0.94, "outline": outline, "deep": deep,
		"torso": _keep("choir_high", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, coat, deep)
			FolkClothes.strap(m, outline, deep, [[PI * 0.5, 0.86], [PI * 0.5, 0.64], [PI * 0.5, 0.350]], 0.009, coat.darkened(0.30), 0.004)
			FolkClothes.strap(m, outline, deep, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.645]), 0.017, coat.darkened(0.22), 0.004, 4, 13)
			for i in 3:
				FolkClothes.button(m, outline, deep, PI * 0.5 + 0.13, 0.80 - i * 0.075, 0.022, Color("e2bc62"))
			FolkThings.scarf(m, outline, deep, 1.0, 0.180, 0.47)),
		"face": _head("choir_high", "face", func(m: MeshKit) -> void:
			FolkHeads.face(m, skin, Vector3(0.028, 0.044, 0.036), 0.93, true)
			for s: float in [-1.0, 1.0]:
				m.ball(Vector3(s * 0.318, 1.115, 0.010), 0.034, Color("f0c050"), 8, 6)),
		"hair": _head("choir_high", "hair", func(m: MeshKit) -> void:
			FolkHeads.drawn_back(m, white)
			m.ball(Vector3(0, 1.610, -0.105), Vector3(0.215, 0.120, 0.200), white, 13, 6)
			m.ball(Vector3(0, 1.735, -0.120), Vector3(0.155, 0.105, 0.145), white.darkened(0.04), 12, 6)),
		"brows": _head("choir_high", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, white, 0.011, 0.090, 0.022, 0.010)),
		"arm": func(s: float) -> Mesh: return _keep("choir_high arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, coat.darkened(0.22), 0.90)),
		"leg": _keep("choir_high leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("4c4456"))),
		"shoe": _keep("choir_high shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("3a2c3c")))})


# --- The rest -----------------------------------------------------------------------------------------------------


## Quick on bare knees, in a blue jacket and a cap with a badge, behind a letter bag nearly as wide as they are.
static func _postie(p: PersonModel, look: Look) -> void:
	var skin := Color("f7d9c0")
	var blue := Color("2f6fc0")
	var navy := Color("2c4468")
	var red := Color("d9493a")
	var auburn := Color("b0522c")
	var outline := [[0.985, 0.148], [0.92, 0.210], [0.78, 0.250], [0.64, 0.262], [0.52, 0.278], [0.425, 0.285], [0.410, 0.25]]
	_fit(p, look, {"looks": {"eyes": "green"}, "tall": 1.02, "outline": outline,
		"torso": _keep("postie", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, blue, 0.86, 16, 9)
			FolkClothes.strap(m, outline, 0.86, [[PI * 0.5, 0.88], [PI * 0.5, 0.64], [PI * 0.5, 0.425]], 0.011, red, 0.004)
			for i in 3:
				FolkClothes.button(m, outline, 0.86, PI * 0.5 - 0.20, 0.83 - i * 0.115, 0.025, Color("e8c260"))
			FolkClothes.strap(m, outline, 0.86, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.432]), 0.016, red, 0.0, 4, 11)
			FolkClothes.strap(m, outline, 0.86, [[PI * 0.5 - 1.10, 0.975], [PI * 0.5 - 0.40, 0.870], [PI * 0.5 + 0.45, 0.745], [PI * 0.5 + 1.40, 0.660]], 0.024, Color("8f5628"), 0.014, 5)
			FolkClothes.strap(m, outline, 0.86, [[-PI * 0.5 + 1.10, 0.975], [-PI * 0.5 + 0.40, 0.870], [-PI * 0.5 - 0.45, 0.745], [-PI * 0.5 - 1.40, 0.660]], 0.024, Color("8f5628"), 0.014, 5)
			FolkClothes.collar(m, red, 0.158, 0.036, 0.985, 12)),
		"hat": _head("postie", "hat", func(m: MeshKit) -> void:
			m.ball(Vector3(0, 0.115, -0.045), Vector3(0.350, 0.095, 0.325), blue, 15, 5)
			m.surf(16, 3, func(u: float, v: float) -> Vector3:
				var r := lerpf(0.322, 0.332, sin(v * PI))
				return Vector3(cos(u * TAU) * r, lerpf(0.095, 0.005, v), -0.040 + sin(u * TAU) * r * 0.93), red, true)
			m.ball(Vector3(0, 0.012, 0.270), Vector3(0.215, 0.026, 0.135), navy, 12, 5)
			m.ball(Vector3(0, 0.075, 0.272), Vector3(0.045, 0.045, 0.020), Color("e8c260"), 8, 5)),
		"face": _head("postie", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.026, 0.020, 0.022), 0.97, false, true)),
		"hair": _head("postie", "hair", func(m: MeshKit) -> void: FolkHeads.short(m, auburn, true, true)),
		"back": _head("postie", "tail", func(m: MeshKit) -> void:
			m.tube([Vector3(0, 1.270, -0.330), Vector3(0, 1.260, -0.415), Vector3(0, 1.130, -0.455), Vector3(0, 1.000, -0.420)], [0.050, 0.085, 0.080, 0.022], auburn, 8, 8)
			m.ball(Vector3(0, 1.268, -0.355), Vector3(0.062, 0.062, 0.032), red, 8, 4)),
		"brows": _head("postie", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, auburn.darkened(0.15), 0.012, 0.085, 0.004)),
		"arm": func(s: float) -> Mesh: return _keep("postie arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, blue, skin, false, red)),
		"leg": _keep("postie leg", func(m: MeshKit) -> void: FolkClothes.leg(m, navy, skin, 0.110, Color("fbf1da"))),
		"shoe": null,
		"over": _keep("postie boot", func(m: MeshKit) -> void: FolkClothes.boot(m, Color("7a4a30"), Color("fbf1da"), Color("3f2f2a"), -0.255)),
		"things": {"bag": _keep("postie bag", FolkThings.bag), "letters": _keep("postie letters", FolkThings.letters)},
		"keeps": [
			{"thing": "bag", "a": Vector3(-0.055, 0.175, 0.075), "pole_a": Vector3(-1.0, 0.2, -0.6), "free": {"count": [0], "lost": [0]}, "at": {
				"": _at(-0.405, 0.555, 0.020, Vector3(0, 0, -0.06)), "eat": ["ground", _at(-0.55, 0.15, 0.05)]}},
			{"thing": "letters", "at": {"count": ["hand_a", _at(0.035, 0.0, 0.030, Vector3(PI * 0.5, 0, 0))], "lost": ["hand_a", _at(0.035, 0.0, 0.030, Vector3(PI * 0.5, 0, 0))]}}]})


## Small under a straw hat as wide as a table, in a green apron with earth on it, with a plant that needs the light.
static func _gardener(p: PersonModel, look: Look) -> void:
	var skin := Color("dca67a")
	var shirt := Color("f3ead4")
	var green := Color("3f8f4f")
	var straw := Color("eccb7a")
	var white := Color("ece7dd")
	var outline := [[0.985, 0.145], [0.92, 0.205], [0.78, 0.258], [0.64, 0.275], [0.50, 0.300], [0.382, 0.318], [0.366, 0.28]]
	_fit(p, look, {"looks": {"eyes": "dark"}, "tall": 0.92, "broad": 1.0, "outline": outline, "stoop": 0.07,
		"torso": _keep("gardener", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, func(u: float, v: float, _p: Vector3) -> Color: return Color("7f93a8") if v > 0.62 else shirt.darkened(0.10) if roundi(u * 16.0) % 2 else shirt, 0.86, 16, 9)
			FolkClothes.panel(m, outline, 0.86, 0.73, 0.385, Vector2(1.10, 1.25), green, 0.024)
			FolkClothes.panel(m, outline, 0.86, 0.910, 0.69, Vector2(0.60, 0.78), green, 0.022, PI * 0.5, 8, 4)
			FolkClothes.panel(m, outline, 0.86, 0.610, 0.505, Vector2(0.44, 0.44), green.darkened(0.18), 0.020, PI * 0.5, 6, 4, 0.024)
			FolkClothes.strap(m, outline, 0.86, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.715]), 0.018, green.darkened(0.20), 0.014, 4, 11)
			for s: float in [-1.0, 1.0]:
				FolkClothes.strap(m, outline, 0.86, [[PI * 0.5 + s * 0.46, 0.885], [PI * 0.5 + s * 0.74, 0.970]], 0.019, green.darkened(0.10), 0.014)),
		"hat": _head("gardener", "hat", func(m: MeshKit) -> void:
			var woven := func(u: float, v: float, _p: Vector3) -> Color: return straw.darkened(0.12) if (roundi(v * 7.0) + roundi(u * 22.0)) % 2 else straw
			m.surf(20, 5, func(u: float, v: float) -> Vector3:
				var a := v * PI * 0.5
				return Vector3(cos(u * TAU) * 0.330 * pow(sin(a), 0.6), 0.020 + 0.185 * cos(a), sin(u * TAU) * 0.315 * pow(sin(a), 0.6) - 0.02), woven, true)
			m.surf(20, 7, func(u: float, v: float) -> Vector3:  # A brim with an upper and an under side.
				var r: float = [0.300, 0.420, 0.540, 0.605, 0.612, 0.540, 0.420, 0.300][roundi(v * 7.0)]
				var y: float = [0.050, 0.038, 0.016, -0.008, -0.022, -0.008, 0.012, 0.026][roundi(v * 7.0)]
				return Vector3(cos(u * TAU) * r, y + 0.014 * sin(u * TAU * 2.0 + 0.6) * (r - 0.3) * 3.0, sin(u * TAU) * r - 0.02), woven, true)
			m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 12.0) * 0.318, 0.072, -0.02 + sin(i * TAU / 12.0) * 0.303)), range(13).map(func(_i: int) -> float: return 0.026), Color("d9573f"), 4, 12)),
		"face": _head("gardener", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.036, 0.026, 0.026), 1.03, true)),
		"hair": _head("gardener", "hair", func(m: MeshKit) -> void:
			FolkHeads.ring(m, white, 0.088)
			m.ball(Vector3(0, 1.200, -0.350), 0.105, white, 10, 7)),
		"brows": _head("gardener", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, white, 0.017, 0.080, -0.006, 0.026)),
		"arm": func(s: float) -> Mesh: return _keep("gardener arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, shirt, skin, true, shirt.darkened(0.12), 1.0, Color("e8b04a"))),
		"leg": _keep("gardener leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("5f7590"))),
		"shoe": null,
		"over": _keep("gardener boot", func(m: MeshKit) -> void: FolkClothes.boot(m, Color("4f6b46"), Color("6f8f5a"), Color("38482f"), -0.200)),
		"things": {"pot": _keep("gardener pot", FolkThings.pot)},
		"keeps": [{"thing": "pot", "a": Vector3(-0.160, 0.0, -0.060), "b": Vector3(0.175, -0.010, 0.0), "pole_a": Vector3(-1.0, 0.0, -0.6), "at": {
			"": _at(-0.375, 0.575, 0.320, Vector3(0, 0, 0.05)), "turn": _at(0.0, 0.640, 0.480), "show": _at(0.0, 0.680, 0.500),
			"sit": _at(0.0, 0.620, 0.480), "floor": _at(0.0, 0.660, 0.480), "eat": ["ground", _at(-0.55, 0.11, 0.10)], "haul": ["ground", _at(-0.55, 0.11, -0.30)], "dig": ["ground", _at(-0.55, 0.11, -0.30)]},
			"free": {"": [1]}, "stir": _to_the_light}]})


static func _to_the_light(p: FolkPerson) -> Transform3D:
	var turned := smoothstep(0.9, 1.6, p.habit_t) + smoothstep(2.4, 3.2, p.habit_t) if p.habit == "turn" else 0.0
	return Transform3D(Basis(Vector3.UP, 1.1 * turned), Vector3.ZERO)


## Nine years old in somebody bigger's jumper, two puffs of hair, yellow boots, and a paper boat that needs both hands.
static func _boat_child(p: PersonModel, look: Look) -> void:
	var skin := Color("a56c46")
	var wool := Color("f08a35")
	var cream := Color("fbf1da")
	var hair := Color("2f2831")
	var tall := 0.56
	var outline := [[0.985, 0.170], [0.92, 0.250], [0.78, 0.325], [0.62, 0.352], [0.48, 0.350], [0.40, 0.330], [0.370, 0.295], [0.360, 0.24]]
	_fit(p, look, {"looks": {"eyes": "dark"}, "eye": 1.12, "tall": tall, "broad": 0.76, "head": 0.86, "outline": outline, "deep": 0.92,
		"torso": _keep("boat_child", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, func(_u: float, v: float, _p: Vector3) -> Color: return cream if roundi(v * 14.0) in [5, 7] else wool, 0.92, 18, 14)
			FolkClothes.collar(m, wool.darkened(0.12), 0.190, 0.060)
			FolkClothes.strap(m, outline, 0.92, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.420]), 0.045, wool.darkened(0.14), -0.012, 6, 14)),
		"face": _head("boat_child", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.028, 0.020, 0.020), 1.03, false, false, 1.15)),
		"hair": _head("boat_child", "hair", func(m: MeshKit) -> void: FolkHeads.puffs(m, hair, Color("35a0a0"))),
		"brows": _head("boat_child", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, hair, 0.011, 0.070, 0.018)),
		"arm": func(s: float) -> Mesh: return _keep("boat_child arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, wool, skin, false, wool.darkened(0.14), 1.04, null, tall)),
		"leg": _keep("boat_child leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("3f5f8a"))),
		"shoe": null,
		"over": _keep("boat_child boot", func(m: MeshKit) -> void: FolkClothes.boot(m, Color("f4c22f"), cream, Color("9a6a2a"), -0.250)),
		"things": {"boat": _keep("boat_child boat", FolkThings.boat)},
		"keeps": [{"thing": "boat", "a": Vector3(-0.112, -0.030, -0.052), "b": Vector3(0.112, -0.030, -0.052), "pole_a": Vector3(-1, -0.4, -0.3), "pole_b": Vector3(1, -0.4, -0.3), "at": {
			"": _at(0, 0.385, 0.340), "blow": _at(0, 0.470, 0.375, Vector3(0, 0.25, 0)), "lift": _at(0, 0.500, 0.365, Vector3(-0.35, 0, 0)), "eat": ["ground", _at(-0.42, 0.055, 0.12)]}, "stir": _afloat}]})


## The boat rocks when it is blown on.
static func _afloat(p: FolkPerson) -> Transform3D:
	var k := fposmod(p.habit_t, 2.4)
	var wind := smoothstep(0.95, 1.25, k) * (1.0 - smoothstep(1.7, 2.4, k)) if p.habit == "blow" else 0.0
	return Transform3D(Basis.from_euler(Vector3(0.22 * wind + 0.04 * sin(p._time * 2.0), 0, 0.10 * wind * sin(p.habit_t * 11.0))), Vector3.ZERO)


## On holiday, and dressed for it: a shirt that can be heard from the next beach, dark glasses, socks in sandals.
static func _holiday(p: PersonModel, look: Look) -> void:
	var skin := Color("ecb48e")
	var shirt := Color("1fa8a4")
	var cream := Color("f3e3b8")
	var sand := Color("d6a862")
	var outline := [[0.985, 0.150], [0.92, 0.220], [0.78, 0.270], [0.64, 0.296], [0.52, 0.300], [0.435, 0.298], [0.420, 0.26]]
	_fit(p, look, {"looks": {"eyes": "blue"}, "tall": 1.04, "broad": 1.06, "outline": outline, "deep": 0.90,
		"torso": _keep("holiday", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, shirt, 0.90, 15, 8)
			FolkClothes.panel(m, outline, 0.90, 0.960, 0.800, Vector2(0.30, 0.06), skin, 0.010, PI * 0.5, 6, 3)
			var spots := [[-0.62, 0.70], [0.42, 0.78], [-0.02, 0.60], [0.62, 0.53], [-0.60, 0.50], [2.45, 0.78], [3.30, 0.58], [-2.10, 0.60]]
			for i in spots.size():
				var a: float = PI * 0.5 + spots[i][0]
				m.xf = Transform3D(Basis(Vector3.UP, PI * 0.5 - a), FolkClothes.on(outline, 0.90, a, spots[i][1], 0.004))
				m.surf(10, 2, func(u: float, v: float) -> Vector3:  # Starfish.
					var b := -u * TAU + i
					var out := sin(v * PI * 0.5) * (0.060 + 0.028 * cos(b * 5.0 - i * 5.0))
					return Vector3(cos(b) * out, sin(b) * out, 0.013 * (1.0 - v * v)), [Color("ff6f5a"), Color("ffd24a"), Color("fff5e0")][i % 3], true)
			m.xf = Transform3D.IDENTITY
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, 0.90, 0.985, 0.870, Vector2(0.24, 0.16), shirt.lightened(0.18), 0.024, PI * 0.5 + s * 0.46, 6, 4)),
		"hat": _head("holiday", "hat", func(m: MeshKit) -> void:
			var white := Color("fdf6e4")
			m.surf(16, 6, func(u: float, v: float) -> Vector3:
				var at: Array = [[0.0, 0.185], [0.200, 0.200], [0.285, 0.165], [0.322, 0.060], [0.330, 0.020], [0.330, 0.010], [0.330, 0.0]][roundi(v * 6.0)]
				return Vector3(cos(u * TAU) * at[0], at[1], sin(u * TAU) * at[0] * 0.95 - 0.02), white, true)
			m.surf(18, 5, func(u: float, v: float) -> Vector3:
				var r: float = [0.310, 0.400, 0.462, 0.466, 0.400, 0.310][roundi(v * 5.0)]
				var y: float = [0.030, 0.014, -0.026, -0.040, -0.012, 0.004][roundi(v * 5.0)]
				return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r - 0.02), white, true)
			m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 12.0) * 0.318, 0.070, -0.02 + sin(i * TAU / 12.0) * 0.302)), range(13).map(func(_i: int) -> float: return 0.028), Color("ff6f5a"), 4, 12)),
		"face": _head("holiday", "face", func(m: MeshKit) -> void:
			FolkHeads.face(m, skin, Vector3(0.042, 0.034, 0.036), 1.02, false, false, 1.2)
			m.ball(Vector3(0, 1.206, 0.318), Vector3(0.030, 0.016, 0.018), Color("fff8ec"), 7, 4)),  # Something against the sun.
		"hair": _head("holiday", "hair", func(m: MeshKit) -> void: FolkHeads.short(m, sand, true, true)),
		"brows": _head("holiday", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, sand.darkened(0.20), 0.015, 0.090, 0.012)),
		"arm": func(s: float) -> Mesh: return _keep("holiday arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, shirt, skin, true, Color("ffd24a"), 1.10)),
		"leg": _keep("holiday leg", func(m: MeshKit) -> void: FolkClothes.leg(m, cream, skin, 0.130, Color("fdf6e4"))),
		"shoe": _keep("holiday shoe", func(m: MeshKit) -> void:
			FolkClothes.shoe(m, Color("fdf6e4"), Color("a8683a"))
			m.tube([Vector3(-0.100, -0.375, 0.095), Vector3(0, -0.285, 0.085), Vector3(0.100, -0.375, 0.095)], [0.018, 0.022, 0.018], Color("a8683a"), 5, 5)),
		"things": {"chair": _keep("holiday chair", FolkThings.deck_chair), "glasses": _head("holiday", "glasses", FolkThings.dark_glasses)},
		"keeps": [
			{"thing": "chair", "a": Vector3(-0.088, 0.035, 0.080), "pole_a": Vector3(-1.0, 0.5, -0.3), "at": {
				"": _at(-0.425, 0.590, 0.020, Vector3(-0.10, 0, 0)), "sit": _at(0, 0.700, 0.470, Vector3(0, -PI * 0.5, 0)), "floor": _at(0, 0.740, 0.470, Vector3(0, -PI * 0.5, 0)),
				"eat": ["ground", _at(-0.60, 0.15, 0.0)]}},
			{"thing": "glasses", "at": {"": ["head", _at(0, 1.262, 0.312)], "peek": ["head", _at(0, 1.196, 0.338, Vector3(0.12, 0, 0))]}}]})


## Somebody who writes letters. A long cardigan, one odd sock, hair that will not stay up, and a lantern, whatever the hour.
static func _p(p: PersonModel, look: Look) -> void:
	var skin := Color("c99068")
	var wool := Color("8f86c4")
	var cream := Color("fbf1da")
	var grey := Color("a39c98")
	var wood := Color("a9683a")
	var outline := [[0.985, 0.145], [0.92, 0.208], [0.78, 0.250], [0.64, 0.268], [0.48, 0.295], [0.352, 0.318], [0.338, 0.28]]
	_fit(p, look, {"looks": {"eyes": "grey"}, "outline": outline, "stoop": 0.03,
		"torso": _keep("p", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, func(u: float, _v: float, _p: Vector3) -> Color: return wool.darkened(0.09) if roundi(u * 20.0) % 2 else wool, 0.86, 20)
			FolkClothes.panel(m, outline, 0.86, 0.950, 0.362, Vector2(0.24, 0.30), cream, 0.010, PI * 0.5, 6, 4)
			for s: float in [-1.0, 1.0]:
				FolkClothes.strap(m, outline, 0.86, [[PI * 0.5 + s * 0.52, 0.970], [PI * 0.5 + s * 0.33, 0.80], [PI * 0.5 + s * 0.31, 0.58], [PI * 0.5 + s * 0.36, 0.352]], 0.028, wool.darkened(0.20), 0.004)
				FolkClothes.panel(m, outline, 0.86, 0.600, 0.480, Vector2(0.27, 0.27), wool.darkened(0.16), 0.024, PI * 0.5 + s * 0.88, 6, 4)
			for i in 3:
				FolkClothes.button(m, outline, 0.86, PI * 0.5 - 0.32, 0.76 - i * 0.125, 0.028, wood, 0.026)
			var letter := FolkClothes.on(outline, 0.86, PI * 0.5 - 0.88, 0.605, 0.024)  # One to post, in the pocket.
			FolkClothes.block(m, letter, Vector3(0.060, 0.045, 0.010), Color("fffaf0"), Vector3(-0.15, 0.88, 0.14), 0.25, 8, 4)
			FolkClothes.collar(m, cream, 0.150, 0.046)),
		"face": _head("p", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.034, 0.036, 0.034), 0.98, true)),
		"hair": _head("p", "hair", func(m: MeshKit) -> void:
			FolkHeads.drawn_back(m, grey)
			for s: float in [-1.0, 1.0]:  # What has come loose.
				m.tube([Vector3(s * 0.205, 1.475, 0.110), Vector3(s * 0.300, 1.380, 0.120), Vector3(s * 0.318, 1.250, 0.100), Vector3(s * 0.300, 1.150, 0.105)], [0.022, 0.028, 0.024, 0.008], grey.lightened(0.14), 5, 6)),
		"back": _head("p", "bun", func(m: MeshKit) -> void:
			m.ball(Vector3(0.030, 1.555, -0.265), Vector3(0.150, 0.135, 0.135), grey.lightened(0.05), 12, 8, 0.07)
			m.tube([Vector3(0.12, 1.640, -0.290), Vector3(0.215, 1.700, -0.310)], [0.024, 0.006], grey.lightened(0.14), 5, 3)
			m.tube([Vector3(-0.09, 1.500, -0.360), Vector3(-0.155, 1.420, -0.405)], [0.024, 0.006], grey.lightened(0.14), 5, 3)),
		"brows": _head("p", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, grey.darkened(0.15), 0.014, 0.085, 0.004, 0.016)),
		"arm": func(s: float) -> Mesh: return _keep("p arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, wool, skin, false, wool.darkened(0.20), 1.02)),
		"leg": _keep("p leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("5a4f58"))),
		"shoe": _keep("p shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("8a5a3c"))),
		"more": [[_keep("p sock", func(m: MeshKit) -> void:
			m.tube([Vector3(0.12, 0.235, 0), Vector3(0.12, 0.160, 0), Vector3(0.12, 0.110, 0)], [0.090, 0.090, 0.088], func(_u: float, v: float, _p: Vector3) -> Color:
				return Color("ff6f4a") if roundi(v * 8.0) % 4 < 2 else Color("ffd24a"), 9, 6)), "shin_b"]],
		"things": {"lantern": _keep("p lantern", FolkThings.lantern)},
		"keeps": [{"thing": "lantern", "a": Vector3(0, 0.010, 0), "at": {
			"": _at(-0.415, 0.560, 0.180), "lantern": _at(-0.250, 1.090, 0.440), "sit": _at(-0.330, 0.800, 0.330), "floor": _at(-0.390, 0.850, 0.330), "eat": ["ground", _at(-0.50, 0.32, 0.15)]}, "stir": _hanging}]})


## It swings a little by itself.
static func _hanging(p: FolkPerson) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0.05 * sin(p._time * 1.7), 0.4, 0.05 * sin(p._time * 2.1 + 1.0) - p._chest.z)), Vector3.ZERO)


# --- The town on the hill -----------------------------------------------------------------------------------------


## Long and straight in a man's grey coat buttoned to the neck, with the hem of a nightgown under it and slippers on, white hair
## pinned up, and nine keys on a ring.
static func _keyholder(p: PersonModel, look: Look) -> void:
	var skin := Color("e9c3a2")
	var coat := Color("5c6c80")
	var gown := Color("f3e6e4")
	var hair := Color("d5d0c8")
	var brass := Color("e2bc62")
	var outline := [[0.985, 0.142], [0.92, 0.202], [0.78, 0.236], [0.62, 0.240], [0.50, 0.262], [0.436, 0.286], [0.422, 0.26]]
	_fit(p, look, {"looks": {"eyes": "grey"}, "tall": 1.12, "broad": 0.94, "outline": outline,
		"torso": _keep("keyholder", func(m: MeshKit) -> void:
			m.surf(18, 3, func(u: float, v: float) -> Vector3:  # The nightgown, in small folds.
				var r := lerpf(0.262, 0.290, v) + 0.010 * sin(u * TAU * 9.0) * v
				return Vector3(cos(u * TAU) * r, lerpf(0.470, 0.408, v), sin(u * TAU) * r * 0.86), func(_u: float, v: float, _p: Vector3) -> Color: return gown.darkened(0.10) if v > 0.9 else gown, true)
			FolkClothes.body(m, outline, coat)
			FolkClothes.strap(m, outline, 0.86, [[PI * 0.5, 0.95], [PI * 0.5, 0.64], [PI * 0.5, 0.436]], 0.009, coat.darkened(0.30), 0.004)
			for i in 5:
				FolkClothes.button(m, outline, 0.86, PI * 0.5 - 0.12, 0.895 - i * 0.105, 0.021, Color("3d434f"))
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, 0.86, 0.560, 0.505, Vector2(0.24, 0.24), coat.darkened(0.16), 0.018, PI * 0.5 + s * 0.78, 6, 3)
			FolkClothes.collar(m, coat.darkened(0.14), 0.158, 0.048, 1.000)),
		"face": _head("keyholder", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.028, 0.032, 0.034), 0.94, true)),
		"hair": _head("keyholder", "hair", func(m: MeshKit) -> void:
			FolkHeads.drawn_back(m, hair)
			m.ball(Vector3(0.02, 1.585, -0.215), Vector3(0.130, 0.105, 0.115), hair, 11, 7, 0.05)
			m.tube([Vector3(-0.150, 1.640, -0.190), Vector3(0.190, 1.560, -0.235)], [0.012, 0.012], Color("8a5a3c"), 5, 1)),
		"brows": _head("keyholder", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, hair.darkened(0.25), 0.013, 0.086, 0.000, -0.012)),
		"arm": func(s: float) -> Mesh: return _keep("keyholder arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, coat, skin, false, coat.darkened(0.16), 0.94)),
		"leg": _keep("keyholder leg", func(m: MeshKit) -> void: FolkClothes.leg(m, gown)),
		"shoe": _keep("keyholder shoe", func(m: MeshKit) -> void:
			FolkClothes.shoe(m, Color("b5524a"), Color("7d3a36"))
			m.ball(Vector3(0, -0.300, 0.135), Vector3(0.034, 0.026, 0.030), Color("f3e6d4"), 7, 5, 0.10)),
		"things": {"keys": _keep("keyholder keys", FolkThings.keys)},
		"keeps": [{"thing": "keys", "at": {"": ["hand_a", _at(0.010, -0.050, 0.010)], "count": ["hand_a", _at(0.030, -0.030, 0.030, Vector3(-0.5, 0, 0))], "lost": ["hand_a", _at(0.030, -0.030, 0.030, Vector3(-0.5, 0, 0))],
			"eat": ["ground", _at(-0.50, 0.16, 0.10)]}}]})


## Wide and weathered in a roofer's leather waistcoat, a woollen cap pushed back, a grey moustache, and one slate under an arm.
static func _roofer(p: PersonModel, look: Look) -> void:
	var skin := Color("c4845c")
	var wool := Color("c9a14a")
	var leather := Color("6d4634")
	var cap := Color("a8432f")
	var grey := Color("8d857d")
	var outline := [[0.99, 0.152], [0.92, 0.228], [0.78, 0.290], [0.62, 0.300], [0.50, 0.292], [0.42, 0.284], [0.405, 0.25]]
	_fit(p, look, {"looks": {"eyes": "brown"}, "tall": 0.98, "broad": 1.14, "outline": outline, "deep": 0.90,
		"torso": _keep("roofer", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, func(_u: float, v: float, _p: Vector3) -> Color: return wool.darkened(0.12) if v > 0.90 else wool, 0.90, 16, 9)
			FolkClothes.panel(m, outline, 0.90, 0.930, 0.455, Vector2(1.30, 1.34), leather, 0.026, PI * 0.5 - 1.55, 8, 5)
			FolkClothes.panel(m, outline, 0.90, 0.930, 0.455, Vector2(1.30, 1.34), leather, 0.026, PI * 0.5 + 1.55, 8, 5)
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, 0.90, 0.570, 0.480, Vector2(0.24, 0.24), leather.darkened(0.18), 0.020, PI * 0.5 + s * 0.72, 6, 4, 0.024)
			FolkClothes.strap(m, outline, 0.90, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.445]), 0.022, leather.darkened(0.30), 0.020, 4, 13)
			FolkClothes.collar(m, wool.darkened(0.10), 0.180, 0.056)),
		"hat": _head("roofer", "hat", func(m: MeshKit) -> void:
			m.ball(Vector3(0, 0.140, -0.075), Vector3(0.325, 0.165, 0.300), func(u: float, _v: float, _p: Vector3) -> Color: return cap.darkened(0.10 * float(roundi(u * 20.0) % 2)), 20, 7)
			m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 12.0) * 0.318, 0.060, -0.065 + sin(i * TAU / 12.0) * 0.292)), range(13).map(func(_i: int) -> float: return 0.044), cap.darkened(0.16), 5, 14)),
		"face": _head("roofer", "face", func(m: MeshKit) -> void:
			FolkHeads.face(m, skin, Vector3(0.044, 0.036, 0.040), 1.06, true, false, 1.25)
			FolkHeads.moustache(m, grey, 0.115, 0.036)),
		"hair": _head("roofer", "hair", func(m: MeshKit) -> void: FolkHeads.short(m, grey, true, true)),
		"brows": _head("roofer", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, grey.darkened(0.15), 0.021, 0.095, -0.004, -0.024)),
		"arm": func(s: float) -> Mesh: return _keep("roofer arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, wool, skin, true, wool.darkened(0.12), 1.12)),
		"leg": _keep("roofer leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("4c5a5c"))),
		"shoe": null,
		"over": _keep("roofer boot", func(m: MeshKit) -> void: FolkClothes.boot(m, Color("5a3d2e"), Color("7d5a42"), Color("33261f"), -0.210)),
		"things": {"slate": _keep("roofer slate", FolkThings.slate)},
		"keeps": [{"thing": "slate", "a": Vector3(-0.150, 0.0, 0.020), "at": {
			"": _at(-0.462, 0.520, 0.050, Vector3(0.0, 0.0, -PI * 0.5)), "sit": _at(-0.02, 0.78, 0.455, Vector3(0.5, 0, 0)), "floor": _at(-0.02, 0.78, 0.455, Vector3(0.5, 0, 0)),
			"eat": ["ground", _at(-0.60, 0.03, 0.12)]}}]})


## Round-faced and quick, no longer young, in a plum dress with a cream collar, grey hair cut straight, and her music under her arm.
static func _pianist(p: PersonModel, look: Look) -> void:
	var skin := Color("d9a273")
	var dress := Color("8c3f5c")
	var cream := Color("f7ecd4")
	var hair := Color("6a6270")
	var outline := [[0.985, 0.142], [0.92, 0.200], [0.78, 0.232], [0.66, 0.226], [0.50, 0.290], [0.372, 0.352], [0.356, 0.32]]
	_fit(p, look, {"looks": {"eyes": "dark"}, "tall": 1.06, "broad": 0.95, "outline": outline,
		"torso": _keep("pianist", func(m: MeshKit) -> void:
			FolkClothes.body(m, outline, func(u: float, v: float, _p: Vector3) -> Color: return cream if v > 0.93 else dress.lightened(0.10) if roundi(u * 18.0) % 3 == 0 and v > 0.5 else dress, 0.86, 18, 10)
			FolkClothes.strap(m, outline, 0.86, range(13).map(func(i: int) -> Array: return [PI * 0.5 + (i - 6) * 0.52, 0.670]), 0.017, dress.darkened(0.25), 0.004, 4, 13)
			for s: float in [-1.0, 1.0]:
				FolkClothes.panel(m, outline, 0.86, 0.985, 0.865, Vector2(0.30, 0.20), cream, 0.022, PI * 0.5 + s * 0.40, 6, 4)
			for i in 3:
				FolkClothes.button(m, outline, 0.86, PI * 0.5, 0.835 - i * 0.062, 0.017, cream)),
		"face": _head("pianist", "face", func(m: MeshKit) -> void: FolkHeads.face(m, skin, Vector3(0.026, 0.020, 0.020), 1.03, true, false, 1.0)),
		"hair": _head("pianist", "hair", func(m: MeshKit) -> void: FolkHeads.bob(m, hair)),
		"brows": _head("pianist", "brows", func(m: MeshKit) -> void: FolkHeads.brows(m, hair, 0.011, 0.078, 0.012)),
		"arm": func(s: float) -> Mesh: return _keep("pianist arm %d" % s, func(m: MeshKit) -> void: FolkClothes.arm(m, s, dress, skin, true, cream, 0.94)),
		"leg": _keep("pianist leg", func(m: MeshKit) -> void: FolkClothes.leg(m, Color("3c3444"))),
		"shoe": _keep("pianist shoe", func(m: MeshKit) -> void: FolkClothes.shoe(m, Color("3a2c33"))),
		"things": {"music": _keep("pianist music", FolkThings.music)},
		"keeps": [{"thing": "music", "a": Vector3(-0.150, 0.0, 0.020), "at": {
			"": _at(-0.375, 0.540, 0.060, Vector3(0.0, 0.0, -PI * 0.5)), "note": _at(-0.015, 0.850, 0.405, Vector3(0.62, 0, 0)),
			"sit": _at(-0.02, 0.80, 0.400, Vector3(0.5, 0, 0)), "floor": _at(-0.02, 0.80, 0.400, Vector3(0.5, 0, 0)), "eat": ["ground", _at(-0.55, 0.03, 0.15)]}}]})
