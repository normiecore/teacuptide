extends "res://tests/faults.gd"
## Small promises about growing things that nobody had reported broken: what is said ashore about a seed, where a seed goes
## when a pot asked for it, what a bed says of itself, and whether what is said about weed, bees and the creek is so.


func calm_down() -> void:
	main.hud.hush()
	main.hud.cloth.open = false
	main.ideas_on = false
	main.nipper.body.visible = false
	await wait(0.6)


## Touches a kind of thing in the open satchel.
func choose(kind: String) -> void:
	var i: int = main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind)
	check(i >= 0, "the satchel has a " + kind)
	if i >= 0:
		main.satchel._choose(main.hud.cloth.things[i], i)
		await wait(0.4)


## On Long Sand beside the field, with this many rows ploughed and nothing in them.
func by_the_field(rows: int) -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.fields = {"plough": true, "at": {"long_sand": {"rows": rows, "beds": {}}}}
		s.bag.seeds = {"pigface": 4}
		s.steps_seen = Homes.full(main.content).steps_seen)
	await down()
	await wait(2.0)
	main.walker.enter(Vector2i(19, 7), main.shore.at, main.shore.can_walk)
	await wait(1.0)
	await calm_down()


func case_a_seed_ashore() -> void:
	await by_the_field(0)
	main.satchel.open()
	await wait(0.6)
	await choose("seed")
	check(main.hud.toast_text() == main.words.hints.plant_later, "with no bed here, a seed is for later: " + main.hud.toast_text())
	await by_the_field(1)
	main.satchel.open()
	await wait(0.6)
	await choose("seed")
	check(main.hud.toast_text() == main.words.hints.bed_here, "beside an empty bed, it is said that a seed can go in: " + main.hud.toast_text())


## The button used to put it on the nearest free ground, wherever the pot stood.
func case_a_pot_gets_what_it_asked_for() -> void:
	await quiet_home([["pot", 4, 1], ["trough", 0, 4]])
	sim.state.bag.seeds = {"pigface": 3}
	main.walker.enter(Vector2i(1, 1), main.home.tile_middle, main.open_at_home)
	for id: String in ["pot", "trough"]:
		await calm_down()
		await tap_at(on_screen(main.home.things[int(thing(id).uid)].global_position + Vector3(0, 0.3, 0)))
		await until(func() -> bool: return main.hud.cloth.open, "an empty %s opens the satchel" % id)
		await choose("seed")
		main.satchel._do()
		await wait(2.0)
		var plant: Dictionary = sim.state.home.plants[-1] if not sim.state.home.plants.is_empty() else {}
		check(not plant.is_empty() and Sim.tile_of(plant) in sim.cells(id, Sim.tile_of(thing(id)), 0), "Plant puts the seed in the %s: %s" % [id, plant.get("tile")])
	await calm_down()
	main.satchel.open()
	await wait(0.6)
	await choose("seed")
	main.satchel._do()
	await wait(2.0)
	check(sim.item_at(Sim.tile_of(sim.state.home.plants[-1])).is_empty(), "from the satchel alone it goes on open ground, as before")


## A bed ashore told neither what grew in it nor when to come back, which a plant at home always does.
func case_a_bed_says_what_grows_and_when() -> void:
	await by_the_field(1)
	var now: float = main.clock.now()
	Fields.put_in(sim, "long_sand", "0_0", "seed", "pigface", now)
	Fields.water(sim, "long_sand", "0_0", now)
	main.field._use_bed("long_sand", "0_0")
	check(main.wild.plant_name() == "Pigface" and main.hud.toast_text() == main.words.fields.fast, "one that grows: " + main.hud.toast_text())
	check(absf(Fields.waits(sim, "long_sand", "0_0", now) - 2700.0) < 5.0, "an hour here, less a quarter for the water: %s" % Fields.waits(sim, "long_sand", "0_0", now))
	Fields.beds(sim, "long_sand")["0_0"].t = now - 90000.0
	Fields.pick(sim, "long_sand", "0_0", now)
	main.field._use_bed("long_sand", "0_0")
	check(main.wild.plant_name() == "Pigface" and main.hud.toast_text() == main.words.fields.picked, "one that was picked: " + main.hud.toast_text())
	Revive.ensure(sim, "dunes")
	Revive.plant(sim, "dunes", "plot_1", "sea_daisy", now)
	check(absf(Revive.waits(sim, "dunes", "plot_1", now) - 8.0 * 3600.0) < 5.0, "in the dunes as at home")


## With every row raked already, it still said to wait until something grew.
func case_weed_with_nowhere_to_go() -> void:
	await by_the_field(1)
	main.field._use_weed("long_sand", "")
	check(main.hud.toast_text() == main.words.fields.weed_none, "with nothing planted it waits for something to grow")
	Fields.put_in(sim, "long_sand", "0_0", "seed", "pigface", main.clock.now())
	Fields.rake_in(sim, 0, main.clock.now())
	sim.state.fields.at.long_sand.weed_utc = 0.0
	main.field._use_weed("long_sand", "")
	check(main.hud.toast_text() == main.words.fields.weed_enough, "with all of it raked it says that: " + main.hud.toast_text())


## A second touch on the first day said that a jar had been taken, and there had never been one.
func case_no_jar_was_taken_yet() -> void:
	await quiet_home([["beehive", 2, 2]], [["pigface", 1, 2, 2], ["pigface", 3, 2, 2]])
	for i in 2:
		await calm_down()
		await tap_at(on_screen(main.home.things[int(thing("beehive").uid)].global_position + Vector3(0, 0.3, 0)))
		await until(func() -> bool: return main.hud.toast_text() != "", "the hive says something")
		check("tomorrow" in main.hud.toast_text() and "taken" not in main.hud.toast_text(), "honey is for tomorrow: " + main.hud.toast_text())


## "We needn't carry any water" was true of twelve beds in the circle and not of the other six, which look the same.
func case_the_creek_waters_every_bed() -> void:
	await open_home(Homes.full(main.content))
	var now: float = main.clock.now()
	Revive.ensure(sim, "dunes")
	sim.state.revive.dunes.planted = {}
	Revive.plant(sim, "dunes", "plot_1", "sea_daisy", now)
	Fields._open(sim, "dunes").creek = false
	Fields.look_after(sim, now)
	check(Revive.can_water(sim, "dunes", "plot_1", now), "without the creek it is watered by hand")
	sim.state.fields.at.dunes.creek = true
	Fields.look_after(sim, now)
	check(not Revive.can_water(sim, "dunes", "plot_1", now), "and with it, by itself")


## A touch works the lid and nothing else, so nobody was ever told that something can grow in it.
func case_the_cold_frame_has_soil() -> void:
	await quiet_home([["glasshouse_frame", 2, 2]])
	await calm_down()
	for i in 2:
		main.hud.hush()
		main.furniture.sets.garden._lid(thing("glasshouse_frame"))
		check((main.hud.toast_text() == main.furniture.sets.garden.line("frame_soil")) == (i == 0), "it is said once: " + main.hud.toast_text())
