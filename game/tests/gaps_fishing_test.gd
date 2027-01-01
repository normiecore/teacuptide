extends "res://tests/faults.gd"
## Small promises about the shore and the sea that nobody had reported missing: what the tide left is spoken of as it is
## now, a find says what went into the satchel and it is that and a letter that wasn't answered can be.
##   scripts/test.py gaps_fishing


## Something the tide has left before, on this beach, with the player beside it.
func left(id: String, times: int) -> void:
	await home_at("washing_cove", func(s: Dictionary) -> void:
		s.created_utc = GameClock.time() - 90.0 * 86400.0
		s.tides = {"now": id, "drawn_utc": GameClock.time(), "done": false, "seen_utc": {}, "last_utc": {}, "times": {}, "letters": 3}
		if times > 0:
			s.tides.merge({"seen_utc": {id: 1.0}, "last_utc": {id: 1.0}, "times": {id: times}}, true)
			s.bag.keepsakes.append(Tides.all()[id].get("keepsake", "k_button")))
	for want: Dictionary in Tides.all()[id].get("after", []):
		if want.has("made"):
			sim._event(Deeds.EVENTS.made, want.made, 1.0)
	Tides.of(sim).merge({"now": id, "drawn_utc": main.clock.now(), "done": false}, true)
	main.tides.begin()
	main.ideas_on = false
	main.light_override = "day"
	sim.by_night = false
	await down()
	await until(func() -> bool: return main.tides.tile().x >= 0, "%s lies on the beach" % id)
	await wait(4.0)
	main.hud.hush()


func touch_find() -> void:
	main.sound.play("tap")
	main.walker.go([main.tides._find_tile] as Array[Vector2i], true, main.tides._reach)
	await wait(0.2)


func case_looked_at_again_it_is_as_it_is_now() -> void:
	for id: String in ["sandcastle", "fleet"]:
		for times: int in [1, 2]:
			await left(id, times)
			await touch_find()
			var said: String = main.words.tides[id].again[times - 1]
			await until(func() -> bool: return main.hud.toast_text() == said, "%s: %s" % [id, said], 20.0)
			main.hud.hush()
			await wait(1.0)
			await touch_find()
			await until(func() -> bool: return main.hud.toast_text() != "", "a second touch is answered", 20.0)
			check(main.hud.toast_text() == said, "%s, touched again after coming %d times before: %s" % [id, times, main.hud.toast_text()])


func case_a_find_says_what_went_into_the_satchel() -> void:
	for id: String in ["kite", "piece_china"]:
		await left(id, 1)
		var had: Dictionary = sim.state.bag.materials.duplicate()
		await touch_find()
		await until(func() -> bool: return sim.state.tides.done, "%s is met" % id, 20.0)
		await wait(0.5)
		var more := {}
		for m: String in sim.state.bag.materials:
			if int(sim.state.bag.materials[m]) != int(had.get(m, 0)):
				more[m] = int(sim.state.bag.materials[m]) - int(had.get(m, 0))
		check(main.hud._got.text.contains(Satchel.list(more)), "%s says what it gave: %s" % [id, more])
		check(not more.is_empty() and main.hud.toast_text() == main.words.tides[id].again[0], "%s is spoken of" % id)
	for id: String in Tides.all():
		if id.begins_with("piece_"):
			check(main.words.tides[id].again.all(func(t: String) -> bool: return ("stones" in t) == Tides.all()[id].gives.has("stone")), "%s speaks of what it leaves" % id)


func case_a_letter_waits_for_its_answer() -> void:
	await left("bottle", 1)
	Tides.of(sim).letters = 1
	await touch_find()
	await until(func() -> bool: return main.hud.is_open(), "it is read", 20.0)
	for i in 12:
		if button("Not this time"):
			break
		await tap_at(Vector2(195, 300))
		await wait(0.6)
	await press("Not this time")
	await wait(0.5)
	check(not Tides.of(sim).has("replies"), "nothing is answered yet")
	main.tides.open_page()
	main.crabs.book.show_mine()
	await wait(0.5)
	await press("Write back")
	await wait(0.5)
	await press("Stones on the corners")
	await wait(0.5)
	check(Tides.of(sim).replies == {"1": 1}, "it is answered from the page")
	main.tides.open_page()
	main.crabs.book.show_mine()
	await wait(0.5)
	check(button("Write back") == null, "once")
	main.crabs.close_book()
	Tides.of(sim).replies = {}
	Tides.of(sim).letters = 3
	check(not main.tides.can_reply(1) and main.tides.can_reply(2), "and only the newest, whose answer has still to come")


func case_the_bucket_says_why_not_in_here() -> void:
	await quiet_home([["hut", 2, 2]])
	main.rooms.enter(thing("hut"))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "in through the door")
	main.hud.hush()
	main.pastimes.use({"id": "ferry_bucket"})
	check(main.hud.toast_text().begins_with("Biscuit can't reach it"), "said: " + main.hud.toast_text())
	main.pastimes.use({"id": "mending_tray"})
	check(main.hud.toast_text() != main.words.quiet.indoors, "the plates can be mended indoors, so the tray never sends anybody outside")
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME, "out again")
