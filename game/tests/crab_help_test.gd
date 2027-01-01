extends "res://tests/play_test.gd"
## Small crabs who water, bring things home and help at the saw, played with taps only: one offers and is told yes, one waters by itself,
## one is left alone and wanders off, one brings something, and one is picked up in the middle of it.
##   godot --headless --path game -s res://tests/crab_help_test.gd

var rules: Crabs
var help: CrabHelping:
	get: return main.crabs.helping


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 6.0
	Engine.max_fps = 0
	var path := "user://crab_help_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	file.close()
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	root.add_child(main)
	sim = main.sim
	rules = sim.crabs
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens")
	preload("res://tests/homes.gd").know_the_four(sim.state)  # Or they say who they are in the middle of it.
	await wait(3.0)
	for step: String in ["nipper", "nudged", "turned", "picked", "made", "shore"]:
		sim.mark_seen(step)
	if failures.is_empty():
		for step: String in ["says_yes", "says_nothing", "by_itself", "together", "watches", "brings", "lifted", "saws", "saws_when_told"]:
			var before := failures.size()
			help.stop()
			await call(step)
			print(("ok      " if failures.size() == before else "FAILED  ") + step)
	for f in failures:
		printerr("FAILED: " + f)
	quit(0 if failures.is_empty() else 1)


## Only these live here, all of them good friends, and `n` plants want water.
func with(kinds: Array, n: int, skill := {}) -> Array:
	rules.data.mine.clear()
	rules.data.erase("watered_utc")
	rules.data.brought_utc = main.clock.now()
	main.crabs.at_home.show_these([], Vector2i(3, 4))
	var out := []
	for kind: String in kinds:
		rules.data.waiting.long_sand = {"kind": kind, "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": ""}
		rules.meet("long_sand", main.clock.now())
		var c := rules.bring_home("long_sand", main.clock.now())
		c.shared = 9
		if skill.has(kind):
			c.skill = skill[kind].duplicate()
		out.append(c)
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id != Crabs.NOOK)
	sim.state.home.plants.clear()
	var left := n
	for y: int in [4, 5, 3, 2]:
		for x in 4:
			if left > 0:
				sim.state.bag.seeds.taro = 1
				var plant := sim.plant_seed("taro", Vector2i(x, y), main.clock.now() - 60.0)
				if not plant.is_empty():
					left -= 1
	main.hud.close()
	main.person.action = ""
	main.walker.enter(Vector2i(3, 2), main.home.tile_middle, main.open_at_home)
	main.home.refresh()
	help._asked = -INF
	help._rest = 0.0
	return out


func dry() -> int:
	return sim.state.home.plants.filter(sim.can_care).size()


func pal_of(c: Dictionary) -> SmallCrabs.Pal:
	return main.crabs.at_home.find_pal(int(c.uid))


func part() -> String:
	return help.works[0].part if not help.works.is_empty() else ""


func says_yes() -> void:
	var c: Dictionary = with(["mudpie"], 2)[0]
	await until(func() -> bool: return part() == "offers", "it offers", 30.0)
	if part() != "offers":
		return
	await until(func() -> bool: return part() == "" or CrabHelping._is_there(help.works[0].p) and help.works[0].p.pose == "offer", "it comes over", 25.0)
	var p := pal_of(c)
	check(p.prop != null and p.prop.name == "can", "with a can")
	check(dry() == 2, "and waits to be asked")
	await bring(func() -> Vector2: return on_screen(p.middle()))
	await tap_at(on_screen(p.middle()))
	check(part() == "boots", "a touch says yes, and a bold one waters the boots first: %s" % part())
	check(main.close.node == null, "and opens nothing")
	await until(func() -> bool: return CrabHelp.times(c, "water") > 0, "it waters", 40.0)
	check(dry() == 1, "one plant: %d still dry" % dry())
	check(CrabHelp.level(c, "water") == 0, "and has not learnt it all at once")


func says_nothing() -> void:
	var c: Dictionary = with(["moss"], 1)[0]
	await until(func() -> bool: return part() == "offers", "it offers", 30.0)
	await until(func() -> bool: return help.works.is_empty(), "left alone, it goes off again", 60.0)
	check(dry() == 1 and CrabHelp.times(c, "water") == 0, "and nothing has happened")
	await wait(20.0)
	check(help.works.is_empty(), "nor does it ask again at once")


func by_itself() -> void:
	var c: Dictionary = with(["pebble"], 4, {"pebble": {"water": 9}})[0]
	await until(func() -> bool: return CrabHelp.times(c, "water") > 9, "one that can does it unasked", 90.0)
	check(dry() <= 2, "three of four, or all but one it finds no way to: %d still dry" % dry())
	check(sim.seen("told:crab_offers"), "what a can means was said")
	await wait(12.0)
	check(help.works.is_empty(), "and that is all for now")


func together() -> void:
	var all := with(["moss", "straw", "biscuit"], 4, {"moss": {"water": 20}, "straw": {"water": 4}})
	help._rest = INF
	await until(func() -> bool: return help._free().size() == 3, "none of them is busy", 60.0)
	if help._free().size() == 3:
		help._starts(help._add(pal_of(all[0]), "water", "walks"))
	check(help.works.size() == 3, "two water and the third looks on: %d" % help.works.size())
	if help.works.size() < 3:
		return
	await until(func() -> bool: return help.works.is_empty(), "they finish", 120.0)
	check(dry() <= 1, "the row, or all but one that somebody stands in front of: still dry: %s" % [sim.state.home.plants.filter(sim.can_care).map(func(p: Dictionary) -> Variant: return p.tile)])
	check(CrabHelp.times(all[2], "seen") == 1, "and the new one has seen how it is done")


func watches() -> void:
	var c: Dictionary = with(["pebble"], 2)[0]
	await wait(8.0)
	check(help.works.is_empty(), "a shy one doesn't offer yet")
	await until(func() -> bool: return not help._free().is_empty(), "it is up", 60.0)
	var plant: Dictionary = sim.state.home.plants[0]
	main.chores.tend(plant, "water")
	await until(func() -> bool: return not sim.can_care(plant), "the player waters", 20.0)
	await until(func() -> bool: return CrabHelp.times(c, "seen") == 1, "and it comes to look", 14.0)


func brings() -> void:
	var c: Dictionary = with(["button"], 0, {"button": {"bring": 20}})[0]
	sim.state.bag.materials.driftwood = 1
	sim.state.bag.materials.stone = 6
	rules.data.erase("brought_utc")
	await until(func() -> bool: return part() == "holds_up", "it brings something", 30.0)
	if part() != "holds_up":
		return
	await until(func() -> bool: return part() == "" or CrabHelping._is_there(help.works[0].p) and help.works[0].p.pose == "offer", "it comes over", 25.0)
	var p := pal_of(c)
	check(p.prop != null and p.prop.name == "driftwoods", "two pieces of wood")
	check(int(sim.state.bag.materials.driftwood) == 1, "which it still holds")
	await bring(func() -> Vector2: return on_screen(p.middle()))
	await tap_at(on_screen(p.middle()))
	check(int(sim.state.bag.materials.driftwood) == 3, "a touch takes them")
	check(p.prop == null, "out of its claws")
	rules.data.erase("brought_utc")
	await until(func() -> bool: return part() == "holds_up", "another time", 30.0)
	await until(func() -> bool: return help.works.is_empty(), "left alone it puts them away itself", 60.0)
	check(int(sim.state.bag.materials.driftwood) == 5, "and nothing is lost")


func lifted() -> void:
	var c: Dictionary = with(["moss"], 3, {"moss": {"water": 9}})[0]
	await until(func() -> bool: return part() == "walks" or part() == "pours", "it is watering", 30.0)
	var p := pal_of(c)
	await bring(func() -> Vector2: return on_screen(p.middle()))
	main.crabs._lift(p)
	await wait(0.3)
	check(help.works.is_empty() and p.prop == null, "picked up, it stops and drops its can")
	main.crabs.put_back(main.hands.carrying)
	main.hands.carrying = {}
	await wait(1.0)
	check(p in main.crabs.at_home.pals and not p.held, "and is itself again")


## A load in the saw, and nothing else for them to do.
func loaded() -> Dictionary:
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != "saw_bench")
	sim.state.bag.stored_items.append({"id": "saw_bench", "from_place": "", "skin": null})
	var bench := sim.place_stored("saw_bench", main.free_tile_near(Vector2i(4, 4)), 0, main.clock.now())
	sim.state.bag.materials.driftwood = 12
	check(Refine.fill(sim, bench, 1, main.clock.now()) > 0, "there is a load in the saw")
	main.home.refresh()
	rules.data.erase("sawn_utc")
	help._rest = 0.0
	return bench


func saws() -> void:
	var c: Dictionary = with(["reed"], 0, {"reed": {"saw": 5}})[0]
	var bench := loaded()
	var until_done: float = bench.look.done_utc - main.clock.now()
	await until(func() -> bool: return part() == "saws", "one that can goes to the saw unasked", 60.0)
	check(pal_of(c).prop != null, "with a piece of wood")
	await until(func() -> bool: return CrabHelp.times(c, "saw") > 5, "and helps", 30.0)
	check(bench.look.done_utc - main.clock.now() < until_done * 0.6, "the planks are done sooner")
	check(Refine.is_working(sim, bench, main.clock.now()), "and not at once")
	await wait(15.0)
	check(help.works.is_empty(), "and that is all for now")


func saws_when_told() -> void:
	var c: Dictionary = with(["reed"], 0)[0]
	var bench := loaded()
	var was: float = bench.look.done_utc
	await until(func() -> bool: return part() == "by_the_saw" and CrabHelping._is_there(help.works[0].p) and help.works[0].t > 2.0, "a new one waits beside it", 60.0)
	if part() != "by_the_saw":
		return
	check(bench.look.done_utc == was, "and does nothing by itself")
	var p := pal_of(c)
	await bring(func() -> Vector2: return on_screen(p.middle()))
	await tap_at(on_screen(p.middle()))
	check(part() in ["starts_to_saw", "saws"], "a touch says yes: %s" % part())
	await until(func() -> bool: return CrabHelp.times(c, "saw") > 0, "it saws", 30.0)
	check(bench.look.done_utc < was, "and it is done sooner")
