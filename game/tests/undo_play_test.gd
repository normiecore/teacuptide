extends "res://tests/build_play_test.gd"
## Taking things back and doing a lot with few touches, by touch: Undo over the Build tray, putting back what was just made
## or coloured, a row of seeds, and one touch for all the plants that want something.


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1:  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["a_stroke_is_taken_back", "undo_fits_with_large_words", "what_was_just_made_is_put_back", "nothing_lies_beside_a_new_seed", "a_colour_is_put_back", "seeds_go_in_a_row", "held_in_the_tray", "buttons_go_by_themselves", "one_touch_tends_the_rest", "a_touch_elsewhere_ends_the_rest", "two_plants_are_touched_by_hand"]))


## With a folder after -- and a display, what can be seen is saved there.
func picture(called: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], called])


func undo_at() -> Vector2:
	return main.build._undo_box().get_center()


func case_a_stroke_is_taken_back() -> void:
	await open_home(begun())
	await open_tray()
	check(not main.build._undo_box().has_area(), "nothing drawn, nothing to undo")
	await choose("sand")
	await draw([Vector2i(5, 3), Vector2i(6, 3)])
	await lift_finger(Vector2i(6, 3))
	await choose("moss")
	await draw([Vector2i(6, 3)])
	await lift_finger(Vector2i(6, 3))
	check(Groundwork.what_is(sim, Vector2i(6, 3)) == "moss", "sand, then moss over it")
	check(main.build._undo_box().size.y >= 44.0 and not main.build._undo_box().intersects(main.build._tab_box(0)), "Undo is there to be touched")
	await picture("undo")
	await tap_at(undo_at())
	await wait(0.3)
	check(Groundwork.what_is(sim, Vector2i(6, 3)) == "sand" and int(sim.state.bag.materials.stone) == 38 and int(sim.state.bag.materials.fibre) == 40, "one touch takes the moss back")
	await tap_at(undo_at())
	await wait(0.3)
	check(sim.terrace_of(Vector2i(6, 3)) == "" and int(sim.state.bag.materials.stone) == 40, "another the sand, and all is handed back")
	check(not main.build._undo_box().has_area() and main.build.on, "then it is gone, and the tray stays")


func case_undo_fits_with_large_words() -> void:
	await open_home(begun())
	var was := Paper.text
	Paper.text = Paper.SIZES[-1]
	await open_tray()
	await main.build.show_tab(1)
	await draw(HALL.slice(0, 4))
	await lift_finger(HALL[3])
	check(not House.map(sim).is_empty(), "there is a room")
	check(main.build._undo_box().has_area() and main.build._floor_box().has_area() and not main.build._undo_box().intersects(main.build._floor_box()), "Undo and the stairs button are beside each other")
	await tap_at(undo_at())
	await wait(0.3)
	check(House.map(sim).is_empty() and int(sim.state.bag.materials.driftwood) == 40, "and the room is taken back")
	Paper.text = was


func case_what_was_just_made_is_put_back() -> void:
	await open_home(garden([], []))
	await pick_from_cloth("made", "bench")
	await carry_to(Vector2i(2, 2))
	await let_go()
	check(int(sim.state.bag.materials.driftwood) < 40, "a bench takes wood")
	await until(func() -> bool: return not main.chores.busy(), "it is put together", 30.0)
	await tap_at(await wait_for_token("back"))
	await wait(0.4)
	check(sim.state.home.items.is_empty() and sim.stored_count("bench") == 0 and int(sim.state.bag.materials.driftwood) == 40, "put back, it is wood again")


## The buttons of a plant come with a touch on it, and never because it was planted.
func case_nothing_lies_beside_a_new_seed() -> void:
	await open_home(garden([], []))
	sim.state.bag.seeds = {"taro": 1}
	await pick_from_cloth("seed", "taro")
	await carry_to(Vector2i(2, 2))
	await let_go()
	var seen := [false]
	await until(func() -> bool:
		seen[0] = seen[0] or main.arrange._out > 0.0
		return not main.chores.busy(), "it is sown", 30.0)
	for i in 20:
		await wait(0.1)
		seen[0] = seen[0] or main.arrange._out > 0.0
	check(not seen[0] and not main.hud.cloth.open, "no button came up, and with no more seeds the tray stays away")
	await hold_at(await spot(int(sim.state.home.plants[0].uid)))
	await tap_at(await wait_for_token("dig"))
	await wait(0.4)
	check(sim.state.home.plants.is_empty() and MakeSpace.potted(sim, "taro") == 1, "held, it has Dig up")


func case_a_colour_is_put_back() -> void:
	await open_home(garden([["rug", 2, 2]], []))
	sim.state.colours = ["pigface"]
	main.hands.keep_warm(int(thing("rug").uid))
	await tap_at(await wait_for_token("colour"))
	await until(func() -> bool: return main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.id == "pigface" and t.age > 0.3), "the colours are there", 5.0)
	main.arrange.paint(thing("rug"), "pigface")
	check(thing("rug").skin == "pigface", "a pink rug")
	main.arrange._colours = false
	await tap_at(await wait_for_token("back"))
	await wait(0.3)
	check(thing("rug").get("skin") == null, "and as it was")


## The tray is there again after each, with the same seed chosen, and its button goes on in the same row.
func case_seeds_go_in_a_row() -> void:
	await open_home(garden([], []))
	sim.state.bag.seeds = {"taro": 4, "pigface": 1}
	await pick_from_cloth("seed", "taro")
	await carry_to(Vector2i(1, 3))
	check(not main.hud.cloth.open, "the tray is out of the way while a seed is in the hand")
	await let_go()
	var cloth: Cloth = main.hud.cloth
	for i in 3:
		await until(func() -> bool: return cloth.open and cloth.out > 0.95, "the tray is there for seed %d" % (i + 2), 6.0)
		check(cloth.act.get("says") == main.words.satchel.plant and cloth.things[cloth.chosen].id == "taro", "with the same seed chosen")
		if i == 1:
			await picture("seeds")
		await tap_at(cloth.position + cloth.act_box().get_center())
		await wait(0.4)
		check(sim.state.home.plants.size() == i + 2 and cloth.open, "one touch plants it, and the tray stays")
	var tiles: Array = sim.state.home.plants.map(Sim.tile_of)
	check(tiles[2] - tiles[1] == tiles[1] - tiles[0] and tiles[3] - tiles[2] == tiles[1] - tiles[0], "in one line: %s" % [tiles])
	check(cloth.things[cloth.chosen].id == "pigface", "then the next kind of seed")
	await tap_at(cloth.position + cloth.act_box().get_center())
	await wait(0.6)
	check(sim.state.home.plants.size() == 5 and not cloth.open, "and after the last the tray goes")


## Something held in the tray is in the hand, and let go where it was it is back in the tray.
func case_held_in_the_tray() -> void:
	await open_home(garden([], []))
	sim.state.bag.stored_items = [{"id": "bench", "skin": null}]
	main.satchel.open()
	await wait(0.8)
	var cloth: Cloth = main.hud.cloth
	var at := cloth.middle_of(cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "bench"))
	touch(at, true)
	await wait(0.7)
	check(main.satchel.menu.is_on() and cloth.open and not main.hands.busy(), "a finger that rests on it brings up what can be done")
	slide_to(at - Vector2(0, 14), at)
	check(main.hands.busy() and not cloth.open, "once it moves it has it, and the tray is away")
	slide_to(at, at - Vector2(0, 14))
	await wait(0.6)
	touch(at, false)
	await wait(0.6)
	check(not main.hands.busy() and cloth.open and sim.state.home.items.is_empty() and sim.stored_count("bench") == 1, "let go there, all is as it was")
	at = cloth.middle_of(cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "bench"))
	touch(at, true)
	await wait(0.7)
	slide_to(at - Vector2(0, 14), at)
	main.hands.finger = at
	await carry_to(Vector2i(3, 3))
	await let_go()
	check(sim.state.home.items.size() == 1 and not cloth.open, "carried to a place it stands there")


## Buttons nobody touches go after a few seconds, and stay longer with larger words.
func case_buttons_go_by_themselves() -> void:
	await open_home(garden([["bench", 2, 2]], []))
	var stays := []
	var was := Paper.text
	for size: float in [Paper.NORMAL, Paper.SIZES[-1]]:
		Paper.text = size
		main.hands.keep_warm(int(thing("bench").uid))
		await wait_for_token("turn")
		var from := Engine.get_process_frames()
		await until(func() -> bool: return main.arrange._out == 0.0, "they go", 12.0)
		stays.append((Engine.get_process_frames() - from) / 160.0 * Engine.time_scale)
		await wait(0.5)
	Paper.text = was
	check(stays[0] > 2.0 and stays[0] < 5.0 and stays[1] > stays[0] + 1.0, "after a few seconds, later with large words: %s" % [stays])


func thirsty(places: Array) -> Dictionary:
	var s := garden([], places.map(func(t: Vector2i) -> Array: return ["taro", t.x, t.y, 1]))
	for plant: Dictionary in s.home.plants:
		plant.cared_this_stage = false
	return s


func dry() -> int:
	return sim.state.home.plants.filter(sim.can_care).size()


func case_one_touch_tends_the_rest() -> void:
	await open_home(thirsty([Vector2i(1, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(2, 4), Vector2i(4, 4), Vector2i(0, 4)]))
	var flower: Dictionary = sim.state.home.plants[5]
	flower.merge({"stage": main.content.rules.growth_stages, "stage_ready_utc": null, "gift_ready_utc": main.clock.now() - 5.0}, true)
	main.home.refresh()
	await tap_at(await spot(int(sim.state.home.plants[1].uid)))
	var at := await wait_for_token("rest")
	check(main.arrange._named(), "the first time it says what it does")
	await picture("rest")
	check(dry() >= 4, "nothing is done for them before they are asked for")
	await tap_at(at)
	await until(func() -> bool: return dry() == 0, "then all of them are watered", 60.0)
	check(token("rest").is_empty(), "and it isn't offered again")
	check(sim.has_gift(flower, main.clock.now()), "and the flower nobody touched is still there")


func case_a_touch_elsewhere_ends_the_rest() -> void:
	await open_home(thirsty([Vector2i(1, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(2, 4), Vector2i(4, 4)]))
	await tap_at(await spot(int(sim.state.home.plants[1].uid)))
	await tap_at(await wait_for_token("rest"))
	await wait(0.5)
	await tap_at(ground(Vector2i(0, 5)))
	await wait(6.0)
	check(dry() > 0 and not main.chores.busy(), "whoever is wanted elsewhere leaves it")


func case_two_plants_are_touched_by_hand() -> void:
	await open_home(thirsty([Vector2i(1, 2), Vector2i(3, 2)]))
	await tap_at(await spot(int(sim.state.home.plants[1].uid)))
	await wait(1.5)
	check(token("rest").is_empty(), "for so few there is no button")
