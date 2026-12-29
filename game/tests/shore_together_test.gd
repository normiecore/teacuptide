extends "res://tests/together_test.gd"
## Ann's friends go down to the beach with her: they see each other there, go up and down one after another or hand in hand,
## see who stands about, and are never left behind when the giant crab walks on.
##   godot --headless --path game -s res://tests/shore_together_test.gd


func _initialize() -> void:
	await set_up(["ann", "ben", "cat"])
	await play([start, one_goes_down, after_her, walk_there, who_is_there, up_again, all_three, first_down, host_away, crab_leaves])
	finish("Shore together test")


func start() -> void:
	await gather(["ben", "cat"])
	check(phones.ann.main.ashore.can_go(), "Ann can go ashore")


func is_ashore(who: String) -> bool:
	return phones[who].main.shore != null and phones[who].main.mode in [phones[who].main.Mode.SHORE, phones[who].main.Mode.VISITING]


func sees(who: String, whom: String) -> bool:
	var g: Company.Guest = company(who).people[whom]
	return not g.down and g.person.is_visible_in_tree()


func side_by_side(who: String, whom: String) -> bool:
	return sees(who, whom) and company(who).people[whom].person.position.distance_to(phones[whom].main.person.position) < 0.3


func one_goes_down() -> void:
	phones.ann.main.ashore.go_down()
	await until(func() -> bool: return is_ashore("ann"), "Ann goes down", 40.0)
	await until(func() -> bool: return company("ben").people.ann.place == Together.BEACH and not sees("ben", "ann"), "Ben hears it, and doesn't see her in the garden")
	check(sees("ben", "cat"), "Cat is still with him")
	check(not sees("ann", "ben"), "and Ann sees nobody down there")
	check(phones.ben.main.hud.toast_text().contains("beach"), "Ben reads where she is: " + phones.ben.main.hud.toast_text())
	await picture("ben", "go_down_too")


func after_her() -> void:
	await until(func() -> bool: return phones.ben.main.together.answers._pill.get("words", "") == "Go down too", "Ben can follow with one touch", 6.0)
	phones.ben.main.together.answers._pill.do.call()
	await until(func() -> bool: return is_ashore("ben"), "Ben comes down", 40.0)
	await until(func() -> bool: return side_by_side("ann", "ben") and side_by_side("ben", "ann"), "they see each other on the beach")
	check(phones.ben.main.shore.place == phones.ann.main.shore.place, "it is the beach Ann's crab is at")
	check(not phones.ben.sim.ashore and phones.ben.sim.walked_in == "", "and nothing of it counts as a visit to his own")
	check(phones.ben.main.together.others().has("cat") and not sees("ben", "cat"), "Cat isn't seen from there")
	check(phones.ann.main.together.ashore_with_me() == [phones.ann.main.together.called("ben")], "Ann knows who is down there")
	await wait(1.5)
	await picture("ann", "beach")
	await picture("ben", "beach")


func walk_there() -> void:
	var main: Node = phones.ben.main
	var to: Vector2i = main.walker.tile
	for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(0, -2)]:
		if main.shore.can_walk(to + d):
			to += d
			break
	main.walker.go([to] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == to and side_by_side("ann", "ben"), "Ben walks and Ann sees it")
	await press_words("ben")
	await press("ben", "Wave")
	await until(func() -> bool: return company("ann").people.ben.person.gesture == "wave", "he waves to her down there")


func who_is_there() -> void:
	var folk: ShoreFolk = phones.ann.main.together.shore_folk
	var scene := folk.scene()
	var there: Array = scene.who.map(func(r: Array) -> String: return r[0])
	await until(func() -> bool:
		var mine: ShoreFolk = phones.ben.main.together.shore_folk
		return there.all(func(id: String) -> bool: return mine._people.has(id) or mine._spots.values().any(func(s: NeighbourSpots) -> bool: return s.has(id))), "Ben sees whoever Ann sees: %s" % [there])
	folk = phones.ben.main.together.shore_folk
	for bad: Variant in [{}, {"at": 3, "who": "x", "out": {}}, {"at": "long_sand", "who": [[1], ["norris", "long_sand", INF, 0, 0, 0, "", ""], ["nobody", "long_sand", 1, 0, 0, 0, "", ""], null], "out": [null, ["a"]]}]:
		folk.hear(bad)
		check(folk._who.is_empty(), "nonsense puts nobody there: %s" % [bad])
	folk.hear(JSON.parse_string(JSON.stringify(scene)))


func up_again() -> void:
	phones.ben.main.together.away.go_up()
	await until(func() -> bool: return not is_ashore("ben") and phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben goes back up", 40.0)
	await until(func() -> bool: return sees("ben", "cat") and sees("cat", "ben") and not sees("ann", "ben"), "and is with Cat again")


## Ben goes down, and Cat after him.
func all_three() -> void:
	phones.ben.main.together.away.go_down()
	await until(func() -> bool: return is_ashore("ben"), "Ben goes down", 40.0)
	phones.cat.main.together.away.go_down()
	await until(func() -> bool: return is_ashore("cat"), "Cat goes down", 40.0)
	await until(func() -> bool: return ["ann", "ben", "cat"].all(func(a: String) -> bool: return ["ann", "ben", "cat"].all(func(b: String) -> bool: return a == b or side_by_side(a, b))), "three on the beach, and each sees the other two")
	await until(func() -> bool:
		var tiles := ["ann", "ben", "cat"].map(func(w: String) -> Vector2i: return phones[w].main.walker.tile)
		return tiles[0] != tiles[1] and tiles[1] != tiles[2] and tiles[0] != tiles[2], "nobody stands in anybody", 6.0)
	await wait(1.0)
	await picture("cat", "three")


## Ann goes home, and the other two stay.
func first_down() -> void:
	phones.ann.main.ashore.go_up()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.HOME, "Ann goes home", 40.0)
	await until(func() -> bool: return not sees("ben", "ann") and side_by_side("ben", "cat"), "Ben and Cat are still down there")
	check(phones.ann.sim.others_ashore, "Ann's crab knows that somebody is down there")
	var crab: Dictionary = phones.ann.sim.state.crab
	crab.leaves_utc = phones.ann.main.clock.now() - 1.0
	await wait(3.0)
	check(not phones.ann.sim.is_walking(), "and doesn't leave by itself")


## Ann's phone goes silent. They stay where they are.
func host_away() -> void:
	wire.cut["ann"] = true
	await wait(8.0)
	check(is_ashore("ben") and is_ashore("cat"), "with Ann's line gone they are still on the beach")
	wire.cut.erase("ann")
	await until(func() -> bool: return not phones.ben.main.together.party.is_quiet("ann") and not phones.ben.main.together.others().is_empty(), "and she is back", 60.0)
	await wait(1.0)


## She asks the crab to go: it goes, and takes them along.
func crab_leaves() -> void:
	var sim: Sim = phones.ann.sim
	phones.ann.main.travel._ask("dunes", "dunes", Callable())
	check(phones.ann.main.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return "back up from the beach" in l.text), "asked whether to set off, Ann reads who comes along")
	phones.ann.main.hud.close()
	sim.state.crab.nudged_this_stop = true
	sim.state.crab.leaves_utc = phones.ann.main.clock.now() - 1.0
	await until(func() -> bool: return sim.is_walking(), "the crab sets out", 60.0)
	for who: String in ["ben", "cat"]:
		await until(func() -> bool: return phones[who].main.shore == null and phones[who].main.mode == phones[who].main.Mode.VISITING, who + " is up in the garden again", 60.0)
	check(phones.ben.main.hud.toast_text().contains("setting off"), "and reads why: " + phones.ben.main.hud.toast_text())
	await until(func() -> bool: return side_by_side("ann", "ben") and side_by_side("ben", "cat"), "all three are together there")
