extends "res://tests/pastime_kit.gd"
## The footprints on Long Sand and the hut they lead to, played with a thumb, and the big teapot at home.

var prints: Pastime
var room: Pastime
var beach: Shore


## The game without the main story: the hut is looked round without the story waiting for its part.
func _init() -> void:
	Story.switch(false)


func play() -> void:
	prints = pastime("prints")
	room = pastime("hut")
	light("night" if wants("night") and not only.is_empty() else "day")
	sim.mark_seen("made")
	sim.state.secrets.erase("s_teapot")
	await stand_on("long_sand")
	beach = main.shore
	await wait(1.0)
	main.hud.hush()
	check(not prints.is_out() and prints._points().is_empty(), "nothing to follow before there is a teapot")
	sim.state.secrets.append("s_teapot")
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "prints"), "then it is an idea")
	sim.state.visit.number = 1
	var heard := [sim.state.people, sim.state.neighbours]
	sim.state.people = {}
	sim.state.neighbours = {}
	check(not prints.is_out(), "though not on the first visit, as long as nothing has been heard from anybody")
	sim.state.people = heard[0]
	sim.state.neighbours = heard[1]
	check(prints.is_out() == (Named.heard_all(sim) >= 4), "what has been heard counts as visits, as it does in the list")
	sim.state.visit.number = 4
	if wants("prints"):
		await follow()
	if wants("away"):
		await called_away()
	if wants("inside"):
		await inside()
	if wants("home"):
		await at_home()


func on_sand(p: Vector2) -> Vector2:
	return on_screen(prints._on_beach(p))


func begin_it() -> void:
	main.view.turn = PI
	await wait(1.5)
	await tap_at(on_sand(prints._spring()))
	await until(func() -> bool: return prints.on, "a touch on the last of them begins it", 20.0)
	await wait(2.5)


func follow() -> void:
	await wait(0.5)
	await picture("shore")
	await begin_it()
	await picture("begins")
	check(not prints.trail().is_empty(), "it shows which way to pull")
	# The wrong way, as far as it goes.
	await stroke([on_sand(prints._spring()), on_sand(Vector2(-3.0, 3.4))], 1.0, false)
	await wait(2.6)
	await picture("wrong")
	touch(on_sand(Vector2(-3.0, 3.4)), false)
	check(prints._at() == 0 and prints._front.distance_to(prints.START) <= prints.REACH + 0.1, "it only runs so far, and finds nothing")
	await wait(3.0)
	for i in 4:
		var c: Curve2D = prints.curve(prints.BOOTS[i])
		var path := []
		for k in 6:
			path.append(on_sand(c.sample_baked(c.get_baked_length() * k / 5.0)))
		if i == 1:  # A touch does as well as a pull.
			while prints._at() == 1:
				await tap_at(on_sand(prints.HOLLOWS[1]))
				await wait(1.5)
		else:
			await stroke(path, 1.8, false)
			if i == 0:
				await picture("runs")
			await until(func() -> bool: return prints._at() == i + 1, "the water finds hollow %d" % (i + 1), 8.0)
			touch(path[-1], false)
		await wait(2.4 if i < 3 else 0.6)
		await picture("hollow_%d" % (i + 1))
		if i == 1:
			main.pastimes.leave()
			await wait(0.6)
			await through_file()
			check(prints._at() == 2, "and it is kept")
			await begin_it()
			await picture("later")
	await until(func() -> bool: return prints._slid > 0.4, "the sand gives way", 10.0)
	await picture("slides")
	await until(func() -> bool: return not prints.on, "and it is over", 12.0)
	await wait(1.5)
	check(prints.is_open() and sim.seen("hut_open") and main.mode == main.Mode.SHORE, "with the hut open")
	check(main.view.shot == "hut", "and in view")
	await picture("open")


func called_away() -> void:
	var was: Dictionary = prints.kept().duplicate()
	prints.kept().clear()
	prints.kept().at = 3
	await through_file()
	main.view.reframe("shore")
	main.walker.enter(Vector2i(8, 7), beach.at, beach.can_walk)
	await begin_it()
	prints._to = prints.HOLLOWS[3]
	await until(func() -> bool: return prints._busy, "the last hollow", 10.0)
	main.pastimes.leave()
	await wait(0.5)
	check(prints.is_open() and prints._slid == 1.0, "left in the middle of it, the hut is open all the same")
	prints.kept().merge(was, true)


func in_room(at: Vector3) -> Vector2:
	return on_screen(room._root.global_transform * at)


func inside() -> void:
	if not prints.is_open():
		sim.state.quiet.prints = {"at": 4.0, "open": true}
		prints.begin()
		sim.mark_seen("hut_open")
	main.walker.enter(Vector2i(9, 6), beach.at, beach.can_walk)
	main.view.reframe("hut")
	await wait(2.5)
	await tap_at(on_screen(prints._door()))
	await until(func() -> bool: return room.on, "a touch on the hatch goes down", 20.0)
	await wait(3.5)
	await picture("room")
	await tap_at(in_room(HutModels.POT + Vector3(0, 0.45, 0)))
	await wait(3.0)
	check(not main.hud.is_open() and not room._has_pot(), "the teapot waits until it has been told")
	for i in 3:
		check(room._which == i and not room._right, "picture %d hangs askew" % (i + 1))
		var middle := in_room(HutModels.HANGS)
		if i == 1:
			for k in 12:
				if room._right:
					break
				await tap_at(middle)
				await wait(1.2)
		else:
			for k in 12:
				if room._right:
					break
				var way := -signf(room._turn)
				await stroke([middle, middle + Vector2(way * 40.0, 0)], 0.7)
				await wait(0.4)
				if k == 1:
					await picture("askew_%d" % (i + 1))
		check(room._right and room.told() == i + 1, "and comes right")
		await wait(2.0)
		await picture("told_%d" % (i + 1))
		if i < 2:
			await tap_at(middle)
			await until(func() -> bool: return room._swaps < 0 and room._which == i + 1, "the next one comes down", 8.0)
	await wait(1.0)
	await tap_at(in_room(HutModels.POT + Vector3(0, 0.45, 0)))
	await until(func() -> bool: return main.hud.is_open(), "the teapot asks", 12.0)
	await picture("pot")
	room._take()
	await wait(3.0)
	check(sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == "big_teapot"), "and goes home")
	await tap_at(in_room(HutModels.EXIT))
	await until(func() -> bool: return not room.on, "up the ladder", 12.0)
	await wait(2.0)
	check(main.walker.tile == HutModels.BY_HATCH and main.mode == main.Mode.SHORE, "onto the sand")
	check(sim.seen("told:hut"), "and it has been told")
	await picture("outside")


## A free tile, with nothing left standing round it.
func roomy() -> Vector2i:
	var at: Vector2i = main.free_tile_near(Vector2i(3, 4))
	var away := func(t: Dictionary) -> bool: return maxi(absi(int(t.tile[0]) - at.x), absi(int(t.tile[1]) - at.y)) > 2
	sim.state.home.items = sim.state.home.items.filter(away)
	sim.state.home.plants = sim.state.home.plants.filter(away)
	main.home.refresh()
	return at


func at_home() -> void:
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id != "big_teapot")
	if main.mode == main.Mode.SHORE:
		main.ashore.go_up()
		await quickly(func() -> bool: return main.mode == main.Mode.HOME, "home again")
	var pot := put("big_teapot", roomy())
	await wait(1.0)
	main.hud.hush()
	main.uses._big_teapot(pot)
	await wait(0.5)
	check(main.hud.toast_text() != "", "it says something")
	var small: SmallCrabs = main.crabs.at_home
	load("res://tests/crab_film.gd").fill(main, ["garden", "teacup", "berry", "reed"])
	await quickly(func() -> bool: return small.pals.size() >= 3, "small crabs about")
	main.hud.hush()
	check(small.pals.any(func(p: SmallCrabs.Pal) -> bool: return small._waits_for_the_pot(p) and (p.next.has("on") or int(p.perch.get("uid", -1)) == int(pot.uid))), "there is a way to it")
	await until(func() -> bool: return small.is_taken(int(pot.uid)), "somebody small gets in", 20.0)
	var others := small.pals.filter(func(p: SmallCrabs.Pal) -> bool: return int(p.perch.get("uid", -1)) != int(pot.uid))
	if not others.is_empty():
		await until(func() -> bool: return others.any(func(p: SmallCrabs.Pal) -> bool: return small._waits_for_the_pot(p)), "and the next one waits", 8.0)
	await wait(2.0)
	main._close_on = main.home.things[int(pot.uid)].position + Vector3(0, 0.4, 0)
	main._close_for = 6.0
	await wait(3.0)
	await picture("home")
