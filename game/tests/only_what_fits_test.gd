extends "res://tests/faults_animals_test.gd"
## A touch on something that takes one kind of thing shows only that kind, and never the whole satchel: a glasshouse, a pot, a bed
## of any shape, and bare ground that was held. Everything there is to put in a garden is touched, with a satchel full of
## everything.
##   scripts/test.py only_what_fits

const SPOT := Vector2i(1, 1)


func _init() -> void:
	if OS.get_environment("ONLY") == "":  # The file this goes on from has its own.
		OS.set_environment("ONLY", "everything_in_a_garden,the_next_one,nothing_that_grows_there,nothing_opens_the_whole_satchel")


func full_bag() -> void:
	sim.state.bag.seeds = {"sea_daisy": 2, "taro": 1, "mango": 1, "ginger": 3, "coconut": 1}
	sim.state.bag.gifts = {"taro": 3, "coconut": 2}
	sim.state.bag.stored_items = [{"id": "log_stool", "from_place": "long_sand", "skin": null}, {"id": "bench", "from_place": "long_sand", "skin": null}, {"id": "rug", "from_place": "long_sand", "skin": null}]
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}


func ids() -> Array:
	return main.hud.cloth.things.map(func(t: Dictionary) -> String: return "%s:%s" % [t.kind, t.id])


func only_this(id: String) -> Dictionary:
	sim.state.home.items = []
	sim.state.home.plants = []
	full_bag()
	var item := {"id": id, "uid": int(sim.state.home.next_uid), "tile": [SPOT.x, SPOT.y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": main.clock.now() - 9000.0, "placed_at": "long_sand", "memory": null, "built": 3}
	sim.state.home.next_uid = int(sim.state.home.next_uid) + 1
	sim.state.home.items.append(item)
	main.home.refresh()
	return item


func case_everything_in_a_garden() -> void:
	await garden()
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	main.ideas_on = false
	var pots := 0
	for id: String in main.content.objects:
		if not main.content.is_planter(id) or id == "glasshouse_frame":  # A touch on that one opens its lid.
			continue
		var item := only_this(id)
		await wait(0.1)
		if UnderGlass.beds(sim, item).is_empty():
			continue
		pots += 1
		main._touch_thing(item)
		await until(func() -> bool: return main.hud.cloth.open, "a touch on the %s brings what goes in it" % id, 8.0)
		check(main.satchel.planting and not main.hud.cloth.things.is_empty() and main.hud.cloth.things.all(func(t: Dictionary) -> bool: return t.kind in ["seed", "potted"] and main.satchel.grows_there(t.id)), "only what would grow in the %s: %s" % [id, ids()])
		check(main.hud.cloth.pages.is_empty() and main.hud.cloth.piles.is_empty(), "and neither Make nor what things are built of lies over it, %s" % id)
		if GardenBed.is_one(main.content, id):
			check("seed:mango" not in ids(), "no tree where it would be refused: %s" % id)
		main.hud.cloth.open = false
		await wait(0.1)
	print("%d kinds of pot and bed" % pots)
	check(pots >= 8, "all of them were touched")


## What is planted leaves the tray there for the next, with nothing else come into it.
func case_the_next_one() -> void:
	await garden()
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	sim.state.visit.number = 4
	var item := only_this("large_glasshouse")
	main.home.refresh()
	main._touch_thing(item)
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "the seeds are out", 8.0)
	await picture("glasshouse")
	main.satchel._choose(main.hud.cloth.things[0], 0)
	await wait(0.6)
	main.satchel._do()
	await until(func() -> bool: return sim.state.home.plants.size() == 1, "one is planted", 8.0)
	await wait(0.6)
	check(UnderGlass.beds(sim, item).has(Sim.tile_of(sim.state.home.plants[0])), "in the glasshouse")
	check(main.hud.cloth.open and main.satchel.planting and main.hud.cloth.things.all(func(t: Dictionary) -> bool: return t.kind in ["seed", "potted"]), "and the seeds stay out, and only they: %s" % [ids()])
	main.hud.cloth.open = false
	await wait(0.5)
	main.satchel.open()
	await wait(0.5)
	check(not main.satchel.planting and "stored:bench" in ids(), "the satchel itself has everything, as before")


func case_nothing_that_grows_there() -> void:
	await garden()
	var item := only_this("garden_bed")
	sim.state.bag.seeds = {"mango": 1}
	check(not main.uses.has_to_plant(item) and main.uses.has_to_plant(), "a tree is something to plant, but not in a bed")
	main._touch_thing(item)
	await wait(1.5)
	check(not main.hud.cloth.open or not main.hud.cloth.things.is_empty(), "no tray with nothing on it")


## Everything else that can stand in a garden. None of it may bring the whole satchel.
func case_nothing_opens_the_whole_satchel() -> void:
	await garden()
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	main.ideas_on = false
	for id: String in main.content.objects:
		if main.content.layer_of(id) in [Content.WALL, Content.LAND, Content.RIM, Content.SURFACE] or main.content.is_planter(id) or Sites.is_site(id) or main.content.objects[id].get("big", false):
			continue
		var item := only_this(id)
		main._touch_thing(item)
		for i in 12:
			await wait(0.1)
			if main.hud.cloth.open:
				check(main.satchel.mode != "" or main.satchel.planting, "the %s brings the whole satchel" % id)
				break
		main.hud.cloth.open = false
		main.hud.close()
		main.pastimes.leave()
		main.walker.stop()

		if main.mode != main.Mode.HOME:
			main.set_mode(main.Mode.HOME)
