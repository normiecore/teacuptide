class_name NipperLife
extends RefCounted
## Nipper as somebody: which way he turns, what he looks at while he talks, and what he gets up to when nothing is asked of
## him. play/nipper.gd decides where he goes and what he says, and look/models/nipper_model.gd how it looks.
## He does one thing at a time with a long quiet in between, and drops it at once when he is wanted.

const QUIET := [24.0, 52.0]  ## Seconds between one habit and the next.
const TURN_AT := 0.42  ## He lets his eyes do it until he would have to turn more than this,
const TURN := 5.0  ## and then steps round this fast.
const FAR := 6  ## He goes no further than this many tiles for fun.
const LEAF_FOR := 0.85  ## Seconds a leaf takes to its next place.
const OFF_HIM := 62.0  ## Points of screen: a finger further away than this is no longer stroking him.
const SPOT := Vector3(0, 0.38, 0)  ## The middle of him, for fingers.
const BRINK := 0.5 + Home.MARGIN - 0.40  ## From the middle of the last tile to where he sits, with only his claws over the edge.

var nipper: Nipper
var game: Node
var body: NipperModel
var habit := ""
var _rng := RandomNumberGenerator.new()  ## His own, so that what he does by himself changes nothing else.
var _left := 0.0  ## Seconds of this habit still to go.
var _next := 20.0  ## Seconds of quiet still to go.
var _last := ""
var _stage := 0
var _face := Vector3.INF  ## In the world: what a habit has him turn to.
var _turning := false
var _meant := Vector3.INF  ## What he is about to talk about.
var _show_for := 0.0
var _mood_for := 0.0
var _own_way := false  ## The path he is on is for a habit, not for the guide.
var _sit := Vector3.INF  ## In his own ground's space: a little off the middle of the tile, at an edge.
var _friend: SmallCrabs.Pal
var _leaf: MeshInstance3D
var _leaf_from := Vector3.ZERO
var _leaf_to := Vector3.ZERO
var _leaf_t := 1.0
var _leaf_tile := Vector2i.ZERO
var _with_them := 0.0  ## Seconds the player has been sitting.
var _gesture_was := ""
# A finger on him.
var _rub_from := Vector2.INF
var _refused := Vector2.INF  ## Where a touch began that turned out to be for the view.
var _rubbed := 0.0
var _rub_way := Vector2.ZERO
var _turns := 0
var _purr := 0.0
var _hat_mesh: Mesh
var _hat_top := Vector3.ZERO
var _hat_joint := 0


func _init(whose: Nipper) -> void:
	nipper = whose
	game = whose.game
	body = whose.body
	_rng.seed = 11
	_next = between(QUIET[0], QUIET[1])
	var m := MeshKit.new(5)
	m.surf(5, 6, func(u: float, v: float) -> Vector3:
		var wide := 0.105 * sin(PI * pow(v, 0.8))
		return Vector3((u - 0.5) * 2.0 * wide, 0.05 * absf(u - 0.5) + 0.05 * sin(v * PI), (v - 0.5) * 0.36),
		func(u: float, v: float, _p: Vector3) -> Color: return Color("e8a03c").lerp(Color("d9603a"), v).darkened(0.18 * float(absf(u - 0.5) < 0.05)), false, false)
	m.stick(Vector3(0, 0.0, -0.17), Vector3(0, 0.02, -0.27), 0.012, Color("a8552f"), 5)
	_leaf = game.look.put(m, game)
	_leaf.name = "leaf"
	_leaf.visible = false


func chance(of: float) -> bool:
	return _rng.randf() < of


func between(least: float, most: float) -> float:
	return _rng.randf_range(least, most)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	body.still = game.less_motion()
	_show_for -= dt
	_mood_for -= dt
	if _mood_for <= 0.0 and habit == "":
		body.mood = ""
	var riding: bool = body.get_parent() == game.person
	body.ground.visible = not riding and not nipper.sits_along() and nipper._hop >= 1.0
	var calm: bool = nipper._calm > 0.0 and nipper._queue.is_empty()
	if habit != "":
		_go_on(dt)
	elif calm and not riding and not body.asleep and not body.is_occupied() and nipper._path.is_empty() and nipper._hop >= 1.0 and nipper._calling <= 0.0:
		_next -= dt
		if _next <= 0.0:
			_begin(_choose())
	_copy(dt)
	if habit == "":
		body.pose = "ride" if riding else "sit" if nipper.sits_along() and nipper._talking <= 0.0 else ""
	if riding:
		body.rotation = Vector3.ZERO
	elif nipper._path.is_empty() or nipper._rest > 0.0:
		_turn(dt)
	_look()
	if riding or not game.view.is_position_behind(body.global_position):
		body.step(dt)


## Sideways, being a crab, with whichever side is nearer.
func go_sideways(way: Vector3, dt: float) -> void:
	var to := atan2(way.x, way.z) + PI * 0.5
	if absf(wrapf(to - body.rotation.y, -PI, PI)) > PI * 0.5:
		to += PI
	body.rotation.y = rotate_toward(body.rotation.y, to, dt * 9.0)
	_turning = false


## He faces whoever is watching while he talks, and otherwise half turns to the player.
func _turn(dt: float) -> void:
	var out: Vector3 = game.view.global_position - body.global_position
	var d := Vector3(out.x, 0, out.z).normalized()
	if nipper.sits_along():
		if nipper._talking <= 0.0:
			d = body.get_parent().global_basis.z
	elif _show_for > 0.0 and _meant != Vector3.INF:  # First what he means, over his shoulder to you.
		var there := _meant - body.global_position
		d = d * 0.75 + Vector3(there.x, 0, there.z).normalized()
	elif body == game.close.node and game.close.has_view():
		pass
	elif _face != Vector3.INF:
		d = _face - body.global_position
	elif nipper._talking <= 0.0 and game.mode != game.Mode.WAKING:
		var by: Vector3 = game.person.global_position - body.global_position
		d += Vector3(by.x, 0, by.z).normalized() * 0.75
	if Vector2(d.x, d.z).length() < 0.2 or body.asleep:
		return
	var off := wrapf(atan2(d.x, d.z) - body.global_rotation.y, -PI, PI)
	if absf(off) > TURN_AT:
		_turning = true
	if _turning:
		body.rotation.y += clampf(off, -TURN * dt, TURN * dt)
		_turning = absf(off) > 0.04


## Where his eyes go. What he talks about first, then you.
func _look() -> void:
	if _show_for > 0.0 and _meant != Vector3.INF:
		body.look_at_point(_meant, 0.2)
	elif nipper._talking > 0.0 or nipper._calling > 0.0 or body == game.close.node and game.close.has_view():
		body.look_at_point(game.view.global_position, 0.2)
	elif habit == "" and game.person._look_for > 0.0 and game.person._gaze.y < -0.16:  # Whatever it is up there, he wants to see it too.
		body.look_at_point(game.person._look_at, 0.4)


# --- For play/nipper.gd -------------------------------------------------------------------------------------------


## The next thing he says is about the idea he has. Remembers where that is.
func show_place() -> void:
	_meant = _place_of(nipper.idea)


## He has begun to say something.
func speak(seconds: float) -> void:
	up()
	body.talking = seconds
	if _meant != Vector3.INF and _show_for <= 0.0:
		_show_for = minf(1.7, seconds * 0.6)
		body.point_at(_meant, _show_for)
	else:
		body.wave(1.2)


## Where in the world an idea is, if that is somewhere to look.
func _place_of(idea: Dictionary) -> Vector3:
	if nipper.keeps_it_to_himself() or nipper.sits_along() and idea.get("at", "") not in ["face", "crab"]:
		return Vector3.INF
	match idea.get("at", ""):
		"thing":
			var node: Node3D = game.home.things.get(int(idea.uid))
			return node.global_position + Vector3(0, 0.3, 0) if node and game.shore == null else Vector3.INF
		"crab", "face":
			return game.crab.eyes_position()
		"beach":
			return game.ashore.beach_middle() if not game.is_coming_in() else Vector3.INF
		"doorstep":
			return game.home.to_global(game.stories.step_at())
		"crust":
			return game.ledge.middle(idea.level)
	if game.shore and nipper._goal_tile() != game.walker.tile:
		return game.shore.global_transform * nipper._middle(nipper._goal_tile()) + Vector3(0, 0.15, 0)
	return Vector3.INF


## Whether he is somewhere for reasons of his own, so that the guide leaves him there until there is something new to say.
func is_away() -> bool:
	return habit != "" or body.asleep


## Whether the path he is on is his own.
func leads() -> bool:
	return _own_way


## Stops whatever he was up to by himself.
func stop() -> void:
	if habit == "nap":
		body.asleep = false
	if _own_way and nipper._path.size() > 1:
		nipper._path.resize(1)
	_own_way = false
	habit = ""
	_face = Vector3.INF
	_sit = Vector3.INF
	_friend = null
	_leaf.visible = false
	_leaf.scale = Vector3.ONE  # It may have been on its way out.
	body.pose = ""
	_next = between(QUIET[0], QUIET[1])


## Wanted: awake and on his feet.
func up() -> void:
	if habit != "":
		stop()
	body.asleep = false


func sleep(on: bool) -> void:
	stop()
	body.asleep = on


func _feel(how: String, seconds: float) -> void:
	body.mood = how
	_mood_for = seconds


## You are back, or he has just come up: a claw to his hat.
func glad() -> void:
	up()
	body.tap_hat()
	_feel("pleased", 6.0)


## Something has been built.
func admire() -> void:
	up()
	_feel("proud", 5.0)


func startle(from: Vector3) -> void:
	up()
	body.startle()
	body.look_at_point(from, 2.6)
	_feel("unsure", 6.0)


## The top of whatever the player has on their head, in the player's own space, for riding there.
func on_hat() -> Vector3:
	var rig: Rig = game.person.rig
	if rig.mesh != _hat_mesh:
		_hat_mesh = rig.mesh
		_hat_top = Vector3(0, 0, 0)
		for joint: int in [PersonModel.HAT, PersonModel.HEAD, PersonModel.TOP]:
			var points: PackedVector3Array = rig.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for i in rig.triangles([joint]):
				if points[i].y > _hat_top.y:
					_hat_top = points[i]
					_hat_joint = joint
		_hat_top.x = 0.0
	return rig.of(_hat_joint) * _hat_top - Vector3(0, 0.055, 0)


# --- What he gets up to -------------------------------------------------------------------------------------------


## Something he did not do last time, and that can be done here.
func _choose() -> String:
	var all := ["polish", "peer"]
	if game.light_now() in ["day", "night"] and game.travel.untouched > 15.0:
		all.append("nap")
	if game.mode == game.Mode.HOME and game.shore == null and not nipper.sits_along() and nipper._since > 20.0:
		all.append_array(["sea", "sea"])
		if not body.still:
			all.append("leaf")
		if _playmate() != null:
			all.append_array(["play", "play"])
	all = all.filter(func(what: String) -> bool: return what != _last)
	return all[_rng.randi() % all.size()]


## Starts one now. True if it can be done.
func _begin(what: String) -> bool:
	stop()
	_stage = 0
	var can := true
	match what:
		"polish": _left = between(7.0, 12.0)
		"peer":
			_left = between(4.0, 7.0)
			can = _something_near()
		"nap": _left = between(35.0, 65.0)
		"sea":
			_left = between(18.0, 32.0)
			can = _to_the_edge()
		"leaf":
			_left = 14.0
			can = _next_leaf(nipper._tile, true)
		"play":
			_left = 6.5
			_friend = _playmate()
			can = _friend != null and _across_from(_friend.tile)
		"with_you":
			_left = INF
			can = _go_to(nipper._beside(game.walker.tile, 2))
	if not can:
		stop()
		_next = 6.0
		return false
	habit = what
	_last = what
	return true


func _go_on(dt: float) -> void:
	if nipper._wanted and habit not in ["nap", "with_you"]:
		stop()
		return
	var there := nipper._path.is_empty() and nipper._hop >= 1.0
	if there:
		if not nipper._open(nipper._tile):  # Something was put down where he is.
			stop()
			return
		_own_way = false
		_left -= dt
	if _left <= 0.0:
		_end()
		return
	match habit:
		"polish": body.pose = "polish"
		"peer":
			body.pose = "peer"
			body.mood = "curious"
			body.look_at_point(_face, 0.3)
		"nap": body.asleep = true
		"sea": _watch_sea(dt, there)
		"leaf": _chase(dt, there)
		"play": _play(there)
		"with_you":
			if game.person.action not in ["sit", "floor"] or nipper._tile.distance_squared_to(game.walker.tile) > 9:
				_end()
			elif there:
				body.pose = "sit"
				_face = body.global_position + game.person.global_basis.z * 5.0


func _end() -> void:
	var what := habit
	stop()
	match what:
		"nap": _feel("sleepy", 3.0)
		"sea", "play", "with_you": _feel("pleased", 4.0)
		"leaf": _feel("curious", 2.5)


func _go_to(tile: Vector2i) -> bool:
	if tile == nipper._tile:
		return true
	if not nipper._open(tile):
		return false
	nipper._path = game.walker.find_path(nipper._tile, {tile: true}, nipper._busy_tiles())
	_own_way = nipper._path.size() > 0
	return _own_way and nipper._path.size() <= FAR + 3


## Goes to the nearest free tile a little way from this one, with room for four claws between them. Not over a ledge.
func _across_from(tile: Vector2i) -> bool:
	var best := nipper._tile
	var near := INF
	for x in range(-2, 3):
		for y in range(-2, 3):
			var t := tile + Vector2i(x, y)
			var gap := t.distance_squared_to(nipper._tile)
			if x * x + y * y in [2, 4] and gap < near and (nipper._open(t) or gap == 0) and not game.crabs.tiles().has(t) \
					and absf(nipper._middle(t).y - nipper._middle(tile).y) < 0.1:
				near = gap
				best = t
	return near < INF and _go_to(best)


## Something of yours to look at closely.
func _something_near() -> bool:
	var best: Node3D
	var least := INF
	if game.shore == null:
		for uid: int in game.home.things:
			var node: Node3D = game.home.things[uid]
			var gap := node.global_position.distance_to(body.global_position) + between(0.0, 3.0)
			if gap < least and node.visible:
				least = gap
				best = node
	_face = best.global_position + Vector3(0, 0.4, 0) if best else body.global_transform * Vector3(between(-3.0, 3.0), 0.2, 3.0)
	return true


## A place at the edge of the garden with nothing in front of it but sea. Never a corner, where the ground is rounded off.
func _to_the_edge() -> bool:
	var least := INF
	var best := Vector2i.ZERO
	var out := Vector2i.ZERO
	for x in range(-FAR, FAR + 1):
		for y in range(-FAR, FAR + 1):
			var t := nipper._tile + Vector2i(x, y)
			if not nipper._open(t) or nipper._busy_tiles().has(t):
				continue
			for way: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
				var beside := Vector2i(way.y, way.x)
				if _ground(t + way) or not _ground(t + beside) or not _ground(t - beside):
					continue
				if (nipper._middle(t) + Vector3(way.x, 0, way.y) * BRINK).distance_to(Home.LADDER) < 1.2:
					continue
				var cost := Vector2(x, y).length() + between(0.0, 2.0) + (0.0 if way.y else 2.0)
				if cost < least:
					least = cost
					best = t
					out = way
	if least == INF or not _go_to(best):
		return false
	_sit = nipper._middle(best) + Vector3(out.x, 0, out.y) * BRINK
	_face = game.home.to_global(_sit + Vector3(out.x, 0, out.y) * 20.0)
	return true


func _ground(tile: Vector2i) -> bool:
	return game.sim.terrace_of(tile) != ""


func _watch_sea(dt: float, there: bool) -> void:
	if not there:
		return
	if body.position.distance_to(_sit) > 0.01:
		body.position = body.position.move_toward(_sit, dt * 0.7)
		return
	body.pose = "sit"
	body.mood = "pleased" if fmod(_left, 14.0) < 5.0 else ""
	if fmod(_left, 9.0) < 5.0:
		body.look_at_point(_face + Vector3(6.0 * sin(_left * 0.4), 1.5, 0), 0.4)


# A leaf comes down, he goes to see, and it is off again just before he has it.


func _next_leaf(from: Vector2i, first := false) -> bool:
	var ways := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	var start := _rng.randi() % ways.size()
	for i in ways.size():
		var t: Vector2i = from + ways[(start + i) % ways.size()]
		if nipper._open(t) and not nipper._busy_tiles().has(t) and absf(nipper._middle(t).y - nipper._middle(from).y) < 0.1:
			_leaf_from = game.home.to_global(nipper._middle(t) + Vector3(-1.2, 2.2, -1.0)) if first else _leaf.global_position
			_leaf_to = game.home.to_global(nipper._middle(t) + Vector3(0, 0.03, 0))
			_leaf_tile = t
			_leaf_t = 0.0
			_leaf.visible = true
			return true
	return false


func _chase(dt: float, there: bool) -> void:
	_leaf_t = minf(1.0, _leaf_t + dt / (LEAF_FOR if _stage > 0 else LEAF_FOR * 2.0))
	var k := smoothstep(0.0, 1.0, _leaf_t)
	var up_ := sin(_leaf_t * PI)
	_leaf.global_position = _leaf_from.lerp(_leaf_to, k) + Vector3(0.12 * sin(_leaf_t * 9.0) * up_, 0.42 * up_, 0)
	_leaf.rotation = Vector3(0.5 * sin(_leaf_t * 11.0) * up_, _stage * 1.9 + _leaf_t * 3.0, 0.6 * cos(_leaf_t * 8.0) * up_)
	_face = _leaf.global_position
	body.mood = "curious"
	body.look_at_point(_face, 0.3)
	if _stage >= 4:  # Up and away.
		_leaf.scale = Vector3.ONE * (1.0 - k)
		if _leaf_t >= 1.0:
			_leaf.scale = Vector3.ONE
			_end()
	elif _leaf_t >= 1.0:
		var gap := Vector2(_leaf_to.x - body.global_position.x, _leaf_to.z - body.global_position.z).length()
		if gap < 0.72:
			body.hop(0.16)
			_stage += 1
			if _stage >= 4 or not _next_leaf(_leaf_tile):
				_stage = 4
				_leaf_from = _leaf.global_position
				_leaf_to = _leaf_from + Vector3(1.6, 2.6, -1.8)
				_leaf_t = 0.0
		elif there and not _go_to(_leaf_tile):
			_end()


## One of the small crabs that is not up to anything and not up on anything.
func _playmate() -> SmallCrabs.Pal:
	var group: SmallCrabs = game.crabs.at_home
	if group == null or not is_instance_valid(group):
		return null
	for p in group.pals:
		if p.node.visible and p.path.is_empty() and p.hop.is_empty() and p.perch.is_empty() and not p.held and not p.stay and p.tile.distance_squared_to(nipper._tile) < FAR * FAR:
			return p
	return null


## They take turns: he hops, it hops, and at the end they both do.
func _play(there: bool) -> void:
	if not is_instance_valid(_friend.node) or _friend.held or not _friend.path.is_empty():
		_end()
		return
	_friend.wait = maxf(_friend.wait, 2.0)
	if not there:
		return
	_face = _friend.node.global_position
	body.look_at_point(_friend.middle(), 0.3)
	game.crabs.at_home.face(_friend, body.position)
	body.mood = "pleased"
	var beat := int((6.5 - _left) / 0.8)
	if beat <= _stage or beat < 1:
		return
	_stage = beat
	if beat >= 7:
		body.pose = "cheer"
	if beat % 2 == 1 or beat == 6:
		body.hop(0.15)
	if beat % 2 == 0 and beat < 7:
		_friend.joy = 0.37
		_friend.squash = 1.0


## Sits when you sit, and waves when you wave.
func _copy(dt: float) -> void:
	var person: PersonModel = game.person
	if person.gesture != _gesture_was:
		_gesture_was = person.gesture
		if _gesture_was != "" and nipper._path.is_empty() and not body.asleep and not body.is_occupied():
			body.look_at_point(person.global_position + Vector3(0, 1.0, 0), 1.5)
			match _gesture_was:
				"wave": body.wave(2.0)
				"bow": body.tap_hat()
				"twirl", "dance", "cheer", "clap": body.hop(0.18)
				"laugh": body.tickle(1.0)
	_with_them = _with_them + dt if person.action in PersonModel.SITS and not nipper.sits_along() and game.shore == null and game.mode == game.Mode.HOME else 0.0
	if _with_them > 3.0 and habit != "with_you" and not body.asleep and nipper._path.is_empty() and nipper._talking <= 0.0 and nipper._hop >= 1.0:
		_with_them = 0.0
		_begin("with_you")


# --- A finger on him ----------------------------------------------------------------------------------------------


## A finger that came down at `from` has moved. True while that is a stroke for him, and not a turn of the view: a finger
## that began on him and stays on him. Along his side, or quickly to and fro, it tickles.
func rub(from: Vector2, at: Vector2, by: Vector2) -> bool:
	if from == _refused or game.mode not in [game.Mode.HOME, game.Mode.SHORE]:
		return false
	var middle: Vector2 = game.view.unproject_position(body.global_transform * SPOT)
	if from != _rub_from:
		if not nipper.touched_by(from, game.hands.thing_at(from) if game.shore == null else {}):
			_refused = from
			return false
		_rub_from = from
		_rubbed = 0.0
		_turns = 0
		_rub_way = by
	if at.distance_to(middle) > OFF_HIM:
		_refused = from
		return false
	_rubbed += by.length()
	if by.dot(_rub_way) < 0.0:
		_turns += 1
		_rub_way = by
	elif by.length() > 1.0:
		_rub_way = by
	if _rubbed < 20.0:
		return true
	up()
	var half: float = middle.distance_to(game.view.unproject_position(body.global_transform * SPOT + game.view.global_basis.x * 0.30))
	if absf(at.x - middle.x) > half or _turns > 5:
		if not body.is_giggling():
			game.sound.effect("chirp", 1.45, 0.6)
			game.buzz(0.15)
		body.tickle(0.9)
	else:
		body.stroke(by.length() * 0.010)
		if nipper._time > _purr:
			_purr = nipper._time + 1.6
			game.sound.effect("chirp", 0.72, 0.4)
	return true
