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
	s.steps_seen = Homes.full(sim.content).steps_seen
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
	await press("The Sounding Caves")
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
	says("There are stones at River Mouth")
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
	s.quiet = {"string": {"seen": ["kite"]}}
	var ids: Array = Guide.ideas(sim, now).map(func(i: Dictionary) -> String: return i.id)
	check("see_again" in ids, "somewhere with a story left can be asked for: %s" % [ids])
