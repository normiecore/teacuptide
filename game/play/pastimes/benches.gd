extends Pastime
## Benches with a view. Somebody sits down, the view draws back slowly until all of it is in the picture, and there is nothing
## to do. Two fit, side by side, at home and at a friend's, with a hand free for a drink. Another one is a line in
## data/lookouts.json: look at it from the seat first, by day and at dusk.

const APART := 0.45
const SITS_IN := 0.5  ## Seconds,
const SETTLES := 14.0  ## and how long the view takes to draw back.
const NEARER := 0.68  ## Where it begins, as a part of the way.
const ROUND := 1.1  ## How far they can look to each side,
const UP_DOWN := 0.22  ## and up or down.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lookouts.json"))

var all := {}  ## The id of each bench to what stands there.
var here := {}  ## The one they sit on.
var lane := 0
var _sat := 0.0
var _from := Transform3D.IDENTITY
var _eye := Vector3.ZERO
var _aim := Vector3.ZERO
var _cut := true
var _look := Vector2.ZERO
var _looks_to := Vector2.ZERO


func _init(main: Node) -> void:
	super(main)
	talks = true


func build() -> void:
	for one: Dictionary in data.benches:
		var beach: Shore = game.ashore.shores.get(one.place)
		if beach == null:
			continue
		var node: MeshInstance3D = game.look.put_mesh(ObjectModels.whole("bench"), beach, spot(one, beach))
		node.rotation.y = one.yaw
		node.name = "bench_" + str(one.id)
		all[one.id] = node
		if one.get("deck", false):
			_lay_deck(beach, node.position)
		else:
			for part: Shore in beach.drawn():  # Each knows only its own ground.
				part.block(beach.tile_under(node.position.x, node.position.z))


static func spot(one: Dictionary, beach: Shore) -> Vector3:
	return Vector3(one.at[0], one.high if one.has("high") else beach.floor_at(one.at[0], one.at[1]), one.at[1])


## A few boards beside the jetty, on two posts, so that whoever sits there is in nobody's way.
func _lay_deck(beach: Shore, at: Vector3) -> void:
	var m := MeshKit.new(77)
	m.stuff = "wood"
	for i in 6:
		m.box(at + Vector3(-0.02 * (i % 2), -0.05, -0.85 + 0.34 * i), Vector3(1.86, 0.09, 0.31), [Color("a98a66"), Color("b59670"), Color("9c7d5a")][i % 3])
	for z: float in [-0.7, 0.7]:
		m.stick(at + Vector3(-0.8, -1.9, z), at + Vector3(-0.8, -0.06, z), 0.075, Color("7f624c"))
	game.look.put(m, beach, Vector3.ZERO, false).material_override = game.look.paint


static func seat(one: Dictionary, beach: Shore, which: int) -> Transform3D:
	var turned := Basis(Vector3.UP, one.yaw)
	var on: Array = ObjectModels.seat("bench")
	return Transform3D(turned, spot(one, beach) + turned * (on[0] + Vector3(APART if which == 0 else -APART, 0.035, 0)))


## Which halves of it friends have.
func _taken(one: Dictionary) -> Array:
	var out := []
	for g: Company.Guest in game.together.company.people.values():
		if not g.down and g.stance.get("a", "") == "sit" and g.stance.at is Vector3:
			for i in 2:
				if (g.stance.at as Vector3).distance_to(seat(one, game.shore, i).origin) < 0.4:
					out.append(i)
	return out


func sits() -> bool:
	return on and _sat >= SITS_IN


# --- Coming to it ---------------------------------------------------------------------------------------------------------


func _nearest(at: Vector2) -> Dictionary:
	var best := {}
	var gap := INF
	for one: Dictionary in data.benches:
		if not all.has(one.id) or game.shore == null or game.shore != game.ashore.shores.get(one.place) or not game.shore.can_walk(tile_by(one)):
			continue
		for x: float in [-0.5, 0.0, 0.5]:
			var p: Vector3 = (all[one.id] as Node3D).global_transform * Vector3(x, 0.3, 0)
			if not game.view.is_position_behind(p) and game.screen_gap(p, at) < gap:
				gap = game.screen_gap(p, at)
				best = {"one": one, "gap": gap}
	return best


static func tile_by(one: Dictionary) -> Vector2i:
	return Vector2i(one.stand[0], one.stand[1])


func gap_ashore(at: Vector2) -> float:
	return _nearest(at).get("gap", INF)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var found := _nearest(at)
	if found.get("gap", INF) > game.REACH:
		return false
	sit_on(found.one)
	return true


func sit_on(one: Dictionary) -> void:
	game.sound.play("step")
	var to := tile_by(one)
	if not game.together.others().is_empty():
		to = game.together.company.free_near(to)
	game.walker.go([to] as Array[Vector2i], false, func() -> void:
		if not may_begin(game.shore) or game.walker.tile != to:
			return
		if _taken(one).size() > 1:
			game.hud.say(game.words.what_next.benches.full, 3.0)
			return
		here = one
		start())


func began() -> void:
	lane = 1 if 0 in _taken(here) else 0
	_sat = 0.0
	_from = game.person.transform
	_look = Vector2.ZERO
	_looks_to = Vector2.ZERO
	_cut = true
	if game.view.still:
		_sat = SETTLES
		game.view.blink()


func ended() -> void:
	game.person.action = ""
	game.person.visible = true
	if game.shore:
		var foot := tile_by(here)
		game.walker.enter(foot if game.together.others().is_empty() else game.together.company.free_near(foot), game.shore.at, game.shore.can_walk)


func way_out() -> String:
	return game.words.what_next.benches.out


func step(dt: float) -> void:
	if not on:
		return
	if game.shore == null:
		leave()
		return
	_sat += dt
	var to := seat(here, game.shore, lane)
	var k := smoothstep(0.0, 1.0, _sat / SITS_IN)
	var person: PersonModel = game.person
	person.position = _from.origin.lerp(to.origin, k) + Vector3(0, 0.12 * sin(k * PI), 0)
	person.rotation = Vector3(0, lerp_angle(_from.basis.get_euler().y, here.yaw, k), 0)
	if k >= 1.0 and person.action != "sit":
		person.action = "sit"
		sound("creak", 0.35, 0.9)


# --- The view -------------------------------------------------------------------------------------------------------------


func aims(dt: float) -> bool:
	if here.is_empty() or game.shore == null:
		return false
	_look = _look.lerp(_looks_to, 1.0 - exp(-dt * 5.0))
	var from: Dictionary = here.eye
	var k := lerpf(NEARER, 1.0, smoothstep(0.0, 1.0, (_sat - SITS_IN) / (SETTLES - SITS_IN)))
	var way := Basis(Vector3.UP, here.yaw + from.round + _look.x)
	var middle := spot(here, game.shore)
	var eye: Vector3 = game.shore.global_transform * (middle + way * Vector3(0, from.up * k, -from.back * k))
	var aim: Vector3 = eye + game.shore.global_basis * way * Vector3(0, -tan(from.down - _look.y), 1.0) * 10.0
	if _cut:  # It goes there from wherever it is, and doesn't hurry.
		_cut = false
		_eye = eye if game.view.still else game.view.global_position
		_aim = aim if game.view.still else _eye - game.view.global_basis.z * 10.0
	_eye = _eye.lerp(eye, 1.0 - exp(-dt * 1.6))
	_aim = _aim.lerp(aim, 1.0 - exp(-dt * (1.6 if _looks_to == Vector2.ZERO else 5.0)))
	game.view.put(dt, _eye, _aim, from.fov)
	return true


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_looks_to.x = clampf(_looks_to.x + event.relative.x * 0.004, -ROUND, ROUND)
		_looks_to.y = clampf(_looks_to.y + event.relative.y * 0.003, -UP_DOWN, UP_DOWN)
