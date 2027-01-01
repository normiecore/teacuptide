extends Pastime
## Up on one of the small shells at the bay (play/bank_shells.gd): walking about on it, planting, watering and digging up.
## The first thing planted makes it the one they raise (core/raising.gd). It is begun from the page about that shell.

const ENTRY := Vector2i(2, 4)  ## Where somebody stands who has just climbed up.
const LOOKS := {"yaw": -0.45, "pitch": 0.62, "distance": 15.0, "fov": 46.0, "lift": 0.6}
const REACH := [0.6, 2.2, 0.15, 1.3, 0.0]
const SLIP := 12.0  ## Points a finger may move and still be a touch.
const AGAIN := 5.0  ## Seconds between one look at what has grown and the next.

var n := 0  ## Which shell.
var _at := ENTRY  ## The square that is meant: where they stand, or the plant they stand beside.
var _pressed := Vector2.INF
var _turns := false
var _look_in := 0.0


func climb(which: int) -> void:
	if game.mode != game.Mode.SHORE or not game.bank_shells.shells.has(which):
		return
	n = which
	game.view.blink()
	start()


func _shell() -> LoneShell:
	return game.bank_shells.shells.get(n)


func began() -> void:
	_at = ENTRY
	_pressed = Vector2.INF
	game.person.reparent(_shell().home, false)
	game.walker.enter(ENTRY, _shell().home.tile_middle, func(t: Vector2i) -> bool: return Raising.has_ground(game.sim, n, t))
	game.view.turn = 0.0
	game.view.tilt = 0.0
	game.view.frame(LOOKS, REACH)
	game.view.cut()
	game.sound.play("step")


func ended() -> void:
	game.view.blink()
	game.person.action = ""
	if game.shore == null:
		return
	game.person.reparent(game.shore, false)
	game.walker.enter(Bay.before(n), game.shore.at, game.shore.can_walk)


func way_out() -> String:
	return game.words.bay.down


func aims(dt: float) -> bool:
	game.view.follow(dt, _shell().home.global_rotation.y, game.person.global_position + Vector3(0, 0.9, 0))
	return true


func step(dt: float) -> void:
	if not on:
		return
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = AGAIN
		game.bank_shells.show_plants(n)


# --- Touches ----------------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if not _turns and _pressed != Vector2.INF and event.position.distance_to(_pressed) > SLIP:
			_turns = true
		if _turns:
			game.view.spin(event.relative)
	elif event.pressed:
		_pressed = event.position
		_turns = false
	else:
		if not _turns and not event.canceled and _pressed != Vector2.INF:
			_tap(event.position)
		_pressed = Vector2.INF


func _tap(at: Vector2) -> void:
	if game.bank_shells.visitors.tap(at):
		return
	var tile: Variant = _shell().home.tile_under(game.view.project_ray_origin(at), game.view.project_ray_normal(at))
	if tile == null or not Raising.has_ground(game.sim, n, tile):
		return
	game.sound.play("step")
	var there := not Raising.plant_on(game.sim, n, tile).is_empty()
	game.walker.go([tile] as Array[Vector2i], there, func() -> void:
		if not on:
			return
		_at = tile
		if there and Raising.water(game.sim, n, tile, game.clock.now()):
			game.beds.busy_with("water", "water")
			_changed())


func next_step() -> Dictionary:
	if game.walker.is_walking():
		return {}
	if Raising.has_gift(game.sim, n, _at, game.clock.now()):
		return {"say": game.words.wild.pick, "do": _pick}
	if Raising.plants(game.sim, n).has(Raising.square(_at)):
		return {}
	return {"say": game.words.wild.plant, "do": _choose}


func also() -> Dictionary:
	if game.walker.is_walking() or Raising.plant_on(game.sim, n, _at).is_empty():
		return {}
	return {"say": game.words.wild.dig, "do": _dig}


# --- Planting ---------------------------------------------------------------------------------------------------------


func _could() -> Array:
	var out := []
	for id: String in game.content.plants:
		if Raising.can_plant(game.sim, n, _at, id):
			if int(game.sim.state.bag.seeds.get(id, 0)) > 0:
				out.append(["seed", id])
			if MakeSpace.potted(game.sim, id) > 0:
				out.append(["potted", id])
	return out


func _choose() -> void:
	game.sound.play("tap")
	if Raising.is_full(game.sim, n):
		game.hud.say(game.words.bay["full_all" if Raising.is_full(game.sim) else "full"], 5.0)
	elif _could().is_empty():
		game.hud.say(game.words.bay.no_seeds, 5.0)
	else:
		game.satchel.open("raise")


## What could go in there, laid out in the satchel (play/satchel.gd).
func fill(_cloth: Cloth) -> void:
	for each: Array in _could():
		if each[0] == "seed":
			game.satchel.add_seed(each[1])
		else:
			game.satchel.add_potted(each[1])


func act(thing: Dictionary) -> void:
	game.hud.cloth.open = false
	game.hud.hush()
	var was := Raising.mine(game.sim)
	if not on or not Raising.plant(game.sim, n, _at, thing.kind, thing.id, game.clock.now()):
		return
	game.beds.busy_with("sow", "scoop")
	_changed()
	if was != n:
		game.hud.say(game.words.bay["chosen" if was == 0 else "instead"].format({"shell": Shell.NEWER[n].name}), 7.0)


func _pick() -> void:
	var got := Raising.pick(game.sim, n, _at, game.clock.now())
	if got.is_empty():
		return
	game.beds.busy_with("sow", "pick")
	game.hud.got(Sayings.capital(game.content.plants[got.gift].gift) + (", and a " + Cuttings.seed_word(got.gift) if got.seed else ""))
	_changed()


func _dig() -> void:
	var p := Raising.plant_on(game.sim, n, _at)
	if p.is_empty() or not Raising.dig_up(game.sim, n, _at, game.clock.now()):
		return
	game.beds.busy_with("sow", "scoop")
	game.hud.got(game.content.name_of(p.id))
	_changed()


func _changed() -> void:
	game.bank_shells.show_plants(n)
	game.save()
