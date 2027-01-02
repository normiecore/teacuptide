extends Pastime
## A shell as high as a person lies on Long Sand, and something can be heard in it. Lean in and go round and round, down
## to the last and smallest room, to see what it is. Each rib that goes by has a note. What it can be is in
## shell_rooms.gd. Only which ones were heard lately is kept.

const PLACE := "long_sand"
const TILE := Vector2i(7, 14)
const STAND := Vector2i(9, 13)
const TURNED := PI - 0.55  ## Which way its mouth looks: up the beach, at whoever comes.
const LEANS := 0.10
const SLIDE := 900.0  ## Points a thumb slides for the whole way.
const TAP := 0.15
const FASTEST := 0.13  ## Of the whole way, each second.
const BY_ITSELF := 0.88
const RIBS := 18.0  ## To a turn.
const ASIDE := Vector3(0, 90.0, 0)  ## Where its inside is, out of sight above the beach.
const TREMBLE := 1.8
const LOOK := 6.0  ## How far ahead the view looks, which is the middle of the last room.
const NIPPER := "There's a shell on Long Sand taller than you are. I don't live in it. Somebody does, though. You can hear them."
const FIRST := "Go on in. Slide a thumb."

enum { LISTENING, GOING, THERE }

var stage := LISTENING
var goal := 0.0
var into := 0.0
var found := ""
var room: ShellRooms.Den
var pearl := ShaderMaterial.new()  ## Of the last room.
var _walls := ShaderMaterial.new()
var _shore: Shore
var _paints := {}
var _shell: Node3D
var _inside: Node3D
var _spiral: MeshInstance3D
var _last: Node3D
var _door: MeshInstance3D
var _t := 0.0
var _speed := 0.0
var _clock := 0.0
var _down := false
var _slid := 0.0
var _pressed := 0.0
var _rib := 0
var _gone := -1.0
var _calls := 6.0
var _tremble := 0.0  ## Seconds it still trembles after calling.
var _glow: MeshInstance3D
var _over := -1  ## Which one the thumb is on, so that sliding along plays each once.


func build() -> void:
	_shore = game.ashore.shores.get(PLACE)
	if _shore == null:
		return
	_shell = game.look.put_mesh(ListeningModels.piece("shell"), _shore, _shore.at(TILE) + Vector3(0, -0.10, 0))
	_shell.rotation = Vector3(0.05, TURNED, LEANS)
	_shell.scale = Vector3.ONE * 1.12
	Contact.under(_shell, Vector2(1.05, 0.95), 0.8)
	_shore.set_far(true)


func begin() -> void:
	_put_away()


func idea() -> Dictionary:
	if _shore == null or game.sim.state.crab.place != PLACE or game.sim.is_walking() or (kept().get("seen", []) as Array).size() > 2:
		return {}
	return {"say": NIPPER, "at": _mouth()}


func _mouth() -> Vector3:
	return _shell.to_global(ListeningModels.MOUTH)


func to_see() -> Vector3:
	return _shell.to_global(Vector3(-0.1, 0.85, 0)) if _shore != null and game.shore == _shore and game.sim.walked_in == "" else Vector3.INF


func gap_ashore(at: Vector2) -> float:
	return gap_to(at) * game.REACH if _shore != null and game.shore == _shore and game.sim.walked_in == "" else INF


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH:
		return false
	walk_and_start(STAND, _shore)
	return true


## How far a touch is from the shell. 1 is as far as a touch still counts.
func gap_to(at: Vector2) -> float:
	var middle := _shell.to_global(Vector3(-0.1, 0.85, 0))
	if game.view.is_position_behind(middle):
		return INF
	var edge: Vector2 = game.view.unproject_position(middle + game.view.global_basis.x * 0.95)
	var here: Vector2 = game.view.unproject_position(middle)
	return at.distance_to(here) / maxf(30.0, here.distance_to(edge))


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func began() -> void:
	_put_away()
	_make()
	_t = 0.0
	_down = false
	_shore.show_trees(false)
	look_from = {"at": _mouth, "yaw": TURNED + 0.30, "pitch": 0.20, "distance": 4.6, "fov": 50.0, "lift": 0.0, "keeps": []}  # Whoever stands between is left out meanwhile, or they fill the picture.
	if not kept().has("told"):
		kept().told = true
		say(FIRST, 4.5)


func ended() -> void:
	_down = false
	if _shore:
		_shore.show_trees(true)
	game.person.action = ""
	game.view.turn = 0.0
	if stage != LISTENING:
		game.view.blink()
		_gone = 0.22
	else:
		_put_away()


func _put_away() -> void:
	_gone = -1.0
	stage = LISTENING
	goal = 0.0
	into = 0.0
	_speed = 0.0
	_rib = 0
	found = ""
	if is_instance_valid(room):
		room.queue_free()
	room = null
	if is_instance_valid(_inside):
		_inside.visible = false


func _make() -> void:
	if is_instance_valid(_inside):
		return
	for paint: ShaderMaterial in [pearl, _walls]:
		paint.shader = load("res://look/shaders/nacre.gdshader")
	_walls.set_shader_parameter("ribs", RIBS)
	_walls.set_shader_parameter("twist", 0.35)
	pearl.set_shader_parameter("stripes", 18.0)
	_inside = Node3D.new()
	_inside.position = _shore.at(TILE) + ASIDE
	_shore.add_child(_inside)
	_spiral = bare_mesh(ListeningModels.passage(), _walls, _inside)
	_last = Node3D.new()
	_inside.add_child(_last)
	bare_mesh(ListeningModels.room(), pearl, _last)
	_door = bare_mesh(ListeningModels.doorway(), pearl, _last)
	game.look.put_mesh(ListeningModels.piece("floor"), _last, Vector3(0, ListeningModels.FLOOR, 0), false)


## The way the clouds outside are lit, for the small one in here, and for the moon.
func cloud_paint(id := "cloud", colors := [Color("fffdf6"), Color("c9d3ea"), Color("9aa9d2"), Color("ffffff")]) -> ShaderMaterial:
	if not _paints.has(id):
		var paint := ShaderMaterial.new()
		paint.shader = load("res://look/shaders/cloud_pile.gdshader")
		for i in 4:
			var c: Color = colors[i]
			paint.set_shader_parameter(["lit", "shade", "hollow", "edge"][i], Vector3(c.r, c.g, c.b))
		_paints[id] = paint
	return _paints[id]


## In there it is always the same hour, whatever it is outside.
func hour() -> float:
	return 10.0 if stage != LISTENING and _inside.visible else -1.0


func show_room(id: String) -> void:
	found = id
	if is_instance_valid(room):
		room.queue_free()
	pearl.set_shader_parameter("stars", 0.0)
	room = ShellRooms.make(id, self)
	_last.add_child(room)
	room.live(0.0)


# --- The thumb --------------------------------------------------------------------------------------------------------


## Round and round, the way the shell goes.
func trail() -> Dictionary:
	if stage == THERE or goal >= 1.0:
		return {}
	var round_ := []
	for i in 25:  # Not quite all the way, so that the still one has an end to point with.
		var a := -PI * 0.5 + TAU * 0.86 * i / 24.0
		round_.append([0.5 + cos(a) * 0.23, 0.50 + sin(a) * 0.23 * 0.46])
	return {"id": "shell", "path": across(round_), "any": true}


func next_step() -> Dictionary:
	return step_of("in" if stage == LISTENING else "go", _all_the_way) if stage != THERE and goal < 1.0 else {}


func _all_the_way() -> void:
	_go(0.1)
	goal = 1.0


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_down = true
			_slid = 0.0
			_pressed = _clock
			_over = -1
			if stage == THERE:
				_touch_room(event.position)
		elif _down:
			_down = false
			if not event.canceled and _slid <= 14.0 and _clock - _pressed < 0.8 and stage != THERE:
				_go(TAP)
	elif event is InputEventScreenDrag and _down:
		_slid += event.relative.length()
		if stage == THERE:
			if _over < 0 or room is ShellRooms.Bottles:
				_touch_room(event.position)
			if _over < 0:
				game.view.turn = clampf(game.view.turn - event.relative.x * 0.0022, -0.45, 0.45)
		elif _slid > 14.0:
			_go(event.relative.length() / SLIDE)


func _go(by: float) -> void:
	if stage == LISTENING:
		_enter()
	goal = clampf(goal + by, 0.0, into + 0.30)
	if goal > BY_ITSELF:
		goal = 1.0


func _touch_room(at: Vector2) -> void:
	if not is_instance_valid(room):
		return
	var best := 1.0
	var which := -1
	for i in room.spots.size():
		var middle := room.to_global(room.spot(i))
		if game.view.is_position_behind(middle):
			continue
		var here: Vector2 = game.view.unproject_position(middle)
		var edge: Vector2 = game.view.unproject_position(middle + game.view.global_basis.x * float(room.spots[i][1]))
		var gap := at.distance_to(here) / maxf(34.0, here.distance_to(edge))
		if gap < best:
			best = gap
			which = i
	if which >= 0 and which != _over:
		room.touch(which)
		game.buzz(0.12)
		_gives()
	if which >= 0:
		_over = which


## Whoever has touched what is in there finds a small shell on the floor that hums the same, once. So the place leads somewhere.
func _gives() -> void:
	if kept().has("gave") or room is ShellRooms.Moon and not (room as ShellRooms.Moon).on:  # There it comes with the stars.
		return
	kept().gave = true
	game.sim.state.bag.stored_items.append({"id": "humming_shell", "from_place": PLACE, "skin": null})
	game.sim.dirty = true
	game.save()
	var small: Node3D = game.look.put_mesh(ObjectModels.get_mesh("humming_shell"), room, Vector3(0.55, 0.12, 0.75), false)
	small.scale = Vector3.ONE * 0.01
	var t := small.create_tween()
	t.tween_interval(1.4)
	t.tween_callback(func() -> void: sound("plop", 0.3, 1.2))
	t.tween_property(small, "scale", Vector3.ONE * 1.5, 0.01 if game.less_motion() else 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: say(game.words.tall_shell.gives, 5.0))
	t.tween_interval(2.6)
	t.tween_callback(func() -> void:
		game.into_satchel(small, small.queue_free)
		game.hud.got(game.words.tall_shell.got))


# --- Every frame ------------------------------------------------------------------------------------------------------


func _enter() -> void:
	stage = GOING
	_t = 0.0
	var seen: Array = kept().get_or_add("seen", [])
	for id: String in seen:  # From before those were kept by themselves.
		if ShellRooms.ALL.has(id):
			game.sim.mark_seen(ShellRooms.ROOM + id)
	show_room(ShellRooms.choose(seen, ShellRooms.ALL.keys().filter(func(id: String) -> bool: return id not in ShellRooms.heard(game.sim))))
	seen.append(found)
	game.sim.mark_seen(ShellRooms.ROOM + found)
	game.sim.mark_seen("tall_shell")
	if ShellRooms.kind(found) == 1:  # For The story so far (data/story/part_0.json).
		game.sim.mark_seen("shell_" + found)
	while seen.size() > 40:
		seen.pop_front()
	game.sim.dirty = true
	_turn_shell()
	look_from = {"at": _ahead, "yaw": PI, "pitch": 0.03, "distance": LOOK, "fov": 66.0, "lift": 0.0, "cut": true}
	game.view.blink()
	sound("arrive", 0.35, 0.7)


## What the view looks at: the middle of the last room, when it has come this far. The passage runs along +z here.
func _ahead() -> Vector3:
	var turn: float = game.view.turn if stage == GOING else 0.0
	return _inside.to_global(Vector3(ListeningModels.ROUND + sin(turn) * LOOK, 0, cos(turn) * LOOK))


func step(dt: float) -> void:
	if _shore == null:
		return
	if _gone > 0.0:
		_gone -= dt
		if _gone <= 0.0:
			_put_away()
	_show_call(dt)
	if game.shore != _shore and not on:
		if stage != LISTENING:
			_put_away()
		return
	_clock += dt
	_call(dt)
	if not on:
		return
	_t += dt
	game.view.pace = maxf(game.view.pace, 1.4)
	if stage == LISTENING:
		game.sound.keep("shore", 0.5)  # The sea in it, for as long as they lean in.
		var to: Vector3 = _shell.position - game.person.position
		game.person.rotation.y = lerp_angle(game.person.rotation.y, atan2(to.x, to.z), 1.0 - exp(-dt * 5.0))
		return
	_inside.visible = _t > 0.2 or stage == THERE  # Not before the picture is dark.
	if stage == GOING:
		_travel(dt)
	_turn_shell()
	room.time += dt
	room.live(dt)
	var at := room.to_global(room.glow)
	var near := smoothstep(0.55, 1.0, into)
	_spiral.visible = stage == GOING
	_door.visible = stage == GOING
	if stage == GOING:  # Round the bend.
		game.view.turn = -0.62 * smoothstep(1.0, 0.80, into)
	pearl.set_shader_parameter("glow", Vector4(at.x, at.y, at.z, room.reach))
	var late: float = game.shown_hour(0.0)
	var dim := maxf(smoothstep(17.5, 20.5, late), smoothstep(7.0, 5.0, late))
	pearl.set_shader_parameter("dim", dim)
	_walls.set_shader_parameter("dim", dim)
	_walls.set_shader_parameter("glow", Vector4(at.x, at.y, at.z, 2.0 + 7.0 * near))


func _travel(dt: float) -> void:
	if _t < 0.35:
		return
	var want := clampf((goal - into) * 3.0, 0.0, FASTEST)
	if goal == 1.0:
		want = clampf((1.0 - into) * 0.9 + 0.015, 0.0, FASTEST)
	if game.view.still and goal > into:
		game.view.blink()
		into = 1.0
	_speed = lerpf(_speed, want, 1.0 - exp(-dt * 4.0))
	into = clampf(into + _speed * dt, 0.0, 1.0)
	var rib := int(into * ListeningModels.TURNS * RIBS)
	if rib != _rib:
		_rib = rib
		if rib % 3 == 0:  # Up the scale, further in.
			var i := rib / 3
			sound("note", 0.07, pow(2.0, (ShellRooms.SCALE[i % 5] + 12 * (i / 5) - 12) / 12.0))
		game.buzz(0.06)
	if into > 0.999:
		into = 1.0
		stage = THERE
		_t = 1.0
		sound("chimes", 0.4)


## Turning and growing it at once is the same as going further in: the view stays where it is.
func _turn_shell() -> void:
	var turn := into * ListeningModels.TURNS
	var size := pow(ListeningModels.PER_TURN, turn)
	_spiral.transform = Transform3D(Basis(Vector3.UP, turn * TAU).scaled(Vector3.ONE * size), Vector3.ZERO)
	var left := ListeningModels.TURNS - turn
	var small := pow(ListeningModels.PER_TURN, -left)
	var there := Transform3D(Basis(Vector3.UP, PI), Vector3(ListeningModels.ROUND, 0, LOOK))
	_last.visible = left < 0.55  # Before that it would be in the way of the passage around it.
	_last.transform = Transform3D(Basis(Vector3.UP, -left * TAU).scaled(Vector3.ONE * small), Vector3.ZERO) * there


## For whoever can't hear it call: it trembles, and light runs out over the sand from its foot.
func _show_call(dt: float) -> void:
	if _tremble <= 0.0:
		return
	_tremble = maxf(0.0, _tremble - dt)
	if _glow == null:
		_glow = MeshInstance3D.new()
		var card := PlaneMesh.new()
		card.size = Vector2.ONE * 4.6
		_glow.mesh = card
		_glow.material_override = ShaderMaterial.new()
		_glow.material_override.shader = load("res://look/shaders/shiver.gdshader")
		_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glow.set_meta("no_shadow", true)
		_shore.add_child(_glow)
		_glow.position = _shore.at(TILE) + Vector3(0, 0.06, 0)
	var k := 1.0 - _tremble / TREMBLE
	_glow.visible = _tremble > 0.0
	_glow.material_override.set_shader_parameter("k", k)
	_shell.rotation.z = LEANS + (0.0 if _tremble <= 0.0 or game.less_motion() else 0.014 * sin(k * PI) * sin(game.time() * 48.0))


## Somebody ashore nearby hears it, faintly, and not often.
func _call(dt: float) -> void:
	_calls -= dt
	if _calls > 0.0 or stage != LISTENING or game.mode not in [game.Mode.SHORE, game.Mode.PASTIME]:
		return
	_calls = randf_range(14.0, 26.0) if not on else randf_range(3.0, 5.0)
	var far := _shore.to_local(game.person.global_position).distance_to(_shell.position)
	if on or far < 5.0 and game.travel.untouched < 40.0:
		_tremble = 0.0 if on else TREMBLE
		for i in 3:
			var tween := create_tween()
			tween.tween_interval(0.35 * i)
			tween.tween_callback(func() -> void: sound("note", 0.05 if on else 0.03, pow(2.0, ([0, 7, 4][i] - 12) / 12.0)))
