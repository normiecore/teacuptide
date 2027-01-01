extends "res://tests/faults_arranging_test.gd"
## More garden, laid by touch: boards, grass over them, edging, taking them up again, and the crust at the back.


func knowing(s: Dictionary) -> Dictionary:
	s.patterns_utc = {}
	for id: String in ["boards", "grass_seed", "log_edging", "pebble_edging"]:
		s.patterns_utc[id] = 1.0
	s.patterns_new = []
	return s


func case_boards_are_laid_in_a_row_and_sown() -> void:
	await open_home(knowing(garden([["bench", 1, 1]], [], ["boards", "boards", "boards", "grass_seed", "grass_seed"])))
	await pick_from_cloth("stored", "boards")
	check(main.home._stakes != null, "string shows where boards can go")
	await carry_to(Vector2i(6, 2))
	await let_go()
	check(sim.terrace_of(Vector2i(6, 2)) == "terrace_1" and main.home._stakes == null, "there is a square more of garden")
	await until(func() -> bool: return main.arrange._shows_next(), "a pale one waits where the next would go", 6.0)
	check(main.arrange.lay.get("id") == "boards" and token("turn").is_empty(), "boards, which have no way round")
	var before: int = Land.map(sim).size()
	main.arrange._lay_next()
	await wait(1.0)
	check(Land.map(sim).size() == before + 1, "a touch lays it")
	await pick_from_cloth("stored", "grass_seed")
	await carry_to(Vector2i(6, 2))
	await let_go()
	check(Land.at(sim, Vector2i(6, 2)).get("id") == "lawn" and sim.can_plant(Vector2i(6, 2)), "grass goes over the boards")
	await wait(1.0)
	main.arrange.clear()
	await bring(ground.bind(Vector2i(6, 2)))
	await tap_at(ground(Vector2i(6, 2)))
	await until(func() -> bool: return main.walker.tile == Vector2i(6, 2), "and it can be walked on", 6.0)


func case_edging_is_built() -> void:
	await open_home(knowing(garden()))
	await pick_from_cloth("made", "log_edging")
	check(main.hands.carrying.has("rims"), "edging looks for a line")
	await carry(main.hands.finger, ground(Vector2i(3, 3)) + Vector2(0, 40))
	await let_go()
	await until(func() -> bool: return not main.chores.busy(), "and it is put together", 12.0)
	check(not thing("log_edging").is_empty(), "it lies in the garden")


func case_a_square_is_taken_up() -> void:
	var s := garden([["boards", 6, 2], ["boards", 7, 2], ["bench", 1, 4]], [["taro", 2, 2, 1]])
	await open_home(s)
	main.walker.enter(Vector2i(7, 2), main.home.tile_middle, main.open_at_home)
	var inner := Land.at(sim, Vector2i(6, 2))
	touch(await spot(int(inner.uid)), true)
	await wait(0.8)
	check(not main.hands.busy(), "the inner one stays while the outer needs it")
	touch(Vector2(195, 5), false)
	await wait(0.3)
	await lift(Land.at(sim, Vector2i(7, 2)))
	await carry_to(Vector2i(6, 3))
	await let_go()
	await wait(1.5)
	check(sim.terrace_of(Vector2i(7, 2)) == "" and sim.terrace_of(Vector2i(6, 3)) == "terrace_1", "the outer one moves")
	check(sim.terrace_of(main.walker.tile) != "", "and whoever stood there does not hang in the air")


func case_the_crust_says_what_it_waits_for() -> void:
	Story.switch(false)  # With it the crust waits for the story.
	var s := garden([], plants_but([Vector2i(3, 3)]).slice(0, 10))
	s.places = {}
	s.creatures = {}
	await open_home(s)
	check(main.home._sprouts.get("count", 0) >= 6, "grass comes through it")
	var hit := false
	for x in range(40, 360, 20):
		for y in range(120, 560, 20):
			var at := Vector2(x, y)
			if not hit and main.home.crust_under(main.view.project_ray_origin(at), main.view.project_ray_normal(at)) != "" and main.home.tile_under(main.view.project_ray_origin(at), main.view.project_ray_normal(at)) == null:
				hit = main._touch_crust(main.view.project_ray_origin(at), main.view.project_ray_normal(at))
	check(hit, "the crust can be touched")
	await wait(0.3)
	check("crust" in main.hud.toast_text() and not main.hud.toast_text().contains("{"), "it is told: %s" % main.hud.toast_text())


func case_a_full_garden_is_told_of_boards() -> void:
	var s := knowing(opened(garden([], plants_but([], EVERY))))
	await open_home(s)
	main.hands.finger = Vector2(195, 500)
	check("trowel" in main.hands._why_not({"id": "path", "plant": false}), "the Build button makes more room")
