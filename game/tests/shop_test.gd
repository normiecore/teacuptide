extends SceneTree
## The rules of Doris's shop (core/shop.gd): what stands there, what she wants for it, and when more comes. Draws nothing.
## In the real game: tests/shop_play_test.gd.

const START := 1_798_000_000.0
var failures := 0
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	for test: String in ["opens", "fair", "swaps", "patterns", "stone", "more", "walls", "saved"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func home(told := ["met", "wants", "digs"]) -> Sim:
	var sim := Sim.new(content, 5)
	sim.start_new(START)
	sim.state.neighbours.doris = Named.NEW.duplicate(true)
	for id: String in told:
		sim.state.neighbours.doris.told[id] = START
	return sim


func along(sim: Sim, stuff: Dictionary) -> void:
	sim.state.bag.materials = stuff.duplicate()
	sim.state.pack = stuff.duplicate()
	sim.had = stuff.duplicate()


func visit(sim: Sim) -> Array:
	Shop.went_ashore(sim)
	return Shop.come_in(sim, START)


func test_opens() -> void:
	var sim := home(["met", "wants"])
	check(not Shop.is_open(sim) and visit(sim).is_empty() and Shop.standing(sim) == ["", "", ""], "nothing before she has shown them round")
	sim = home()
	visit(sim)
	check(Shop.standing(sim) == Shop.FIRST.slice(0, 3), "three pieces stand there: %s" % [Shop.standing(sim)])
	for id: String in Shop.FIRST + Shop.KEPT:
		check(content.objects.has(id) and Shop.PRICE.has(id) and not Patterns.knows(sim, id), "%s is hers alone, and has a price" % id)


## Never the last of anything, never wood, and what they have most of first.
func test_fair() -> void:
	var sim := home()
	visit(sim)
	along(sim, {"driftwood": 40, "stone": 40, "shells": 35, "reeds": 27, "wax": 15, "glass": 10, "fibre": 24, "clay": 6, "planks": 30})
	check(Shop.takes(sim, "hoop_chair") == ["shells", "reeds", "wax", "glass"], "the four they have most of: %s" % [Shop.takes(sim, "hoop_chair")])
	along(sim, {"shells": 9, "fibre": 25, "reeds": 10})
	check(Shop.takes(sim, "hoop_chair") == ["reeds"], "and nothing they would be short of: %s" % [Shop.takes(sim, "hoop_chair")])
	along(sim, {"fibre": 26})
	check(Shop.takes(sim, "hoop_chair") == ["fibre"], "grass down to twenty")
	along(sim, {})
	sim.state.bag.materials = {"shells": 30}
	sim.ashore = true
	sim.had = {"shells": 30}
	check(Shop.takes(sim, "hoop_chair").is_empty() and Shop.at_home(sim, "hoop_chair") == ["shells"], "what is at home isn't along")


func test_swaps() -> void:
	var sim := home()
	visit(sim)
	along(sim, {"shells": 60})
	check(not Shop.swap(sim, "letter_desk", "shells") and not Shop.swap(sim, "hoop_chair", "driftwood"), "only what stands there, for what she takes")
	check(Shop.swap(sim, "hoop_chair", "shells") and int(sim.state.bag.materials.shells) == 54, "six shells for the chair")
	check(sim.stored_count("hoop_chair") == 1 and Shop.standing(sim)[0] == "", "it is in the satchel, and its place is empty")
	check(Shop.swap(sim, "frilled_lamp", "shells") and Shop.left(sim) == 0 and not Shop.swap(sim, "painted_drawers", "shells"), "two swaps, and then she waits")
	check(Shop.come_in(sim, START).is_empty() and Shop.left(sim) == 0 and Shop.standing(sim)[0] == "", "going out and in brings nothing")
	visit(sim)
	check(Shop.left(sim) == 2 and Shop.standing(sim)[1] == "painted_drawers" and "oval_mirror" in Shop.standing(sim), "the next time ashore does, and what nobody took still stands there: %s" % [Shop.standing(sim)])


func test_patterns() -> void:
	var sim := home()
	visit(sim)
	along(sim, {"shells": 60})
	Shop.swap(sim, "hoop_chair", "shells")
	check(not Patterns.knows(sim, "hoop_chair"), "no pattern yet")
	check(visit(sim) == ["hoop_chair"] and Patterns.knows(sim, "hoop_chair") and visit(sim).is_empty(), "she has drawn it by the next time, once")
	along(sim, {"driftwood": 9, "fibre": 9})
	check(sim.make("hoop_chair"), "and it can be made")
	sim.state.shop.had.oval_mirror = 1
	check("oval_mirror" not in visit(sim), "nobody learns a mirror who hasn't been where the glass lies")
	sim.state.places.get_or_add("washing_cove", {}).visits = 1
	check("oval_mirror" in visit(sim), "and then they do")


func test_stone() -> void:
	var sim := home()
	visit(sim)
	along(sim, {"reeds": 30})
	check(Shop.swap(sim, Shop.STONE, "reeds") and int(sim.state.bag.materials.stone) == Shop.STONES and Shop.left(sim) == 1, "reeds for stone")
	check(visit(sim).is_empty(), "which has no pattern")


func test_more() -> void:
	var sim := home(["met", "wants", "digs", "ninth", "hers"])
	var seen := {}
	for i in 8:
		visit(sim)
		check(Shop.left(sim) == 4, "four swaps")
		for id: String in Shop.standing(sim):
			along(sim, {"shells": 90})
			check(id != "" and Shop.swap(sim, id, "shells"), "each can be had: " + id)
			seen[id] = int(seen.get(id, 0)) + 1
		check(Shop.standing(sim) == ["", "", ""], "until there is none")
	check(seen.size() == 7 and seen.values().min() >= 3, "all seven come, and come round again: %s" % [seen])


func test_walls() -> void:
	var sim := home(["met", "wants", "digs", "ninth", "hers"])
	for i in 40:
		visit(sim)
		for m: String in ["shells", "reeds"]:
			along(sim, {m: 90})
			Shop.swap(sim, Shop.STONE, m)
		if i == 0:
			check(Shop.of(sim).walls == [["shells", 4], ["reeds", 4]], "what she was given is in the walls: %s" % [Shop.of(sim).walls])
	check(Shop.of(sim).walls.reduce(func(sum: int, run: Array) -> int: return sum + int(run[1]), 0) == Shop.MOST, "and there is an end to it")


func test_saved() -> void:
	var sim := home()
	visit(sim)
	along(sim, {"shells": 60})
	Shop.swap(sim, "painted_drawers", "shells")
	var again := Sim.new(content, 5)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), START + 60.0)
	check(Shop.standing(again) == Shop.standing(sim) and Shop.left(again) == 1 and Shop.of(again).walls.size() == 1, "all of it is there after closing the game")
	var old := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	again.resume(old, float(old.last_seen_utc) + 10.0)
	check(Shop.standing(again) == ["", "", ""] and not Shop.is_open(again), "an old home has an empty shop")
	sim.state.shop.stand[2] = "from_a_newer_build"
	sim.state.shop.had.also_newer = 1
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), START + 60.0)
	check(again.state.shop.stand[2] == "from_a_newer_build" and Shop.standing(again)[2] == "", "what a newer build put there stays, unseen")
