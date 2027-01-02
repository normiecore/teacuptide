class_name Indoors
extends Node
## Being in the room behind a door. The room stands in for the garden (core/rooms.gd, world/room.gd), so things are lifted,
## placed, turned and used in it by the same hands. Everything outside is out of sight and rests, and waits as it was.

var game: Node
var room: Room  ## The one the player is in, or null.
var _garden: Home
var _house := -1  ## The uid of the house it is in.
var moving_stairs := false  ## The next touch on the floor says where they go.
var _hidden := []
var _number := 0
var _going := false
var _by_side := false  ## They go through the door to the drawn room beside, and not through the front door.
const SHORT := 15.0  ## Seconds inside that were no visit.
var _came := 0.0  ## When they went in.
var _turns := 0  ## Goes up each time it is said that they are outside, so that nobody goes in after all.
var _missed := []  ## What happened outside meanwhile, to be told at the door.


func _init(main: Node) -> void:
	game = main


func on() -> bool:
	return room != null


func shot() -> String:
	return game.inside.shot(room.level if on() else "home")


# --- In and out -----------------------------------------------------------------------------------------------------------


## Which room the player is in. 0 is the garden.
func number() -> int:
	return _number if on() else 0


## The garden, wherever the player is.
func garden() -> Home:
	return _garden if on() else game.home


## Does something at once with the garden for the home, as it is for friends who are out there. Nothing in it may wait,
## or put the player outside.
func as_if_out(f: Callable) -> Variant:
	return as_if_in(0, f)


## The same for any room. game.home is null for one that isn't up on this phone.
func as_if_in(n: int, f: Callable) -> Variant:
	var there: Home = garden() if n == 0 else room if n == number() else null
	if n > 0 and not Rooms.all(game.sim).has(str(n)):
		return null
	var room_was := Rooms.step_out(game.sim)
	var node: Home = game.home
	game.home = there
	if n > 0:
		Rooms.enter(game.sim, n)
	var out: Variant = f.call()
	Rooms.leave(game.sim)
	game.home = node
	Rooms.step_in(game.sim, room_was)
	return out


## Whether the player is on the way through a door.
func is_turning() -> bool:
	return _going


## From the doorstep. Returns whether this house has a room to go into. Friends who are here stay where they are, and may
## come in too. `by_side` is for the door from a drawn room that stands against it.
func enter(house: Dictionary, by_side := false) -> bool:
	if on():
		return false
	var first := not Rooms.has_room(house)
	var n := Rooms.number_of(game.sim, house)
	if n == 0:
		return false
	_by_side = by_side
	_go_in(house, n, first)
	return true


func _go_in(house: Dictionary, n: int, first: bool) -> void:
	game.hands.cancel()
	game.crabs.cancel()
	game.hud.hush()
	game.set_mode(game.Mode.MOVING)
	var uid := int(house.uid)
	_turns += 1
	var turn := _turns
	_going = true
	await game._turn_page(func() -> void:
		if turn == _turns and not on() and Rooms.all(game.sim).has(str(n)):
			_put_up(uid, n))
	_going = false
	if game.mode != game.Mode.MOVING:  # Something else has begun meanwhile.
		return
	game.set_mode(game.Mode.HOME)
	if on() and first:
		game.hud.say(game.content.said.indoors.first, 5.0)
	elif on() and not game.sim.seen("told:walls"):
		game.sim.mark_seen("told:walls")
		game.hud.say(game.content.said.indoors.walls, 5.0)
	elif on() and _by_side and room.side_tile() == null:
		game.hud.say(game.content.said.indoors.no_side, 5.0)
	elif on() and room.side_tile() != null and not game.sim.seen("told:side_door"):
		game.sim.mark_seen("told:side_door")
		game.hud.say(game.content.said.indoors.side, 5.0)


func is_upstairs() -> bool:
	return on() and room.level == Loft.LEVEL


## Up the stairs in a cottage, or down again, without going out.
func climb() -> void:
	if not on() or game.mode == game.Mode.MOVING:
		return
	game.inside.went("stairs")
	var here := number()
	var to := Loft.below(here) if Loft.is_above(here) else Loft.above(here)
	if not Rooms.all(game.sim).has(str(to)):
		return
	game.hands.cancel()
	game.hud.close()
	game.hud.hush()
	game.sound.play("step")
	game.set_mode(game.Mode.MOVING)
	_going = true
	var turn := _turns
	await game._turn_page(func() -> void:
		if turn == _turns and on() and Rooms.all(game.sim).has(str(to)):
			_change_floor(to))
	_going = false
	if game.mode != game.Mode.MOVING:
		return
	game.set_mode(game.Mode.HOME)
	if is_upstairs():
		var said := "deck" if Loft.is_deck(game.sim.state.home) else "loft"
		if not game.sim.seen("told:" + said):
			game.sim.mark_seen("told:" + said)
			game.hud.say(game.content.said.indoors[said], 5.0)


func _change_floor(n: int) -> void:
	_let_go()
	var was := room
	Rooms.leave(game.sim)
	_stand_in(_house, n, true)
	was.queue_free()


func _put_up(uid: int, n: int) -> void:
	game.together.pot.going_in()
	game.arrange.clear()
	game.furniture.finish()
	_house = uid
	_came = game.time()
	_missed.clear()
	_garden = game.home
	_hidden.clear()
	for node: Node3D in game._drops + game.hands._dust:  # Nothing is left hanging in the air until they come out.
		node.visible = false
	for node: Node in game.get_children():
		if node is Node3D and node.visible and node != game.look:
			_hidden.append(node)
			node.visible = false
	game.look.show_outside(false)
	game.sound.indoors = true
	var side: Variant = House.side_door(game.sim, game.sim.by_uid(uid))
	game.sim.side_door = {"room": Rooms.all(game.sim)[str(n)], "tile": side} if side != null else {}
	_stand_in(uid, n, Loft.is_above(n))


## Takes the room with this number for the home, and puts the player in it: inside one of its doors, or at the head of the stairs.
func _stand_in(uid: int, n: int, by_stairs: bool) -> void:
	_number = n
	Rooms.enter(game.sim, n)
	House.forget()
	room = Room.new()
	game.add_child(room)
	room.build(game.look, game.sim)
	# It faces the way the crab does, as the light and the shade under a carried thing expect.
	room.global_transform = Transform3D(Basis(Vector3.UP, game.crab.yaw()), Vector3(game.crab.position.x, 0, game.crab.position.z))
	game.home = room
	game.housemates.go_in(uid)
	game.person.action = ""
	game.person.visible = true
	game.person.reparent(room, false)
	var stair: Variant = Loft.stair(game.sim.state.home)
	var climbed: bool = stair != null and by_stairs
	var side: Variant = room.side_tile() if _by_side and not climbed else null
	game.walker.enter(beside_stairs(stair, game.sim) if climbed else game.free_tile_near(side if side != null else room.door_tile() - Vector2i(2 if game.together.hosting() else 0, 0)), room.tile_middle, game.open_at_home)
	game.person.rotation.y = 0.0 if climbed else PI * 0.5 if side != null else -PI * 0.5
	game.hud.set_goal("")
	game.hud.cog_wants = 0.0
	game._called = {}
	game.hud.show_labels({})
	game.view.recentre()
	game.inside.begin()
	game.view.cut()
	game.view.environment.background_color = RoomModels.BEHIND[game.light_now()]
	_tell_friends()


## Friends hear where the player is, and whoever is in the same place comes into view.
func _tell_friends() -> void:
	if game.together.hosting():
		game.together.company.move_to(game.home)
		game.together.went_place()


## Whatever was going on in here is over.
func _let_go() -> void:
	game.inside.forget()
	moving_stairs = false
	game.tea_guests.part()  # First, so that whoever lives here goes out with the others.
	game.housemates.go_out()
	game.shelf.finish()
	game.hands.cancel()
	game.arrange.clear()
	game.hud.cloth.open = false
	game.walker.stop()
	game.person.action = ""
	game._called = {}


## A free tile next to the stairs, the one in front of them if it can be.
func beside_stairs(stair: Vector2i, sim: Sim) -> Vector2i:
	for way: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		if game.open_at_home(stair + way) and House.can_cross(sim, stair, way):
			return stair + way
	return game.free_tile_near(stair)


## Through the door again, or through the one to the drawn room beside.
func leave(by_side := false) -> void:
	if not on() or game.mode == game.Mode.MOVING:
		return
	_by_side = by_side
	game.hands.cancel()
	game.hud.close()
	game.hud.hush()
	game.sound.play("door")
	game.set_mode(game.Mode.MOVING)
	_going = true
	await game._turn_page(out_now.bind(by_side))
	_going = false
	if game.mode == game.Mode.MOVING:
		game.set_mode(game.Mode.HOME)


## At once, for when something else begins, such as a friend arriving or the game opening after some hours.
func out_now(by_side := false) -> void:
	_turns += 1
	if not on():
		return
	_let_go()
	Rooms.leave(game.sim)
	game.sim.side_door = {}
	game.home = _garden
	_garden.visible = true
	game.person.reparent(_garden, false)
	var was := room
	room = null
	_number = 0
	for node: Variant in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_hidden.clear()
	game.look.show_outside(true)
	game.sound.indoors = false
	game.home.refresh()
	game.home.show_animals()
	game.chill._shown_for = ""
	game.chill.place()
	var pose: Array = game.crab_pose()
	game.crab.jump_to(pose[0], pose[1])
	game._light_yaw = pose[1]
	var house: Dictionary = game.sim.by_uid(_house)
	var step: Vector2i = game.stories.doorstep(house) if not house.is_empty() else Vector2i(5, 5)
	var joined: Array = House.plan(game.sim).joins.get(_house, []) if by_side else []
	game.walker.enter(game.free_tile_near(step if joined.is_empty() else joined[0]), game.home.tile_middle, game.open_at_home)
	if not house.is_empty():
		game.person.rotation.y = -int(house.turn) * PI * 0.5 if joined.is_empty() else atan2(-Rims.SIDES[joined[1]].x, -Rims.SIDES[joined[1]].y)
		if game.time() - _came < SHORT:  # A touch on it goes in, so somebody who wanted to turn it or put it away comes straight out again, and here is how, until they have held something.
			game.calling.says_hold(house)
	_tell_friends()  # Before the room goes, so that nobody goes with it.
	was.queue_free()
	game.housemates.follow_out()
	game.inside.begin()
	game.view.recentre()
	game.view.cut()
	for each: Array in _missed:
		game._on_happened(each[0], each[1])
	_missed.clear()


## What is outside is there while somebody looks at it through a telescope, and not the room.
func look_out(at_it: bool) -> void:
	if not on():
		return
	for node: Variant in _hidden:
		if is_instance_valid(node):
			node.visible = at_it
	game.look.show_outside(at_it)
	_garden.visible = not at_it  # Nor what stands in the garden, which would be in front of it.
	room.visible = not at_it


## Something happened by itself. Whatever belongs outside keeps until the player is there. Returns whether it was kept.
func keep(kind: String, id: String) -> bool:
	if not on():
		return false
	if kind in ["creature", "arrived", "terrace", "wonder"]:
		_missed = _missed.filter(func(m: Array) -> bool: return m[0] != kind or kind == "terrace") + [[kind, id]]
	return true  # A plant that has grown is seen at the next tick, and a walk begun shows by itself.


# --- Every frame ----------------------------------------------------------------------------------------------------------


## What the view goes round in a room when it is so near.
func circled(zoom: float) -> Vector3:
	return room.to_global(room.middle).lerp(game.person.global_position, smoothstep(1.0, 0.5, zoom)) + Vector3(0, 0.75, 0)


func step(dt: float) -> void:
	game.walker.step(dt)
	var light: String = game.light_now()
	room.light_up(light)
	room.weather(game.weather.rain, game.weather.cover)
	game.surroundings.step(dt, "sea", light, game.crab_is_moving())
	var view: View = game.view
	game.shelf.step(dt)
	game.close.step(dt)
	view.raise(-1.5 * view.zoom if (game.hud.cloth.open or game.build.on) and not game.close.has_view() else 0.0, dt)
	view.keep_out = Vector4.ZERO
	view.ground = Callable()  # A room has a floor of its own, at 0.
	view.sight = Callable()
	# The whole room from further off, and the person from close by.
	game.inside.step(dt)
	if game.postcards.eyes.aims(dt) or game.close.aims(dt):
		pass
	elif game.pastimes.is_on():
		game.pastimes.aim(dt)
	else:
		view.follow(dt, room.rotation.y, game.inside.circled(circled(view.zoom)))
	game.inside.settle(dt)
	_look_at_walls()
	room.look_from(view.global_position)
	view.environment.background_color = view.environment.background_color.lerp(RoomModels.BEHIND[light].darkened(0.22 * clampf(game.weather.cover, 0.0, 1.0)), 1.0 - exp(-dt * 2.0))
	game.hands.step(dt)
	game.chores.step(dt)
	game.arrange.step(dt)
	game.holding.step(dt)
	game.on_walls.step(dt)
	game.build.step(dt)
	game.cooking.step(dt)
	game.furniture.step(dt)
	game.tea.step(dt)
	game.plate_finds.step_indoors(dt)
	game.pastimes.step_indoors(dt)
	game.housemates.step(dt)
	game.silly.step(dt)
	game.postcards.step(dt)
	if not on():
		return
	game.crabs._play_notes(dt)  # The music stand and the bottles sound in here too.
	game.travel.untouched += dt
	game.quiet._keep_awake(false)
	game.stories._at_the_line()
	var hour: float = game.shown_hour(dt)
	game.hud.dial.hour = hour
	game.hud.dial.own = game.light_override == ""
	game.look.light_scene(hour, view, view.focus_distance, room.rotation.y - 1.15)
	# The light falls on the far walls, but its shine is turned aside, or it would lie across every rug.
	RenderingServer.global_shader_parameter_set("g_sun", Look._direction(room.rotation.y + 0.15 + PI, 0.8))
	game.look.set_veil(view.veil, view.held)
	game.look.set_lamps(room.lamps(), view.middle())
	game.hud.dark = game.look.night
	room.animate(game.time(), dt, game.person.position, light in ["dusk", "night"], false)
	game._animate_drops(dt)
	game.inside.name_ways(game.label_called(dt))
	game.hud.way_home.says = game.inside.way_out() if not game.pastimes.is_on() else ""  # That has a way out of its own.
	game.hud.way_home.mark = "out"


# --- Touch ----------------------------------------------------------------------------------------------------------------


func tap(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	game._called = {}
	if game.together.radio.pages.tap(at) or game.together.hosting() and (game.together.sewing.pick_dye(at) or game.together.tap(at)):
		return
	if game.arrange.tapped(at) or game.stories.tap_sock(at):
		return
	var sim: Sim = game.sim
	var thing: Dictionary = game.hands.thing_at(at)
	var near: float = game.hands.gap_to_thing
	if not thing.is_empty() and game.chores.help(int(thing.uid)):
		game._call(thing)
		return
	if game.tea_guests.tap(at, thing, near):
		return
	var door := INF
	for point in room.door_points():
		door = minf(door, game.screen_gap(room.to_global(point), at))
	var side := INF
	for point in room.side_points():
		side = minf(side, game.screen_gap(room.to_global(point), at))
	if game.housemates.tap(at, minf(minf(34.0, near - 6.0), minf(door, side))):  # Whoever sits in front of the door doesn't shut it.
		return
	var tile: Variant = room.tile_under(origin, ray)
	if moving_stairs:
		moving_stairs = false
		if tile != null:
			_move_stairs(tile)
		return
	if tile != null and not UnderGlass.is_overhead(sim, tile):
		var ready := sim.plant_at(tile)
		if not ready.is_empty() and game.content.plants.has(ready.id) and (sim.has_gift(ready, game.clock.now()) or sim.can_care(ready)):
			game._tend(ready)
			return
	if side < minf(30.0, minf(near, door)):
		game.walker.go([room.side_tile()] as Array[Vector2i], not game.open_at_home(room.side_tile()), leave.bind(true))
		return
	if door < minf(30.0, near):
		_to_door()
		return
	for point in room.stair_points():
		if game.screen_gap(room.to_global(point), at) < minf(26.0, near):
			_to_stairs()
			return
	if game.person.action == "" and game.screen_gap(game.person.global_position + Vector3(0, 0.9, 0), at) < minf(24.0, near):
		game.view.recentre()
		return
	var ground: bool = game.content.is_ground(thing.get("id", ""))
	if tile != null and ground and ObjectModels.is_seat(thing.id) and game.open_at_home(tile):
		game._call(thing)
		game.uses.sit(thing, Callable(), tile)
		return
	if thing.has("stage"):
		game._tend(thing)
	elif not thing.is_empty() and not (ground and game.walker.tile != tile):
		game._touch_thing(thing)
	elif tile != null:
		if not thing.is_empty():
			game._call_once(thing)
		game.sound.play("step")
		game.walker.go([tile] as Array[Vector2i], false)
	elif room.window_near(at, game.view) < 40.0 or room.is_window_under(origin, ray):
		_at_window()
	elif room.wall_under(origin, ray) != "":
		game.sound.play("tap")
		game.sim.mark_seen("told:walls")
		game.satchel.open("home:indoors")


## Leaves out what is between the eye and the player.
func _look_at_walls() -> void:
	var eye: Vector3 = game.view.global_position
	room.show_inner(game.walker.tile, room.to_local(eye), game.build.on or game.on_walls.wants_low())
	room.look_from(eye)


## Does up the walls or the floor in another look, and leaves the other as it is. It costs nothing, and the last one can always
## come back.
func dress(n: int, floor_too := false) -> void:
	if not on():
		return
	var home: Dictionary = game.sim.state.home
	if (Rooms.floor_of(home) if floor_too else int(home.get("style", 0))) == n:
		return
	home.floor = n if floor_too else Rooms.floor_of(home)
	if not floor_too:
		home.style = n
	game.sim.dirty = true
	room.dress()
	room.light_up(game.light_now())
	_look_at_walls()
	if not floor_too:
		room.raise_walls()
	for i in 3:
		get_tree().create_timer(i * 0.12).timeout.connect(func() -> void: game.sound.effect("wood", [0.75, 0.84, 1.0][i], 0.7))


## A touch on a window draws the curtains, and another opens them and looks out.
func _at_window() -> void:
	var on := not room.is_drawn()
	room.draw_curtains(on)
	game.sound.effect("cloth", 0.85 if on else 1.0, 0.9)
	game.buzz(0.15)
	var say: Dictionary = game.content.said.indoors
	if not on:
		game.hud.say(say.window_storm if game.weather.stormy and game.weather.rain > 0.3 else say.window_rain if game.weather.rain > 0.1 else say["window_" + game.light_now()], 4.0)
	elif not game.sim.seen("told:curtains"):
		game.sim.mark_seen("told:curtains")
		game.hud.say(say.curtains_dark if game.light_now() in ["dusk", "night"] else say.curtains, 4.5)


func _to_stairs() -> void:
	var stair: Variant = Loft.stair(game.sim.state.home)
	if stair != null:
		game.walker.go([stair] as Array[Vector2i], true, climb)


## They stand where it was touched, on both floors, or it is said why not.
func _move_stairs(tile: Vector2i) -> void:
	if not Loft.move(game.sim, number(), tile):
		game.hud.say(game.content.said.indoors.stairs_no, 4.5)
		return
	room.dress()
	room.light_up(game.light_now())
	_look_at_walls()
	if not game.open_at_home(game.walker.tile):
		game.walker.enter(beside_stairs(tile, game.sim), room.tile_middle, game.open_at_home)
	game.sound.effect("wood", 0.8, 0.9)
	game.buzz(0.2)
	game.save()


func _to_door() -> void:
	if is_upstairs():
		_to_stairs()
		return
	var to: Array[Vector2i] = [room.door_tile()]
	game.inside.went("way_out")
	game.walker.go(to, not game.open_at_home(to[0]), leave)
