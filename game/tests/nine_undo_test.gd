extends "res://tests/gaps_clothes_test.gd"
## Before and after something is spent: a fifth house says that it can't be furnished before it is begun, what was made at
## the workbench can be put back, and so can a dye.
##   scripts/test.py nine_undo


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1 or OS.get_environment("ONLY") == "" or OS.get_environment("ONLY").begins_with("sewing_ashore"):
		OS.set_environment("ONLY", ",".join(["a_fifth_house", "made_and_put_back", "only_what_is_there", "a_dye_is_taken_back", "in_a_room", "its_own_colour", "a_crown_keeps_its_own"]))


func craft() -> Node:
	return main.furniture.sets.craft


func houses(n: int) -> void:
	for i in n:
		sim.state.bag.stored_items.append({"id": "hut" if i % 2 else "cottage", "from_place": "long_sand", "skin": null})


func choose_made(id: String) -> void:
	main.satchel.open("making", id)
	var at: int = main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == "made" and Sites.of(t.id) == id)
	main.satchel._chosen = ""
	main.hud._said.text = ""
	main.satchel._choose(main.hud.cloth.things[at], at)


func case_a_fifth_house() -> void:
	await garden()
	sim.state.bag.materials = {"driftwood": 99, "stone": 99, "fibre": 99}
	houses(3)
	choose_made("hut")
	check(says() != main.words.sites.bare, "a fourth is like any other: " + says())
	houses(1)
	choose_made("hut")
	check(says() == main.words.sites.bare, "a fifth says it when it is chosen: " + says())
	check(main.hud.cloth.act.get("says") == main.words.satchel.make and int(sim.state.bag.materials.driftwood) == 99, "it can be made all the same, and nothing is spent yet")
	choose_made("stool")
	check(says() != main.words.sites.bare, "a stool says what it always did")
	main.hud.cloth.open = false
	sim.state.bag.stored_items.resize(3)
	sim.state.bag.stored_items.append({"id": "site_hut", "from_place": "long_sand", "skin": null})
	check(Rooms.too_many(sim, "site_cottage") and not Rooms.too_many(sim, "stool"), "one that is still going up counts")


func at_bench(of: Dictionary, job: String) -> Making:
	await garden([["workbench", 2, 2]])
	sim.state.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}.merged(of, true)
	for m: String in of:
		sim.state.bag.material_sources.get_or_add(m, "long_sand")
	craft()._to_bench(int(thing("workbench").uid), job)
	await wait(1.5)
	craft().making.choose(job)
	craft().making.changed.emit()
	return craft().making


func case_made_and_put_back() -> void:
	var page := await at_bench({"glass": 12, "copper": 4}, "glasshouse")
	var before: Array = sim.state.bag.stored_items.duplicate(true)
	check(not page.can_undo, "nothing made, nothing to put back")
	await tap_at(page.make_box().get_center())
	await wait(0.4)
	check(int(sim.state.bag.materials.glass) == 0 and sim.stored_count("glasshouse") == 1 and page.can_undo, "one touch spends all of it")
	await wait(1.5)
	await tap_at(page.back_middle())
	await wait(0.3)
	check(int(sim.state.bag.materials.glass) == 12 and sim.state.bag.stored_items == before and not page.can_undo, "another gives back exactly that")
	check("12 sea glass" in page.help, page.help)
	await tap_at(page.back_middle())
	page.unmade.emit()
	check(int(sim.state.bag.materials.glass) == 12 and craft().making == page, "and never twice")
	page.choose("channel")
	page.look.of = "copper"
	page.made.emit()
	page.made.emit()
	check(sim.stored_count("channel_copper") == 6 and int(sim.state.bag.materials.copper) == 0, "two lots of channel")
	page.unmade.emit()
	page.unmade.emit()
	check(sim.stored_count("channel_copper") == 3 and int(sim.state.bag.materials.copper) == 2, "only the last lot goes back, all three lengths of it")
	page.choose("glasshouse")
	page.made.emit()
	page.done.emit()
	await wait(1.0)
	check(craft()._just.is_empty() and sim.stored_count("glasshouse") == 1, "stepping away keeps it")


func case_only_what_is_there() -> void:
	await garden()
	sim.state.bag.materials.driftwood = 6
	houses(1)
	var made := Workshop.make(sim, "feeder", {"of": "driftwood", "paint": "", "mark": ""})
	var twin: Dictionary = made[0].duplicate(true)
	sim.state.bag.stored_items.append(twin)
	sim.state.bag.stored_items.erase(made[0])
	sim.state.bag.stored_items.append(made[0])
	check(Workshop.unmake(sim, "feeder", "driftwood", made) and sim.stored_count("feeder") == 1 and is_same(sim.state.bag.stored_items[-1], twin), "the very one that was made goes, not one like it")
	check(not Workshop.unmake(sim, "feeder", "driftwood", made) and int(sim.state.bag.materials.driftwood) == 6, "what is gone gives nothing")


func undo_token() -> Vector2:
	await until(func() -> bool: return main.arrange._uid == Arrange.AWAY and main.arrange._out >= 1.0 and main.arrange.tokens.size() == 1 and main.arrange.tokens[0].at != Vector2.INF, "Undo lies there", 5.0)
	check(main.arrange._says(main.arrange.tokens[0]) == "Undo", "and says so")
	await wait(0.4)
	return main.arrange.tokens[0].at


func case_a_dye_is_taken_back() -> void:
	await set_up()
	var shirt := Wardrobe.find(sim, "striped_shirt", 0.0)
	Wardrobe.wear(sim, int(shirt.uid), 0.0)
	var middle := func() -> Vector2: return on_screen(main.person.global_transform * Vector3(0, 0.62, 0))
	await let_go_over("dye", "pigface", middle.call())
	check(shirt.dye == "pigface" and int(sim.state.bag.gifts.pigface) == 8, "a flower is used up")
	await tap_at(await undo_token())
	await wait(0.3)
	check(shirt.dye == null and int(sim.state.bag.gifts.pigface) == 9, "Undo gives back the colour and the flower")
	main.dressing._undye(int(shirt.uid), null, "pigface", "pigface")
	check(int(sim.state.bag.gifts.pigface) == 9, "and only once")
	# On somebody else, and on the line.
	var hat := Wardrobe.find(sim, "straw_hat", 0.0)
	Wardrobe.lend_to(sim, int(hat.uid), who())
	await let_go_over("dye", "pigface", on_screen(main.dressing._pal_of(who()).middle()))
	check(hat.dye == "pigface", "a crab's hat")
	await tap_at(await undo_token())
	await wait(0.3)
	check(hat.dye == null and hat.who == who() and int(sim.state.bag.gifts.pigface) == 9, "is as it was, and still on")
	var line := thing("washing_line")
	Wardrobe.put_up(sim, int(shirt.uid), int(line.uid), 1, main.clock.now())
	main.home.refresh()
	await wait(0.3)
	main.dressing._dye(shirt, "pigface", main.dressing._place_of(shirt))
	await wait(0.2)
	await tap_at(await undo_token())
	await wait(0.3)
	check(shirt.dye == null and shirt.at == "line" and int(sim.state.bag.gifts.pigface) == 9, "so is a shirt on the line")


func case_in_a_room() -> void:
	await garden([["hut", 2, 2]])
	sim.state.bag.gifts = {"pigface": 1}
	main.rooms.enter(thing("hut"))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "in we go")
	await wait(1.0)
	var coat: Dictionary = Wardrobe.worn(sim).body
	await let_go_over("dye", "pigface", on_screen(main.person.global_transform * Vector3(0, 0.62, 0)))
	check(coat.dye == "pigface" and not sim.state.bag.gifts.has("pigface"), "dyed in a hut")
	await tap_at(await undo_token())
	await wait(0.3)
	check(coat.dye == null and int(sim.state.bag.gifts.pigface) == 1, "and taken back there")
	main.dressing._dye(coat, "pigface", main.dressing._place_of(coat))
	main.arrange.clear()
	await wait(0.5)
	check(main.arrange._uid == -1 and coat.dye == "pigface", "once something else begins, it stays")


func case_its_own_colour() -> void:
	await set_up()
	var shirt := Wardrobe.find(sim, "striped_shirt", 0.0)
	Wardrobe.wear(sim, int(shirt.uid), 0.0)
	var dyes := func() -> Array:
		main.satchel.open("sewing")
		main.hud.cloth.open = false
		return main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "dye").map(func(t: Dictionary) -> String: return t.id)
	check(dyes.call() == ["pigface"], "nothing is dyed yet")
	Wardrobe.dye(sim, int(shirt.uid), "pigface")
	check(dyes.call() == ["own", "pigface"], "its own colour comes first")
	var middle: Vector2 = on_screen(main.person.global_transform * Vector3(0, 0.62, 0))
	await let_go_over("dye", "own", middle)
	check(shirt.dye == null and sim.state.bag.gifts == {"pigface": 8}, "and costs nothing")
	await tap_at(await undo_token())
	await wait(0.3)
	check(shirt.dye == "pigface" and sim.state.bag.gifts == {"pigface": 8}, "that can be taken back too, and no flower comes of it")
	Wardrobe.undye(sim, int(shirt.uid))
	await let_go_over("dye", "own", middle)
	check(says() == Wardrobe.words().same_colour, "again says why not: " + says())


func case_a_crown_keeps_its_own() -> void:
	await set_up()
	sim.state.bag.gifts = {"sea_daisy": 2, "pigface": 2}
	var crown := Wardrobe.sew(sim, "flower_crown", 0.0)
	var first: String = crown.dye
	check(not Wardrobe.is_dyed(crown), "a crown is the colour of its flowers")
	sim.state.bag.gifts = {"moonflower": 1, "midnight_glory": 1}
	Wardrobe.dye(sim, int(crown.uid), "moonflower")
	Wardrobe.dye(sim, int(crown.uid), "midnight_glory")
	var uid := int(crown.uid)
	main.save()
	await close_and_open()
	crown = Wardrobe.by_uid(sim, uid)
	check(crown.dye == "midnight_glory" and Wardrobe.is_dyed(crown), "dyed twice, and saved")
	Wardrobe.undye(sim, uid)
	check(crown.dye == first, "its own colour is that of the flowers it was made of")
	crown.first_dye = 7
	check(Wardrobe.own_dye(crown) == null, "one that can't be read is no colour")
