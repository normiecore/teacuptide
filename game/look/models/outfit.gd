class_name Outfit
extends RefCounted
## The player's clothes on an animal or a small crab. There is one wardrobe for everybody (core/wardrobe.gd): the same hat fits
## whoever has it on. What somebody wears is joined into their own mesh, on the joints it belongs to, so somebody dressed is
## still one draw and moves as before.
##   Outfit.put_on(animal, worn)             # anything made by Animal.make
##   figure.dress(..., worn)                 # a SmallCrabFigure
## `worn` is what Wardrobe.on() gives: {"head": {"id": "straw_hat", "dye": ""}, "neck": ...}
## A new kind of animal needs a line in SEATS. See it with tests/animal_sheet.gd, such as quokka+straw_hat+bow.pigface.

const HAT := 0.36  ## How wide a head hats are drawn for, from its middle.
const FINE := 0.0016  ## Detail smaller than this is left out: these are small things on small animals.
const SHAWLS := ["shawl", "knit_shawl", "knit_lace", "knit_collar"]
const HANGS := ["scarf", "neckerchief"]  ## Long enough in front to touch the ground.

## Where clothes sit on each kind of animal, at rest, in its own space.
##   head   [joint, where the hat's rim is, half the width of the head there, how far it tips back in radians]
##          and for somebody with feathers standing up on top, how high they reach under a hat
##   neck   [joint, middle of the neck, how far it reaches to the side and to the front, which way the neck leans forward]
##          and for somebody low to the ground, where the front of it goes instead: [place, size, how much of its length hangs down, lean]
## Without a "head", hats don't stay on.
const SEATS := {
	"quokka": {"head": ["head", Vector3(0, 0.468, 0.135), 0.100, -0.10], "neck": ["body", Vector3(0, 0.300, 0.098), Vector2(0.112, 0.112), 0.62]},
	"tree_frog": {"head": ["head", Vector3(0, 0.1145, 0.034), 0.035, -0.14], "neck": ["body", Vector3(0, 0.076, 0.036), Vector2(0.062, 0.046), 0.95]},
	"gull": {"head": ["head", Vector3(0, 0.274, 0.100), 0.031, -0.06], "neck": ["neck", Vector3(0, 0.215, 0.080), Vector2(0.042, 0.040), 0.35]},
	"water_dragon": {"head": ["head", Vector3(0, 0.140, 0.212), 0.026, -0.10], "neck": ["neck", Vector3(0, 0.113, 0.178), Vector2(0.026, 0.028), 1.15]},
	"honeyeater": {"head": ["head", Vector3(0, 0.155, 0.036), 0.021, -0.12], "neck": ["head", Vector3(0, 0.127, 0.027), Vector2(0.0245, 0.0245), 0.45]},
	"flying_fox": {"neck": ["head", Vector3(0, -0.268, 0.002), Vector2(0.050, 0.046), PI]},
	"little_penguin": {"head": ["head", Vector3(0, 0.400, 0.022), 0.052, -0.10], "neck": ["body", Vector3(0, 0.291, 0.019), Vector2(0.062, 0.062), 0.12]},
	"wombat": {"head": ["head", Vector3(0, 0.292, 0.150), 0.092, -0.12], "neck": ["body", Vector3(0, 0.196, 0.085), Vector2(0.140, 0.120), 1.05]},
	"bowerbird": {"head": ["head", Vector3(0, 0.202, 0.056), 0.031, -0.10], "neck": ["head", Vector3(0, 0.158, 0.048), Vector2(0.040, 0.040), 0.40]},
	# Those with a name. What they came in is drawn on them, and only where there is room is there a place for something more.
	"button": {"head": ["head", Vector3(0, 0.196, 0.062), 0.048, -0.16]},
	"walter": {"head": ["head", Vector3(0, 0.366, 0.082), 0.092, -0.10], "tie": ["head", Vector3(0, 0.104, 0.148), 0.052, -0.25], "wrap": ["body", Transform3D.IDENTITY]},
	"pearl": {"head": ["head", Vector3(0, 0.366, 0.040), 0.062, -0.10]},
	"doris": {"neck": ["body", Vector3(0, 0.205, 0.108), Vector2(0.140, 0.122), 1.10]},
	"norris": {"head": ["head", Vector3(0, 0.400, 0.022), 0.060, -0.10, 0.416]},
	"ingrid": {"neck": ["body", Vector3(0, 0.395, 0.0), Vector2(0.090, 0.080), 0.10]},
	"sid": {"head": ["head", Vector3(0, 0.300, 0.102), 0.034, -0.06, 0.317], "neck": ["neck", Vector3(0, 0.232, 0.086), Vector2(0.036, 0.036), 0.35]},
	"marram": {"head": ["head", Vector3(0, 0.468, 0.135), 0.100, -0.10]},
	"nettle": {"neck": ["body", Vector3(0, 0.300, 0.098), Vector2(0.112, 0.112), 0.62]},
	"pim": {"head": ["head", Vector3(0, 0.333, 0.078), 0.082, -0.08]},
	"bo": {"head": ["head", Vector3(0, 0.333, 0.078), 0.082, -0.08]},
	"dilly": {"neck": ["body", Vector3(0, 0.118, 0.0), Vector2(0.140, 0.112), 0.30, [Vector3(0, 0.086, 0.112), 0.070, 0.5, 0.0]]},
	"tuck": {"neck": ["body", Vector3(0, 0.118, 0.0), Vector2(0.140, 0.112), 0.30, [Vector3(0, 0.086, 0.112), 0.070, 0.5, 0.0]]},
}

static var _made := {}
static var _worn := {}


## Which slots stay on this kind of animal.
static func slots(id: String) -> Array:
	return SEATS.get(id, {}).keys().filter(func(slot: String) -> bool: return slot in ["head", "neck"]) + (["body"] if KnittedModels.BODY.has(id) else [])


## Who an animal is drawn as: its own name if it has one, or its kind.
static func who(a: Animal) -> String:
	var kinds: Array = Animal.code(a.id).KINDS
	var called: String = kinds[a.kind].get("id", a.id) if a.kind < kinds.size() else a.id
	return called if SEATS.has(called) and not Named.about(called).is_empty() else a.id


## Everything somebody has on, as [mesh, joint, where it goes]. `seats` is a line of SEATS.
static func parts(seats: Dictionary, worn: Dictionary) -> Array:
	var out := []
	if seats.has("head") and worn.has("head"):
		var s: Array = seats.head
		var item: Dictionary = worn.head
		if item.get("down", false):  # Far too big, and down over the eyes (play/silly.gd). Only a crab's head is round enough for it.
			out.append([_hat(item.id, item.dye), s[0], Transform3D(Basis(Vector3.RIGHT, s[3] + 0.30).scaled(Vector3.ONE * s[2] / HAT * 1.30), s[1] + Vector3(0, -0.62, 0.20) * s[2])])
		else:
			out.append([_hat(item.id, item.dye), s[0], Transform3D(Basis(Vector3.RIGHT, s[3]).scaled(Vector3.ONE * s[2] / HAT), s[1])])
	if seats.has("neck") and worn.has("neck"):
		var s: Array = seats.neck
		var item: Dictionary = worn.neck
		var lean: float = s[3]
		if item.id in ["knit_collar", "knit_lace"] and s.size() > 4:  # The widest lie flatter, or the front of them would be in the ground.
			lean = minf(lean, 0.25)
		elif item.id == "knit_collar" and lean < 2.0:
			lean = minf(lean, 0.80)
		var on := Transform3D(Basis(Vector3.RIGHT, lean), s[1])
		var wide: Vector2 = s[2]
		var mean := (wide.x + wide.y) * 0.5
		var deep := mean * (0.25 if item.id in SHAWLS and s.size() > 4 else 0.72 if item.id == "knit_lace" and s[3] > 0.8 else 1.0)  # Or the hem would be in the ground.
		out.append([band(item.id, item.dye), s[0], on * Transform3D(Basis.from_scale(Vector3(wide.x, deep, wide.y)), Vector3.ZERO)])
		var at := on * Transform3D(Basis.from_scale(Vector3.ONE * mean), Vector3(0, 0, wide.y))
		if s.size() > 4:
			var low: Array = s[4]
			at = Transform3D(Basis(Vector3.RIGHT, low[3]) * Basis.from_scale(Vector3(1.0, low[2] if item.id in HANGS else 1.0, 1.0) * low[1]), low[0])
		if item.id == "knit_pockets":
			out.append_array(TaughtModels.ends(item.dye, s))
		elif not Knitted.is_knitted(item.id):
			out.append([front(item.id, item.dye), s[0], at])
	if seats.has("tie") and worn.has("tie"):  # What the story has given somebody, over and above what the player can (core/story_wear.gd).
		var s: Array = seats.tie
		out.append([front("bow", worn.tie.get("dye", "")), s[0], Transform3D(Basis(Vector3.RIGHT, s[3]).scaled(Vector3.ONE * s[2]), s[1])])
	if seats.has("wrap") and worn.has("wrap"):
		out.append([_wrap(worn.wrap.colours), seats.wrap[0], seats.wrap[1]])
	return out


## A blanket of two colours round an old crab's back and over his shoulders, on top of the towel he always has there.
static func _wrap(colours: Array) -> Mesh:
	var m := MeshKit.new(77)
	var of := func(c: String) -> Color: return Color(Wardrobe.dyes()[c]) if Wardrobe.dyes().has(c) else Color("efe6d2")
	var one: Color = of.call(colours[0]) if colours.size() > 0 else Color("c9793f")
	var two: Color = of.call(colours[1]) if colours.size() > 1 else one.lightened(0.35)
	var mid := Vector3(0, 0.150, -0.015)
	var wide := Vector3(0.172, 0.108, 0.130)
	m.stuff = "cloth"
	m.surf(16, 30, func(u: float, v: float) -> Vector3:
		var turn := lerpf(-2.30, 2.30, v)
		var low := lerpf(-0.30, 0.10, smoothstep(1.2, 2.2, absf(turn)))
		var high := lerpf(low, 1.15, u)
		var out := 0.020 + 0.005 * sin(turn * 11.0) * (1.0 - u) + 0.004 * u
		return mid + Vector3(sin(turn) * cos(high), sin(high), -cos(turn) * cos(high)) * (wide + Vector3.ONE * out),
		func(u: float, _v: float, _p: Vector3) -> Color: return one if int(u * 6.0) % 2 == 0 else two, false, false)
	return m.mesh()


## Dresses an animal in exactly this and nothing else. With {} it is as it was born.
static func put_on(a: Animal, worn: Dictionary) -> void:
	var stored: Array = Skins.of(a.id).get("kinds", [])
	if a.kind >= stored.size():
		return
	var key := "%s:%d %s" % [a.id, a.kind, worn]
	if not _worn.has(key):
		var on := parts(SEATS.get(who(a), {}), worn)
		if _worn.size() > 40:
			_worn.clear()
		var jumper: Dictionary = worn.get("body", {}) if KnittedModels.BODY.has(who(a)) else {}
		_worn[key] = Skins.mesh(a.id, a.kind) if on.is_empty() and jumper.is_empty() else _joined(a, on, jumper)
	if a.mesh != _worn[key]:
		a.put_on(_worn[key], a.about.get("reach", 0.5))


static func _joined(a: Animal, on: Array, jumper := {}) -> ArrayMesh:
	var own := Skins.parts(a.id, a.kind)
	var wool := []
	if not jumper.is_empty():
		var how := TaughtModels.reach(KnittedModels.BODY[who(a)], jumper.id)
		var over := TaughtModels.over(own, a.names["body"], how, jumper.id, jumper.dye)
		if over != null:
			on = on + [[over, "body", Transform3D.IDENTITY]]
		var both := KnittedModels.wrapped(own, a.names["body"], how, jumper.id, jumper.dye)
		wool = both[0]
		own = both[1]
	var j := Join.new()
	j.add_parts(own, Transform3D.IDENTITY, 0)
	var head: Array = SEATS[who(a)].get("head", [])
	if head.size() > 4 and on.any(func(part: Array) -> bool: return part[1] == head[0] and part[2].origin == head[1]):
		_tuck(j, head[4], head[1])
	j.bones = own[0][Mesh.ARRAY_BONES].duplicate()
	j.weights = own[0][Mesh.ARRAY_WEIGHTS].duplicate()
	if not wool.is_empty():
		j.add_parts(wool)
		var from: int = own[0][Mesh.ARRAY_VERTEX].size() * 4
		for i in wool[0][Mesh.ARRAY_BONES].size():  # It bends as what is under it does.
			j.bones[from + i] = wool[0][Mesh.ARRAY_BONES][i]
			j.weights[from + i] = wool[0][Mesh.ARRAY_WEIGHTS][i]
	j.least = FINE
	for part: Array in on:
		j.add(part[0], part[2], a.names[part[1]])
	return j.mesh()


## Presses down and in whatever stands up higher than this, so that it doesn't come through the hat.
static func _tuck(j: Join, high: float, under: Vector3) -> void:
	for i in j.points.size():
		var p := j.points[i]
		if p.y > high:
			j.points[i] = p.lerp(under, minf(1.0, (p.y - high) * 40.0))
			j.points[i].y = high


## The hats people wear. Only the crown is drawn again, with fewer and larger flowers: on a frog the nine small ones are a
## blur that takes more drawing than the frog.
static func _hat(id: String, dye: String) -> Mesh:
	return ClothesModels.hat(id, dye) if id != "flower_crown" else ClothesModels.drawn("crown", id, dye, _crown)


static func _crown(m: MeshKit) -> void:
	var petal := Color(Wardrobe.about("flower_crown").base)
	var ring := func(a: float) -> Vector3: return Vector3(cos(a) * 0.325, 0.035 - 0.03 * sin(a), -0.05 + sin(a) * 0.32)
	m.tube(range(13).map(func(i: int) -> Vector3: return ring.call(i * TAU / 12.0)), range(13).map(func(_i: int) -> float: return 0.032), Color("6f9a50"), 5, 14)
	for i in 6:
		var a := i * TAU / 6.0 + PI * 0.5
		var p: Vector3 = ring.call(a)
		var out := Vector3(cos(a), 0.75, sin(a)).normalized()
		var side := Vector3(-sin(a), 0, cos(a))
		var up := side.cross(out)
		for k in 5:
			var b := k * TAU / 5.0
			m.ball(p + out * 0.034 + (side * cos(b) + up * sin(b)) * 0.064, Vector3(0.050, 0.044, 0.050), petal if i % 3 else petal.lightened(0.18), 6, 3)
		m.ball(p + out * 0.075, 0.038, Color("f6d36b"), 6, 3)


# --- What goes round a neck ---------------------------------------------------------------------------------------


## Round a neck that reaches 1 from its middle, which is at nothing, and points up.
static func band(id: String, dye := "") -> Mesh:
	return ClothesModels.drawn("band:" + id, id, dye, func(m: MeshKit) -> void: _band(m, id))


## What hangs or is tied in front, from where the neck ends at nothing, facing +z.
static func front(id: String, dye := "") -> Mesh:
	return ClothesModels.drawn("front:" + id, id, dye, func(m: MeshKit) -> void: _front(m, id))


static func _ring(m: MeshKit, fat: Vector2, color: Variant, nu := 16, nv := 6, low := 0.0) -> void:
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		var r := 1.0 + fat.x * cos(a)
		return Vector3(cos(u * TAU) * r, low + fat.y * sin(a), sin(u * TAU) * r), color, true)


static func _band(m: MeshKit, id: String) -> void:
	if Knitted.is_knitted(id):
		KnittedModels.band(m, id)
		return
	var color := Color(Wardrobe.about(id).base)
	match id:
		"scarf": _ring(m, Vector2(0.26, 0.30), color)
		"shawl":
			m.surf(20, 6, func(u: float, v: float) -> Vector3:
				var r := lerpf(0.92, 1.62, pow(v, 0.7))
				var hem := -0.62 - 0.14 * absf(sin(u * TAU * 5.0))
				return Vector3(cos(u * TAU) * r, lerpf(0.12, hem, v), sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
					return ClothesModels.CREAM if roundi(v * 6) == 5 else color, true)
			_ring(m, Vector2(0.16, 0.16), color, 16, 5, 0.08)
		"neckerchief": _ring(m, Vector2(0.15, 0.17), color)
		_: _ring(m, Vector2(0.09, 0.13), color)


static func _front(m: MeshKit, id: String) -> void:
	var color := Color(Wardrobe.about(id).base)
	match id:
		"scarf":
			m.ball(Vector3(0.34, -0.06, 0.20), Vector3(0.28, 0.26, 0.20), color, 8, 5)
			m.surf(3, 7, func(u: float, v: float) -> Vector3:
				return Vector3(0.36 + (u - 0.5) * (0.44 + 0.10 * v) + 0.10 * v, -0.10 - 1.25 * v, 0.27 + 0.10 * sin(v * PI) + 0.05 * cos((u - 0.5) * PI)),
				func(_u: float, v: float, _p: Vector3) -> Color: return ClothesModels.CREAM if v > 0.62 and v < 0.80 or v > 0.90 else color, false, false)
		"shawl":
			m.ball(Vector3(0, -0.06, 0.22), Vector3(0.17, 0.17, 0.09), Color("f3d078"), 8, 5)
		"neckerchief":  # A corner down the front, with a spotted hem.
			m.surf(8, 6, func(u: float, v: float) -> Vector3:
				var a := (u - 0.5) * 2.1 * (1.0 - v * 0.94)
				return Vector3(sin(a) * 1.13, 0.06 - 1.12 * v, cos(a) * 1.13 - 1.0 + 0.05 + 0.16 * v), func(u: float, v: float, _p: Vector3) -> Color:
					return ClothesModels.CREAM if v > 0.12 and (u < 0.07 or u > 0.93) else color, false, false)
			for at: Vector2 in [Vector2(-0.42, -0.20), Vector2(0.0, -0.24), Vector2(0.42, -0.20), Vector2(-0.20, -0.50), Vector2(0.20, -0.50), Vector2(0.0, -0.76)]:
				m.ball(Vector3(at.x, at.y, sqrt(1.28 - at.x * at.x) - 0.93 - 0.13 * at.y), Vector3(0.065, 0.065, 0.03), ClothesModels.CREAM, 6, 3)
		"bell_ribbon":
			var gold := Color("e9b44c")
			m.stuff = "smooth"
			m.ball(Vector3(0, -0.36, 0.20), Vector3(0.27, 0.27, 0.27), gold, 10, 7)
			m.surf(12, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.283, -0.33 - v * 0.055, 0.20 + sin(u * TAU) * 0.283), gold.lightened(0.35), true, false)
			m.box(Vector3(0, -0.53, 0.405), Vector3(0.05, 0.17, 0.06), Figure.DARK, Vector3(0.85, 0, 0), 0.01)
			m.ball(Vector3(0, -0.47, 0.44), 0.055, Figure.DARK, 6, 4)
			m.stuff = ""
			_loops(m, color, 0.72, Vector3(0, 0.02, 0.13))
		"bow":
			_loops(m, color, 1.0, Vector3(0, -0.06, 0.16))


## A bow: two loops, a knot and two tails.
static func _loops(m: MeshKit, color: Color, big: float, at: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		m.surf(8, 5, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var open := 0.10 + 0.36 * pow(sin(minf(v, 0.86) / 0.86 * PI * 0.5), 1.3)
			var end := 1.0 if v < 0.99 else 0.55
			return at + Vector3(s * (0.08 + 0.72 * v), sin(a) * open * end + 0.05 * v, cos(a) * 0.15 * end - 0.10 * v * v) * big,
			func(_u: float, v: float, _p: Vector3) -> Color: return color.darkened(0.22 * smoothstep(0.35, 0.0, v)), true)
		m.surf(2, 4, func(u: float, v: float) -> Vector3:
			return at + Vector3(s * (0.05 + 0.34 * v + (u - 0.5) * (0.16 + 0.16 * v)), -0.06 - 0.66 * v + (0.10 * absf(u - 0.5) * 2.0 * v), 0.02 + 0.05 * sin(v * PI)) * big, color.darkened(0.08), false, false)
	m.ball(at + Vector3(0, 0.0, 0.05) * big, Vector3(0.15, 0.17, 0.14) * big, color.darkened(0.06), 8, 5)


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all() -> void:
	_hat("flower_crown", "")
	for id: String in Wardrobe.garments():
		if Wardrobe.about(id).slot == "neck":
			band(id)
			if not Knitted.is_knitted(id):
				front(id)
