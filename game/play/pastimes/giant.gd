extends Pastime
## Somebody a metre long or more doesn't go in any bucket. They can be carried home in both arms, wrapped in wet weed so that
## they come to no harm, one at a time and slowly. While the player does something else they lie beside them. A touch on them
## ashore offers to put them back in the water. At home there is a moment at the old barnacle, and then they go down it, to
## live in the crab's shell. However it ends, nobody is lost. Who it is, is in core/fishing.gd, in `giant`.

const IN_ARMS := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0.66, 0.35))  ## In the space of the player's own person.
const WAITS := 1.0  ## Seconds at home before they are taken to the barnacle.
const GOES := 1.3  ## And on the way down it.
const EDGE := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-3.32, 9.68, 3.05))  ## Where they stand with it, on the edge of the grass over the barnacle,
const STANDS := [Vector2i(0, 3), Vector2i(0, 2), Vector2i(0, 4), Vector2i(1, 3), Vector2i(0, 5)]  ## and where they come from.

var _fish: Animal
var _shown := ""
var _arms := Armful.new()
var _down: float:  ## 1 while they lie on the ground.
	get: return _arms.down
var _home_for := 0.0
var _is_there := false
var _going := -1.0  ## Seconds since the button, or -1.
var _from := Vector3.ZERO
var _said := ""
var _long := 1.0  ## Its size.


func begin() -> void:
	_home_for = 0.0
	_drop()


func _drop() -> void:
	_arms.let_go(game.person)
	if is_instance_valid(_fish):
		_fish.queue_free()
	_fish = null
	_shown = ""


func step(dt: float) -> void:
	if _going >= 0.0:
		_go_on_down(dt)
		return
	var who := Fishing.giant(game.sim)
	var person: PersonModel = game.person
	var seen: bool = not who.is_empty() and is_instance_valid(person) and person.is_inside_tree() and not game.together.away.on()
	if not seen:
		_drop()
		return
	var key := "%s %d" % [who.id, int(who.cm)]
	if key != _shown or not is_instance_valid(_fish):
		_drop()
		_make(who)
		_shown = key
	_place(dt)
	if not on:
		_come_home(dt)


func _make(who: Dictionary) -> void:
	_fish = Animal.make(game.look, who.id)
	_long = float(who.cm) * 0.01 / FishKit.UNIT
	_fish.scale = Vector3.ONE * _long
	_fish.play("held")
	game.add_child(_fish)
	game.look.put_mesh(FishingModels.weed(), _fish, Vector3.ZERO, false)
	_arms.hold(_fish)


## In both arms, or on the ground beside them while those are wanted for something else.
func _place(dt: float) -> void:
	_fish.pace = 0.0
	_fish.step(dt)
	_arms.step(dt, game, game.person.action != "" or game.pastimes.is_on() and not on, IN_ARMS, _long, Vector2(0.6, 0.10))


# --- Back in the water ------------------------------------------------------------------------------------------------


func gap_ashore(at: Vector2) -> float:
	if game.shore == null or not is_instance_valid(_fish) or not _fish.visible or game.view.is_position_behind(_fish.global_position):
		return INF
	return game.screen_gap(_fish.global_position, at)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH:
		return false
	if game.is_sure():
		game.sound.effect("tap", 0.8, 0.8)
		game.wild.ask(game.ashore.part(), func() -> Vector3: return _fish.global_position if is_instance_valid(_fish) else Vector3.ZERO, [["back", game.words.fishing.giant_back, _to_water]])
	return true


## To the nearest place where somebody can stand at the water, and in.
func _to_water() -> void:
	var here: Vector3 = game.shore.at(game.walker.tile)
	var best := {}
	var least := INF
	for part: Shore in game.shore.parts():
		for s: Dictionary in game.pastimes.named("fishing").SPOTS.get(part.place, []):
			if s.has("with") or s.has("secret"):
				continue
			var gap: float = here.distance_to(game.shore.at(Vector2i(s.from[0], s.from[1])))
			if gap < least:
				least = gap
				best = s
	if best.is_empty():
		game.hud.say(game.words.fishing.giant_dry, 5.0)
		return
	var shore: Shore = game.shore
	game.sound.play("step")
	game.walker.go([Vector2i(best.from[0], best.from[1])] as Array[Vector2i], false, func() -> void:
		if game.shore != shore or Fishing.giant(game.sim).is_empty():
			return
		Fishing.put_giant_back(game.sim)
		sound("splash" if game.sound.has("splash") else "plop", 0.8, 0.8)
		game.hud.say(game.words.fishing.giant_gone, 5.0))


# --- At home ----------------------------------------------------------------------------------------------------------


func _come_home(dt: float) -> void:
	var calm: bool = game.shore == null and game.mode == game.Mode.HOME and not game.pastimes.is_on() and not game.hud.is_open() and not game.hud.framing and not game.quiet.resting() \
			and game._close_for <= 0.0 and not game.close.has_view() and not game.hands.busy() and not game.walker.is_walking()  # Not in the middle of anything.
	_home_for = _home_for + dt if calm else 0.0
	if _home_for < WAITS:
		return
	_home_for = 0.0
	if game.together.in_company():  # Nobody is kept waiting for it.
		_let_in()
	else:
		start()


func began() -> void:
	_going = -1.0
	_is_there = false
	var mouth: Vector3 = game.pastimes.named("sea_room").mouth()
	look_from = {"at": func() -> Vector3: return game.home.to_global(mouth.lerp(EDGE.origin, 0.5) + Vector3(0, 0.55, 0)), "yaw": -1.9, "pitch": 0.30, "distance": 7.0, "fov": 50.0, "lift": 0.0}
	var tile: Vector2i = game.free_tile_near(STANDS[0])
	for t: Vector2i in STANDS:
		if game.open_at_home(t):
			tile = t
			break
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if on:
			game.walker.take_seat(EDGE, "")
			_is_there = true)


func next_step() -> Dictionary:
	return {"say": game.words.fishing.giant_in, "do": _go_down} if _is_there and _going < 0.0 else {}


func _go_down() -> void:
	if _going >= 0.0 or not is_instance_valid(_fish):
		return
	_from = game.home.to_local(_fish.global_position)
	_let_in()  # At once, or somebody who puts the phone away now would lose it.
	_going = 0.0
	game.person.laden = false


func _let_in() -> void:
	var who := Fishing.giant_home(game.sim)
	if who.is_empty():
		return
	game.pastimes.named("sea_room").let_in(who.id, who.place, who.light)
	var said: String = game.words.fishing.giant_home.format({"name": Wildlife.all()[who.id].name, "cm": int(who.cm), "crab": game.crab_name()})
	if on:
		_said = said  # Once it is over, or it would be hushed on the way out.
	else:
		game.hud.say.call_deferred(said, 7.0)
	game.save()


## Out of their arms, over the edge of the barnacle, and down.
func _go_on_down(dt: float) -> void:
	_going += dt
	var k := clampf(_going / GOES, 0.0, 1.0) if not game.view.still else 1.0
	var mouth: Vector3 = game.pastimes.named("sea_room").mouth()
	if is_instance_valid(_fish):
		var over := mouth + Vector3(0, 0.75, 0)
		_fish.play("run")
		_fish.pace = 1.0
		_fish.step(dt)
		_fish.global_position = game.home.to_global(_from.lerp(over, smoothstep(0.0, 0.6, k)).lerp(mouth - Vector3(0, 0.3, 0), smoothstep(0.6, 1.0, k)) + Vector3(0, 0.5 * sin(minf(1.0, k / 0.6) * PI), 0))
		var small := lerpf(1.0, 0.35, smoothstep(0.55, 1.0, k)) * _long
		_fish.global_basis = game.home.global_basis.orthonormalized() * Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, lerpf(-0.6, 1.45, smoothstep(0.35, 0.75, k))) * Basis.from_scale(Vector3.ONE * small)
	if k >= 1.0:
		sound("splash" if game.sound.has("splash") else "plop", 0.8, 0.8)
		_drop()
		_going = -1.0
		if on:
			leave.call_deferred()


func ended() -> void:
	look_from = {}
	_let_in()
	if _said != "":
		game.hud.say.call_deferred(_said, 7.0)
		_said = ""
	_going = -1.0
	_drop()
	game.person.laden = false
	if game.walker.is_walking() or game.walker.is_seated():
		game.walker.stop()
