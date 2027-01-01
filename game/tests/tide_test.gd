extends "res://tests/stories_test.gd"
## The tide calendar by touch: everything it can leave on a beach, every sight from home, both visitors, and the page.
## godot --headless --path game -s res://tests/tide_test.gd
## Add `-- FOLDER` (and a real display) to save a picture of each. ONLY=finds runs one part, ID=kite,boot only those.
## Also run with: VISITS=1 ID=half_shell


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	if OS.has_environment("VISITS"):  # As it is once friends can visit: half a shell washes up, too.
		Visits.switched_on = true
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 1.0 if pictures else 8.0
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://tide_test_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.WAKING and main._page <= 0.05, "the first scene opens")
	(load("res://tests/shot.gd") as GDScript).furnish(main)
	main.home.refresh()
	main.home.show_animals()
	main.person.action = ""
	main.crab.drowsy = false
	main.set_mode(main.Mode.HOME)
	sim.state.visit.number = 4
	main.nipper._visit = 4
	main.crabs.step(0.0)
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["every_beach", "finds", "sights", "visitors", "reply", "page"]:
		await call(part)
	for f in failures:
		printerr("FAILED: " + f)
	print("Tide test passed" if failures.is_empty() else "Tide test failed")
	quit(0 if failures.is_empty() else 1)


func brings(id: String) -> void:
	sim.state.created_utc = minf(float(sim.state.created_utc), main.clock.now() - 60.0 * 86400.0)  # Some only come to a home that has been lived in.
	for want: Dictionary in Tides.all()[id].get("after", []):  # A piece of pottery comes to somebody with a wheel, after the piece before it.
		if want.has("made"):
			sim._event(Deeds.EVENTS.made, want.made, 1.0)
		if want.has("tide"):
			sim.state.tides.seen_utc[want.tide] = 1.0  # Long ago.
	sim.state.tides.merge({"now": id, "drawn_utc": main.clock.now() + randf(), "done": false}, true)
	var when: String = Tides.all()[id].get("when", "")
	main.light_override = "night" if when == "night" else "day"
	sim.by_night = when == "night"
	main.tides.begin()


## The clock's own light would undo the time of day each of these needs.
func hold_light(id: String) -> void:
	sim.by_night = Tides.all()[id].get("when", "") == "night"


func chosen(kind: String) -> Array:
	return Tides.all().keys().filter(func(id: String) -> bool: return Tides.kind_of(id) == kind and (not OS.has_environment("ID") or id in OS.get_environment("ID").split(",")) and sim.content.objects.has(Tides.all()[id].get("thing", "table")))


func every_beach() -> void:
	for place: String in main.content.landings():
		var beach: Shore = main.ashore.shores[place]
		for id: String in ["bottle", "crate"]:
			main.tides._laid = place
			var t: Vector2i = main.tides._spot(beach, id)
			check(t.x >= 0 and beach.can_walk(t), "%s has room for %s" % [place, id])
		for hidden: Array in Shore.OUT_OF_SIGHT.get(place, []):
			for near: Array in CrabPlay.free_spots(beach) + CrabPlay.free_spots(beach, 0.6, 14):
				check(Vector2i(hidden[0], hidden[1]) not in near, "nothing is left on %s at %s, where it can't be seen" % [hidden, place])


func finds() -> void:
	var places: Array = main.content.landings()
	var n := 0
	var asked := 0
	for id: String in chosen("find"):
		await home_again()
		brings(id)
		await land_at(places[n % places.size()])
		n += 1
		check(main.tides.tile().x >= 0, "%s lies on the beach" % id)
		main.nipper._rethink()
		check(main.nipper._all.any(func(i: Dictionary) -> bool: return i.id == "tide"), "Nipper has seen %s" % id)
		if main.nipper.asks_for("tide"):
			asked += 1
			await until(func() -> bool: return main.tides._find.get_node("star").visible, "%s shines while it is asked for" % id, 3.0)
		main.walker.enter(near_to(main.tides.tile()), main.shore.at, main.shore.can_walk)
		main.nipper._place(main.shore.spot("entry"))
		if pictures:
			main.view.zoom = 0.5
		await wait(1.0)
		await picture("find_" + id)
		await touch_point(func() -> Vector3: return main.tides._find.global_position + Vector3(0, 0.18, 0))
		await until(func() -> bool: return sim.state.tides.done, "%s is met by touch" % id, 25.0)
		await wait(0.6)
		check(main.hud.is_open(), "%s has something to read" % id)
		await picture("met_" + id)
		await read_on()
		await wait(1.0)
		await picture("after_" + id)
	check(OS.has_environment("ID") or asked > 0, "some of them are asked for")
	check(OS.has_environment("ID") or Wardrobe.worn(sim).has("head") and Wardrobe.worn(sim).head.id == "shell_hat", "the hat from the sea is tried on")
	await home_again()


func near_to(t: Vector2i) -> Vector2i:
	for d: Vector2i in [Vector2i(0, 2), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, -2), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, 1)]:
		if main.shore.can_walk(t + d) and not main.walker.find_path(t + d, {t + Vector2i(signi(d.x), signi(d.y)): true}).is_empty():
			return t + d
	return main.walker.tile


func sights() -> void:
	for id: String in chosen("sea"):
		await home_again()
		main.view.recentre()
		main.hud.hush()
		brings(id)
		await until(func() -> bool:
			hold_light(id)
			main.crab.drowsy = false
			return main.tides._sight == id and main.tides._t > 0.0, "%s comes by" % id, 60.0)
		main.nipper.step(0.0)
		check(main.nipper._calm == 0.0, "Nipper keeps quiet while %s is there" % id)
		for at: float in [3.0, 6.0, 12.0] if pictures else [3.0]:
			while main.tides._t >= 0.0 and main.tides._t < at:
				await process_frame
			await picture("%s_%d" % [id, at])
		main.tides._t = Tideline.FLOATS[id] - 0.2
		await until(func() -> bool: return main.tides._t < 0.0, "%s ends" % id, 10.0)
		check(main.tides._things.is_empty() and main.tides.sea_glow == Vector3.ZERO, "%s leaves nothing behind" % id)
		await wait(2.0)


func visitors() -> void:
	for id: String in chosen("home"):
		await home_again()
		brings(id)
		await until(func() -> bool:
			hold_light(id)
			return sim.state.tides.done, "%s come aboard" % id, 60.0)
		await wait(1.6)
		await picture(id + "_coming")
		await wait(6.0)
		if pictures:
			main.view.zoom = 0.6
		await wait(3.0)
		await picture(id)
		if pictures:
			main.view.zoom = 1.0
			await wait(2.0)
		if id == "pelican":
			for i in 4:
				main.hud.hush()
				await tap_at(on_screen(main.tides._pelican.global_position + Vector3(0, 0.75, 0)))
				await wait(0.8)
			check(main.tides._pelican_way == "out", "the pelican leaves after a while")
			await picture("pelican_going")
			await until(func() -> bool: return not is_instance_valid(main.tides._pelican), "and is gone", 20.0)
		else:
			main.hud.hush()
			await tap_at(on_screen(main.tides._butterflies.get_child(0).global_position))
			await wait(0.4)
			check(main.hud.toast_text() == main.words.tides.butterflies.touch, "butterflies go up at a touch")
			await picture("butterflies_up")
			main.light_override = "night"
			await wait(0.5)
			check(not is_instance_valid(main.tides._butterflies), "and are gone by dark")
			main.light_override = "day"


## A letter can be answered from where it was found, and P. has read it by the next one.
func reply() -> void:
	for letter in [2, 3]:
		await home_again()
		sim.state.tides.letters = letter
		brings("bottle")
		await land_at("long_sand")
		main.walker.enter(near_to(main.tides.tile()), main.shore.at, main.shore.can_walk)
		await touch_point(func() -> Vector3: return main.tides._find.global_position + Vector3(0, 0.18, 0))
		await until(func() -> bool: return main.hud.is_open(), "letter %d is read" % letter, 25.0)
		if letter == 2:
			await read_on("Mine's called %s" % main.crab_name())
			check(Tides.answer_to(sim, 2).size() == 2, "a note goes back")
			await wait(0.5)
			check(main.hud.toast_text() in Sayings.all().reply, "and is thrown into the sea")
		else:
			await read_on()
	check(not main.hud.is_open() and int(sim.state.tides.letters) == 4, "the next letter needs no answer")
	await home_again()


func page() -> void:
	await home_again()
	main.tides.begin()
	for id: String in Tides.all():
		sim.state.tides.seen_utc[id] = main.clock.now() - 400000.0
		sim.state.tides.last_utc[id] = main.clock.now() - 1000.0 * hash(id) / 4294967296.0
		sim.state.tides.times[id] = 3
	sim.state.tides.letters = 5
	main.satchel.fill()
	check(main.satchel.shelf().any(func(b: Array) -> bool: return b[0] == "tides"), "the page is among the books")
	main.tides.open_page()
	await wait(1.0)
	await picture("page")
	main.tides.page.show_one("pelican")
	await wait(1.0)
	await picture("page_pelican")
	main.tides.page.show_mine()
	await wait(1.0)
	await picture("page_letters")
	await press("Close")
	await wait(0.5)
	check(not is_instance_valid(main.crabs.book) or main.crabs.book == null, "the page closes")
