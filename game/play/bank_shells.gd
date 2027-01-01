class_name BankShells
extends Node
## The small shells that lie on the sandbanks at the bay (core/bay.gd), one on each: touching one, hearing what its ground is
## like, and seeing the whole home on it full grown, standing where it lies. Nothing here changes the home.

const SOON := 205.0  ## Metres from the bay to the crab from where they are made ready, one each frame. They are in sight once its sand is.
const YOUNG := 1  ## The size they have there (data/shells.json).
const SINKS := 0.45  ## How deep the sand has the underside.
const LOOKS := {"yaw": -0.75, "pitch": 0.27, "distance": 84.0, "fov": 46.0, "lift": 1.0}  ## At one that is full grown.
const TURNS := [0.55, 1.6, 0.06, 1.2, 0.0]

var game: Node
var shells := {}  ## Number of the shell (data/shells.json) to the one that lies there.
var shown := 0  ## The one the home is being looked at on, or 0.
var _grown: LoneShell
var _was := {}  ## How the view was before.
var _turning := false
var _next: Array = []  ## Still to be put down, one each frame.
var _to_join: Array[LoneShell] = []
var _begun := false
var _look_in := 2.0


func _init(main: Node) -> void:
	game = main


func on() -> bool:
	return shown != 0


## Another home is on the screen.
func anew() -> void:
	_put_away()
	for n: int in shells:
		shells[n].queue_free()
	shells.clear()
	_next.clear()
	_to_join.clear()
	_begun = false


func step(dt: float) -> void:
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 2.0
		if not game.sim.seen(Bay.NEWS) and not game.sim.is_walking() and Bay.is_open(game.sim):
			game.sim.mark_seen(Bay.NEWS)
			if not game.sim.been_to(Bay.PLACE):
				game.nipper.later(game.nipper._fill(game.words.bay.news, {}))
	if on() and (game.mode != game.Mode.SHORE or game.shore == null) and not _turning:
		_put_away()
	var near: bool = Bay.is_open(game.here_sim()) and game.crab.position.distance_to(Bay.landing().origin) < SOON
	if near and not _begun:
		_begun = true
		_next = Bay.lying()
	elif near and not _next.is_empty():
		var n: int = _next.pop_front()
		shells[n] = _put(n)
	elif not _to_join.is_empty() and not _to_join[0].home.join_some():  # Or four gardens would take more to draw than the whole beach.
		_to_join.pop_front()
	for n: int in shells:
		shells[n].visible = in_sight() and not on()


func all_there() -> bool:
	return _begun and _next.is_empty()


## Whether the bay itself is drawn, and no longer the humps that stand for it from afar.
func in_sight() -> bool:
	return all_there() and game.ashore.shores[Bay.PLACE].visible


func _put(n: int) -> LoneShell:
	var one := LoneShell.new()
	game.look.stage.add_child(one)
	var large := _size(n)
	one.build(game.look, game.content, {"nth": n, "size": large} if large < Shell.SIZES.size() else {"nth": n}, Shell.high_at(n, large).keys(), game.clock.now())
	one.set_meta("size", large)
	_lay(one, n)
	_to_join.append(one)
	show_plants.call_deferred(n)
	return one


## The one they raise is as large as it has grown, and the others are small.
func _size(n: int) -> int:
	return Raising.size(game.here_sim()) if Raising.mine(game.here_sim()) == n else YOUNG


## What has been planted on it, as it stands there now.
func show_plants(n: int) -> void:
	if not shells.has(n):
		return
	var sim: Sim = game.here_sim()
	var now: float = game.clock.now()
	var drawn: Sim = shells[n].home.sim
	drawn.state.last_seen_utc = now
	drawn.state.home.plants = []
	for at: String in Raising.plants(sim, n):
		var tile := Raising.tile_of(at)
		var p := Raising.plant_on(sim, n, tile)
		if p.is_empty() or not Raising.has_ground(sim, n, tile):
			continue
		var stage := Raising.stage(sim, p, now)
		drawn.state.home.plants.append({"id": p.id, "uid": (tile.x + 50) * 100 + tile.y + 50, "tile": [tile.x, tile.y], "planted_utc": float(p.t), "from_place": p.get("from", Bay.PLACE),
			"stage": stage, "cared_this_stage": stage >= 2 or int(p.get("cared", -1)) >= stage, "stage_ready_utc": null if stage >= 2 else now + 86400.0, "gift_ready_utc": now + 86400.0 if stage >= 2 else null})
	shells[n].home.refresh()


## On its bank, with its underside in the sand.
func _lay(one: LoneShell, n: int) -> void:
	var bank := Bay.bank_of(n)
	var low := one.body.get_aabb().position.y * CrabModel.SIZE
	one.transform = Bay.landing() * Transform3D(Basis(Vector3.UP, bank[1]), bank[0] - Vector3(0, low + SINKS, 0))


# --- Touching one ---------------------------------------------------------------------------------------------------


## Whether a touch is on one of them, with nothing nearer than `gap` metres in front of it. They walk up to it first.
func tap(origin: Vector3, ray: Vector3, gap := INF) -> bool:
	var best := gap
	var found := 0
	for n: int in shells:
		if shells[n].visible:
			var far: float = Ashore.along([shells[n].body] as Array[MeshInstance3D], origin, ray)
			if far < best:
				best = far
				found = n
	if found == 0:
		return false
	game.sound.play("knock")
	var shore: Shore = game.shore
	game.walker.go([Bay.before(found)] as Array[Vector2i], false, func() -> void:
		if game.shore == shore and game.walker.tile == Bay.before(found):
			var mouth: Vector3 = shells[found].global_position - game.person.global_position
			game.person.global_rotation = Vector3(0, atan2(mouth.x, mouth.z), 0)
			ask(found))
	return true


func ask(n: int) -> void:
	var words: Dictionary = game.words.bay
	game.hud.open_choice("%s. %s %s" % [Shell.NEWER[n].name, words.ground[str(n)], how_it_fits(n)], [[words.climb, _climb.bind(n)], [words.look, show_home.bind(n)], [words.not_yet, game.hud.close]])


## How many of their gardens would stay as they are arranged (core/sharing_out.gd), for whoever has more than one.
func how_it_fits(n: int) -> String:
	var fit := SharingOut.plan(game.sim, n)
	if fit.gardens < 2:
		return ""
	return game.words.bay["fits_all" if fit.whole == fit.gardens else "fits_some"].format({"whole": fit.whole, "gardens": fit.gardens})


func _climb(n: int) -> void:
	game.hud.close()
	game.pastimes.named("raise").climb(n)


# --- The home on it ---------------------------------------------------------------------------------------------------


## The page turns, and it stands there full grown with everything from home on it.
func show_home(n: int) -> void:
	game.hud.close()
	if _turning or on() or not shells.has(n) or game.mode != game.Mode.SHORE:
		return
	_turning = true
	await game._turn_page(func() -> void:
		if game.mode != game.Mode.SHORE or not shells.has(n):
			return
		shown = n
		game.sim.mark_seen(Bay.LOOKED)
		_grown = LoneShell.new()
		game.look.stage.add_child(_grown)
		_grown.carry(game.look, Moving.preview(game.sim, n))
		_lay(_grown, n)
		_grown.home.join_now()
		_was = game.view.kept()
		game.view.frame(LOOKS.merged({"yaw": -LOOKS.yaw}, true) if Bay.bank_of(n)[1] > 0.0 else LOOKS, TURNS)  # Never with the crab in front.
		game.person.visible = false
		game.hud.show_dial(false)
		game.hud.looking = true
		game.hud.show_satchel(false)
		game.view.cut())
	_turning = false
	if on():
		game.hud.say(game.words.bay.looking, 3600.0)  # Until they touch: it is what says how to go back.


## Where the view goes while the home is looked at.
func aim(dt: float) -> void:
	game.view.follow(dt, _grown.global_rotation.y, _grown.global_transform * Vector3(0, 6.0, -10.0))


## Any touch brings back the beach.
func tapped() -> void:
	var n := shown
	game.view.blink()
	_put_away()
	ask(n)


func _put_away() -> void:
	if not on():
		return
	shown = 0
	game.hud.looking = false
	game.hud.hush()
	_grown.queue_free()
	_grown = null
	game.person.visible = true
	if game.mode == game.Mode.SHORE:
		game.view.unframe(game.ashore.shot(), _was)
		game.hud.show_dial(true)
		game.hud.show_satchel(true)
