extends "res://tests/pastime_kit.gd"
## The Green Pool, played with a thumb: four stone frogs that pass the water along, the pool that goes down, the way
## across the bottom and the room behind the fall.

var frogs: Pastime
var river: Shore


func _init() -> void:
	Story.switch(false)  # About what the story replaced. With it: story_part_N_test.gd.


func play() -> void:
	frogs = pastime("frogs")
	light("day")
	await stand_on("river_mouth")
	river = main.shore
	main.walker.enter(Vector2i(7, -4), river.at, river.can_walk)
	await wait(2.0)
	main.hud.hush()
	if wants("frogs"):
		await the_frogs()
	if wants("fall"):
		await the_fall()
	if wants("room"):
		await the_room()
	if wants("olive"):
		await the_towels()
	if wants("bowl"):
		await the_bowl()
	if wants("away"):
		await called_away()
	if wants("night"):
		await at_night()
	if wants("home"):
		await at_home()


func world(at: Vector3) -> Vector2:
	return on_screen(river.inland.global_transform * at)


func frog_at(i: int) -> Vector2:
	return world(frogs.foot(i) + Vector3(0, 0.5, 0))


func the_frogs() -> void:
	await wait(3.0)
	await picture("before")
	for i in 4:
		for n in 2:
			await tap_at(frog_at(i))
			await until(func() -> bool: return frogs._aims[i] == n + 1, "frog %d turns" % (i + 1), 20.0)
			await wait(2.6)
			await picture("frog_%d_%d" % [i + 1, n + 1])
		check(frogs._full(i), "and the water comes out of it")
	await until(func() -> bool: return frogs._busy, "the bowl fills and goes down", 10.0)
	await wait(2.5)
	await picture("sinking")
	await until(func() -> bool: return frogs._low >= 1.0, "and the pool after it", 20.0)
	await wait(2.0)
	check("s_steps" in sim.state.secrets, "the steps are found whether or not anybody looked behind the fern")
	await picture("low")


func pool_is_low() -> void:
	if not frogs.is_low():
		sim.state.quiet.frogs = {"aims": [2.0, 2.0, 2.0, 2.0], "open": true}
		sim.find_secret("s_steps", main.clock.now())
		river.show_life(sim)
		frogs.begin()


func the_fall() -> void:
	pool_is_low()
	check(river.can_walk(Vector2i(5, -13)) and not river.is_cut_off(Vector2i(5, -13)), "there is a way to the arch")
	main.walker.go([Vector2i(5, -12)] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == Vector2i(5, -12) and not main.walker.is_walking(), "across the bottom", 40.0)
	await wait(1.5)
	await picture("arch")
	var near: float = main.view.near
	print("cost ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	await tap_at(world(Vector3(0.3, 1.2, -20.9)))
	await until(func() -> bool: return frogs._behind, "a touch on the fall from beside it goes behind", 20.0)
	await wait(4.0)
	await picture("behind")
	frogs._walk(FrogModels.BEHIND, river, frogs._slip_behind)  # As a second touch on the fall does.
	await wait(3.0)
	main.hud.hush()  # A touch on words only puts those away.
	await tap_at(Vector2(195, 700))
	await wait(3.0)
	check(not frogs._behind and main.view.near == near, "out again, with nothing near them cut away (%.2f)" % main.view.near)


func in_room(at: Vector3) -> Vector2:
	return on_screen(pastime("bath")._root.global_transform * at)


func on_wall(x: float, y: float) -> Vector2:
	return in_room(BathModels.WALL + Vector3((x - 0.5) * BathModels.PICTURE.x, (0.5 - y) * BathModels.PICTURE.y, 0))


func at_night() -> void:
	light("night")
	sim.state.quiet.bath = {"told": 1.0}
	pool_is_low()
	await wait(1.0)
	pastime("bath").enter(river)
	await until(func() -> bool: return pastime("bath").on, "in by night", 10.0)
	await wait(4.0)
	await picture("room_night")
	pastime("bath")._turn_tap()
	await wait(9.0)
	await stroke([on_wall(0.1, 0.2), on_wall(0.9, 0.3), on_wall(0.1, 0.5), on_wall(0.9, 0.6)], 1.5)
	await picture("wiping_night")


func the_room() -> void:
	pool_is_low()
	var bath := pastime("bath")
	main.walker.enter(Vector2i(5, -12), river.at, river.can_walk)
	await wait(2.0)
	await tap_at(world(FrogModels.DOOR + Vector3(0, 0.8, 0)))
	await until(func() -> bool: return bath.on, "a touch on the arch goes in", 20.0)
	await wait(4.0)
	await picture("room")
	print("cost ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	for n in 3:
		await tap_at(in_room(BathModels.TAP))
		await until(func() -> bool: return bath._wiping, "the tap runs", 20.0)
		await wait(2.6)
		if n < 2:
			await picture("turning_%d" % (n + 1))
		await until(func() -> bool: return not bath._busy and bath._fogged >= 1.0, "and the tiles steam up", 10.0)
		check(bath._told() == n, "nothing is told before it is wiped")
		for row in 5:
			if bath._fog_to == 0.0:
				break
			var y := 0.15 + 0.17 * row
			await stroke([on_wall(0.1, y), on_wall(0.9, y + 0.05)], 0.6)
			if row == 1:
				await picture("wiping_%d" % (n + 1))
		await until(func() -> bool: return bath._told() == n + 1, "a finger wipes them clear", 6.0)
		await wait(1.5)
		await picture("told_%d" % (n + 1))
		await tap_at(on_wall(0.5, 0.5))
		await until(func() -> bool: return not bath._wiping, "a touch steps back again", 4.0)
		await wait(1.5)
	await tap_at(in_room(Vector3(0.6, -0.1, 1.6)))
	await until(func() -> bool: return bath._sits, "the warm one is for sitting in", 12.0)
	await wait(4.0)
	await picture("sitting")
	main.walker.get_up()
	await wait(2.0)
	await tap_at(in_room(BathModels.TIN + Vector3(0, 0.3, 0.1)))
	await until(func() -> bool: return main.hud.is_open(), "the tin bath asks", 12.0)
	bath._take()
	await wait(3.0)
	check(sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == "tin_bath"), "and goes home")
	await tap_at(in_room(BathModels.DOOR + Vector3(0, 0.95, 0)))
	await until(func() -> bool: return not bath.on, "out at the door", 12.0)
	await wait(2.0)
	check(main.walker.tile == Vector2i(5, -13) and main.mode == main.Mode.SHORE, "onto the stones by the arch")


func hints() -> Array:
	return Guide.ideas(sim, main.clock.now()).map(func(i: Dictionary) -> String: return i.id)


## What the guide has to say, and Olive, in a home that found the steps long ago.
func the_towels() -> void:
	sim.state.quiet.erase("frogs")
	sim.state.steps_seen.erase("pool_low")
	sim.state.steps_seen.erase("bath")
	sim.state.people.erase("olive")
	var there: String = sim.walked_in
	sim.walked_in = ""
	check(sim.been_to("green_pool") and "pool_again" in hints(), "somebody has moved in at the pool: %s" % [hints()])
	sim.walked_in = there
	sim.find_secret("s_steps", main.clock.now())
	river.show_life(sim)
	frogs.begin()
	check(river.people.has("olive"), "Olive is there")
	check("olive" in hints() and "frogs" in hints(), "she and the frogs are worth a look: %s" % [hints()])
	for t: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if river.can_walk(river.spot("olive") + t):
			main.walker.enter(river.spot("olive") + t, river.at, river.can_walk)
			break
	await wait(3.0)
	await picture("olive")
	await tap_at(on_screen(river.people.olive.global_position + Vector3(0, 0.8, 0)))
	await until(func() -> bool: return main.hud.is_open(), "a touch and she talks", 15.0)
	await wait(1.0)
	await picture("olive_says")
	for i in 8:
		if not main.hud.is_open():
			break
		await tap_at(Vector2(195, 640))
		await wait(1.0)
	check(sim.state.people.has("olive"), "they have met")
	main.nipper.idea = Guide.ideas(sim, main.clock.now()).filter(func(i: Dictionary) -> bool: return i.id == "frogs")[0]
	main.nipper.help("frogs", Quests.Help.SHOWN)
	var goal: Vector2i = main.nipper._goal_tile()
	check(goal == main.ashore.part().spot("frog_1"), "Nipper points at the frog with the water: %s" % goal)
	sim.state.quiet.frogs = {"aims": [2.0, 2.0, 0.0, 0.0]}
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.get("at", "") == "spot:frog_3"), "and then at the third")


## The phone, a page or the home can take anybody away at any moment, and all of it still works after.
## Sent up and down again by hand. Nobody stays bent over the bowl afterwards.
func the_bowl() -> void:
	sim.state.quiet.frogs = {"aims": [2.0, 2.0, 2.0, 2.0], "open": true}
	frogs.begin()
	for goes: String in ["up", "down"]:
		main.walker.enter(frogs.BY_BOWL, river.at, river.can_walk)
		frogs._touch_bowl()
		check(main.person.action == "pat" and frogs._busy, "a hand on the bowl sends the pool %s" % goes)
		await wait(1.0)
		check(main.person.action == "", "and then they stand up")
		await until(func() -> bool: return not frogs._busy, "it has gone %s" % goes, 20.0)
	await wait(2.0)


func called_away() -> void:
	sim.state.quiet.frogs = {"aims": [2.0, 2.0, 2.0, 1.0]}
	frogs.begin()
	main.walker.enter(frogs.STAND[3], river.at, river.can_walk)
	await wait(1.0)
	await tap_at(frog_at(3))
	await until(func() -> bool: return frogs._busy, "the bowl goes down", 25.0)
	await wait(1.0)
	frogs.begin()  # As when another home is opened, or this one again.
	check(frogs.is_low() and frogs._low == 1.0 and not frogs._busy, "it is down when they are back")
	await wait(1.0)
	var bath := pastime("bath")
	sim.state.quiet.erase("bath")
	for at: float in [0.3, 1.0, 2.2, 3.6]:  # At four moments while the tap runs.
		main.walker.enter(Vector2i(5, -13), river.at, river.can_walk)
		bath.enter(river)
		await until(func() -> bool: return bath.on, "in", 10.0)
		await wait(1.0)
		bath._turn_tap()
		await wait(at)
		bath.leave()
		await wait(0.5)
		check(main.mode == main.Mode.SHORE and bath._root == null and main.walker.tile == Vector2i(5, -13), "out again after %.1f s" % at)
		check(bath._told() == 0, "nothing told that was not seen")
	await wait(4.0)
	bath.enter(river)
	await until(func() -> bool: return bath.on, "in once more", 10.0)
	bath._get_in()
	await wait(1.5)
	bath.back()
	await until(func() -> bool: return not bath.on, "and out of the warm one by the button", 10.0)
	await wait(1.5)
	check(main.person.action == "" and not main.walker.is_seated(), "on their feet")


func at_home() -> void:
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	light("day")
	var tin := put("tin_bath", Vector2i(2, 1))
	await wait(1.5)
	if not main.crabs.at_home.pals.is_empty():
		check(main.crabs.at_home._bathes(main.crabs.at_home.pals[0]), "a small crab has a bath")
	main._touch_thing(tin)
	await wait(6.0)
	main.walker.enter(Vector2i(2, 3), main.home.tile_middle, main.open_at_home)
	main.view.zoom = 0.30
	await wait(3.0)
	await picture("home")
	check(main.furniture.sets.garden.life.are_at(tin) > 0, "birds come to the tin bath")
	await wait(6.0)
	await picture("home_later")
