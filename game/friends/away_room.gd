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
		if int(away.rooms[n].house) == int(house.get("uid", -1)):
			return n
	return 0


## A touch on a house: over to its doorstep, and in.
func go_to(house: Dictionary) -> void:
	var uid := int(house.uid)
	game.walker.go([_beside(house)] as Array[Vector2i], false, func() -> void:
		if not away.on() or on() or not away.home.things.has(uid):
			return
		game.sound.play("knock")
		away.home.pop(uid, 0.03, false)
		enter(away.sim.by_uid(uid)))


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
func enter(house: Dictionary) -> bool:
	if on() or not away.on() or game.mode == game.Mode.MOVING or game.together._turning:
		return false
	var n := number_of(house)
	if n == 0:
		_say("out" if not away.pal.is_empty() else "shut")
		return false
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
			game.view.shot = room.level


## Whether the house is still in the garden.
func _stands(uid: int) -> bool:
	return Rooms.garden(away.sim).items.any(func(i: Dictionary) -> bool: return int(i.uid) == uid)


func _put_up(uid: int, n: int) -> void:
	_house = uid
	number = n
	_hidden.clear()
	for node: Node in game.get_children():
		if node is Node3D and node.visible and node != game.look:
			_hidden.append(node)
			node.visible = false
	game.look.show_outside(false)
	game.sound.indoors = true
	away.last_tile = game.walker.tile
	away.sim.state.get_or_add("rooms", {})[str(n)] = away.rooms[n].home
	Rooms.enter(away.sim, n)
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
	# Two steps in, so that the door stays clear for the next one.
	game.walker.enter(game.free_tile_near(room.door_tile() - Vector2i(2, 0)), room.tile_middle, game.open_at_home)
	game.person.rotation.y = -PI * 0.5
	game.hud.show_labels({})
	game.view.recentre()
	game.view.shot = room.level
	game.view.cut()
	game.view.environment.background_color = RoomModels.BEHIND[away.light()]
	_tell_place()


## The others hear where the player is, and whoever is in the same place comes into view.
func _tell_place() -> void:
	game.together.company.move_to(away.home)
	if game.together.party:
		game.together.went_place()


## Through the door again.
func leave() -> void:
	if not on() or game.mode == game.Mode.MOVING:
		return
	game.hud.close()
	game.hud.hush()
	game.sound.play("door")
	game.set_mode(game.Mode.MOVING)
	_turns += 1
	await game._turn_page(out_now)
	_turned()


## At once, for when the visit ends, the home comes afresh or the house has gone.
func out_now() -> void:
	_turns += 1
	if not on():
		return
	game.walker.stop()
	game.person.action = ""
	Rooms.leave(away.sim)
	away.sim.state.get("rooms", {}).erase(str(number))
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
	game.walker.enter(game.free_tile_near(step), away.garden.tile_middle, game.open_at_home)
	if not house.is_empty():
		game.person.rotation.y = -int(house.turn) * PI * 0.5
	_house = -1
	_tell_place()  # Before the room goes, so that nobody goes with it.
	room.queue_free()
	room = null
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
	return hash([int(home.get("style", 0)), Rooms.floor_of(home)])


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
		view.shot = room.level
	view.v_offset = lerpf(view.v_offset, 0.0, 1.0 - exp(-dt * 6.0))
	view.keep_out = Vector4.ZERO
	view.ground = Callable()
	view.sight = Callable()
	# The whole room from further off, and the person from close by.
	var there: Vector3 = room.to_global(room.middle).lerp(game.person.global_position, smoothstep(1.0, 0.5, view.zoom))
	if not game.close.aims(dt):
		view.follow(dt, room.rotation.y, there + Vector3(0, 0.75, 0))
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
	game.look.set_lamps(room.lamps())
	game.hud.dark = game.look.night
	room.animate(game.time(), dt, game.person.position, light in ["dusk", "night"], false)
	game._animate_drops(dt)
	game.hud.show_labels({})
	game.hud.way_home.says = Friends.say_in("rooms", "way_out")


# --- Touch ------------------------------------------------------------------------------------------------------------


## A touch that was for nobody in here.
func tap(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	var thing: Dictionary = game.hands.thing_at(at)
	var near: float = game.hands.gap_to_thing
	var tile: Variant = room.tile_under(origin, ray)
	for plant: Dictionary in [away.sim.plant_at(tile) if tile != null else {}, thing]:
		if plant.has("stage") and game.content.plants.has(plant.id) and away.sim.can_care(plant):
			away._water(plant)
			return
	for point in room.door_points():
		if game.screen_gap(room.to_global(point), at) < minf(30.0, near):
			var to: Array[Vector2i] = [room.door_tile()]
			game.walker.go(to, not game.open_at_home(to[0]), leave)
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
