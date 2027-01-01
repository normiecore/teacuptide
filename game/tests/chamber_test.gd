extends "res://tests/pastime_kit.gd"
## The quiet chamber under the Sounding Caves, played with a thumb: the stone that shivers, the way down, the water, the
## bell's three pictures, jumping in, taking the bell home and hearing the crab answer it.

var room: Pastime


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func play() -> void:
	room = pastime("chamber")
	light("day")
	await stand_on("sounding_caves")
	if wants("way"):
		await the_way_in()
	if wants("room"):
		await the_room()
	if wants("home"):
		await at_home()
	if wants("away"):
		await called_away()
	if wants("twice"):
		await rung_twice()


func world(at: Vector3) -> Vector2:
	return on_screen(room._root.global_transform * at)


func here_is(id: String) -> Callable:
	return func() -> Vector2:
		for p: Array in main.stories.points(main.shore):
			if p[0] == id:
				return on_screen(p[1])
		return Vector2.INF


func the_way_in() -> void:
	main.walker.enter(Vector2i(9, 7), main.shore.at, main.shore.can_walk)
	await wait(2.5)
	main.stories._hum = 0.0
	await wait(1.1)
	check(main.stories._shiver > 0.0 and is_instance_valid(main.stories._glow) and main.stories._glow.visible, "the stone that hums can be seen to")
	await picture("shiver")
	main.stories._touch("marks", main.shore)
	await wait(0.5)
	check(not room.on, "nobody goes through a shut slab")
	main.stories.go_to(Headland.HUM)
	await until(func() -> bool: return "s_marks" in sim.state.secrets, "the right stone opens the slab", 30.0)
	await wait(1.0)
	while main.hud.is_open():
		await tap_at(Vector2(195, 420))
		await wait(0.4)
	main.walker.go([Vector2i(11, 3)] as Array[Vector2i], false)
	await wait(3.5)
	await picture("open")
	await tap_at(here_is("marks").call())
	await until(func() -> bool: return room.on, "a touch on the steps goes down them", 20.0)
	await until(func() -> bool: return sim.seen("below"), "and that is remembered", 20.0)


func the_room() -> void:
	if not room.on:
		if "s_marks" not in sim.state.secrets:
			sim.find_secret("s_marks", main.clock.now())
			main.shore.show_life(sim)
		main.pastimes.named("chamber").enter(main.shore)
		await until(func() -> bool: return room.on, "down the steps", 20.0)
	await wait(4.0)
	await picture("first")
	await tap_at(world(Vector3(0.2, ChamberModels.WATER, -0.6)))
	check(room._rings.size() > 0, "a touch on the water sends out a ring")
	await wait(1.0)
	await picture("ring")
	for n in 3:
		await wait(3.0)
		await tap_at(world(ChamberModels.BELL + Vector3(0, 0.7, 0)))
		await until(func() -> bool: return room._told() == n + 1, "picture %d is told" % (n + 1), 30.0)
		await wait(0.4)
		await picture("strike_%d" % (n + 1))
		await wait(6.5)
		check(room._row == n + 1, "the worms show picture %d" % (n + 1))
		await picture("worms_%d" % (n + 1))
	await wait(5.0)
	room._ray_t = 0.45
	await wait(0.6)
	await picture("ray")
	# In from the high place.
	await tap_at(world(ChamberModels.at(ChamberModels.LEDGE)))
	await until(func() -> bool: return main.walker.tile == ChamberModels.LEDGE and not main.walker.is_walking(), "up on the high flat place", 20.0)
	await wait(0.5)
	await picture("ledge")
	await tap_at(world(Vector3(0.3, ChamberModels.WATER, -0.8)))
	await wait(0.45)
	await picture("jump")
	await until(func() -> bool: return room._floats, "a touch on the water from there is a jump", 10.0)
	await wait(5.0)
	await picture("float")
	await tap_at(world(Vector3(0.0, 0.0, 2.6)))
	await wait(3.0)
	check(not room._floats and not ChamberModels.in_pool(main.person.position.x, main.person.position.z), "and out again")
	# The bell comes loose.
	var had: int = sim.state.bag.stored_items.size()
	await tap_at(world(ChamberModels.BELL + Vector3(0, 0.7, 0)))
	await until(func() -> bool: return main.hud.is_open(), "it asks about the bell", 20.0)
	await wait(0.6)
	await picture("ask")
	await press("Take it home")
	await wait(2.0)
	check(room._has_bell() and sim.state.bag.stored_items.size() == had + 1, "the bell is in the satchel, once")
	await picture("without")
	await tap_at(world(ChamberModels.BELL + Vector3(0, 0.4, 0)))
	await wait(9.0)
	check(room._row > 0 and room._told() == 3, "the worms still tell it")
	main.pastimes.now.back()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "up the steps", 20.0)
	await wait(1.0)
	check(main.person.get_parent() == main.shore and main.shore.can_walk(main.walker.tile), "back in the caves, on the ground")
	check(main.look._outside, "with the sky where it was")
	await picture("back")


func at_home() -> void:
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id != "deep_bell")
	var bell := put("deep_bell", Vector2i(2, 1))
	await wait(1.5)
	await picture("home")
	main.crab.happy = 0.0
	main._touch_thing(bell)
	await until(func() -> bool: return main.crab.happy > 0.0, "the crab answers its old bell", 8.0)


## The phone rings, or hours go by, at every awkward moment.
func called_away() -> void:
	sim.find_secret("s_marks", main.clock.now())
	for moment in 3:
		main.pastimes.leave()
		main.ashore.leave_now()
		main.set_mode(main.Mode.HOME)
		await stand_on("sounding_caves")
		sim.state.quiet.chamber = {"told": float(moment)}
		room.enter(main.shore)
		if moment > 0:
			await until(func() -> bool: return room.on, "down again", 20.0)
			await wait(1.0)
		if moment == 1:
			room._strike()
		if moment == 2:
			main.walker.enter(ChamberModels.LEDGE, ChamberModels.at, ChamberModels.can_walk)
			room._jump()
		await wait(0.3)
		main._come_back(main.clock.now())
		await wait(3.0)
		check(not room.on and room._root == null and main.person.get_parent() == main.home, "home and dry after moment %d" % moment)
		check(main.mode == main.Mode.HOME and main.look._outside, "with everything outside as it was")


## Rung again while the third picture is still being read, it is answered at once, and not a second time after that.
func rung_twice() -> void:
	main.pastimes.leave()
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await stand_on("sounding_caves")
	sim.state.quiet.chamber = {"told": 2.0}
	sim.state.steps_seen.erase("told:below")
	room.enter(main.shore)
	await until(func() -> bool: return room.on, "down for the third picture", 20.0)
	await wait(1.0)
	room._strike()
	await until(func() -> bool: return room._told() == 3 and not room._busy, "the third is told", 10.0)
	await wait(1.0)
	room._strike()
	await until(func() -> bool: return room._answered(), "rung again, the crab answers", 5.0)
	main.hud.hush()
	await wait(6.0)
	check(main.hud.toast_text() == "", "once: %s" % main.hud.toast_text())
