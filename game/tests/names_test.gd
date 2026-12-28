extends "res://tests/faults.gd"
## The names of plants, things and animals in the guide: which part of a line they are, the "?" at the end of an idea, and
## the card it opens, at every size of letter.
##   scripts/test.py names        scripts/test.py names with a folder after -- takes pictures


const Sentences := preload("res://tests/sentences.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


## A garden some weeks in, at a place whose river has frogs and moths, with these seeds in the satchel.
func _home(seeds := {}, plants := []) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Taro", "place": "river_mouth", "next_place": "long_sand", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content)
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.places = {"river_mouth": {"refills_utc": now + 7200.0, "visits": 2, "spots": []}}
	s.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}
	s.bag.seeds = seeds
	s.bag.seed_sources = {}
	s.bag.gifts = {}
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	await open_home(s)
	for i in plants.size():
		sim._add_plant(plants[i], Vector2i(1 + i * 2, 2), "river_mouth", now)
	main.home.refresh()
	await wait(1.0)


func note() -> GuideNote:
	return main.hud.note


func _cloth(key: String) -> int:
	main.hud.hush()
	main.nipper._rethink()
	await until(func() -> bool: return note().there >= 1.0 and main.hud._goal.modulate.a >= 1.0, "the guide shows", 60.0)
	var rows: Array = main.nipper.rows()
	var at := rows.find_custom(func(r: Dictionary) -> bool: return r.key.begins_with(key))
	check(at >= 0, "%s is an idea: %s" % [key, rows.map(func(r: Dictionary) -> String: return r.key)])
	if at > 0:
		rows.push_front(rows.pop_at(at))
	note().unroll(rows)
	await wait(1.0)
	return 0


func _ask(i: int) -> void:
	await tap_at(note()._ask_box(i).get_center())
	await wait(1.0)


## Every word on the card that is open.
func _said() -> String:
	return " ".join(main.hud._sheet.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)) if main.hud._sheet else ""


func case_where_a_name_is_in_a_line() -> void:
	var names := {"taro": "taro", "moonflowers": "moonflower"}
	check(Names.spans("Plant your taro seed", names) == [{"id": "taro", "from": 11, "to": 15}], "one name")
	check(Names.spans("Two Moonflowers and two taro", names).map(func(s: Dictionary) -> String: return s.id) == ["moonflower", "taro"], "two, in order, whatever their first letter")
	check(Names.spans("Tarots and lotaro", names).is_empty(), "never part of another word")
	check(Names.spans("[b]taro[/b] {name}", names).size() == 1, "nor put off by odd letters")
	check(Names.called(sim.content, "lantern") == {"lantern": "lantern"} and Names.called(sim.content, "") == {}, "without its little word")


func case_an_idea_with_a_name_can_be_asked_about() -> void:
	await _home({"moonflower": 1})
	await _cloth("plant")
	await picture("names_cloth")
	check(note().rows[0].names.size() == 1 and note()._ask_box(0).size.x >= 48.0 and note()._ask_box(0).size.y >= 48.0, "it has a ? with room for a thumb")
	var before: String = main.nipper._key(main.nipper.idea)
	await _ask(0)
	check(main.hud.is_open() and not note().open, "the ? opens a card and rolls the cloth up")
	check("Moonflower" in _said() and main.words.plants.moonflower in _said(), "with its name and a line about it: " + _said())
	check(main.words.cards.seed in _said(), "and where it is")
	check(main.nipper._key(main.nipper.idea) == before, "and the idea stays as it was")
	await picture("names_seed")
	var stood: Vector2i = main.walker.tile
	await tap_at(Vector2(195, 200))
	await wait(1.0)
	check(not main.hud.is_open() and main.walker.tile == stood, "a touch beside it only closes it")
	await _cloth("plant")
	await tap_at(note()._boxes[0].position + Vector2(100, 30))
	await wait(1.0)
	check(not main.hud._sheet, "anywhere else on the idea does what it always did")


func case_an_idea_without_a_name_has_none() -> void:
	await _home()
	await _cloth("rest" if main.nipper.rows().is_empty() else main.nipper.rows()[0].key)
	for i in note().rows.size():
		check(note()._ask_box(i).has_area() == not note().rows[i].names.is_empty(), "%s" % note().rows[i].text)


func case_an_animal_says_what_it_comes_for() -> void:
	await _home({}, ["taro"])
	await _cloth("tree_frog")
	await _ask(0)
	var said := _said()
	check("Green tree frog" in said and main.words.cards.visit in said, "who it is, and that there is no rush: " + said)
	check("0 of 1" in said and "1 of 2" in said, "how many are here: " + said)
	await picture("names_frog")
	for want: Control in main.hud._sheet.find_children("*", "MarginContainer", true, false):
		check(want.get_global_rect().size.y >= 48.0, "with room for a thumb on each")
		if want.get_meta("want") == "taro":
			await tap_at(want.get_global_rect().get_center())
			break
	await wait(1.0)
	check("Taro" in _said() and main.words.cards.home in _said() and "1 of 2 so far" in _said(), "one of them has a card of its own: " + _said())
	await picture("names_garden")
	var turn: float = main.view.turn
	await press(main.words.cards.show)
	await wait(2.0)
	check(not main.hud.is_open(), "it can be shown")
	var at := on_screen(main.home.things[int(sim.state.home.plants[0].uid)].global_position)
	check(in_view(at) or main.view.turn != turn, "and there it is, at %s" % at)
	await _cloth("tree_frog")
	await _ask(0)
	main.cards.open("taro", "tree_frog")
	await wait(0.5)
	await press(main.words.cards.back)
	check("Green tree frog" in _said(), "and back is to the frog")
	main.hud.close()


## The moths want moonflowers, which nobody has found.
func case_what_is_not_found_yet_is_only_hinted_at() -> void:
	await _home()
	sim.state.places.river_mouth.visits = 0  # On the way there. It grows on the bank, for whoever has been.
	check(not Names.known(sim, "moonflower"), "nobody has seen one")
	await _cloth("hawk_moths")
	await _ask(0)
	check("oonflower" not in _said() and "Not found yet" in _said(), "the moths' card doesn't say its name: " + _said())
	await picture("names_moths")
	main.cards.open("moonflower", "hawk_moths")
	await wait(1.0)
	check("oonflower" not in _said() and main.words.cards.hints.moonflower in _said(), "nor does its own: " + _said())
	await picture("names_unknown")
	main.hud.close()
	for id: String in sim.content.plants:
		var known := Names.known(sim, id)
		var card := Names.card(sim, main.words, id, main.where_from)
		check(known or not " ".join([card.name, card.about] + card.lines).containsn(sim.content.name_of(id)), "%s is not given away" % id)


func case_what_counts_as_found() -> void:
	await _home()
	sim.state.places.river_mouth.spots = [{"kind": "seed:taro", "taken": false}]
	check(Names.known(sim, "taro"), "lying where they have been")
	sim.state.places.river_mouth.visits = 0
	check(not Names.known(sim, "taro"), "but not where they haven't")
	sim.state.places.river_mouth.visits = 1
	sim.take("river_mouth", 0)
	sim.state.bag.seeds.clear()
	sim.state.places.river_mouth.spots.clear()
	check(Names.known(sim, "taro"), "once in the satchel, it is known for good")
	check(Names.known(sim, "lantern") and Names.known(sim, "stone") and Names.known(sim, "gull"), "things, stones and animals are never kept back")


## Every card there is, in the home of somebody new and in a full one, at every size of letter.
func case_every_card_fits() -> void:
	for full: bool in [false, true]:
		await _home()
		if full:
			await open_home(Homes.full(sim.content))
		if not sim.state.has("options"):
			sim.state.options = {}
		for size: float in Paper.SIZES:
			sim.state.options.text = size
			main.apply_wishes()
			for id: String in sim.content.plants.keys() + sim.content.creatures.keys() + ["driftwood", "stone", "fibre", "lantern", "water_bowl", "hut", "tea_dresser", "bunting"]:
				var card := Names.card(sim, main.words, id, main.where_from)
				for line: String in [card.about] + card.lines:
					var flaw := Sentences.flaw(line, main.crab_name())
					check(flaw == "", "%s in the card of %s: \"%s\"" % [flaw, id, line])
				main.cards.open(id)
				await process_frame
				await process_frame
				var box: Rect2 = main.hud._sheet.get_global_rect()
				check(box.position.y > 0.0 and box.end.y <= 844.0 and box.position.x >= 0.0 and box.end.x <= 390.0, "%s fits at size %s: %s" % [id, size, box])
				for b: Button in main.hud._sheet.find_children("*", "Button", true, false):
					check(b.get_global_rect().size.y >= 47.9, "%s has room for a thumb at size %s: %s" % [id, size, b.get_global_rect().size])
			main.hud.close()
	sim.state.options.text = 1.0
	main.apply_wishes()


## The longest ideas with names in them, at every size of letter: two lines at most, and the ? beside what it is about.
func case_the_cloth_at_every_size() -> void:
	await _home({"beach_glory": 1}, ["taro"])
	if not sim.state.has("options"):
		sim.state.options = {}
	for size: float in Paper.SIZES:
		sim.state.options.text = size
		main.apply_wishes()
		var rows := []
		for id: String in ["water_dragon", "honeyeater", "penguin"]:
			var about := {"id": id, "at": "player", "uid": -1, "have": 1, "need": 3, "words": {}, "names": {}}
			rows.append(main.nipper._row(about))
		rows.append(main.nipper._row({"id": "plant", "at": "satchel", "uid": -1, "have": 0, "need": 0, "show": "beach_glory", "words": Guide._seed_words(sim, "beach_glory"), "names": Names.called(sim.content, "beach_glory")}))
		await until(func() -> bool: return note().there >= 1.0, "the guide shows", 60.0)
		note().unroll(rows)
		await wait(1.0)
		for i in rows.size():
			check(note()._ask_box(i).has_area() and note()._texts[i].get_line_count() <= 2, "\"%s\" takes %d lines at size %s" % [rows[i].text, note()._texts[i].get_line_count(), size])
			check(note().at(note()._ask_box(i).get_center()) == GuideNote.ASK + rows[i].key and note().name_in(GuideNote.ASK + rows[i].key) != "", "and its ? is there")
		check(note()._box.position.y > 380.0 and not main.hud.satchel_shown(), "and more than the upper third of the world still shows: %s" % note()._box)
		await picture("names_size_%d" % roundi(size * 100))
		note().open = false
		await wait(1.0)
	sim.state.options.text = 1.0
	main.apply_wishes()


func case_the_line_and_the_captions_stand_out() -> void:
	await _home({"moonflower": 1})
	main.nipper.choose(main.nipper.rows().filter(func(r: Dictionary) -> bool: return r.key.begins_with("plant"))[0].key)
	main.hud.close()
	await wait(3.0)
	main.nipper.say("That moonflower is by the taro.")
	check(main.hud._said.get_line_count() == 1 and main.hud._said._lines != null, "it is laid out as it would be without the marks")
	check(main.hud._said.names.size() == 1 and main.hud._said.names[0].id == "moonflower", "what he is on about is marked, and nothing else")
	await wait(1.0)
	check(note().shown.names.size() == 1, "and so is the name in the line at the top")
	await picture("names_line")
	main.hud.say("Nothing to see.")
	check(main.hud._said.names.is_empty(), "and nothing is left of it afterwards")
