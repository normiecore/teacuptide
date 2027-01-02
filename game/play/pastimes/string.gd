extends Pastime
## A string is tied to a stone on Grass Shoulder, and goes straight up into a cloud. Wind it in and you go up with it,
## over the bay and through the cloud, to see what is on the other end. Stay as long as you like. Letting go sends it
## all back up. What it can be is in string_ends.gd. Only which ones were seen lately is kept.

const PLACE := "grass_shoulder"
const STONE := Vector2i(4, 10)
const STAND := Vector2i(5, 10)
const AWAY := PI + 0.42  ## From behind them, out over the bay.
const HIGH := 46.0  ## From the stone to the top of the clouds.
const UNDER := 38.0  ## And to where the string goes into them.
const PULL := 820.0  ## Points a thumb slides for the whole way up.
const TAP := 0.17  ## How much of it one touch winds in.
const FASTEST := 0.15  ## Of the whole way, each second.
const INTO := 0.80  ## Where the cloud begins to close round the view,
const BY_ITSELF := 0.86  ## and from where on it goes up by itself.
const ROUND := 0.0035  ## How far the view turns for each point a thumb slides, above.
const NIPPER := "There's a string tied to a stone on Grass Shoulder. I followed it up with my eye and got to a cloud. Didn't like to pull it."
const FIRST := "It goes all the way up. Pull, and see."
const TUGGED := "Something up there pulled back."

enum { BELOW, INSIDE, ABOVE }

var stage := BELOW
var goal := 0.0
var up := 0.0
var shut := 0.0  ## How much of the picture is cloud.
var tied := ""  ## What is on the other end, once it has been seen.
var end: StringEnds.End
var white := ShaderMaterial.new()  ## What all of these clouds are made of.
var _shore: Shore
var _line: Node3D
var _bows: Node3D
var _cloud: Node3D
var _over: Node3D  ## Everything above the clouds. 0 is the top of them, over the stone.
var _floor: Node3D
var _slack: Node3D
var _door: MeshInstance3D
var _speed := 0.0
var _wound := 0.0  ## Metres of it that have come down.
var _t := 0.0
var _clock := 0.0
var _down := false
var _slid := 0.0
var _pressed := 0.0  ## When the thumb came down.
var _tug := 0.0
var _tugged := false
var _open := false  ## Whether the view has gone over to what is above.
var _hum := 0.0
var _gone := -1.0  ## Seconds until what is above is put away, once it has been let go.


func build() -> void:
	_shore = game.ashore.shores.get(PLACE)
	if _shore == null:
		return
	white.shader = load("res://look/shaders/cloud_pile.gdshader")
	var at := _shore.at(STONE)
	_put("anchor", _shore, at).rotation.y = 0.5
	Contact.under(_shore.get_child(_shore.get_child_count() - 1), Vector2(0.55, 0.50), 0.8)
	_line = _put("string", _shore, at + Vector3(0, 0.6, 0), false)
	_line.scale.y = UNDER
	_bows = _put("bows", _shore, at, false)
	_cloud = _put("cloud", _shore, at + Vector3(0, UNDER, 0), false)
	_cloud.material_override = white
	_shore.set_far(true)


func _put(id: String, to: Node3D, at: Vector3, shadow := true) -> MeshInstance3D:
	return game.look.put_mesh(SkyStringModels.piece(id), to, at, shadow)


func begin() -> void:
	_put_away()


func idea() -> Dictionary:
	if _shore == null or game.sim.state.crab.place != PLACE or game.sim.is_walking() or (kept().get("seen", []) as Array).size() > 2:
		return {}
	return {"say": NIPPER, "at": _shore.to_global(_foot() + Vector3(0, 2, 0))}


## Where the string comes out of the ring, in the space of the shore.
func _foot() -> Vector3:
	return _shore.at(STONE) + Vector3(0, 0.6, 0)


func to_see() -> Vector3:
	return _shore.to_global(_foot() + Vector3(0, 1.4, 0)) if _shore != null and game.shore == _shore and game.sim.walked_in == "" else Vector3.INF


func gap_ashore(at: Vector2) -> float:
	return gap_to(at) * game.REACH if _shore != null and game.shore == _shore and game.sim.walked_in == "" else INF


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH:
		return false
	walk_and_start(STAND, _shore)
	return true


## How far a touch is from the stone or from as much of the string as can be reached. 1 is as far as a touch still counts.
func gap_to(at: Vector2) -> float:
	var best := INF
	var before := Vector2.INF
	for y: float in [0.0, 1.0, 2.0, 3.5]:
		var p: Vector3 = _shore.to_global(_foot() + Vector3(0, y - 0.4, 0))
		if game.view.is_position_behind(p):
			break
		var here: Vector2 = game.view.unproject_position(p)
		if before != Vector2.INF:
			best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, before, here)) / 16.0)
		else:
			best = at.distance_to(here) / 40.0
		before = here
	return best


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func began() -> void:
	_put_away()
	_make()
	stage = BELOW
	goal = 0.0
	up = 0.0
	_speed = 0.0
	_t = 0.0
	_down = false
	_tug = 0.0
	_tugged = false
	_shore.show_trees(false)
	game.sound.effect("rope", 1.0, 0.5)
	_look()
	if not kept().has("told"):
		kept().told = true
		say(FIRST, 5.0)


func ended() -> void:
	_down = false
	if _shore:
		_shore.show_trees(true)
	game.person.action = ""
	game.view.turn = 0.0
	if stage != BELOW or up > 0.12:  # It is a long way down. There behind a blink.
		game.view.blink()
		_gone = 0.22
		if stage == ABOVE:
			game.sound.effect("reel", 1.0, 0.5)
	else:
		_put_away()


## Everything as it is while nobody holds the string.
func _put_away() -> void:
	_gone = -1.0
	stage = BELOW
	up = 0.0
	goal = 0.0
	shut = 0.0
	tied = ""
	if is_instance_valid(end):
		end.queue_free()
	end = null
	if is_instance_valid(_door):
		_door.visible = false
		_over.visible = false
		_slack.visible = false
	if _shore:
		_cloud.visible = true
		_line.visible = true
		_bows.visible = true
		_line.position = _foot()
		_line.scale.y = UNDER


func _make() -> void:
	if is_instance_valid(_door):
		return
	_over = Node3D.new()
	_over.position = _shore.at(STONE) + Vector3(0, HIGH, 0)
	_over.rotation.y = AWAY  # Whatever looks along +z in there looks at the player.
	_shore.add_child(_over)
	_floor = _put("floor", _over, Vector3.ZERO, false)
	_floor.material_override = white
	_slack = _put("string", _over, Vector3.ZERO, false)
	_door = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	_door.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/cloud_door.gdshader")
	paint.render_priority = 120
	_door.material_override = paint
	_door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_door.extra_cull_margin = 16000.0
	game.add_child(_door)


## The thing itself, chosen only when the cloud has closed.
func _find_end() -> void:
	var seen: Array = kept().get_or_add("seen", [])
	tied = StringEnds.choose(game.light_now(), seen)
	seen.append(tied)
	while seen.size() > 40:
		seen.pop_front()
	game.sim.dirty = true
	show_end(tied)


func show_end(id: String) -> void:
	tied = id
	if is_instance_valid(end):
		end.queue_free()
	end = StringEnds.make(id, self)
	_over.add_child(end)
	end.live(0.0)


# --- For what is up there ---------------------------------------------------------------------------------------------


## A point so far away in the picture, that many radians to the right of its middle, in the space above the clouds.
func ahead(right: float, far: float) -> Vector3:
	return Vector3(sin(right), 0, -cos(right)) * far



# --- The view ---------------------------------------------------------------------------------------------------------


func _look() -> void:
	if stage != BELOW:
		look_from = {"at": _point, "yaw": AWAY, "pitch": 0.15, "distance": 10.4, "fov": 50.0, "lift": 0.0}
	elif up < 0.08:
		look_from = {"at": _point, "yaw": AWAY, "pitch": 0.12, "distance": 8.2, "fov": 58.0, "lift": 3.2}
	elif up < 0.55:
		look_from = {"at": _point, "yaw": AWAY + 0.25, "pitch": 0.40, "distance": 10.5, "fov": 54.0, "lift": 0.0}
	else:
		look_from = {"at": _point, "yaw": AWAY, "pitch": 0.04, "distance": 10.5, "fov": 54.0, "lift": 2.0}


func _point() -> Vector3:
	if not is_instance_valid(_shore):
		return game.person.global_position
	if stage == BELOW:
		return _shore.to_global(_foot() + Vector3(0, 1.1 + up * (HIGH - 2.0), 0))
	return _shore.to_global(_over.position + Vector3(0, 1.75, 0))


# --- The thumb --------------------------------------------------------------------------------------------------------


## Hand over hand, downwards.
func trail() -> Dictionary:
	return {"id": "string", "path": across([[0.5, 0.32], [0.5, 0.60]])} if stage == BELOW and goal < 1.0 and _tug <= 0.0 else {}


func next_step() -> Dictionary:
	return step_of("wind", _all_the_way) if stage == BELOW and goal < 1.0 and _tug <= 0.0 else {}


func _all_the_way() -> void:
	goal = 1.0


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_down = true
			_slid = 0.0
			_pressed = _clock
		elif _down:
			_down = false
			if event.canceled or _slid > 14.0:
				return
			if stage == ABOVE:
				_touch_end(event.position)
			elif stage == BELOW and _clock - _pressed < 0.8:  # Not a thumb that only rested there.
				_wind(TAP)
	elif event is InputEventScreenDrag and _down:
		_slid += event.relative.length()
		if stage == ABOVE:
			game.view.turn = clampf(game.view.turn - event.relative.x * ROUND, -1.1, 1.1)
		elif stage == BELOW and _slid > 14.0:
			_wind(maxf(0.0, event.relative.y) / PULL)


func _wind(by: float) -> void:
	if _tug > 0.0:
		return
	goal = clampf(goal + by, 0.0, up + 0.30)
	if goal > BY_ITSELF:
		goal = 1.0


func _touch_end(at: Vector2) -> void:
	if not is_instance_valid(end):
		return
	var middle := end.get_parent_node_3d().to_global(end.middle)
	if game.view.is_position_behind(middle):
		return
	var on_screen: Vector2 = game.view.unproject_position(middle)
	var edge: Vector2 = game.view.unproject_position(middle + game.view.global_basis.x * end.wide)
	if at.distance_to(on_screen) > maxf(60.0, on_screen.distance_to(edge)):
		game.sound.effect("place_cloth", 1.4, 0.2)
		return
	end.touch()
	end.times += 1
	game.buzz(0.15)


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if _shore == null:
		return
	if _gone > 0.0:
		_gone -= dt
		if _gone <= 0.0:
			_put_away()
	if game.shore != _shore and not on:
		if stage != BELOW or up > 0.0:
			_put_away()
		keep_white()
		return
	_clock += dt
	_paint_white()
	if on:
		_t += dt
		match stage:
			BELOW: _climb(dt)
			INSIDE: _through(dt)
			ABOVE: _stay(dt)
		game.view.pace = maxf(game.view.pace, 1.25)
	_show()


## Hand over hand. Halfway up, whatever is up there pulls back, once.
func _climb(dt: float) -> void:
	if _tug > 0.0:
		_tug -= dt
		goal = up
		_speed = -0.05 * sin(clampf(_tug / 0.7, 0.0, 1.0) * PI)
		if _tug <= 0.0:
			_speed = 0.0
	else:
		var want := clampf((goal - up) * 3.0, 0.0, FASTEST)
		if goal == 1.0:
			want = FASTEST
		_speed = lerpf(_speed, want, 1.0 - exp(-dt * 5.0))
	var was := up
	up = clampf(up + _speed * dt, 0.0, 1.0)
	_wound += (up - was) * 14.0
	if absf(goal - up) < 0.002 and goal < 1.0 and _tug <= 0.0:
		up = goal
		_speed = 0.0
	if int(_wound / SkyStringModels.APART * 2.0) != int((_wound - (up - was) * 14.0) / SkyStringModels.APART * 2.0) and up > was:
		game.sound.effect("rope", randf_range(0.95, 1.1), 0.35)
		game.buzz(0.1)
	if up > 0.46 and not _tugged:
		_tugged = true
		_tug = 0.7
		game.sound.effect("rope", 0.7, 0.6)
		game.buzz(0.85)
		if not kept().has("tugged"):
			kept().tugged = true
			say(TUGGED, 3.0)
	_work(_speed > 0.012)
	for edge: float in [0.08, 0.55]:
		if (was < edge) != (up < edge):
			_look()
	shut = smoothstep(INTO, 0.97, up)
	if game.view.still and up > 0.12:  # There behind a blink, and never seen to fly.
		game.view.blink()
		up = 1.0
	if up >= 1.0:
		shut = 1.0
		stage = INSIDE
		_open = false
		_t = 0.0
		_find_end()


func _work(hauls: bool) -> void:
	var person: PersonModel = game.person
	person.action = "haul" if hauls else "hold"
	var to := _foot() - _shore.at(STAND)
	person.rotation.y = lerp_angle(person.rotation.y, atan2(to.x, to.z), 0.2)


## Nothing but cloud for a moment, and then it opens.
func _through(_dt: float) -> void:
	shut = 1.0
	if not _open:
		_open = true
		_look()
		game.view.cut()
		game.sound.effect("chimes", 1.0, 0.5)
	if _t > 0.55:
		stage = ABOVE
		_t = 0.0


func _stay(dt: float) -> void:
	shut = 0.0 if game.view.still else 1.0 - smoothstep(0.0, 1.5, _t)
	end.time += dt
	end.since += dt
	end.live(dt)
	# A quiet chord now and then, as long as somebody is there with it.
	_hum -= dt
	if _hum <= 0.0 and _t < 90.0:
		_hum = randf_range(9.0, 15.0)
		note([4, 7, 12, 16].pick_random(), 0.05)


## Now and then, while it is only seen from somewhere else or by a guest. It would be black otherwise.
func keep_white() -> void:
	if _shore and Engine.get_process_frames() % 20 == 0:
		_paint_white()


## The colours of the clouds in the sky, whatever the hour. Above them the weather is always fine.
func _paint_white() -> void:
	var sky: ShaderMaterial = game.look._sky._glaze
	for what: String in ["lit", "shade", "hollow", "edge"]:
		white.set_shader_parameter(what, sky.get_shader_parameter(what))
		if is_instance_valid(_door):
			_door.material_override.set_shader_parameter(what, sky.get_shader_parameter(what))
	white.set_shader_parameter("haze", float(stage != BELOW) * 0.75)
	var at := _over.global_position if stage != BELOW else Vector3.ZERO
	white.set_shader_parameter("under", Vector4(at.x, at.y - 0.2, at.z, 2.4 if stage != BELOW else 0.0))


func _show() -> void:
	var above := stage != BELOW
	_cloud.visible = not above
	_line.visible = not above
	_bows.visible = not above
	if is_instance_valid(_door):
		_door.visible = shut > 0.0
		if _door.visible:
			_door.material_override.set_shader_parameter("shut", shut)
			_door.material_override.set_shader_parameter("rise", up * 7.0 + (0.12 * _t if stage == ABOVE else 0.0))
		_over.visible = above
		_slack.visible = above
	if above and is_instance_valid(end):
		stretch(_slack, Vector3(0, -1.4, 0), end.tied())
		return
	var foot := _foot()
	# Even with nobody there, something at the other end shifts a little now and then.
	var idle := 0.22 * smoothstep(0.75, 1.0, sin(_clock * 0.55)) * sin(_clock * 3.1) if not game.view.still else 0.0
	var by := fposmod(1.4 - _wound + idle, SkyStringModels.APART * 2.0)
	_bows.position = foot + Vector3(0, by + (floorf(up * (HIGH - 2.0) / (SkyStringModels.APART * 2.0)) - 1.0) * SkyStringModels.APART * 2.0 if up > 0.2 else by, 0)
	_bows.rotation.y = 0.5 + _clock * 0.15


## Lays the metre of string between two points.
static func stretch(line: Node3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	var y := way.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	line.transform = Transform3D(Basis(x, way, x.cross(y)), from)
