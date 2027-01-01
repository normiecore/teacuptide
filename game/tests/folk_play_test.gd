extends "res://tests/stories_test.gd"
## The people of the island by touch: meeting a visitor, a favour from asking to thanks, and somebody coming along on the
## crab and getting off at home, where their window lights up.
## godot --headless --path game -s res://tests/folk_play_test.gd


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func parts() -> Array:
	return ["visitor", "passenger", "favour", "tea", "asked_first"]


## Puts somebody on this beach today, whoever would have been there.
func put(who: String, place: String) -> void:
	for p: String in Folk.of(sim).about:
		Folk.of(sim).about[p].erase(who)
	Folk.of(sim).about[place] = [who]


func beside(who: String) -> Vector2i:
	var at: Vector2i = main.shore.spot(who)
	for step: Vector2i in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		if can_go(at + step):
			return at + step
	check(false, "somebody can get to %s" % who)
	return at


func visitor() -> void:
	for place: String in Passers.SPOT:
		put("baker", place)
		await land_at(place)
		check(main.shore.people.has("baker"), "Hetty is on %s" % place)
		check(not main.shore.can_walk(main.shore.spot("baker")), "nobody walks through Hetty on %s" % place)
		beside("baker")
		await picture("baker_" + place)
		await home_again()
	put("baker", "long_sand")
	await land_at("long_sand")
	var talks := int(sim.state.people.get("baker", {}).get("talks", 0))
	await meet("baker", beside("baker"))
	await picture("met")
	await read_on()
	check(Folk.is_known(sim, "baker") and int(sim.state.people.baker.talks) == talks + 1, "Hetty has been met")
	await home_again()


func passenger() -> void:
	sim.talk("nell")
	for i in 30:  # Whatever comes before her asking.
		if Folk.next(sim, "baker").kind == "ride":
			break
		Folk.heard(sim, "baker", Folk.next(sim, "baker"), sim.state.last_seen_utc)
		if Folk.next(sim, "baker").kind == "enough":
			Folk.of(sim).today.clear()
			sim.state.visit.number = int(sim.state.visit.number) + 1
	check(Folk.next(sim, "baker").kind == "ride", "Hetty asks for a lift")
	put("baker", "long_sand")
	await land_at("long_sand")
	await meet("baker", beside("baker"))
	await read_on("There's room")
	check(Folk.is_aboard(sim, "baker"), "there is room for Hetty")
	await read_on()
	await wait(4.0)
	await picture("walks_over")
	await home_again()
	await until(func() -> bool: return main.islanders.seated.has("baker"), "Hetty sits on the crab")
	await wait(1.0)
	await picture("aboard")
	var on := func() -> Vector2: return on_screen(main.islanders.seated.baker.global_position + Vector3(0, 0.7, 0))
	await bring(on)
	await tap_at(on.call())
	await until(func() -> bool: return main.hud.is_open(), "Hetty talks up here", 10.0)
	await read_on()
	sim.state.crab.walks = int(sim.state.crab.walks) + 1
	sim.state.crab.place = "washing_cove"
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	await wait(3.0)
	for i in 4:  # What else she has to say may come first.
		if not Folk.is_aboard(sim, "baker"):
			break
		await bring(on)
		await tap_at(on.call())
		await until(func() -> bool: return main.hud.is_open(), "Hetty says goodbye", 10.0)
		await read_on()
	check(not Folk.is_aboard(sim, "baker") and Folk.is_home(sim, "baker"), "Hetty has got off at home")
	await wait(12.0)
	check(main.islanders._off.is_empty(), "Hetty has gone down the ladder")
	await land_at("washing_cove")
	check(main.shore.extras.has("windows"), "a window is lit in Washing Cove")
	check(main.shore.people.has("baker"), "Hetty is at home: %s %s" % [Folk.of(sim).about, main.shore.people.keys()])
	await picture("home")
	await home_again()


func favour() -> void:
	Favours.ask(sim, "f_line", main.clock.now())
	check(Favours.is_open(sim, "f_line"), "Nell's favour is open")
	await land_at("washing_cove")
	await meet("nell", Vector2i(9, 10))
	await read_on()
	await home_again()


## Somebody who lives in Washing Cove drops in. Nobody walks through them, and they move along if something is put there.
func tea() -> void:
	sim.state.crab.place = "long_sand"
	if not sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "table"):
		sim.state.bag.stored_items.append({"id": "table", "from_place": "long_sand", "skin": null})
		for x in 9:
			if sim.stored_count("table") > 0 and sim.can_place("table", Vector2i(x, 4), 0):
				sim.place_stored("table", Vector2i(x, 4), 0, main.clock.now())
	Folk.of(sim).caller = {"who": "baker", "visit": int(Folk.of(sim).visit)}
	main.islanders.refresh()
	var them: PersonModel = main.islanders._caller
	check(them != null, "Hetty is at the table")
	if them == null:
		return
	var at_table := func() -> int: return main.nipper._small_news.filter(func(l: String) -> bool: return "Hetty" in l).size()
	main.nipper._small_news.clear()
	main.islanders.begin()
	check(at_table.call() == 1, "Nipper has it to tell who is here, for when he is touched: %s" % [main.nipper._small_news])
	main.nipper._small_news.clear()
	main.islanders.begin()
	check(at_table.call() == 0, "and not again each time the game is picked up")
	await wait(1.0)
	await picture("tea")
	var tile: Vector2i = main.islanders._caller_at
	check(not main.open_at_home(tile), "nobody walks through her")
	check(not Folk.guests_at(sim, "washing_cove").has("baker"), "and she is not at home as well")
	var on := func() -> Vector2: return on_screen(main.islanders._caller.global_position + Vector3(0, 0.6, 0))
	await bring(on)
	await tap_at(on.call())
	await until(func() -> bool: return main.hud.is_open(), "she talks", 10.0)
	await read_on()
	sim.state.bag.stored_items.append({"id": "flat_stone", "from_place": "long_sand", "skin": null})
	if sim.can_place("pot", tile, 0):
		sim.state.bag.stored_items.append({"id": "pot", "from_place": "long_sand", "skin": null})
		sim.place_stored("pot", tile, 0, main.clock.now())
		main.islanders.refresh()
		check(main.islanders._caller_at != tile, "she moves along for a pot")
	Folk.of(sim).caller.visit = -5
	main.islanders.refresh()
	check(main.islanders._caller == null, "and goes home in the end")


## Something sad waits until the player says so, and until then they talk as usual.
func asked_first() -> void:
	sim.talk("tam")
	sim.talk("tam")
	Folk.moments().m_tam_well.tender = ["Can I tell you something?"]
	put("tam", "grass_shoulder")
	await land_at("grass_shoulder")
	check(Folk.next(sim, "tam").get("tender", []).size() == 1, "Tam has something to ask first: %s" % Folk.next(sim, "tam"))
	await meet("tam", beside("tam"))
	await picture("asks_first")
	await read_on("Another day")
	await until(func() -> bool: return not main.hud.is_open() and not main.close.is_on(), "that was all", 10.0)
	check(not Favours.is_told(sim, "m_tam_well"), "it hasn't been told")
	check(Folk.next(sim, "tam").kind == "line", "and Tam talks as usual: %s" % Folk.next(sim, "tam").kind)
	Folk.of(sim).today.clear()
	await meet("tam", beside("tam"))
	await read_on("Go on")
	await read_on()
	check(Favours.is_told(sim, "m_tam_well"), "on another day it is told")
	Folk.moments().m_tam_well.erase("tender")
	await home_again()
