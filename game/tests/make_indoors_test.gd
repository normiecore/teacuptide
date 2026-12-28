extends "res://tests/home_base.gd"
## Inside a house, Make offers what suits a room. What belongs in the garden lies in one place at the end, and can still be made.
## godot --headless --path game --fixed-fps 160 -s res://tests/make_indoors_test.gd


func play() -> void:
	await only_real_things()
	await out_in_the_garden()
	await inside()
	await what_was_asked_for()
	await out_again()


func pages() -> Array:
	return main.hud.cloth.pages.filter(func(p: Dictionary) -> bool: return p.kind == "pocket").map(func(p: Dictionary) -> String: return p.id)


func lies() -> Array:
	return main.hud.cloth.things.map(func(t: Dictionary) -> String: return t.id)


func shut() -> void:
	main.hud.cloth.open = false
	await wait(0.2)


func look_in(pocket: String) -> Array:
	main.satchel.pocket = pocket
	main.satchel.open("making")
	return lies()


func only_real_things() -> void:
	var kept := []
	for pocket: Dictionary in main.content.sets:
		kept.append_array(pocket.things)
	for id: String in main.content.outside.things:
		check(id in kept and not main.content.objects[id].get("found", false), "%s is something that can be made" % id)
		check(not main.content.is_planter(id) or main.content.objects[id].has("stages"), "%s doesn't hold a plant, or is too large for a room" % id)
	await process_frame


func out_in_the_garden() -> void:
	sim.state.bag.materials = {"driftwood": 90, "stone": 90, "fibre": 90}
	sim.mark_seen("made")
	for id: String in ["floor_lamp", "candle_jars", "shell_lamp", "bed", "deck", "tea_tray", "trough", "hanging_garden"]:
		sim.state.patterns_utc[id] = main.clock.now()
	main.ideas_on = false
	check("lantern" in look_in("light") and "candle_jars" in lies(), "in the garden everything lies with its kind: %s" % [lies()])
	check("outside" not in pages() and pages()[0] == "rest", "and there is no kind for outside: %s" % [pages()])
	await shut()


func inside() -> void:
	put("cottage", Vector2i(1, 1))
	main.uses.touch(thing("cottage"), Vector2(195, 400))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "into the cottage", 40.0)
	check("lantern" not in look_in("light") and "candle_jars" in lies(), "lights for a room, without the garden's: %s" % [lies()])
	check(pages()[0] == "indoors" and pages()[-1] == "outside", "what is for indoors comes first and the garden last: %s" % [pages()])
	await picture("light")
	look_in("indoors")
	check("rug" in lies() and "pot" in lies() and "ground" not in pages() and "garden" not in pages(), "with the rugs and pots: %s" % [pages()])
	check("trough" in lies() and "hanging_garden" in lies(), "and whatever else holds a plant: %s" % [lies()])
	check("bed" in lies() and "hut" not in lies(), "no house inside a house: %s" % [lies()])
	await picture("indoors")
	check("fence" in look_in("outside") and "lantern" in lies() and "candle_jars" not in lies(), "the rest is in one place: %s" % [lies()])
	await picture("outside")
	var all := []
	for pocket: String in pages():
		all.append_array(look_in(pocket))
	all.sort()
	var known: Array = main.satchel._known()
	known.sort()
	check(all == known, "nothing is lost, and nothing lies there twice")
	await shut()


## Whoever is sent to the satchel for something finds it there.
func what_was_asked_for() -> void:
	main.satchel.open("making", "fence")
	check(main.satchel.pocket == "outside" and "fence" in lies(), "sent for a fence, the kind it lies in is open")
	await shut()
	main.satchel.open()
	check(not lies().any(func(id: String) -> bool: return id in main.content.outside.things), "nothing for the garden is suggested: %s" % [lies()])
	await shut()
	main.satchel.open("", "fire_ring")
	check("fire_ring" in lies(), "unless it was asked for: %s" % [lies()])
	await shut()


func out_again() -> void:
	look_in("outside")
	await shut()
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "out again", 20.0)
	main.satchel.open("making")
	check(main.satchel.pocket in pages() and not lies().is_empty(), "a kind that isn't out here gives way: %s" % main.satchel.pocket)
	await shut()
