extends HomeSet
## The bath house. A touch gets in, wherever there is room, and the same button as on every seat gets out. Once it is warm it
## gives what a bath gives, and in the evening animals come and sit in it too: play/kin.gd and world/small_crabs.gd send them
## there. The rules are in core/bath_house.gd.

const DROPS := 6
const HOP := 1.5
const SOON := 0.7  ## Seconds after getting in before the warmth is felt.

var _in := -1  ## The one somebody sits in.
var _hop := 0.0  ## Seconds they may still be on the way over the rim.
var _warm_in := 0.0
var _look_again := 0.0
var _steam: MeshInstance3D
var _of := -1  ## The one it hangs over.
var _thick := 0.0
var _time := 0.0
var _drops: ArrayMesh


func new_home() -> void:
	_in = -1
	_of = -1
	_steam = null
	_look_again = 0.0


func finish() -> void:
	_in = -1


func touch(thing: Dictionary, _at: Vector2) -> bool:
	if thing.id != BathHouse.ID:
		return false
	if is_on(thing):
		_splash(thing)
	else:
		sit(thing, _got_in.bind(thing))
	return true


## Whether there is anything to put in the water, for the button beside it.
func could_salt(thing: Dictionary) -> bool:
	return BathHouse.is_one(thing) and BathHouse.at_hand(game.sim) != "" and BathHouse.is_clear(thing, game.clock.now())


func salt(thing: Dictionary) -> void:
	thing = still(thing)
	if thing.is_empty():
		return
	var what := BathHouse.put_in(game.sim, thing, game.clock.now())
	if what == "":
		return
	game.home.refresh()
	_splash(thing)
	var plant := what.trim_prefix(BathHouse.SOAP).trim_prefix(":") if what != BathHouse.SALT else ""
	if plant != "" and game.content.plants.has(plant):
		say("soap", 5.0, {"flower": str(game.content.plants[plant].name).to_lower()})
	else:
		say("salt" if what == BathHouse.SALT else "soap_plain", 5.0)
	game.save()


func _got_in(bath: Dictionary) -> void:
	_in = int(bath.uid)
	_hop = HOP
	_warm_in = SOON
	game.wash_day.enjoy(bath)
	game.wash_day.bathing(bath)
	_splash(bath)
	var built := BathHouse.built(bath)
	_once("cool" if built < BathHouse.STOVE else "warm")


## One of the animals has got in. That is news once.
func has_guests() -> void:
	if game.hud.toast_text() == "" and not game.nipper.is_talking():
		_once("guests")


func _once(key: String) -> void:
	if not game.sim.seen("bath_" + key):
		game.sim.mark_seen("bath_" + key)
		say(key, 5.0)


func _splash(bath: Dictionary) -> void:
	var node := node_of(bath)
	if node == null:
		return
	game.sound.effect("splash", 1.05, 0.8)
	game.buzz(0.2)
	game.home.pop(int(bath.uid), 0.015, false)
	var at: Vector3 = game.person.position if is_on(bath) else node.position
	_throw_up(Vector3(at.x, node.position.y + FurnitureModels.fact("WATER", BathHouse.ID), at.z))


## A few drops go up and come down again round whoever moved. They are one mesh, gone in half a second.
func _throw_up(at: Vector3) -> void:
	if _drops == null:
		var m := MeshKit.new(6)
		m.stuff = "smooth"
		for i in DROPS:
			var a := i * TAU / DROPS
			m.ball(Vector3(cos(a), 0.12 * (i % 2), sin(a)) * 0.30, Vector3(0.030, 0.042, 0.030), Color("d8f4f2"), 6, 4)
		_drops = m.mesh()
	var up: MeshInstance3D = game.look.put_mesh(_drops, game.home, at, false)
	var t := up.create_tween()
	t.tween_method(func(k: float) -> void:
		up.position = at + Vector3(0, 1.5 * k * (1.0 - k) + 0.02, 0)
		up.scale = Vector3.ONE * (0.7 + 0.8 * k), 0.0, 1.0, 0.55)
	t.tween_callback(up.queue_free)


func step(dt: float) -> void:
	_time += dt
	_look_again -= dt
	if _look_again <= 0.0:
		_look_again = 1.0
		if BathHouse.settle(game.sim, game.clock.now()):
			game.home.refresh()
		_see_to_steam()
	_drift(dt)
	if _in < 0:
		return
	var bath: Dictionary = game.sim.by_uid(_in)
	if bath.is_empty() or not is_on(bath):
		_hop -= dt
		if bath.is_empty() or _hop <= 0.0:
			_in = -1
		return
	_hop = 0.0
	if not BathHouse.is_warm(bath):
		return
	_warm_in -= dt
	if _warm_in <= 0.0:
		_warm_in = 1.0
		Kitchen.warm_up(game.sim, game.clock.now(), BathHouse.KEEPS if BathHouse.built(bath) >= BathHouse.ROOF else 1.0)


# --- Steam ------------------------------------------------------------------------------------------------------------


## Over warm water when the air is cool: early, late, in the rain, and round whoever sits in it. By day there is none, and
## nothing to draw.
func _wants_steam() -> int:
	if game.rooms.on():
		return -1
	if _in >= 0 and BathHouse.is_warm(game.sim.by_uid(_in)):
		return _in
	if game.light_now() == "day" and not game.weather.is_raining():
		return -1
	var bath := BathHouse.warm(game.sim)
	return int(bath.uid) if not bath.is_empty() else -1


func _see_to_steam() -> void:
	var wants := _wants_steam()
	if wants >= 0 and not game.home.things.has(wants):
		wants = -1
	if wants >= 0 and (not is_instance_valid(_steam) or _of != wants):
		if is_instance_valid(_steam):
			_steam.queue_free()
		_of = wants
		_thick = 0.0
		_steam = MeshInstance3D.new()
		_steam.mesh = FurnitureModels.script_for(BathHouse.ID).steam()
		_steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint := ShaderMaterial.new()
		paint.shader = load("res://look/shaders/bath_steam.gdshader")
		_steam.material_override = paint
		game.home.add_child(_steam)
	elif wants < 0:
		_of = -1


func _drift(dt: float) -> void:
	if not is_instance_valid(_steam):
		return
	var node: Node3D = game.home.things.get(_of)
	_thick = move_toward(_thick, 1.0 if node != null else 0.0, dt * 0.6)
	if _thick <= 0.0:
		_steam.queue_free()
		_steam = null
		return
	if node != null:
		_steam.position = node.position
		_steam.rotation.y = game.view.global_rotation.y - game.home.global_rotation.y
		_steam.visible = node.visible
	(_steam.material_override as ShaderMaterial).set_shader_parameter("amount", 0.32 * _thick)
	(_steam.material_override as ShaderMaterial).set_shader_parameter("day", 1.0 if game.light_now() in ["day", "dawn"] else 0.45)
