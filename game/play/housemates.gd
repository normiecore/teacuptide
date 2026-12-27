class_name Housemates
extends KinPlay
## Whoever comes along into a hut or a cottage: one or two of the animals who live at home, and a small crab. They come in
## one after another a little after the player, find something soft or warm (core/cosy.gd), drink and sleep as they do in the
## garden, and go out again with the player. Those who only come to the garden for a while stay outside, and so do the birds
## and whoever has a place of its own in the story. Rooms that are drawn in the garden are looked after by play/kin.gd.
## Nothing here is saved.

const COMES := ["tree_frog", "water_dragon"]  ## Of those that settled, who would like it indoors.
const FIRST := 5.0  ## Seconds until the first one is in the door. Somebody who was in here a moment ago is quicker.
const AGAIN := 2.0
const NEXT := 24.0
const CRAB := 40.0

var crabs: SmallCrabs
var _behind := -1  ## The uid of the house the player is in.
var _wait: Array = []  ## Who is still to come, in this order: somebody of core/kin.gd, or a small crab of core/crabs.gd.
var _next := 0.0
var _last := {}  ## Who was in each house when the player last left it, by its uid: [uids].
var _still := 0.0  ## Seconds the player has kept still.
var _sat := false  ## Somebody has been to see them since they sat down.
var _follow: Array = []


func begin() -> void:
	super()
	_wait.clear()
	_last.clear()
	_follow.clear()
	_behind = -1


# --- In and out ---------------------------------------------------------------------------------------------------


## Called as the room is put up. The garden still knows who is about.
func go_in(house: int) -> void:
	_behind = house
	_settle_in()
	out.go_round = true
	_here = 0.0
	_still = 0.0
	_sat = false
	_cosy_in = 3.0
	_shut_off.clear()
	_idle.clear()
	crabs = SmallCrabs.new()
	_home.add_child(crabs)
	crabs.build(game.look, game.crabs.rules, _home.tile_middle, game.open_at_home, game.crabs._way_home, _home)
	crabs.rung = game.crabs._rung
	crabs.clothes = game.crabs.worn_by
	_wait = _who_comes()
	_next = AGAIN if not _wait.is_empty() and int(_wait[0].uid) in _last.get(house, []) else FIRST


func _who_comes() -> Array:
	var garden: Home = game.rooms._garden
	var can := Kin.about(game.sim).filter(func(c: Dictionary) -> bool: return c.met)
	for c: Dictionary in Kin.mine(game.sim):
		if c.from == "settled" and c.creature in COMES and garden.animals.has(c.creature) and garden.animals[c.creature].visible:
			can.append(c)
	var known: Array = _last.get(_behind, [])
	var turn := int(game.sim.state.visit.number) + _behind
	# Those who were in here before, then the little one, then the others by turns.
	var early := func(c: Dictionary) -> int:
		return 0 if int(c.uid) in known else (1 if c.from == "alone" else 2 + (int(c.uid) + turn) % maxi(can.size(), 1))
	can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [early.call(a), int(a.uid)] < [early.call(b), int(b.uid)])
	var list := can.slice(0, Cosy.most(game.rooms.room.level, game.sim.state.home.items.any(func(i: Dictionary) -> bool: return Bunches.does(i) == "soft")))
	var away: int = game.crabs._walking_with()
	var small: Array = game.crabs.rules.out().filter(func(c: Dictionary) -> bool: return int(c.uid) != away)
	if not small.is_empty():
		list.append(small[turn % small.size()])
	return list


## The player leaves. The room and everybody in it are taken down, and in the garden they are by the door.
func go_out() -> void:
	if not is_instance_valid(out):
		return
	_follow = out.ones.filter(func(one: Critters.One) -> bool: return one.own.from != "settled").map(func(one: Critters.One) -> int: return int(one.own.uid))
	_last[_behind] = out.ones.map(func(one: Critters.One) -> int: return int(one.own.uid))
	_wait.clear()
	_errand.clear()
	_lines.clear()
	out.queue_free()
	out = null
	crabs.queue_free()
	crabs = null
	_home = null


## Once the player stands on the doorstep.
func follow_out() -> void:
	for uid: int in _follow:
		var one: Critters.One = game.kin._one_of(uid)
		if one == null or one.spot != "ground" or game.kin._home != game.home:
			continue
		game.kin._errand.erase(uid)
		one.path.clear()
		one.flight = {}
		one.on_step = {}
		one.tile = game.kin._roomy(game.walker.tile)
		one.range_ = {one.tile: true}
		one.node.position = game.home.tile_middle(one.tile)
		one.node.scale = Vector3.ONE * Regulars.grown(one.id) * one.as_big
		out_of_step(one)
	_follow.clear()


func out_of_step(one: Critters.One) -> void:
	one.act = "rest"
	one.wait = 2.0
	one.node.play("rest")


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not is_instance_valid(out) or not game.rooms.on():
		return
	_here += dt
	_still = 0.0 if game.walker.is_walking() else _still + dt
	if _calm():
		_next -= dt
		if _next <= 0.0 and not _wait.is_empty():
			_let_in(_wait.pop_front())
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 0.4
		_make_way()
	for one in out.ones:
		grow(one)
		_go_on(one, dt)
		if not one.flight.is_empty():
			one.node.way = float(Animal.code(one.id).ABOUT.get("stride", 0.6)) * 0.72 * one.flight.t
	out.step(dt, {"person": game.person.position, "tile": game.walker.tile, "ahead": game.walker.way_ahead() if game.walker.is_walking() else {}, "still_for": _still, "camera": game.view,
		"in_front": game.close.is_in_front if game.close.has_view() else Callable()})
	var mine := {}
	for one in out.ones:
		mine[one.flight.get("tile", one.tile)] = true
		mine[_home.tile_at(one.node.position)] = true
	crabs.still = game.view.still
	crabs.step(game.time(), dt, {"person": game.person.position, "tile": game.walker.tile, "ahead": game.walker.way_ahead(), "walking": game.walker.is_walking(), "action": game.person.action,
		"seated": game.person.action in PersonModel.SEATS, "light": game.light_now(), "crab_moving": false, "drowsy": false, "music": game.sound.tune_playing(), "taken": mine, "named": {}, "stood": mine,
		"nipper": {}, "roam": game.mode == game.Mode.HOME})
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.5
		_twice_a_second()


## In round the door, small at first, and onto the mat.
func _let_in(c: Dictionary) -> void:
	var door: Vector2i = game.rooms.room.door_tile()
	var small: bool = not c.has("from")
	if small:
		if crabs.is_free(crabs.free_near(door)):
			crabs.show_these([c], door)
	else:
		var one := make(out, c)
		one.arrives = true
		one.tile = _roomy(door)
		one.range_ = {one.tile: true}
		one.yaw = -PI * 0.5
		out._coming.append(one)
		_idle[int(c.uid)] = 0.0
	_next = NEXT if not _wait.is_empty() and _wait[0].has("from") else CRAB
	game.sound.effect("knock", 1.5, 0.25)
	var told := "told:comes_in" + ("_crab" if small else "")
	if not game.sim.seen(told):
		game.sim.mark_seen(told)
		if small:
			_lines.append(say("comes_in_crab", {}, {"name": game.crabs.sentence(game.crabs.rules.name_of(c))}))
		else:
			_lines.append(say("comes_in", c))


## Off what has been put down, and out of each other's way.
func _make_way() -> void:
	var taken := {}
	for one in out.ones:
		for t: Vector2i in one.range_:
			if not game.open_at_home(t):
				taken[t] = true
		if one.spot == "nest" and not Haunts.follow(one.seat, _home):
			_get_up(one)
	out.shut = taken
	out.others = crabs.tiles()


func _room_here() -> Dictionary:
	return Inner.part_round(game.sim, game.walker.tile)


func _twice_a_second() -> void:
	_cosy_in = maxf(_cosy_in - 0.5, 0.0)
	if not _calm():
		return
	for uid: int in _shut_off.keys():
		if game.time() - _shut_off[uid] > TRIES_AGAIN:
			_shut_off.erase(uid)
	var sits: bool = game.person.action in PersonModel.SEATS
	if not sits:
		_sat = false
	for one in out.ones:
		var c := one.own
		if _busy(one) or _moves(one) or _naming:
			continue
		var lives: bool = c.from != "settled"
		var bowl := _house("bowl")
		var nest := _house("nest")
		if lives and not bowl.is_empty() and _is_new(c, "bowl", bowl):
			if not bowl.look.get("full", false):
				bowl.look.full = true
				game.sim.dirty = true
				_home.refresh()
			_send(one, "drink", bowl)
		elif lives and c.made.has("bowl") and c.name == "" and _here > 6.0 and _lines.is_empty() and game.hud.toast_text() == "":
			_name(c)
		elif lives and not nest.is_empty() and c.from != "born" and c.name != "" and (_is_new(c, "nest", nest) or one.spot != "nest" and _idle[int(c.uid)] > NAP_AFTER):
			_send(one, "nest", nest)
		elif sits and not _sat and one.spot == "ground" and _still > 3.0:  # Somebody sitting down is worth a look.
			_sat = true
			_send(one, "near")
		elif _come_in(one):
			pass
		elif one.spot == "ground" and one.path.is_empty():
			one.range_ = out._reach(one, out.shut)
	if _lines.size() > 0 and game.hud.toast_text() == "":
		_tell(_lines.pop_front(), 5.0)


# --- Touches ------------------------------------------------------------------------------------------------------


func _pal_at(at: Vector2, most: float) -> SmallCrabs.Pal:
	var best: SmallCrabs.Pal = null
	for p in crabs.pals if is_instance_valid(crabs) else []:
		var gap: float = game.screen_gap(p.middle(), at)
		if gap < most and p.node.visible:
			most = gap
			best = p
	return best


## Whether a touch was for one of them. `most` is how near it must be.
func tap(at: Vector2, most: float) -> bool:
	var p := _pal_at(at, most)
	if p != null and (not is_instance_valid(out) or out.nearest(_gap.bind(at), game.screen_gap(p.middle(), at)) == null):
		game.crabs.pet(p)
		return true
	return tap_home(at, most)


func fed(plant: String, at: Vector2, finger: Vector2) -> bool:
	for where: Vector2 in [at, finger]:
		var p := _pal_at(where, 46.0)
		if p != null and game.crabs.feed(crabs, p, plant):
			return true
	return super(plant, at, finger)


## One with a place of its own in the garden is no different in here, but has its own way of saying so.
func _stroked(one: Critters.One) -> void:
	super(one)
	if one.own.from == "settled" and one.own.name != "":
		_tell(say_glad(one.own))


# --- For others ---------------------------------------------------------------------------------------------------


## Everybody who is in the same room as the player, in a hut, a cottage or a drawn room: [{uid, name, node, tile, free}].
## `free` is whether it is awake and has nothing else to do.
func inside() -> Array:
	var from: KinPlay = self if game.rooms.on() else game.kin
	if not is_instance_valid(from.out) or game.shore != null:
		return []
	var room := from._room_here()
	return from._in_with(room).map(func(one: Critters.One) -> Dictionary:
		return {"uid": int(one.own.uid), "name": Kin.called(one.own), "node": one.node, "tile": one.tile, "free": not from._busy(one) and not one.asleep and not KinPlay._moves(one)})
