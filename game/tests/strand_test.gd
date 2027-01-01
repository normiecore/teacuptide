extends "res://tests/faults.gd"
## The neighbours along the water: the old gull, his row of things and the pegs, the turtle's nights, and Keith.
## scripts/test.py strand


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func go_out(place: String, light: String, before := Callable()) -> void:
	await open_home(Homes.full(main.content))
	main.light_override = light
	main.nipper._queue.clear()
	sim.state.crab.place = place
	sim.state.crab.next_place = sim.content.neighbours(place)[0]
	if before.is_valid():
		before.call()
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.whereabouts.begin()
	await wait(0.5)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore on %s" % place, 40.0)
	await wait(2.0)
	main.nipper._queue.clear()
	main.hud.hush()


func one(place: String, id: String) -> NeighbourSpots.One:
	return main.whereabouts.spots[place].ones.get(id)


func meet(id: String) -> void:
	for chapter: String in ["met", "rude"] if id == "sid" else ["met"]:  # After that he waits for something, and has no news.
		Named._kept(sim, id).told[chapter] = main.clock.now() - 9.0 * 86400.0


func with_line() -> void:
	if Hoard.line(sim).is_empty():
		sim.state.bag.stored_items.append({"id": "washing_line", "from_place": "", "skin": null})
		for x in 6:
			for y in 6:
				if Hoard.line(sim).is_empty() and sim.can_place("washing_line", Vector2i(x, y), 0):
					sim.place_stored("washing_line", Vector2i(x, y), 0, main.clock.now())
	main.home.refresh()


func case_the_row_holds_what_it_should() -> void:
	check(Hoard.row(sim).size() == Hoard.FIRST.size(), "the row begins with what he had: %s" % [Hoard.row(sim)])
	check(not Hoard.take(sim), "nobody takes a peg before he is known")
	meet("sid")
	with_line()
	check(not Hoard.line(sim).is_empty(), "there is a line to take one from")
	var lost := 0
	var had: int = sim.state.home.items.size()
	for i in 40:
		sim.state.visit.number = int(sim.state.visit.number) + 1
		lost += int(Hoard.take(sim))
		check(not Hoard.take(sim), "never two on one visit")
	check(lost == Hoard.MOST and Hoard.row(sim).size() == Hoard.FIRST.size() + Hoard.MOST, "%d pegs, and then he has enough" % lost)
	check(sim.state.home.items.size() == had, "nothing at home is gone")
	Named._kept(sim, "sid").told["stops"] = 5.0
	check(Hoard.row(sim).size() == ceili((Hoard.FIRST.size() + Hoard.MOST) * 0.5) and not Hoard.is_due(sim), "half of it goes back, and he takes no more")
	Named._kept(sim, "sid").told["back"] = 6.0
	check(Hoard.row(sim).is_empty(), "then all of it")
	for wrong: Variant in [null, 4, {"pegs": "many"}, {"pegs": -3, "visit": []}, {"pegs": 900}]:
		sim.state.hoard = wrong
		check(Hoard.row(sim).size() >= 0 and int(Hoard.of(sim).pegs) in range(Hoard.MOST + 1), "a row with %s in it is mended" % [wrong])


func case_he_leaves_with_a_peg() -> void:
	await open_home(Homes.full(main.content))
	main.light_override = "day"
	sim.state.crab.place = "long_sand"
	meet("sid")
	with_line()
	sim.state.visit.number = 40
	main.whereabouts.begin()
	await wait(2.0)
	check(one("home", "sid") != null, "he is on the line")
	if one("home", "sid") == null:
		return
	check(not main.home.animals.has("gull") or not main.home.animals.gull.visible, "and nowhere else at the same time")
	await until(func() -> bool: return int(Hoard.of(sim).pegs) == 1, "he takes one", 70.0)
	await until(func() -> bool: return one("home", "sid") == null, "and is gone", 40.0)


## He comes for a peg only when he has nothing to tell. Until then he is on his post, where he can be heard out.
func case_his_news_can_be_heard_at_home() -> void:
	await open_home(Homes.full(main.content))
	main.light_override = "day"
	sim.state.crab.place = "grass_shoulder"
	sim.state.crab.next_place = sim.content.neighbours("grass_shoulder")[0]
	Named._kept(sim, "sid").told.met = main.clock.now() - 9.0 * 86400.0
	with_line()
	sim.state.creatures.gull = {"step": "settled", "since_utc": main.clock.now()}
	sim.state.visit.number = 40
	main.home.show_animals()
	main.whereabouts.begin()
	await wait(2.0)
	check(not Hoard.line(sim).is_empty() and Named.manner(sim, "sid", main.clock.now()) == "news", "a peg is due, and he has news")
	check(main.home._has("perch"), "his post is there")
	check(main.home.animals.gull.visible, "and he is on it")
	check(main.neighbours.node_of("sid") != null, "to be talked to")


func case_there_is_only_one_of_him() -> void:
	await go_out("washing_cove", "day")
	check(one("washing_cove", "sid") != null and not main.shore.animals.gull.visible, "no second gull sits inside him")


## Somebody he doesn't think much of yet sees him go up when they come near his things.
func case_he_keeps_his_distance() -> void:
	await go_out("river_mouth", "day", meet.bind("sid"))
	check(Ties.view(sim, "sid").get("keeps", 0) == 5, "he is against them")
	var down := func() -> bool: return one("river_mouth", "sid").node.position.distance_to(Strand.POST) > 0.5 and not one("river_mouth", "sid").is_busy()
	main.walker.enter(Vector2i(12, 8), main.shore.at, main.shore.can_walk)
	await until(down, "he goes down to his things while nobody is near", 90.0)
	main.walker.enter(Vector2i(4, 12), main.shore.at, main.shore.can_walk)
	await wait(4.0)
	check(one("river_mouth", "sid").node.position.distance_to(Strand.POST) < 0.05, "and up when somebody comes: %s" % one("river_mouth", "sid").node.position)
	await wait(60.0)
	check(one("river_mouth", "sid").node.position.distance_to(Strand.POST) < 0.05, "and stays up there")


func case_he_goes_down_to_his_row_and_up_again() -> void:
	await go_out("river_mouth", "day", meet.bind("sid"))
	main.walker.enter(Vector2i(12, 8), main.shore.at, main.shore.can_walk)  # He doesn't come down beside them.
	var been := {}
	for i in 60:
		await wait(1.5)
		if one("river_mouth", "sid"):
			been[one("river_mouth", "sid").node.position.distance_to(Strand.POST) < 0.05] = true
	check(been.size() == 2, "he is on his post and beside his things")


func case_his_things_can_be_looked_at() -> void:
	await go_out("river_mouth", "day", func() -> void:
		meet("sid")
		Hoard.of(sim).pegs = 0)
	var words := Strand.words(sim, "row")
	check(words.size() == Hoard.FIRST.size() + 1, "something about all of it and about each, and nothing about pegs he hasn't got: %d" % words.size())
	Hoard.of(sim).pegs = 2
	check(Strand.words(sim, "row").size() == words.size() + 1, "pegs are spoken of once, when there are any")
	Hoard.of(sim).pegs = 0
	main.stories.go_to("row")
	await until(func() -> bool: return main.close.is_on(), "the player walks over and looks", 20.0)
	main.hud.close()


func case_keith_keeps_himself_to_himself() -> void:
	await go_out("river_mouth", "day")
	var keith := one("river_mouth", "keith")
	check(keith != null and keith.manner == "not_yet", "he is there, and won't talk")
	main.walker.enter(Vector2i(14, 9), main.shore.at, main.shore.can_walk)
	await wait(4.0)
	var to: Vector3 = main.person.position - keith.node.position
	check(absf(wrapf(keith.node.rotation.y - atan2(to.x, to.z), -PI, PI)) > 1.4 or keith.is_busy(), "he turns his back")
	var tiles := {}
	for i in 40:
		await wait(1.5)
		tiles[keith.tile] = true
	check(tiles.size() >= 2, "and moves along")


func case_the_turtle_has_her_nights() -> void:
	var hers := 0
	for night in 300:
		hers += int(TurtleNights.is_hers(sim, night))
	check(hers > 70 and hers < 130, "about one night in three: %d of 300" % hers)
	var evening := 20450.0 * 86400.0 - GameClock.zone() + 22.0 * 3600.0
	check(TurtleNights.night_of(evening) == TurtleNights.night_of(evening + 5.0 * 3600.0), "midnight doesn't change which night it is")
	check(TurtleNights.night_of(evening) != TurtleNights.night_of(evening + 16.0 * 3600.0), "the next afternoon does")


func case_she_is_there_from_dusk() -> void:
	await go_out("long_sand", "dusk", func() -> void:
		main.clock.skipped += fposmod(18.0 - main.clock.local_hour(), 24.0) * 3600.0
		sim.by_dusk = true
		sim.state.last_seen_utc = main.clock.now()
		for id: String in ["agnes", "sid", "doris"]:
			for chapter: Dictionary in Named.chapters(id):
				if chapter.id == StrandNight.CHAPTER:
					break
				Named._kept(sim, id).told[chapter.id] = main.clock.now() - 9.0 * 86400.0)
	check(StrandNight.is_on(sim) and one("long_sand", "agnes") != null and one("long_sand", "doris") != null, "nobody has to wait until it is quite dark")


## The clock passes 5 PM with the player on the sand. Then a telling that is broken off begins again from the beginning.
func case_evening_comes_while_somebody_is_there() -> void:
	await go_out("long_sand", "", func() -> void:
		main.clock.skipped += fposmod(16.96 - main.clock.local_hour(), 24.0) * 3600.0
		sim.state.last_seen_utc = main.clock.now()
		for id: String in ["agnes", "sid", "doris"]:
			for chapter: Dictionary in Named.chapters(id):
				if chapter.id == StrandNight.CHAPTER:
					break
				Named._kept(sim, id).told[chapter.id] = main.clock.now() - 9.0 * 86400.0)
	check(not StrandNight.is_on(sim) and not main.shore.extras.has("night"), "it is still day")
	for i in 3:  # Never so much at once that it counts as having been away.
		main.clock.skipped += 60.0
		await wait(1.5)
	await until(func() -> bool: return StrandNight.is_on(sim) and one("long_sand", "doris") != null, "evening comes, and everybody", 30.0)
	await wait(2.0)
	check(main.shore.extras.has("night"), "with their lamps")
	if not main.shore.extras.has("night"):
		return
	var night: StrandNight = main.shore.extras.night
	main.neighbours._tell("agnes", main.neighbours.node_of("agnes"), Named.ready(sim, "agnes", main.clock.now()))
	for i in 40:
		if night.stage >= 2:
			break
		await wait(0.8)
		await tap_at(Vector2(195, 780))
	check(night.stage >= 2 and main.shore.extras.night == night, "she tells it, and nothing begins again meanwhile: %d" % night.stage)
	await wait(6.0)
	main.hud.close()
	main.close.finish()
	await wait(3.0)
	check(not Named.is_told(sim, "agnes", StrandNight.CHAPTER) and StrandNight.is_on(sim), "it was broken off")
	check(main.shore.extras.night != night and main.shore.extras.night.stage == -1, "so it is all still to come")
	check(one("long_sand", "sid").node.position.z < 5.0 and not one("long_sand", "sid").minds.has("out"), "and he has yet to go out in front")


func case_she_comes_up_the_beach() -> void:
	await go_out("long_sand", "night", func() -> void:
		meet("agnes")
		while not TurtleNights.is_hers(sim, TurtleNights.night_of(main.clock.now())):
			sim.state.save_id = str(sim.state.save_id) + "x")
	check(one("long_sand", "agnes") != null, "she is there on her night")
	if one("long_sand", "agnes") == null:
		return
	await until(func() -> bool: return not one("long_sand", "agnes").is_busy(), "she gets to the top", 60.0)
	check(one("long_sand", "agnes").tile == Strand.NEST_TILE, "and lies where she always does")


## The night on the sand: everybody who is known is there, it goes on line by line, and afterwards they are still there until it gets light.
func case_everybody_stands_along_the_sand() -> void:
	await go_out("long_sand", "night", func() -> void:
		main.clock.skipped += fposmod(22.0 - main.clock.local_hour(), 24.0) * 3600.0
		sim.by_night = true
		sim.state.last_seen_utc = main.clock.now()
		for id: String in ["agnes", "sid", "doris", "button"]:
			for chapter: Dictionary in Named.chapters(id):
				if chapter.id == StrandNight.CHAPTER:
					break
				Named._kept(sim, id).told[chapter.id] = main.clock.now() - 9.0 * 86400.0
		for chapter: String in ["met", "wants", "presents", "ice"]:
			Named._kept(sim, "norris").told[chapter] = main.clock.now() - 9.0 * 86400.0)
	check(StrandNight.is_on(sim), "it is the night")
	check(Named.manner(sim, "norris", main.clock.now()) == "news" and main.neighbours.manner("norris") == "talks" and one("long_sand", "norris").manner == "talks", "what anybody else has to tell keeps for another day")
	check(main.neighbours.manner("agnes") == "news", "and she tells hers")
	for id: String in ["agnes", "sid", "doris", "button", "keith"]:
		check(one("long_sand", id) != null, "%s is there" % id)
	check(one("long_sand", "walter") == null, "and nobody who hasn't been met")
	var night: StrandNight = main.shore.extras.get("night")
	check(night != null and night.stage == -1, "nothing has begun")
	if night == null:
		return
	var chapter := Named.ready(sim, "agnes", main.clock.now())
	main.neighbours._tell("agnes", main.neighbours.node_of("agnes"), chapter)
	await wait(1.0)
	check(night.stage == 0, "the first line begins it: %d" % night.stage)
	main.close.said.emit(chapter.says[2])
	await wait(8.0)
	check(one("long_sand", "sid").node.position.z > 6.0, "he goes out in front")
	main.hud.close()
	Named.tell(sim, "agnes", main.clock.now())
	main.whereabouts.begin()
	await wait(2.0)
	check(StrandNight.is_on(sim) and one("long_sand", "doris") != null, "afterwards they are all still there")
	check(main.shore.extras.night == night, "and it doesn't begin again")
