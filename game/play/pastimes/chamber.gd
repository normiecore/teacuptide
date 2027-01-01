extends RoomPastime
## The quiet chamber under the Sounding Caves, down the steps behind the slab. A dark pool, a roof full of glow worms and a
## bell that somebody lived in. A touch on the water sends out a ring of light. Each stroke of the bell has the worms draw
## what it saw. Nothing in here can run out or go wrong, and the story waits where it was left.
## Kept with the home: `told`, how many of the three pictures have been seen, `answered`, once the crab has been heard after
## the third, and `bell`, once it has gone home.

const SCENE := "the_bell"
const UP := 220.0  ## It stands this far over the caves, where nothing else is, so that nothing has to be hidden.
const ENTRY := Vector2i(-2, 2)
const BESIDE := [Vector2i(1, -4), Vector2i(3, -3)]
const VIEW := {"yaw": 0.0, "pitch": 0.27, "distance": 13.0, "fov": 56.0, "lift": 1.25}
const FLOATING := {"yaw": 0.0, "pitch": 0.24, "distance": 11.0, "fov": 58.0, "lift": 1.75}
const NOTES := [0, 3, 5, 7, 10, 12]
const HOLD := 40.0  ## Seconds a picture stays before the worms wander off.
const SPEED := 2.3  ## Of a ring, in metres a second.

var _bell: Node3D
var _bell_seen: Node3D  ## The same in the water.
var _rock := []
var _water := ShaderMaterial.new()
var _worms := []
var _rings := []  ## {at, t, strong}
var _row := 0
var _walk: Tween
var _shown_for := 0.0
var _swing := 0.0
var _swing_t := 0.0
var _floats := false
var _float_t := 0.0
var _ray_t := -1.0
var _ray_in := 0.0
var _touches := 0
var _nodded := 0
var _pressed := Vector2.INF


func build() -> void:
	seen_as = "below"
	words = game.words.chamber


func begin() -> void:
	_run += 1
	_count_it()  # The game was closed in here.


func is_open() -> bool:
	return "s_marks" in game.sim.state.secrets


func _told() -> int:
	return clampi(int(kept().get("told", 0)), 0, 3)


## Homes from the first build with a chamber didn't keep this. Whoever had been told all of it there had heard the crab.
func _answered() -> bool:
	return kept().get("answered", game.sim.seen("told:below"))


## The three pictures are the story. Whoever left before the crab was heard can still ring for that.
func _count_it(after := "") -> void:
	if _told() == 3:
		kept().answered = _answered()
		count_told("told:below", after)


func _has_bell() -> bool:
	return bool(kept().get("bell", false))


# --- Making it --------------------------------------------------------------------------------------------------------


## Only when somebody goes down, and gone again when they leave.
func _make() -> void:
	_root = Node3D.new()
	_root.name = "chamber"
	game.add_child(_root)
	var look: Look = game.look
	var stone := MeshKit.new(140)
	ChamberModels.ground(stone)
	ChamberModels.rocks(stone)
	var dome := MeshKit.new(141)
	ChamberModels.walls(dome)
	var walls := dome.mesh()
	var one_side := Shader.new()  # The near wall is not drawn, or nobody could look in.
	one_side.code = (load("res://look/shaders/chamber_rock.gdshader") as Shader).code.replace("cull_disabled", "cull_front")
	_rock.clear()
	_worms.clear()
	_rings.clear()
	for which in 3:  # The walls, the walls in the water, and the floor.
		var mirrored := int(which == 1)
		var paint := ShaderMaterial.new()
		paint.shader = one_side if which < 2 else load("res://look/shaders/chamber_rock.gdshader")
		paint.set_shader_parameter("mirrored", float(mirrored))
		paint.set_shader_parameter("soft_edge", float(which < 2))
		paint.set_shader_parameter("door", ChamberModels.DOOR + Vector3(-0.5, 1.7, 0.1))
		_rock.append(paint)
		bare_mesh(walls if which < 2 else stone.mesh(), paint, _root).transform = _flip() if mirrored else Transform3D.IDENTITY
	_water.shader = load("res://look/shaders/chamber_water.gdshader")
	bare_mesh(ChamberModels.water(), _water, _root).sorting_offset = -4.0
	var places := ChamberModels.places()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	many.mesh = card
	many.instance_count = ChamberModels.WORMS
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	for mirrored in 2:
		var paint := ShaderMaterial.new()
		paint.shader = load("res://look/shaders/chamber_worms.gdshader")
		paint.set_shader_parameter("places", places)
		paint.set_shader_parameter("mirrored", float(mirrored))
		paint.set_shader_parameter("level", ChamberModels.WATER)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = paint
		node.custom_aabb = AABB(Vector3(-6, -9, -7), Vector3(12, 18, 12))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.sorting_offset = -8.0 if mirrored else 0.0
		_root.add_child(node)
		_worms.append(paint)
	_bell = null
	_bell_seen = null
	if not _has_bell():
		var m := MeshKit.new(142)
		ChamberModels.bell(m, 1.25)
		var mesh := m.mesh()
		_bell = Node3D.new()
		_bell.position = ChamberModels.BELL + Vector3(0, 1.36, 0)
		_root.add_child(_bell)
		look.put_mesh(mesh, _bell, Vector3(0, -1.26, 0), false)
		_bell_seen = Node3D.new()
		_bell_seen.transform = _flip() * _bell.transform
		_root.add_child(_bell_seen)
		look.put_mesh(mesh, _bell_seen, Vector3(0, -1.26, 0), false)
	_row = 0
	_show_row(0, true)


## The transform that stands the room on its head in the water.
func _flip() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3(0, 2.0 * ChamberModels.WATER, 0))


# --- Down and up --------------------------------------------------------------------------------------------------------


func began() -> void:
	_make()
	_root.global_transform = game.shore.global_transform.translated(Vector3(0, UP, 0))
	game.look.show_outside(false)
	game.weather.visible = false
	game.view.environment.background_color = Color("020508")
	game.person.reparent(_root, false)
	game.person.visible = true
	game.walker.enter(ENTRY, ChamberModels.at, ChamberModels.can_walk)
	game.person.rotation.y = 2.4
	_busy = false
	_floats = false
	_ray_t = -1.0
	_ray_in = 75.0
	_touches = 0
	_look(VIEW)
	game.view.cut()


func _look(how: Dictionary) -> void:
	look_from = how.duplicate()
	look_from.at = _root.global_transform * Vector3(0, 0.9, -0.4)


func _count() -> void:
	_count_it(game.words.nipper.below)


func _let_go() -> void:
	_floats = false
	if _walk:
		_walk.kill()


func _step_out(shore: Shore) -> void:
	game.walker.enter(shore.spot("marks") + Vector2i(-1, 1), shore.at, shore.can_walk)
	game.person.rotation.y = -PI * 0.5


func _forget() -> void:
	_bell = null
	_bell_seen = null


# --- Every frame --------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on or not is_instance_valid(_root):
		return
	var sent := PackedVector4Array()
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i].t += dt
		if _rings[i].t > _rings[i].lasts:
			_rings.remove_at(i)
	for r: Dictionary in _rings.slice(-6):
		sent.append(Vector4(r.at.x, r.at.y, r.t * SPEED, r.strong * smoothstep(1.0, 0.35, r.t / r.lasts) * smoothstep(0.0, 0.12, r.t)))
	sent.resize(6)
	for paint: ShaderMaterial in _rock + _worms + [_water]:
		paint.set_shader_parameter("rings", sent)
	_shown_for += dt
	if _row > 0 and _shown_for > HOLD and not _floats:
		_show_row(0)
	if _bell:
		_swing_t += dt
		_swing = move_toward(_swing, 0.0, dt * 0.035)
		_bell.rotation.x = _swing * sin(_swing_t * 3.1)
		_bell_seen.transform = _flip() * _bell.transform
	_go_by(dt)
	if _floats:
		_float_t += dt
		if game.walker.is_seated() and game.walker._hop.is_empty():
			game.person.position.y = _float_y() + 0.035 * sin(_float_t * 1.1)
			game.person.position.x = _float_at().x + 0.10 * sin(_float_t * 0.23)
		elif not game.walker.is_seated() and _float_t > 0.5:
			_floats = false
			_look(VIEW)


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if not is_instance_valid(_root):
		return out
	for p: Array in [[Vector3(-2.7, 2.4, 1.9), 0.9], [Vector3(0, 0.5, -0.6), 0.85], [Vector3(1.6, 2.6, -1.2), 0.7]]:
		var at: Vector3 = _root.global_transform * (p[0] as Vector3)
		out.append(Vector4(at.x, at.y, at.z, p[1]))
	return out


## Down here it is always the same hour.
func hour() -> float:
	return 0.5


func _ring(at: Vector3, strong: float, lasts := 4.2) -> void:
	_rings.append({"at": Vector2(at.x, at.z), "t": 0.0, "strong": strong, "lasts": lasts})


func _show_row(row: int, at_once := false) -> void:
	for paint: ShaderMaterial in _worms:
		paint.set_shader_parameter("from_row", row if at_once else _row)
		paint.set_shader_parameter("to_row", row)
		paint.set_shader_parameter("walked", 1.0 if at_once else 0.0)
	_row = row
	_shown_for = 0.0
	if at_once:
		return
	if _walk:
		_walk.kill()
	_walk = create_tween()
	_walk.tween_method(func(k: float) -> void:
		for paint: ShaderMaterial in _worms:
			paint.set_shader_parameter("walked", k), 0.0, 1.0, 0.4 if game.view.still else (4.2 if row > 0 else 7.0))


## Somebody wide goes round once under the water, lit along the edges.
func _go_by(dt: float) -> void:
	if _ray_t < 0.0:
		_ray_in -= dt
		_water.set_shader_parameter("ray", Vector4.ZERO)
		if _ray_in <= 0.0 and not _busy:
			_ray_t = 0.0
			if not game.sim.seen("told:ray"):
				game.sim.mark_seen("told:ray")
				say(words.ray, 5.5)
		return
	_ray_t += dt / 17.0
	if _ray_t >= 1.0:
		_ray_t = -1.0
		_ray_in = randf_range(80.0, 150.0)
		return
	var a := lerpf(2.6, -3.9, _ray_t)
	var at := ChamberModels.MIDDLE + Vector3(cos(a) * 1.05, 0, sin(a) * 1.15)
	_water.set_shader_parameter("ray", Vector4(at.x, at.z, a + PI, 0.85 * smoothstep(0.0, 0.16, _ray_t) * smoothstep(1.0, 0.84, _ray_t)))
	_water.set_shader_parameter("flap", _ray_t * 34.0)


# --- Touches ----------------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	if _busy or _floats or _told() >= 3:
		return {}
	return step_of("bell", Callable(), {"after": 8.0})


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if _pressed.is_finite() and event.position.distance_to(_pressed) > 30.0:
			_pressed = event.position
			_touch_water(event.position, 0.45)  # A finger drawn over the water leaves a trail.
		return
	if event.pressed:
		_pressed = event.position
		return
	var was := _pressed
	_pressed = Vector2.INF
	if event.canceled or not was.is_finite() or event.position.distance_to(was) > 16.0:
		return
	_tap(event.position)


func _under(at: Vector2, height: float) -> Vector3:
	var inv := _root.global_transform.affine_inverse()
	var from: Vector3 = inv * game.view.project_ray_origin(at)
	var way: Vector3 = inv.basis * game.view.project_ray_normal(at)
	if way.y > -0.01:
		return Vector3.INF
	return from + way * ((height - from.y) / way.y)


func _tap(at: Vector2) -> void:
	if _busy:
		return
	var here := _root.global_transform
	if _bell and game.screen_gap(here * (_bell.position + Vector3(0, -0.65, 0)), at) < game.REACH * 1.5:
		_go_to_bell()
		return
	if not _bell and game.screen_gap(here * (ChamberModels.BELL + Vector3(0, 0.4, 0)), at) < game.REACH * 1.2:
		_go_to_bell()
		return
	if game.screen_gap(here * (ChamberModels.DOOR + Vector3(-0.6, 0.9, 0)), at) < game.REACH * 1.3:
		game.walker.go([ENTRY] as Array[Vector2i], false, back)
		return
	if game.screen_gap(here * (game.person.position + Vector3(0, 0.7, 0)), at) < 26.0 and not _floats:
		game.sound.play("tap")
		game.person.play("wave")
		return
	# The high place first: it stands in front of what is behind it.
	for t: Vector2i in [ChamberModels.LEDGE, ChamberModels.STEP_UP]:
		var top := ChamberModels.at(t)
		var hit := _under(at, top.y)
		if hit.is_finite() and maxf(absf(hit.x - top.x), absf(hit.z - top.z)) < 0.55:
			game.sound.play("step")
			game.walker.go([t] as Array[Vector2i], false)
			return
	if _touch_water(at, 0.8):
		return
	var floor_ := _under(at, 0.0)
	if floor_.is_finite() and floor_.z < 5.0:
		var best := Vector2i(-99, 0)
		var least := 1.6
		for x in range(-3, 4):
			for y in range(-5, 4):
				var t := Vector2i(x, y)
				var gap := Vector2(x - floor_.x, y - floor_.z).length()
				if gap < least and ChamberModels.can_walk(t) and t not in [ChamberModels.LEDGE, ChamberModels.STEP_UP]:
					least = gap
					best = t
		if best.x > -99:
			game.sound.play("step")
			game.walker.go([best] as Array[Vector2i], false)
			return
	if at.y < game.get_viewport().get_visible_rect().size.y * 0.45:  # The roof. The worms there hear the finger.
		var up: Vector3 = _root.global_transform.affine_inverse() * (game.view.project_ray_origin(at) + game.view.project_ray_normal(at) * 15.0)
		_ring(up, 0.55, 2.6)
		sound("chimes", 0.25, 1.2)


## Returns whether it was the water that was touched.
func _touch_water(at: Vector2, strong: float) -> bool:
	var hit := _under(at, ChamberModels.WATER)
	if not hit.is_finite() or not ChamberModels.in_pool(hit.x, hit.z, -0.05):
		return false
	if strong > 0.6 and game.walker.tile == ChamberModels.LEDGE and not game.walker.is_walking() and not _floats:
		_jump()
		return true
	_touches += 1
	_ring(hit, strong)
	sound("drops" if game.sound.has("drops") else "water", 0.7 * strong + 0.15, randf_range(0.9, 1.15))
	game.sound.effect("note", pow(2.0, (NOTES[_touches % NOTES.size()] - 5) / 12.0), 0.16 * strong)
	game.buzz(0.12 * strong)
	if _touches == 6 and _ray_t < 0.0:
		_ray_in = minf(_ray_in, 1.5)
	return true


# --- The bell -----------------------------------------------------------------------------------------------------------


func _go_to_bell() -> void:
	var free: Array[Vector2i] = []
	free.assign(BESIDE.filter(ChamberModels.can_walk))
	var run := _run
	game.walker.go(free, false, func() -> void:
		if run == _run and on:
			var to: Vector3 = ChamberModels.BELL - game.person.position
			game.person.rotation.y = atan2(to.x, to.z)
			_strike())


func _strike() -> void:
	if _busy:
		return
	var run := _run
	if not _bell:  # It has gone home, but the worms still know it by heart.
		_nodded = _nodded % 3 + 1
		_ring(ChamberModels.BELL, 0.9, 5.0)
		game.sound.effect("note", 0.5, 0.35)
		_show_row(_nodded)
		say(words.pictures[_nodded - 1], 6.0)
		return
	var next := _told() + 1
	if next > 3 and not _answered():
		_busy = true
		_ringing()
		await pause(2.6)
		if run == _run:
			_busy = false
			_answer()
		return
	if next > 3:
		_ask()
		return
	_busy = true
	_ringing()
	await pause(1.3)
	if run != _run:
		return
	if next == 1 and Story.on and _is_shown():
		return
	_show_row(next)
	await pause(1.6)
	if run != _run:
		return
	kept().told = next  # Not before its words are there to be read.
	game.sim.dirty = true
	say(words.pictures[next - 1], 7.0)
	_busy = false
	if next == 3:
		await pause(7.0)
		if run != _run:
			return
		_answer()


## With the main story, the first stroke shows all of it in one go, and the pictures on the roof are for looking at again. Returns
## whether it does.
func _is_shown() -> bool:
	var was := [false]
	var run := _run
	game.story_play.begin_scene(SCENE, func(shown: bool) -> void:
		was[0] = shown
		if shown:
			_has_seen(run))
	if game.story_play.is_showing(SCENE):
		kept().told = 3  # Saved before it is seen, so that leaving in the middle of it loses nothing.
		kept().answered = false
		game.sim.dirty = true
		return true
	return was[0]


func _has_seen(run: int) -> void:
	kept().told = 3
	game.sim.dirty = true
	if run != _run or not on:
		return
	await pause(1.0)
	if run == _run:
		_busy = false
		_answer()


func _ringing() -> void:
	game.person.action = "pat"
	game.person.strike = 1.0
	_swing = 0.20
	_swing_t = 0.0
	_ring(ChamberModels.BELL, 1.25, 6.0)
	sound("bell", 0.9, 0.50)
	game.sound.effect("note", 0.375, 0.5)
	game.sound.effect("pad", 0.5, 0.7)
	game.buzz(0.5)
	var run := _run
	await pause(0.5)
	if run != _run:
		return
	if game.person.action == "pat":
		game.person.action = ""
	_ring(ChamberModels.BELL, 0.7, 6.0)


## A long way up, somebody has heard it. Rung twice in a row, it is answered once.
func _answer() -> void:
	if _answered():
		return
	kept().answered = true
	game.sim.dirty = true
	game.sound.effect("crab", 0.42, 0.9)
	game.sound.effect("pad", 0.25, 0.9)
	game.buzz(0.35)
	game.shake(1.2)
	_ring(ChamberModels.MIDDLE, 1.0, 5.0)
	say(words.answer % game.crab_name(), 6.5)


func _ask() -> void:
	game.hud.open_choice(words.ask, [[words.take, _take], [words.ring, func() -> void:
		game.hud.close()
		_ringing()], [words.leave, game.hud.close]])


func _take() -> void:
	game.hud.close()
	if not on or _bell == null or _has_bell():
		return
	kept().bell = true
	game.sim.state.bag.stored_items.append({"id": "deep_bell", "from_place": "sounding_caves", "skin": null})
	game.sim.dirty = true
	game.save()
	_bell_seen.visible = false
	sound("bell", 0.5, 0.75)
	var bell := _bell
	_bell = null
	game.into_satchel(bell, bell.hide)
	game.hud.got(words.got)
	var run := _run
	await pause(1.2)
	if run == _run:
		say(words.taken, 6.0)


# --- In the water ---------------------------------------------------------------------------------------------------------


func _float_at() -> Vector3:
	return ChamberModels.MIDDLE + Vector3(-0.35, 0, 0.35)


func _float_y() -> float:
	return ChamberModels.WATER - 0.22


## From the high flat place, for anybody who thinks of it. Nobody ever says so.
func _jump() -> void:
	_busy = true
	var run := _run
	var person: PersonModel = game.person
	var from: Vector3 = person.position
	var to := _float_at() + Vector3(0, _float_y() - 0.35, 0)
	person.rotation.y = PI * 0.5
	person.action = ""
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		if run == _run:
			person.position = from.lerp(to, k) + Vector3(0, 1.5 * 4.0 * k * (1.0 - k), 0), 0.0, 1.0, 0.78)
	await t.finished
	if run != _run:
		return
	sound("splash", 1.0)
	game.sound.effect("water", 0.8, 1.0)
	game.buzz(0.7)
	for i in 3:
		_ring(to, 1.3 - 0.3 * i, 6.0)
		await pause(0.16)
		if run != _run:
			return
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, PI * 0.5), _float_at() + Vector3(0, _float_y(), 0)), "lie")
	_floats = true
	_float_t = 0.0
	_busy = false
	_look(FLOATING)
	await pause(2.4)
	if run == _run and _floats:
		say(words.float if not game.sim.seen("told:float") else words.float_again, 5.0)
		game.sim.mark_seen("told:float")
