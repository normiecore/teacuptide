extends "res://tests/faults.gd"
## The letters in bottles while the story is on: one on each shore until it is picked up, one at home as a part begins, each read in
## its turn, and the tide's own every few days beside them.
##   scripts/test.py story_beside_6      With a folder: a picture of each.

const StoryPath := preload("res://tests/story_path.gd")


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func own() -> Node:
	return main.story_play.parts["beside_6"]


func begins(place: String, part := 1, edit := Callable()) -> void:
	var state: Dictionary = StoryPath.at_part(main.content, part).state.duplicate(true)
	var now: float = main.clock.now()
	var next: String = "grass_shoulder" if place == "long_sand" else "long_sand"
	state.crab.merge({"place": place, "next_place": next, "state": "resting", "walk_started_utc": null, "arrived_utc": now - 100.0, "leaves_utc": now + 40.0 * 3600.0, "name": "Pebble", "walks": 3}, true)
	state.visit.number = 4
	state.last_seen_utc = now - 5.0
	state.tides = {"now": "", "drawn_utc": now - 10.0, "done": true, "seen_utc": {}, "last_utc": {}, "times": {}, "letters": 0}
	state.story.letters_at = {}
	if edit.is_valid():
		edit.call(state)
	await open_home(state)
	main._approach = 0.0
	main.ideas_on = false
	main.light_override = "day"


func picks(which: Node3D, what: String) -> void:
	var before := int(Tides.of(sim).letters)
	check(is_instance_valid(which), "a bottle lies there: " + what)
	if not is_instance_valid(which):
		return
	own().tap(Vector2.ZERO)
	await until(func() -> bool: return int(Tides.of(sim).letters) == before + 1, "picked up: " + what, 30.0)
	await until(func() -> bool: return main.hud.is_open(), "and read", 10.0)
	await wait(0.6)
	await picture("letter_" + what)
	for i in 12:
		if not main.hud.is_open():
			break
		var no := buttons(main.hud).filter(func(b: Button) -> bool: return b.text == "Not this time")
		if not no.is_empty():
			await press("Not this time")
		else:
			await tap_at(Vector2(195, 760))
		await wait(0.4)
	check(not main.hud.is_open(), "the page is closed again")


func case_on_every_shore() -> void:
	for place: String in ["long_sand", "grass_shoulder", "river_mouth"]:
		await on_shore(place)


func case_on_the_others() -> void:
	for place: String in ["washing_cove", "sounding_caves"]:
		await on_shore(place)
	await begins("river_mouth")
	check(ShoreLetters.lies_on(sim, "green_pool"), "one lies by the pool")


func on_shore(place: String) -> void:
	await begins(place)
	await down()
	await wait(2.5)
	check(own()._where[0] == place or not is_instance_valid(own()._ashore), "on this shore")
	if place == "long_sand" and is_instance_valid(own()._ashore):
		await picture("letter_lies")
	await picks(own()._ashore, place)
	check(not ShoreLetters.lies_on(sim, place), "and no second one there")
	await wait(2.0)
	check(not is_instance_valid(own()._ashore) or own()._where[0] != place, "nothing is left on the sand")


func case_at_home() -> void:
	await begins("long_sand", 2, func(state: Dictionary) -> void: state.story.letters_at = {"long_sand": true})
	main._woken = true
	main.set_mode(main.Mode.HOME)
	await wait(3.0)
	main.hud.close()
	check(ShoreLetters.at_home(sim) == "part_2", "one for the second part")
	await until(func() -> bool: return is_instance_valid(own()._home), "a bottle by the front", 10.0)
	await picture("letter_home")
	await picks(own()._home, "home")
	check(ShoreLetters.at_home(sim) == "", "the next comes with the next part")
	sim.state.story.began["3"] = main.clock.now()
	check(ShoreLetters.at_home(sim) == "part_3", "as it does")


func case_an_older_home() -> void:
	await begins("long_sand", 3, func(state: Dictionary) -> void:
		state.story.erase("letters_at")
		state.places = {"long_sand": {"spots": [], "visits": 3, "refills_utc": state.last_seen_utc + 9000.0}, "river_mouth": {"spots": [], "visits": 3, "refills_utc": state.last_seen_utc + 9000.0}}
		state.tides.merge({"letters": 1, "last_utc": {"bottle": state.last_seen_utc - 86400.0}, "seen_utc": {"bottle": state.last_seen_utc - 86400.0}}, true))
	check(not ShoreLetters.lies_on(sim, "long_sand") and ShoreLetters.lies_on(sim, "river_mouth"), "one was read, so one shore has had its own")
	check(ShoreLetters.at_home(sim) == "", "parts that had begun send nothing")
	var now: float = main.clock.now()
	check(not Tides._next_letter(sim, now) and Tides._next_letter(sim, now + 4.0 * 86400.0), "and the tide brings one every few days")
	sim.state.tides.letters = 18
	check(not ShoreLetters.lies_on(sim, "river_mouth"), "until there are no more")


## From the light at the top to tea: lit of an evening, waved with, rowed over and fetched.
func case_another_crab() -> void:
	await begins("washing_cove", 5, func(s: Dictionary) -> void:
		s.tides.letters = 9
		for place: String in s.places:
			s.places[place].refills_utc = main.clock.now() + 9000.0
		s.tides.replies = {"2": 0}
		s.creatures.crablets = {"step": "settled", "since_utc": s.last_seen_utc - 9.0 * 86400.0, "home_uid": null}
		s.story.jobs = {"boat_name": {"n": 1, "chose": 1}, "boat_send": {"n": 1}}
		s.home.items.append({"id": "lighthouse", "uid": 9001, "tile": [1, 2], "turn": 0, "placed_utc": 0.0})
		s.home.items.append({"id": "sail_boat", "uid": 9002, "tile": [0, 4], "turn": 0, "placed_utc": 0.0, "built": 1}))
	check(not thing("lighthouse").is_empty() and not thing("sail_boat").is_empty(), "both stand there: %s" % [sim.state.home.items.map(func(i: Dictionary) -> String: return i.id)])
	Favours.tell(sim, "m_light", main.clock.now())
	main._woken = true
	main.set_mode(main.Mode.HOME)
	await wait(2.0)
	main.hud.close()
	await wait(2.0)
	check(not sim.seen("story:lit"), "nothing by day")
	main.light_override = "dusk"
	if not sim.is_on(thing("lighthouse")):
		sim.switch(thing("lighthouse"))
	main.home.refresh()
	await until(func() -> bool: return sim.seen("story:lit"), "it is lit of an evening", 10.0)
	await wait(2.0)
	check(is_instance_valid(own().far), "somebody is out there")
	await picture("gladys_afar")
	main.pastimes.named("wave").go_to()
	var wave: Pastime = main.pastimes.named("wave")
	await until(func() -> bool: return wave.on, "at the light", 20.0)
	await wait(3.0)
	await picture("gladys_wave")
	var y := 560.0
	touch(Vector2(100, y), true)
	for side in 4:
		for i in 8:
			var k := (i + 1) / 8.0 if side % 2 == 0 else 1.0 - (i + 1) / 8.0
			slide_to(Vector2(100 + 190 * k, y), Vector2(100, y))
			await process_frame
	touch(Vector2(100, y), false)
	check(sim.seen("story:p_waved"), "they have seen it, after %d" % wave._turns)
	await wait(2.0)
	await picture("gladys_waved")
	await until(func() -> bool: return not wave.on, "and that was all", 600.0)
	check(sim.is_on(thing("lighthouse")), "the light is left on")
	await wait(2.0)
	check(not is_instance_valid(own().far), "she has come nearer")
	var boat: Pastime = main.pastimes.named("sailing")
	main.light_override = "night"
	boat.go_out(thing("sail_boat"))
	await until(func() -> bool: return boat.on, "the boat goes out", 20.0)
	await wait(2.0)
	await picture("gladys_rows")
	check(boat._four.size() == 4, "the four are in the bow")
	boat._over()
	await until(func() -> bool: return boat._r > boat._nearest() + 9.0, "over the water", 900.0)
	await picture("gladys_halfway")
	await until(func() -> bool: return "strokes" in main.hud.toast_text(), "somebody has counted", 60.0)
	check("%d strokes" % boat._counted in main.hud.toast_text(), "the player has it right: %s, and it was %d" % [main.hud.toast_text(), boat._counted])
	await until(func() -> bool: return "Tuck" in main.hud.toast_text(), "and Pim has another number", 30.0)
	await picture("gladys_strokes")
	await until(func() -> bool: return boat._has_p, "P. climbs in", 2500.0)
	await wait(1.5)
	await picture("gladys_in_the_boat")
	for i in 30:
		if main.hud.has_bubble():
			main.hud._outside.call()
		await wait(0.4)
	check(boat.next_step().get("say", "") == "Row home with P.", "and wants to go: %s" % [boat.next_step()])
	boat.leave()
	await until(func() -> bool: return Folk.is_aboard(sim, "p"), "P. is aboard", 10.0)
	check(sim.seen("story:p_rowed"), "and that is kept")
	main.light_override = "dusk"
	await until(func() -> bool: return main.islanders.seated.has("p") and main.islanders.seated.p.action == "sit", "up the ladder and sitting down", 2000.0)
	await picture("gladys_tea")
	for i in 12:
		if Favours.is_told(sim, "m_p_boat"):
			break
		await until(func() -> bool: return not main.close.is_on(), "free", 20.0)
		main.islanders.talk("p", "aboard")
		for n in 30:
			await wait(0.3)
			if button("I don't") != null:
				await press("I don't")
			elif main.hud.has_bubble():
				main.hud._outside.call()
			elif n > 3:
				break
	check(Favours.is_told(sim, "m_p_rugs") and Favours.is_told(sim, "m_p_street"), "all of it on the first visit: %s" % [Folk.next(sim, "p", "aboard")])
	check(Favours.is_told(sim, "m_p_boat"), "and the boat that came past: %s" % [Folk.next(sim, "p", "aboard")])


## Nothing is drawn between two pictures, or the way across the water takes a quarter of an hour. Needs --fixed-fps 60.
func picture(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	if pictures != "":
		for i in 6:
			await RenderingServer.frame_post_draw
	await super(what)
	RenderingServer.render_loop_enabled = pictures == ""
