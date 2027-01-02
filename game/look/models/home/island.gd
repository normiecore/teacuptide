extends RefCounted
## Things given by people of the island. See FurnitureModels for what these constants mean.

const Kitchenware := preload("res://look/models/home/kitchen.gd")
const HEIGHT := {"teacup_sign": 1.36, "somebody_sign": 1.42, "music_stand": 1.22, "postbox": 1.30, "old_case": 0.44, "map_table": 0.86, "peg_basket": 0.52, "writing_box": 0.98, "flower_boots": 0.50}
const SEATS := {"old_case": [[Vector3(0, 0.150, 0.14), 0.0, "sit"]]}
const UNDER := {"teacup_sign": [[-0.72, 0, 0.20, 0.20, 0.6], [0.72, 0, 0.20, 0.20, 0.6]], "somebody_sign": [[-0.70, 0, 0.20, 0.20, 0.6], [0.70, 0, 0.20, 0.20, 0.6]],
	"music_stand": [0.32, 0.32, 0.55], "postbox": [0.30, 0.30, 0.75], "old_case": [0.46, 0.34, 0.85], "map_table": [0.92, 0.46, 0.75], "peg_basket": [0.38, 0.34, 0.8], "writing_box": [0.44, 0.34, 0.65],
	"flower_boots": [0.42, 0.30, 0.8]}
const TOUCH := {
	"teacup_sign": [Vector3(-0.55, 1.0, 0), Vector3(0, 1.0, 0), Vector3(0.55, 1.0, 0)],
	"somebody_sign": [Vector3(-0.55, 1.0, 0), Vector3(0, 1.0, 0), Vector3(0.55, 1.0, 0)],
	"music_stand": [Vector3(0, 0.95, 0), Vector3(0, 0.4, 0)],
	"postbox": [Vector3(0, 1.0, 0), Vector3(0, 0.45, 0)],
	"old_case": [Vector3(-0.2, 0.35, 0), Vector3(0.2, 0.35, 0)],
	"map_table": [Vector3(-0.6, 0.75, 0), Vector3(-0.2, 0.75, 0), Vector3(0.2, 0.75, 0), Vector3(0.6, 0.75, 0)],
	"flower_boots": [Vector3(-0.26, 0.3, 0), Vector3(0.02, 0.3, 0), Vector3(0.28, 0.25, 0)],
}
const PAINT := {"music_stand": HomeKit.PLUM, "postbox": HomeKit.CORAL, "peg_basket": HomeKit.CORAL, "flower_boots": HomeKit.GOLD, "old_case": Color("9c5a3c"), "writing_box": HomeKit.SEA}
const MOVES := {"music_stand": {"page": Vector3(0, 0.95, 0.02)}, "postbox": {"flag": Vector3(0.235, 0.90, 0.0)}, "old_case": {"lid": Vector3(0, 0.27, -0.27)}, "map_table": {"crab": Vector3(0, 0.80, 0)}}
const MATTER := {"teacup_sign": "wood", "somebody_sign": "wood", "music_stand": "wood", "postbox": "wood", "old_case": "wood", "map_table": "wood", "peg_basket": "cloth", "writing_box": "wood", "flower_boots": "cloth"}
const SLOTS := {
	"old_case": [Vector3(-0.25, 0.10, -0.10), Vector3(0.02, 0.10, -0.12), Vector3(0.27, 0.10, -0.08), Vector3(0.0, 0.10, 0.12)],
	"flower_boots": [Vector3(-0.265, 0.33, -0.075), Vector3(0.03, 0.40, -0.12), Vector3(0.295, 0.24, 0.02)],
}
const PAGE_TILT := 0.52  ## How far the music leans back.
const LID_OPEN := -1.85

## The places on the map, seen from the sea: where each stands on the table.
const PLACES := {"long_sand": Vector3(0.0, 0.80, 0.24), "river_mouth": Vector3(0.56, 0.80, 0.10), "green_pool": Vector3(0.20, 0.835, 0.01), "grass_shoulder": Vector3(0.36, 0.83, -0.21),
	"sounding_caves": Vector3(-0.32, 0.82, -0.22), "washing_cove": Vector3(-0.56, 0.80, 0.09)}


# --- Letters --------------------------------------------------------------------------------------------------------------


## Each letter as strokes in a box one high, with how wide it is.
const LETTERS := {
	"T": [0.62, [[0.0, 1.0, 0.62, 1.0], [0.31, 1.0, 0.31, 0.0]]],
	"E": [0.52, [[0.52, 1.0, 0.0, 1.0, 0.0, 0.0, 0.52, 0.0], [0.0, 0.52, 0.42, 0.52]]],
	"A": [0.68, [[0.0, 0.0, 0.34, 1.0, 0.68, 0.0], [0.14, 0.36, 0.54, 0.36]]],
	"C": [0.62, [[0.62, 0.82, 0.48, 0.98, 0.22, 0.96, 0.03, 0.68, 0.03, 0.32, 0.22, 0.04, 0.48, 0.02, 0.62, 0.18]]],
	"U": [0.62, [[0.0, 1.0, 0.0, 0.30, 0.14, 0.04, 0.48, 0.04, 0.62, 0.30, 0.62, 1.0]]],
	"P": [0.56, [[0.0, 0.0, 0.0, 1.0], [0.0, 0.98, 0.36, 0.98, 0.56, 0.75, 0.36, 0.50, 0.0, 0.48]]],
	"S": [0.56, [[0.54, 0.84, 0.30, 1.0, 0.04, 0.82, 0.14, 0.58, 0.44, 0.44, 0.54, 0.20, 0.28, 0.0, 0.0, 0.16]]],
	"O": [0.68, [[0.34, 1.0, 0.05, 0.80, 0.0, 0.50, 0.05, 0.20, 0.34, 0.0, 0.63, 0.20, 0.68, 0.50, 0.63, 0.80, 0.34, 1.0]]],
	"M": [0.80, [[0.0, 0.0, 0.08, 1.0, 0.40, 0.35, 0.72, 1.0, 0.80, 0.0]]],
	"B": [0.58, [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.36, 0.98, 0.50, 0.77, 0.34, 0.55, 0.02, 0.53], [0.34, 0.55, 0.58, 0.28, 0.38, 0.02, 0.0, 0.0]]],
	"D": [0.62, [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.34, 0.95, 0.60, 0.66, 0.60, 0.34, 0.34, 0.05, 0.0, 0.0]]],
	"Y": [0.62, [[0.0, 1.0, 0.31, 0.50, 0.62, 1.0], [0.31, 0.50, 0.31, 0.0]]],
	"L": [0.48, [[0.0, 1.0, 0.0, 0.0, 0.48, 0.0]]],
	"I": [0.10, [[0.05, 1.0, 0.05, 0.0]]],
	"V": [0.62, [[0.0, 1.0, 0.31, 0.0, 0.62, 1.0]]],
	"H": [0.60, [[0.0, 0.0, 0.0, 1.0], [0.60, 0.0, 0.60, 1.0], [0.0, 0.52, 0.60, 0.52]]],
	"R": [0.60, [[0.0, 0.0, 0.0, 1.0], [0.0, 0.98, 0.36, 0.98, 0.54, 0.75, 0.36, 0.52, 0.0, 0.50], [0.30, 0.50, 0.60, 0.0]]],
}


## Raised painted letters on something that faces the front. `how` gives each its {color, high, tilt, up, thick}.
static func letters(m: MeshKit, text: String, middle: Vector3, wide: float, how: Callable) -> void:
	var total := 0.0
	var each := []
	for i in text.length():
		each.append(how.call(i))
		total += LETTERS[text[i]][0] * each[i].high
	var gap := (wide - total) / maxf(1.0, text.length() - 1.0)
	var x := middle.x - wide * 0.5
	for i in text.length():
		var glyph: Array = LETTERS[text[i]]
		var h: Dictionary = each[i]
		var half := Vector2(glyph[0], 1.0) * 0.5
		var from := Vector2(x + half.x * h.high, middle.y + h.up)
		for stroke: Array in glyph[1]:
			var bend := stroke.size() > 8 and text[i] not in "ME"  # Round strokes curve, the others have corners.
			var path := []
			for k in stroke.size() / 2:
				var p: Vector2 = (Vector2(stroke[k * 2], stroke[k * 2 + 1]) - half).rotated(h.tilt) * h.high
				path.append(Vector3(from.x + p.x, from.y + p.y, middle.z))
			if bend:
				m.tube(path, path.map(func(_p: Vector3) -> float: return h.thick), h.color, 5, mini(12, path.size() + 2))
			else:
				for k in path.size() - 1:
					var out: Vector3 = (path[k + 1] - path[k]).normalized() * h.thick * 0.45
					m.tube([path[k] - out, path[k + 1] + out], [h.thick, h.thick], h.color, 5, 1)
		x += glyph[0] * h.high + gap


## A board standing up, its face to the front.
static func _board(m: MeshKit, at: Vector3, size: Vector3, color: Variant, tilt := 0.0, corner := 7.0) -> void:
	Kitchenware.slab(m, at, Vector3(size.x, size.z, size.y), color, corner, (Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, PI * 0.5)).get_euler(), 24)


static func _teacup_sign(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		m.tube([Vector3(s * 0.73, 0.0, -0.03), Vector3(s * 0.72, 0.65, -0.045), Vector3(s * 0.735, 1.30, -0.035)], [0.062, 0.052, 0.046], m.vary(HomeKit.DARK_WOOD, 0.03), 9, 6)
		m.ball(Vector3(s * 0.73, 0.03, -0.03), Vector3(0.13, 0.06, 0.12), HomeKit.STONE, 9, 5, 0.08)
	m.part(3, "lay")
	var old := m.rng.randf() * 9.0
	_board(m, Vector3(0, 1.0, 0.03), Vector3(1.94, 0.56, 0.065), func(_u: float, _v: float, p: Vector3) -> Color:
		var worn := smoothstep(0.35, 0.9, sin(p.x * 7.0 + old) * sin(p.y * 13.0 + p.x * 2.0)) + smoothstep(0.80, 0.97, absf(p.x))
		return Color("2f7f95").lerp(Color("b9a27e"), clampf(worn, 0.0, 0.8)))
	m.tube([Vector3(-0.90, 1.255, 0.045), Vector3(0.90, 1.255, 0.045)], [0.013, 0.013], HomeKit.CREAM, 5, 1)
	m.tube([Vector3(-0.90, 0.745, 0.045), Vector3(0.90, 0.745, 0.045)], [0.013, 0.013], HomeKit.CREAM, 5, 1)
	m.part(4, "hang")  # The cup, with a ribbon of steam.
	var c := Vector3(-0.68, 0.965, 0.060)
	m.surf(20, 7, func(u: float, v: float) -> Vector3:
		var r: float = [0.0, 0.045, 0.060, 0.115, 0.142, 0.150, 0.135, 0.0][roundi(v * 7)]
		var y: float = [-0.13, -0.13, -0.105, -0.055, 0.02, 0.085, 0.088, 0.075][roundi(v * 7)]
		return c + Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r * 0.32), func(_u: float, v: float, p: Vector3) -> Color:
			return Color("7a4b34") if v > 0.95 else (Color("e98a70") if absf(p.y - c.y - 0.005) < 0.03 else Color("fbf0da")), true)
	m.tube([c + Vector3(-0.13, 0.055, 0), c + Vector3(-0.205, 0.045, 0), c + Vector3(-0.195, -0.030, 0), c + Vector3(-0.105, -0.050, 0)], [0.016, 0.017, 0.017, 0.015], Color("fbf0da"), 6, 8)
	m.ball(c + Vector3(0, -0.150, 0), Vector3(0.165, 0.017, 0.035), Color("e98a70"), 14, 4)
	for s: float in [-0.045, 0.045]:
		m.tube([c + Vector3(s, 0.11, 0), c + Vector3(s + 0.022, 0.145, 0), c + Vector3(s - 0.012, 0.175, 0), c + Vector3(s + 0.012, 0.215, 0)], [0.008, 0.011, 0.010, 0.004], Color("cfe3e2"), 5, 7)
	m.part(5, "hang")
	letters(m, "TEACUP", Vector3(0.20, 1.0, 0.068), 1.22, func(i: int) -> Dictionary:
		return {"color": Color("fbf0da") if i != 3 else Color("f0dfba"), "high": 0.275, "tilt": [0.0, 0.0, 0.01, -0.02, 0.0, 0.0][i], "up": 0.0, "thick": 0.027})


static func _somebody_sign(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.part(1 if s < 0.0 else 2, "post")
		m.tube([Vector3(s * 0.70, 0.0, -0.02), Vector3(s * 0.73, 0.55, -0.05), Vector3(s * 0.70, 1.02, -0.035), Vector3(s * 0.74, 1.40, -0.03)], [0.058, 0.044, 0.048, 0.034], m.vary(HomeKit.PALE_WOOD.darkened(0.1), 0.03), 8, 8)
		m.ball(Vector3(s * 0.70, 0.03, -0.02), Vector3(0.12, 0.06, 0.12), HomeKit.DARK_STONE, 9, 5, 0.08)
	m.part(3, "lay")
	_board(m, Vector3(0.0, 1.17, 0.025), Vector3(1.92, 0.33, 0.055), Kitchenware.grain(m, Color("8a6040")), 0.018, 5.0)
	m.part(4, "lay")
	_board(m, Vector3(0.02, 0.81, 0.030), Vector3(1.82, 0.33, 0.055), Kitchenware.grain(m, Color("7d563a")), -0.022, 5.0)
	var paints := [Color("ffd45e"), Color("fff3dc"), Color("ff8a66"), Color("8fd6d8"), Color("f3a6bd"), Color("c4e07c"), Color("fff3dc"), Color("ffb14a"), Color("c9a9e6")]
	for row in 2:
		m.part(5 + row, "hang")
		var text: String = ["SOMEBODY", "LIVESHERE"][row]
		var words: Array = [[text, 0.0, 1.66]] if row == 0 else [["LIVES", -0.44, 0.70], ["HERE", 0.49, 0.60]]
		for w: Array in words:
			letters(m, w[0], Vector3(w[1], [1.17, 0.81][row], [0.062, 0.067][row]), w[2], func(i: int) -> Dictionary:
				var n: int = i + row * 5 + int(float(w[1]) * 7.0) + 3
				return {"color": paints[posmod(n * 4, 9)], "high": [0.20, 0.175, 0.215, 0.185, 0.205][posmod(n * 3, 5)], "tilt": [0.06, -0.09, 0.0, 0.11, -0.05][posmod(n * 2, 5)],
					"up": [0.012, -0.010, 0.0, 0.016][posmod(n, 4)], "thick": [0.019, 0.023, 0.017, 0.021][posmod(n * 3, 4)]})


# --- Music ----------------------------------------------------------------------------------------------------------------


static func _on_desk(p: Vector3) -> Vector3:
	return MOVES.music_stand.page + Basis(Vector3.RIGHT, -PAGE_TILT) * p


static func _music_stand(m: MeshKit) -> void:
	m.part(1, "post")
	for i in 3:
		var a := i * TAU / 3.0 + PI * 0.5
		var out := Vector3(cos(a), 0, sin(a))
		m.tube([Vector3(0, 0.30, 0), out * 0.15 + Vector3(0, 0.15, 0), out * 0.29 + Vector3(0, 0.02, 0)], [0.024, 0.022, 0.028], HomeKit.DARK_WOOD, 7, 5)
	HomeKit.turned(m, Vector3.ZERO, [[0.22, 0.0], [0.24, 0.035], [0.30, 0.045], [0.36, 0.026], [0.60, 0.022], [0.64, 0.040], [0.68, 0.022], [0.88, 0.024], [0.90, 0.0]], HomeKit.DARK_WOOD, 9)
	m.part(2, "lay")
	var tilt := Basis(Vector3.RIGHT, PI * 0.5 - PAGE_TILT).get_euler()
	Kitchenware.slab(m, _on_desk(Vector3(0, 0.0, -0.030)), Vector3(0.74, 0.035, 0.46), HomeKit.PLUM, 4.0, tilt, 18)
	m.tube([_on_desk(Vector3(-0.35, -0.215, 0.025)), _on_desk(Vector3(0, -0.225, 0.030)), _on_desk(Vector3(0.35, -0.215, 0.025))], [0.020, 0.024, 0.020], HomeKit.BRASS, 7, 6)
	m.part(3, "hang")
	for s: float in [-1.0, 1.0]:
		_sheet(m, s, 0.0)


static func _music_stand__page(m: MeshKit) -> void:
	_sheet(m, 1.0, 0.006)


## One page of music, on the left or the right of the fold, with a few fat notes on it. Both sides can be seen.
static func _sheet(m: MeshKit, side: float, up: float) -> void:
	var lift := func(k: float) -> float: return up + 0.030 * sin(minf(k * 1.6, 1.0) * PI) + 0.002
	for face in 2:
		m.surf(6, 1, func(u: float, v: float) -> Vector3:
			var k := u if face == 0 else 1.0 - u
			return _on_desk(Vector3(side * k * 0.30, lerpf(-0.19, 0.19, v), lift.call(k) - 0.002 * face)), HomeKit.CANVAS if face == 0 else HomeKit.CREAM, false, true)
	for row in 2:
		var y := 0.085 - row * 0.165
		for l in 2:
			m.tube([_on_desk(Vector3(side * 0.035, y - 0.035 + l * 0.07, lift.call(0.12) + 0.003)), _on_desk(Vector3(side * 0.15, y - 0.035 + l * 0.07, lift.call(0.5) + 0.003)), _on_desk(Vector3(side * 0.275, y - 0.035 + l * 0.07, lift.call(0.92) + 0.003))], [0.004, 0.004, 0.004], HomeKit.IRON.lightened(0.25), 3, 2)
		for i in 3:
			var x := 0.075 + i * 0.080
			var high: float = [-0.030, 0.005, 0.030, 0.010, 0.035, -0.015][i + row * 3 if side > 0.0 else 5 - i - row * 3]
			var p := Vector3(side * x, y + high, lift.call(x / 0.30) + 0.006)
			m.ball(_on_desk(p), Vector3(0.021, 0.016, 0.010), HomeKit.IRON, 6, 3)
			m.tube([_on_desk(p + Vector3(0.017, 0, 0)), _on_desk(p + Vector3(0.017, 0.062, 0))], [0.005, 0.005], HomeKit.IRON, 3, 1)


# --- The postbox ----------------------------------------------------------------------------------------------------------


static func _postbox(m: MeshKit) -> void:
	m.part(1, "set")
	for i in 5:
		var a := i * TAU / 5.0
		m.ball(Vector3(cos(a) * 0.13, 0.045, sin(a) * 0.13), Vector3(0.105, 0.075, 0.095), m.vary(HomeKit.STONE), 8, 5, 0.06)
	m.part(2, "post")
	m.tube([Vector3(0, 0.0, 0), Vector3(0.012, 0.35, 0), Vector3(0, 0.72, 0)], [0.066, 0.055, 0.060], HomeKit.DARK_WOOD, 9, 5)
	Kitchenware.slab(m, Vector3(0, 0.735, 0), Vector3(0.46, 0.05, 0.60), Kitchenware.grain(m, HomeKit.WOOD), 5.0, Vector3.ZERO, 16)
	m.part(3, "lay")
	var arch := func(u: float, r: float) -> Vector2:  # A loaf shape: flat below, round above.
		var a := u * TAU
		return Vector2(cos(a) * 0.205 * r, 0.955 + (sin(a) * 0.255 if sin(a) > 0.0 else maxf(sin(a) * 0.6, -0.195)) * r)
	m.surf(24, 7, func(u: float, v: float) -> Vector3:
		var i := roundi(v * 7)
		var p: Vector2 = arch.call(u, [0.0, 0.94, 1.0, 1.0, 1.0, 1.0, 0.94, 0.0][i])
		return Vector3(p.x, p.y, [-0.265, -0.265, -0.245, -0.235, 0.235, 0.245, 0.265, 0.265][i]), HomeKit.CORAL, true)
	var rim := []
	for i in 19:
		var p: Vector2 = arch.call(i / 18.0, 0.97)
		rim.append(Vector3(p.x, p.y, 0.262))
	m.tube(rim, rim.map(func(_p: Vector3) -> float: return 0.020), HomeKit.CREAM, 5, 18)
	m.part(4, "hang")
	m.tube([Vector3(-0.10, 1.03, 0.268), Vector3(0.10, 1.03, 0.268)], [0.021, 0.021], HomeKit.IRON, 6, 1)
	m.surf(2, 3, func(u: float, v: float) -> Vector3:  # The corner of a letter that didn't quite go in.
		return Vector3(-0.055 + u * 0.12 + v * 0.02, 1.03 - v * 0.07, 0.285 + v * 0.035), HomeKit.CANVAS, false, false)
	m.ball(Vector3(0, 0.875, 0.275), Vector3(0.045, 0.036, 0.014), HomeKit.CREAM, 9, 5)  # A little crab for a badge.
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.058, 0.905, 0.275), Vector3(0.019, 0.019, 0.012), HomeKit.CREAM, 7, 4)


static func _postbox__flag(m: MeshKit) -> void:
	var at: Vector3 = MOVES.postbox.flag
	m.part(5, "hang")
	m.ball(at, Vector3(0.026, 0.032, 0.032), HomeKit.BRASS, 8, 5)
	m.tube([at, at + Vector3(0.012, 0.32, 0)], [0.013, 0.012], HomeKit.BRASS, 6, 1)
	Kitchenware.slab(m, at + Vector3(0.012, 0.265, 0.085), Vector3(0.022, 0.125, 0.17), HomeKit.GOLD, 5.0, Vector3.ZERO, 12)


static var _plates := {}


## What its plate says, or "" before it has one. Nobody has to have typed a name of their own: then it is the giant crab's.
static func _on_plate(sim: Sim) -> String:
	if not Post.has_plate(sim):
		return ""
	var called := Friends.name_of(Friends.shown(sim)) if is_same(sim.state.friends.get("shown"), true) else ""
	for name: String in [called, str(sim.state.crab.name)]:
		if name not in ["", "<null>"] and CarvedLetters.can_write(name):
			return name
	return "HOME"


## Hangs under the shelf, in Dot's own paint.
static func _plate(called: String) -> Mesh:
	if not _plates.has(called):
		var m := MeshKit.new(61)
		Relief.slab(m, Vector3(0, 0.625, 0.285), Vector3(0.44, 0.17, 0.030), HomeKit.CREAM, 5.0, 20)
		for x: float in [-0.15, 0.15]:
			m.tube([Vector3(x, 0.70, 0.285), Vector3(x, 0.745, 0.285)], [0.010, 0.010], HomeKit.IRON, 5, 1)
		Relief.facing(m, Vector3(0, 0.625, 0.300))
		CarvedLetters.write(m, called, Vector2(0.37, 0.105), 0.012, HomeKit.SEA.darkened(0.35), Relief.flat(1.0))
		m.xf = Transform3D.IDENTITY
		_plates = {called: m.mesh()}  # There is one postbox, so only the last is kept.
	return _plates[called]


# --- The suitcase ---------------------------------------------------------------------------------------------------------


const LEATHER := Color("9c5a3c")


static func _old_case(m: MeshKit) -> void:
	m.part(1, "set")
	m.surf(28, 7, func(u: float, v: float) -> Vector3:  # Open at the top, with a lining.
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 7.0) + pow(absf(sin(a)), 7.0), -1.0 / 7.0)
		var i := roundi(v * 7)
		var r: float = [0.0, 0.94, 1.0, 1.0, 0.95, 0.93, 0.92, 0.0][i]
		return Vector3(cos(a) * k * 0.43 * r, [0.0, 0.0, 0.035, 0.27, 0.27, 0.25, 0.085, 0.08][i], sin(a) * k * 0.29 * r), func(u: float, v: float, p: Vector3) -> Color:
			return (Color("e8c9a0") if fposmod((p.x + p.z) * 9.0, 1.0) < 0.5 else Color("c9788a")) if v > 0.60 else LEATHER, true)
	m.part(2, "hang")
	for x: float in [-0.25, 0.25]:
		m.tube([Vector3(x, 0.02, 0.292), Vector3(x, 0.15, 0.300), Vector3(x, 0.262, 0.294)], [0.028, 0.028, 0.028], Color("5f3a2a"), 6, 3)
		m.ball(Vector3(x, 0.19, 0.318), Vector3(0.036, 0.030, 0.014), HomeKit.BRASS, 8, 5)
	for x: float in [-0.378, 0.378]:
		for z: float in [-0.247, 0.247]:
			m.ball(Vector3(x, 0.045, z), Vector3(0.052, 0.048, 0.050), HomeKit.BRASS, 8, 5)
	m.tube([Vector3(-0.09, 0.175, 0.300), Vector3(-0.075, 0.12, 0.340), Vector3(0.075, 0.12, 0.340), Vector3(0.09, 0.175, 0.300)], [0.016, 0.020, 0.020, 0.016], Color("5f3a2a"), 6, 9)


static func _old_case__lid(m: MeshKit) -> void:
	m.part(3, "lay")
	m.surf(28, 7, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 7.0) + pow(absf(sin(a)), 7.0), -1.0 / 7.0)
		var i := roundi(v * 7)
		var r: float = [0.0, 0.92, 0.95, 1.0, 1.0, 0.94, 0.80, 0.0][i]
		return Vector3(cos(a) * k * 0.435 * r, [0.375, 0.37, 0.278, 0.272, 0.365, 0.402, 0.412, 0.418][i], sin(a) * k * 0.295 * r), func(_u: float, v: float, p: Vector3) -> Color:
			return (Color("e8c9a0") if fposmod((p.x + p.z) * 9.0, 1.0) < 0.5 else Color("c9788a")) if v < 0.36 else LEATHER.lightened(0.05), true)
	for x: float in [-0.25, 0.25]:
		m.tube([Vector3(x, 0.285, 0.302), Vector3(x, 0.395, 0.275), Vector3(x, 0.420, 0.0), Vector3(x, 0.395, -0.275), Vector3(x, 0.285, -0.298)], [0.026, 0.026, 0.024, 0.026, 0.026], Color("5f3a2a"), 6, 10)
	# Where it has been: a ferry, a sun, and one that has half come off.
	m.xf = Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.02, 0.418, 0.08))
	m.ball(Vector3.ZERO, Vector3(0.100, 0.007, 0.100), HomeKit.SEA, 16, 4)
	m.ball(Vector3(0, 0.006, 0.015), Vector3(0.055, 0.006, 0.020), HomeKit.CREAM, 10, 4)
	m.ball(Vector3(0.012, 0.006, -0.020), Vector3(0.020, 0.006, 0.030), HomeKit.CORAL, 8, 4)
	m.xf = Transform3D(Basis(Vector3.UP, -0.35), Vector3(-0.06, 0.416, -0.15))
	m.ball(Vector3.ZERO, Vector3(0.085, 0.007, 0.055), HomeKit.GOLD, 14, 4)
	m.ball(Vector3(0, 0.005, 0), Vector3(0.030, 0.006, 0.030), HomeKit.CORAL, 10, 4)
	m.xf = Transform3D.IDENTITY


# --- The map table --------------------------------------------------------------------------------------------------------


static func _land(x: float, z: float) -> float:
	var r := Vector2(x / 0.60, z / 0.265).length() * (1.0 + 0.10 * sin(atan2(z, x) * 5.0 + 1.0))
	return clampf(1.0 - r, -0.2, 1.0)


static func _map_table(m: MeshKit) -> void:
	m.part(1, "post")
	for s: float in [-1.0, 1.0]:
		HomeKit.turned(m, Vector3(s * 0.52, 0, 0), [[0.0, 0.0], [0.0, 0.17], [0.05, 0.16], [0.09, 0.075], [0.20, 0.055], [0.34, 0.085], [0.48, 0.055], [0.60, 0.11], [0.65, 0.14], [0.65, 0.0]], HomeKit.DARK_WOOD, 10)
	m.tube([Vector3(-0.50, 0.24, 0), Vector3(0, 0.27, 0), Vector3(0.50, 0.24, 0)], [0.032, 0.040, 0.032], HomeKit.DARK_WOOD, 7, 5)
	m.part(2, "lay")
	Kitchenware.slab(m, Vector3(0, 0.695, 0), Vector3(1.86, 0.09, 0.88), Kitchenware.grain(m, Color("b57f4c")), 2.6, Vector3.ZERO, 26)
	var rim := []
	for i in 33:
		var a := i * TAU / 32.0
		var k := pow(pow(absf(cos(a)), 2.6) + pow(absf(sin(a)), 2.6), -1.0 / 2.6)
		rim.append(Vector3(cos(a) * k * 0.885, 0.755, sin(a) * k * 0.400))
	m.tube(rim, rim.map(func(_p: Vector3) -> float: return 0.030), HomeKit.DARK_WOOD.lightened(0.06), 6, 30)
	m.part(3, "set")  # The sea, with a line of foam round the land.
	m.surf(30, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := pow(pow(absf(cos(a)), 2.6) + pow(absf(sin(a)), 2.6), -1.0 / 2.6)
		var r := 1.0 - v
		return Vector3(cos(a) * k * 0.87 * r, 0.762 + 0.004 * sin(a * 9.0 + r * 20.0), sin(a) * k * 0.385 * r), func(_u: float, _v: float, p: Vector3) -> Color:
			var near := _land(p.x, p.z)
			return Color("2f8fb0").lerp(Color("7fd0cf"), smoothstep(-0.2, -0.02, near)), true, false)
	m.part(4, "shape")
	m.surf(30, 7, func(u: float, v: float) -> Vector3:  # The island, humped up at the back.
		var a := u * TAU
		var edge := 1.0 / (1.0 + 0.10 * sin(a * 5.0 + 1.0))
		var r := (1.0 - v) * edge
		var p := Vector3(cos(a) * 0.62 * r, 0.0, sin(a) * 0.275 * r)
		var up := 0.030 * smoothstep(0.0, 0.18, v) + 0.030 * smoothstep(0.1, 0.7, v)
		up += 0.10 * exp(-(Vector2(p.x + 0.02, p.z + 0.09) / Vector2(0.15, 0.09)).length_squared())
		up += 0.045 * exp(-(Vector2(p.x - 0.36, p.z + 0.18) / Vector2(0.13, 0.07)).length_squared())
		return Vector3(p.x, 0.758 + up, p.z), func(_u: float, v: float, p: Vector3) -> Color:
			var grass := Color("6fae4e").lerp(Color("4c8a46"), smoothstep(0.80, 0.86, p.y))
			return Color("f2dba6").lerp(grass, smoothstep(0.12, 0.30, v)).lerp(Color("b9a08a"), smoothstep(0.885, 0.91, p.y)), true)
	m.part(5, "hang")
	_places(m)


## The six places, each as the one thing it is known by.
static func _places(m: MeshKit) -> void:
	var at: Vector3 = PLACES.long_sand - Vector3(0, 0.015, 0.03)
	for t: Array in [[-0.05, 0.13, -0.03], [0.03, 0.17, 0.02]]:  # Palms.
		var top := at + Vector3(t[0] + t[2], t[1], 0)
		m.tube([at + Vector3(t[0], 0, 0), at + Vector3(t[0] + t[2] * 0.3, t[1] * 0.5, 0), top], [0.011, 0.009, 0.007], Color("a9784c"), 5, 3)
		for i in 5:
			var a := i * TAU / 5.0
			Kitchenware._leaf(m, top, Vector3(cos(a) * 0.065, 0.005, sin(a) * 0.065), 0.030, Color("4f9a48"), Color("a8cf5c"))
	at = PLACES.river_mouth - Vector3(0, 0.02, 0)  # The old lamp on its hook.
	m.tube([at + Vector3(-0.02, 0, -0.02), at + Vector3(-0.02, 0.13, -0.02), at + Vector3(0.01, 0.175, -0.02), at + Vector3(0.045, 0.155, -0.02)], [0.010, 0.009, 0.008, 0.007], HomeKit.IRON, 5, 8)
	m.glow = 0.7
	m.ball(at + Vector3(0.048, 0.125, -0.02), Vector3(0.022, 0.028, 0.022), HomeKit.GOLD, 8, 5)
	m.glow = 0.0
	var pool: Vector3 = PLACES.green_pool
	m.tube([pool + Vector3(0.02, 0.0, 0.0), Vector3(0.40, 0.795, 0.06), Vector3(0.60, 0.772, 0.115)], [0.014, 0.013, 0.016], Color("56b8c4"), 5, 8)  # Its river, down to the mouth.
	m.ball(pool, Vector3(0.072, 0.018, 0.048), Color("2fa58c"), 12, 4)
	for i in 5:
		var a := i * TAU / 5.0 + 0.3
		m.ball(pool + Vector3(cos(a) * 0.080, 0.015, sin(a) * 0.055), Vector3(0.026, 0.030, 0.024), Color("3d7f46"), 6, 4)
	at = PLACES.grass_shoulder  # One tree, blown over.
	m.tube([at + Vector3(-0.02, -0.02, 0), at + Vector3(-0.01, 0.07, 0), at + Vector3(0.03, 0.11, 0)], [0.011, 0.009, 0.006], Color("7a6150"), 5, 4)
	for i in 3:
		m.ball(at + Vector3(0.025 + i * 0.032, 0.115 + i * 0.006, 0), Vector3(0.036 - i * 0.006, 0.018, 0.028), Color("c9b04a"), 7, 4)
	at = PLACES.sounding_caves - Vector3(0, 0.03, 0)  # An arch of red rock.
	m.tube([at + Vector3(-0.075, 0, 0), at + Vector3(-0.060, 0.085, 0), at + Vector3(0.0, 0.125, 0), at + Vector3(0.060, 0.085, 0), at + Vector3(0.075, 0, 0)], [0.036, 0.026, 0.022, 0.025, 0.034], Color("c46a42"), 7, 10)
	at = PLACES.washing_cove - Vector3(0, 0.02, 0)  # Three small houses and the washing.
	for h: Array in [[-0.045, 0.0, 0.050, "f6e6cc", "c2553b"], [0.015, -0.03, 0.062, "a9d0cc", "4b6f86"], [0.055, 0.02, 0.046, "f3cb8a", "c2553b"]]:
		var p := at + Vector3(h[0], 0, h[1])
		Kitchenware.slab(m, p + Vector3(0, h[2] * 0.5, 0), Vector3(0.052, h[2], 0.048), Color(h[3]), 8.0, Vector3.ZERO, 8)
		HomeKit.turned(m, p + Vector3(0, h[2] - 0.004, 0), [[0.0, 0.0], [0.0, 0.043], [0.038, 0.004], [0.040, 0.0]], Color(h[4]), 4)
	m.tube([at + Vector3(-0.045, 0.085, 0.0), at + Vector3(-0.09, 0.055, 0.02), at + Vector3(-0.13, 0.075, 0.03)], [0.004, 0.004, 0.004], HomeKit.ROPE, 3, 4)


## Where the land is not: beside each place, out on the water, for the crab to stand.
static func beside(place: String) -> Vector3:
	return {"long_sand": Vector3(0.16, 0.768, 0.315), "river_mouth": Vector3(0.71, 0.768, 0.13), "grass_shoulder": Vector3(0.62, 0.768, -0.19), "sounding_caves": Vector3(-0.58, 0.768, -0.20), "washing_cove": Vector3(-0.72, 0.768, 0.11)}.get(place, Vector3(0, 0.768, 0.31))


static func _map_table__crab(m: MeshKit) -> void:
	var at: Vector3 = MOVES.map_table.crab
	m.part(6, "hang")
	m.ball(at + Vector3(0, 0.028, 0.012), Vector3(0.044, 0.022, 0.034), HomeKit.CORAL, 9, 6)
	m.surf(12, 6, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := cos(v * PI * 0.5) * (1.0 + 0.10 * sin(v * 14.0))
		return at + Vector3(cos(a) * r * 0.040, 0.032 + 0.062 * v, sin(a) * r * 0.036 - 0.014), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("f6dfb8").lerp(Color("b9694e"), 0.5 + 0.5 * sin(v * 14.0)), true)
	for s: float in [-1.0, 1.0]:
		m.tube([at + Vector3(s * 0.014, 0.036, 0.036), at + Vector3(s * 0.018, 0.066, 0.044)], [0.005, 0.005], HomeKit.CORAL, 4, 1)
		m.ball(at + Vector3(s * 0.018, 0.070, 0.045), 0.0095, HomeKit.IRON, 6, 4)
		m.ball(at + Vector3(s * 0.050, 0.020, 0.036), Vector3(0.020, 0.014, 0.018), HomeKit.CORAL, 7, 4)
		for i in 3:
			m.tube([at + Vector3(s * 0.034, 0.024, 0.012 - i * 0.017), at + Vector3(s * 0.062, 0.022, 0.012 - i * 0.022), at + Vector3(s * 0.070, 0.0, 0.012 - i * 0.026)], [0.006, 0.005, 0.004], HomeKit.CORAL, 4, 2)


# --- The rest -------------------------------------------------------------------------------------------------------------


static func _peg_basket(m: MeshKit) -> void:
	m.part(1, "shape")
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.21], [0.04, 0.255], [0.10, 0.285], [0.17, 0.305], [0.235, 0.32], [0.255, 0.305], [0.20, 0.285], [0.17, 0.0]], func(u: float, v: float, _p: Vector3) -> Color:
		var over := (roundi(u * 18.0) + roundi(v * 8.0)) % 2 == 0
		return HomeKit.ROPE if over else HomeKit.ROPE.darkened(0.22), 18)
	var rim := []
	for i in 19:
		rim.append(Vector3(cos(i * TAU / 18.0) * 0.313, 0.25, sin(i * TAU / 18.0) * 0.313))
	m.tube(rim, rim.map(func(_p: Vector3) -> float: return 0.021), HomeKit.CORAL, 5, 18)
	m.part(2, "rope")
	m.tube([Vector3(-0.31, 0.22, -0.02), Vector3(-0.25, 0.42, -0.03), Vector3(0, 0.50, -0.03), Vector3(0.25, 0.42, -0.03), Vector3(0.31, 0.22, -0.02)], [0.019, 0.019, 0.020, 0.019, 0.019], HomeKit.WOOD, 6, 12)
	m.part(3, "drape")  # Two socks that have never met.
	for sock: Array in [[Vector3(-0.12, 0.20, 0.16), HomeKit.CORAL, HomeKit.CREAM, -0.25], [Vector3(0.13, 0.20, 0.13), HomeKit.SEA, HomeKit.GOLD, 0.35]]:
		var at: Vector3 = sock[0]
		m.xf = Transform3D(Basis(Vector3.UP, sock[3]), at)
		m.tube([Vector3(0, 0.02, 0), Vector3(0, 0.10, 0.08), Vector3(0, 0.055, 0.165), Vector3(0, -0.035, 0.175), Vector3(0, -0.075, 0.215), Vector3(0, -0.075, 0.265)], [0.040, 0.046, 0.046, 0.046, 0.048, 0.034], func(_u: float, v: float, _p: Vector3) -> Color:
			return sock[2] if fposmod(v * 6.5, 1.0) < 0.42 or v > 0.88 else sock[1], 8, 15)
	m.xf = Transform3D.IDENTITY
	m.part(4, "hang")
	for i in 9:  # Wooden pegs, each a head on two legs.
		var a := i * 2.4
		var far := 0.055 * sqrt(float(i))
		m.xf = Transform3D(Basis.from_euler(Vector3(0.9 * sin(i * 2.0), i * 1.7, 0.9 * cos(i * 3.0))), Vector3(cos(a) * far, 0.235 + 0.012 * (i % 3), sin(a) * far - 0.06))
		var wood := m.vary(Color("e6c795"), 0.05)
		m.ball(Vector3(0, 0.062, 0), 0.021, wood, 6, 4)
		for s: float in [-1.0, 1.0]:
			m.tube([Vector3(s * 0.009, 0.045, 0), Vector3(s * 0.015, -0.05, 0)], [0.011, 0.009], wood, 4, 1)
	m.xf = Transform3D.IDENTITY


static func _writing_box(m: MeshKit) -> void:
	m.part(1, "post")
	for x: float in [-0.33, 0.33]:
		for z: float in [-0.20, 0.20]:
			m.tube([Vector3(x * 1.12, 0.0, z * 1.15), Vector3(x * 1.04, 0.22, z * 1.05), Vector3(x, 0.60, z)], [0.030, 0.023, 0.034], HomeKit.DARK_WOOD, 7, 4)
	m.tube([Vector3(-0.35, 0.24, 0.0), Vector3(0.35, 0.24, 0.0)], [0.018, 0.018], HomeKit.DARK_WOOD, 6, 1)
	for x: float in [-0.35, 0.35]:
		m.tube([Vector3(x, 0.24, -0.21), Vector3(x, 0.24, 0.21)], [0.018, 0.018], HomeKit.DARK_WOOD, 6, 1)
	m.part(2, "lay")
	Kitchenware.slab(m, Vector3(0, 0.635, 0), Vector3(0.84, 0.11, 0.60), HomeKit.SEA, 7.0, Vector3.ZERO, 20)
	m.ball(Vector3(0, 0.635, 0.302), Vector3(0.028, 0.024, 0.018), HomeKit.BRASS, 8, 5)
	m.part(3, "lay")
	var slope := Vector3(0.30, 0, 0)
	Kitchenware.slab(m, Vector3(0, 0.745, 0.045), Vector3(0.86, 0.045, 0.52), Kitchenware.grain(m, Color("c0905a")), 7.0, slope, 20)
	Kitchenware.slab(m, Vector3(0, 0.80, -0.245), Vector3(0.86, 0.045, 0.13), Kitchenware.grain(m, Color("a9784a")), 7.0, Vector3.ZERO, 16)
	Kitchenware.slab(m, Vector3(0, 0.735, -0.235), Vector3(0.82, 0.12, 0.10), HomeKit.SEA.darkened(0.06), 7.0, Vector3.ZERO, 14)
	m.part(4, "hang")  # The notebook, open, with writing on it.
	var on := Transform3D(Basis.from_euler(slope), Vector3(-0.05, 0.770, 0.055))
	m.xf = on
	Kitchenware.slab(m, Vector3(0, 0.006, 0), Vector3(0.48, 0.014, 0.33), HomeKit.CORAL, 9.0, Vector3.ZERO, 14)
	for s: float in [-1.0, 1.0]:
		m.surf(6, 2, func(u: float, v: float) -> Vector3:
			return Vector3(s * u * 0.225, 0.016 + 0.024 * sin(minf(1.0, u * 1.7) * PI) * float(u > 0.0) + 0.004 * float(u < 0.99), (v - 0.5) * 0.30), HomeKit.CANVAS, false, false)
		for i in 5:
			var z := -0.105 + i * 0.045
			var end := 0.195 if i != 4 else 0.12
			if s > 0.0 and i > 2:
				continue  # There is still room on this side.
			m.tube([Vector3(s * 0.04 if s > 0.0 else -0.195, 0.041, z), Vector3(s * 0.115, 0.034, z + 0.003), Vector3(end if s > 0.0 else -0.035, 0.026 if s > 0.0 else 0.038, z)], [0.005, 0.005, 0.005], HomeKit.IRON.lightened(0.15), 3, 4)
	m.xf = Transform3D.IDENTITY
	m.part(5, "hang")
	HomeKit.turned(m, Vector3(0.29, 0.82, -0.245), [[0.0, 0.0], [0.0, 0.040], [0.02, 0.048], [0.045, 0.040], [0.055, 0.024], [0.070, 0.028], [0.070, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return HomeKit.IRON if v > 0.9 else HomeKit.PLUM, 12)
	m.surf(4, 8, func(u: float, v: float) -> Vector3:  # A gull's feather to write with.
		var w := 0.030 * sin(PI * pow(v, 0.6)) + 0.003
		return Vector3(0.29 - 0.06 * v * v + cos(u * TAU) * w, 0.855 + 0.13 * v, -0.245 - 0.05 * v + sin(u * TAU) * 0.005), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("fbf7ea").lerp(Color("8f9aa6"), smoothstep(0.7, 1.0, v)), true)
	m.ball(Vector3(-0.30, 0.835, -0.245), Vector3(0.055, 0.018, 0.030), HomeKit.STONE, 9, 5)


## Three boots that are all for the left foot, each a different size, laced or not.
static func _flower_boots(m: MeshKit) -> void:
	var boots := [[0, 0.95, 0.33, HomeKit.GOLD, 0.25, false], [1, 1.10, 0.40, Color("7c4f38"), -0.05, true], [2, 0.80, 0.24, Color("c9465a"), -0.35, false]]
	for b: Array in boots:
		m.part(1 + b[0], "set")
		var top: Vector3 = SLOTS.flower_boots[b[0]]
		var big: float = b[1]
		var tall: float = b[2]
		var color: Color = b[3]
		m.xf = Transform3D(Basis(Vector3.UP, b[4]), Vector3(top.x, 0, top.z))
		var sole := color.darkened(0.45)
		m.surf(14, 6, func(u: float, v: float) -> Vector3:  # The foot, turned in at the toe as a left one is.
			var a := u * TAU
			var c := cos(a)
			var s := sin(a)
			var long := 0.245 if s > 0.0 else 0.082
			var up := sin((v - 0.5) * PI)
			var out := pow(cos((v - 0.5) * PI), 0.45)
			return Vector3(c * (0.090 + 0.014 * maxf(s, 0.0)) * out + 0.028 * maxf(s, 0.0), 0.022 + 0.066 * (1.0 + up) * (1.0 - 0.18 * maxf(s, 0.0)), s * long * out) * Vector3(big, big, big), func(_u: float, v: float, _p: Vector3) -> Color:
				return sole if v < 0.30 else color, true)
		HomeKit.turned(m, Vector3.ZERO, [[0.05 * big, 0.0], [0.05 * big, 0.082 * big], [tall * 0.55, 0.080 * big], [tall * 0.90, 0.094 * big], [tall, 0.100 * big], [tall + 0.012, 0.092 * big], [tall * 0.97, 0.080 * big], [tall * 0.90, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("4f3a30") if v > 0.90 else (color.lightened(0.16) if v > 0.50 and v < 0.75 else color), 14)
		if b[5]:
			for i in 4:
				var y := 0.13 + i * 0.062
				m.tube([Vector3(-0.045, y, 0.082), Vector3(0, y + 0.018, 0.103), Vector3(0.045, y + 0.036, 0.086)], [0.008, 0.008, 0.008], HomeKit.CREAM, 4, 4)
			m.tube([Vector3(0.0, 0.385, 0.110), Vector3(-0.05, 0.40, 0.145), Vector3(-0.055, 0.34, 0.150), Vector3(0.0, 0.375, 0.115), Vector3(0.055, 0.40, 0.140), Vector3(0.06, 0.33, 0.145), Vector3(0.0, 0.37, 0.112)], [0.008, 0.008, 0.008, 0.008, 0.008, 0.008, 0.008], HomeKit.CREAM, 4, 14)
		elif b[0] == 0:
			m.tube([Vector3(0, tall - 0.01, -0.094), Vector3(0, tall + 0.05, -0.115), Vector3(0, tall + 0.045, -0.075), Vector3(0, tall - 0.02, -0.080)], [0.011, 0.011, 0.011, 0.011], color.darkened(0.15), 5, 7)
		else:
			m.ball(Vector3(0.0, 0.115, 0.145) * Vector3(big, big, big), Vector3(0.030, 0.012, 0.030), HomeKit.CREAM, 8, 4)  # A patch.
	m.xf = Transform3D.IDENTITY


# --- What is on them ------------------------------------------------------------------------------------------------------


## Where the crab stands on the map: at a place, or some of the way round the coast to the next.
static func crab_on_map(sim: Sim) -> Array:
	var crab: Dictionary = sim.state.crab
	var from := beside(crab.place)
	if not sim.is_walking() or crab.next_place == null:
		return [from, 0.0]
	var to := beside(crab.next_place)
	var k := roundi(sim.walk_progress(sim.state.last_seen_utc) * 8.0) / 8.0
	var a := lerp_angle(atan2(from.z / 0.33, from.x / 0.73), atan2(to.z / 0.33, to.x / 0.73), k)
	var way := (to - from).normalized()
	return [Vector3(cos(a) * 0.73, 0.768, sin(a) * 0.33) if k > 0.0 and k < 1.0 else (from if k == 0.0 else to), atan2(way.x, way.z)]


static func state(thing: Dictionary, sim: Sim) -> String:
	match thing.id:
		"postbox": return "%s %s" % [Post.has_news(sim, thing), _on_plate(sim)]
		"map_table": return str(crab_on_map(sim))
	return ""


static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	match thing.id:
		"postbox":
			node.get_node("flag").rotation.x = 0.0 if Post.has_news(sim, thing) else 1.62
			var called := _on_plate(sim)
			if called != "":
				look.put_mesh(_plate(called), node)
		"map_table":
			var at := crab_on_map(sim)
			node.get_node("crab").position = at[0]
			node.get_node("crab").rotation.y = at[1]
		"old_case":
			var open: bool = thing.get("look") != null and thing.look.get("open", false)
			node.get_node("lid").rotation.x = LID_OPEN if open else 0.0
			if open:
				for i in Shelf.shows(thing).size():
					Kitchenware.set_down(look, node, FoodModels.keepsake(thing.shows[i]), SLOTS.old_case[i], 0.24)
		"flower_boots":
			var on := Holds.on(thing)
			for i in on.size():
				if on[i] != null:
					look.put_mesh(Kitchenware.upright(on[i].id), node, SLOTS.flower_boots[i] - Vector3(0, 0.08, 0)).rotation.y = i * 2.1
