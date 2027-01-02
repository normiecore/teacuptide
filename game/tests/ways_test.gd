extends "res://tests/pastime_kit.gd"
## The Middle, the burrows and the way between them (core/ways.gd): both are closed to players until somebody is there to
## meet, so everything is checked here with the door open.


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func _initialize() -> void:
	Content.early = ["burrows"]
	await super()


func play() -> void:
	light("day")
	if wants("shut"):
		as_players_have_it()
	if wants("data"):
		the_places()
	if wants("doris"):
		await who_is_where()
	await stand_on("grass_shoulder")
	if wants("dig"):
		await the_digging()
		await under_the_roof()
	if wants("through"):
		await the_way_through()
	if wants("home"):
		await home_from_deep_inside()


func as_players_have_it() -> void:
	var was := Content.early
	Content.early = []
	var usual := Sim.new(Content.new())
	Content.early = was
	check(usual.content.places.has("middle") and usual.content.places.has("burrows"), "players have both")
	check(Ways.can_be(usual, "hill") and not Ways.is_open(usual, "hill"), "and the way through waits for whoever digs it")


## Everything at both can be reached from the beach they belong to, and there is a word about whatever can be touched.
func the_places() -> void:
	for place: String in ["middle", "burrows"]:
		var landing: String = sim.content.landing_of(place)
		check(main.words.arrive.has(place) and main.words.nipper.has(place) and CrabBook.FAR.has(place) and Gauge.PLACES.has(place) and main.words.home.stuff_where.has(place), "%s is announced" % place)
		var shore := Shore.new()
		root.add_child(shore)
		shore.build(main.look, landing)
		await wait(1.5)
		var part: Shore = shore.parts().filter(func(s: Shore) -> bool: return s.place == place)[0]
		if place == "burrows":
			Burrows.open_door(part, true)
		var feet := Walker.new(main.person)
		var at := main.walker.tile as Vector2i
		feet.enter(shore.spot("entry"), shore.at, shore.can_walk)
		var gone := []
		var taken := {}
		for what: String in Shore.SPOTS[place]:
			for t: Array in (Shore.SPOTS[place].pickups if what == "pickups" else [Shore.SPOTS[place][what]]):
				check(not taken.has(t), "%s: %s has a tile of its own" % [place, what])
				taken[t] = true
				var there := Vector2i(t[0], t[1]) + part._origin
				var beside := [there, there + Vector2i.LEFT, there + Vector2i.RIGHT, there + Vector2i.UP, there + Vector2i.DOWN] if what in ["patch_grass", "seat"] else [there]
				if not beside.any(func(b: Vector2i) -> bool: return shore.can_walk(b) and (b == feet.tile or not feet.find_path(feet.tile, {b: true}).is_empty())):
					gone.append([what, t])
		check(gone.is_empty(), "%s: all of it can be walked to, but for %s" % [place, gone])
		var lying: int = sim.content.places[place].get("later", []).size()
		for kind: String in sim.content.places[place].spots:
			lying += int(sim.content.places[place].spots[kind])
		check(lying <= Shore.SPOTS[place].pickups.size(), "%s: there is room for the %d things that lie there" % [place, lying])
		for s: Array in (Middle.SOLID if place == "middle" else Burrows.SOLID):
			check(s[2] == "" or main.words.steps.look_at.has(s[2]) or HelpYourself.USED.has(s[2]), "there is a word about a %s" % s[2])
			check(not taken.has([s[0], s[1]]) or place == "middle" and [s[0], s[1]] in [Shore.SPOTS.middle.seat, Shore.SPOTS.middle.patch_grass], "%s: nothing is put down inside the %s at %s" % [place, s[2], s])
		main.walker.enter(at, main.home.tile_middle, main.open_at_home)
		shore.queue_free()


## Doris is in one place at a time, on ground that can be walked to.
func who_is_where() -> void:
	const HER := preload("res://world/neighbours/doris.gd")
	var told := {"met": 1.0}
	sim.state.neighbours = {"doris": {"told": told, "days": 1, "last_day": 0, "choice": {}, "at": "", "said": {}, "did": {}}}
	var steps := [["", 0, "long_sand"], ["wants", 0, "burrows"], ["wants", 1, "burrows"], ["wants", 2, "burrows"], ["digs", 3, "burrows"], ["hers", 3, "burrows"]]
	for each: Array in steps:
		if each[0] != "":
			sim.state.neighbours.doris.told[each[0]] = 2.0
		sim.state.neighbours.doris.did.dug = range(each[1])
		for time: String in ["dawn", "day", "dusk", "night"]:
			var found := []
			for place: String in sim.content.places:
				if HER.here(sim, place, time).has("doris"):
					found.append(place)
			check(found == (["middle"] if each[0] == "hers" and time == "dusk" else [each[2]]), "after %s, %s: she is in %s" % [each[0], time, found])
	for landing: String in ["long_sand", "grass_shoulder"]:
		var shore := Shore.new()
		root.add_child(shore)
		shore.build(main.look, landing)
		await wait(1.5)
		var tiles := [HER.SANDS] if landing == "long_sand" else (HER.BESIDE + HER.ROOMS.values().map(func(r: Array) -> Vector2i: return r[0])).map(func(t: Vector2i) -> Vector2i: return t + Shore.ORIGIN.burrows)
		for t: Vector2i in tiles:
			check(shore.can_walk(t), "%s: she can stand on %s" % [landing, t])
			var in_there := t - (Vector2i.ZERO if landing == "long_sand" else Shore.ORIGIN.burrows as Vector2i)
			check([in_there.x, in_there.y] not in Shore.SPOTS["long_sand" if landing == "long_sand" else "burrows"].pickups, "%s: nothing to pick up lies under her at %s" % [landing, in_there])
		shore.queue_free()
	sim.state.neighbours = {}


func burrows() -> Shore:
	return main.shore.parts().filter(func(s: Shore) -> bool: return s.place == "burrows")[0]


func the_digging() -> void:
	main.walker.enter(Vector2i(3, 2), main.shore.at, main.shore.can_walk)
	main.walker.go([Vector2i(3, -3)] as Array[Vector2i], false)
	await until(func() -> bool: return not main.walker.is_walking() and sim.here() == "burrows", "walking in at the front door", 20.0)
	await wait(1.0)
	var part := burrows()
	check(not part.extras.turf.visible and part.extras.rooms.visible, "the roof is off inside")
	var ways: Pastime = pastime("ways")
	check(not ways._digs(), "nobody has asked yet")
	sim.state.neighbours.doris = Named.NEW.duplicate(true)
	sim.state.neighbours.doris.told.met = main.clock.now()
	sim.state.neighbours.doris.told.wants = main.clock.now()
	await picture("asked")
	for n in 3:
		check(ways._digs(), "there is something to dig, time %d" % n)
		main.walker.go([part.spot(Burrows.DIGS[n])] as Array[Vector2i], true, ways._dig)
		await until(func() -> bool: return Named.did(sim, "doris", "dug") == n + 1, "digging %d" % n, 30.0)
		await wait(0.3)
		check(part.extras.digs[n][1].visible and not part.extras.digs[n][0].visible, "and there is a hole there")
		await picture("dug_%d" % n)
	check(not ways._digs(), "three are enough")


## Whatever the weather does outside, nothing falls or blows about in the rooms.
func under_the_roof() -> void:
	var weather: Weather = main.weather
	Weather.want = "shower"
	weather.begin()
	Weather.want = ""
	weather.rain = 1.0
	main.walker.enter(burrows().spot("doris"), main.shore.at, main.shore.can_walk)
	await wait(1.0)
	check(sim.here() == "burrows", "they are in the hall")
	weather.rain = 1.0
	await wait(3.0)
	check(weather.rain > 0.0 and weather._open == 0.0, "no rain falls in the rooms")
	Weather.want = "breeze"
	weather.begin()
	check(weather._air_wanted() == "", "and no leaves blow about in there: %s" % weather._air_wanted())
	Weather.want = ""


func the_way_through() -> void:
	check(not Ways.is_open(sim, "hill"), "the way is shut before its time")
	var part := burrows()
	check(not main.shore.can_walk(part.spot("inner_door")) or part.spot("inner_door") == Vector2i.ZERO, "the inner door is shut")
	sim.state.neighbours.doris.told.hers = main.clock.now()
	await until(func() -> bool: return main.shore.can_walk(part.spot("inner_door")), "the inner door opens", 10.0)
	await wait(2.0)
	if sim.here() != "burrows":
		main.walker.enter(part.spot("doris"), main.shore.at, main.shore.can_walk)
		await wait(0.5)
	main.walker.go([part.spot("far_door")] as Array[Vector2i], true, func() -> void: main.ashore.go_through("hill"))
	await until(func() -> bool: return sim.here() == "middle" and main.mode == main.Mode.SHORE, "through the hill", 40.0)
	await wait(1.0)
	check(sim.state.crab.place == "long_sand" and main.shore.place == "long_sand", "the crab has walked round")
	check(sim.been_to("middle") and main.shore.can_walk(main.walker.tile), "and they stand in the Middle")
	check(main.ashore.shores.grass_shoulder.get_node_or_null("ground") == null or main.ashore.shores.grass_shoulder.get_node("ground").visible, "the slope they left is drawn again")
	await picture("middle")
	await through_file()
	Burrows.open_door(part, false)  # As it is when the game has just been opened, and nobody has been in there yet.
	part.landing()._find_cut_off()
	main.ashore.go_through("hill")
	await until(func() -> bool: return sim.here() == "burrows" and main.mode == main.Mode.SHORE, "and back", 30.0)
	check(main.shore.can_walk(main.walker.tile), "they come out on the floor, and not on top of the wall: %s" % main.walker.tile)
	check(sim.state.crab.place == "grass_shoulder", "with the crab")
	await wait(1.0)


func home_from_deep_inside() -> void:
	main.ideas_on = true
	await until(func() -> bool: return main.nipper.body.is_visible_in_tree() and main.nipper._all.map(main.nipper.row_of).any(func(r: Dictionary) -> bool: return r.text.begins_with("Walk back down")), "Nipper has come in too, and the note at the top can lead home")
	var deep: Vector2i = main.walker.tile
	sim.state.bag.materials.stone = int(sim.state.bag.materials.get("stone", 0)) + 60  # Far too much to carry.
	await wait(0.2)
	main.ashore.walk_home()
	await until(func() -> bool: return sim.here() != "burrows" and main.walker.is_walking() and main.shore.can_walk(main.walker.tile), "with a heavy satchel they walk the last of it, out in the open", 10.0)
	main.walker.stop()
	await wait(1.5)
	check(main.mode == main.Mode.SHORE, "and somebody who stops isn't taken up")
	sim.state.bag.materials.stone = 0
	main.walker.enter(deep, main.shore.at, main.shore.can_walk)
	await wait(0.3)
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "home from the far end of the burrows", 60.0)
	check(sim.walked_in == "" and main.shore == null, "nothing is left of having been inside")
	check(burrows_covered(), "and the roof is on again")


func burrows_covered() -> bool:
	for part: Shore in main.ashore.shores.grass_shoulder.drawn():
		if part.place == "burrows":
			return part.extras.turf.visible and not part.extras.rooms.visible
	return false
