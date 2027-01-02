class_name AwayRoom
extends Node
## Being in a room of a friend's house while they are at home. The room stands in for their garden (core/rooms.gd,
## world/room.gd), the same way as play/indoors.gd does it for the player's own. Everything outside is out of sight and
## waits. Nothing in here can be changed from this phone: a touch looks, sits down, or asks the friend's phone.

var game: Node
var away: Away
var room: Room  ## The one the player is in, or null.
var number := 0  ## Which room of the friend's it is. 0 is the garden.
var _house := -1  ## The uid of the house it is in.
var _hidden := []
var _by_side := false  ## They go through the door to the drawn room beside, and not through the front door.
var _turns := 0  ## Goes up each time it is said that they are outside, so that nobody goes in after all.
var _second := 0.0
var _look := 0  ## What the walls, the floor and the curtains were last shown as.
var _drawn := false


func _init(main: Node, at: Away) -> void:
	game = main
	away = at


func on() -> bool:
	return room != null


func _say(what: String, seconds := 4.5) -> void:
	game.hud.say(game.together._start_name(Friends.say_in("rooms", what, {"host": game.together.host_name()})), seconds)


# --- To the door ------------------------------------------------------------------------------------------------------


func can_open(house: Dictionary) -> bool:
	return number_of(house) > 0


## The room behind this door, or 0 if there is nothing to see there yet.
func number_of(house: Dictionary) -> int:
	if not away.pal.is_empty():
		return 0
	for n: int in away.rooms:
		if int(away.rooms[n].house) == int(house.get("uid", -1)) and not Loft.is_above(n):
			return n
	return 0


## A touch on a house: over to its doorstep, and in. From a drawn room that has a door to it, through that.
func go_to(house: Dictionary) -> void:
	var uid := int(house.uid)
	var by_side: bool = game.stories.is_beside_door(away.sim, house)
	game.walker.go([House.plan(away.sim).joins[uid][0] if by_side else _beside(house)] as Array[Vector2i], false, func() -> void:
		if not away.on() or on() or not away.home.things.has(uid):
			return
		game.sound.play("knock")
		away.home.pop(uid, 0.03, false)
		enter(away.sim.by_uid(uid), by_side))


## The tile in front of its door.
func _doorstep(house: Dictionary) -> Vector2i:
	var at: Vector3 = away.garden.rest_of(house) * (BuildModels.DOORS[house.id] + Vector3(0, 0, 0.8))
	return Vector2i(roundi(at.x + 2.8), roundi(at.z + 5.5 - Home.FRONT))


## The free tile nearest to it on the same terrace, so that nobody is ever kept out.
func _beside(house: Dictionary) -> Vector2i:
	var step := _doorstep(house)
	var level: String = away.sim.terrace_of(Sim.tile_of(house))
	if away.sim.terrace_of(step) == level and game.open_at_home(step):
		return step
	var best: Vector2i = game.walker.tile
	var near := INF
	for tile: Vector2i in away.sim.tiles_of(level):
		var far := Vector2(tile - step).length()
		if far < near and game.open_at_home(tile):
			near = far
			best = tile
	return best


# --- In and out -------------------------------------------------------------------------------------------------------


## From the doorstep. Returns whether there is a room to go into. If not, it says why.
func enter(house: Dictionary, by_side := false) -> bool:
	if on() or not away.on() or game.mode == game.Mode.MOVING or game.together._turning:
		return false
	var n := number_of(house)
	if n == 0:
		_say("out" if not away.pal.is_empty() else "shut")
		return false
	_by_side = by_side
	_go_in(int(house.uid), n)
	return true


func _go_in(uid: int, n: int) -> void:
	game.crabs.cancel()
	game.hud.hush()
	game.sound.play("door")
	game.set_mode(game.Mode.MOVING)
	_turns += 1
	var turn := _turns
	await game._turn_page(func() -> void:
		if turn == _turns and away.on() and not on() and not game.together._turning and away.rooms.has(n) and _stands(uid):
			_put_up(uid, n))
	_turned()


## The page has turned. If the visit is ending meanwhile, whoever ends it says what comes next.
func _turned() -> void:
	if game.mode == game.Mode.MOVING and away.on() and not game.together._turning:
		game.set_mode(game.Mode.VISITING)
		if on():
			game.view.shot = game.inside.shot(room.level)


## Whether the house is still in the garden.
func _stands(uid: int) -> bool:
	return Rooms.garden(away.sim).items.any(func(i: Dictionary) -> bool: return int(i.uid) == uid)


func _put_up(uid: int, n: int) -> void:
	_house = uid
	_hidden.clear()
	for node: Node in game.get_children():
		if node is Node3D and node.visible and node != game.look:
			_hidden.append(node)
			node.visible = false
	game.look.show_outside(false)
	game.sound.indoors = true
	away.last_tile = game.walker.tile
	var side: Variant = House.side_door(away.sim, away.sim.by_uid(uid), away.rooms[n].home)
	away.sim.side_door = {"room": away.rooms[n].home, "tile": side} if side != null else {}
	_stand_in(n, false)


## Takes the room with this number for the home, and puts the player in it: inside one of its doors, or beside the stairs.
func _stand_in(n: int, by_stairs: bool) -> void:
	number = n
	away.sim.state.get_or_add("rooms", {})[str(n)] = away.rooms[n].home
	Rooms.enter(away.sim, n)
	House.forget()
	room = Room.new()
	game.add_child(room)
	room.build(game.look, away.sim)
	_look = _finish()
	_drawn = room.is_drawn()
	var pose := away.crab_pose()  # It faces the way the crab does, as the light expects.
	room.global_transform = Transform3D(Basis(Vector3.UP, pose[1]), Vector3(pose[0].x, 0, pose[0].z))
	away.home = room
	game.person.action = ""
	game.person.visible = true
	game.person.reparent(room, false)
	var stair: Variant = Loft.stair(away.sim.state.home)
	var climbed: bool = by_stairs and stair != null
	var side: Variant = room.side_tile() if _by_side and not climbed else null
	var clear := room.door_tile() - Vector2i(2, 0)  # Two steps in, so that the door stays clear for the next one.
	if side != null:
		clear = side + Vector2i(2, 0)
	game.walker.enter(game.rooms.beside_stairs(stair, away.sim) if climbed else game.free_tile_near(clear), room.tile_middle, game.open_at_home)
	game.person.rotation.y = 0.0 if climbed else PI * 0.5 if side != null else -PI * 0.5
	game.hud.show_labels({})
	game.view.recentre()
	game.inside.begin()
	game.view.shot = game.inside.shot(room.level)
	game.view.cut()
	game.view.environment.background_color = RoomModels.BEHIND[away.light()]
	_tell_place()


## The others hear where the player is, and whoever is in the same place comes into view.
func _tell_place() -> void:
	game.together.company.move_to(away.home)
	if game.together.party:
		game.together.went_place()


## Up the stairs in a cottage, or down again, without going out.
func climb() -> void:
	var to := Loft.below(number) if Loft.is_above(number) else Loft.above(number)
	if not on() or game.mode == game.Mode.MOVING or not _has_floor(to):
		return
	game.hud.close()
	game.hud.hush()
	game.inside.went("stairs")
	game.sound.play("step")
	game.set_mode(game.Mode.MOVING)
	_turns += 1
	var turn := _turns
	await game._turn_page(func() -> void:
		if turn == _turns and away.on() and on() and not game.together._turning and _has_floor(to) and _stands(_house):
			var was := room
			game.inside.forget()
			_step_out()
			_stand_in(to, true)
			was.queue_free())
	_turned()


## Whether this is a floor of the house the player is in.
func _has_floor(n: int) -> bool:
	return away.rooms.has(n) and int(away.rooms[n].house) == _house


## The garden is the home again, and the room is put by.
func _step_out() -> void:
	game.walker.stop()
	game.person.action = ""
	Rooms.leave(away.sim)
	away.sim.state.get("rooms", {}).erase(str(number))


## Through the door again, or through the one to the drawn room beside.
func leave(by_side := false) -> void:
	if not on() or game.mode == game.Mode.MOVING:
		return
	game.hud.close()
	game.hud.hush()
	game.sound.play("door")
	game.set_mode(game.Mode.MOVING)
	_turns += 1
	await game._turn_page(out_now.bind(by_side))
	_turned()


## At once, for when the visit ends, the home comes afresh or the house has gone.
func out_now(by_side := false) -> void:
	_turns += 1
	if not on():
		return
	game.inside.forget()
	_step_out()
	away.sim.side_door = {}
	away.home = away.garden
	number = 0
	game.person.reparent(away.garden, false)
	game.look.show_outside(true)
	game.sound.indoors = false
	for node: Variant in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_hidden.clear()
	var pose := away.crab_pose()
	game.crab.jump_to(pose[0], pose[1])
	game._light_yaw = pose[1]
	away.garden.visible = true
	away.garden.refresh()
	away.garden.show_animals()
	var house: Dictionary = away.sim.by_uid(_house)
	var step: Vector2i = _doorstep(house) if house.get("id", "") in Rooms.LEVELS else away.last_tile
	var joined: Array = House.plan(away.sim).joins.get(_house, []) if by_side else []
	game.walker.enter(game.free_tile_near(step if joined.is_empty() else joined[0]), away.garden.tile_middle, game.open_at_home)
	if not house.is_empty():
		game.person.rotation.y = -int(house.turn) * PI * 0.5 if joined.is_empty() else atan2(-Rims.SIDES[joined[1]].x, -Rims.SIDES[joined[1]].y)
	_house = -1
	_tell_place()  # Before the room goes, so that nobody goes with it.
	room.queue_free()
	room = null
	game.inside.begin()
	game.view.recentre()
	if game.mode == game.Mode.VISITING:
		game.view.shot = "home"
	game.view.cut()


## The house has been put away, or taken somewhere else, with the player in it.
func _lost() -> void:
	game.hud.close()
	out_now()
	_say("gone", 5.0)


# --- Every frame ------------------------------------------------------------------------------------------------------


## What can change about the room itself, as one number.
func _finish() -> int:
	var home: Dictionary = away.sim.state.home
	return hash([int(home.get("style", 0)), Rooms.floor_of(home), home.get("stair"), home.get("built")])


func step(dt: float) -> void:
	if game.mode != game.Mode.MOVING and (not away.rooms.has(number) or int(away.rooms[number].house) != _house or not _stands(_house)):
		_lost()
		return
	var light := away.light()
	if _finish() != _look:
		_look = _finish()
		room.dress()
		_drawn = room.is_drawn()
	elif room.is_drawn() != _drawn:
		_drawn = room.is_drawn()
		room.draw_curtains(_drawn)
	_second -= dt
	if _second <= 0.0:
		_second = 1.0
		away.sim.state.last_seen_utc = away.now()
		room.refresh()
	game.walker.step(dt)
	room.light_up(light)
	room.weather(game.weather.rain, game.weather.cover)
	game.surroundings.step(dt, "sea", light, away.sim.is_walking())
	game.travel.untouched += dt
	game.close.step(dt)
	var view: View = game.view
	if view.shot == "home":  # A page has closed.
		view.shot = game.inside.shot(room.level)
	# Less than in the garden while somebody writes: the room is nearer, and nearer still from behind them.
	view.v_offset = lerpf(view.v_offset, -game.hud.lift_for_words() * (0.12 if game.inside.is_on() else 0.45), 1.0 - exp(-dt * 6.0))
	view.keep_out = Vector4.ZERO
	view.ground = Callable()
	view.sight = Callable()
	# The whole room from further off, and the person from close by.
	var there: Vector3 = room.to_global(room.middle).lerp(game.person.global_position, smoothstep(1.0, 0.5, view.zoom))
	game.inside.step(dt)
	if not game.postcards.eyes.aims(dt) and not game.close.aims(dt):
		view.follow(dt, room.rotation.y, game.inside.circled(there + Vector3(0, 0.75, 0)))
	game.inside.settle(dt)
	room.show_inner(game.walker.tile, room.to_local(view.global_position), false)
	room.look_from(view.global_position)
	view.environment.background_color = view.environment.background_color.lerp(RoomModels.BEHIND[light].darkened(0.22 * clampf(game.weather.cover, 0.0, 1.0)), 1.0 - exp(-dt * 2.0))
	game.hands._animate_dust(dt)
	game.cooking.step(dt)
	game.postcards.step(dt)
	game.build.step(dt)
	game.crabs._play_notes(dt)
	game.look.light_scene(away.hour, view, view.focus_distance, room.rotation.y - 1.15)
	RenderingServer.global_shader_parameter_set("g_sun", Look._direction(room.rotation.y + 0.15 + PI, 0.8))  # As in play/indoors.gd.
	game.look.set_veil(view.veil, view.held)
	game.look.set_lamps(room.lamps(), game.view.middle())
	game.hud.dark = game.look.night
	room.animate(game.time(), dt, game.person.position, light in ["dusk", "night"], false)
	game._animate_drops(dt)
	game.inside.name_ways({})
	game.hud.way_home.says = Friends.say_in("rooms", "way_out")
	game.hud.way_home.mark = "out"


# --- Touch ------------------------------------------------------------------------------------------------------------


## A touch that was for nobody in here.
func tap(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	var thing: Dictionary = game.hands.thing_at(at)
	if away.is_underfoot(thing):
		thing = {}
	var near: float = game.hands.gap_to_thing if not thing.is_empty() else INF
	var tile: Variant = room.tile_under(origin, ray)
	for plant: Dictionary in (away.sim.plants_at(tile) if tile != null and not UnderGlass.is_overhead(away.sim, tile) else []) + [thing]:
		if plant.has("stage") and game.content.plants.has(plant.id) and away.sim.can_care(plant):
			away._water(plant)
			return
	for point in room.side_points():
		if game.screen_gap(room.to_global(point), at) < minf(30.0, near):
			game.walker.go([room.side_tile()] as Array[Vector2i], not game.open_at_home(room.side_tile()), leave.bind(true))
			return
	for point in room.door_points():
		if game.screen_gap(room.to_global(point), at) < minf(30.0, near):
			if Loft.is_above(number):
				_to_stairs()
				return
			var to: Array[Vector2i] = [room.door_tile()]
			game.inside.went("way_out")
			game.walker.go(to, not game.open_at_home(to[0]), leave)
			return
	for point in room.stair_points():
		if game.screen_gap(room.to_global(point), at) < minf(26.0, near):
			_to_stairs()
			return
	if game.person.action == "" and game.screen_gap(game.person.global_position + Vector3(0, 0.9, 0), at) < minf(24.0, near):
		game.view.recentre()
		return
	var ground: bool = game.content.is_ground(thing.get("id", ""))
	if tile != null and ground and ObjectModels.is_seat(thing.id) and thing.id != Friends.BLANKET and game.open_at_home(tile):
		game.uses.sit(thing, Callable(), tile)
	elif not thing.is_empty() and (thing.get("id") == Friends.BLANKET or not (ground and tile != null and game.walker.tile != tile)):
		away._use(thing)
	elif tile != null:
		game.sound.play("step")
		game.walker.go([tile] as Array[Vector2i], false)
	elif room.window_near(at, game.view) < 40.0 or room.is_window_under(origin, ray):
		game.sound.play("tap")
		var say: Dictionary = game.content.said.indoors
		if not room.is_drawn():
			game.hud.say(say.window_storm if game.weather.stormy and game.weather.rain > 0.3 else say.window_rain if game.weather.rain > 0.1 else say["window_" + away.light()], 4.0)
	elif room.wall_under(origin, ray) != "":
		game.sound.play("tap")


func _to_stairs() -> void:
	var stair: Variant = Loft.stair(away.sim.state.home)
	if stair != null:
		game.walker.go([stair] as Array[Vector2i], true, climb)
