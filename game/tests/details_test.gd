extends "res://tests/faults.gd"
## What a material or a thing is for, where it comes from and what opens it: the card behind Details, the shadows of tools still
## to come, the workbench that opens ready, and when somebody is asked to plant.
##   scripts/test.py details        scripts/test.py details with a folder after -- takes pictures


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func _home(materials := {}, seeds := {}, items := []) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Taro", "place": "river_mouth", "next_place": "long_sand", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9, "gifts": 2}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content).filter(func(step: String) -> bool: return not step.begins_with("used:") and step not in ["made:planks", "made:bricks", "made:rope", "planks_used", Arranging.READY])
	s.places = {"river_mouth": {"refills_utc": now + 7200.0, "visits": 2, "spots": []}}
	s.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}.merged(materials, true)
	s.bag.material_sources = {}
	for kind: String in materials:
		s.bag.material_sources[kind] = "long_sand"
	s.bag.seeds = seeds
	s.bag.gifts = {}
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	await open_home(s)
	for i in items.size():
		_put(items[i], Vector2i(1 + i * 3, 2))
	main.home.refresh()
	await wait(1.0)


func _put(id: String, at: Vector2i) -> void:
	sim.state.home.items.append({"uid": sim._uid(), "id": id, "tile": [at.x, at.y], "turn": 0, "placed_utc": GameClock.time(), "skin": null})


func _said() -> String:
	return " ".join(main.hud._sheet.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)) if main.hud._sheet else ""


func _thing(id: String) -> int:
	return main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == id)


func _touch_more(what: String) -> void:
	var cloth: Cloth = main.hud.cloth
	await tap_at(cloth.position + cloth.more_box(what).get_center())
	await wait(0.8)


func case_a_material_says_what_it_is_for_and_where() -> void:
	await _home({"driftwood": 6, "clay": 2})
	var card := Names.card(sim, main.words, "clay", main.where_from)
	check(card.about == main.words.home.stuff.clay and card.lines[0] == main.where_from("clay"), "what it is and where it comes from: %s" % [card.lines])
	card = Names.card(sim, main.words, "driftwood", main.where_from)
	check(not card.makes.is_empty() and card.makes.size() <= Names.MAKES, "and what it goes into: %s" % [card.makes])
	check(card.makes.all(func(id: String) -> bool: return Patterns.knows(sim, id) and sim.content.objects[id].cost.has("driftwood")), "only what they know how to make")
	for kind: String in Materials.ALL:
		check(Names.card(sim, main.words, kind, main.where_from).about != "", "%s has a card" % kind)
		main.cards.open(kind)
		await process_frame
		await process_frame
		check(main.hud._sheet.get_global_rect().position.y > 0.0, "%s fits" % kind)
	main.cards.open("clay")
	await wait(0.6)
	await picture("details_clay")
	main.hud.close()


func case_details_in_the_satchel_and_back() -> void:
	await _home({"driftwood": 1, "stone": 0})
	Patterns.learn(sim, "workbench", main.clock.now())
	main.satchel.pocket = "craft"
	main.satchel.open("making", "workbench")
	await wait(0.8)
	var cloth: Cloth = main.hud.cloth
	check(cloth.chosen >= 0 and cloth.more.has("details"), "what is chosen has Details beside its button: %s" % [cloth.more])
	await picture("details_button")
	await _touch_more("details")
	check(main.hud.is_open() and main.words.cards.takes in _said(), "its card says what it takes: " + _said())
	await picture("details_thing")
	var rows: Array = main.hud._sheet.find_children("*", "MarginContainer", true, false).filter(func(c: Control) -> bool: return c.has_meta("want"))
	check(rows.size() == Either.price(sim, "workbench").size(), "each of them in a row of its own")
	var first: String = rows[0].get_meta("want")
	await tap_at(rows[0].get_global_rect().get_center())
	await wait(0.6)
	check(main.words.cards.stuff[first] in _said() and main.words.cards.makes in _said(), "which leads to that material: " + _said())
	await press(main.words.cards.back)
	check(sim.content.name_of("workbench") in _said(), "Back is to the thing")
	await press(main.words.cards.back)
	await wait(0.8)
	check(not main.hud.is_open() and cloth.open and main.satchel.mode == "making" and cloth.chosen == _thing("workbench"), "and then to the satchel, as it was")
	cloth.open = false


func case_a_plant_says_where_it_grows() -> void:
	await _home({}, {"taro": 1})
	sim.state.places.river_mouth.visits = 3
	var card := Names.card(sim, main.words, "taro", main.where_from)
	check(card.lines[0] == main.words.cards.seed and card.lines.size() >= 2 and "River Mouth" in " ".join(card.lines), "a seed in the satchel, and where more turn up: %s" % [card.lines])


func case_the_next_tools_lie_there_as_shadows() -> void:
	await _home({"driftwood": 40, "stone": 40, "fibre": 40}, {}, ["workbench"])
	Patterns.learn(sim, "workbench", main.clock.now())
	check(Opens.ahead(sim).size() == Opens.NEXT and Opens.ahead(sim)[0] == "storehouse", "the next few: %s" % [Opens.ahead(sim)])
	main.satchel.pocket = "craft"
	main.satchel.open("making")
	await wait(1.5)
	var cloth: Cloth = main.hud.cloth
	var there: Array = cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == CraftSteps.KIND)
	check(there.map(func(t: Dictionary) -> String: return t.id) == Opens.ahead(sim) and cloth.things.slice(-there.size()) == there, "last on the tray, in order")
	check(there.all(func(t: Dictionary) -> bool: return t.picture != main.hud.thumbs.get(t.id) or main.hud.thumbs.get(t.id) == null), "each as a shadow of itself")
	cloth.down = cloth.widest_down()
	cloth.slide = cloth.widest()
	main.satchel._choose(there[0], _thing(there[0].id))
	await wait(0.8)
	check(cloth.act.is_empty() and cloth.more.has("details") and cloth.more.size() == 1, "it can't be made, and has Details: %s %s" % [cloth.act, cloth.more])
	check(main.words.opens.wait_seen_used_workbench in main.hud._said.text, "a touch says what comes first: " + main.hud._said.text)
	await picture("details_shadows")
	await _touch_more("details")
	check(main.words.opens.title in _said(), "and its card has each step: " + _said())
	await picture("details_opens")
	main.hud.close()
	for id: String in Opens.TOOLS:
		for each: Array in Opens.waits(sim, id):
			check(main.words.opens.has(each[0]), "there are words for %s" % each[0])
		Patterns.learn(sim, id, main.clock.now())
	check(Opens.ahead(sim).is_empty() and Opens.waits(sim, "kiln").is_empty(), "nothing is left once all are known")


func case_flowers_at_the_bench_say_what_opens_them() -> void:
	await _home({"driftwood": 9, "clay": 6}, {}, ["workbench"])
	check(Opens.waits(sim, Opens.FLOWERS) == [["flowers_pot", false], ["flowers_picked", false]], "a pot and three flowers")
	var craft: Node = main.furniture.sets.craft
	craft._to_bench(int(sim.state.home.items[0].uid))
	await wait(1.5)
	check(craft.making.jobs[-1] == "flowers" and craft.making.row.shadow == "flowers", "they lie last, as a shadow: %s" % [craft.making.jobs])
	craft.making.row.bring("flowers", craft.making.jobs_box())
	await picture("details_bench")
	craft.making.other.emit("flowers")
	await wait(0.3)
	check(craft.making != null and main.words.opens.flowers_pot in craft.making.help, "a touch says what is missing, and stays here: " + craft.making.help)
	await picture("details_bench_said")
	craft._leave_bench()
	await wait(1.0)
	sim.state.bag.stored_items.append({"id": "clay_vase", "from_place": "long_sand", "skin": null})
	sim.state.bag.gifts = {"pigface": 3}
	check(Opens.waits(sim, Opens.FLOWERS).is_empty(), "with all of it, there is nothing left to wait for")
	Unfold.ensure(sim)
	sim.state.unfold.known.flowers = {"t": main.clock.now()}
	check(Opens.waits(sim, Opens.FLOWERS).is_empty(), "and nothing once it is there")


func case_make_something_opens_it_ready() -> void:
	await _home({"wax": 6}, {}, ["workbench"])
	sim.state.places.river_mouth = {"spots": [], "visits": 1, "refills_utc": 0.0}
	sim.state.creatures.erase("hawk_moths")  # They come for a lamp.
	var idea := {}
	for one: Dictionary in Guide.ideas(sim, main.clock.now()):
		if one.id == "bench":
			idea = one
	check(idea.get("job", "") != "" and Workshop.has_enough(sim, idea.job, idea.of), "the idea knows what is made, and of what: %s" % idea)
	if idea.is_empty():
		return
	main.nipper._all = [idea]
	main.nipper.idea = idea
	main.nipper._pick = 0
	main.nipper.choose(main.nipper._key(idea))
	var craft: Node = main.furniture.sets.craft
	await until(func() -> bool: return craft.making != null, "the bench opens by itself", 30.0)
	check(craft.making != null and craft.making.job == idea.job and craft.making.look.of == idea.of, "with that on it")
	await wait(1.0)
	await picture("details_ready")
	craft._leave_bench()


func _asked_to_plant() -> String:
	for idea: Dictionary in Guide.ideas(sim, main.clock.now()):
		if idea.id == "plant":
			return idea.show
	return ""


func case_nobody_is_asked_to_plant_for_nothing() -> void:
	await _home({}, {"lilly_pilly": 2})
	sim.mark_seen("planted")
	for id: String in ["pigface", "taro", "coconut", "banksia", "ginger", "sea_daisy", "beach_glory", "paper_daisy"]:  # Many kinds have grown up here.
		sim._event("grown", id, main.clock.now())
	check(_asked_to_plant() == "", "a seed nobody waits for stays quietly in the satchel, not \"%s\"" % _asked_to_plant())
	sim.state.bag.seeds = {"lilly_pilly": 2, "taro": 1}
	check(Guide.met(sim, "tree_frog") and _asked_to_plant() == "taro", "one that an animal comes for is worth a word: \"%s\"" % _asked_to_plant())
	sim._add_plant("taro", Vector2i(1, 2), "river_mouth", main.clock.now())
	sim._add_plant("taro", Vector2i(3, 2), "river_mouth", main.clock.now())
	main.home.refresh()
	check(_asked_to_plant() == "", "and not once enough of them are growing")


func case_a_plant_that_opens_something_is_asked_for() -> void:
	await _home({}, {"pigface": 1})
	sim.mark_seen("planted")
	sim.state.places.long_sand = {"refills_utc": main.clock.now(), "visits": 1, "spots": []}
	check(_asked_to_plant() == "pigface", "the first few kinds open something: \"%s\"" % _asked_to_plant())
	sim.state.steps_seen.erase("planted")
	check(_asked_to_plant() == "pigface", "and the very first is always shown")


## One row of buttons over the tray, whatever is chosen, and what is seldom wanted works from the card.
func case_what_is_seldom_wanted_lies_behind_details() -> void:
	await _home({"driftwood": 60, "stone": 60, "fibre": 60, "planks": 20}, {}, ["fire_ring", "table"])
	sim.state.bag.gifts = {"taro": 9, "sea_spinach": 9}
	sim.state.bag.stored_items = [{"id": "bench", "from_place": "long_sand", "skin": null}, {"id": "clay_jug", "from_place": "long_sand", "skin": null}]
	Patterns.learn(sim, "keepsake_shelf", main.clock.now())
	var cloth: Cloth = main.hud.cloth
	var was := Paper.text
	for how: String in ["", "making", "large", "large making"]:
		var mode := how.trim_prefix("large").strip_edges()
		if how.begins_with("large"):
			Paper.text = Paper.SIZES.max()
		main.satchel.open(mode, "keepsake_shelf" if mode == "making" else "")
		await wait(0.6)
		for page: int in maxi(1, cloth.pages.size() if mode == "making" else 1):
			if mode == "making":
				main.satchel.pocket = cloth.pages[page].id
				main.satchel.fill()
			for i in cloth.things.size():
				main.satchel._choose(cloth.things[i], i)
				check(cloth.rows() <= 1, "%s has one row of buttons%s: %s %s" % [cloth.things[i].id, " with large words" if Paper.text > was else "", cloth.act, cloth.more])
		cloth.open = false
		await wait(0.4)
	Paper.text = was
	main.satchel.open("", "gift:taro")
	await wait(0.8)
	var at := _thing("taro")
	main.satchel._choose(cloth.things[at], at)
	check(main.satchel.tucked.has("table") and not cloth.more.has("table"), "setting it out lies on its card: %s" % main.satchel.tucked)
	await wait(0.4)
	await _touch_more("details")
	await picture("details_ways")
	check(main.words.satchel.table in _buttons_say(), "as a button: %s" % [_buttons_say()])
	await press(main.words.satchel.table)
	await until(func() -> bool: return int(sim.state.bag.gifts.taro) == 8, "and it is set on the table", 20.0)
	check(not main.hud.is_open(), "with nothing left open")


func _buttons_say() -> Array:
	return main.hud._sheet.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text) if main.hud._sheet else []


## A long line leaves its last sentences to the card.
func case_two_lines_are_enough_over_the_tray() -> void:
	await _home({"bark": 6})
	main.hud.say("One short line. Another sentence that is a good deal longer than the first one was. And a third one, which would have made it three lines or more.")
	main.hud.shorten(2)
	await wait(0.1)
	check(main.hud._said.get_line_count() <= 2 and main.hud._said.text.begins_with("One short line.") and main.hud._said.text.ends_with("."), "whole sentences stay: " + main.hud._said.text)
