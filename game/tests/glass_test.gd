extends "res://tests/home_base.gd"
## The large glasshouse: what each stage of it does, then by touch in the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/glass_test.gd

const T0 := 1782000000.0
const H := 3600.0


func play() -> void:
	what_stages_do()
	where_it_stands()
	saved()
	await by_hand()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	s.state.home.items = []
	s.state.home.plants = []
	return s


func house(s: Sim, built: int, at := Vector2i(1, 1), turn := 0) -> Dictionary:
	s.state.bag.stored_items.append({"id": UnderGlass.ID, "from_place": "long_sand", "skin": null, "built": built})
	return s.place_stored(UnderGlass.ID, at, turn, T0)


func what_stages_do() -> void:
	var takes := []
	var gives := []
	for built in range(1, 5):
		var s := fresh()
		var it := house(s, built)
		check(not it.is_empty() and UnderGlass.beds(s, it).size() == 8, "eight beds")
		var plant := s._add_plant("sea_daisy", Vector2i(2, 1), "long_sand", T0)
		var beside := s._add_plant("sea_daisy", Vector2i(2, 4), "long_sand", T0)
		s._advance_plants(T0)
		takes.append((float(plant.stage_ready_utc) - T0) / (float(beside.stage_ready_utc) - T0))
		check(bool(plant.cared_this_stage) == (built >= UnderGlass.FRAME) and not beside.cared_this_stage, "gutters water what grows in it from the second stage on: %d" % built)
		s._advance_plants(T0 + 500.0 * H)
		check(s.is_grown(plant) and s.is_grown(beside), "both grow up")
		s.state.home.plants = [plant]
		gives.append(int(s.pick(plant, T0 + 500.0 * H).n))
		check(int(s.pick(beside, T0 + 500.0 * H).n) == 1, "the one beside it gives what it always did")
	check(is_equal_approx(takes[0], 1.0) and is_equal_approx(takes[1], 0.75) and is_equal_approx(takes[2], 0.375) and is_equal_approx(takes[3], 0.375), "how long a stage of growing takes: %s" % [takes])
	check(gives == [1, 1, 1, 2], "what a plant gives: %s" % [gives])


func where_it_stands() -> void:
	var s := fresh()
	var it := house(s, 4)
	for x in range(1, 5):
		check(s.can_plant(Vector2i(x, 1)) and s.can_plant(Vector2i(x, 3)) and not s.can_plant(Vector2i(x, 2)), "beds on both sides and none in the walk: %d" % x)
		check(Placing.goes_under(s, it, Vector2i(x, 2)) and not Placing.goes_under(s, it, Vector2i(x, 1)), "the walk is walked through: %d" % x)
	var plant := s._add_plant("ginger", Vector2i(1, 1), "long_sand", T0)
	check(s.move_thing(it, Vector2i(1, 1), 1) and s.plant_at(Sim.tile_of(plant)) == plant and UnderGlass.is_bed(s, it, Sim.tile_of(plant)), "turned, it takes along what grows in it")
	check(s.move_thing(it, Vector2i(2, 1), 1) and not UnderGlass.over(s, plant).is_empty(), "and moved as well")
	s.put_away(it)
	check(int(s.state.bag.stored_items[-1].get("built", 0)) == 4, "it is as far built in the satchel as it was")
	for level: String in Content.ROOM_RECTS:
		s.state.home.terraces = [level]
		check(not s.can_place(UnderGlass.ID, Content.ROOM_RECTS[level].position, 0), "it doesn't go into a %s" % level)


func saved() -> void:
	var s := fresh()
	house(s, 3)
	var plant := s._add_plant("ginger", Vector2i(1, 3), "long_sand", T0)
	plant.stage = 2
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 60.0)
	check(UnderGlass.standing(again, 3).size() == 1 and UnderGlass.standing(again, 4).is_empty(), "it is saved as far as it is built")
	check(again.state.home.plants.any(func(p: Dictionary) -> bool: return p.id == "ginger" and Sim.tile_of(p) == Vector2i(1, 3)), "and what grows in it")


func seen_from(it: Dictionary, zoom: float) -> void:
	main.view.zoom = zoom
	main.view.slide = main.home.things[int(it.uid)].global_position - main.view._focus
	await wait(1.0)


## From stakes and string to the round window, a stage at a time.
func by_hand() -> void:
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	for place in ["sounding_caves", "washing_cove", "long_sand"]:  # Where copper, sea glass and the window come from.
		sim.state.places[place] = {"refills_utc": main.clock.now() + 7200.0, "visits": 1, "spots": []}
	sim.state.bag.stored_items.append({"id": Sites.MARK + UnderGlass.ID, "from_place": "long_sand", "skin": null})
	var it := sim.place_stored(Sites.MARK + UnderGlass.ID, Vector2i(1, 1), 0, main.clock.now())
	sim.state.bag.materials = {"stone": 3, "bricks": 8}
	main.home.refresh()
	await wait(0.5)
	await tap_thing(it.id, Vector3(-1.8, 0.4, 1.3))
	await until(func() -> bool: return not it.get("given", {}).is_empty(), "what there is goes in")
	check(not sim.can_plant(Vector2i(2, 1)), "there are no beds yet")
	await wait(2.0)
	await picture("begun")
	sim.state.bag.materials.stone = 9
	await tap_thing(it.id, Vector3(-1.8, 0.4, 1.3))
	await until(func() -> bool: return it.id == UnderGlass.ID, "with the rest of it the beds are there")
	check(sim.can_plant(Vector2i(2, 1)), "and can be planted in")
	await wait(2.0)
	await tap_at(main.view.unproject_position(main.home.to_global(main.home.tile_middle(Vector2i(2, 2)))))
	await until(func() -> bool: return main.walker.tile == Vector2i(2, 2), "a touch on the walk goes in")
	sim.state.bag.seeds = {"sea_daisy": 2}
	await tap_thing(UnderGlass.ID, Vector3(1.3, 0.15, 1.42))
	await until(func() -> bool: return main.hud.cloth.out > 0.9, "a touch on an empty bed brings the seeds")
	await picture("seeds")
	await close_cloth()
	await wait(1.0)
	for each: Array in [["ginger", 1, 1], ["lilly_pilly", 2, 1], ["taro", 3, 1], ["banana", 4, 1], ["pigface", 1, 3], ["sea_daisy", 2, 3], ["moonflower", 3, 3], ["ginger", 4, 3]]:
		plant(each[0], Vector2i(each[1], each[2]))
	var glass: HomeSet = main.furniture.sets.glass
	for built in range(1, 5):
		if built > 1:
			await build_on(it, built)
		await seen_from(it, 0.55)
		await wait(6.0)
		check(glass._flights.size() == (3 if built == 4 else 0), "butterflies come with the window: %d, %d" % [built, glass._flights.size()])
		await picture("stage_%d" % built)
	check(not main.stages.can_build(it) and sim.state.home.plants.size() == 8, "it is whole, and all that grew in it still does")
	for f: Dictionary in glass._flights:
		check(f.node.position.y - main.home.tile_middle(Vector2i(2, 2)).y < 2.4, "they stay under the roof")
	await wait(12.0)
	await seen_from(it, 0.34)
	await picture("near")
	main.light_override = "night"
	await wait(3.0)
	check(glass._flights.is_empty(), "they are gone by dark")
	await seen_from(it, 0.55)
	await picture("night")
	main.arrange.put_away([it])
	await wait(1.0)
	check(sim.stored_count(UnderGlass.ID) == 1, "it can be put away: %s" % [sim.state.bag.stored_items.map(func(i: Dictionary) -> String: return i.id)])


## Touches the button beside it, and the one on the tray, with everything the next stage wants in the satchel.
func build_on(it: Dictionary, to: int) -> void:
	for m: String in Stages.next(main.content, it).cost:
		sim.state.bag.materials[m] = int(Stages.next(main.content, it).cost[m])
	await seen_from(it, 0.8)
	main.hands.keep_warm(int(it.uid))
	await until(func() -> bool: return main.arrange._out > 0.95 and main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "build"), "Build on lies beside it")
	if to == 2:
		await picture("build_on")
	await tap_at(main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == "build")[0].at)
	await until(func() -> bool: return main.stages.page != null, "the tray opens")
	await wait(0.8)
	await picture("tray_%d" % to)
	await tap_at(main.stages.page.button_box().get_center())
	await until(func() -> bool: return Stages.built(it) == to, "stage %d is built" % to)
	await wait(3.0)
