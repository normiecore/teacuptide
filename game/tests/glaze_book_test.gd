extends "res://tests/undo_play_test.gd"
## The glaze book by touch: when it is among the books, what it says of a glaze that is known and one that isn't, and of a
## fire that isn't at home. In an old home, with nothing in it, with some, with all, and with what a newer build put there.
## godot --headless --path game -s res://tests/glaze_book_test.gd


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1 or OS.get_environment("ONLY") == "":  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["an_old_home", "an_empty_book", "some_are_known", "all_are_known", "from_a_newer_build", "the_way_to_a_kiln"]))


func page() -> GlazePage:
	return main.crabs.book as GlazePage


## Everything written on the page that is open.
func written() -> String:
	return "\n".join(page().find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree() and not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text))


func is_there() -> bool:
	return main.satchel.shelf().any(func(b: Array) -> bool: return b[0] == "glazes")


func can_mix() -> void:
	sim.state.pottery.lumps = 8
	Unfold.met_alone(sim, Firing.PART, main.clock.now())


func fired(ids: Array) -> void:
	for id: String in ids:
		sim.state.pottery.book[id] = {"t": main.clock.now()}


func open_book() -> void:
	main.satchel.open_shelf("glazes")
	await wait(0.6)


func press(says: String) -> void:
	for b: Button in page().find_children("*", "Button", true, false):
		if b.text == says and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			await tap_at(b.get_global_rect().get_center())
			await wait(0.3)
			return
	check(false, "there is a button: " + says)


## The tiles on the page, in the order they lie.
func tiles() -> Array:
	return page().find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta("high") and not b.is_queued_for_deletion())


func touch_tile(i: int) -> void:
	await tap_at(tiles()[i].get_global_rect().position + Vector2(30, 30))
	await wait(0.3)


## No glaze that hasn't been fired here is named anywhere on it, and nothing is counted.
func keeps_quiet(where: String) -> void:
	var says := written().replace(main.crab_name(), "the crab")  # Who may be called Biscuit.
	for g: Dictionary in Glazes.all().values():
		if not Glazes.knows(sim, g.id):
			check(not g.name in says, "%s doesn't give %s away" % [where, g.name])
	for sign_of: String in ["%", "/", "16", "32"]:
		check(not sign_of in says.replace(str(Time.get_date_dict_from_unix_time(int(main.clock.now())).year), ""), "%s keeps no score: %s" % [where, sign_of])


func case_an_old_home() -> void:
	var old := garden([["fire_ring", 3, 2]], [])
	old.erase("pottery")
	old.erase("unfold")
	await open_home(old)
	check(not is_there(), "nobody has heard of glazes, so there is no book of them")
	var part: Dictionary = sim.state.pottery
	sim.state.erase("pottery")
	check(not is_there() and Glazes.known(sim).is_empty(), "nor without that part of the save")
	main.satchel.open_shelf("glazes")
	check(page() != null and tiles().size() == 16, "and nothing goes wrong if it is opened all the same")
	page().show_one("mix_driftwood_shells_ring")
	keeps_quiet("the page")
	sim.state.pottery = part
	await wait(0.3)


func case_an_empty_book() -> void:
	await open_home(garden([["fire_ring", 3, 2]], []))
	can_mix()
	check(is_there(), "whoever can mix has the book")
	await open_book()
	check(tiles().size() == 16 and main.words.glaze_book.none in written(), "all of it is bare clay")
	check(not main.words.glaze_book.no_ring.build.get_slice(".", 0) in written(), "there is a fire ring, so nothing is said of one")
	keeps_quiet("an empty book")
	await touch_tile(6)  # Reeds and sandstone.
	check("reed ash" in written() and "sandstone" in written() and "fire ring" in written(), "a bare one says what nobody has tried: " + written())
	keeps_quiet("a bare tile")
	await press("Back")
	check(tiles().size() == 16, "Back goes to the tiles")
	await press("Close")
	await wait(0.5)
	check(not is_instance_valid(main.crabs.book), "Close goes to the world")


func case_some_are_known() -> void:
	await open_home(garden([["kiln", 3, 2]], []))
	check(not is_there(), "no book yet")
	fired(["mix_driftwood_shells_ring", "mix_bark_copper_ring", "mix_driftwood_shells_kiln"])
	check(is_there(), "whoever has fired one has the book, however few lumps they used")
	await open_book()
	check("Sea foam" in written() and not "Tea with milk" in written(), "with only a kiln at home it opens at the kiln")
	await press("Fire ring")
	check("Tea with milk" in written() and "Ember" in written() and not "Sea foam" in written(), "each fire has its own page")
	check("no fire ring at home" in written() and "2 stone" in written(), "without a ring it says so, and what one takes")
	keeps_quiet("the ring")
	await picture("some")
	await touch_tile(0)
	check("Tea with milk" in written() and "Driftwood ash and shells, in the fire ring" in written(), "a known one says what it's made of: " + written())
	await press("Back")
	check("Ember" in written(), "Back goes to the same fire")
	await press("Kiln")
	await touch_tile(15)
	check(main.words.glaze_book.other in written() and "bark ash" in written() and "copper" in written(), "the other fire has had bark and copper: " + written())
	keeps_quiet("a bare tile")


func case_all_are_known() -> void:
	await open_home(garden([["fire_ring", 3, 2], ["kiln", 5, 2]], []))
	fired(Glazes.all().keys())
	var was := Paper.text
	for size: float in [Paper.SIZES[0], Paper.NORMAL, Paper.SIZES[-1]]:
		Paper.text = size
		await open_book()
		for fire: String in Glazes.fires():
			page()._turn_to(fire)
			await wait(0.2)
			check(main.words.glaze_book.all in written(), "nothing is left to try in the " + fire)
			for g: Dictionary in Glazes.all().values():
				check((g.name in written()) == (g.fire == fire), "%s is where it belongs" % g.name)
			for l: Label in page().find_children("*", "Label", true, false):
				if l.is_queued_for_deletion() or l.text == "":
					continue
				var points := l.get_theme_font_size("font_size")
				check(points >= Paper.LEAST and Array(l.text.split(" ")).all(func(w: String) -> bool: return l.get_theme_font("font").get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x <= l.size.x), "\"%s\" isn't broken at words of %s" % [l.text, size])
		page().show_one("mix_reeds_glass_kiln")
		check("Reed ash and sea glass, in the kiln" in written(), "the same from any page")
	Paper.text = was


func case_from_a_newer_build() -> void:
	await open_home(garden([["fire_ring", 3, 2]], []))
	fired(["mix_moonrock_pearl_volcano"])
	check(not is_there(), "one this build doesn't know is no reason for a book")
	fired(["mix_fibre_glass_ring"])
	sim.state.pottery.book.mix_fibre_glass_ring.t = 0.0  # As a mended one is.
	await open_book()
	check(tiles().size() == 16 and "Lichen" in written() and not "moonrock" in written(), "it shows those it knows")
	page().show_one("mix_fibre_glass_ring")
	check(not "First out" in written(), "a day that was lost isn't made up")
	check(sim.state.pottery.book.has("mix_moonrock_pearl_volcano"), "and the other stays in the save")


func case_the_way_to_a_kiln() -> void:
	await open_home(garden([["fire_ring", 3, 2]], []))
	can_mix()
	await open_book()
	var says: Dictionary = main.words.glaze_book.no_kiln
	sim.state.patterns_utc.erase("kiln")
	sim.state.places.erase("green_pool")
	for step: String in ["made:planks", "planks_used"]:
		sim.state.steps_seen.erase(step)
	for step: Array in [["made:planks", func() -> void: sim.mark_seen("made:planks")], ["planks_used", func() -> void: sim.mark_seen("planks_used")],
			["green_pool", func() -> void: sim.state.places.get_or_add("green_pool", {"spots": [], "refills_utc": 0.0}).visits = 1], ["soon", func() -> void: sim.state.patterns_utc.kiln = main.clock.now()]]:
		page()._turn_to("kiln")
		check(says[step[0]] in written(), "it says what comes next: " + step[0] + "\n" + written())
		step[1].call()
	page()._turn_to("kiln")
	check("10 stone, 4 clay, 4 planks" in written(), "then what it takes")
	page().show_one("mix_bark_glass_kiln")
	check("10 stone" in written(), "a bare tile says so too")
	sim.state.bag.stored_items.append({"id": "kiln", "from_place": "long_sand", "skin": null})
	page()._turn_to("kiln")
	check(says.stored in written(), "or that it is in the satchel")
