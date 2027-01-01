extends "res://tests/faults.gd"
## The first ten minutes, left half way, taken in another order, or hurried.


func seedling() -> Vector2:
	return on_screen(main.home.things[int(sim.state.home.plants[0].uid)].global_position + Vector3(0, 0.3, 0))


func thing_called(id: String) -> Dictionary:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0]


func spot_of(thing: Dictionary) -> Vector2:
	return on_screen(main.home.things[int(thing.uid)].global_position + Vector3(0, 0.3, 0))


## How it all began comes first, and can be skipped.
func past_the_scene() -> void:
	if not main.scene_view.is_on():
		return
	main.scene_view.skip()
	await until(func() -> bool: return not main.scene_view.is_on(), "the first scene can be skipped")


func wake() -> void:
	await past_the_scene()
	await tap_at(Vector2(200, 250))
	await until(func() -> bool: return main._woken, "the first touch wakes you")
	await wait(1.0)


## The young tree nearby is easily taken for the seedling, so a touch on it says which one is meant.
func water() -> void:
	await wake()
	main.hud.hush()
	await tap_at(on_screen(main.home.things[int(sim.state.home.plants[1].uid)].global_position + Vector3(0, 0.3, 0)))
	check(main.hud.toast_text() == main.words.nipper.nudge and not sim.seen("water"), "a touch on the tree says which one is thirsty")
	await tap_at(seedling())
	await until(func() -> bool: return sim.seen("water"), "the seedling is watered")


## Turned until it was behind the shelter, or slid out of the picture, the seedling was asked for again and again and never
## seen, and there is nothing else to do in the first scene.
func case_the_seedling_comes_back_into_sight() -> void:
	Story.switch(false)  # With it a scene comes before the first touch. The way he asks is the same.
	await open_home()
	await wake()
	var tile := Sim.tile_of(sim.state.home.plants[0])
	var hidden := func() -> bool: return main.nipper._is_hidden(tile, main.home.to_local(main.view.global_position))
	for i in 16:
		if hidden.call():
			break
		main.view.turn += 0.4
		await wait(0.2)
	check(hidden.call(), "it can be turned out of sight")
	await until(func() -> bool: return main.hud.toast_text() == main.words.nipper.nudge, "Nipper asks again", 30.0)
	await wait(1.5)
	check(not hidden.call(), "and it is in sight again")
	main.view.slide = Vector3(6, 0, 6)
	main.view.zoom = 0.6
	main.hud.hush()
	await wait(1.0)
	check(not in_view(seedling()), "it can be slid away")
	await until(func() -> bool: return in_view(seedling()), "that is put right as well", 30.0)
	await wait(1.5)
	var turned: float = main.view.turn
	await until(func() -> bool: return main.home.things[int(sim.state.home.plants[0].uid)].scale.y > 1.15, "it stirs when he asks", 30.0)
	check(is_equal_approx(main.view.turn, turned), "and the view is left alone while it can be seen")
	await tap_at(seedling())
	await until(func() -> bool: return sim.seen("water"), "the seedling is watered")


## Nipper sent somebody to Settings three seconds before the crab reached the first beach, and both were talked about at once.
func case_nothing_new_just_before_the_beach() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.
	for looks: bool in [false, true]:
		await open_home()
		await water()
		await until(func() -> bool: return button("You choose") != null, "the crab asks for a name")
		await press("You choose")
		await until(func() -> bool: return main.nipper.idea.get("id", "") == "look", "first a look round")
		if looks:
			await until(func() -> bool: return main.coming_in_for() < Nipper.TIME_TO_TRY - 1.0, "some of the way goes by", 30.0)
			sim.mark_seen("turned")
		var heard := {}
		while main.is_coming_in():
			await wait(0.3)
			heard[main.nipper.idea.get("id", "")] = true
			check(main.hud.toast_text() != main.words.guide.rest.say, "and nobody says that nothing needs doing")
		heard.erase("look")
		heard.erase("rest")
		check(heard.is_empty(), "nothing else is begun on the way in: %s" % [heard.keys()])
		await until(func() -> bool: return main.nipper.idea.get("id", "") == "ashore", "then the beach", 3.0)


## The name of the beach was read out as the crab walked in, and once more word for word on stepping down.
func case_a_beach_is_named_once() -> void:
	Story.switch(false)  # With it somebody calls on the way to the beach: story_hour_test.gd. Naming a beach is the same.
	for watched: bool in [true, false]:
		await open_home()
		await water()
		await until(func() -> bool: return button("You choose") != null, "the crab asks for a name")
		await press("You choose")
		await until(func() -> bool: return main.hud.toast_text() == main.words.arrive.long_sand, "the beach is named as they come to it", 60.0)
		main.hud.hush()
		if not watched:
			main.travel.announced = ""  # As after opening the game again in between.
		main.ashore.go_down()
		var again := false
		while main.mode != main.Mode.SHORE or main.ashore.near < 0.45:
			await wait(0.1)
			again = again or main.hud.toast_text() == main.words.arrive.long_sand
		check(again != watched, "and on the sand %s" % ("not again" if watched else "for whoever missed it"))


## The phone ends the game and it is started afresh, unlike close_and_open, which leaves the old one's timers running.
func end_and_open(hours := 0.0) -> void:
	main.save()
	var kept: Dictionary = main.save_file.read()
	kept.test_skip_seconds = float(kept.get("test_skip_seconds", 0.0)) + hours * 3600.0
	main.queue_free()
	await process_frame
	await process_frame
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	main.save_file.write(kept)
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode in [main.Mode.HOME, main.Mode.WAKING], "the game opens again")
	await wait(1.0)


## Closed after the first watering and before the crab had a name, it was never asked for again.
func case_left_before_the_naming() -> void:
	await open_home()
	await water()
	await end_and_open()
	await until(func() -> bool: return button("You choose") != null, "the crab still asks for a name")
	await press("You choose")
	check(sim.state.crab.name != "" and not main.hud.is_open(), "and gets one")


## Somebody whose crab had a name already and who kept it on the first morning stayed in front of its face for good.
func case_an_old_name_kept_on_waking() -> void:
	await open_home()
	await water()
	sim.state.crab.name = "Pebble"
	await until(func() -> bool: return button("Keep Pebble") != null, "the naming page offers the old name")
	await press("Keep Pebble")
	check(main.mode == main.Mode.HOME and not main.hud.is_open() and sim.state.crab.name == "Pebble", "and the morning goes on")


## Holding the seedling, or anything else, while on the way to water it called off the walk. The seedling could then never
## be watered and the first scene never ended.
func case_held_on_the_way_to_water() -> void:
	await open_home()
	await wake()
	await tap_at(seedling())
	var at := seedling()
	touch(at, true)
	await wait(0.5)
	touch(at, false)
	await until(func() -> bool: return sim.seen("water"), "the seedling is watered all the same")
	await until(func() -> bool: return button("You choose") != null, "and the crab asks for a name")
	await press("You choose")


## Installed, looked at and opened again days later: the crab had wandered off meanwhile, yet the first scene still walked
## in to Long Sand, which then turned into some other beach. The time asleep does not count.
func case_woken_days_later() -> void:
	await open_home()
	await end_and_open(30.0 * 24.0)
	check(main.mode == main.Mode.WAKING, "still asleep")
	await water()
	await until(func() -> bool: return button("You choose") != null, "the crab asks for a name")
	await press("You choose")
	check(sim.is_first_visit() and main._whale_t < 0.0, "it is the first visit")
	await wait(3.0)
	sim.state.crab.walk_started_utc -= CrabWalk.walk_seconds(sim)  # Walks go by the real clock.
	await until(func() -> bool: return main.hud.toast_text().begins_with("Long Sand"), "it walks in to Long Sand", 60.0)
	check(sim.state.crab.place == "long_sand", "and that is where it is (%s)" % sim.state.crab.place)


## The same with the phone put away: in the first scene the light also jumped from morning to whatever it was outside,
## and at the naming or on the walk in, the crab came to Long Sand in words only.
func case_put_away_for_days_in_the_opening() -> void:
	for when: String in ["before", "asleep", "watered", "naming", "walking in"]:
		await open_home()
		if when == "asleep":
			await past_the_scene()
		elif when != "before":
			await water()
		if when in ["naming", "walking in"]:
			await until(func() -> bool: return button("You choose") != null, "the crab asks for a name")
		if when == "walking in":
			await press("You choose")
		await put_away(60.0)
		await wait(2.0)
		if when in ["before", "asleep"]:
			await past_the_scene()
			check(main.mode == main.Mode.WAKING and main.light_now() == "dawn", "%s: the first morning is still a morning (mode %d, %s)" % [when, main.mode, main.light_now()])
			continue
		if when != "walking in":
			await until(func() -> bool: return button("You choose") != null, "%s: the crab still asks for a name" % when)
			await press("You choose")
		var heard := []
		for i in 26:
			if main.hud.toast_text().begins_with("Long Sand"):
				heard.append(i)
			await wait(1.0)
		check(sim.state.crab.place == "long_sand" or heard.is_empty(), "%s: nobody says Long Sand at %s" % [when, sim.state.crab.place])
		check(main.hud.goal_text() != "", "%s: there is something to do" % when)


## With a water bowl out and two taro planted but not yet grown, the line at the top still said "Make a home for a frog
## 3 of 3" and Nipper asked for the very things that were there.
func case_nothing_asked_for_that_is_here() -> void:
	var state := Homes.early()
	state.steps_seen.append_array(["nipper", "packed"])
	var now := GameClock.time()
	state.home.items.append({"id": "water_bowl", "from_place": "long_sand", "skin": null, "uid": 6, "tile": [3, 1], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
	for i in 2:
		state.home.plants.append({"uid": 7 + i, "id": "taro", "tile": [2 + i, 2], "planted_utc": now, "from_place": "river_mouth", "stage": 0,
			"stage_ready_utc": now + 1e5, "cared_this_stage": true, "gift_ready_utc": null})
	state.home.next_uid = 9
	await open_home(state)
	for idea: Dictionary in Guide.ideas(sim, main.clock.now()):
		check(int(idea.need) == 0 or int(idea.have) < int(idea.need), "%s is not all there already (%d of %d)" % [idea.id, idea.have, idea.need])


## In a home from before Nipper came, opening Settings or going ashore in the first seconds kept him, and the line at the
## top, away until the game was next started from nothing, which on a phone may be days.
func case_nipper_waits_to_be_met() -> void:
	await open_home(Homes.early(), true)
	check(not sim.seen("nipper"), "he has not come yet")
	await tap_at(main.hud.cog.get_global_rect().get_center())
	await wait(4.0)
	check(main.hud.is_open() and not sim.seen("nipper"), "Settings is open, and stays open")
	await tap_at(Vector2(40, 300))
	await until(func() -> bool: return on_panel().contains("I'm Nipper"), "he comes once it is closed")
	await end_talk("what he says")
	await until(func() -> bool: return main.hud.goal_text() != "", "and there is something to do")


## "Take your old things out of the satchel" opened it at whatever was first in there, such as spare fence made last week,
## and went on asking after that had been taken out.
func case_only_old_things_are_old() -> void:
	var state := Homes.early()
	state.steps_seen.append_array(["nipper", "packed", "sky"])
	state.bag.stored_items = [{"id": "fence", "from_place": "long_sand", "skin": null}]
	await open_home(state)
	var asked := Guide.ideas(sim, main.clock.now()).filter(func(i: Dictionary) -> bool: return i.id == "unpack")
	check(asked.size() == 1 and asked[0].show == "sewing_basket", "the old basket is shown, not the spare fence: %s" % [asked])


## "Touch anywhere to wake up" did nothing for a touch that was a little slow or slid a little.
func case_any_touch_wakes() -> void:
	await open_home()
	await past_the_scene()
	touch(Vector2(200, 250), true)
	await wait(4.0)
	touch(Vector2(200, 250), false)
	await until(func() -> bool: return main._woken, "a slow touch wakes you", 2.0)
	await open_home()
	await past_the_scene()
	await drag(Vector2(200, 250), Vector2(260, 250))
	await until(func() -> bool: return main._woken, "so does one that slides", 2.0)


## Whoever went on tapping while the crab stood up tapped straight onto one of the names as they came up, and had named it
## before seeing any.
func case_tapping_on_does_not_choose_a_name() -> void:
	await open_home()
	await water()
	for i in 40:
		await tap_at(Vector2(150, 700))
		await wait(0.3)
	check(sim.state.crab.name == "", "nobody has named the crab yet, but it is called \"%s\"" % sim.state.crab.name)
	await until(func() -> bool: return button("You choose") != null, "the crab asks for a name once they pause")
	await press("You choose")


## After "Start again" the sun and the cog of the home before stayed over the first scene, where neither does anything.
func case_nothing_over_the_first_scene() -> void:
	await open_home(Homes.early())
	await open_home()
	check(main.hud.dial.modulate.a == 0.0 and main.hud.cog.modulate.a == 0.0 and not main.hud.note.visible, "the first scene is bare")


## Putting something down in the first scene said "Touch it now to turn it", which does nothing there, and then never said so
## again where it does.
func case_told_to_turn_only_where_it_turns() -> void:
	await open_home()
	await wake()
	var at := spot_of(thing_called("lantern"))
	touch(at, true)
	await until(main.hands.busy, "the lantern lifts", 3.0)
	touch(at, false)
	await wait(0.5)
	check(not main.hud.toast_text().contains("turn it") and not sim.seen("turned_one"), "nobody is told to turn it yet: %s" % main.hud.toast_text())


## A touch on "Rename the crab" could not be taken back: the page only closed on another name, and the old one was not there.
func case_the_crab_can_keep_its_name() -> void:
	var state := Homes.early()
	state.crab.name = "Old Zebedee"
	state.steps_seen.append_array(["nipper", "packed"])
	await open_home(state)
	await tap_at(main.hud.cog.get_global_rect().get_center())
	await press("More")
	await press("Rename the crab")
	await press("Keep Old Zebedee")
	check(sim.state.crab.name == "Old Zebedee" and not main.hud.is_open(), "it keeps its name")


## "You've enough to make something. Touch the satchel." It opened on seeds and finds, with nothing to make in sight.
func case_what_to_make_first_lies_in_sight() -> void:
	var state := Homes.early()
	state.steps_seen.append_array(["nipper", "sky", "dressed", "turned", "shore", "unpacked"])
	state.steps_seen.erase("made")
	state.bag.seeds = {"sea_spinach": 1, "pigface": 1}
	state.bag.stored_items = []
	state.bag.materials = {"driftwood": 3, "stone": 3, "fibre": 3}
	await open_home(state)
	await until(func() -> bool: return main.nipper.idea.get("id", "") == "make", "he suggests making something")
	main.satchel.open()
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "the cloth is out")
	var cloth: Cloth = main.hud.cloth
	var at := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == main.nipper.idea.show)
	check(at >= 0 and Rect2(20, 0, 350, 844).has_point(cloth.middle_of(at)), "%s can be seen" % main.nipper.idea.show)
