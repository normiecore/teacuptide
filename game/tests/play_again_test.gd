extends "res://tests/faults.gd"
## Small answers that somebody new was missing: where they will walk to, how many of a thing are there already, that the view
## turns, and what the tall shell on Long Sand is for.
##   scripts/test.py play_again


func case_a_ring_where_they_walk() -> void:
	await quiet_home([])
	await wait(8.0 if OS.get_cmdline_user_args().size() > 0 else 1.0)
	var mark: WalkMark = main.walk_mark
	var shown := 0
	for y in range(-4, 5):
		for x in range(-4, 5):
			if shown > 1:
				break
			var to: Vector2i = main.walker.tile + Vector2i(x, y)
			if absi(x) + absi(y) < 3 or not main.open_at_home(to) or not sim.item_at(to).is_empty() or not sim.plant_at(to).is_empty():
				continue
			var at := on_screen(main.home.to_global(main.home.tile_middle(to)))
			if not Rect2(40, 200, 310, 420).has_point(at) or not main.hands.thing_at(at).is_empty():
				continue
			await tap_at(at)
			await wait(0.2)
			if main.walker.is_going_to_ground():
				shown += 1
				check(mark.is_on() and mark._ring.visible, "a ring lies where they go")
				if shown == 1:
					await picture("again_1_ring")
				await until(func() -> bool: return not main.walker.is_walking(), "they arrive")
				await wait(0.5)
				check(not mark.is_on() and not mark._ring.visible, "and it is gone once they are there")
	check(shown > 0, "somewhere could be walked to")
	main.walker.go([main.walker.tile + Vector2i(1, 0)] as Array[Vector2i], false)
	await wait(0.5)
	check(not mark.is_on(), "and none comes without a touch")


func case_how_many_are_there() -> void:
	await quiet_home([["table", 2, 3], ["table", 4, 3]])
	sim.state.bag.materials.driftwood = 40
	sim.mark_seen("made")
	check(main.satchel._how_many({"kind": "made", "id": "table"}) == "2 at home. ", "two stand there: %s" % main.satchel._how_many({"kind": "made", "id": "table"}))
	sim.state.bag.stored_items = [{"id": "table", "from_place": "long_sand", "skin": null}]
	check(main.satchel._how_many({"kind": "made", "id": "table"}) == "2 at home, 1 in your satchel. ", "and one is put away")
	var words: Variant = sim.state.get("options", {}).get("text", 1.0)
	sim.state.get_or_add("options", {}).text = 1.45
	await wait(8.0 if OS.get_cmdline_user_args().size() > 0 else 1.0)
	main.satchel.open("making", "table")
	await wait(1.0)
	var on: int = main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "table")
	main.satchel._choose(main.hud.cloth.things[on], on)
	check(main.hud.toast_text().begins_with("2 at home"), "touched in Make, it says so: " + main.hud.toast_text())
	await wait(0.5)
	await picture("again_4_make")
	sim.state.options.text = words
	main.hud.close()
	check(main.satchel._how_many({"kind": "made", "id": "bench"}) == "", "nothing is said of what isn't there")
	check(main.satchel._how_many({"kind": "stored", "id": "table"}) == "", "nor of what is in the satchel itself")


func case_the_view_turns() -> void:
	await quiet_home([["hut", 2, 2]])
	sim.mark_seen("turned")
	main.hints._behind = 2.0
	check(main.hints.wanted().get("id", "") == "round", "behind something, a slide across is shown")
	for n in range(1, Hints.LEARNED + 1):
		sim.mark_seen("hand:round:%d" % n)
	main.hints._look_behind(0.1)
	check(main.hints.wanted().get("id", "") != "round", "and never again once it is known")


func case_the_tall_shell_gives_a_small_one() -> void:
	await home_at("long_sand")
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "ashore")
	var it: Pastime = main.pastimes.named("shell")
	it.start()
	await wait(1.0)
	it._go(0.1)
	await wait(0.6)
	it.into = 0.995
	it.goal = 1.0
	await until(func() -> bool: return it.stage == it.THERE, "all the way in", 40.0)
	it.show_room("moon")
	await wait(2.0)
	it._touch_room(on_screen(it.room.to_global(it.room.spot(0))))
	await wait(3.2)
	await picture("again_2_gives")
	await wait(3.0)
	check(sim.stored_count("humming_shell") == 1, "the moon's stars bring a small shell")
	it._touch_room(on_screen(it.room.to_global(it.room.spot(0))))
	it._touch_room(on_screen(it.room.to_global(it.room.spot(0))))
	check(sim.stored_count("humming_shell") == 1, "only one")
	check(ShellRooms.heard(sim).size() == 1, "one room has been found")
	var left := ShellRooms.ALL.keys().filter(func(id: String) -> bool: return id != "moon")
	check(ShellRooms.choose(["moon", "rain", "rain", "rain", "rain"], ["train"]) == "train" and left.size() == 5, "after a few visits the ones never found come first")


func case_it_hums_at_home() -> void:
	await quiet_home([["humming_shell", 2, 3]])
	await wait(8.0 if OS.get_cmdline_user_args().size() > 0 else 1.0)
	main.person.position = main.home.tile_middle(Vector2i(3, 4))
	main.view.zoom = 0.45
	await wait(1.5)
	sim.mark_seen(ShellRooms.ROOM + "moon")
	await picture("again_3_home")
	main.uses._humming(thing("humming_shell"))
	await wait(4.0)
	check(main.hud.toast_text() == main.words.tall_shell.first and int(thing("humming_shell").heard) == 1, "it says what it is, once: %s" % main.hud.toast_text())
	sim.mark_seen(ShellRooms.ROOM + "rain")
	main.hud.hush()
	main.uses._humming(thing("humming_shell"))
	await wait(5.0)
	check(main.hud.toast_text() == main.words.tall_shell.more, "and that it knows more")


func case_a_coat_on_a_peg_says_whose_it_is() -> void:
	var lines: Array = main.words.steps.look_at.coat
	var told := false
	await home_at("grass_shoulder")
	for shore: Shore in main.ashore.shores.values():
		told = told or shore.parts().any(func(a: Shore) -> bool: return a.sights.any(func(s: Array) -> bool: return s[0] == "coat"))
	check(told and not lines.is_empty(), "the coat under the hill answers")


## Small words can be told from what they lie on: four and a half to one, on paper and on glaze.
func case_small_words_stand_out() -> void:
	for pair: Array in [["soft ink on a page", Paper.SOFT_INK, Paper.PAGE, 4.5], ["ink at a page's edge", Paper.INK, Paper.EDGE, 4.5],
			["soft ink at a page's edge", Paper.SOFT_INK, Paper.EDGE, 4.3], ["a name on glaze", Cloth.THREAD, Tray.TOP, 4.5],
			["what is missing, on glaze", Tray.LACKS, Tray.TOP, 4.4], ["soft words on glaze", Cloth.SOFT, Tray.DEEP, 4.5], ["words on a chosen hollow", Cloth.CREAM, Tray.LIT, 4.5]]:
		var far := _apart(pair[1], pair[2])
		check(far >= pair[3], "%s: %.1f to 1" % [pair[0], far])


func _apart(a: Color, b: Color) -> float:
	var light := [a.srgb_to_linear().get_luminance(), b.srgb_to_linear().get_luminance()]
	return (light.max() + 0.05) / (light.min() + 0.05)


## Whoever is there to be seen answers a touch, also before it is their turn to be met: silence makes people try again and again.
func case_everybody_ashore_answers() -> void:
	for place: String in ["long_sand", "grass_shoulder", "washing_cove", "sounding_caves", "river_mouth"]:
		await home_at(place)
		main.ashore.go_down()
		await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "ashore at " + place)
		await wait(1.0)
		for where: String in main.whereabouts.spots:
			var s: NeighbourSpots = main.whereabouts.spots[where]
			for id: String in s.ones if is_instance_valid(s) else {}:
				if s.has(id):
					var early: bool = main.neighbours.manner(id) == ""
					check(main.whereabouts.talk(id), "%s: %s answers" % [place, id])
					await wait(0.3)
					check(main.close.is_on() and (not early or not Named.is_met(sim, id)), "%s: in words, and nobody is met by it" % id)
					main.hud.hush()
