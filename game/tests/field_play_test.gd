extends "res://tests/pastime_kit.gd"
## Working the fields by touch in the real game: the old plough, a whole row sown, watered and picked, seaweed raked in,
## the creek let into the circle in the dunes, and the first long row on the headland. The rules alone are in tests/fields_test.gd.

const H := 3600.0


func play() -> void:
	light("day")
	sim.mark_seen("made")
	await long_sand()
	await dunes()
	await shoulder()


func field() -> Field:
	return main.field.view(sim.here())


func work(what: String, b := "") -> void:
	var where := func() -> Vector3:
		var f := field()
		match what:
			"plough": return f.part.to_global(f.plough.position + Vector3(0, 0.35, 0))
			"weed": return f.part.to_global(f.weed.position + Vector3(0, 0.2, 0))
			"gate": return f.part.to_global(f.gate.position + Vector3(0, 0.4, 0))
		return f.part.to_global(f.bed_at(b) + Vector3(0, main.field._half_high(sim.here(), b), 0))
	var at := func() -> Vector2: return main.view.unproject_position(where.call())
	await bring(at)
	await tap_at(at.call())


func older(place: String, hours: float) -> void:
	for p: Dictionary in Fields.beds(sim, place).values():
		p.t -= hours * H


func long_sand() -> void:
	var place := "long_sand"
	await stand_on(place)
	main.walker.enter(Vector2i(19, 7), main.shore.at, main.shore.can_walk)
	sim.state.bag.materials = {"driftwood": 1, "stone": 2, "fibre": 0}
	sim.state.pack = {"driftwood": 1, "stone": 2}
	sim.had = sim.state.bag.materials.duplicate()
	Unfold.met_alone(sim, "field", main.clock.now())
	Tasks.found(sim, "field")
	await wait(1.0)
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "field"), "Nipper has an idea about the plough")
	check(field().plough.visible, "the old plough lies there")
	await picture("plough_broken")
	await work("plough")
	await until(func() -> bool: return "3 pieces of wood" in main.hud.toast_text(), "short of wood, it says how much", 20.0)
	check(not Fields.has_plough(sim) and int(sim.state.bag.materials.driftwood) == 1, "and takes nothing")
	sim.state.bag.materials.driftwood = 4
	await work("plough")
	await touch_button("mend")
	await until(func() -> bool: return Fields.has_plough(sim), "with enough, it can be mended", 20.0)
	await wait(1.5)
	await work("plough")
	await until(func() -> bool: return Fields.rows(sim, place) == 1 and not main.field._ploughing, "another ploughs a row", 25.0)
	await picture("ploughed")
	sim.state.bag.seeds = {"pigface": 5, "taro": 2}
	await work("bed", "0_2")
	await until(func() -> bool: return main.hud.cloth.open, "a touch on the row opens the satchel", 20.0)
	check(main.hud.cloth.things.size() == 2 and main.hud.cloth.things[0].id == "pigface", "with what likes it there first")
	await picture("field_choose")
	main.satchel._choose(main.hud.cloth.things[0], 0)
	await wait(1.5)
	check(Fields.beds(sim, place).size() == 1 and int(sim.state.bag.seeds.pigface) == 4, "one touch plants one seed")
	await until(func() -> bool: return button_spot("sow") != Vector2.INF, "and Plant the row lies beside it", 10.0)
	await picture("field_one")
	await touch_button("sow")
	await wait(2.5)
	check(Fields.beds(sim, place).size() == 5 and Fields.beds(sim, place).has("0_2") and sim.seen("sown_row"), "five seeds go in along the row")
	await work("bed", "0_2")
	await until(func() -> bool: return Fields.beds(sim, place).values().all(func(p: Dictionary) -> bool: return p.has("cared")), "one touch waters all of them", 20.0)
	await work("weed")
	await touch_button("rake")
	await until(func() -> bool: return not Fields.has_weed(sim, main.clock.now()), "the seaweed is raked in", 20.0)
	check(Fields.beds(sim, place).values().all(func(p: Dictionary) -> bool: return p.get("rich", false)), "all along the row")
	older(place, 5.0)
	await wait(4.0)
	await picture("field_grown")
	await work("bed", "0_2")
	await touch_button("all")
	await until(func() -> bool: return int(sim.state.bag.gifts.get("pigface", 0)) == 10, "one button picks the row, and it bears twice", 20.0)
	await wait(1.5)
	await work("bed", "0_2")
	await until(func() -> bool: return main.wild._bed == main.field and main.wild._id == "0_2", "Dig up lies beside it", 20.0)
	await wait(0.5)
	await picture("field_dig_up")
	main.wild._act("dig")
	check(not Fields.beds(sim, place).has("0_2") and MakeSpace.potted(sim, "pigface") == 1 and not main.hud.is_open(), "it comes out again")
	await wait(3.0)
	main.hud.got("Wood")
	main.hud.got("Pigface flower, and a seed")
	check(main.hud._got.text == "Wood\nPigface flower, and a seed", "what was picked quickly one after another can all be read")
	var on_page: Array = Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "field")
	check(on_page.size() == 1 and on_page[0].done, "it is on the page as done")


func dunes() -> void:
	var place := "dunes"
	sim.state.places.dunes.visits = 1
	Revive.ensure(sim, place)
	main.walker.enter(Vector2i(6, -10), main.shore.at, main.shore.can_walk)
	sim.walk_in(main.clock.now())
	await wait(1.0)
	check(sim.here() == place, "standing in the dunes")
	sim.state.bag.seeds = {"sea_daisy": 1, "taro": 3}
	await work("bed", "0_0")
	await until(func() -> bool: return main.hud.cloth.open, "the first beds of the circle are ready", 20.0)
	check(main.hud.cloth.things.size() == 2 and main.hud.cloth.things.all(func(t: Dictionary) -> bool: return t.id != "taro"), "and only what stands the wind is offered")
	main.satchel._choose(main.hud.cloth.things[0], 0)
	await wait(2.0)
	check(Fields.beds(sim, place).size() == 1, "it is planted")
	Revive.set_step(sim, place, Revive.SHELTER, main.clock.now())
	Unfold.met_alone(sim, "creek", main.clock.now())
	await wait(9.0)
	check(field().gate != null, "with shelter the gate can be seen")
	await work("gate")
	await until(func() -> bool: return Fields.has_creek(sim), "a touch lets the creek in", 25.0)
	await wait(6.0)
	check(field().creek != null, "and it runs down the steps")
	await picture("creek")


func shoulder() -> void:
	var place := "grass_shoulder"
	main.ashore.go_up()
	await quickly(func() -> bool: return main.mode == main.Mode.HOME, "going home first")
	await wait(1.0)
	sim.state.fields.plough = true
	await stand_on(place)
	var way: Array[Vector2i] = main.walker.find_path(main.walker.tile, {Vector2i(22, 7): true})
	check(not way.is_empty() and main.walker.tile.x < Shore.SIZE, "the field can be walked to from the landing")
	await picture("shoulder_landing")
	main.walker.enter(Vector2i(18, 10), main.shore.at, main.shore.can_walk)
	await wait(1.0)
	await picture("shoulder_bare")
	await work("plough")
	await until(func() -> bool: return Fields.rows(sim, place) == 1 and not main.field._ploughing, "the plough turns a long row here too", 25.0)
	sim.state.bag.seeds = {"silver_grass": 5}
	await work("bed", "0_4")
	await until(func() -> bool: return main.hud.cloth.open, "a touch on it opens the satchel", 20.0)
	main.satchel._choose(main.hud.cloth.things[0], 0)
	await touch_button("sow")
	await wait(2.5)
	check(Fields.beds(sim, place).size() == 5, "five go in")
	Fields.plough(sim, place)
	older(place, 1000.0)
	sim.state.fields.at.grass_shoulder.wind_utc = main.clock.now() - Fields.WIND * 1.5
	await until(func() -> bool: return Fields.beds(sim, place).size() > 5, "the wind sows some more", 20.0)
	await wait(2.0)
	await picture("shoulder_blown")
	await terraces()


## Up the cart track to the terraces, which are ploughed, sown, watered and picked like the rest.
func terraces() -> void:
	var place := "grass_shoulder"
	while Fields.rows(sim, place) < 6:
		Fields.plough(sim, place)
	main.walker.enter(Vector2i(24, 1), main.shore.at, main.shore.can_walk)
	for to: Vector2i in [Vector2i(20, -4), Vector2i(28, -10), Vector2i(18, -15)]:
		check(not main.walker.find_path(main.walker.tile, {to: true}).is_empty(), "%s can be walked to" % to)
	main.walker.go([Vector2i(24, -4)] as Array[Vector2i], false, func() -> void: pass)
	await until(func() -> bool: return main.walker.tile == Vector2i(24, -4), "up the steps", 20.0)
	await wait(1.0)
	check(sim.here() == place and main.person.position.y > 2.4, "on the first terrace, and still at Grass Shoulder")
	await picture("terrace_overgrown")
	await work("bed", "6_9")
	await until(func() -> bool: return main.hud.toast_text() == main.words.fields.overgrown, "touching the long grass says what it is", 20.0)
	await work("plough")
	await until(func() -> bool: return Fields.rows(sim, place) == 7 and not main.field._ploughing, "the plough goes on up there", 30.0)
	sim.state.bag.seeds = {"silver_grass": 20}
	await work("bed", "6_7")
	await until(func() -> bool: return main.hud.cloth.open, "a touch on it opens the satchel", 20.0)
	main.satchel._choose(main.hud.cloth.things[0], 0)
	await touch_button("sow")
	await wait(2.5)
	var row := func() -> Array: return Fields.beds(sim, place).keys().filter(func(b: String) -> bool: return Fields.row_of(b) == 6)
	check(row.call().size() == 14, "one button sows fourteen")
	await work("bed", "6_7")
	await until(func() -> bool: return row.call().all(func(b: String) -> bool: return Fields.beds(sim, place)[b].has("cared")), "one waters them", 20.0)
	older(place, 1000.0)
	sim.state.bag.gifts.erase("silver_grass")
	await wait(3.0)
	await picture("terrace_grown")
	await work("bed", "6_7")
	await touch_button("all")
	await until(func() -> bool: return int(sim.state.bag.gifts.get("silver_grass", 0)) == 14, "and one picks them", 20.0)
	main.walker.go([Vector2i(24, 1)] as Array[Vector2i], false, func() -> void: pass)
	await until(func() -> bool: return main.walker.tile == Vector2i(24, 1), "and down again", 20.0)
