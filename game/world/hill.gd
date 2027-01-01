class_name Hill
extends RefCounted
## What moves and changes on the hill behind Washing Cove: the gate half way up the meadow, the nine letter boxes beside it,
## and the windows of the nine houses at the top. Touches are in play/pastimes/hill.gd.

const PATH := "hill_path"
const TOWN := "hill_town"
const GATE := [Vector2i(3, 5), Vector2i(4, 5)]  ## The gap in the upper field wall,
const SIDE_GATE := [Vector2i(12, 5), Vector2i(13, 5)]  ## and the one at its other end, so that nobody has to go all the way round.
const BOXES := Vector2i(6, 6)
const FROM := {"gate": Vector2i(4, 6), "side_gate": Vector2i(12, 6)}  ## Where somebody stands who tries a gate,
const BEFORE_BOXES := Vector2i(6, 7)  ## and who looks into the boxes.
const OPENS := [{"heard": "m_dot_doors"}]  ## Until then there is nobody to say who the letters are for.
const TAKEN := "hill_post"  ## Seen once the letters have been taken, and then the gate stays open.
const LEAF := 1.92  ## Metres from the hinge to the latch.
const OPEN := 1.75  ## How far round it goes, up the hill and out of the way.
const SIDE_OPEN := 1.57  ## Straight back, since people walk on both sides of that one.
const SWING := 1.4
const WINDOW := Vector3(-0.58, 1.10, 1.19)  ## On the front of a hut (CoveModels.hut).
const WARM := Color("ffd98a")
const WOOD := Color("a08a6c")

const DOOR := Vector3(0.45, 0.62, 1.17)
const POSTED := "hill_door_%d"  ## Seen once there is a letter through that door.
## Where somebody stands who comes to a door, and who stands beside it, on the grid of the town. In the order of HOUSES.
const STEPS := [Vector2i(3, 15), Vector2i(13, 15), Vector2i(3, 9), Vector2i(5, 9), Vector2i(12, 9), Vector2i(3, 5), Vector2i(7, 4), Vector2i(11, 4), Vector2i(14, 5)]
const BESIDE := [Vector2i(4, 15), Vector2i(14, 15), Vector2i(4, 9), Vector2i(6, 9), Vector2i(13, 10), Vector2i(4, 4), Vector2i(8, 5), Vector2i(12, 4), Vector2i(13, 5)]
const HOME := {"roofer": [0, Vector2i(2, 15)], "pianist": [2, Vector2i(2, 9)]}  ## Whose house is whose, of those who have come back, and where they stand.
const KEEPS := "keyholder"
const STAYS := "m_edie_tenth"  ## From then on she has a house to go home to.
const HERS := 2
const VISITOR := [Vector2i(9, 13 + 16), 0.4]  ## Whoever comes up from below for a tree, in the orchard, on the grid of the town.

static var asked := false  ## For tests: as if the story had come that far.


static func is_open(sim: Sim) -> bool:
	return sim.seen(TAKEN)


static func may_take(sim: Sim) -> bool:
	return asked or Deeds.met(sim, OPENS) or Story.on and Story.has_begun(sim, 5)


## Which of the nine have a lamp in the window: those somebody has come home to, and one more, another each night.
static func lit(sim: Sim, now: float) -> Array:
	if not is_open(sim):
		return []
	var out := back(sim)
	var one := slept(sim, now)
	return out if one in out else out + [one]


## The houses that have their people in them again.
static func back(sim: Sim) -> Array:
	return Folk.guests_at(sim, TOWN).filter(func(who: String) -> bool: return HOME.has(who)).map(func(who: String) -> int: return HOME[who][0])


## A number for each night that goes on until the afternoon after it, where the player lives.
static func _night(now: float) -> int:
	return floori((now + GameClock.zone() - 14.0 * 3600.0) / 86400.0)


## Which house whoever keeps the keys slept in.
static func slept(sim: Sim, now: float) -> int:
	if Favours.is_told(sim, STAYS):
		return HERS
	var one := donkey_at(now)
	while one in back(sim):
		one = (one + 1) % 9
	return one


## At which door the donkey has his breakfast. He goes round all nine, whoever is in.
static func donkey_at(now: float) -> int:
	return posmod(_night(now) * 4, 9)


static func is_posted(sim: Sim, house: int) -> bool:
	return sim.seen(POSTED % house)


## Where somebody stands in the town today, as [tile on the grid of the landing, turn].
static func stand(sim: Sim, who: String, now: float) -> Array:
	var other := HillStory.stand(sim, who, now)
	if not other.is_empty():
		return other
	var from: Vector2i = Shore.ORIGIN[TOWN]
	if HOME.has(who):
		return [HOME[who][1] + from, _houses()[HOME[who][0]][2] + 0.15]
	if who == KEEPS:
		var one := slept(sim, now)
		return [BESIDE[one] + from, _houses()[one][2] - 0.35]
	return [VISITOR[0] + from, VISITOR[1]]


## Where the donkey stands, for core/scenes.gd: in tiles, side on to the step so that his nose is over it.
static func donkey(sim: Sim) -> Dictionary:
	var other := HillStory.donkey(sim)
	if not other.is_empty():
		return other
	var h: Array = _houses()[donkey_at(float(sim.state.last_seen_utc))]
	var p := Basis(Vector3.UP, h[2]) * Vector3(-0.62, 0, 1.78)
	return {"at": [h[0] + p.x, h[1] + p.z], "yaw": h[2] + PI * 0.5}


static func _houses() -> Array:
	return preload("res://world/dress/hill_town.gd").HOUSES


static func hang_gate(s: Shore) -> void:
	s.extras.gate = _leaf(s, GATE[0], true)
	s.extras.side_gate = _leaf(s, SIDE_GATE[0], false)
	_boxes(s)
	open_gate(s, false)


## One gate, shut, on its hinge.
static func _leaf(s: Shore, at: Vector2i, for_the_post: bool) -> Node3D:
	var left := s.at(at + s._origin) - Vector3(0.5, 0, 0)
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
	m.stuff = ""
	if not for_the_post:
		s._look.put(m, hinge)
		return hinge
	# A board with a letter painted on it: this gate is for the post.
	m.stuff = "wood"
	m.box(Vector3(LEAF * 0.5, 0.66, 0.065), Vector3(0.70, 0.46, 0.04), Color("f4ead2"), Vector3(0, 0, 0.035))
	m.box(Vector3(LEAF * 0.5, 0.66, 0.088), Vector3(0.42, 0.26, 0.012), Color("33687c"), Vector3(0, 0, 0.035))
	m.stuff = ""
	var middle := Vector3(LEAF * 0.5, 0.645, 0.098)
	for side: float in [-1.0, 1.0]:
		m.stick(middle + Vector3(side * 0.20, 0.13, 0), middle, 0.012, Color("f4ead2"), 4)
	s._look.put(m, hinge)
	return hinge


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
		var house: Array = _houses()[i]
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
	for t: Vector2i in GATE + SIDE_GATE:
		if open:
			s._blocked.erase(t + s._origin)
		else:
			s._blocked[t + s._origin] = true
	(s.extras.post as Node3D).visible = not open
	for one: Array in [[s.extras.gate, OPEN], [s.extras.side_gate, SIDE_OPEN]]:
		var hinge: Node3D = one[0]
		var to: float = one[1] if open else 0.0
		if not seen:
			hinge.rotation.y = to
			continue
		var t := s.create_tween()
		t.tween_property(hinge, "rotation:y", to, SWING).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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


## An open door for each house, there and not shown: the light inside, and the door itself folded back.
static func hang_doors(s: Shore, houses: Array) -> void:
	var out := []
	for h: Array in houses:
		var m := MeshKit.new(75)
		m.glow = 0.55
		m.box(DOOR + Vector3(0, 0, 0.040), Vector3(0.50, 1.06, 0.02), WARM.lerp(Color("7a4a30"), 0.55), Vector3.ZERO, 0.0)
		m.glow = 0.0
		m.stuff = "wood"
		var trim := Color(h[5])
		m.xf = Transform3D(Basis(Vector3.UP, -1.95), DOOR + Vector3(0.27, 0, 0.05))
		m.box(Vector3(-0.26, 0, 0), Vector3(0.50, 1.06, 0.05), trim.lightened(0.10))
		m.ball(Vector3(-0.46, -0.02, -0.04), 0.030, Color("cf962f"), 5, 3)
		m.xf = Transform3D.IDENTITY
		m.stuff = ""
		var node: MeshInstance3D = s._look.put(m, s)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform = Transform3D(Basis(Vector3.UP, h[2]), s.at(Vector2i(h[0], h[1]) + s._origin))
		node.visible = false
		out.append(node)
	s.extras.doors = out


static func open_doors(s: Shore, which: Array) -> void:
	for i in (s.extras.get("doors", []) as Array).size():
		(s.extras.doors[i] as Node3D).visible = i in which


## A door's middle, in the space of its place.
static func door(s: Shore, house: int) -> Vector3:
	var h: Array = _houses()[house]
	return s.at(Vector2i(h[0], h[1]) + s._origin) + Basis(Vector3.UP, h[2]) * DOOR


static func light(s: Shore, which: Array) -> void:
	var lights := []
	for i in (s.extras.get("lamps", []) as Array).size():
		var node: MeshInstance3D = s.extras.lamps[i]
		node.visible = i in which
		if node.visible:
			var p := node.transform * (WINDOW + Vector3(0, 0.2, 0.5))
			lights.append(Vector4(p.x, p.y, p.z, 0.75))
	s.extras.lights = lights
