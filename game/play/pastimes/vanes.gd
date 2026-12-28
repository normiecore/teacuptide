extends Pastime
## Three weathervanes on Grass Shoulder that have stopped minding the wind. One is stiff with rust, one is wound up in
## kite string, and one is only heavy. A thumb pushes them round, and near enough to right the wind takes hold and does
## the rest. A ribbon on each pole shows which way that is. With all three agreed the wind finds the old shell, blows the
## grass from its front door, and stays. Afterwards they are there to be spun, and always come back.
## Kept with the home: `right`, which of them agree, `at`, how the others were left, and `open`, once the door is.

const PLACE := "grass_shoulder"
const BEGINS := [2.3, -2.0, 2.9]  ## How far each is from the wind to begin with.
const STAND := [Vector2i(5, 8), Vector2i(10, 10), Vector2i(12, 9)]
const BY_DOOR := Vector2i(8, 8)
const ROUND := 0.0115  ## How far one goes round for each point a thumb slides.
const NEAR := 0.34  ## Close enough for the wind to take it.
const WINDS := 1.35  ## Times round to get the string off.
const NOTES := [0, 4, 7, 12, 16]

var words: Dictionary
var _shore: Shore
var _vanes: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _coils: Array[Node3D] = []
var _grass: Node3D
var _door: Node3D
var _behind: Node3D
var _seeds: MultiMeshInstance3D
var _off := [0.0, 0.0, 0.0]  ## How far each is from the wind now.
var _speed := [0.0, 0.0, 0.0]
var _wheel := [0.0, 0.0, 0.0]
var _caught := [0.0, 0.0, 0.0]
var _wound := 0.0
var _worked := 0.0  ## How far the rusty one has been turned in this visit. It gets easier.
var _which := 0
var _down := false
var _slid := 0.0
var _creak := 0.0
var _swung := 0.0  ## The door.
var _gust := -1.0
var _busy := false
var _wait_for := 0.0
var _idle := 0.0
var _t := 0.0
var _run := 0
var _said := {}


func build() -> void:
	words = game.words.vanes
	_shore = game.ashore.shores.get(PLACE)
	if _shore == null:
		return
	var m := MeshKit.new(181)
	VaneModels.poles(m, VaneModels.FEET.map(func(p: Vector3) -> float: return _shore.floor_at(p.x, p.z)))
	game.look.put(m, _shore)
	var w := MeshKit.new(182)
	VaneModels.wheel(w)
	var wheel := w.mesh()
	for i in 3:
		var k := MeshKit.new(183 + i)
		VaneModels.vane(k, i)
		var node: Node3D = game.look.put(k, _shore, top(i))
		_vanes.append(node)
		_wheels.append(_quiet(game.look.put_mesh(wheel, node, Vector3(0.93, 0, 0))))
	var c := MeshKit.new(186)
	VaneModels.coil(c)
	var coil := c.mesh()
	for i in 3:
		var node := _quiet(game.look.put_mesh(coil, _vanes[1], Vector3(0.02, 0.10 + 0.10 * i, 0)))
		node.rotation = Vector3(0.12 * (i - 1), 0.3 * i, 0.16 * (1 - i))
		_coils.append(node)
	var before := Node3D.new()
	before.position = VaneModels.DOOR
	before.rotation.y = VaneModels.DOOR_TURN
	_shore.add_child(before)
	var g := MeshKit.new(187)
	VaneModels.overgrown(g)
	_grass = _quiet(game.look.put(g, before))
	var b := MeshKit.new(188)
	VaneModels.way_in(b)
	_behind = _quiet(game.look.put(b, before, Vector3(0, 0, 0.11)))  # In front of the side of the shell, which would show in the doorway.
	var d := MeshKit.new(189)
	VaneModels.door(d)
	_door = _quiet(game.look.put(d, before, Vector3(-VaneModels.DOOR_R.x, 0, 0.02)))
	_make_seeds()
	_shore.set_far(true)


static func _quiet(node: MeshInstance3D) -> MeshInstance3D:
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Thistledown, for the wind to carry when it finds its way.
func _make_seeds() -> void:
	var m := MeshKit.new(190)
	m.keep_shape = true
	m.ball(Vector3.ZERO, Vector3(0.05, 0.05, 0.05), Color("fff6e0"), 6, 4)
	m.stick(Vector3.ZERO, Vector3(0, -0.10, 0), 0.008, Color("c9a45e"), 4)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = m.mesh()
	many.instance_count = 60
	_seeds = MultiMeshInstance3D.new()
	_seeds.multimesh = many
	_seeds.material_override = game.look.paint
	_seeds.custom_aabb = AABB(Vector3(-10, 0, -10), Vector3(20, 12, 20))
	_seeds.set_meta("no_shadow", true)
	_seeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seeds.visible = false
	_shore.add_child(_seeds)


## The middle of a vane, in the space of the shore.
func top(i: int) -> Vector3:
	var p: Vector3 = VaneModels.FEET[i]
	return Vector3(p.x, _shore.floor_at(p.x, p.z) + VaneModels.HIGH[i], p.z)


## As they were left, without any of it being shown happening.
func begin() -> void:
	if _shore == null:
		return
	_run += 1
	_busy = false
	_gust = -1.0
	_said = {}
	_worked = 0.0
	var right: Array = kept().get("right", [])
	var at: Array = kept().get("at", [])
	for i in 3:
		var agrees: bool = i < right.size() and bool(right[i])
		_off[i] = 0.0 if agrees else (float(at[i]) if i < at.size() else BEGINS[i])
		_speed[i] = 0.0
		_caught[i] = float(agrees)
	_wound = 0.0 if is_right(1) else clampf(float(kept().get("wound", WINDS)), 0.0, WINDS)
	_swung = float(is_open())
	_show()


func is_open() -> bool:
	return bool(kept().get("open", false))


func is_right(i: int) -> bool:
	var right: Array = kept().get("right", [])
	return i < right.size() and bool(right[i])


func _all_right() -> bool:
	return is_right(0) and is_right(1) and is_right(2)


func _keep() -> void:
	kept().at = _off.map(func(a: float) -> float: return wrapf(a, -PI, PI))
	kept().wound = _wound
	game.sim.dirty = true


# --- Touching them ------------------------------------------------------------------------------------------------------


func _points() -> Array:
	var out := []
	if _shore == null or game.shore != _shore or game.sim.walked_in != "":
		return out
	for i in 3:
		out.append(["vane", _shore.to_global(top(i) + Vector3(0, 0.22, 0)), i])
		out.append(["vane", _shore.to_global(top(i) - Vector3(0, 0.7, 0)), i])
	if is_open():
		out.append(["door", _shore.to_global(VaneModels.DOOR + Vector3(0, 0.55, 0)), 0])
	return out


## The nearest vane the wind hasn't got yet, and after that the door.
func to_see() -> Vector3:
	if _shore == null or game.shore != _shore or game.sim.walked_in != "" or is_open() and game.sim.seen("told:shell"):
		return Vector3.INF
	if is_open():
		return _shore.to_global(VaneModels.DOOR + Vector3(0, 0.55, 0))
	var best := Vector3.INF
	for i in 3:
		var there := _shore.to_global(top(i))
		if not is_right(i) and there.distance_to(game.person.global_position) < best.distance_to(game.person.global_position):
			best = there
	return best


func gap_ashore(at: Vector2) -> float:
	return _points().reduce(func(least: float, p: Array) -> float: return minf(least, game.screen_gap(p[1], at)), INF)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var best: float = game.REACH * 1.1
	var found := []
	for p: Array in _points():
		var gap: float = game.screen_gap(p[1], at)
		if gap < best:
			best = gap
			found = p
	if found.is_empty():
		return false
	game.sound.play("step")
	var tile: Vector2i = BY_DOOR if found[0] == "door" else STAND[found[2]]
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if game.walker.tile != tile or _busy or not may_begin(_shore):
			return
		if found[0] == "door":
			go_in()
		else:
			_which = found[2]
			start())
	return true


func go_in() -> void:
	if game.together.party:
		game.stories.say("company", 4.0)
		return
	var inside: Pastime = game.pastimes.named("house")
	if inside:
		inside.enter(_shore)


# --- One of them, close to ----------------------------------------------------------------------------------------------


func began() -> void:
	_run += 1
	_down = false
	_slid = 0.0
	_wait_for = 0.0
	_idle = 0.0
	var i := _which
	var to: Vector3 = VaneModels.FEET[i] - game.person.position
	game.person.rotation.y = atan2(to.x, to.z)
	game.person.look_at_point(_shore.to_global(top(i)), 600.0)
	look_from = {"at": func() -> Vector3: return _shore.to_global(top(i) + Vector3(0, -0.10, 0)), "yaw": 0.32, "pitch": 0.20, "distance": 6.0, "fov": 42.0, "lift": 0.0}
	if not is_right(i) and not _said.has(i):
		_said[i] = true
		say(words.first[i], 5.5)


func ended() -> void:
	_run += 1
	_down = false
	game.person.action = ""
	game.person.look_at_point(_shore.to_global(top(_which)), 0.5)
	_keep()


func trail() -> Dictionary:
	return {"id": "vane", "path": across([[0.28, 0.52], [0.72, 0.52]]), "any": true} if not is_right(_which) else {}


func next_step() -> Dictionary:
	return step_of("push", Callable(), {"after": 0.5}) if not is_right(_which) else {}


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_down = true
			_slid = 0.0
		elif _down:
			_down = false
			if not event.canceled and _slid < game.TAP_SLIP:
				_push(PI * 0.25 * 3.4)
				game.person.action = "pat"
				game.person.strike = 1.0
	elif event is InputEventScreenDrag and _down:
		_slid += event.relative.length()
		if _slid >= game.TAP_SLIP:
			_push(clampf(event.relative.x * ROUND * 20.0, -11.0, 11.0), 0.45)


## Sends it round at that speed, or part of the way there. Rust and string take some of it.
func _push(to: float, share := 1.0) -> void:
	var loose := 1.0
	if not is_right(_which):
		loose = lerpf(0.55, 1.0, clampf(_worked / 5.0, 0.0, 1.0)) if _which == 0 else (0.75 if _which == 1 and _wound > 0.0 else 0.9)
	_speed[_which] = lerpf(_speed[_which], to * loose, share)
	_idle = 0.0


# --- Every frame ----------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if _shore == null:
		return
	if game.shore != _shore and not on:
		return
	_t += dt
	_idle += dt
	for i in 3:
		_turn(i, dt)
	_blow(dt)
	_show()
	if on:
		if game.person.action == "pat" and game.person.strike <= 0.0:
			game.person.action = ""
		if _wait_for > 0.0:
			_wait_for -= dt
			if _wait_for <= 0.0 and not _down:
				leave()
		return
	if _all_right() and not is_open() and not _busy and may_begin(_shore) and not game.walker.is_walking() and game.hud.toast_text() == "":
		if "s_old_shell" in game.sim.state.secrets:
			_opens()
		elif not _said.has("hums"):  # It is only a hill so far.
			_said.hums = true
			sound("pad", 0.5, 0.4)
			say(words.hums, 6.0)
	if game.view.shot == "vanes":
		var middle := Vector3(1.1, 0, 0.7).lerp(Vector3(1.1, 0, -0.2), smoothstep(1.6, 3.4, _gust) if _busy else float(is_open()))
		game.view.zoom = move_toward(game.view.zoom, 0.55 if _busy and (_gust > 1.8 or _swung > 0.0) else game.view.zoom, dt * 0.5)
		game.view.lean = _shore.global_transform.basis * (middle - Vector3(game.person.position.x, 0, game.person.position.z))
		if not _busy and (_idle > 9.0 or game.walker.is_walking()):
			game.view.reframe(game.ashore.shot())
			game.view.lean = Vector3.ZERO


func _turn(i: int, dt: float) -> void:
	var was: float = _off[i]
	if is_right(i):  # The wind has it. It gives way to a thumb and comes back.
		var away := wrapf(_off[i], -PI, PI)
		var gusts := 0.0 if game.view.still else 0.10 * sin(_t * 1.3 + i * 2.0) + 0.05 * sin(_t * 3.1 + i)
		_speed[i] += (-9.0 * sin(away - gusts) - 1.5 * _speed[i]) * dt
		_off[i] = wrapf(_off[i] + _speed[i] * dt, -PI, PI)
		_caught[i] = move_toward(_caught[i], 1.0, dt / 1.2)
		_wheel[i] = fposmod(_wheel[i] + dt * _caught[i] * (4.0 if game.view.still else 9.0), TAU)
	elif _speed[i] != 0.0:
		_off[i] += _speed[i] * dt
		_speed[i] *= exp(-dt * 3.4)
		if absf(_speed[i]) < 0.02:
			_speed[i] = 0.0
		var by := absf(_off[i] - was)
		if i == 0:
			_worked += by
		if i == 1 and _wound > 0.0:
			var left := ceili(_wound / WINDS * 3.0)
			_wound = maxf(0.0, _wound - by / TAU)
			if ceili(_wound / WINDS * 3.0) < left:
				sound("rope", 0.7, 1.0 + 0.1 * (3 - left))
				game.buzz(0.2)
				if _wound == 0.0:
					say(words.string, 4.5)
		elif absf(wrapf(_off[i], -PI, PI)) < NEAR and absf(_speed[i]) < 4.5:
			_agrees(i)
	var moved := absf(_off[i] - was) if absf(_off[i] - was) < 1.0 else 0.0
	if on and i == _which:
		_creak += moved
		if _creak > 0.55:
			_creak = 0.0
			sound("creak", 0.32 if not is_right(i) else 0.14, [1.2, 1.5, 0.9][i] * randf_range(0.94, 1.06))
			game.buzz(0.08)


func _agrees(i: int) -> void:
	var right := [is_right(0), is_right(1), is_right(2)]
	right[i] = true
	kept().right = right
	_keep()
	_off[i] = wrapf(_off[i], -PI, PI)
	var count := right.count(true)
	sound("creak", 0.2, 0.8)
	sound("place_metal", 0.4, 1.3)
	game.sound.effect("note", pow(2.0, (NOTES[count - 1] - 5) / 12.0), 0.34)
	game.buzz(0.4)
	say(words.right[count - 1], 4.5)
	if on:
		game.person.play("cheer")
		_wait_for = 3.2


func _show() -> void:
	for i in 3:
		_vanes[i].rotation.y = VaneModels.INTO_WIND + _off[i]
		_wheels[i].rotation.x = _wheel[i]
		_coils[i].visible = _wound > WINDS * i / 3.0
	_grass.visible = _swung <= 0.0
	_door.visible = _swung > 0.0
	_behind.visible = _swung > 0.0
	_door.rotation.y = -0.85 * maxf(0.0, _swung - 0.02)


# --- The wind finds the door ------------------------------------------------------------------------------------------------


func _opens() -> void:
	_busy = true
	kept().open = true  # Whatever calls them away now, it will be open when they are back.
	game.sim.mark_seen("shell_open")
	game.sim.dirty = true
	_run += 1
	var run := _run
	game.hud.hush()
	game.view.reframe("vanes")
	_idle = 0.0
	await pause(1.0)
	if run != _run:
		return
	_gust = 0.0
	for i in 3:  # Past one after another.
		game.sound.effect("note", pow(2.0, (NOTES[i] - 5) / 12.0), 0.24)
		_speed[i] += 5.0
		await pause(0.45)
		if run != _run:
			return
	await pause(0.5)
	if run != _run:
		return
	# As when somebody blows over the neck of a bottle.
	game.sound.effect("pad", 0.375, 0.9)
	game.sound.effect("pad", 0.25, 0.8)
	game.sound.play("rumble")
	game.shake(1.2)
	game.buzz(0.5)
	await pause(0.9)
	if run != _run:
		return
	_swung = 0.02
	sound("cloth", 0.9, 0.7)
	game.hands.puff(_shore.to_global(VaneModels.DOOR + Vector3(-0.2, 0.4, 0.4)), 1.3)
	await pause(1.3)
	if run != _run:
		return
	sound("creak", 0.9, 0.7)
	var t := 0.0
	var seconds := 0.5 if game.view.still else 2.0
	while t < 1.0:
		await get_tree().process_frame
		if run != _run:
			return
		t = minf(1.0, t + get_process_delta_time() / seconds)
		_swung = 0.02 + 0.98 * smoothstep(0.0, 1.0, t) + 0.05 * sin(t * PI * 3.0) * (1.0 - t)
	_swung = 1.0
	_busy = false
	_idle = 0.0
	game.sound.play("found")
	if game.shore == _shore and game.mode == game.Mode.SHORE:
		say(words.open, 6.5)
		game.nipper.later(game.words.nipper.shell_open)
	game.save()


## Down on the wind, past each vane and in at the door.
func _blow(dt: float) -> void:
	if _gust < 0.0:
		return
	_gust += dt
	_seeds.visible = _gust < 4.6
	if not _seeds.visible:
		_gust = -1.0
		if _busy == false and is_open():
			_swung = 1.0
		return
	var way: Array[Vector3] = [Vector3(-9.0, 4.2, 5.5), top(0) + Vector3(0, 0.5, 0.3), Vector3(0.4, 4.4, 3.2), top(1) + Vector3(0, 0.5, 0.2), top(2) + Vector3(0.5, 0.6, 0.2), Vector3(4.2, 4.6, 1.8), Vector3(0.2, 2.8, 1.4), VaneModels.DOOR + Vector3(0, 0.5, 0)]
	for i in _seeds.multimesh.instance_count:
		var a := i * 2.4
		var k := clampf((_gust - 0.022 * i) / 3.0, 0.0, 1.0)
		var x := k * (way.size() - 1)
		var j := mini(int(x), way.size() - 2)
		var p := way[j].cubic_interpolate(way[j + 1], way[maxi(j - 1, 0)], way[mini(j + 2, way.size() - 1)], x - j)
		var wide := (0.25 + 0.35 * fposmod(i * 0.618, 1.0)) * (1.0 - 0.7 * k)
		p += Vector3(cos(a + _gust * 3.0), sin(a * 1.7 + _gust * 2.6), sin(a + _gust * 3.0)) * wide
		var big := smoothstep(0.0, 0.05, k) * smoothstep(1.0, 0.97, k)
		_seeds.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(a, _gust * 2.0 + a, 0.4)).scaled(Vector3.ONE * maxf(0.001, big * 1.25)), p))


## Stands them on the grass before the door, for the way back out of it.
func out_of_the_door() -> void:
	game.walker.enter(BY_DOOR, _shore.at, _shore.can_walk)
	game.person.rotation.y = VaneModels.DOOR_TURN
