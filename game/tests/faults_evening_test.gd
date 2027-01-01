extends "res://tests/evening_kit.gd"
## Faults in what came on the evening of 23 December: the string into the clouds, the listening shell, the plug, the cup's
## bites and the chamber under the caves, when something comes in between.


## Down the steps and away again before the page has turned.
func case_the_page_turns_for_somebody_else() -> void:
	for how in 3:
		var it: Pastime = await ashore_for("chamber")
		it.enter(main.shore)
		await wait([0.05, 0.3, 0.6][how])
		await close_and_open()
		await wait(3.0)
		check_outside("chamber, closed after %d" % how)


## Somebody who went up right after the third picture never heard the crab answer. It was never told again.
func case_the_answer_is_not_lost() -> void:
	var it: Pastime = await ashore_for("chamber", func() -> void: Calm.part(sim, "chamber").told = 2)
	await begin(it)
	await wait(2.0)
	it._strike()
	await until(func() -> bool: return it._told() == 3, "the third picture", 20.0)
	await wait(1.0)
	it.leave()
	await wait(2.0)
	await begin(it)
	await wait(8.0)
	it._strike()
	await until(func() -> bool: return main.hud.toast_text().contains(sim.state.crab.name), "the crab answers the next time", 20.0)
	check(not main.hud.is_open(), "before anybody is asked about the bell")
	await wait(8.0)
	it._strike()
	await until(func() -> bool: return main.hud.is_open(), "and then it is asked", 20.0)


## A picture whose words nobody had seen yet counted as told.
func case_a_picture_is_told_with_its_words() -> void:
	Story.switch(false)  # With it the first touch shows the whole scene.
	var it: Pastime = await ashore_for("chamber")
	await begin(it)
	await wait(2.0)
	it._strike()
	await until(func() -> bool: return it._row == 1, "the worms begin", 20.0)
	it.leave()
	await wait(1.0)
	check(it._told() == 0, "it waits where it was left")


## Taken home, and up the steps at once.
func case_the_bell_comes_along() -> void:
	var it: Pastime = await ashore_for("chamber", func() -> void: Calm.part(sim, "chamber").merge({"told": 3, "answered": true}, true))
	await begin(it)
	await wait(1.0)
	it._take()
	await process_frame
	it.leave()
	await wait(2.0)
	await close_and_open()
	check(sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "deep_bell").size() == 1, "there is one bell")
	check(it._has_bell(), "and none down there")


## Words that open while somebody is on the way there were shut unread when they arrived, and what follows from them never came.
func case_words_are_not_shut_by_arriving() -> void:
	for id: String in ["shell", "string", "plug"]:
		var it: Pastime = await ashore_for(id)
		main.walker.enter(main.shore.free_near(it.STAND + Vector2i(0, 2)) if main.shore.has_method("free_near") else it.STAND, main.shore.at, main.shore.can_walk)
		var read := [false]
		main.walker.go([it.STAND] as Array[Vector2i], false, func() -> void: pass)
		await until(func() -> bool: return not main.walker.is_walking(), "standing there")
		await wait(1.0)
		var at := func() -> Vector2: return on_screen(it._mouth() if id == "shell" else it._shore.to_global(it.POOL) if id == "plug" else it._shore.to_global(it._foot() + Vector3(0, 0.6, 0)))
		main.walker.enter(it.STAND + Vector2i(0, 1), main.shore.at, func(_t: Vector2i) -> bool: return true)
		await bring(at)
		await tap_at(at.call())
		main.hud.open_talk("", ["Words."], func() -> void:
			read[0] = true
			main.hud.close())
		await wait(5.0)
		check(main.hud.is_open() and not it.on, "%s: the words stay" % id)
		main.hud.close()


## Homes in which the slab had already rolled aside.
func case_an_open_door_leads_down() -> void:
	for file: String in DirAccess.get_files_at("res://tests/homes/"):
		if not file.ends_with(".json"):
			continue
		var was := SaveFile.decode(FileAccess.get_file_as_string("res://tests/homes/" + file))
		if "water" not in was.steps_seen or not was.places.has("sounding_caves") and file < "20261222.2117":
			continue
		if "s_marks" not in was.secrets:
			was.secrets.append("s_marks")
		was.crab.place = "sounding_caves"
		was.crab.next_place = sim.content.neighbours("sounding_caves")[0]
		was.crab.merge({"state": "resting", "walk_started_utc": null, "arrived_utc": GameClock.time() - 60.0, "leaves_utc": GameClock.time() + 90000.0, "rest_until_utc": GameClock.time() - 10.0}, true)
		was.test_skip_seconds = 0.0
		was.last_seen_utc = GameClock.time() - 5.0
		await open_home(was)
		while main.hud.is_open():
			main.hud.close()
			await wait(0.5)
		if sim.state.crab.place != "sounding_caves" or sim.is_walking():
			check(false, "%s: the crab is at %s" % [file, sim.state.crab.place])
			continue
		await go_ashore()
		check(main.shore.extras.way_light.visible, file + ": light comes up the steps")
		var steps: Array = main.stories.points(main.shore).filter(func(p: Array) -> bool: return p[0] == "marks")
		var at := func() -> Vector2: return on_screen(steps[0][1])
		await bring(at)
		await tap_at(at.call())
		await until(func() -> bool: return pastime("chamber").on, file + ": a touch goes down", 30.0)
		await wait(2.0)
		check(pastime("chamber")._bell != null, file + ": the bell hangs there")
		main.pastimes.now.back()
		await until(func() -> bool: return main.mode == main.Mode.SHORE, "up again", 20.0)
		check(main.shore.can_walk(main.walker.tile), file + ": on the ground")


## Somebody had just pulled at the cup of the last home, and the next home's cup counted that as being quick.
func case_a_pull_stays_with_its_home() -> void:
	await quiet_home()
	var cup: Pastime = pastime("cup")
	cup._quick = true
	cup._again = 5.0
	cup._bite._go(Bite.PULLING)
	await quiet_home()
	check(not cup._quick and cup._again <= 0.0 and not cup._bite.in_time() and cup._bite.stage != Bite.PULLING, "it starts afresh")


## The crab answered the bell over a page that had been opened meanwhile.
func case_the_answer_waits_for_nobody_reading() -> void:
	await quiet_home([["deep_bell", 2, 3]])
	main.uses._bell(thing("deep_bell"))
	await wait(0.5)
	main.hud.open_talk("", ["Words."], main.hud.close)
	await wait(2.5)
	check(main.hud.is_open() and not main.hud.toast_text().contains(sim.state.crab.name), "nothing is said over it")
	main.hud.close()


## The bell struck, the way up touched twice, and the phone put away, all while the page turns.
func case_the_chamber_is_left_in_a_hurry() -> void:
	var it: Pastime = await ashore_for("chamber", func() -> void: Calm.part(sim, "chamber").merge({"told": 3, "answered": true}, true))
	for how in 3:
		await begin(it)
		await wait(1.5)
		it.back()
		await wait([0.0, 0.1, 0.4][how])
		it.back()
		it._strike()
		if how == 2:
			await put_away(30.0)
		await until(func() -> bool: return not it.on and main._page <= 0.0, "up the steps", 20.0)
		await wait(8.0)
		check(not main.hud.is_open(), "nobody is asked about the bell up here")
		main.hud.close()
		check_outside("in a hurry, %d" % how)
		if main.mode != main.Mode.SHORE:
			await go_ashore()
