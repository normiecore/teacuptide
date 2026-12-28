class_name Chill
extends Node
## Cold places: the iceberg, and Washing Cove at night. Somebody who is not warm hugs themselves and hops now and then,
## and that is all it costs them. Somebody who is warm finds one thing more, and can sit with the seal.

const SIT_AT := Vector3(0.0, -0.26, -0.18)

var game: Node
var _hug := 5.0
var _hugging := 0.0
var _breath: Array[MeshInstance3D] = []
var _breath_t := 2.0
var _shown_for := ""
var _shown_warm := false
var _sat := 0.0
var _lights := MeshInstance3D.new()
var _shine := 0.0  ## How bright the lights in the sky are, 0 to 1.
var _flare := 0.0  ## A little more for a moment, when the ice has been answered.
var _sings := 9.0  ## Seconds until the ice sings again.

const SONG := [[0, 7, 12, 16], [0, 4, 7, 14], [-5, 2, 7, 11], [0, 7, 9, 16]]  ## Slow, and never the same twice running.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	for i in 4:
		var m := MeshKit.new(20 + i)
		m.ball(Vector3.ZERO, 0.07, Color("f6fbfb"), 7, 5, 0.1)
		_breath.append(game.look.put(m, game, Vector3.ZERO, false))
		_breath[-1].visible = false
	_lights.mesh = IceModels.lights()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/ice_lights.gdshader")
	_lights.material_override = paint
	_lights.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	game.look.set_far(_lights)
	_lights.visible = false
	game.add_child(_lights)


func berg() -> Iceberg:
	return game.shore.berg if game.shore else null


func on_ice() -> bool:
	return berg() != null and Iceberg.has(game.walker.tile)


func is_warm() -> bool:
	return game.sim.is_warm(game.clock.now())


## Whether where the player stands is cold: on the ice, inside the caves, or in the wind at night by their own clock.
func here() -> bool:
	return game.shore != null and (on_ice() or game.shore.place in Berg.WINDY and game.sim.by_night or game.shore.place == "sounding_caves" and game.walker.tile.y < 8)


## Grounds the iceberg at whichever beach the rules say, and takes it away again.
func place() -> void:
	for id: String in game.ashore.shores:
		var shore: Shore = game.ashore.shores[id]
		if Berg.is_at(game.sim, id) and shore.berg == null:
			shore.berg = Iceberg.new()
			shore.add_child(shore.berg)
			shore.berg.build(game.look)
			_shown_for = ""
			shore.set_far(game.shore != shore)
		elif not Berg.is_at(game.sim, id) and shore.berg:
			shore.berg.queue_free()
			shore.berg = null
	var state := _shown(is_warm())
	if state != _shown_for:
		_shown_for = state
		_shown_warm = is_warm()
		for shore: Shore in game.ashore.shores.values():
			if shore.berg:
				shore.berg.show_finds(game.sim, is_warm())
				shore.berg.furnish(Berg.guests(game.sim) > 0, Berg.guests(game.sim) > 1)
				BroughtPlants.show(shore, game.sim)
				shore.set_far(game.shore != shore)


## What the finds and the seats on the ice are laid out by.
func _shown(warm: bool) -> String:
	return "%s %s %s %s" % [game.sim.state.berg, warm, game.shore != null, Berg.guests(game.sim)]


func step(dt: float) -> void:
	var near: bool = Berg.is_near(game.sim)
	var cold := here()
	game.look.chill = move_toward(game.look.chill, 1.0 if near or cold else 0.0, dt * 0.25)
	game.home.show_frost(near)
	for shore: Shore in game.ashore.shores.values():
		if shore.berg and shore.visible:
			shore.berg.animate(game.time(), dt, game.person.position if game.shore == shore else Vector3(99, 0, 99), _sat > 2.0)
	_step_breath(dt, near or cold)
	_step_night(dt, near)
	game.sim.out_on_ice = on_ice()
	game.sim.on_ice = game.sim.out_on_ice and not game.walker.is_walking()
	if game.sim.on_ice and (not game.sim.seen("ice") or game.sim.state.berg.get("waits", false)):
		Berg.stood(game.sim, game.clock.now())
	if game.sim.state.berg.get("waits", false) and not near and not game.sim.state.berg.get("said_in", true) and game.mode == game.Mode.HOME and not game.hud.is_open() and game.travel.untouched > 1.5:
		game.sim.state.berg.said_in = true  # It has come in where the flag is, and the crab is elsewhere.
		game.sim.dirty = true
		game.nipper.later(game.words.nipper.ice_in)
	if near and not game.sim.state.berg.get("told", true) and game.mode == game.Mode.HOME and not game.hud.is_open() and game.travel.untouched > 1.5:
		game.sim.state.berg.told = true  # Said once for each one that comes.
		game.sim.dirty = true
		game.nipper.later(game.words.nipper.berg)
		game.nipper.knows("berg")
		game.turn_towards(game.ashore.land().transform * Iceberg.MIDDLE)
	var person: PersonModel = game.person
	if person.action == "floor" and on_ice():
		_sat += dt
		if _sat > 2.0 and _sat - dt <= 2.0:
			game.sound.effect("chirp", 0.55, 0.7)
			game.hud.say(game.words.ice.leans, 4.0)
			game.crabs.someone_on_the_ice()
	else:
		_sat = 0.0
	if _hugging > 0.0:
		_hugging -= dt
		if person.action == "hug" and _hugging < 0.5 and _hugging + dt >= 0.5:
			person.action = ""
			_hop()
	if not cold or game.walker.is_walking() or person.action != "" or game.hud.is_open() or is_warm():
		return
	_hug -= dt
	if _hug <= 0.0:
		_hug = randf_range(9.0, 16.0)
		_hugging = 2.4
		person.action = "hug"
		if not game.sim.seen("cold_told"):
			game.sim.mark_seen("cold_told")
			game.nipper.later(game.words.nipper.cold)


func shines() -> bool:
	return _shine > 0.5


func flare() -> void:
	_flare = 1.0


## At night there are lights in the sky over it, and now and then it sings to itself.
func _step_night(dt: float, near: bool) -> void:
	var dark: bool = game.light_now() == "night" and not game.rooms.on()
	_shine = move_toward(_shine, float(near and dark), dt / 9.0)
	_flare = move_toward(_flare, 0.0, dt / 2.5)
	_lights.visible = _shine > 0.0 and (game.mode != game.Mode.PASTIME or game.pastimes.now.id == "ice_seat")
	if _lights.visible:
		_lights.global_position = Vector3(game.view.global_position.x, -12.0, game.view.global_position.z)
		_lights.scale = Vector3(620, 330, 620)
		var paint: ShaderMaterial = _lights.material_override
		paint.set_shader_parameter("strength", smoothstep(0.0, 1.0, _shine) * (1.0 + 0.5 * _flare))
		paint.set_shader_parameter("clock", 0.0 if game.view.still else fmod(game.time(), 3600.0))
	for shore: Shore in game.ashore.shores.values():
		if shore.berg:
			shore.berg.shine(smoothstep(0.0, 1.0, _shine), 0.0 if game.view.still else fmod(game.time(), 3600.0))
	if not (near and dark and game.shore != null and game.mode in [game.Mode.SHORE, game.Mode.PASTIME]):
		return
	_sings -= dt
	if _sings <= 0.0:
		_sings = randf_range(24.0, 40.0)
		if on_ice():
			game.caption("ice")
		var tune: Array = SONG.pick_random()
		var t := create_tween()
		for i in tune.size():
			t.tween_callback(game.sound.effect.bind("note", 0.5 * pow(2.0, tune[i] / 12.0), 0.26 if on_ice() else 0.13))
			t.tween_interval(1.1 + 0.4 * (i % 2))


func _hop() -> void:
	var person: PersonModel = game.person
	var from := person.position
	var t := person.create_tween()
	for i in 2:
		t.tween_method(func(k: float) -> void:
			if not game.walker.is_walking() and person.position.distance_to(from) < 0.4:
				person.position = from + Vector3(0, 0.16 * sin(k * PI), 0), 0.0, 1.0, 0.24)
		t.tween_callback(func() -> void: game.sound.effect("step", 1.1, 0.4))


func _step_breath(dt: float, cold: bool) -> void:
	_breath_t += dt / 1.5
	if _breath_t > 2.0 and cold and game.mode in [game.Mode.HOME, game.Mode.SHORE] and game.person.action != "lie":
		_breath_t = 0.0
	for i in _breath.size():
		var t := clampf(_breath_t - i * 0.07, 0.0, 1.0)
		var node := _breath[i]
		node.visible = t > 0.0 and t < 1.0
		if node.visible:
			node.global_position = game.person.global_transform * Vector3(0.05 * sin(i * 2.0) + 0.12 * t * (i % 2), 1.12 + 0.28 * t, 0.38 + 0.42 * t)
			node.scale = Vector3.ONE * maxf(0.01, sin(t * PI) * (0.6 + 0.7 * t))


# --- Touching ---------------------------------------------------------------------------------------------------------


## How far a touch is from the nearest thing lying on the ice, the seal among them.
func gap_to_find(at: Vector2) -> float:
	var best := INF
	if berg():
		best = game.screen_gap(berg().seal.global_position + Vector3(0, 0.25, 0), at)
		for i: int in Berg.lying(game.sim, is_warm()):
			best = minf(best, game.screen_gap(berg().finds[i].global_position + Vector3(0, 0.15, 0), at))
	return best


## A touch on the ice or something on it. Returns whether that is what it was.
func tap(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	if berg() == null:
		return false
	var best: float = game.REACH
	var pick := -1
	for i: int in Berg.lying(game.sim, is_warm()):
		var gap: float = game.screen_gap(berg().finds[i].global_position + Vector3(0, 0.15, 0), at)
		if gap < best:
			best = gap
			pick = i
	if pick >= 0:
		game.walker.go([Iceberg.FINDS[pick % Iceberg.FINDS.size()]] as Array[Vector2i], true, _take.bind(pick))
		return true
	if game.screen_gap(berg().seal.global_position + Vector3(0, 0.25, 0), at) < game.REACH * 1.2:
		_visit_seal()
		return true
	var inv: Transform3D = game.shore.transform.affine_inverse()
	var hit := Iceberg.tile_under(inv * origin, inv.basis * ray)
	if hit[0] == null or game.ashore.crab_along(origin, ray) < hit[1]:
		return false
	game.sound.effect("step", 1.25, 1.0)
	game.walker.go([hit[0]] as Array[Vector2i], not Iceberg.can_walk(hit[0]))
	return true


func _take(i: int) -> void:
	game.person.action = "pick"
	await get_tree().create_timer(0.35).timeout
	if game.person.action == "pick":
		game.person.action = ""
	if berg() == null:
		return
	var node: Node3D = berg().finds[i]
	var kind := Berg.take(game.sim, i, is_warm())
	if kind == "":
		return
	_shown_for = _shown(_shown_warm)  # Whoever has only just grown warm is shown the rest in a moment.
	game.into_satchel(node, node.hide)
	game.sound.play("pick")
	game.sound.effect("note", 1.5, 0.4)
	if kind in Berg.KEEPSAKES:
		game.hud.say(game.words.keepsakes[kind], 5.0)
	elif kind.begins_with("seed:"):
		game.hud.say("%s seed, frozen in." % game.content.name_of(kind.trim_prefix("seed:")), 2.4)
	else:
		game.hud.say("A bundle of %s." % kind, 2.0)


func _visit_seal() -> void:
	game.walker.go([Iceberg.BESIDE_SEAL] as Array[Vector2i], false, func() -> void:
		game.sound.effect("chirp", 0.6, 0.8)
		if is_warm():
			game.walker.take_seat(Transform3D(Basis(Vector3.UP, 0.35), Iceberg.at(Iceberg.BESIDE_SEAL) + SIT_AT), "floor")
		else:
			game.hud.say(game.words.ice.too_cold, 4.0)
			game.person.action = "hug"
			_hugging = 2.4)
