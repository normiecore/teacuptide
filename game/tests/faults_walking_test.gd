extends "res://tests/faults.gd"
## Faults that were found in walking about, being in the way, postcards, Settings, sound and light.


## A home with only these things in it, each [id, tile, turn], so that nothing else is in the way.
func home_with(things: Array) -> Dictionary:
	var s: Dictionary = Homes.full(sim.content)
	s.home.items = []
	s.home.plants = []
	s.bag.stored_items = []
	s.creatures = {}
	s.crabs.mine = []
	for t: Array in things:
		s.home.next_uid = int(s.home.next_uid) + 1
		s.home.items.append({"uid": int(s.home.next_uid) - 1, "id": t[0], "tile": t[1], "turn": t[2], "from_place": "river_mouth", "placed_utc": GameClock.time() - 9000.0, "skin": null})
	return s


func stand_on(tile: Vector2i) -> void:
	main.walker.enter(tile, main.home.tile_middle, main.open_at_home)


func on_tile(tile: Vector2i) -> Vector2:
	return on_screen(main.home.to_global(main.home.tile_middle(tile)))


# --- Walking ----------------------------------------------------------------------------------------------------------



func is_told(id: String, chapters: Array, at := "") -> void:
	var kept: Dictionary = Named.NEW.duplicate(true)
	for c: String in chapters:
		kept.told[c] = main.clock.now() - 20.0 * 86400.0
	kept.at = at
	sim.state.neighbours[id] = kept
	Named.ensure(sim)
	main.whereabouts.begin()


## Goes to `to`, or beside it, and says how near they came to somebody's middle on the way.
func nearest_to(node: Node3D, to: Vector2i, beside := false, then := Callable()) -> float:
	var least := INF
	main.walker.go([to] as Array[Vector2i], beside, then)
	for i in 2000:
		await process_frame
		least = minf(least, Vector2(node.global_position.x - main.person.global_position.x, node.global_position.z - main.person.global_position.z).length())
		if not main.walker.is_walking():
			break
	return least


## The player and the small crabs went straight through an animal with a name, and stopped inside it. What was put down on
## one stood through it for the rest of the visit.
func case_an_animal_in_the_garden_is_walked_round() -> void:
	var s := home_with([["tin_bath", [3, 3], 0]])
	s.crabs = Homes.full(sim.content).crabs
	await open_home(s)
	is_told("walter", Named.chapters("walter").map(func(c: Dictionary) -> String: return c.id), "home")
	await wait(3.0)
	var spots: NeighbourSpots = main.whereabouts.spots.home
	check(spots.has("walter"), "he lives in the garden")
	if not spots.has("walter"):
		return
	var him: NeighbourSpots.One = spots.ones.walter
	var at := him.tile
	var sides := [Vector2i(1, 0), Vector2i(0, 1)].filter(func(d: Vector2i) -> bool: return main.open_at_home(at + d) and main.open_at_home(at - d))
	check(not sides.is_empty(), "there is ground on both sides of him at %s" % at)
	stand_on(at + sides[0])
	var gap := await nearest_to(him.node, at - sides[0])
	check(main.walker.tile == at - sides[0] and gap > 0.5, "he is walked round: %.2f m" % gap)
	gap = await nearest_to(him.node, at)
	check(main.walker.tile != at and gap > 0.5, "and nobody stops where he is: %.2f m" % gap)
	stand_on(Vector2i(5, 5) if at != Vector2i(5, 5) else Vector2i(0, 5))
	var pal: SmallCrabs.Pal = main.crabs.at_home.pals.filter(func(p: SmallCrabs.Pal) -> bool: return not p.rides)[0]
	main.crabs.at_home.put_down(pal)
	pal.path.clear()
	pal.tile = at
	pal.node.position = main.home.tile_middle(at)
	await wait(3.0)
	check(pal.tile != at or not pal.perch.is_empty() or pal.rides != null, "a small crab doesn't stay there either")
	check(not main.crabs.at_home.is_free(at), "or choose it")
	sim.state.bag.stored_items.append({"id": "lantern", "from_place": "river_mouth", "skin": null})
	check(not sim.place_stored("lantern", at, 0, main.clock.now()).is_empty(), "a lantern is put down on him")
	await until(func() -> bool: return him.tile != at and not him.is_busy(), "he finds another place", 12.0)
	him = spots.ones.walter
	check(main.open_at_home(him.tile), "where nothing stands")


## The same in the burrows. In a passage one tile wide nobody is shut in by whoever stands there.
func case_an_animal_ashore_is_walked_round_and_shuts_nobody_in() -> void:
	await open_home(Homes.full(sim.content))
	main.light_override = "day"
	sim.state.crab.merge({"place": "grass_shoulder", "next_place": sim.content.neighbours("grass_shoulder")[0]}, true)
	is_told("doris", ["met", "wants"])
	sim.state.neighbours.doris.did = {"dug": [1.0, 1.0]}
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore", 40.0)
	var in_there: Vector2i = Shore.ORIGIN.burrows
	main.walker.enter(Vector2i(5, 9) + in_there, main.shore.at, main.shore.can_walk)
	await wait(4.0)
	var spots: NeighbourSpots = main.whereabouts.spots.burrows
	var her: NeighbourSpots.One = spots.ones.doris
	var ways: Pastime = main.pastimes.named("ways")
	var gap := await nearest_to(her.node, Vector2i(6, 1) + in_there, true, ways._dig)
	check(gap > 0.5 and main.walker.tile != her.tile, "they dig beside her and not inside her: %.2f m" % gap)
	await until(func() -> bool: return Named.did(sim, "doris", "dug") == 3, "the third wall is dug", 12.0)
	await wait(2.0)
	for id: String in spots.ones.keys():
		spots.stop(id)
	her = spots.put("doris", Vector2i(5, 6) + in_there)
	main.whereabouts._told.burrows.doris.at = her.tile
	her.minds.at = her.tile
	main.walker.enter(Vector2i(5, 9) + in_there, main.shore.at, main.shore.can_walk)
	var pals: SmallCrabs = main.crabs.ashore
	for p in pals.pals:
		p.path.clear()
		p.tile = Vector2i(5, 8) + in_there
		p.node.position = main.shore.at(p.tile)
	await wait(2.0)
	check(her.tile.x == 5 and her.tile.y - in_there.y in [6, 7], "she stands in the passage: %s" % her.tile)
	main.walker.go([Vector2i(5, 3) + in_there] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == Vector2i(5, 3) + in_there, "they get past her", 12.0)
	check(not pals.pals.is_empty(), "a small crab is with them")
	for p in pals.pals:
		pals.set_pose(p, "", 0.0)  # It may have lain down for a nap.
	await until(func() -> bool: return pals.pals.all(func(p: SmallCrabs.Pal) -> bool: return p.tile.y <= 5 + in_there.y), "and so does the crab", 20.0)


## Sent back to the tile they were just leaving, the person stopped where they were: between two tiles, or in the air in
## the middle of a jump to the next terrace.
func case_sent_back_in_the_middle_of_a_jump() -> void:
	await open_home(home_with([]))
	stand_on(Vector2i(2, 0))
	await wait(1.5)
	await tap_at(on_tile(Vector2i(2, -1)))
	await until(func() -> bool: return main.walker._t > 0.4, "they jump up to the next terrace")
	await tap_at(on_tile(Vector2i(2, 0)))
	check(main.walker.tile == Vector2i(2, 0), "they had not got there yet")
	await wait(1.0)
	check(main.person.position.is_equal_approx(main.home.tile_middle(main.walker.tile)), "they stand on the ground at %s: %s" % [main.walker.tile, main.person.position])


## Something put down in front of a person on their way to pick or water did not stop them. They walked through it, or
## stayed standing in the middle of it.
func case_something_put_down_on_the_way_is_walked_round() -> void:
	var s := home_with([["table", [1, 4], 0]])
	s.home.plants = [{"uid": 9001, "id": "pigface", "tile": [4, 0], "stage": 3, "from_place": "river_mouth", "planted_utc": GameClock.time() - 9e5, "stage_ready_utc": null, "gift_ready_utc": GameClock.time() - 9e4}]
	s.home.next_uid = 9002
	await open_home(s)
	stand_on(Vector2i(1, 5))
	await wait(1.0)
	main.hud.show_satchel(false)
	await hold_at(on_screen(main.home.things[9001].global_position + Vector3(0, 0.1, 0)))
	await touch_button("pick")
	await until(main.walker.is_walking, "they set off to pick it")
	var end: Vector2i = main.walker._path[-1]
	var at := on_screen(main.home.things[int(sim.state.home.items[0].uid)].global_position + Vector3(0, 0.4, 0))
	touch(at, true)
	await until(main.hands.busy, "the table comes up")
	for i in 20:
		if main.hands.carrying.tile == end:
			break
		var to: Vector2 = at + (on_tile(end) - on_tile(main.hands.carrying.tile) if main.hands.carrying.tile != null else Vector2(-20, -20)).limit_length(60.0)
		slide_to(to, at)
		at = to
		await process_frame
	touch(at, false)
	check(Sim.tile_of(sim.state.home.items[0]) == end, "it is put down where they are going")
	await until(func() -> bool: return int(sim.state.bag.gifts.get("pigface", 0)) > 3, "they pick what they went for")
	check(main.open_at_home(main.walker.tile), "and don't stand in the table to do it")


## With one flat stone in the garden, the dragon lay down on it and on whoever was sitting there. Each time the game was
## opened with the stone where people begin, the player stood in the middle of the dragon.
func case_the_dragon_lies_on_nobody() -> void:
	await open_home(home_with([["flat_stone", [2, 2], 0]]))
	main.uses.sit(sim.state.home.items[0])
	await until(func() -> bool: return main.person.action == "floor", "they sit on the stone")
	sim.state.creatures.water_dragon = {"step": "settled", "since_utc": GameClock.time(), "home_uid": null}
	sim.happened.emit("creature", "water_dragon")
	await wait(0.5)
	check(not main.home.animals.water_dragon.visible, "it waits")
	main.walker.go([Vector2i(4, 4)] as Array[Vector2i], false)
	await wait(3.0)
	check(main.home.animals.water_dragon.visible, "and comes when the stone is free")
	var s := home_with([["flat_stone", [5, 5], 0]])
	s.creatures.water_dragon = {"step": "settled", "since_utc": GameClock.time() - 9e5, "home_uid": null}
	await open_home(s)
	var gap: float = main.home.animals.water_dragon.position.distance_to(main.person.position)
	check(main.home.animals.water_dragon.visible and gap > 0.6, "nobody begins in the dragon: %.2f m" % gap)


## Held as soon as somebody had gone in, the hut came up with them inside. Its lit window stayed behind in the air, and
## they were asked how long to stay while the hut was in the hand.
func case_whoever_is_indoors_comes_out_when_the_hut_is_lifted() -> void:
	await open_home(home_with([["hut", [2, 2], 0]]))
	use_up_the_rooms()
	var hut: Dictionary = sim.state.home.items[0]
	var at := on_screen(main.home.things[int(hut.uid)].global_position + Vector3(0, 0.8, 0))
	await tap_at(at)
	await until(func() -> bool: return main.stories.inside >= 0, "they go in")
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "the hut comes up")
	await wait(0.1)
	check(main.person.visible and not is_instance_valid(main.stories._pane), "they are outside, and so is no window")
	await wait(2.2)
	check(not main.hud.is_open(), "nothing is asked with the hut in the hand")
	touch(at, false)
	await wait(0.5)


func ashore_at(s: Dictionary, place: String) -> void:
	s.crab.place = place
	s.crab.next_place = sim.content.neighbours(place)[0]
	await open_home(s)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore at %s" % place, 40.0)
	await wait(1.0)
	main.hud.close()


## Whether the walk they are on goes from tile to tile, and not straight through whatever is in between.
func on_foot() -> bool:
	var from: Vector2i = main.walker.tile
	for t: Vector2i in main.walker._path:
		if (t - from).length_squared() > 2:
			return false
		from = t
	return true


## At four of the beaches there are ledges and corners with no way to them. A touch there sent the player through trees,
## walls and water in a straight line, and at Grass Shoulder up through the side of the old shell.
func case_nobody_walks_through_things_to_get_where_no_way_goes() -> void:
	for each: Array in [["sounding_caves", Vector2i(10, 2)], ["grass_shoulder", Vector2i(9, 4)]]:
		var s := home_with([])
		s.choices.c_garden = "wild"
		await ashore_at(s, each[0])
		var shore: Shore = main.shore
		var walker: Walker = main.walker
		var at := func() -> Vector2: return on_screen(shore.global_transform * shore.at(each[1]))
		await bring(at)
		await tap_at(at.call())
		await wait(0.1)
		check(walker.is_walking() and on_foot(), "they set off on foot at %s: %s" % [each[0], walker._path])
		check(shore.is_cut_off(each[1]) and not shore.is_cut_off(shore.spot("entry")), "only what has no way to it is left out")


## Whoever asked for the great stone to be pushed was meant to step out of its way first, but was sent to a tile with
## water on it, so they stayed and it rolled right through them.
func case_the_stone_rolls_over_nobody() -> void:
	var s := home_with([])
	s.choices.erase("c_stone")
	await ashore_at(s, "sounding_caves")
	var shore: Shore = main.shore
	main.walker.enter(Vector2i(3, 9), shore.at, shore.can_walk)
	main.stories.go_to("boulder")
	await until(func() -> bool: return button("Decide another day") != null, "they are asked about the stone")
	await press(main.words.choices.c_stone.options[0])
	var least := INF
	while shore.can_walk(Vector2i(2, 10)):  # Until it has come to lie there.
		await process_frame
		var stone: Node3D = shore.extras.boulder
		if is_instance_valid(stone):
			least = minf(least, ((stone.transform.affine_inverse() * (main.person.position + Vector3(0, 0.6, 0))) / Vector3(1.95, 1.62, 0.92)).length())
	check(least > 1.1, "it stays clear of them: %.2f, where 1 is its side" % least)


# --- Settings ---------------------------------------------------------------------------------------------------------


## With names shown on things, a touch on the word "Satchel" sat the player between the crab's eyes.
func case_the_word_satchel_opens_the_satchel() -> void:
	var s := home_with([])
	s.options = {"labels": true}
	await open_home(s)
	var word: Label = main.hud._labels["Satchel"]
	await tap_at(word.get_global_rect().get_center())
	await wait(1.0)
	check(main.hud.cloth.open and main.mode == main.Mode.HOME, "the satchel is open, and nobody has gone anywhere")
	main.hud.close()


## With the credits or the privacy page left open while the phone was away, the garden came back underneath: what had
## happened meanwhile was told where nobody could see it, over a picture that stood still.
func case_the_credits_are_put_away_after_hours() -> void:
	await open_home(home_with([]))
	main.open_settings()
	await press("More")
	await press("Credits")
	await wait(0.5)
	await put_away(5.0)
	await wait(1.5)
	check(main.hud._root.get_children().all(func(c: Node) -> bool: return not c is Credits), "the page is gone")
	check(main.look.stage.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "and the garden is drawn again")
	await until(func() -> bool: return main.hud.toast_text() != "", "with a word to say hello")


## "Start again" forgot what had been chosen in Settings: the sound came back on, the words were small again and the view
## swung about as before.
func case_starting_again_keeps_what_was_chosen_in_settings() -> void:
	await open_home(home_with([]))
	main.open_settings()
	await press("Sound: on")
	await press("Text: normal")
	await press("Movement: full")
	main.hud.close()
	main.start_again()
	await until(func() -> bool: return main.mode == main.Mode.WAKING, "the new home opens")
	check(not main.sound.on, "the sound is still off")
	check(main.text_size() > Paper.NORMAL and Paper.text == main.text_size(), "the words are still larger")
	check(main.view.still, "and the view still doesn't swing")
	main._on_settings("sound")
	main.hud.close()


## With ideas turned off, the satchel went on hopping every few seconds, and the sun swelling, whenever Nipper would have
## had an idea about them.
func case_nothing_beckons_with_ideas_off() -> void:
	var s := home_with([])
	s.options = {"ideas": false}
	s.steps_seen.erase("made")
	await open_home(s)
	await wait(1.0)
	check(main.nipper.idea.at == "satchel", "it would be about the satchel")
	for i in 200:
		await process_frame
		if main.hud._bump > 0.0:
			check(false, "the satchel keeps still")
			break
	for step: String in ["shore", "sky"]:
		sim.state.steps_seen.erase(step)
	main.nipper.idea = {}
	main.nipper._rethink()
	main.nipper._pick = main.nipper._all.find_custom(func(i: Dictionary) -> bool: return i.id == "sky")  # As if picked from the cloth.
	check(main.nipper._pick >= 0, "another time of day is an idea")
	main.nipper.idea = main.nipper._all[main.nipper._pick]
	main.nipper._since = 0.0
	await wait(1.0)
	check(main.nipper.idea.id == "sky" and main.hud.cog_wants == 0.0, "and so does the sun (%s)" % main.nipper.idea.id)


## A seat with things on every side of it was reached through the air, from wherever the player happened to be. The stool
## stands at the edge, as in the garden it was seen in: a feeder on one side, a boat behind, and a full bed below.
func case_nobody_flies_to_a_seat_that_is_shut_in() -> void:
	var s := home_with([["log_stool", [2, -5], 0], ["feeder", [1, -5], 0], ["little_boat", [1, -6], 0], ["little_boat", [3, -6], 1]])
	for x in 6:
		for z: int in [-4, -3]:
			s.home.next_uid = int(s.home.next_uid) + 1
			s.home.plants.append({"uid": int(s.home.next_uid) - 1, "id": "pigface", "tile": [x, z], "stage": 3, "from_place": "river_mouth", "planted_utc": GameClock.time() - 9e5, "stage_ready_utc": null, "gift_ready_utc": GameClock.time() + 9e5})
	await open_home(s)
	var stool: Dictionary = sim.state.home.items.filter(func(t: Dictionary) -> bool: return t.id == "log_stool")[0]
	for from: Vector2i in [Vector2i(-1, -5), Vector2i(2, 4)]:
		stand_on(from)
		main._use(stool)
		var walked := [main.walker.tile]
		var quickest := 0.0
		var highest := 0.0
		var before: Vector3 = main.person.position
		for i in 3000:
			await process_frame
			var now: Vector3 = main.person.position
			var step := now - before
			quickest = maxf(quickest, Vector2(step.x, step.z).length() / main.get_process_delta_time())
			before = now
			if main.walker.tile != walked[-1]:
				walked.append(main.walker.tile)
			if main.walker.is_seated() and main.walker._hop.is_empty():
				break
		print("from %s: %s, at most %.1f m/s" % [from, walked, quickest])
		check(main.walker.is_seated(), "they sit down in the end, from %s" % from)
		check(quickest < 5.0, "and get there on foot from %s: %.1f metres a second" % [from, quickest])
		check(walked[-1] == (Vector2i(0, -5) if from.y < 0 else Vector2i(2, -4)), "past the feeder, or up from the bed below it: %s" % [walked])
		main.walker.go([Vector2i(0, -5)] as Array[Vector2i], false)
		await until(func() -> bool: return not main.walker.is_walking() and main.walker._hop.is_empty(), "and off it again")
		check(main.open_at_home(main.walker.tile) and main.person.position.distance_to(main.home.tile_middle(main.walker.tile)) < 0.1, "back on open ground")


## With large things on every side they go up to them and step over, and what they are asked to do is still done.
func case_what_is_shut_in_by_large_things_is_stepped_over_to() -> void:
	await open_home(home_with([["log_stool", [2, 3], 0], ["little_boat", [0, 3], 0], ["little_boat", [3, 3], 0], ["little_boat", [1, 2], 0], ["little_boat", [1, 4], 0], ["little_boat", [3, 2], 0], ["little_boat", [3, 4], 0]]))
	stand_on(Vector2i(2, 0))
	var done := [false]
	main.walker.go([Vector2i(2, 3)] as Array[Vector2i], true, func() -> void: done[0] = true)
	await until(func() -> bool: return done[0], "they get as near as they can")
	check(main.open_at_home(main.walker.tile) and absi(main.walker.tile.y - 3) <= 3 and main.walker.tile != Vector2i(2, 3), "and stop on open ground: %s" % main.walker.tile)
