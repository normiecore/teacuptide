class_name GrowthPlay
extends Node
## The giant crab's growths as they are seen at home, once the story has brought one. What each is and when it may come is in
## core/growths.gd. A new side: the crab settles low in the water, shell buds along its edge while it is down, and it gets
## up again with the sea running off it. One of them the neighbours lift into place together with the player. And whenever there
## is new ground, those who live here go and look at it. One of the newer shells has its last growth in the same way, and there
## the new gardens come up by themselves.
##
## A growth waits until somebody is at home with their hands free, so nobody comes back and finds it done. What it changes is
## changed in one step. Whatever cuts the rest short loses nothing of it.
##
## For a scene that shows one itself: hold() keeps it from beginning by itself, and begin() is called when the scene is there.
## What it changes is saved first, in play/ledge_play.gd. Then the scene may show how it came about, on the real crab:
## show_plates() and show_side(), with a share from 0 to 1, and `low` while the crab is to lie low. Each ends with 1, also
## when it is skipped.

const CALM := 4.0  ## Seconds at home with nothing going on before one begins,
const DOWN := 3.4  ## how long the crab takes to settle,
const STAYS := 1.8  ## and how long it stays down.
const RUNS := 6.0  ## Seconds that the sea runs off it.
const LOOKS := 9.0
const LOOKS_AFTER := 7.0  ## Seconds at home before anybody goes to look at new ground.
const HELPERS := ["olive", "nell", "gardener", "baker", "bartle", "boat_child", "ines", "postie", "mapmaker", "holiday"]  ## Who comes to lift, the first first.
const MOST := 3
const AFTER := 1.8  ## Seconds between two of them on the ladder.
const COMING := 24.0  ## Seconds after which it is lifted by whoever is there.
const HASTE := 1.4
const HEAVE := 1.96  ## Seconds from one pull to the next, as the "haul" of look/models/person_model.gd has it.
const RAKES := 2.6
const FROM := Vector2i(2, 4)  ## About where the ladder ends.

var game: Node
var side := ""  ## The side being lifted.
var low := false  ## A scene has the crab lie low.
var sits := true  ## Whether it lies low while shell buds. Not where a scene shows that once the side has been chosen.
var lifts := true  ## Whether friends come up to lift one. Not where a scene shows that.
var _held := false
var _here := 0.0
var _look_in := 0.0
var _sinks := -1.0  ## Seconds since it began to settle.
var _budded := false
var _came: Array = []  ## The gardens that came with the last growth of one of the newer shells.
var _water: Node3D
var _runs := 0.0
var _looked := ""  ## The new ground they have gone to since the game was opened.
var _who: Array[Helper] = []
var _phase := ""  ## come, lift, rake, go.
var _t := 0.0
var _pulls := 0
var _my_rope: MeshInstance3D


## Somebody who has come up to help.
class Helper:
	var id := ""
	var person: PersonModel
	var climb: Climbing
	var feet: Walker
	var at := Vector2i.ZERO
	var waits := 0.0
	var is_there := false
	var is_gone := false
	var rope: MeshInstance3D


func _init(main: Node) -> void:
	game = main


## While a scene is about to show the next one, or while it shows it.
func hold(on := true) -> void:
	_held = on


## The old crust as it slides off, both plates: at 0 they lie as they did, at 1 they are gone.
func show_plates(share: float) -> void:
	game.home.ground.show_plates(share)


## The new side as it comes up: at 0 it is as it budded, at 1 it is all there.
func show_side(share: float) -> void:
	game.home.ground.show_side(share)
	if share >= 1.0 and Ledge.at(game.sim.state) != "":
		game.sim.state.ledge.since_utc = minf(float(game.sim.state.ledge.since_utc), game.clock.now() - Ledge.GROWS)
		game.sim.dirty = true


## Which side of the crab the new one is on, seen from in front of it: -1 left, 1 right, 0 if there is none. To the crab it
## is the other way round. The player has picked it, and terrace_4 lies right across the back.
func way_of_side() -> int:
	var id := Ledge.at(game.sim.state)
	return 0 if id == "" else -1 if Home._bounds(id).get_center().x < 0.0 else 1


## The new side as if it weren't there yet, and back.
func hide_side(on := true) -> void:
	game.home.ground.hide_side(on)


func step(dt: float) -> void:
	if not Growths.on():
		return
	_run_off(dt)
	if _sinks >= 0.0:
		_settle(dt)
	if side != "" or not _who.is_empty():
		_lift(dt)
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.5
	var now: float = game.clock.now()
	if game.home and is_instance_valid(game.crabs.at_home):
		game.crabs.at_home.fresh = _tiles(Growths.newest(game.sim, now))
	if _held or game.scene_view.is_on() or _sinks >= 0.0 or side != "" or game.moving_day.on or game.crab_is_moving() or not game.kin._calm():
		_here = 0.0
		return
	_here += 0.5
	if _here < CALM:
		return
	if begin():
		return
	_tell_of_crust()
	if _here > LOOKS_AFTER:
		_go_and_look(Growths.newest(game.sim, now))


# --- A new side ---------------------------------------------------------------------------------------------------------


## It settles, if there is a side to come. Also for a scene that has the view. With less movement the shell is just there.
func begin() -> bool:
	if _sinks >= 0.0 or not (Growths.is_side_due(game.sim) or Growths.is_last_due(game.sim)):
		return false
	_budded = false
	if game.less_motion() or not sits or Growths.is_side_due(game.sim) and LedgePlay.shows_ledge(game.sim):
		_bud()
		_say_why()
		return true
	_sinks = 0.0
	game.crab.settling = 1.1
	game.sound.play("rumble")
	game.buzz(0.4)
	return true


func _settle(dt: float) -> void:
	_sinks += dt
	var goes_on: bool = game.mode in [game.Mode.HOME, game.Mode.LOOKING]
	if not _budded and (_sinks > DOWN or not goes_on):
		_bud()
		game.sound.play("rumble")
		game.sound.effect("water", 0.7, 0.9)
		game.shake(0.8)
	if not goes_on:  # Whoever goes down to a beach has the crab's legs to themselves.
		_sinks = -1.0
		game.crab.settling = 0.7
		return
	if _sinks > DOWN + STAYS and _runs <= 0.0:
		_runs = RUNS
	if _sinks > DOWN + STAYS + 2.4:
		_sinks = -1.0
		game.crab.settling = 0.7
		_say_why()


## While it lies low. Whoever poses the crab at home asks.
func is_low() -> bool:
	return low or _sinks >= 0.0 and _sinks < DOWN + STAYS


func _bud() -> void:
	_budded = true
	_came = Growths.grow_last(game.sim, game.clock.now())
	if not _came.is_empty():
		game.save()
		game.home.refresh()
		for id: String in _came:
			game.home.open_terrace(id)
		return
	if Ledge.bud(game.sim, game.clock.now()):
		game.save()


func _say_why() -> void:
	if not _came.is_empty():
		game.nipper.say(game.nipper._fill(game.words.growth.comes.whole, {}), 8.0)
		return
	var comes: Dictionary = game.words.growth.comes
	var n := Growths.of_side(game.sim)
	var plain: bool = Ledge.nth(game.sim) >= Growths.BY_SIDE.size() or n == Growths.SIDE and not is_lifted()
	var which: String = comes.more if plain else comes.get("olive" if n == Growths.SIDE and "olive" in _ready_to_come().slice(0, MOST) else str(n), comes.more)
	game.nipper.say(game.nipper._fill(which, {}), 8.0)
	game.nipper.knows("new_shell")


## The sea runs off every side that has come up, in drops along its edge.
func _run_off(dt: float) -> void:
	if _runs <= 0.0:
		return
	_runs -= dt
	if not is_instance_valid(_water):
		_water = _drops()
		game.home.add_child(_water)
	for i in _water.get_child_count():
		var drop: Node3D = _water.get_child(i)
		var from: Vector3 = drop.get_meta("from")
		var k := fposmod((RUNS - _runs) * 1.3 + i * 0.618, 1.0)
		drop.position = from + Vector3(0, -3.6 * k * k, 0)
		drop.scale = Vector3.ONE * (1.0 - 0.5 * k) * minf(1.0, _runs / 2.0)
	if _runs <= 0.0:
		_water.queue_free()


func _drops() -> Node3D:
	var out := Node3D.new()
	var m := MeshKit.new(5)
	m.ball(Vector3.ZERO, Vector3(0.035, 0.09, 0.035), Color("bfe3ea"), 6, 4)
	var mesh := m.mesh()
	var sides: Array = _came if not _came.is_empty() else Ledge.sides(game.sim) if Ledge.is_budding(game.sim.state) else [Ledge.at(game.sim.state)]
	for id: String in sides:
		if id == "":
			continue
		var b := Home._bounds(id)
		for i in 14:
			var a := i * TAU / 14.0
			var drop: MeshInstance3D = game.look.put_mesh(mesh, out, Vector3.ZERO, false)
			var c := b.get_center()
			drop.set_meta("from", Vector3(c.x + cos(a) * b.size.x * 0.46, game.home.height_of(id) - 0.5, c.y + sin(a) * b.size.y * 0.46))
	return out


# --- The side that is lifted ------------------------------------------------------------------------------------------


## Whether others come to help with this one. Somebody who knows nobody yet has it grow as the others do.
func is_lifted() -> bool:
	return lifts and Growths.on() and Growths.of_side(game.sim) == Growths.SIDE and not _ready_to_come().is_empty() and not game.together.party


func _ready_to_come() -> Array:
	return HELPERS.filter(func(who: String) -> bool:
		return int(game.sim.state.people.get(who, {}).get("talks", 0)) > 0 and not game.islanders.seated.has(who) and who != Folk.caller(game.sim))


## The player has said which side. Nothing is changed until everybody has hold of it.
func lift(id: String) -> void:
	if side != "":
		return
	var ground: Array[Vector2i] = game.ledge._beside(id)
	if ground.is_empty():
		_grow(id)
		return
	side = id
	_phase = "come"
	_t = 0.0
	_pulls = 0
	var mine: Vector2i = ground[ground.size() / 2]
	var theirs := ground.filter(func(t: Vector2i) -> bool: return t != mine)
	var far := func(t: Vector2i) -> float:  # Every other square first, so that they have room to pull.
		var d := t - mine
		return d.length() + 100.0 * (absi(d.x + d.y) % 2)
	theirs.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return far.call(a) < far.call(b))
	for who: String in _ready_to_come().slice(0, mini(MOST, theirs.size())):
		var one := Helper.new()
		one.id = who
		one.person = FolkModels.today(FolkModels.make(game.look, who), who, game.sim)
		game.home.add_child(one.person)
		one.person.visible = false
		one.at = theirs[_who.size()]
		one.waits = 0.6 + _who.size() * AFTER
		_who.append(one)
	game.nipper.say(game.nipper._fill(game.words.growth.wait, {}), 5.0)
	game.walker.go([mine] as Array[Vector2i], false, func() -> void:
		if side == id and _phase in ["come", "lift"]:
			_take_hold(game.person, id))


func _lift(dt: float) -> void:
	_t += dt
	if _phase != "go" and _is_cut_short():
		_finish()
		return
	for one in _who:
		_go_on(one, dt)
	_my_rope = _hold_rope(game.person, _my_rope)
	match _phase:
		"come":
			if _who.all(func(one: Helper) -> bool: return one.is_there) or _t > COMING:
				_next("lift")
				_grow(side)
				for one in _who:
					if one.is_there:
						_take_hold(one.person, side)
		"lift":
			if int(_t / HEAVE) >= _pulls:  # Every pull can be heard, and felt a little.
				_pulls += 1
				game.sound.effect("knock", 0.55, 0.8)
				game.buzz(0.15)
			if Ledge.extent(game.sim.state, game.clock.now()) >= 1.0:
				_next("rake")
				_runs = RUNS
				game.sound.play("rumble")
				for who: PersonModel in _hands():
					who.action = "dig"
		"rake":
			if _t > RAKES:
				_lay()
				_next("go")
				for who: PersonModel in _hands():
					who.action = ""
				for one in _who:
					_send_down(one)
		"go":
			if _who.all(func(one: Helper) -> bool: return one.is_gone) or _t > 40.0:
				_clear()


func _next(phase: String) -> void:
	_phase = phase
	_t = 0.0


## Everybody who has hold of it, the player too if they are still there.
func _hands() -> Array:
	var out := _who.filter(func(one: Helper) -> bool: return one.is_there).map(func(one: Helper) -> PersonModel: return one.person)
	if game.person.action in ["haul", "dig"]:
		out.append(game.person)
	return out


func _take_hold(who: PersonModel, id: String) -> void:
	var to: Vector3 = game.home.to_local(game.ledge.middle(id)) - who.position
	who.rotation.y = atan2(to.x, to.z)
	who.action = "haul" if _phase == "lift" or who == game.person else ""


func _grow(id: String) -> void:
	if Ledge.choose(game.sim, id, game.clock.now()):
		game.save()
		game.sound.play("rumble")
		game.buzz(0.3)


func _lay() -> void:
	if Ledge.at(game.sim.state) == side and side != "":
		Ledge.give(game.sim, game.clock.now())
		game.save()
		game.sound.shimmer(3.0)


## Whatever else the player begins. What they asked for is there all the same.
func _is_cut_short() -> bool:
	return game.mode not in [game.Mode.HOME, game.Mode.LOOKING] or game.rooms.on() or game.build.on or game.hud.cloth.open or game.together.away.on() or game.crab_is_moving()


func _finish() -> void:
	if Ledge.is_budding(game.sim.state):
		_grow(side)
	if _phase == "rake":
		_lay()
	if game.person.action == "haul":
		game.person.action = ""
	_clear()


## Another home is on the screen, or all of them have gone down.
func _clear() -> void:
	for one in _who:
		if is_instance_valid(one.person):
			one.person.queue_free()
		if is_instance_valid(one.rope):
			one.rope.queue_free()
	_who.clear()
	if is_instance_valid(_my_rope):
		_my_rope.queue_free()
	_my_rope = null
	side = ""
	_phase = ""


func _go_on(one: Helper, dt: float) -> void:
	if one.is_gone or not is_instance_valid(one.person):
		one.is_gone = true
		return
	if one.waits > 0.0:
		one.waits -= dt
		if one.waits <= 0.0:
			one.person.visible = true
			one.climb = Climbing.up(one.person)
		return
	one.rope = _hold_rope(one.person, one.rope)
	if one.climb:
		if not one.climb.step(dt):
			return
		one.climb = null
		if _phase == "go":
			one.person.visible = false
			one.is_gone = true
			return
		one.feet = Walker.new(one.person)
		var from := one.person.position
		one.feet.enter(game.free_tile_near(FROM), game.home.tile_middle, game.open_at_home)
		one.person.position = from
		one.feet.pace = HASTE
		one.feet.go([one.at] as Array[Vector2i], false, func() -> void:
			one.is_there = true
			_take_hold(one.person, side))
	elif one.feet:
		one.feet.step(dt)


func _send_down(one: Helper) -> void:
	if one.feet == null:  # Still on the ladder, or not even that.
		one.is_gone = true
		one.person.visible = false
		return
	one.feet.go([game.free_tile_near(FROM)] as Array[Vector2i], false, func() -> void:
		one.feet = null
		one.climb = Climbing.down(one.person))


## From their hands over the edge to what is coming up. Returns the rope, made when it is first needed.
func _hold_rope(who: PersonModel, rope: MeshInstance3D) -> MeshInstance3D:
	if who.action != "haul" or _phase != "lift":
		if is_instance_valid(rope):
			rope.visible = false
		return rope
	if not is_instance_valid(rope):
		var m := MeshKit.new(3)
		m.tube([Vector3.ZERO, Vector3(0, 0, 1)], [0.028, 0.028], Color("c9a877"), 6, 2)
		rope = game.look.put(m, game.home)
	var b := Home._bounds(side)
	var from := who.position + who.basis * Vector3(0, 0.78, 0.22)
	var low: float = game.home.height_of(side) + 0.35 - HomeGround.LOW * (1.0 - Ledge.extent(game.sim.state, game.clock.now()))
	var to := Vector3(clampf(from.x, b.position.x + 1.0, b.end.x - 1.0), low, clampf(from.z, b.position.y + 1.0, b.end.y - 1.0))
	rope.visible = true
	rope.transform = Transform3D(Basis.looking_at(to - from, Vector3.UP, true).scaled_local(Vector3(1, 1, from.distance_to(to))), from)
	return rope


# --- The old crust ------------------------------------------------------------------------------------------------------


## Said once: on the day it comes loose, and for the top of the other shell.
func _tell_of_crust() -> void:
	var id := Growths.loose(game.sim)
	if id == "":
		return
	var n := Growths.TOP if id == Growths.SUMMIT else Growths.CRUST
	if game.sim.seen(Growths.TOLD + str(n)) or game.hud.toast_text() != "" or game.quiet.hushes():  # This is news, and comes before small talk.
		return
	game.sim.mark_seen(Growths.TOLD + str(n))
	game.home.rattle(id)
	game.sound.play("knock")
	game.nipper.say(game.nipper._fill(game.words.growth.comes[str(n)], {}), 8.0)
	game.nipper.knows("crust")


# --- Who takes to it ----------------------------------------------------------------------------------------------------


func _tiles(id: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if id != "":
		out.assign(game.sim.tiles_of(id))
	return out


## Two of the small crabs and one of the animals, once for each piece of ground. Later the small crabs wander there by themselves.
func _go_and_look(id: String) -> void:
	if id == "" or id == _looked:
		return
	_looked = id
	var tiles := _tiles(id).filter(game.open_at_home)
	if tiles.is_empty():
		return
	var near: Vector2i = tiles[tiles.size() / 2]
	game.crabs.come_and_look(near, LOOKS)
	game.kin.go_and_look(near)
