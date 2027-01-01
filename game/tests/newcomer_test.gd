extends "res://tests/play_test.gd"
## Things a week of playing as a newcomer turned up, each once missing, hidden or misread. By touch, on an older home.
##   godot --headless --path game -s res://tests/newcomer_test.gd


var path := "user://newcomer_test_%d.json" % OS.get_process_id()


func _init() -> void:
	Story.switch(false)  # About what the story replaced. With it: story_part_N_test.gd.


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 6.0
	var home: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	home.steps_seen.append_array(["nipper", "sky", "dressed", "met_crab", "lifted"])
	home.bag.seeds = {"pigface": 1, "taro": 1}
	home.bag.materials = {"driftwood": 0, "stone": 9, "fibre": 0}
	home.crab.merge({"place": "grass_shoulder", "next_place": "sounding_caves", "leaves_utc": "2036-12-24T06:40:43Z"}, true)
	home.creatures.crablets.step = "settled"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(home))
	file.close()
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens")
	if failures.is_empty():
		await more_garden()
		await one_line_at_a_time()
		await line_at_the_top()
		one_thing_at_a_time()
		garden_is_one_idea()
		await shore_hill_and_shell()
	for f in failures:
		printerr("FAILED: " + f)
	print("Newcomer test passed" if failures.is_empty() else "Newcomer test failed")
	quit(0 if failures.is_empty() else 1)


## They have been to beaches before old crust came loose by that. It waits for a touch, and nothing opens by itself.
func more_garden() -> void:
	check(sim.state.home.terraces == ["terrace_1"] and OldCrust.is_loose(sim, "terrace_2"), "more garden waits to be cleared: %s" % [sim.state.home.terraces])
	await until(func() -> bool: return not main.nipper.idea.is_empty(), "there is something at the top", 12.0)
	main.ledge.touch_crust("terrace_2")
	await until(func() -> bool: return "terrace_2" in sim.state.home.terraces, "a touch takes the crust off", 30.0)
	await wait(12.0)


## A finger arrives as a touch and as a click. Only one of them turns the page.
func one_line_at_a_time() -> void:
	var done := []
	main.hud.open_talk("Nipper", ["One.", "Two.", "Three."], func() -> void:
		done.append(true)
		main.hud.close())
	var heard := []
	for i in 3:
		await wait(0.6)
		for l: Label in main.hud.find_children("*", "Label", true, false):
			if l.is_visible_in_tree() and l.text in ["One.", "Two.", "Three."]:
				heard.append(l.text)
		check(done.is_empty(), "nothing is skipped")
		await tap_at(Vector2(195, 300))
	await wait(0.6)
	check(heard == ["One.", "Two.", "Three."] and done.size() == 1, "every line is shown once: %s" % [heard])


## A touch on the line at the top does what it says, as far as opening the satchel at the right thing.
func line_at_the_top() -> void:
	for what: String in ["plant", "make_for"]:
		main.nipper._think = 99.0
		var found: Array = Guide.ideas(sim, main.clock.now()).filter(func(i: Dictionary) -> bool: return i.id == what)
		check(not found.is_empty(), "%s is an idea" % what)
		if found.is_empty():
			continue
		main.nipper._rethink()
		main.nipper._pick = main.nipper._all.find_custom(func(i: Dictionary) -> bool: return i.id == what)
		main.nipper.idea = main.nipper._all[main.nipper._pick]
		main.nipper._asked = false
		main.nipper._rethink()
		await wait(1.5)
		await tap_at(main.hud._goal.position + Vector2(24, 14))
		await wait(1.0)
		if main.crabs.book is HopePage:  # Not in the first minutes. The list opens at it, and leads on from there.
			main.hopes.page._way(main.hopes.page._first).go.call()
			await wait(1.0)
		var cloth: Cloth = main.hud.cloth
		var at := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == found[0].show)
		check(cloth.open and at >= 0, "the satchel opens for %s" % what)
		if at >= 0:
			check(Rect2(20, 0, 350, 844).has_point(cloth.middle_of(at)), "%s is in view (%s)" % [found[0].show, cloth.middle_of(at)])
		await tap_at(Vector2(200, 200))
		await wait(1.0)


## Something newer waits its turn while he is still on about something else, and then gets it.
func one_thing_at_a_time() -> void:
	var nipper: Nipper = main.nipper
	nipper._pick = 0
	nipper.idea = {}
	nipper._rethink()
	var newer: String = nipper._key(nipper._all[0])
	var older := nipper._all.find_custom(func(i: Dictionary) -> bool: return i.id not in Nipper.PASSING and not Nipper.SKIPS.has(i.id) and nipper._key(i) != newer)
	check(older > 0, "there are two ideas")
	if older < 1:
		return
	nipper.idea = nipper._all[older]
	var asked := nipper._key(nipper.idea)
	nipper._since = 5.0
	nipper._since_bit = INF
	nipper._rethink()
	check(nipper._key(nipper.idea) == asked, "%s stays while %s comes up" % [asked, newer])
	nipper._since = Nipper.STAYS + 1.0
	nipper._rethink()
	check(nipper._key(nipper.idea) == newer, "after a while it is %s's turn" % newer)


func garden_is_one_idea() -> void:
	var now: float = main.clock.now()
	var many: Array = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return sim.can_care(p))
	var ideas := Guide.ideas(sim, now).map(func(i: Dictionary) -> String: return i.id)
	check(ideas.count("water") + ideas.count("water_some") <= 1 and ideas.count("pick") <= 1, "one idea for %d dry plants: %s" % [many.size(), ideas])
	var fresh := ideas.find("new_beach")
	for chore: String in ["water", "water_some", "pick"]:
		check(ideas.find(chore) < 0 or fresh < ideas.find(chore), "a new beach comes before %s: %s" % [chore, ideas])


## Any land in sight goes ashore, a hillside is walked towards, and the old shell is one big thing to touch.
func shore_hill_and_shell() -> void:
	await go_ashore()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore at Grass Shoulder")
	await wait(3.0)
	if main.mode != main.Mode.SHORE:
		return
	main.nipper.body.visible = false
	var turn: float = main.view.turn
	var from: Vector2i = main.walker.tile
	var hill := Vector2.ZERO
	for y in range(160, 420, 20):
		for x in range(40, 340, 20):
			var o: Vector3 = main.view.project_ray_origin(Vector2(x, y))
			var d: Vector3 = main.view.project_ray_normal(Vector2(x, y))
			if hill == Vector2.ZERO and main.ashore._tile_under(o, d)[0] == null and not touches_crab(Vector2(x, y)) and main.ashore.land_under(o, d) != null:
				hill = Vector2(x, y)
	check(hill != Vector2.ZERO, "a hill is in sight")
	await tap_at(hill)
	await until(func() -> bool: return main.walker.is_walking(), "a touch on the hill walks that way", 3.0)
	await until(func() -> bool: return not main.walker.is_walking(), "and stops", 20.0)
	check(main.walker.tile != from, "somewhere else: %s, turned %.2f" % [main.walker.tile, main.view.turn - turn])
	main.walker.go([main.shore.spot("secret") + Vector2i(-2, 3)] as Array[Vector2i], true)
	await wait(6.0)
	main.turn_towards(main.shore.global_transform * Headland.SHELL_MIDDLE)
	await wait(2.0)
	var side := Vector2.ZERO
	for y in range(200, 640, 20):
		for x in range(20, 380, 20):
			var o: Vector3 = main.view.project_ray_origin(Vector2(x, y))
			var d: Vector3 = main.view.project_ray_normal(Vector2(x, y))
			var back: Transform3D = main.shore.global_transform.affine_inverse()
			var hit: Array = main.ashore._tile_under(o, d)
			var animals: bool = main.wildlife.ashore.values().any(func(c: Critters) -> bool: return c.nearest(main.screen_gap.bind(Vector2(x, y)), 60.0) != null)
			var pickups: bool = main.shore.pickup_nodes.any(func(n: Node3D) -> bool: return n.visible and on_screen(n.global_position).distance_to(Vector2(x, y)) < 70.0)
			if Headland.shell_along(back * o, (back.basis * d).normalized()) < hit[1] and not touches_crab(Vector2(x, y)) and not pickups and not animals \
					and main.screen_gap(main.person.global_position + Vector3(0, 0.8, 0), Vector2(x, y)) > 60.0 and main.ashore._secret_gap(main.shore, Vector2(x, y)) > 90.0:
				side = Vector2(x, y)
	check(side != Vector2.ZERO, "the side of the old shell is in sight, well away from the way in")
	if side == Vector2.ZERO:
		return
	await tap_at(side)
	await until(func() -> bool: return "s_old_shell" in sim.state.secrets, "a touch on the side of the old shell finds it", 20.0)
