class_name MovingDay
extends Node
## The day the giant crab changes its shell, once the player has said so (play/new_shell.gd). The page goes dark, and when it
## clears the crab wears the new shell with nothing on it but its houses. Whoever the player knows comes up the ladder with
## the rest, back and forth, and the player carries what they like of a few things that lie by the ladder.
##
## Everything is already where it belongs in the home (core/moving.gd). What hasn't been carried up yet is only left out of the
## picture, so whatever cuts this short puts all of it there at once, and a game that is closed half-way has lost nothing.

const PEOPLE := ["nell", "olive", "baker", "gardener", "bartle", "postie", "boat_child", "ines", "holiday", "mapmaker"]
const ANIMALS := ["doris", "marram", "nettle", "norris", "ingrid"]  ## Those who could carry something.
const MOST_PEOPLE := 4
const MOST_ANIMALS := 2
const LOADS := Vector2i(8, 15)  ## In how many turns it is all brought up, about: three each for whoever comes.
const HASTE := 1.5
const MINE := 6  ## Things that lie by the ladder for the player.
const TAKES := 3  ## How many of them they can carry before the others have the rest.
const SHOWS := 5.0  ## Seconds the whole crab is seen first.
const LASTS := 100.0  ## Seconds. Then whatever is left is there.
const SHORT := 40.0  ## Any time after the first: fewer and larger loads, and nothing is left for the player to carry.
const FEW := Vector2i(4, 6)
const BIG := 0.75  ## Metres. Anything larger is carried smaller than it is.
const AFTER := 2.0  ## Seconds between two of them on the ladder.
const FROM := Vector2i(2, 4)  ## About where the ladder ends.

var game: Node
var on := false
var _t := 0.0
var _again := false  ## This home has moved before.
var _loads := []  ## What is still to be brought: lists of uids that stand near one another.
var _late := []  ## What goes where something of the player's still lies.
var _left := {}  ## uid of everything that isn't there yet.
var _lies := {}  ## What lies by the ladder: {uid: node}.
var _took := 0
var _mine := -1  ## What the player is carrying, and what it looks like in their arms.
var _in_arms: Node3D = null
var _who: Array[Bearer] = []
var _spots: NeighbourSpots
var _alone := 0.0
var _shown := true  ## False while the scene of it runs.


## Somebody who helps. A person walks by `feet`, an animal by the spots they all share.
class Bearer:
	var id := ""
	var person: PersonModel
	var climb: Climbing
	var feet: Walker
	var load := []
	var holds: Node3D
	var waits := 0.0
	var is_out := false


func _init(main: Node) -> void:
	game = main


func begin() -> void:
	game.hud.close()
	if on or not Moving.is_there(game.sim):
		return
	game.hud.say(game.nipper._fill(game.words.new_shell.away, {}), 3.0)
	game.sound.play("rumble")
	game.new_shell.moves = true
	await game._turn_page(_move)
	game.new_shell.moves = false
	if on and Story.on:  # What happens behind the page is a scene, and then they carry.
		_shown = false
		game.story_play.begin_scene("moving_day", func(_was_shown: bool) -> void: _shown = true)


func _move() -> void:
	game.ashore.leave_now()
	game.save_file.write(Rooms.whole(game.sim))
	game.save_file.keep_before_moving()
	_again = Shell.has_moved(game.sim.state)
	if not Moving.move(game.sim, game.clock.now()):
		return
	game.new_shell.anew()
	game.bank_shells.anew()  # The one that was left lies there now.
	game.home.refresh()
	game.save()
	on = true
	_t = 0.0
	_took = 0
	_alone = 0.0
	_call_them()
	_leave_out()
	if not _again:
		_lay_by()
	game.home.join_now()
	game.walker.enter(game.free_tile_near(Vector2i(1, 4)), game.home.tile_middle, game.open_at_home)
	game.set_mode(game.Mode.LOOKING)
	game.view.cut()
	game.sound.play("rumble")


# --- What there is to carry -------------------------------------------------------------------------------------------


func _leave_out() -> void:
	var sim: Sim = game.sim
	_left.clear()
	_loads.clear()
	var things := []
	var turns := FEW if _again else LOADS
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		var uid := int(thing.uid)
		if not game.home.things.has(uid) or House.is_house(thing) or House.is_up(Sim.tile_of(thing)) or not thing.has("stage") and sim.content.layer_of(thing.id) != Content.SOLID:
			continue
		things.append(thing)
		_left[uid] = true
		game.home.show_thing(uid, false)
	things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _way_to(a) < _way_to(b))
	while not things.is_empty():  # The nearest first, each with whatever stands round it.
		var first := Sim.tile_of(things[0])
		things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (Sim.tile_of(a) - first).length_squared() < (Sim.tile_of(b) - first).length_squared())
		var many := maxi(1, ceili(float(_left.size()) / clampi(_who.size() * 3, turns.x, turns.y)))
		_loads.append(things.slice(0, many).map(func(t: Dictionary) -> int: return int(t.uid)))
		things = things.slice(many)
		things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _way_to(a) < _way_to(b))


static func _way_to(thing: Dictionary) -> int:
	return (Sim.tile_of(thing) - FROM).length_squared() * 10000 + int(thing.uid)


## A few that were made by hand, no two alike, on the free ground beside the ladder.
func _lay_by() -> void:
	var sim: Sim = game.sim
	var kinds := {}
	var ground := _free_near(FROM + Vector2i(-1, 1), MINE)
	var chosen: Array = StoryJobs.of(sim, "packing").get("mine", []).map(func(n: Variant) -> int: return int(n))  # What the player said they would carry comes first.
	var things: Array = sim.state.home.items.filter(func(t: Dictionary) -> bool: return int(t.uid) in chosen) + sim.state.home.items.filter(func(t: Dictionary) -> bool: return int(t.uid) not in chosen)
	for thing: Dictionary in things:
		var uid := int(thing.uid)
		if _lies.size() >= ground.size() or not _left.has(uid) or kinds.has(Sizes.kind(thing.id)) or thing.id == "flat_stone":
			continue
		kinds[Sizes.kind(thing.id)] = true
		var node := _likeness(uid)
		game.home.add_child(node)
		node.position = game.home.tile_middle(ground[_lies.size()])
		_lies[uid] = node


func _free_near(tile: Vector2i, most: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var indoors: Dictionary = game.home.room_tiles()
	for r in 5:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var at := tile + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and out.size() < most and at != FROM and game.sim.terrace_of(at) == Shell.FIXED and game._is_free_ground(at) and not indoors.has(at):
					out.append(at)
	return out


## Whether something of the player's lies where this goes. Then it waits.
func _is_under(uid: int) -> bool:
	return _lies.values().any(func(node: Node3D) -> bool: return game.home.tile_at(node.position) == Sim.tile_of(game.sim.by_uid(uid)))


## What it looks like, small enough to be carried.
func _likeness(uid: int) -> Node3D:
	var out := Node3D.new()
	var room := AABB()
	for part: Node in game.home.things[uid].get_children():
		if part is MeshInstance3D and part.mesh:
			var copy := MeshInstance3D.new()
			copy.mesh = part.mesh
			copy.material_override = part.material_override
			copy.transform = part.transform
			out.add_child(copy)
			room = (copy.transform * copy.get_aabb()).merge(room)
	out.scale = Vector3.ONE * minf(1.0, BIG / maxf(0.05, maxf(room.size.x, maxf(room.size.y, room.size.z))))
	return out


## It stands where it belongs now, and its neighbours with it, one after another.
func _put_down(uids: Array) -> void:
	for i in uids.size():
		var uid := int(uids[i])
		if not _left.has(uid):
			continue
		_left.erase(uid)
		if _lies.has(uid):
			_lies[uid].queue_free()
			_lies.erase(uid)
		if game.home.things.has(uid):
			game.home.show_thing(uid, true)
			if i < 5:
				game.home.pop(uid, 0.12, false)
	game.sound.play("place")


# --- Who comes ---------------------------------------------------------------------------------------------------------


func _call_them() -> void:
	_who.clear()
	var sim: Sim = game.sim
	for who: String in PEOPLE:
		if _who.size() < MOST_PEOPLE and int(sim.state.people.get(who, {}).get("talks", 0)) > 0 and not game.islanders.seated.has(who) and who != Folk.caller(sim):
			var one := Bearer.new()
			one.id = who
			one.person = FolkModels.today(FolkModels.make(game.look, who), who, sim)
			game.home.add_child(one.person)
			one.person.visible = false
			_who.append(one)
	_spots = NeighbourSpots.new()
	game.home.add_child(_spots)
	_spots.build(game.look, game.home.tile_middle, game.open_at_home)
	var animals := 0
	for who: String in ANIMALS:
		if animals < MOST_ANIMALS and Named.is_met(sim, who):
			var one := Bearer.new()
			one.id = who
			_who.append(one)
			animals += 1
	for i in _who.size():
		_who[i].waits = SHOWS + i * AFTER


func step(dt: float) -> void:
	if not on or not _shown:
		return
	_t += dt
	game._close_for = 0.0  # Nothing at home takes the view away from this.
	if game.mode == game.Mode.LOOKING and _t > SHOWS:
		game.set_mode(game.Mode.HOME)
		game.nipper.say(game.nipper._fill(game.words.new_shell.carry if not _lies.is_empty() else game.words.new_shell.carries, {}), 6.0)
	if _t > (SHORT if _again else LASTS) or _left.is_empty() and _t > SHOWS + 1.0 or _is_cut_short():
		finish()
		return
	for one in _who:
		_go_on(one, dt)
	_spots.step(dt, Vector3(99, 0, 99))
	if _who.is_empty() and _t > SHOWS:  # Somebody who knows nobody yet has it all anyway.
		_alone -= dt
		if _alone <= 0.0:
			_alone = 2.5
			_put_down(_next())


## Whatever else the player begins, the home has to be whole for it.
func _is_cut_short() -> bool:
	return game.mode not in [game.Mode.HOME, game.Mode.LOOKING] or game.rooms.on() or game.build.on or game.hud.cloth.open or game.together.away.on() or game.crab_is_moving()


## What is brought next. What lies by the ladder is left for the player as long as they may still want it.
func _next() -> Array:
	while not _loads.is_empty():
		var load: Array = _loads.pop_front().filter(func(uid: int) -> bool: return _left.has(uid) and not _lies.has(uid) and uid != _mine)
		var under: Array = load.filter(_is_under)
		if not under.is_empty():
			_late.append_array(under)
			load = load.filter(func(uid: int) -> bool: return uid not in under)
		if not load.is_empty():
			return load
	if not _lies.is_empty() and (_took >= TAKES or _t > LASTS * 0.6):
		return [_lies.keys()[0]]
	if _lies.is_empty() and not _late.is_empty():
		var out := _late
		_late = []
		return out
	return []


func _go_on(one: Bearer, dt: float) -> void:
	if one.waits > 0.0:
		one.waits -= dt
		if one.waits > 0.0:
			return
		_come_up(one)
	if one.person:
		if one.climb:
			if one.climb.step(dt):
				one.climb = null
				if one.is_out:
					one.person.visible = false
					one.is_out = false
					one.waits = AFTER * 0.5
					return
				one.feet = Walker.new(one.person)
				var at: Vector2i = game.free_tile_near(FROM)
				var from := one.person.position
				one.feet.enter(at, game.home.tile_middle, game.open_at_home)
				one.person.position = from
				one.feet.pace = HASTE
				_carry(one)
		elif one.feet:
			one.feet.step(dt)


## They come up with something, or stay away if there is nothing left to bring.
func _come_up(one: Bearer) -> void:
	one.load = _next()
	if one.load.is_empty():
		one.waits = 3.0
		return
	one.holds = _likeness(one.load[0])
	if one.person:
		one.person.visible = true
		one.person.add_child(one.holds)
		one.holds.position = Vector3(0, 0.62, 0.34)
		one.climb = Climbing.up(one.person)
		return
	_spots.put(one.id, game.free_tile_near(FROM))
	var body: Node3D = _spots.ones[one.id].node
	body.add_child(one.holds)
	one.holds.scale /= body.scale.x
	one.holds.position = Vector3(0, float(body.about.get("size", 0.4)), 0)
	_carry(one)


func _carry(one: Bearer) -> void:
	var to := _beside(int(one.load[0]))
	if one.person:
		one.feet.go([to] as Array[Vector2i], false, _arrived.bind(one))
	elif not _spots.go(one.id, to, _arrived.bind(one), 3.0):
		_arrived(one)


func _beside(uid: int) -> Vector2i:
	return game.free_tile_near(Sim.tile_of(game.sim.by_uid(uid)))


func _arrived(one: Bearer) -> void:
	if not on:
		return
	_put_down(one.load)
	one.load = []
	if one.holds:
		one.holds.queue_free()
		one.holds = null
	var back: Vector2i = game.free_tile_near(FROM)
	if one.person:
		one.feet.go([back] as Array[Vector2i], false, func() -> void:
			one.feet = null
			one.climb = Climbing.down(one.person)
			one.is_out = true)
	elif not _spots.go(one.id, back, _is_down.bind(one), 3.0):
		_is_down(one)


func _is_down(one: Bearer) -> void:
	_spots.take_away(one.id)
	one.waits = AFTER


# --- The player's own ---------------------------------------------------------------------------------------------------


## A touch on something by the ladder takes it to its place. While they are on the way, no other touch turns them back.
func tap(at: Vector2) -> bool:
	if not on:
		return false
	if game.mode == game.Mode.LOOKING:
		_t = maxf(_t, SHOWS)
		return true
	if _mine >= 0:
		return true
	var best := -1
	var gap: float = game.REACH * 1.2
	for uid: int in _lies:
		var off: float = game.screen_gap(_lies[uid].global_position + Vector3(0, 0.3, 0), at)
		if off < gap and _took < TAKES:
			gap = off
			best = uid
	if best < 0:
		return false
	_mine = best
	game.sound.play("step")
	game.walker.go([game.home.tile_at(_lies[best].position)] as Array[Vector2i], true, _pick_up)
	return true


func _pick_up() -> void:
	if not on or not _lies.has(_mine):
		_mine = -1
		return
	_in_arms = _lies[_mine]
	_lies.erase(_mine)
	_in_arms.reparent(game.person, false)
	_in_arms.position = Vector3(0, 0.62, 0.34)
	game.sound.play("pick")
	game.walker.go([Sim.tile_of(game.sim.by_uid(_mine))] as Array[Vector2i], true, _bring)


func _bring() -> void:
	if not on or _mine < 0:
		return
	_took += 1
	_let_go()
	_put_down([_mine])
	_mine = -1
	game.buzz(0.4)


func _let_go() -> void:
	if is_instance_valid(_in_arms):
		_in_arms.queue_free()
	_in_arms = null


# --- The end --------------------------------------------------------------------------------------------------------------


## All of it is there, and whoever helped is on their way down.
func finish() -> void:
	if not on:
		return
	on = false
	var all := _left.keys()
	_let_go()
	_mine = -1
	if is_instance_valid(game.home):
		for uid: int in all:
			if game.home.things.has(uid):
				game.home.show_thing(uid, true)
	for uid: int in _lies:
		if is_instance_valid(_lies[uid]):
			_lies[uid].queue_free()
	_lies.clear()
	_left.clear()
	_loads.clear()
	_late.clear()
	for one in _who:
		if is_instance_valid(one.person):
			one.person.queue_free()
	_who.clear()
	if is_instance_valid(_spots):
		_spots.queue_free()
	if game.mode == game.Mode.HOME:
		game.nipper.later(game.nipper._fill(game.words.new_shell.done, {}))
