class_name Hill
extends RefCounted
## What moves and changes on the hill behind Washing Cove: the gate half way up the meadow, the nine letter boxes beside it,
## and the windows of the nine houses at the top. Touches are in play/pastimes/hill.gd.

const PATH := "hill_path"
const TOWN := "hill_town"
const GATE := [Vector2i(3, 5), Vector2i(4, 5)]  ## The gap in the upper field wall.
const BOXES := Vector2i(6, 6)
const FROM := Vector2i(4, 6)  ## Where somebody stands who tries the gate,
const BEFORE_BOXES := Vector2i(6, 7)  ## and who looks into the boxes.
const OPENS := [{"heard": "m_dot_doors"}]  ## Until then there is nobody to say who the letters are for.
const TAKEN := "hill_post"  ## Seen once the letters have been taken, and then the gate stays open.
const LEAF := 1.92  ## Metres from the hinge to the latch.
const OPEN := 1.75  ## How far round it goes, up the hill and out of the way.
const SWING := 1.4
const WINDOW := Vector3(-0.58, 1.10, 1.19)  ## On the front of a hut (CoveModels.hut).
const WARM := Color("ffd98a")
const WOOD := Color("a08a6c")

static var asked := false  ## For tests: as if the story had come that far.


static func is_open(sim: Sim) -> bool:
	return sim.seen(TAKEN)


static func may_take(sim: Sim) -> bool:
	return asked or Deeds.met(sim, OPENS)


## Which of the nine has a lamp in its window on a day: a different one each time.
static func lit(sim: Sim, now: float) -> Array:
	return [] if not is_open(sim) else [posmod(int(floorf(now / 86400.0)) * 4, 9)]


static func hang_gate(s: Shore) -> void:
	var left := s.at(GATE[0] + s._origin) - Vector3(0.5, 0, 0)
	var hinge := Node3D.new()
	hinge.position = left + Vector3(0.04, 0.02, 0)
	s.add_child(hinge)
	var m := MeshKit.new(71)
	m.stuff = "wood"
	for y: float in [0.18, 0.40, 0.62, 0.86]:
		m.stick(Vector3(0.0, y, 0), Vector3(LEAF, y + 0.01, 0), 0.030, m.vary(WOOD, 0.05), 6)
	m.stick(Vector3(0.06, 0.16, 0.03), Vector3(LEAF - 0.08, 0.86, 0.03), 0.026, WOOD.lightened(0.08), 6)
	for x: float in [0.02, LEAF]:
		m.stick(Vector3(x, 0.05, 0), Vector3(x, 1.02 if x > 1.0 else 1.10, 0), 0.042, WOOD.darkened(0.12), 7)
	# A board with a letter painted on it: this gate is for the post.
	m.box(Vector3(LEAF * 0.5, 0.66, 0.065), Vector3(0.70, 0.46, 0.04), Color("f4ead2"), Vector3(0, 0, 0.035))
	m.box(Vector3(LEAF * 0.5, 0.66, 0.088), Vector3(0.42, 0.26, 0.012), Color("33687c"), Vector3(0, 0, 0.035))
	m.stuff = ""
	var middle := Vector3(LEAF * 0.5, 0.645, 0.098)
	for side: float in [-1.0, 1.0]:
		m.stick(middle + Vector3(side * 0.20, 0.13, 0), middle, 0.012, Color("f4ead2"), 4)
	s._look.put(m, hinge)
	s.extras.gate = hinge
	_boxes(s)
	open_gate(s, false)


## Three rows of three on two posts, each in the colours of the house it is for.
static func _boxes(s: Shore) -> void:
	var p := s.at(BOXES + s._origin)
	var m := MeshKit.new(72)
	var post := MeshKit.new(73)
	m.stuff = "wood"
	for x: float in [-0.44, 0.44]:
		m.stick(p + Vector3(x, -0.1, 0), p + Vector3(x, 1.52, 0), 0.045, WOOD.darkened(0.1), 7)
	m.box(p + Vector3(0, 1.58, 0.03), Vector3(1.14, 0.05, 0.42), WOOD.lightened(0.05), Vector3(0.14, 0, 0))
	for i in 9:
		var at := p + Vector3((i % 3 - 1) * 0.31, 1.32 - 0.31 * (i / 3), 0.04)
		var house: Array = preload("res://world/dress/hill_town.gd").HOUSES[i]
		m.box(at, Vector3(0.28, 0.26, 0.26), Color(house[5]))
		m.box(at + Vector3(0, 0.05, 0.132), Vector3(0.20, 0.045, 0.012), Color("2f2a2c"), Vector3.ZERO, 0.0)
		for k in 1 + (i * 5) % 3:
			post.box(at + Vector3(-0.03 + 0.03 * k, 0.055 + 0.012 * k, 0.17), Vector3(0.15, 0.008, 0.11), [Color("fbf3df"), Color("e9d3b4"), Color("dfe9ea")][(i + k) % 3], Vector3(0.35 + 0.1 * k, 0.12 * (k - 1), 0.10 * (i % 3 - 1)), 0.0)
	m.stuff = ""
	s._look.put(m, s)
	s.extras.post = s._look.put(post, s)
	s.block(BOXES + s._origin)
	s.shade(Transform3D(Basis.IDENTITY, p), Vector2(0.8, 0.45), 0.6)


## Slowly while somebody looks on. The letters go with whoever opened it.
static func open_gate(s: Shore, open: bool, seen := false) -> void:
	if not s.extras.has("gate"):
		return
	for t: Vector2i in GATE:
		if open:
			s._blocked.erase(t + s._origin)
		else:
			s._blocked[t + s._origin] = true
	(s.extras.post as Node3D).visible = not open
	var hinge: Node3D = s.extras.gate
	if not seen:
		hinge.rotation.y = OPEN if open else 0.0
		return
	var t := s.create_tween()
	t.tween_property(hinge, "rotation:y", OPEN if open else 0.0, SWING).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A lit pane for each house, there and not shown.
static func hang_lamps(s: Shore, houses: Array) -> void:
	var out := []
	for h: Array in houses:
		var m := MeshKit.new(74)
		m.glow = 1.0
		m.box(WINDOW, Vector3(0.46, 0.46, 0.02), WARM, Vector3.ZERO, 0.0)
		m.glow = 0.0
		var node: MeshInstance3D = s._look.put(m, s)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform = Transform3D(Basis(Vector3.UP, h[2]), s.at(Vector2i(h[0], h[1]) + s._origin))
		node.visible = false
		out.append(node)
	s.extras.lamps = out


static func light(s: Shore, which: Array) -> void:
	var lights := []
	for i in (s.extras.get("lamps", []) as Array).size():
		var node: MeshInstance3D = s.extras.lamps[i]
		node.visible = i in which
		if node.visible:
			var p := node.transform * (WINDOW + Vector3(0, 0.2, 0.5))
			lights.append(Vector4(p.x, p.y, p.z, 0.75))
	s.extras.lights = lights
