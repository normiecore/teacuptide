extends "res://tests/pastime_kit.gd"
## Washing Cove, played with a thumb: the line, the boxes in the cupboard, and Nell at the end of the jetty.

var cove: Shore


## The game without the main story: the washing and the jetty by their own rules, before the story had a part for them.
func _init() -> void:
	Story.switch(false)


func play() -> void:
	light("day")
	if wants("before"):
		await before()
	for what: String in Guide.OTHERS:
		sim.mark_seen(what)
	sim.talk("nell")
	sim.choose("c_boat", "leave", 0.0)
	await stand_on("washing_cove")
	cove = main.shore
	await wait(1.0)
	main.hud.hush()
	if wants("line"):
		await the_line()
	if wants("cupboard"):
		await the_cupboard()
	if wants("jetty"):
		await the_jetty()


func idea() -> Array:
	return Guide.ideas(sim, main.clock.now()).map(func(i: Dictionary) -> String: return i.id)


func the_door() -> Vector2:
	return on_screen(pastime("washing")._door_at())


## Until the other five are told it is only washing, and only a cupboard.
func before() -> void:
	for what: String in Guide.OTHERS.slice(0, 4):
		sim.mark_seen(what)
	await stand_on("washing_cove")
	cove = main.shore
	var line := pastime("washing")
	check(not line._picture.visible, "the picture isn't out yet")
	check(not idea().has("washing"), "and nothing is said about it")
	check(main.shore.people.get("nell") == null or not pastime("jetty").is_next(), "Nell has her usual things to say")
	main.walker.enter(line.BY_DOOR, cove.at, cove.can_walk)
	await wait(2.0)
	await picture("shut")
	await tap_at(the_door())
	await wait(3.0)
	check(not pastime("cupboard").on and not line.on, "the cupboard stays shut")
	main.ashore.go_up()
	await quickly(func() -> bool: return main.mode == main.Mode.HOME and not main.walker.is_walking(), "back up")


func the_line() -> void:
	var line := pastime("washing")
	check(line._picture.visible, "the picture is out")
	check(idea().has("washing"), "and it is the thing to look at")
	main.walker.enter(line.STAND, cove.at, cove.can_walk)
	await wait(2.0)
	await tap_at(on_screen(line._hangs_at(2)))
	await until(func() -> bool: return line.on, "a touch on the washing", 12.0)
	await wait(3.0)
	await picture("line")
	var was: Array = line._order.duplicate()
	await tap_at(on_screen(line._hangs_at(was[0])))
	await wait(1.0)
	check(line._place_of(was[0]) == 1, "a touch moves it one along")
	for place in 5:
		var thing: int = line.WANTED[place]
		if line._place_of(thing) != place:
			var from := on_screen(line._hangs_at(thing))
			var to := on_screen(line.cove.global_transform * CoveModels.along(line._a, line._b, line.SAG, line.PLACES[place]))
			await stroke([from, Vector2(to.x, from.y)], 0.7)
			await wait(1.0)
		check(line._place_of(thing) == place, "place %d has what the picture has" % (place + 1))
		if place == 1:
			await picture("two_right")
			line.leave()
			await through_file()
			check(line._place_of(line.WANTED[1]) == 1, "it hangs as it was left")
			line.start()
			await wait(3.0)
		if line.is_open():
			break
	check(line.is_open() and sim.seen("cupboard_open"), "and the line lets go")
	line.leave()
	await wait(1.0)
	check(line._swung == 1.0 and not line._tied.visible, "left in the middle, the door is open all the same")
	# Called away with the last thing held over its place: all five are right, and nothing has let go yet.
	sim.state.quiet.washing.erase("open")
	await through_file()
	line.start()
	await wait(1.0)
	check(line.is_open(), "all five right from the start open it too")
	await wait(3.0)
	await picture("sees")
	await until(func() -> bool: return not line.on, "the door has opened", 20.0)
	await picture("door")
	check(idea().has("cupboard") and not idea().has("washing"), "the cupboard is next")


func the_cupboard() -> void:
	var room := pastime("cupboard")
	if not pastime("washing").is_open():
		sim.state.quiet.washing = {"open": true}
		sim.mark_seen("cupboard_open")
		pastime("washing").begin()
	main.walker.enter(pastime("washing").BY_DOOR, cove.at, cove.can_walk)
	await wait(2.0)
	await tap_at(the_door())
	await until(func() -> bool: return room.on, "a touch on the door goes in", 12.0)
	await wait(3.0)
	await picture("room")
	for i in 6:
		var at := on_screen(room._root.global_transform * (CupboardModels.TOWER + Vector3(0, room._top(i) + CupboardModels.BOXES[i].y * 0.6, CupboardModels.BOXES[i].x)))
		if i % 2:
			await stroke([at, at - Vector2(0, 110)], 0.4)
		else:
			await tap_at(at)
		await until(func() -> bool: return room._opened == i + 1, "box %d opens" % (i + 1), 9.0)
		await wait(1.6)
		await picture("box_%d" % (i + 1))
	await until(func() -> bool: return not room._busy, "all said", 6.0)
	await tap_at(on_screen(room._root.global_transform * (room._cup.position + Vector3(0, 0.1, 0))))
	await until(func() -> bool: return main.hud.is_open(), "the cup asks", 9.0)
	await wait(0.6)
	await picture("cup")
	room._take()
	await until(func() -> bool: return not room.on, "and out with it", 9.0)
	await wait(1.5)
	check(main.mode == main.Mode.SHORE and sim.seen("cup_found"), "back in the cove with the cup")
	check(idea().has("jetty"), "and somebody to take it to")


func the_jetty() -> void:
	var end := pastime("jetty")
	for what: String in ["cupboard_open", "cup_found"]:
		sim.mark_seen(what)
	Cove.stand_nell(cove, sim)
	check(end.is_next(), "she is waiting")
	main.islanders.talk("nell")
	await wait(2.0)
	check(end.on, "a word with her is the end of it")
	await until(func() -> bool: return cove.people.nell.action != "", "she holds the cup", 5.0)
	end.back()
	await wait(1.0)
	check(cove.people.nell.action == "", "she lets her arms down when they go")
	check(end.is_next() and not sim.seen("told:cup"), "called away in the middle, she is there again")
	main.islanders.talk("nell")
	for i in 90:
		if not end.on:
			break
		await wait(1.0)
		if main.hud.is_open():
			if i % 3 == 0:
				await tap_at(Vector2(195, 700))
		elif end._touch > 0.5 and end._give > 0.95 and pictures != "":
			await picture("fits_%d" % i)
	check(not end.on and sim.seen("told:cup"), "all of it is told")
	check(sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "first_cup").size() == 1, "one cup goes home")
	await wait(2.0)
	await picture("after")
	check(not end.is_next(), "and Nell has her usual things to say again")
	check(not idea().has("jetty"), "with nothing left to be told")
	main.ashore.go_up()
	await quickly(func() -> bool: return main.mode == main.Mode.HOME and not main.walker.is_walking(), "home")
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id != "first_cup")
	var cup := put("first_cup", Vector2i(4, 4))
	main.uses.touch(cup, Vector2.ZERO)
	await wait(1.6)
	check(pictures != "" or main.crab.tap_claw > 0.0, "the crab knows it")
	await picture("home")
