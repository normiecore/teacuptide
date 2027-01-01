extends RoomPastime
## The old bath house behind the Green Pool, in at the arch once the water is down. A frog over a tin bath, a tap, and a
## wall of tiles with nothing on them. Hot water steams them up, and under the steam they turn over; a finger wipes them
## clear. Three pictures, and then the tin bath can go home. The warm bath in the floor is there to sit in.
## Kept with the home: `told`, how many of the pictures have been wiped clear, and `bath`, once the tin one has gone home.

const UP := 260.0  ## It stands this far over the pool, where nothing else is, so that nothing has to be hidden.
const VIEW := {"yaw": 0.0, "pitch": 0.24, "distance": 13.0, "fov": 56.0, "lift": 1.5}
const NEAR := {"yaw": 0.0, "pitch": 0.05, "distance": 9.6, "fov": 50.0, "lift": 0.0}
const SITTING := {"yaw": 0.0, "pitch": 0.30, "distance": 10.0, "fov": 56.0, "lift": 1.1}
const SEAT := Vector3(0, -0.70, 0.05)
const MASK := Vector2i(84, 63)
const BRUSH := 0.36  ## How wide a finger wipes, in metres.
const ENOUGH := 0.42  ## Of the wall. The rest runs clear by itself.
const NOTES := [0, 2, 4, 7, 9, 12]

var _paints: Array[ShaderMaterial] = []  ## All that know whether it is day.
var _water := ShaderMaterial.new()
var _tiles := ShaderMaterial.new()
var _steam := ShaderMaterial.new()
var _frog: Node3D
var _tap: Node3D
var _tin: Node3D
var _tin_water: Node3D
var _stream: MeshInstance3D
var _mask: Image
var _mask_seen: ImageTexture
var _cleared := 0.0
var _wiping := false  ## The view is close and a finger wipes.
var _fogged := 0.0
var _fog_to := 0.0
var _turned := 1.0
var _runs := false  ## The tap.
var _grown := 0.0
var _gone := 0.0
var _level := 0.0
var _spin := 0.0
var _beam := 1.0
var _side := 0  ## The picture that is up, or 0 for the plain side.
var _rings := []
var _sits := false
var _sits_t := 0.0
var _day := 1.0
var _pressed := Vector2.INF
var _wiped_at := Vector2.INF
var _squeak := 0.0
var _idle := 0.0
var _asked_to_wipe := false


func build() -> void:
	seen_as = "bath"
	words = game.words.bath


func begin() -> void:
	_run += 1
	if _told() == 3:  # The game was closed in here.
		count_told("told:bath")


func _told() -> int:
	return clampi(int(kept().get("told", 0)), 0, 3)


## In the main story there is no hot water until the copper has been lit again, and so nothing to be seen on the tiles.
func _is_cold() -> bool:
	return Story.on and not game.sim.seen("told:bath") and not StoryJobs.is_done(game.sim, "wash")


func _greeting(first: bool) -> String:
	return super(first) if not _is_cold() else words.cold.first if first else words.cold.water


func _has_bath() -> bool:
	return bool(kept().get("bath", false))


# --- Making it --------------------------------------------------------------------------------------------------------


func _make() -> void:
	_root = Node3D.new()
	_root.name = "bath_house"
	game.add_child(_root)
	var look: Look = game.look
	_paints.clear()
	_rings.clear()
	var dome := MeshKit.new(161)
	BathModels.walls(dome)
	var floor_ := MeshKit.new(162)
	BathModels.ground(floor_)
	var both: Shader = load("res://look/shaders/bath_house.gdshader")
	var one_side := Shader.new()  # The near wall is not drawn, or nobody could look in.
	one_side.code = both.code.replace("cull_disabled", "cull_front")
	for which in 2:
		var paint := ShaderMaterial.new()
		paint.shader = both if which else one_side
		paint.set_shader_parameter("soft_edge", 1.0 - which)
		_plain(floor_.mesh() if which else dome.mesh(), paint)
	_water.shader = load("res://look/shaders/bath_water.gdshader")
	_plain(BathModels.water(), _water)
	_tiles.shader = load("res://look/shaders/bath_tiles.gdshader")
	_plain(BathModels.picture(), _tiles)
	_steam.shader = load("res://look/shaders/bath_steam.gdshader")
	_plain(BathModels.steam(), _steam).sorting_offset = 4.0
	_plain(BathModels.beam(), _steam).sorting_offset = 3.0
	var m := MeshKit.new(163)
	BathModels.things(m)
	look.put(m, _root, Vector3.ZERO, false)
	var f := MeshKit.new(151)
	FrogModels.frog(f)
	_frog = look.put(f, _root, BathModels.FROG + Vector3(0, 0, 0.14), false)
	_frog.scale = Vector3.ONE * 0.72
	var t := MeshKit.new(164)
	BathModels.tap(t)
	_tap = look.put(t, _root, BathModels.TAP, false)
	_tin = null
	_tin_water = null
	if not _has_bath():
		var b := MeshKit.new(165)
		BathModels.tin(b, 1.35)
		_tin = look.put(b, _root, BathModels.TIN, false)
		var w := MeshKit.new(166)
		BathModels.tin_water(w, 1.35)
		_tin_water = look.put(w, _tin, Vector3.ZERO, false)
	_stream = MeshInstance3D.new()
	var spout := ShaderMaterial.new()
	spout.shader = load("res://look/shaders/stream.gdshader")
	_stream.material_override = spout
	_stream.mesh = game.pastimes.named("frogs")._arc(_mouth(), BathModels.TIN + Vector3(0, 0.36, 0.05))
	_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_stream)
	_mask = Image.create(MASK.x, MASK.y, false, Image.FORMAT_L8)
	_mask_seen = ImageTexture.create_from_image(_mask)
	_tiles.set_shader_parameter("wiped", _mask_seen)
	for paint: ShaderMaterial in _paints + [_water, _tiles, _steam]:
		paint.set_shader_parameter("day", _day)
	_side = _told()
	_turned = 1.0
	_show_sides(_side, _side)
	_level = 0.35 if _side > 0 else 0.0
	_fogged = 0.0
	_fog_to = 0.0
	_grown = 0.0
	_gone = 0.0
	_runs = false


func _mouth() -> Vector3:
	return BathModels.FROG + Vector3(0, 0, 0.14) + FrogModels.MOUTH * 0.72


func _show_sides(from: int, to: int) -> void:
	for each: Array in [["shown", from], ["coming", to]]:
		_tiles.set_shader_parameter(each[0], load("res://look/tex/bath/bath_%d.png" % maxi(each[1], 1)))
		_tiles.set_shader_parameter(each[0] + "_plain", float(each[1] == 0))


func _plain(mesh: Mesh, paint: ShaderMaterial) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)
	if paint not in _paints:
		_paints.append(paint)
	return node


# --- In and out ---------------------------------------------------------------------------------------------------------


func began() -> void:
	_day = 0.0 if game.light_now() in ["dusk", "night"] else 1.0
	_make()
	_root.global_transform = game.shore.global_transform.translated(Vector3(0, UP, 0))
	game.look.show_outside(false)
	game.weather.visible = false
	game.view.environment.background_color = Color("04100e")
	game.person.reparent(_root, false)
	game.person.visible = true
	game.walker.enter(BathModels.ENTRY, BathModels.at, BathModels.can_walk)
	game.person.rotation.y = 0.9
	_busy = false
	_wiping = false
	_sits = false
	_idle = 0.0
	_look(VIEW, Vector3(0, 0.9, -0.4))
	game.view.cut()


func _look(how: Dictionary, at: Vector3) -> void:
	look_from = how.duplicate()
	look_from.at = _root.global_transform * at


func _back_from_something() -> bool:
	if _wiping:  # First back from the wall.
		_step_back()
		return true
	return false


func _count() -> void:
	if _told() == 3:
		count_told("told:bath", game.words.nipper.bath)


func _let_go() -> void:
	_wiping = false
	_sits = false


func _step_out(_shore: Shore) -> void:
	game.pastimes.named("frogs").out_of_the_door()


func _forget() -> void:
	_tin = null
	_tin_water = null
	_stream = null


# --- Every frame --------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on or not is_instance_valid(_root):
		return
	var sent := PackedVector4Array()
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i].t += dt
		if _rings[i].t > 3.4:
			_rings.remove_at(i)
	for r: Dictionary in _rings.slice(-6):
		sent.append(Vector4(r.at.x, r.at.y, r.t * 1.5, r.strong * smoothstep(1.0, 0.3, r.t / 3.4) * smoothstep(0.0, 0.1, r.t)))
	sent.resize(6)
	_water.set_shader_parameter("rings", sent)
	_fogged = move_toward(_fogged, _fog_to, dt / (2.4 if _fog_to > _fogged else 1.6))
	_tiles.set_shader_parameter("steam", _fogged)
	_tiles.set_shader_parameter("turned", _turned)
	_steam.set_shader_parameter("amount", 0.03 if _is_cold() else 0.30 + 0.45 * _fogged * (0.2 if _wiping else 1.0))
	_beam = move_toward(_beam, 0.15 if _wiping else 1.0, dt * 0.8)  # Out of the way of the pictures.
	_steam.set_shader_parameter("beam", _beam)
	_step_water(dt)
	_spin = move_toward(_spin, 0.0, dt)
	_tap.rotation.z += dt * 5.0 * smoothstep(0.0, 0.4, _spin) * (1.0 if _runs else -1.0)
	_squeak -= dt
	if _wiping and _fogged > 0.9 and _cleared < ENOUGH and not _busy:
		_idle += dt
		if _idle > 5.0 and not _asked_to_wipe:
			_asked_to_wipe = true
			say(words.wipe, 5.0)
	if _sits:
		_sits_t += dt
		if game.walker.is_seated() and game.walker._hop.is_empty():
			game.person.position.y = SEAT.y + 0.02 * sin(_sits_t * 1.1)
		elif not game.walker.is_seated() and _sits_t > 0.5:
			_sits = false
			_look(VIEW, Vector3(0, 0.9, -0.4))


func _step_water(dt: float) -> void:
	var paint := _stream.material_override as ShaderMaterial
	if _runs:
		_gone = 0.0
		_grown = minf(1.0, _grown + dt / 0.5)
		game.sound.keep("river", 0.30)
		if _grown >= 1.0:
			_level = minf(1.0, _level + dt / 5.0)
	elif _grown > 0.0:
		_gone = minf(1.0, _gone + dt / 0.5)
		if _gone >= 1.0:
			_grown = 0.0
	paint.set_shader_parameter("grown", _grown)
	paint.set_shader_parameter("gone", _gone)
	_stream.visible = _grown > 0.0
	if _tin_water:
		_tin_water.position.y = lerpf(0.13, 0.47, _level)
		_tin_water.scale = Vector3.ONE * lerpf(0.90, 1.0, _level)
		_tin_water.visible = _level > 0.0


## By lamplight at night, and by the hole in the roof all day.
func hour() -> float:
	return 0.5 if _day < 0.5 else 10.0


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if is_instance_valid(_root):
		for p: Vector3 in BathModels.LAMPS + [Vector3(0, 2.2, 2.6)]:
			var at: Vector3 = _root.global_transform * p
			out.append(Vector4(at.x, at.y, at.z, 1.0))
	return out


func _ring(at: Vector3, strong: float) -> void:
	_rings.append({"at": Vector2(at.x, at.z), "t": 0.0, "strong": strong})


# --- Touches ----------------------------------------------------------------------------------------------------------


## Along the steamed-up tiles.
func trail() -> Dictionary:
	if not _wiping or _busy or _fogged < 0.9 or _cleared >= ENOUGH:
		return {}
	var path := PackedVector2Array()
	for i in 21:
		path.append(game.view.unproject_position(_root.global_transform * (BathModels.WALL + Vector3(BathModels.PICTURE.x * (0.6 * i / 20.0 - 0.3), BathModels.PICTURE.y * 0.12 * sin(i / 20.0 * TAU), 0))))
	return {"id": "bath", "path": path, "any": true}


func next_step() -> Dictionary:
	if _busy or _is_cold() or _told() >= 3:
		return {}
	if _wiping:
		return step_of("wipe") if _fogged > 0.9 and _cleared < ENOUGH else {}
	return step_of("tap", Callable(), {"after": 6.0})


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if _wiping:
			_wipe(event.position)
		elif _pressed.is_finite() and event.position.distance_to(_pressed) > 26.0:
			_pressed = event.position
			_touch_water(event.position, 0.5)
		return
	if event.pressed:
		_pressed = event.position
		_wiped_at = Vector2.INF
		if _wiping:
			_wipe(event.position)
		return
	var was := _pressed
	_pressed = Vector2.INF
	if _wiping:
		if _fog_to == 0.0 and not _busy and was.is_finite() and not event.canceled and event.position.distance_to(was) < 16.0:
			_step_back()
		return
	if event.canceled or not was.is_finite() or event.position.distance_to(was) > 16.0:
		return
	_tap_at(event.position)


func _ray(at: Vector2) -> Array:
	var inv := _root.global_transform.affine_inverse()
	return [inv * game.view.project_ray_origin(at), inv.basis * game.view.project_ray_normal(at)]


func _under(at: Vector2, height: float) -> Vector3:
	var ray := _ray(at)
	if ray[1].y > -0.01:
		return Vector3.INF
	return ray[0] + ray[1] * ((height - ray[0].y) / ray[1].y)


## Where on the picture wall a finger is, from 0 to 1 both ways and down from the top. Outside of that it missed.
func _on_wall(at: Vector2) -> Vector2:
	var ray := _ray(at)
	if ray[1].z > -0.01:
		return Vector2.INF
	var hit: Vector3 = ray[0] + ray[1] * ((BathModels.WALL.z - ray[0].z) / ray[1].z) - BathModels.WALL
	return Vector2(hit.x / BathModels.PICTURE.x + 0.5, 0.5 - hit.y / BathModels.PICTURE.y)


func _tap_at(at: Vector2) -> void:
	if _busy:
		return
	var here := _root.global_transform
	if game.screen_gap(here * (BathModels.DOOR + Vector3(0, 0.95, 0)), at) < game.REACH * 1.3:
		game.walker.go([BathModels.ENTRY] as Array[Vector2i], false, back)
		return
	if minf(game.screen_gap(here * BathModels.TAP, at), game.screen_gap(here * (BathModels.FROG + Vector3(0, 0.35, 0.2)), at)) < game.REACH * 1.2:
		_to_the_tap(_turn_tap)
		return
	if _tin and game.screen_gap(here * (BathModels.TIN + Vector3(0, 0.3, 0.1)), at) < game.REACH * 1.5:
		_to_the_tap(_ask if _told() == 3 else _turn_tap)
		return
	if game.screen_gap(here * (game.person.position + Vector3(0, 0.7, 0)), at) < 26.0:
		game.sound.play("tap")
		game.person.play("wave")
		return
	var wall := _on_wall(at)
	if Rect2(0, 0, 1, 1).has_point(wall):
		_touch_wall(wall)
		return
	if _touch_water(at, 0.8):
		if _is_cold():
			say(words.cold.water, 4.0)
		elif not _sits and not game.walker.is_walking():
			_get_in()
		return
	var hit := _under(at, 0.0)
	if hit.is_finite() and hit.z < 5.0:
		var best := Vector2i(-99, 0)
		var least := 1.7
		for x in range(-3, 4):
			for y in range(-3, 4):
				var t := Vector2i(x, y)
				var gap := Vector2(x - hit.x, y - hit.z).length()
				if gap < least and BathModels.can_walk(t):
					least = gap
					best = t
		if best.x > -99:
			game.sound.play("step")
			game.walker.go([best] as Array[Vector2i], false)


func _to_the_tap(then: Callable) -> void:
	var run := _run
	game.walker.go([BathModels.BY_TAP] as Array[Vector2i], false, func() -> void:
		if run == _run and on and not _busy:
			game.person.rotation.y = PI
			then.call())


## Dry tiles rattle under a finger. They are loose.
func _touch_wall(at: Vector2) -> void:
	if _fog_to == 1.0:  # Still steamed up: on with the wiping.
		_wiping = true
		_look(NEAR, BathModels.WALL + Vector3(0, -0.35, 0))
		return
	if _side > 0 and _told() > 0:
		say(words.pictures[_side - 1], 7.0)
		sound("clink", 0.4, 1.3)
		return
	sound("clink", 0.5, randf_range(0.9, 1.2))
	game.buzz(0.12)
	say(words.dry, 5.0)


func _touch_water(at: Vector2, strong: float) -> bool:
	var hit := _under(at, BathModels.WATER)
	if not hit.is_finite() or not BathModels.in_bath(hit.x, hit.z, -0.03):
		return false
	_ring(hit, strong)
	sound("drip", 0.6 * strong + 0.15, randf_range(0.95, 1.2))
	game.buzz(0.1 * strong)
	return true


# --- The tap ------------------------------------------------------------------------------------------------------------


func _turn_tap() -> void:
	if _busy:
		return
	_busy = true
	var run := _run
	game.person.action = "pat"
	game.person.strike = 1.0
	_spin = 1.0
	_runs = true
	game.hud.hush()
	sound("creak", 0.5, 1.4)
	game.buzz(0.2)
	await pause(0.45)
	if run != _run:
		return
	if game.person.action == "pat":
		game.person.action = ""
	sound("bubble", 0.7, 0.6)
	await pause(0.8)
	if run != _run:
		return
	if _is_cold():
		say(words.cold.tap, 5.0)
		Story.saw(game.sim, "told:bath")
		await pause(2.5)
		if run == _run:
			_runs = false
			_spin = 0.6
			_busy = false
		return
	if _told() == 0:
		say(words.hot, 4.0)
	_mask.fill(Color.BLACK)
	_mask_seen.update(_mask)
	_cleared = 0.0
	_idle = 0.0
	_fog_to = 1.0
	_wiping = true
	_look(NEAR, BathModels.WALL + Vector3(0, -0.35, 0))
	await pause(1.6)
	if run != _run:
		return
	var next := _told() + 1 if _told() < 3 else _side % 3 + 1
	_show_sides(_side, next)
	_side = next
	_turned = 0.0
	var turning := create_tween()
	turning.tween_method(func(k: float) -> void:
		if run == _run:
			_turned = k, 0.0, 1.0, 1.0 if game.view.still else 2.6)
	for i in 12:  # They can be heard doing it.
		sound("clink", 0.10 + 0.22 * sin(i / 11.0 * PI), randf_range(1.1, 1.5))
		game.buzz(0.06)
		await pause((1.0 if game.view.still else 2.4) / 12.0)
		if run != _run:
			return
	_runs = false
	_spin = 0.6
	_busy = false


# --- Wiping -------------------------------------------------------------------------------------------------------------


func _wipe(at: Vector2) -> void:
	if _busy or _fog_to < 1.0:
		return
	var to := _on_wall(at)
	if not to.is_finite():
		return
	_idle = 0.0
	var from := _wiped_at if _wiped_at.is_finite() else to
	_wiped_at = to
	var steps := maxi(1, ceili((to - from).length() * MASK.x / 2.0))
	for i in steps + 1:
		_dab(from.lerp(to, float(i) / steps))
	_mask_seen.update(_mask)
	if _squeak <= 0.0 and from != to:
		_squeak = randf_range(0.16, 0.30)
		sound("brush", 0.35, randf_range(1.2, 1.7))
		game.sound.effect("note", pow(2.0, (NOTES[mini(int(_cleared / ENOUGH * NOTES.size()), NOTES.size() - 1)] - 5) / 12.0), 0.10)
		game.buzz(0.07)
	_cleared = _how_clear()
	if _cleared >= ENOUGH:
		_runs_clear()


func _dab(at: Vector2) -> void:
	var middle := Vector2(at.x * MASK.x, at.y * MASK.y)
	var r := BRUSH / BathModels.PICTURE.x * MASK.x
	for x in range(maxi(0, floori(middle.x - r)), mini(MASK.x, ceili(middle.x + r) + 1)):
		for y in range(maxi(0, floori(middle.y - r)), mini(MASK.y, ceili(middle.y + r) + 1)):
			var k := 1.0 - smoothstep(r * 0.62, r, Vector2(x + 0.5, y + 0.5).distance_to(middle))
			if k > _mask.get_pixel(x, y).r:
				_mask.set_pixel(x, y, Color(k, k, k))


func _how_clear() -> float:
	var clear := 0
	var all := 0
	for i in range(0, MASK.x * MASK.y, 5):
		all += 1
		clear += int(_mask.get_pixel(i % MASK.x, i / MASK.x).r > 0.5)
	return float(clear) / all


## Enough to see what it is. The rest runs down the wall by itself.
func _runs_clear() -> void:
	_busy = true
	_fog_to = 0.0
	var run := _run
	sound("water", 0.4, 1.2)
	game.sound.play("found")
	game.buzz(0.3)
	await pause(1.1)
	if run != _run:
		return
	var first := _side > _told()
	kept().told = maxi(_told(), _side)
	game.sim.dirty = true
	if first:
		game.save()
	say(words.pictures[_side - 1], 7.5)
	_busy = false
	await pause(9.0)
	if run != _run or not _wiping or _fog_to > 0.0:
		return
	_step_back()
	if first:
		await pause(1.0)
		if run == _run and not _busy:
			say(words.more if _told() < 3 else words.done, 5.5)


func _step_back() -> void:
	_wiping = false
	_look(VIEW, Vector3(0, 0.9, -0.4))


# --- The tin bath ---------------------------------------------------------------------------------------------------------


func _ask() -> void:
	game.hud.open_choice(words.ask, [[words.take, _take], [words.run, func() -> void:
		game.hud.close()
		_turn_tap()], [words.leave, game.hud.close]])


func _take() -> void:
	game.hud.close()
	if not on or _tin == null or _has_bath():
		return
	kept().bath = true
	game.sim.state.bag.stored_items.append({"id": "tin_bath", "from_place": "green_pool", "skin": null})
	game.sim.dirty = true
	game.save()
	sound("place_metal", 0.6, 0.8)
	var tin := _tin
	_tin = null
	_tin_water = null
	game.into_satchel(tin, tin.hide)
	game.hud.got(words.got)
	var run := _run
	await pause(1.2)
	if run == _run:
		say(words.taken, 6.0)


# --- The warm one -----------------------------------------------------------------------------------------------------------


func _get_in() -> void:
	var ends: Array[Vector2i] = []
	for t: Vector2i in [Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1)]:
		if BathModels.can_walk(t):
			ends.append(t)
	var run := _run
	game.walker.go(ends, false, func() -> void:
		if run != _run or not on or _busy:
			return
		game.walker.take_seat(Transform3D(Basis(Vector3.UP, 0.0), SEAT), "sit")
		_sits = true
		_sits_t = 0.0
		for i in 2:
			_ring(SEAT, 1.2 - 0.4 * i)
		sound("splash", 0.7, 1.1)
		game.buzz(0.3)
		_look(SITTING, Vector3(0, 0.8, -0.2))
		await pause(2.2)
		if run == _run and _sits:
			say(words.sit if not game.sim.seen("told:bath_sit") else words.sit_again, 5.0)
			game.sim.mark_seen("told:bath_sit"))
