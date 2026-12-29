extends "res://tests/pastime_kit.gd"
## The old ferry landing at River Mouth, played with a thumb: three lamps to turn, the boathouse and the bucket.

var lamps: Pastime
var river: Shore


func play() -> void:
	lamps = pastime("lamps")
	light("night" if wants("night") and not only.is_empty() else "day")
	await stand_on("river_mouth")
	river = main.shore
	await wait(1.0)
	main.hud.hush()
	if wants("lamps"):
		await the_lamps()
	if wants("closed"):
		await closed_as_the_last_one_turned()
	if wants("inside"):
		await inside()
	if wants("waits"):
		await waits()
	if wants("lit"):
		await lit()


func world(at: Vector3) -> Vector2:
	return on_screen(river.global_transform * at)


func the_lamps() -> void:
	main.walker.enter(Vector2i(7, 12), river.at, river.can_walk)
	await wait(2.0)
	await picture("before")
	for i in 3:
		while not lamps.is_right(i):
			var was: int = lamps._aims[i]
			await tap_at(world(BoathouseModels.LAMPS[i]))
			await until(func() -> bool: return lamps._aims[i] != was, "lamp %d turns" % (i + 1), 20.0)
			await wait(1.5)
			await picture("lamp_%d_%d" % [i + 1, lamps._aims[i]])
		await wait(1.5)
		await picture("lit_%d" % (i + 1))
	await until(func() -> bool: return lamps.is_open() and not lamps._busy, "the door opens", 12.0)
	await wait(1.0)
	await picture("open")


## The side a lamp shows is kept at once, and the door only heard of it when the turn was over.
func closed_as_the_last_one_turned() -> void:
	sim.state.quiet.lamps = {"aims": [0.0, 1.0, 1.0]}
	lamps.begin()
	main.walker.enter(lamps.STAND[2], river.at, river.can_walk)
	await wait(1.0)
	check(not lamps.is_open(), "with two of them right it is shut")
	lamps._turn(2)
	await wait(0.2)
	check(lamps.is_right(2) and not lamps.is_open(), "the third is on its way round")
	await through_file()
	await until(func() -> bool: return lamps.is_open() and not lamps._busy, "the door opens all the same", 12.0)


func in_room(at: Vector3) -> Vector2:
	return on_screen(pastime("boathouse")._root.global_transform * at)


func doors_open() -> void:
	if not lamps.is_open():
		sim.state.quiet.lamps = {"aims": [0.0, 1.0, 2.0], "open": true}
		lamps.begin()


func inside() -> void:
	doors_open()
	var room := pastime("boathouse")
	main.walker.enter(Vector2i(11, 12), river.at, river.can_walk)
	await wait(2.0)
	await tap_at(world(BoathouseModels.DOOR + Vector3(0, 0.8, 0)))
	await until(func() -> bool: return room.on, "a touch on the door goes in", 20.0)
	await wait(4.0)
	await picture("room")
	await tap_at(in_room(room._lantern.position))
	await until(func() -> bool: return room._burns, "a touch lights the lantern", 20.0)
	await until(func() -> bool: return room._told() == 1, "it shows the first of them", 6.0)
	await wait(1.0)
	await picture("told_1")
	for i in 2:
		while room._to < room.MARKS[i + 1] - 0.5:
			var from := in_room(room._lantern.position)
			await stroke([from, from - Vector2(0, 160)], 0.8)
			await wait(0.4)
		await until(func() -> bool: return room._told() == i + 2, "and the next, further up", 8.0)
		await wait(1.5)
		await picture("told_%d" % (i + 2))
	for i in 4:
		if room._busy:
			break
		await tap_at(in_room(room._lantern.position))
		await wait(1.5)
	await until(func() -> bool: return room._drawn > 0.4, "the sail is pulled aside", 8.0)
	await picture("sail")
	await until(func() -> bool: return room.kept().get("seen", false), "and somebody looks in", 15.0)
	await wait(1.0)
	await picture("looks")
	await until(func() -> bool: return not room._busy, "all said", 10.0)
	await tap_at(in_room(room._lantern.position))
	await until(func() -> bool: return room._hang < 1.4, "from the top it comes down again", 10.0)
	await wait(1.0)
	await tap_at(in_room(BoathouseModels.BUCKET + Vector3(0, 0.3, 0)))
	await until(func() -> bool: return main.hud.is_open(), "the bucket asks", 12.0)
	await wait(0.6)
	await picture("bucket")
	room._take()
	await wait(3.0)
	check(sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == "ferry_bucket"), "and goes home")
	main.walker.go([BoathouseModels.ENTRY] as Array[Vector2i], false)
	await wait(3.0)
	await tap_at(in_room(BoathouseModels.EXIT))
	await until(func() -> bool: return not room.on, "out at the door", 12.0)
	await wait(2.0)
	check(main.walker.tile == Vector2i(12, 12) and main.mode == main.Mode.SHORE, "onto the boards")
	await picture("outside")


## Bartle asks to be shown inside. He gets a bench there, sees who looks in, and the lantern stays lit.
func waits() -> void:
	doors_open()
	var room := pastime("boathouse")
	var now: float = main.clock.now()
	sim.state.quiet.boathouse = {"told": 3.0, "seen": true, "bucket": true}
	for step: String in ["boathouse_open", "boathouse", "told:boathouse"]:
		sim.mark_seen(step)
	sim.state.choices.c_lamp = "lit"
	sim.talk("bartle")
	Favours.tell(sim, "m_boathouse", now)
	sim.state.favours.asked.erase(FerryHouse.ASKS)
	sim.state.favours.done.erase("f_sandwich")
	check(not Deeds.met(sim, Favours.all()[FerryHouse.ASKS].after), "he doesn't ask before his meal is settled")
	Favours.finish(sim, "f_sandwich", now)
	check(Deeds.met(sim, Favours.all()[FerryHouse.ASKS].after), "and then he does")
	river.show_life(sim)
	main.walker.enter(Vector2i(6, 12), river.at, river.can_walk)
	Favours.ask(sim, FerryHouse.ASKS, now)
	check(river.spot("bartle") == Vector2i(3, 12), "he asks by his cases")
	await until(func() -> bool: return river.spot("bartle") == FerryHouse.DOOR and not river.led.has("bartle"), "he walks over to the door", 40.0)
	main.walker.enter(Vector2i(11, 12), river.at, river.can_walk)
	await wait(2.0)
	await picture("at_door")
	await tap_at(world(BoathouseModels.DOOR + Vector3(0, 0.8, 0)))
	await until(func() -> bool: return room.on, "a touch on the door goes in", 20.0)
	await until(func() -> bool: return main.hud.is_open(), "he has come in as well, and says something", 20.0)
	await picture("he_is_in")
	await read_on()
	sim.state.bag.materials.erase("planks")
	sim.state.bag.materials.driftwood = 2
	sim.state.pack = {"driftwood": 2}
	sim.had = sim.state.bag.materials.duplicate()
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id != "bench")
	await wait(1.0)
	check(room.next_step().get("say", "") == "Make a bench: 3 wood", "what to do is on the button: %s" % room.next_step())
	room.next_step().do.call()
	await wait(0.5)
	check(not FerryHouse.is_lit(sim) and "wood" in main.hud.toast_text(), "with too little wood it says so: %s" % main.hud.toast_text())
	await picture("too_little")
	sim.state.bag.materials.driftwood = 4  # As if picked up on the beach.
	await wait(1.0)
	await picture("button")
	room.next_step().do.call()
	check(FerryHouse.is_lit(sim) and int(sim.state.bag.materials.driftwood) == 1 and sim.stored_count("bench") == 0, "a bench is made and stands there")
	await until(func() -> bool: return room._sat and main.hud.is_open(), "he sits down on it", 20.0)
	await wait(0.8)
	await picture("sits")
	await read_on()
	check(room.also().is_empty() or room.also().say == "Move the bench", "it can go somewhere else")
	for i in 3:
		room._move_bench()
		await wait(1.2)
		await picture("moved_%d" % i)
	await tap_at(in_room(room._bench.position + Vector3(0, 0.25, 0)) + Vector2(0, 6))
	await until(func() -> bool: return main.walker.is_seated() or main.hud.is_open(), "a touch on it sits down", 12.0)
	if main.hud.is_open():
		main.hud.close()
	await wait(1.0)
	await picture("both_sit")
	check(room.next_step().get("say", "") == "Touch the lantern", "then the lantern: %s" % room.next_step())
	for i in 14:
		if room._busy:
			break
		await tap_at(in_room(room._lantern.position))
		await wait(1.6)
	await until(func() -> bool: return room._up >= 1.0, "somebody looks in", 20.0)
	await picture("he_sees")
	await until(func() -> bool: return main.hud.is_open(), "he has something to say about it", 25.0)
	await read_on()
	check(Favours.of(sim).done.has(FerryHouse.ASKS), "and that settles it")
	await until(func() -> bool: return absf(room._hang - room.STAYS_AT) < 0.2, "the lantern hangs over the bench", 10.0)
	await wait(5.0)
	await picture("stays")
	room.back()
	await until(func() -> bool: return not room.on and main.mode == main.Mode.SHORE, "out at the door", 12.0)
	await wait(1.0)
	check(pastime("lamps")._window[1].visible, "the window is lit")
	check(not main.arrivals.is_showing() or "sit on" not in str(main.arrivals._now), "nothing asks for what is there")
	await picture("window")


## Afterwards: he walks back, and it all stands there from then on.
func lit() -> void:
	doors_open()
	var now: float = main.clock.now()
	sim.state.quiet.boathouse = {"told": 3.0, "seen": true, "bucket": true}
	for step: String in ["boathouse_open", "boathouse", "told:boathouse"]:
		sim.mark_seen(step)
	sim.state.choices.c_lamp = "lit"
	sim.talk("bartle")
	for step: String in [FerryHouse.SHOWN, FerryHouse.DONE]:
		sim.state.steps_seen.erase(step)
	sim.state.favours.done.erase(FerryHouse.ASKS)
	Favours.ask(sim, FerryHouse.ASKS, now)
	river.show_life(sim)
	check(river.spot("bartle") == FerryHouse.DOOR, "whoever comes ashore later finds him at the door")
	await wait(1.0)
	sim.state.bag.stored_items.append({"id": "bench", "from_place": "long_sand", "skin": null})
	check(FerryHouse.put(sim, 0, now), "a bench out of the satchel does as well")
	Favours.finish(sim, FerryHouse.ASKS, now)
	await until(func() -> bool: return river.spot("bartle") == Vector2i(3, 12) and not river.led.has("bartle"), "he goes back to his cases", 40.0)
	await picture("window_after")
	await through_file()
	river = main.shore
	await wait(1.0)
	check(FerryHouse.is_lit(sim) and pastime("lamps")._window[1].visible, "it is lit after the game was closed too")
	pastime("boathouse").enter(river)
	await until(func() -> bool: return pastime("boathouse").on, "in again", 12.0)
	await wait(3.0)
	check(pastime("boathouse")._burns and pastime("boathouse")._him == null and main.hud.toast_text() == main.words.boathouse.waits.after, "the lantern is still lit, and nobody is in: %s" % main.hud.toast_text())
	await picture("later")
	pastime("boathouse").back()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "and out", 12.0)


## Touches somebody's words away, one after another.
func read_on() -> void:
	for i in 12:
		if not main.hud.is_open():
			return
		await tap_at(Vector2(195, 420))
		await wait(0.7)
	check(not main.hud.is_open(), "the words come to an end")
