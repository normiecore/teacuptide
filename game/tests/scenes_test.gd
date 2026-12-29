extends "res://tests/stories_test.gd"
## Small scenes between people and animals (core/scenes.gd, play/scenes.gd): what sets them off, that the player stays free,
## and that everybody is back in their place afterwards. And people on the ladder (play/climbing.gd).
## godot --headless --path game -s res://tests/scenes_test.gd


func parts() -> Array:
	return ["written", "set_off", "at_the_river", "given_up", "word_of_somebody", "asks", "goes_by_themselves"]


## Only as they were before any of it.
func afresh() -> void:
	sim.state.steps_seen = sim.state.steps_seen.filter(func(id: String) -> bool: return not id.begins_with("scene:") and not id.begins_with("due:"))


func written() -> void:
	var ids := {}
	for s: Dictionary in Scenes.all():
		check(not ids.has(s.id), "%s is there once" % s.id)
		ids[s.id] = true
		check(s.place == "home" or main.content.places.has(s.place) or not Places.of(s.place).is_empty(), "%s is somewhere" % s.id)
		check(Deeds.met(sim, s.get("after", [])) in [true, false], "%s can be waited for" % s.id)
		var extras: Array = Scenes.data.extras.get(s.place, []).map(func(e: Dictionary) -> String: return e.id)
		for step: Dictionary in s.steps:
			check(not step.has("who") or step.who in s.with, "%s names everybody it needs" % s.id)
			check(step.get("says", "").length() <= 110, "%s fits its bubble" % step.get("says", ""))
		for who: String in s.with:
			check(Folk.people().has(who) or Named.all().has(who) or who in extras, "%s is somebody" % who)


## A finished building or an area that opens is remembered until the player is there.
func set_off() -> void:
	afresh()
	var was: Array = Scenes.data.scenes
	Scenes.data.scenes = [{"id": "x", "place": "home", "on": "built", "what": "oven", "with": [], "steps": []}]
	var anybody := func(_who: String) -> bool: return true
	check(Scenes.next(sim, "home", anybody).is_empty(), "nothing has set it off")
	sim.happened.emit("built", "well")
	check(Scenes.next(sim, "home", anybody).is_empty(), "nor does another building")
	sim.happened.emit("built", "oven")
	check(Scenes.next(sim, "river_mouth", anybody).is_empty(), "it waits for the player to be there")
	check(Scenes.next(sim, "home", anybody).get("id") == "x", "the finished building sets it off")
	Scenes.saw(sim, "x")
	check(Scenes.next(sim, "home", anybody).is_empty(), "once")
	Scenes.data.scenes = was
	afresh()


func at_the_river() -> void:
	sim.state.folk.about = {"river_mouth": []}
	await land_at("river_mouth")
	await until(func() -> bool: return main.scenes.now.get("id") == "rm_queue", "somebody pushes in", 20.0)
	check(main.mode == main.Mode.SHORE and not main.hud.is_open(), "nothing holds the player")
	var tile := main.walker.tile as Vector2i
	main.walker.go([Vector2i(2, 12)] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile != tile, "the player walks on meanwhile", 10.0)
	await until(func() -> bool: return main.hud.toast_text().begins_with("Oh. No"), "Bartle minds", 20.0)
	await until(func() -> bool: return sim.seen("scene:rm_queue"), "it has been seen", 60.0)
	await wait(4.0)
	for e: Dictionary in Scenes.extras(sim, "river_mouth"):
		var at: Vector3 = main.scenes.node_of(e.id).position
		check(Vector2(at.x + 7.5, at.z + 7.5).distance_to(Vector2(e.at[0], e.at[1])) < 0.1, "%s is back in its place" % e.id)
	check(main.shore.led.is_empty(), "nobody is led about any more")
	await home_again()


## Walking away from one leaves it for another time.
func given_up() -> void:
	afresh()
	await land_at("river_mouth")
	await until(func() -> bool: return not main.scenes.now.is_empty(), "it begins again", 20.0)
	await home_again()
	check(main.scenes.now.is_empty() and not sim.seen("scene:rm_queue"), "going home leaves it unseen")
	await land_at("river_mouth")
	await until(func() -> bool: return sim.seen("scene:rm_queue"), "and it plays from its beginning", 60.0)
	await home_again()


## Somebody busy at home hears of Bartle under Nipper's three dots, once.
func word_of_somebody() -> void:
	sim.talk("bartle")
	sim.state.choices.c_lamp = "boat"
	check(Scenes.news(sim).get("id") == "n_cheese", "there is word of him")
	main.scenes._at_home = ScenePlay.HOMELY
	await until(func() -> bool: return main.nipper.has_news(), "Nipper has heard something", 20.0)
	check(Scenes.news(sim).is_empty(), "once")


## The quest begins with the touch that comes after, and not with the scene.
func asks() -> void:
	sim.talk("bartle")
	sim.state.choices.c_lamp = "boat"
	Folk.of(sim).today.clear()
	check(not _asked(), "he hasn't asked for anything")
	await land_at("river_mouth")
	await until(func() -> bool: return sim.seen("scene:rm_sandwich"), "he gives his sandwiches away", 90.0)
	check(not _asked(), "and still hasn't asked")
	check(Deeds.met(sim, Favours.all().f_sandwich.after), "now he can")
	await home_again()


func _asked() -> bool:
	return Favours.is_open(sim, "f_sandwich")


## Whoever had a whole visit up here goes down the ladder at the start of the next, where the player can see it.
func goes_by_themselves() -> void:
	var ride: String = Folk.rides().keys().filter(func(id: String) -> bool: return Folk.rides()[id].get("to", "") == "" and not Folk.rides()[id].get("waits", false))[0]
	var who: String = Folk.rides()[ride].who
	sim.state.crab.place = "long_sand"
	Folk.board(sim, ride)
	Folk.seats(sim)[-1].walks = -1
	main.islanders.refresh()
	check(main.islanders.seated.has(who), "%s sits up here" % who)
	sim.state.visit.number = int(sim.state.visit.number) + 1
	Folk.new_visit(sim, sim.state.last_seen_utc)
	sim.state.visit.number = int(sim.state.visit.number) + 1
	Folk.new_visit(sim, sim.state.last_seen_utc)
	check(not Folk.is_aboard(sim, who), "%s has got off" % who)
	main.islanders.begin()
	check(main.islanders.seated.has(who), "but is still to be seen")
	await until(func() -> bool: return main.islanders._climbs.has(who), "%s climbs down" % who, 30.0)
	await until(func() -> bool: return not main.islanders._climbs.has(who) and not main.islanders._leaving.has(who), "and is down", 30.0)
