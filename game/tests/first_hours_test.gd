extends "res://tests/faults.gd"
## What pretend newcomers got lost in during their first half hour, by touch where it matters.
##   scripts/test.py first_hours


func _init() -> void:
	Story.switch(false)  # The first hour with it is in story_hour_test.gd.
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func ids() -> Array:
	return Guide.ideas(sim, main.clock.now()).map(func(i: Dictionary) -> String: return i.id)


## A quokka that has been met and wants a bowl.
func thirsty(s: Dictionary) -> void:
	s.visit.number = 3
	s.steps_seen.append("got")
	s.bag.materials = {"driftwood": 9, "stone": 0, "fibre": 9}


func met_quokka() -> Dictionary:
	var c := Kin.arrive(sim, main.clock.now())
	Kin.meet(sim, c, main.clock.now())
	return c


## Somebody made a Water bowl for it, and it looked at the ground where a bowl might be.
func case_a_thirsty_quokka_drinks_from_a_water_bowl() -> void:
	await home_at("long_sand", thirsty)
	var c := met_quokka()
	await until(func() -> bool: return not main.kin.out.ones.is_empty(), "it is in the garden", 30.0)
	sim.state.bag.stored_items.append({"id": "water_bowl", "from_place": "long_sand", "skin": null})
	var bowl := {}
	for at: Vector2i in [Vector2i(3, 3), Vector2i(2, 3), Vector2i(3, 2), Vector2i(4, 3), Vector2i(2, 4)]:
		if bowl.is_empty():
			bowl = sim.place_stored("water_bowl", at, 0, main.clock.now())
	check(not bowl.is_empty(), "there is room for the bowl")
	main.home.refresh()
	await until(func() -> bool: return main.kin.out.ones[0].act == "drink", "it goes and drinks", 60.0)
	await until(func() -> bool: return "One of its own" in main.hud.toast_text(), "and one says why it could still do with another", 30.0)
	await picture("sips")
	check(Kin.wish(sim, c) == "bowl", "a bowl of its own is still to be made")


## The wish they chose at home is the one they find on the beach, down to what is missing, and it stays.
func case_what_was_chosen_stays_on_the_beach() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		thirsty(s)
		s.places.long_sand.spots = [{"kind": "stone", "taken": false}, {"kind": "driftwood", "taken": false}, {"kind": "stone", "taken": false}, {"kind": "stone", "taken": false}])
	met_quokka()
	main.arrivals.know_all()
	main.nipper._rethink()
	main.nipper.choose(main.nipper.key_of(["kin_stuff"]))
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down they go", 60.0)
	await until(func() -> bool: return main.nipper.idea.id == "kin_find", "the wheel is still what this is about: %s" % main.nipper.idea.id, 10.0)
	check(main.nipper.idea.kind == "stone", "and it is stones that are missing")
	await wait(Nipper.STAYS + 15.0)
	check(main.nipper.idea.id == "kin_find", "a while later as well: %s" % main.nipper.idea.id)
	await picture("chosen")


## Behind the beach the count begins again, so the line says that it is about another place.
func case_the_dunes_are_counted_apart() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void: s.visit.number = 3)
	sim.go_ashore(main.clock.now())
	sim.walk_in(main.clock.now())
	var i: int = ids().find("gather_in")
	check("gather" not in ids(), "not by the same words: %s" % [ids()])
	if check_has(i):
		check("Dunes" in main.nipper._row(Guide.ideas(sim, main.clock.now())[i]).text, "it names the place")


func check_has(at: int) -> bool:
	check(at >= 0, "there is something to pick up: %s" % [ids()])
	return at >= 0


## Nobody is asked for stones for a frog they have never heard of.
func case_nobody_asks_for_a_stranger() -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return not what.begins_with("got"))
		s.steps_seen.append("got")
		s.creatures.erase("tree_frog")
		s.home.items = s.home.items.filter(func(i: Dictionary) -> bool: return i.id != "water_bowl")
		s.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}
		s.places.river_mouth = {"refills_utc": s.last_seen_utc + 9000.0, "visits": 1, "spots": [{"kind": "stone", "taken": false}]})
	sim.go_ashore(main.clock.now())
	sim.state.places.river_mouth.spots = [{"kind": "stone", "taken": false}]
	check("wanted" not in ids(), "nothing is asked for a stranger: %s" % [ids()])
	sim.mark_seen("got:animal_tree_frog:tree_frog")
	check("wanted" in ids(), "once Nipper has told about it, it is: %s" % [ids()])


## From the seat its eye is often out of the picture, and flowers let go there went back in the satchel without a word.
func case_a_present_from_the_seat() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 2
		s.crab.gifts = 0
		s.bag.gifts = {"pigface": 2})
	main.nipper._rethink()
	main.nipper.choose(main.nipper.key_of(["give"]))
	main.hud.cloth.open = false
	await wait(1.0)
	main.travel.go()
	await until(func() -> bool: return main.travel.seated and not main.travel.busy, "on the seat", 30.0)
	await wait(1.5)
	check(main.nipper.idea.id == "give", "the present is still at the top: %s" % main.nipper.idea.id)
	if await pick_from_cloth("gift", "pigface"):
		await wait(0.3)
		await picture("from_the_seat")
		touch(Vector2(195, 330), false)
		await wait(1.0)
	check(int(sim.state.crab.gifts) == 1, "it takes the flowers")


## Whoever wants to fish can on their first evening. It used to hang there only on the second visit.
func case_the_cup_is_out_after_the_first_beach() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 1
		s.steps_seen.erase("shore")
		s.erase("quiet"))
	var cup: Pastime = main.pastimes.named("cup")
	check(not cup._root.visible and not Guide.cup_is_out(sim), "not before there has been a beach")
	sim.mark_seen("about_the_sea")
	check("cup" not in ids(), "and nobody is sent to it: %s" % [ids()])
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down they go", 60.0)
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "and up again", 60.0)
	check(cup._root.visible, "there it hangs")
	check("cup" in ids(), "somebody who asked the sea is told where: %s" % [ids()])
	await wait(4.0)
	cup.start()
	await wait(1.0)
	check(main.pastimes.now == cup, "and it can be used")
	cup.kept().seen = ["octopus"]
	check("cup" not in ids(), "after the first catch it is no longer brought up")


## A look at the page is not the same as being told, so it doesn't make a stranger ask for things.
func case_a_look_at_the_page_introduces_nobody() -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return not what.begins_with("got"))
		s.steps_seen.append("got")
		s.creatures.erase("tree_frog")
		s.home.items = s.home.items.filter(func(i: Dictionary) -> bool: return i.id != "water_bowl"))
	check(Tasks.open(sim, main.words).any(func(t: Dictionary) -> bool: return t.id == "animal_tree_frog"), "the frog is on the page")
	main.hopes.open_page()
	await wait(0.5)
	main.hud.close()
	check(not sim.seen("got:animal_tree_frog:tree_frog"), "but nobody has told them about it")


## The view used to swing round to his idea under somebody who was looking about, again and again.
func case_he_does_not_turn_the_view_under_a_finger() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void: s.visit.number = 2)
	var nipper: Nipper = main.nipper
	await until(func() -> bool: return nipper._calm >= 0.9 and nipper._queue.is_empty(), "it is quiet", 60.0)
	for touched: bool in [true, false]:
		nipper._looked_in = 0
		nipper._told = 1
		nipper._still = 999.0
		nipper._said_once.clear()
		main.travel.untouched = 1.0 if touched else Nipper.STILL + 1.0
		nipper._look_in()
		check(nipper._looked_in == 1, "he has looked in")
		check(nipper._said_once.has("shown " + nipper._key(nipper.idea)) != touched, "and shows it only to somebody who sits still")


## Slow hands have time to touch the way home beside it, and what lies there is a word also on the way up.
func case_going_up_waits_for_slow_hands() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void: s.visit.number = 4)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down they go", 60.0)
	main.nipper.idea = {"id": "gather", "at": "pickup", "have": 0, "need": 1}
	var pat := func() -> void:
		var at := Vector2(195, 300)
		main.ashore._touch_crab(at, main.view.project_ray_origin(at), main.view.project_ray_normal(at))
	pat.call()
	await wait(6.0)
	check(main.wild.tokens.size() == 2 and main.wild._out >= 1.0, "the way home and the map still lie there after six seconds")
	await wait(8.0)
	check(main.wild.tokens.is_empty() and main.mode == main.Mode.SHORE, "it goes by itself, and nobody is taken anywhere")
	main.nipper.idea = {"id": "gather", "at": "pickup", "have": 0, "need": 1}
	pat.call()
	await until(func() -> bool: return main.wild.tokens.size() == 2 and main.wild._out >= 1.0, "another touch brings it back", 4.0)
	await tap_at(main.wild.tokens[0].at)
	check(main.mode == main.Mode.MOVING, "and that goes up: %s" % main.mode)
	await until(func() -> bool: return main.mode == main.Mode.HOME, "home again", 60.0)
	var said: String = main.nipper._row({"id": "wanted", "at": "pickup", "words": {"who": "green tree frog"}, "kind": "stone", "have": 0, "need": 1}).text
	check("{" not in said, "no bare brackets: %s" % said)


## "Pick up what's lying about" stood at 2 of 3, and picking the third made it 3 of 4.
func case_the_last_one_asked_for_is_the_last() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 1
		s.steps_seen.erase("made")
		s.steps_seen.erase("planted")
		s.bag.seeds = {}
		s.bag.materials = {})
	sim.go_ashore(main.clock.now())
	sim.walk_in(main.clock.now())
	var here: Dictionary = sim.state.places[sim.walked_in]
	here.erase("extras")
	here.spots = [{"kind": "driftwood", "taken": false}, {"kind": "fibre", "taken": false}, {"kind": "stone", "taken": false}, {"kind": "seed:taro", "taken": false}]
	for n in 3:
		var i: int = ids().find("gather_in")
		if check_has(i):
			var idea: Dictionary = Guide.ideas(sim, main.clock.now())[i]
			check(idea.have == n and idea.need == 3, "%d of %d, and not %d of 3" % [idea.have, idea.need, n])
		here.spots[n].taken = true
	check("gather_in" not in ids(), "the third finishes it: %s" % [ids()])
	check("one_seed" in ids() or "one_more" in ids(), "what is still missing is asked for by its name: %s" % [ids()])
	here.spots[2].taken = false
	here.extras = ["fed"]
	here.spots.append({"kind": "stone", "taken": false})
	var fed: int = ids().find("gather_in")
	if check_has(fed):
		check(Guide.ideas(sim, main.clock.now())[fed].need == 3, "one more left for whoever has eaten doesn't raise it")


## "Keep this at the top" closed the page, and the line went on about somewhere else.
func case_what_is_kept_shows_at_once() -> void:
	await home_at("washing_cove", func(s: Dictionary) -> void:
		s.visit.number = 5
		s.places.erase("washing_cove")
		s.home.items = s.home.items.filter(func(i: Dictionary) -> bool: return i.id != "hut"))
	main.arrivals.know_all()
	main.nipper._rethink()
	check("new_beach" in ids(), "there is something the game would show first: %s" % [ids()])
	main.hopes.open_page(true)
	await wait(0.5)
	main.hopes.keep("crab:garden")
	await wait(1.0)
	check(main.nipper.idea.id == "hope_garden" and main.hud.goal_text().begins_with("A shy crab"), "it is at the top: %s" % main.hud.goal_text())
	await wait(Nipper.STAYS + 5.0)
	check(main.nipper.idea.id == "hope_garden", "and stays: %s" % main.nipper.idea.id)
	main.hopes.let_go()
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down they go", 60.0)
	main.hopes.keep("crab:garden")
	check(main.hud.toast_text() == main.words.mind.kept_below, "on a beach it says when: %s" % main.hud.toast_text())
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME and not main.walker.is_walking(), "and up again", 60.0)
	await until(func() -> bool: return main.nipper.idea.id == "hope_garden", "there it is: %s" % main.nipper.idea.id, 20.0)


## Steps found at the caves, and the crab had walked on by the next evening.
func case_the_steps_in_the_caves_are_kept_in_mind() -> void:
	await home_at("grass_shoulder", func(s: Dictionary) -> void:
		s.places.sounding_caves = {"refills_utc": s.last_seen_utc + 9000.0, "visits": 1, "spots": [{"kind": "stone", "taken": false}]}
		s.secrets = ["s_marks"]
		s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return what not in ["below", "told:below"]))
	var found: Array = Tasks.open(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "stones")
	check(found.size() == 1 and found[0].place == "sounding_caves" and Tasks.next_step(found[0]).text == "See where the steps go", "In mind has them: %s" % [found])
	if found.size() == 1:
		check(main.hopes.way_to(found[0]).answer == main.words.mind.go.format({"place": main.content.place_in("sounding_caves")}), "and a way there")


## A small crab of theirs sat in the very tuft they were sent to, and took every touch.
func case_what_is_asked_for_wins_the_touch() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 3
		s.places.long_sand.spots = [{"kind": "fibre", "taken": false}, {"kind": "stone", "taken": false}, {"kind": "stone", "taken": false}, {"kind": "stone", "taken": false}, {"kind": "stone", "taken": false}])
	await down()
	await wait(1.0)
	var idea := {"id": "gather", "at": "pickup", "uid": -1, "kind": "fibre", "have": 0, "need": 4, "words": {}, "names": {}}
	main.nipper.idea = idea
	var at := on_screen(main.shore.pickup_nodes[0].global_position + Vector3(0, 0.15, 0))
	var under := func() -> Array: return main.ashore._under_finger(at, main.view.project_ray_origin(at), main.view.project_ray_normal(at)).map(func(o: Array) -> String: return str(o[2].get_method()))
	var pal: SmallCrabs.Pal = main.crabs.ashore.add(sim.crabs.bring_home("long_sand", main.clock.now()), main.shore.pickup_tile(0))
	pal.wait = 99.0
	pal.node.global_position = main.shore.pickup_nodes[0].global_position
	check(main.crabs.gap_ashore(at) < INF, "it sits right there")
	check(main.ashore.is_asked_for(at) and "_go_and" in under.call()[0], "the grass comes first: %s" % [under.call()])
	check("tap_ashore" not in under.call().slice(0, 2), "and the crab doesn't answer for it")
	check(not main.ashore.is_asked_for(at + Vector2(80, 0)), "and only there")
	main.nipper.idea = idea.merged({"kind": "driftwood"}, true)
	check(not main.ashore.is_asked_for(at), "and only while it is asked for")
	# Nipper in front of it steps aside for whoever asks again beside it.
	main.nipper.idea = idea
	var tile: Vector2i = main.shore.pickup_tile(0)
	var eye: Vector3 = main.shore.to_local(main.view.global_position) - main.shore.at(tile)
	main.nipper._path.clear()
	main.nipper._place(tile + Vector2i(roundi(signf(eye.x) if absf(eye.x) > absf(eye.z) else 0.0), roundi(signf(eye.z) if absf(eye.z) >= absf(eye.x) else 0.0)))
	main.nipper.stand_back(main.nipper._middle(tile), main.shore.to_local(main.view.global_position), true)
	await wait(0.3)
	check(not main.nipper._hides_it(), "he no longer hides it")


func _wool_is_due(s: Dictionary) -> void:
	Pastimes.unasked = true
	s.visit.number = 2
	s.unfold = {"walks": 0, "last_utc": null, "known": {"knitting": {"t": GameClock.time()}}}


func _wool_at_home() -> bool:
	return sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == Fleece.BASKET)


## Whoever never sat still long enough never got the basket of wool.
func case_the_wool_comes_to_somebody_who_never_rests() -> void:
	await home_at("long_sand", _wool_is_due)
	await until(_wool_at_home, "it is set down beside them", 40.0)
	check(Calm.of(sim).brought.count(Fleece.BASKET) == 1 and Fleece.BASKET not in main.pastimes.bring(), "once and never again")
	await until(func() -> bool: return "basket of wool" in main.hud.toast_text(), "and Nipper says what it is", 30.0)
	await picture("wool")
	Pastimes.unasked = false


## With no free ground it said nothing and brought nothing.
func case_a_full_garden_keeps_no_wool_away() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		_wool_is_due(s)
		s.unfold.known = {})
	for x in range(-2, 10):
		for y in range(-2, 10):
			if sim.can_place("flat_stone", Vector2i(x, y), 0):
				sim.state.bag.stored_items.append({"id": "flat_stone", "from_place": "long_sand", "skin": null})
				sim.place_stored("flat_stone", Vector2i(x, y), 0, main.clock.now())
	main.home.refresh()
	Unfold.met_alone(sim, "knitting", main.clock.now())
	await until(func() -> bool: return sim.stored_count(Fleece.BASKET) == 1, "it goes into the satchel", 40.0)
	check(not _wool_at_home() and "wool" in ids(), "and Nipper has it in mind: %s" % [ids()])
	await wait(3.0)
	check(sim.stored_count(Fleece.BASKET) == 1, "one is enough")
	Pastimes.unasked = false
