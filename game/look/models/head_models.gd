class_name HeadModels
extends RefCounted
## Heads: the face, and the hair people can choose. Everything is drawn once in the usual colours, where it sits on a person
## at rest, and repainted for another skin or shade of hair, so each keeps its rounded shape and stored light.
## What somebody looks like is a small dictionary: {skin, hair, shade, eyes, extras: []}. Anything missing or unknown is as usual.

const SKIN := Color("ecbd98")
const AID := Color("2f8f9a")
const FRECKLE := Color("a8613f")
const HAIR := Color("5a3b33")
const MIDDLE := Vector3(0, 1.24, 0)
const CROWN := Vector3(0, 1.27, -0.03)  ## The middle of a head of hair, and how far it goes from there.
const CAP := Vector3(0.350, 0.315, 0.335)
const EYE := Vector3(0.115, 1.25, 0.272)

const SKINS := ["ecbd98", "f7d9c0", "f2cda4", "dca67a", "c68a5e", "a56c46", "80523a", "5c3a2b"]
const SHADES := {"chestnut": "5a3b33", "black": "2f2831", "brown": "77492f", "auburn": "a04b2c", "sand": "d6a862", "silver": "cbc6be",
	"sea": "3f8a86", "coral": "dc7562", "plum": "7a4a80"}
## A headscarf has a colour for each of those, so that it reads as cloth.
const CLOTH := {"chestnut": "b0603f", "black": "3d4f7c", "brown": "c98a3c", "auburn": "8c3f56", "sand": "e9c46a", "silver": "e6ddce", "sea": "3f8a86", "coral": "e2806c", "plum": "7a4a80"}
const EYES := {"dark": "2b2430", "brown": "9a5a30", "green": "4fa05c", "blue": "4a8fd0", "grey": "93a3b2"}
const STYLES := ["bob", "crop", "shave", "curls", "ponytail", "braids", "bun", "long", "waves", "locs", "quiff", "headscarf"]
const BARE_EARS := ["crop", "shave", "ponytail", "braids", "bun", "quiff"]
## A new one goes at the end, is drawn in _extra or _beard, and gets its place on a tab of ui/looks_page.gd. Older versions of the
## game, and friends who have them, leave out what they don't know.
const EXTRAS := ["freckles", "glasses", "hearing_aid", "square_glasses", "half_moons", "moustache", "goatee", "short_beard", "full_beard"]
const GLASSES := ["glasses", "square_glasses", "half_moons"]
const BEARDS := ["moustache", "goatee", "short_beard", "full_beard"]
const ONE_OF := [GLASSES, BEARDS]  ## Of each of these somebody has one at most.
const HANGS := ["long", "headscarf"]  ## Loose ends of these stay down the back when the head turns. Others go along with it.
const USUAL := {"skin": 0, "hair": "bob", "shade": "chestnut", "eyes": "dark", "extras": []}

static var _made := {}

## What each part of a head is made of, if not skin.
const STUFFS := {"hair": "hair", "under": "hair", "back": "hair", "tail": "hair", "over": "hair", "brows": "hair", "scarf": "cloth", "eyes": "eye", "iris": "eye", "extra": "smooth", "beard": "hair"}


## Looks that can be drawn, whatever was given: a home saved by a newer game, or anything at all from somebody else's phone.
## Every value is one from the lists above, and anything that isn't becomes as usual.
static func tidy(anything: Variant) -> Dictionary:
	var out: Dictionary = USUAL.duplicate(true)
	if not anything is Dictionary:
		return out
	var given: Dictionary = anything
	var i: Variant = given.get("skin")
	if (i is int or i is float) and is_finite(i) and i >= 0 and i < SKINS.size():
		out.skin = int(i)
	for what: Array in [["hair", STYLES], ["shade", SHADES.keys()], ["eyes", EYES.keys()]]:
		var id: Variant = given.get(what[0])
		if id is String and id in what[1]:
			out[what[0]] = id
	var extras: Variant = given.get("extras")
	if extras is Array:
		for id: String in EXTRAS:
			if id in extras and not out.extras.any(rules_out.bind(id)):
				out.extras.append(id)
	return out


## Whether two of the extras can't be had at once.
static func rules_out(one: String, other: String) -> bool:
	return one != other and ONE_OF.any(func(of: Array) -> bool: return one in of and other in of)


## The colour of somebody's skin, for their arms and hands too.
static func skin(looks: Dictionary) -> Color:
	var i: Variant = looks.get("skin", 0)
	return Color(SKINS[clampi(int(i), 0, SKINS.size() - 1)] if i is int or i is float else SKINS[0])


static func hair_color(looks: Dictionary) -> Color:
	return Color(SHADES.get(looks.get("shade", "chestnut"), SHADES.chestnut))


## The colour of what is on their head: their hair, or a scarf over it.
static func shade_color(looks: Dictionary) -> Color:
	return Color(CLOTH.get(looks.get("shade", "chestnut"), CLOTH.chestnut)) if looks.get("hair", "") == "headscarf" else hair_color(looks)


## A head as a list of [mesh, joint], for PersonModel. Under a hat the hair on top is left out.
static func parts(looks: Dictionary, rosy := false) -> Array:
	var of := skin(looks)
	var hair := hair_color(looks)
	var style: String = looks.hair if looks.get("hair", "") in STYLES else "bob"
	var over := shade_color(looks)
	if style == "shave":  # So short that the skin shows through.
		over = hair.lerp(of, 0.22)
	elif style == "headscarf" and looks.get("shade", "") in ["sea", "coral", "plum"]:
		hair = HAIR  # The colour is the scarf's, and the brows are as usual.
	var out := [
		[tinted("face", _face, SKIN, of), "head"],
		[tinted("hair:" + style, _hair.bind(style), HAIR, over), "head"],
		[drawn("eyes", _eyes), "eyes"],
		[drawn("shut", _shut), "shut"],
		[tinted("brows", _brows, HAIR, hair.darkened(0.12)), "brows"],
		[drawn("smile", _smile), "smile"],
		[drawn("mouth", _mouth), "mouth"],
	]
	if looks.get("eyes", "dark") != "dark" and EYES.has(looks.eyes):
		out.append([tinted("iris", _iris, Color(EYES.green), Color(EYES[looks.eyes])), "eyes"])
	if style in BARE_EARS:
		out.append([tinted("ears", _ears, SKIN, of), "head"])
	for part: String in ["top", "tail"]:
		var m := tinted("%s:%s" % [part, style], _hair_more.bind(style, part), HAIR, over)
		if m.get_surface_count() > 0:
			out.append([m, part])
	var extras: Variant = looks.get("extras", [])
	for id: String in EXTRAS:
		if extras is Array and id in extras and id in BEARDS:
			out.append([tinted("beard:" + id, _beard.bind(id), HAIR, hair), "head"])
		elif extras is Array and id in extras:
			# Over the hair, for whoever has their ears covered.
			var over_hair := "_over" if id == "hearing_aid" and style not in BARE_EARS else ""
			var made := drawn("extra:" + id + over_hair, _extra.bind(id + over_hair))
			if id == "freckles" and not of.is_equal_approx(SKIN):  # A shade darker than whatever skin they are on.
				made = tinted("extra:freckles", _extra.bind(id), FRECKLE, of.darkened(0.42))
			out.append([made, "head"])
	if rosy:
		out.append([ClothesModels.cheeks(), "head"])
	return out


static func drawn(key: String, draw: Callable) -> Mesh:
	if not _made.has(key):
		var m := MeshKit.new(9)
		m.glow = -2.62  # Keeps faces out of deep shade.
		m.stuff = STUFFS.get("scarf" if key.ends_with(":headscarf") else key.get_slice(":", 0), "skin")
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


static func tinted(key: String, draw: Callable, from: Color, to: Color) -> Mesh:
	var plain := drawn(key, draw)
	if from.is_equal_approx(to) or plain.get_surface_count() == 0:
		return plain
	var full := key + "/" + to.to_html(false)
	if not _made.has(full):
		_made[full] = ClothesModels._repaint(plain, from, to)
	return _made[full]


## Lets go of every repainted copy, after somebody has tried on many shades. What is worn has copies of its own.
static func forget_shades() -> void:
	for key: String in _made.keys():
		if "/" in key:
			_made.erase(key)


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all() -> void:
	parts(USUAL)
	for style: String in STYLES:
		parts({"hair": style, "eyes": "green", "extras": EXTRAS})


# --- The face -----------------------------------------------------------------------------------------------------


static func _face(m: MeshKit) -> void:
	# A little wider at the cheeks than at the brow, with a small chin.
	m.surf(20, 14, func(u: float, v: float) -> Vector3:
		var d := Vector3(sin(v * PI) * cos(u * TAU), cos(v * PI), sin(v * PI) * sin(u * TAU))
		var wide := 1.0 + 0.035 * exp(-pow((d.y + 0.25) / 0.35, 2.0)) - 0.05 * smoothstep(-0.55, -1.0, d.y)
		return MIDDLE + Vector3(d.x * 0.315 * wide, d.y * 0.30, d.z * 0.29 * wide), SKIN, true)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.19, 1.165, 0.232), Vector3(0.050, 0.030, 0.02), Color("ea8c74"), 9, 6)
	m.ball(Vector3(0, 1.200, 0.294), Vector3(0.022, 0.016, 0.016), SKIN.darkened(0.06), 8, 5)


## Only drawn where hair leaves them bare: a soft fold with a hollow in it.
static func _ears(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.xf = Transform3D(Basis.from_euler(Vector3(0.10, s * 0.30, s * -0.10)), Vector3(s * 0.318, 1.215, -0.015))
		m.surf(10, 5, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := sin(v * PI * 0.62) if v < 0.9 else 0.45
			var out := -cos(v * PI * 0.62) * 0.034 if v < 0.9 else 0.006
			return Vector3(s * out, sin(a) * r * 0.068 + 0.008 * sin(a) * r, cos(a) * r * (0.046 + 0.006 * sin(a))), func(_u: float, v: float, _p: Vector3) -> Color:
				return SKIN if v < 0.95 else SKIN.darkened(0.16), true)
		m.xf = Transform3D.IDENTITY


static func _eyes(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * EYE.x, EYE.y, EYE.z), Vector3(0.038, 0.054, 0.022), Color("2b2430"), 11, 8)
		m.ball(Vector3(s * EYE.x - 0.012, EYE.y + 0.022, EYE.z + 0.020), 0.0125, Color(1.3, 1.3, 1.25), 6, 4)
		m.ball(Vector3(s * EYE.x + 0.013, EYE.y - 0.022, EYE.z + 0.019), 0.0065, Color(1.1, 1.1, 1.1), 5, 3)


## The coloured part of an eye, for everybody whose eyes aren't dark. The dark rim round it is what shows from far away.
static func _iris(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * EYE.x, EYE.y - 0.007, EYE.z + 0.006), Vector3(0.030, 0.041, 0.0205), Color(EYES.green), 12, 6)
		m.ball(Vector3(s * EYE.x, EYE.y - 0.003, EYE.z + 0.010), Vector3(0.0155, 0.022, 0.0185), Color("2b2430"), 9, 5)


## Closed eyes, as two small arches. Turned over they are asleep.
static func _shut(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * EYE.x - 0.042, EYE.y - 0.012, EYE.z + 0.004), Vector3(s * EYE.x, EYE.y + 0.018, EYE.z + 0.014), Vector3(s * EYE.x + 0.042, EYE.y - 0.012, EYE.z + 0.002)],
				[0.008, 0.012, 0.008], Color("2b2430"), 6, 6)


static func _brows(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.075, 1.338, 0.274), Vector3(s * 0.115, 1.348, 0.264), Vector3(s * 0.155, 1.336, 0.246)], [0.008, 0.012, 0.007], HAIR, 5, 5)


static func _smile(m: MeshKit) -> void:
	m.tube([Vector3(-0.045, 1.155, 0.285), Vector3(0, 1.137, 0.293), Vector3(0.045, 1.155, 0.285)], [0.009, 0.012, 0.009], Color("8f3f38"), 6, 6)


## An open mouth, for laughing, eating and talking.
static func _mouth(m: MeshKit) -> void:
	m.ball(Vector3(0, 1.142, 0.279), Vector3(0.042, 0.036, 0.018), Color("7a2f30"), 11, 7)
	m.ball(Vector3(0, 1.124, 0.287), Vector3(0.026, 0.015, 0.012), Color("e27d6e"), 8, 5)


static func _extra(m: MeshKit, id: String) -> void:
	match id:
		"freckles":
			for s: float in [-1.0, 1.0]:
				for p: Vector2 in [Vector2(0.085, 1.196), Vector2(0.115, 1.182), Vector2(0.142, 1.200), Vector2(0.165, 1.186), Vector2(0.128, 1.206)]:
					m.ball(Vector3(s * p.x, p.y, 0.288 - 0.9 * p.x * p.x), Vector3(0.0085, 0.0085, 0.004), FRECKLE, 5, 3)
		"glasses":
			var brass := Color("d9ab4a")
			for s: float in [-1.0, 1.0]:
				var ring := []
				var thick := []
				for i in 13:
					var a := i * TAU / 12.0
					ring.append(Vector3(s * 0.115 + cos(a) * 0.080, 1.240 + sin(a) * 0.080, 0.314 - 0.03 * absf(cos(a) * s + 0.4)))
					thick.append(0.0125)
				m.tube(ring, thick, brass, 6, 24)
				m.stick(Vector3(s * 0.192, 1.250, 0.288), Vector3(s * 0.290, 1.245, 0.15), 0.0115, brass, 6)
				m.stick(Vector3(s * 0.288, 1.245, 0.155), Vector3(s * 0.320, 1.235, 0.02), 0.0110, brass, 6)
			m.tube([Vector3(-0.037, 1.250, 0.303), Vector3(0, 1.262, 0.310), Vector3(0.037, 1.250, 0.303)], [0.0105, 0.0105, 0.0105], brass, 5, 4)
		"square_glasses":  # Thick, and as red as a lacquered box.
			_rims(m, Color("b8402f"), 0.0155, func(a: float) -> Vector2:
				var c := Vector2(cos(a), sin(a))
				return Vector2(signf(c.x) * pow(absf(c.x), 0.45) * 0.084, signf(c.y) * pow(absf(c.y), 0.45) * 0.066 + 0.002), 1.262)
		"half_moons":  # For looking over.
			_rims(m, Color("5f8fa0"), 0.0115, func(a: float) -> Vector2:
				return Vector2(cos(a) * 0.076, (sin(a) * 0.058 if sin(a) < 0.0 else sin(a) * 0.006) - 0.026), 1.212)
		"hearing_aid":  # Behind one ear, with a clear tube to a small mould inside it.
			m.tube([Vector3(0.352, 1.262, 0.012), Vector3(0.366, 1.266, -0.035), Vector3(0.360, 1.215, -0.068), Vector3(0.345, 1.165, -0.062)], [0.014, 0.019, 0.022, 0.017], AID, 8, 8)
			m.tube([Vector3(0.354, 1.262, 0.010), Vector3(0.366, 1.240, 0.022), Vector3(0.358, 1.212, 0.004)], [0.008, 0.008, 0.009], Color("f3e6c8"), 6, 6)
			m.ball(Vector3(0.350, 1.208, -0.004), Vector3(0.016, 0.022, 0.020), Color("f3e6c8"), 9, 6)
		"hearing_aid_over":  # The kind with a round part that sits on the hair.
			m.xf = Transform3D(Basis.from_euler(Vector3(0, -0.12, 0.10)), Vector3(0.405, 1.225, -0.060))
			m.ball(Vector3.ZERO, Vector3(0.020, 0.052, 0.052), AID, 14, 7)
			m.ball(Vector3(0.012, 0, 0), Vector3(0.015, 0.026, 0.026), Color("f3e6c8"), 10, 6)
			m.xf = Transform3D.IDENTITY


## Two rims, a bridge and the sides. `rim` takes an angle and gives how far from the middle of the eye it goes, across and up.
static func _rims(m: MeshKit, color: Color, thick: float, rim: Callable, bridge: float) -> void:
	for s: float in [-1.0, 1.0]:
		var ring := []
		var fat := []
		for i in 17:
			var at: Vector2 = rim.call(i * TAU / 16.0)
			ring.append(Vector3(s * (EYE.x + at.x), 1.240 + at.y, 0.316 - 0.20 * maxf(0.0, at.x)))
			fat.append(thick)
		m.tube(ring, fat, color, 6, 32)
		m.stick(Vector3(s * 0.195, bridge, 0.294), Vector3(s * 0.290, 1.245, 0.15), thick * 0.85, color, 6)
		m.stick(Vector3(s * 0.288, 1.245, 0.155), Vector3(s * 0.320, 1.235, 0.02), thick * 0.80, color, 6)
	m.tube([Vector3(-0.036, bridge, 0.312), Vector3(0, bridge + 0.008, 0.318), Vector3(0.036, bridge, 0.312)], [thick * 0.85, thick * 0.85, thick * 0.85], color, 5, 4)


# --- Beards -------------------------------------------------------------------------------------------------------


## The mouth opens under all of them, so none comes over it.
static func _beard(m: MeshKit, id: String) -> void:
	match id:
		"moustache":
			_moustache(m, 0.112, 0.031)
		"goatee":
			_moustache(m, 0.066, 0.019)
			_on_chin(m, 0.46, 0.030, 0.955, 0.0)
		"short_beard":
			_moustache(m, 0.078, 0.021)
			_on_chin(m, 1.50, 0.022, 0.960, 0.0)
		"full_beard":
			_moustache(m, 0.100, 0.029)
			_on_chin(m, 1.50, 0.062, 0.900, 1.0)


## Two drops that meet under the nose, with the ends turned up.
static func _moustache(m: MeshKit, wide: float, fat: float) -> void:
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.002, 1.179, 0.293), Vector3(s * wide * 0.5, 1.174, 0.293), Vector3(s * wide, 1.160, 0.272), Vector3(s * wide * 1.25, 1.180, 0.252)],
				[fat * 0.70, fat, fat * 0.72, fat * 0.20], func(_u: float, v: float, _p: Vector3) -> Color: return _tone(0.75 - 0.35 * v), 7, 8)


## Hair over the chin and up the jaw, as far round as `reach`, an angle from the nose. `thick` is how far it stands off the face,
## `low` where it ends, and `locks` how deep the creases in it go.
static func _on_chin(m: MeshKit, reach: float, thick: float, low: float, locks: float) -> void:
	m.surf(26, 9, func(u: float, v: float) -> Vector3:
		var f := (u - 0.5) * 2.0 * reach
		var a := absf(f)
		var side := smoothstep(0.35, 1.25, a)  # From the chin to beside the ear.
		var top := lerpf(1.112, 1.245, side) - 0.030 * exp(-pow((a - 0.52) / 0.20, 2.0))
		var end := lerpf(low, 1.115, smoothstep(0.45, 1.5, a)) + 0.012 * locks * _lobes(f, 9.0)
		if reach < 1.0:  # Only on the chin it is round.
			var half := sqrt(maxf(0.0, 1.0 - pow(f / reach, 2.0)))
			top = lerpf(1.04, top, half)
			end = lerpf(1.04, end, half)
		var y := lerpf(top, end, sin(v * PI * 0.5))
		var k := sqrt(maxf(0.10, 1.0 - pow((MIDDLE.y - y) / 0.335, 2.0)))  # As the face goes, and a little fuller below.
		var round_ := pow(sin(PI * clampf(v * 0.80 + 0.06, 0.0, 1.0)), 0.55) * (1.0 - 0.45 * side) * smoothstep(reach + 0.02, reach - 0.14, a)
		var off := thick * (round_ + 0.16 * locks * _lobes(f, 9.0) * v) - 0.006
		return MIDDLE + Vector3(sin(f) * (0.322 * k + off), y - MIDDLE.y, cos(f) * (0.296 * k + off)), func(u: float, v: float, _p: Vector3) -> Color:
			return _tone(0.42 + 0.45 * _lobes((u - 0.5) * 2.0 * reach, 9.0) * (0.35 + 0.65 * locks) - 0.15 * v), false)


# --- Hair ---------------------------------------------------------------------------------------------------------
# All of it is rounded masses of glazed clay. The main one is a shell round the skull, with an edge that says how low it comes and a
# swell that says how full it is, by the angle from the front: 0 is the nose, PI / 2 an ear, PI the nape. It reaches no further
# back than a coat does, for lying down, and stays under the crown of every hat. What stands up is on "top" and a hat hides it.


## Smooth from 0 to 1 as the angle goes from one side of `at` to the other.
static func _past(f: float, at: float, soft := 0.10) -> float:
	return smoothstep(at - soft, at + soft, f)


## Soft lobes with a crease between: 1 in the middle of a lock of hair, 0 in the crease.
static func _round(f: float, count: float) -> float:
	return pow(absf(cos(f * count * 0.5)), 0.55)


static func _lobes(f: float, count: float, from := 0.0) -> float:
	return absf(cos((f - from) * count * 0.5))


static func _tone(k: float) -> Color:
	return HAIR * lerpf(0.78, 1.14, clampf(k, 0.0, 1.0))


## `edge` takes the angle and gives a height. `swell` takes the angle and a height and gives how much fuller it is there, as a
## share. `tone` takes the same and gives 0 to 1, dark to light. More than half of its columns are in front, where the detail is.
static func _shell(m: MeshKit, nu: int, nv: int, edge: Callable, swell: Callable, tone: Callable, close := false, tall := CAP.y) -> void:
	var drop := 0.50  # Metres down that take as many rows as the dome does.
	var front := 0.52
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var t := absf(u - 0.5) * 2.0
		var f := signf(u - 0.5) * (t / front * 1.12 if t < front else lerpf(1.12, PI, (t - front) / (1.0 - front)))
		var end: float = edge.call(f)
		var last := acos(clampf((end - CROWN.y) / tall, 0.0, 1.0)) / (PI * 0.5) if end >= CROWN.y else 1.0 + (CROWN.y - end) / drop
		var row := roundi(v * nv)
		var w := last * minf(1.0, row / float(nv - 2))
		var k := sin(minf(w, 1.0) * PI * 0.5)
		var y := CROWN.y + tall * cos(w * PI * 0.5) if w < 1.0 else CROWN.y - (w - 1.0) * drop
		k *= 1.0 + float(swell.call(f, y))
		if close and y < CROWN.y:
			k *= sqrt(1.0 - pow((CROWN.y - y) / 0.31, 2.0))
		if row == nv - 2:  # Round under the edge, and back up inside.
			k *= 0.975
		elif row == nv - 1:
			k *= 0.87 if not close else 0.90
			y -= 0.016
		elif row == nv:
			k *= 0.74
			y += 0.05
		return CROWN + Vector3(sin(f) * CAP.x * k, y - CROWN.y, cos(f) * CAP.z * k), func(u: float, _v: float, p: Vector3) -> Color:
			return _tone(tone.call(atan2(p.x, p.z - CROWN.z) if absf(u - 0.5) < 0.499 else PI, p.y)), true)


## A rounded lump that can lie at a slant.
static func _lump(m: MeshKit, at: Vector3, size: Vector3, turn: Vector3, nu := 10, nv := 7, color: Variant = null) -> void:
	m.xf = Transform3D(Basis.from_euler(turn), at)
	m.ball(Vector3.ZERO, size, color if color != null else func(_u: float, _v: float, p: Vector3) -> Color: return _tone(0.5 + 0.5 * p.y / size.y), nu, nv)
	m.xf = Transform3D.IDENTITY


## Close to the head and swept back over the ears, for whatever is tied behind.
static func _swept(m: MeshKit, part := 0.0) -> void:
	_shell(m, 34, 8, func(f: float) -> float:
		var a := absf(f)
		return lerpf(lerpf(1.415 + part * exp(-f * f * 30.0), 1.285, smoothstep(0.35, 1.15, a)), 1.09, _past(a, 2.0, 0.35)),
		func(f: float, y: float) -> float: return -0.030 + 0.030 * _lobes(f, 14.0) - part * exp(-f * f * 160.0) + 0.02 * smoothstep(1.35, 1.45, y),
		func(f: float, _y: float) -> float: return _lobes(f, 14.0) - 8.0 * part * exp(-f * f * 160.0))


## What is always there, hat or no hat.
static func _hair(m: MeshKit, style: String) -> void:
	match style:
		"shave":
			_shell(m, 34, 9, func(f: float) -> float:
				var a := absf(f)
				return lerpf(lerpf(1.435, 1.295, _past(a, 0.92, 0.16)) - 0.060 * exp(-pow((a - 1.16) / 0.17, 2.0)), 1.105, _past(a, 1.92, 0.22)),
				func(_f: float, _y: float) -> float: return -0.055, func(_f: float, _y: float) -> float: return 0.6, true)
		"crop":
			_shell(m, 46, 10, func(f: float) -> float:
				var a := absf(f)
				return lerpf(lerpf(1.425 - 0.05 * _lobes(f, 13.0, 0.12), 1.295, _past(a, 0.92, 0.13)) - 0.080 * exp(-pow((a - 1.16) / 0.16, 2.0)), 1.095, _past(a, 1.92, 0.22)),
				func(f: float, y: float) -> float: return 0.09 * _lobes(f, 13.0, 0.12) * _past(-absf(f), -0.95, 0.15) * smoothstep(1.50, 1.42, y) + 0.015 * _lobes(f, 9.0) + 0.02 * smoothstep(1.35, 1.45, y),
				func(f: float, _y: float) -> float: return _lobes(f, 13.0 if absf(f) < 0.9 else 9.0, 0.12), true)
		"curls":
			_curls(m, true)
		"ponytail":
			_swept(m)
		"braids":
			_swept(m, 0.055)
		"bun":
			_swept(m)
		"long":
			_shell(m, 42, 9, func(f: float) -> float:
				var a := absf(f)
				return lerpf(1.465 - 0.13 * smoothstep(0.0, 0.85, a), 1.105 - 0.08 * smoothstep(1.05, 1.65, a), _past(a, 0.98, 0.10)),
				func(f: float, y: float) -> float: return 0.014 * _lobes(f, 14.0) + 0.02 * smoothstep(1.3, 1.1, y) - 0.05 * exp(-f * f * 150.0),
				func(f: float, _y: float) -> float: return _lobes(f, 14.0) - exp(-f * f * 200.0))
		"waves":
			_shell(m, 44, 12, func(f: float) -> float:
				var g := f - 0.42
				return lerpf(1.465 - 0.14 * smoothstep(0.0, 1.1, absf(g)), 1.055 - 0.022 * _lobes(f, 10.0), _past(absf(f), 0.99, 0.12)),
				func(f: float, y: float) -> float: return 0.085 * (0.5 - 0.5 * sin(y * 34.0 + 1.2 * sin(f * 2.0))) * smoothstep(1.50, 1.38, y) * _past(absf(f), 0.75, 0.3) + 0.030 * smoothstep(1.28, 1.12, y) + 0.018 * _lobes(f, 10.0) - 0.06 * exp(-pow(f - 0.42, 2.0) * 150.0) * smoothstep(1.35, 1.5, y),
				func(f: float, y: float) -> float: return 0.5 * _lobes(f, 10.0) + 0.5 * (0.5 - 0.5 * sin(y * 34.0 + 1.2 * sin(f * 2.0))))
		"locs":
			_shell(m, 22, 7, func(f: float) -> float: return lerpf(1.43 - 0.04 * smoothstep(0.2, 0.9, absf(f)), 1.09, _past(absf(f), 1.0, 0.15)),
				func(_f: float, _y: float) -> float: return -0.02, func(_f: float, _y: float) -> float: return 0.2)
			for i in 12:
				var f := (0.98 + 0.39 * (i / 2)) * (1.0 if i % 2 else -1.0)
				var out := Vector3(sin(f), 0, cos(f))
				var end := (1.035 if i > 1 else 1.065) + 0.03 * float(i / 2 % 2)
				m.tube([CROWN + out * 0.10 + Vector3(0, 0.285, 0), CROWN + out * 0.285 + Vector3(0, 0.155, 0), CROWN + out * 0.340 + Vector3(0, -0.04, 0), Vector3(0, end, CROWN.z) + out * 0.330],
					[0.030, 0.048, 0.056, 0.052], func(_u: float, v: float, _p: Vector3) -> Color: return _tone(0.35 + 0.65 * absf(sin(v * 11.0))), 5, 5)
		"quiff":
			_shell(m, 38, 9, func(f: float) -> float:
				var a := absf(f)
				return lerpf(lerpf(1.440, 1.295, _past(a, 0.90, 0.14)) - 0.080 * exp(-pow((a - 1.16) / 0.16, 2.0)), 1.10, _past(a, 1.92, 0.22)),
				func(f: float, y: float) -> float: return 0.012 * _lobes(f, 11.0) - 0.035 * smoothstep(1.48, 1.32, y), func(f: float, y: float) -> float: return 0.25 + 0.5 * smoothstep(1.32, 1.48, y) * _lobes(f, 11.0), true)
		"headscarf":
			_scarf(m)
		_:
			_shell(m, 48, 12, func(f: float) -> float:
				var a := absf(f)
				return lerpf(1.425 - 0.052 * _round(f, 13.0), lerpf(1.032 + 0.50 * pow(a - 1.47, 2.0), 1.075, _past(a, 1.92, 0.12)), _past(a, 1.0, 0.08)),
				func(f: float, y: float) -> float:
					var a := absf(f)
					return 0.16 * _round(f, 13.0) * smoothstep(1.52, 1.41, y) * _past(-a, -1.0, 0.08) + 0.10 * exp(-pow((y - 1.13) / 0.10, 2.0)) * exp(-pow((a - 1.42) / 0.33, 2.0)) - 0.17 * smoothstep(1.26, 1.06, y) * _past(a, 1.95, 0.25),
				func(f: float, _y: float) -> float: return _lobes(f, 13.0 if absf(f) < 0.95 else 9.0))


## A round head of curls: one soft mass in rows of them, each sitting between two of the row below. What is always there is the
## lower two rows, with a plain cap to go under a hat. What a hat hides goes on from the crease above those.
static func _curls(m: MeshKit, under_hat: bool) -> void:
	if under_hat:
		m.surf(18, 4, func(u: float, v: float) -> Vector3:
			var f := (u - 0.5) * TAU
			var w := sin(v * PI * 0.5) * lerpf(0.90, 1.04, _past(absf(f), 0.95, 0.16))
			return CROWN + Vector3(sin(f) * CAP.x * w, lerpf(CAP.y, lerpf(0.158, 0.060, _past(absf(f), 1.0, 0.16)), 1.0 - cos(v * PI * 0.5)), cos(f) * CAP.z * w), _tone(0.3), true)
		_curl_rows(m, 48, [0.0, -1.0, -2.0, -3.0, -4.5, -6.0, -7.0], true)
	else:
		_curl_rows(m, 48, [-1.0, 0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0], false)
		_curl_rows(m, 24, [6.0, 7.5, 9.0, 10.0], false)


## Rows of points from one step to another. A step is a third of a curl, up from the crease that a hat comes down to.
static func _curl_rows(m: MeshKit, round_: int, steps: Array, under_hat: bool) -> void:
	var last := steps.size() - 1
	var first := m.points.size()
	m.surf(round_, last, func(u: float, v: float) -> Vector3:
		var f := (u - 0.5) * TAU
		var step: float = steps[roundi(v * last)]
		var turned_in := step == (-7.0 if under_hat else -1.0)
		var on := (-6.0 if under_hat else 0.0) if turned_in else step
		var t := 0.155 + on * 0.147 - (0.105 * _curl_lean(f, on) if fposmod(on, 3.0) == 0.0 and on < 9.0 else 0.0)
		if on == 10.0:
			t = PI * 0.5
		var out := Vector3(sin(f) * cos(t), sin(t), cos(f) * cos(t))
		var at := out * (Vector3(CAP.x * 1.07, 0.365 if t > 0.0 else 0.41, CAP.z * 1.03) + Vector3.ONE * 0.052 * _curl(f, on)) + Vector3(0, 1.345, CROWN.z)
		var edge := lerpf(1.425, 1.115, _past(absf(f), 1.04, 0.16)) - 0.022 * absf(_curl_lean(f, on))
		if at.y < edge:  # Close over the brow, so that it is not a brim.
			at = Vector3(at.x, edge, at.z) if not under_hat else CROWN + Vector3(sin(f) * CAP.x * 0.90, edge - CROWN.y, cos(f) * CAP.z * 0.90)
		if turned_in and (under_hat or absf(f) < 1.5):  # Only over the face: the rest rests on the rows below.
			at = (at - CROWN) * Vector3(0.70, 1, 0.70) + CROWN + Vector3(0, 0.012, 0)
		return at, func(u: float, v: float, _p: Vector3) -> Color:
			var step: float = steps[roundi(v * last)]
			return _tone(0.0 if step in [-1.0, -7.0] and (step == -7.0 or not under_hat) else _curl((u - 0.5) * TAU, step)), true)
	for i in range(first, m.points.size()):  # Shaded half as the round they all make together, so that it is soft and not a bag of stones.
		var out := (m.points[i] - Vector3(0, 1.30, CROWN.z)).normalized()
		m.normals[i] = m.normals[i].lerp(out, 0.55).normalized()


## How near the middle of a curl this is, from -1 to 1, going round. A step is a third of a curl, up from the crease at 0.
static func _curl_lean(f: float, step: float) -> float:
	var row := floori(step / 3.0)
	return cos((f + (PI / 12.0 if posmod(row, 2) == 1 else 0.0)) * (12.0 if row < 2 else 6.0))


## 1 on top of a curl and 0 in the crease between two.
static func _curl(f: float, step: float) -> float:
	if step in [9.0, 10.0]:
		return 0.8 if step == 10.0 else 0.3
	return 0.0 if fposmod(step, 3.0) == 0.0 else pow(0.5 + 0.5 * _curl_lean(f, step), 0.22)


## "top" is what a hat hides, and "tail" is what swings.
static func _hair_more(m: MeshKit, style: String, part: String) -> void:
	var band := Color("e07a5a")
	match style + " " + part:
		"curls top":
			_curls(m, false)
		"quiff top":  # Rolled up and back from the brow, higher on one side.
			m.xf = Transform3D(Basis.from_euler(Vector3(-0.42, 0, -0.10)), Vector3(0.01, 1.515, 0.075))
			m.surf(10, 20, func(u: float, v: float) -> Vector3:
				var a := u * TAU
				var x := -cos(v * PI)
				var r := pow(sin(v * PI), 0.62) * (0.92 + 0.10 * _lobes(v * PI, 10.0)) * (1.0 + 0.14 * x)
				return Vector3(x * 0.265 + 0.035 * sin(a) * r, sin(a) * r * 0.122, cos(a) * r * 0.205 - 0.05 * x * x), func(_u: float, v: float, _p: Vector3) -> Color:
					return _tone(_lobes(v * PI, 10.0)), true)
			m.xf = Transform3D.IDENTITY
		"ponytail tail":
			m.tube([Vector3(0, 1.36, -0.28), Vector3(0, 1.375, -0.375), Vector3(0, 1.31, -0.455), Vector3(0, 1.17, -0.460), Vector3(0, 1.02, -0.425), Vector3(0, 0.93, -0.435)],
				[0.05, 0.060, 0.100, 0.112, 0.082, 0.022], func(u: float, _v: float, _p: Vector3) -> Color: return _tone(0.35 + 0.65 * _lobes(u * TAU, 5.0)), 10, 11)
			_ring(m, Vector3(0, 1.372, -0.362), Vector3(-PI * 0.5 + 0.3, 0, 0), 0.055, 0.026, band)
		"braids tail":
			for s: float in [-1.0, 1.0]:
				var path := [Vector3(s * 0.225, 1.19, -0.19), Vector3(s * 0.325, 1.155, -0.205), Vector3(s * 0.365, 1.095, -0.225), Vector3(s * 0.368, 1.025, -0.232)]
				m.surf(7, 11, func(u: float, v: float) -> Vector3:
					var t := v * 3.0
					var i := mini(int(t), 2)
					var p: Vector3 = (path[i] as Vector3).cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, 3)], t - i)
					var r := (0.047 + 0.020 * absf(sin(v * PI * 4.0))) * smoothstep(-0.03, 0.08, v)
					return p + Vector3(cos(u * TAU) * 0.9, 0.0, sin(u * TAU)) * r + Vector3(0, 0, 0.012 * sin(v * PI * 4.0)), func(_u: float, v: float, _p: Vector3) -> Color: return _tone(absf(sin(v * PI * 4.0))), true)
				_ring(m, Vector3(s * 0.368, 1.025, -0.232), Vector3.ZERO, 0.032, 0.022, band)
				m.ball(Vector3(s * 0.370, 0.985, -0.234), Vector3(0.048, 0.042, 0.048), HAIR, 7, 5)
		"bun tail":
			m.surf(14, 8, func(u: float, v: float) -> Vector3:
				var d := Vector3(sin(v * PI) * cos(u * TAU), sin(v * PI) * sin(u * TAU), -cos(v * PI))
				var k := 1.0 + 0.05 * sin(u * TAU * 3.0 + v * 9.0) * sin(v * PI)
				return Vector3(0, 1.135, -0.375) + d * Vector3(0.135, 0.125, 0.105) * k, func(u: float, v: float, _p: Vector3) -> Color:
					return _tone(0.5 + 0.5 * sin(u * TAU * 3.0 + v * 9.0)), true)
			_ring(m, Vector3(0, 1.145, -0.325), Vector3(-PI * 0.5, 0, 0), 0.098, 0.024, band)
		"long tail":
			m.surf(18, 8, func(u: float, v: float) -> Vector3:
				var a := u * TAU
				var y := lerpf(1.24, 0.70, sin(v * PI * 0.5))
				var end := 1.0 if v < 0.95 else 0.4
				var across := cos(a) * lerpf(1.25, 0.62, smoothstep(1.02, 0.72, y)) * (1.0 if v < 0.95 else 0.85)
				var out := lerpf(0.905, 0.90, smoothstep(0.9, 1.1, y)) - 0.03 + (0.075 + 0.012 * _lobes(a, 14.0)) * -sin(a) * end
				return CROWN + Vector3(sin(across) * CAP.x * out, y - CROWN.y, -cos(across) * CAP.z * out), func(u: float, _v: float, _p: Vector3) -> Color: return _tone(_lobes(u * TAU, 14.0)), true)
		"headscarf tail":
			m.surf(12, 6, func(u: float, v: float) -> Vector3:
				var a := u * TAU
				var y := lerpf(1.16, 0.80, sin(v * PI * 0.5))
				var wide := lerpf(0.06, 0.13, v) * (1.0 if v < 0.95 else 0.85)
				return Vector3(cos(a) * wide + 0.03 * v, y, -0.345 + 0.03 * v + 0.026 * sin(a) + 0.010 * cos(a * 3.0)), func(u: float, _v: float, _p: Vector3) -> Color: return _tone(0.3 + 0.6 * _lobes(u * TAU, 6.0)), true)
			_lump(m, Vector3(0, 1.16, -0.345), Vector3(0.085, 0.062, 0.05), Vector3.ZERO, 8, 6)


## A tie: a small ring of clay round a tail of hair. Flat it lies like a plate, and `turn` tips it.
static func _ring(m: MeshKit, at: Vector3, turn: Vector3, wide: float, thick: float, color: Color) -> void:
	m.xf = Transform3D(Basis.from_euler(turn), at)
	m.surf(9, 5, func(u: float, v: float) -> Vector3:
		return Vector3(cos(u * TAU) * (wide + thick * cos(v * TAU)), thick * sin(v * TAU), sin(u * TAU) * (wide + thick * cos(v * TAU))), color, true)
	m.xf = Transform3D.IDENTITY


## A soft scarf over the hair and round under the chin, in folds that gather at the nape, with a pale band at the brow.
static func _scarf(m: MeshKit) -> void:
	var fold := func(a: float, t: float) -> float: return 0.5 + 0.5 * sin(a * 6.0 + 2.4 * cos(t * 1.3)) * smoothstep(0.75, 1.2, t)
	m.surf(36, 12, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var row := roundi(v * 12)
		var t := lerpf(0.84, PI, maxf(0.0, (row - 2) / 10.0))
		var puff := 1.0 + 0.040 * (float(fold.call(a, t)) - 0.5)
		if row < 2:  # The edge is turned in.
			t = [0.93, 0.83][row]
			puff = [0.88, 0.97][row]
		var d := Vector3(cos(a) * sin(t) * (1.0 - 0.06 * maxf(0.0, sin(a)) * cos(t)), sin(a) * sin(t), cos(t))
		return Vector3(0, 1.255, -0.03) + d * Vector3(0.355, 0.322 if d.y > 0.0 else 0.314, 0.340) * puff, func(u: float, v: float, _p: Vector3) -> Color:
			return _tone(0.15 + 0.85 * float(fold.call(u * TAU, lerpf(0.84, PI, maxf(0.0, v * 12.0 - 2.0) / 10.0)))), true)
	var band := []
	for i in 9:
		var a := PI * (0.12 + 0.76 * i / 8.0)
		band.append(Vector3(0, 1.255, -0.03) + Vector3(cos(a) * sin(0.84), sin(a) * sin(0.84), cos(0.84)) * Vector3(0.338, 0.306, 0.327))
	m.tube(band, [0.012, 0.022, 0.024, 0.024, 0.024, 0.024, 0.024, 0.022, 0.012], Color("f6ead0"), 6, 10)
