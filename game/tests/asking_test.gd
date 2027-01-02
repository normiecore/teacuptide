extends "res://tests/faults.gd"
## Wanting a stone and asking the crab for somewhere else: every answer is true, and none of them leaves anybody stuck.
##   scripts/test.py asking


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func _shown(p: String) -> void:
	main.travel._show(p)
	await until(func() -> bool: return not main.travel.busy, "it answers about " + p, 30.0)


func says(part: String) -> void:
	check(part in main.hud.toast_text(), "\"%s\" is in \"%s\"" % [part, main.hud.toast_text()])


func _at_the_shoulder(rested := true) -> void:
	var now := GameClock.time()
	var made := Sim.new(sim.content, 7)
	made.start_new(now - 3.0 * 86400.0)
	var s := made.state
	s.crab.name = "Biscuit"
	s.steps_seen = Homes.seen_all(sim.content)
	s.visit = {"started_utc": now, "number": 9, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.home.items = []
	s.home.plants = []
	s.last_seen_utc = now
	s.crab.merge({"arrived_utc": now - 14400.0, "leaves_utc": now + 72000.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.crab.merge({"place": "grass_shoulder", "next_place": "river_mouth", "nudges": {}, "whims": {"river_mouth": 0.0, "sounding_caves": 0.0},
		"last_visit_utc": {"river_mouth": now - 9.0 * 86400.0, "sounding_caves": now, "grass_shoulder": now}, "favourite_area": "none"}, true)
	s.places = {"grass_shoulder": {"refills_utc": now + 7200.0, "visits": 1, "spots": [{"kind": "stone", "taken": false}]},
		"river_mouth": {"refills_utc": now + 7200.0, "visits": 1, "spots": [{"kind": "stone", "taken": false}]},
		"sounding_caves": {"refills_utc": now + 7200.0, "visits": 1, "spots": []}}
	s.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}
	if not rested:
		s.crab.rest_until_utc = now + 900.0
	await open_home(s)
	main.travel.go()
	await until(func() -> bool: return main.travel.seated, "sitting between its eyes", 30.0)
	await wait(3.4)


func case_you_pick_and_it_goes() -> void:
	await _at_the_shoulder(false)
	sim.state.crab.whims.river_mouth = 9.0
	await until(func() -> bool: return main.crab_button.modulate.a >= 1.0, "there is a button for it", 20.0)
	await picture("asking_seat")
	await tap_at(main.crab_button.get_global_rect().get_center())
	await wait(1.0)
	check(main.hud.is_open(), "it lists where to")
	await picture("asking_where")
	await _pick("sounding_caves")
	await until(func() -> bool: return sim.is_walking(), "and off it goes, rested or not", 20.0)
	check(sim.bound_for() == "sounding_caves", "to the place that was picked")


func case_further_along() -> void:
	await _at_the_shoulder()
	sim.state.places.long_sand = {"refills_utc": main.clock.now() + 7200.0, "visits": 1, "spots": []}
	check("long_sand" in sim.can_go() and "washing_cove" not in sim.can_go(), "places that have been seen can be asked for: %s" % [sim.can_go()])
	for t: Dictionary in Tasks.open(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id.begins_with("see_")):
		check(main.hopes.way_to(t).answer == main.words.mind.go.format({"place": main.content.place_in(t.to)}), "the page In mind leads to the place it names: %s" % [main.hopes.way_to(t)])
	await _shown("long_sand")
	await until(func() -> bool: return sim.is_walking(), "it sets off", 10.0)
	check(sim.state.crab.next_place == "river_mouth" and sim.bound_for() == "long_sand", "by way of the river")


func case_where_the_stones_are() -> void:
	await _at_the_shoulder()
	main.travel.leave()
	await wait(1.0)
	check("on the beach right here" in main.where_from("stone"), main.where_from("stone"))
	sim.state.places.grass_shoulder.spots[0].taken = true
	check("at River Mouth" in main.where_from("stone"), main.where_from("stone"))
	sim.state.places.green_pool = {"refills_utc": main.clock.now(), "visits": 1, "spots": []}
	main.hud.hush()
	main.nipper.idea = Guide.ideas(sim, main.clock.now()).filter(func(i: Dictionary) -> bool: return i.id == "water_dragon")[0]
	check("There are stones at River Mouth" in main.nipper._where_from(), "Nipper says so for the lizard: " + main.nipper._where_from())
	main.satchel.open()
	await wait(1.0)
	var pile := Vector2.ZERO
	for y in range(400, 844, 6):
		for x in range(0, 390, 6):
			if pile == Vector2.ZERO and main.hud.cloth.pile_at(Vector2(x, y)) == 1:
				pile = Vector2(x + 6, y + 6)
	check(pile != Vector2.ZERO, "the stones in the satchel can be touched")
	await tap_at(pile)
	await wait(0.5)
	check("There are stones at River Mouth" in main.hud.toast_text() or Names.card(sim, main.words, "stone", main.where_from).lines.any(func(l: String) -> bool: return "There are stones at River Mouth" in l), "it says where more is, or else its card does: " + main.hud.toast_text())
	await picture("asking_stone")


## On a beach: what an animal waits for is named and pointed out, and once it is bare he says so and where to go instead.
func case_what_lies_there() -> void:
	await _at_the_shoulder()
	main.travel.leave()
	sim.state.places.green_pool = {"refills_utc": main.clock.now() + 7200.0, "visits": 1, "spots": []}
	sim.state.places.grass_shoulder.spots = [{"kind": "fibre", "taken": false}, {"kind": "stone", "taken": false}]
	main.ashore._begin_dressing()
	await wait(1.0)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down on the beach", 60.0)
	var ids: Array = Guide.ideas(sim, main.clock.now()).map(func(i: Dictionary) -> String: return i.id)
	check("wanted" in ids and ids.find("wanted") < ids.find("climb"), "the stone is an idea: %s" % [ids])
	await wait(1.0)
	check("stone" in main.ashore._wants, "and it glints from the start")
	var wanted: Dictionary = main.nipper._all.filter(func(i: Dictionary) -> bool: return i.id == "wanted")[0]
	main.nipper.idea = wanted.merged({"id": "gather", "kind": "fibre"}, true)
	check("stones" in main.nipper._row(wanted).text and "stone" in main.nipper._row(wanted).names.map(func(s: Variant) -> String: return str(s)).reduce(func(a: String, b: String) -> String: return a + b, ""), "whatever is first, this one names what the animal wants: %s" % main.nipper._row(wanted))
	main.nipper.choose("wanted -1 ")
	await wait(1.0)
	says("some stones over here")
	await picture("asking_wanted")
	for s: Dictionary in sim.state.places.grass_shoulder.spots:
		s.taken = true
	main.hud.hush()
	main.nipper._rethink()
	main.nipper.choose("bare -1 ")
	main.nipper.ask()
	var said: String = main.nipper._last
	main.nipper._rethink()
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "bare"), "a bare beach is known to be bare")
	var bare: Dictionary = Guide.ideas(sim, main.clock.now()).filter(func(i: Dictionary) -> bool: return i.id == "bare")[0]
	main.nipper.idea = bare
	said = main.nipper._fill(main.words.guide.bare.say + main.nipper._where_from(), bare)
	check("everything picked up" in said and "There are stones at River Mouth" in said, said)


func case_the_walk_can_be_skipped() -> void:
	await _at_the_shoulder()
	await _shown("river_mouth")
	await until(func() -> bool: return sim.is_walking(), "it sets off", 10.0)
	check(not main.crab_button.visible, "nothing offers to skip it straight away")
	await until(func() -> bool: return main.crab_button.modulate.a >= 1.0, "then something does", 30.0)
	check(main.crab_button.size.y >= 48.0 and main.crab_button.position.x + main.crab_button.size.x < main.hud.satchel.position.x, "large enough, and clear of the satchel")
	await picture("asking_skip")
	await tap_at(main.crab_button.get_global_rect().get_center())
	await until(func() -> bool: return not sim.is_walking(), "and it is there in a few seconds", 90.0)
	check(sim.state.crab.place == "river_mouth", "where it was going")
	await wait(1.0)
	check(not main.crab_button.visible or main.crab_button._what != "skip_walk", "and nothing is left of it")


func case_always_something_to_do() -> void:
	await _at_the_shoulder()
	var s: Dictionary = sim.state
	var now: float = main.clock.now()
	for place: String in s.places:
		s.places[place].spots = []
	var shown: Array = Guide.ideas(sim, now).slice(0, Guide.TOP).map(func(i: Dictionary) -> String: return i.id)
	check(shown.any(func(id: String) -> bool: return id not in Guide.NOT_NOW + Guide.TENDING and not Guide.MET_AT.has(id)), "one of these can be done now: %s" % [shown])
	s.choices.c_garden = "tidy"
	s.secrets.append("s_old_shell")
	sim.mark_seen("shell_open")
	sim.mark_seen("old_house")
	sim.mark_seen("told:shell")
	s.quiet = {"string": {"seen": ["kite"]}}
	var ids: Array = Guide.ideas(sim, now).map(func(i: Dictionary) -> String: return i.id)
	check("see_again" in ids, "somewhere with a story left can be asked for: %s" % [ids])


## Sitting between its eyes with Long Sand already seen, and what lies behind it as well unless `dunes` is false.
func _knowing(dunes := true) -> void:
	await _at_the_shoulder()
	sim.state.places.long_sand = {"refills_utc": main.clock.now() + 7200.0, "visits": 1, "spots": []}
	if dunes:
		sim.state.places.dunes = {"refills_utc": main.clock.now() + 7200.0, "visits": 1, "spots": []}


func _list() -> void:
	main.travel.choose()
	await wait(0.6)
	check(main.hud.is_open(), "it lists where to")


func _map() -> MapView:
	return main.hud._sheet.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c is MapView)[0] if main.hud._sheet else null


## What the map says of a place, or {}.
func _on_map(place: String) -> Dictionary:
	for n: Dictionary in _map()._names:
		if n.place == place:
			return n
	return {}


func _pick(place: String) -> void:
	await tap_at(_map().get_global_transform() * (_on_map(place).box as Rect2).get_center())
	await wait(0.4)


## With two places a list says it quicker, and then there is a map. Neither says anything of a place nobody has come upon.
func case_the_map_comes() -> void:
	await _knowing(false)
	sim.state.places.erase("river_mouth")
	sim.state.places.erase("sounding_caves")
	main.travel.choose()
	await wait(0.6)
	check(button(main.content.name_of("river_mouth")) != null and button(main.content.name_of("dunes")) == null, "a list, and nothing of the Dunes")
	main.hud.close()
	check(not main.travel.can_map(), "and no map from the name of the place either")
	sim.state.places.dunes = {"refills_utc": main.clock.now() + 7200.0, "visits": 1, "spots": []}
	await _list()
	check(_map() != null, "the third place brings the map")
	var known: Array = _map()._names.filter(func(n: Dictionary) -> bool: return not n.new).map(func(n: Dictionary) -> String: return n.place)
	known.sort()
	check(known == ["dunes", "grass_shoulder", "long_sand"], "with what they have found: %s" % [known])
	var unseen: Array = _map()._names.filter(func(n: Dictionary) -> bool: return n.new)
	check(unseen.size() == 2 and unseen.all(func(n: Dictionary) -> bool: return n.says == main.words.steps.map.new), "and the two beaches next to this one without their names")
	check(sim.seen("map_dunes") and not sim.seen("map_middle"), "it has cleared over what is found")
	await _pick("sounding_caves")
	await until(func() -> bool: return sim.is_walking(), "one of those can be gone to", 20.0)


func case_places_behind_a_beach() -> void:
	await _knowing()
	await _list()
	var at := _on_map("dunes")
	check(at.inner and not _on_map("long_sand").inner and _on_map("middle").is_empty(), "the Dunes are a place further in, and the Middle isn't there")
	var names: Array = _map()._names
	for n: Dictionary in names:
		check(Rect2(Vector2(-MapView.SPILL, 0), _map().size + Vector2(MapView.SPILL * 2.0, 0)).encloses(n.box), "%s is on the page" % n.place)
		check(_map().at_point(n.box.get_center()) == n.place, "a touch on %s is a touch on it" % n.place)
		check(names.all(func(o: Dictionary) -> bool: return o == n or not o.box.intersects(n.box)), "nothing lies over %s" % n.place)
	await picture("asking_behind")
	await _pick("dunes")
	await until(func() -> bool: return sim.is_walking(), "it sets off", 20.0)
	check(sim.bound_for() == "long_sand" and main.travel.further == "dunes", "to the beach, and the Dunes are remembered")
	await until(func() -> bool: return not main.travel.busy, "it is on its way", 10.0)
	await wait(4.0)
	main._drag(Vector2(-90, 0))
	var turned: float = main.view.turn
	await wait(6.0)
	check(main.travel.going() != "" and is_equal_approx(main.view.turn, turned), "the view stays where they turned it on the way: %.2f and %.2f" % [turned, main.view.turn])
	main.travel._show("sounding_caves")
	check(main.travel.further == "", "a place chosen afterwards replaces them")


## More places behind one beach than there is room for names: some are a dot, until that is touched.
func case_more_names_than_room() -> void:
	await _knowing()
	await _list()
	var map := _map()
	var before := "washing_cove"
	for i in 20:
		var id := "further_%d" % i
		main.content.places[id] = {"id": id, "name": "A Place Further In", "walk_in_from": before, "neighbours": []}
		before = id
		var n: Dictionary = map._about(id, "A Place Further In", map.on(Island.landing("washing_cove") * Vector3(0, 0, -8.0 - 6.0 * i)), "")
		map._names.append(n)
	var began := Time.get_ticks_msec()
	map._arrange()
	print("Laid %d names in %d ms" % [map._names.size(), Time.get_ticks_msec() - began])
	_clear_of_each_other(map)
	var dots: Array = map._names.filter(func(n: Dictionary) -> bool: return n.folded)
	check(not dots.is_empty() and dots.all(func(n: Dictionary) -> bool: return n.inner and n.who == "" and not n.here), "only places further in with nobody to see are dots: %d" % dots.size())
	map.queue_redraw()
	await picture("asking_dots")
	var one: Dictionary = dots[0]
	await tap_at(map.get_global_transform() * (one.box as Rect2).get_center())
	await wait(0.3)
	check(main.hud.is_open() and not one.folded, "a touch on a dot writes its name and goes nowhere")
	_clear_of_each_other(map)
	await picture("asking_dot_touched")
	for i in 20:
		main.content.places.erase("further_%d" % i)
	main.hud.close()


func _clear_of_each_other(map: MapView) -> void:
	for n: Dictionary in map._names:
		check(map._names.all(func(o: Dictionary) -> bool: return not MapView._over_each_other(n, o)), "nothing lies over %s" % n.place)


## The crab is at that beach already: they climb down, and walk on by themselves.
func case_walking_on_to_the_dunes() -> void:
	await _knowing()
	main.travel.leave()
	await wait(2.0)
	sim.state.crab.place = "long_sand"
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.ashore._begin_dressing()
	await wait(1.0)
	main.travel.go()
	await until(func() -> bool: return main.travel.seated, "sitting between its eyes", 30.0)
	await wait(1.0)
	await _list()
	check(not _on_map("long_sand").is_empty() and _on_map("long_sand").here, "the beach they are at is on the map, and lit")
	await _pick("dunes")
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "they climb down", 60.0)
	await until(func() -> bool: return sim.here() == "dunes", "and walk on to the Dunes", 60.0)
	check(main.travel.further == "", "it is asked once")


## Leaving a beach unseen is asked about first, and the answer keeps what was chosen.
func case_set_off_anyway_to_the_dunes() -> void:
	await _knowing()
	sim.state.places.erase("grass_shoulder")
	await _list()
	await _pick("dunes")
	await until(func() -> bool: return button(main.words.steps.set_off) != null, "it asks whether to look first", 20.0)
	await press(main.words.steps.set_off)
	await until(func() -> bool: return sim.is_walking(), "it sets off anyway", 20.0)
	check(main.travel.further == "dunes", "and the Dunes are still remembered")


## What a page that names a place uses. It says whether it can be done, and calls back once they are there.
func case_a_page_sends_them_to_a_place() -> void:
	await _knowing()
	main.travel.leave()
	await wait(2.0)
	sim.state.crab.place = "long_sand"
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.ashore._begin_dressing()
	await wait(1.0)
	var there := [0]
	var came := func() -> void: there[0] += 1
	check(main.travel.go_to_place("dunes", came), "from the garden it can be done")
	await until(func() -> bool: return there[0] == 1, "and it says so once they stand there", 90.0)
	check(sim.here() == "dunes", "at the Dunes")
	check(main.travel.go_to_place("long_sand", came), "the beach in front can")
	await until(func() -> bool: return there[0] == 2, "and back down they go", 60.0)
	check(sim.here() == "long_sand", "on the beach")


## From a beach to what lies behind another: up again, one question, and then all the way there.
func case_from_one_beach_to_another() -> void:
	await _down_at_the_shoulder()
	var there := [0]
	check(not main.travel.go_to_place("washing_cove"), "not to a beach the crab can't be asked for yet")
	check(main.mode == main.Mode.SHORE, "and nobody has moved")
	check(main.travel.go_to_place("dunes", func() -> void: there[0] += 1), "it can be done from a beach")
	await until(func() -> bool: return button(main.words.steps.set_off) != null, "the crab asks", 90.0)
	check(main.travel.seated and not sim.is_walking(), "with them in front of it, and it hasn't gone")
	await wait(2.0)
	await picture("asking_sure")
	await press(main.words.steps.set_off)
	await until(func() -> bool: return sim.is_walking(), "it sets off without another question", 20.0)
	check(sim.bound_for() == "long_sand" and main.travel.further == "dunes", "to the beach in front of the Dunes")


func case_changed_their_mind() -> void:
	await _down_at_the_shoulder()
	main.travel.go_to_place("river_mouth")
	await until(func() -> bool: return button(main.words.steps.set_off) != null, "the crab asks", 90.0)
	await press(main.words.steps.present.stay)
	await wait(6.0)
	check(not sim.is_walking() and main.travel.seated and not main.hud.is_open() and not main.travel.busy, "it stays, and they still sit there")
	check(main.travel.further == "" and not main.travel.facing_it, "and nothing is left of it")
	main.travel.go_to_place("river_mouth")
	await until(func() -> bool: return sim.is_walking(), "from the seat it goes without asking", 20.0)


func _down_at_the_shoulder() -> void:
	await _knowing()
	main.travel.leave()
	await wait(2.0)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down on the beach", 60.0)
	await wait(1.0)


## The name of the place at the top of the list of quests opens the map, on a beach too, and from there it is the same trip.
func case_the_map_from_a_beach() -> void:
	await _down_at_the_shoulder()
	main.hopes.open_page()
	await wait(0.6)
	var name: Array = main.hopes.page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.get_meta("says", "") == main.words.steps.map.open)
	check(name.size() == 1 and name[0].size.y >= 44.0, "the name of the place can be touched")
	await picture("asking_map_name")
	await tap_at(name[0].get_global_rect().get_center())
	await wait(1.0)
	check(_map() != null and _map()._me != Vector2.ZERO, "the map, with them on the beach and the crab beside it")
	await picture("asking_map_ashore")
	await _pick("grass_shoulder")
	check(not main.hud.is_open() and main.mode == main.Mode.SHORE, "where they are already, it only closes")
	main.travel.open_map()
	await wait(0.6)
	await _pick("dunes")
	await until(func() -> bool: return button(main.words.steps.set_off) != null, "anywhere else, the crab asks", 90.0)
