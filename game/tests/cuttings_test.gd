extends "res://tests/pastime_kit.gd"
## Trees too big to dig up, grown at home from a cutting: by the rules, at home and by touch. With a folder it keeps pictures:
##   godot --path game --fixed-fps 30 -s res://tests/cuttings_test.gd -- FOLDER [rules,home,touch]


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func _initialize() -> void:
	Content.early = Places.ALL  # The quince grows up the hill, where players can't go yet.
	await super()


func play() -> void:
	light("day")
	if wants("rules"):
		by_the_rules()
		what_they_do()
	if wants("home"):
		await at_home()
	if wants("touch"):
		await by_touch()


## The place's own story is done.
func finish(place: String) -> void:
	for want: Dictionary in Cuttings.AFTER[place]:
		if want.has("seen"):
			sim.mark_seen(want.seen)
		else:
			for i in int(want.n):
				Named.do(sim, "doris", "dug", main.clock.now())


func by_the_rules() -> void:
	var now: float = main.clock.now()
	for place: String in Cuttings.AT:
		sim.state.places.get_or_add(place, {"refills_utc": now + 9e6, "spots": [], "visits": 1}).visits = 1
		for id: String in Cuttings.AT[place].values():
			check(Cuttings.take(sim, place, id, now).is_empty() and place not in Cuttings.places_of(sim, id), "none of %s before the story at %s is done" % [id, place])
		finish(place)
		for id: String in Cuttings.AT[place].values():
			var before := JSON.stringify([sim.state.bag.seeds, sim.state.bag.seed_sources, sim.state.cuttings])
			var step := Cuttings.take(sim, place, id, now)
			check(int(sim.state.bag.seeds.get(id, 0)) == int(JSON.parse_string(before)[0].get(id, 0)) + 1, "one of %s from %s" % [id, place])
			check(Cuttings.take(sim, place, id, now + 60.0).is_empty(), "and not another at once")
			check(place in Cuttings.places_of(sim, id) and Names.known(sim, id), "its name is known, and where it is")
			check(Cuttings.undo(sim, step) and JSON.stringify([sim.state.bag.seeds, sim.state.bag.seed_sources, sim.state.cuttings]) == before, "Undo leaves nothing behind")
			step = Cuttings.take(sim, place, id, now)
			sim.state.bag.seeds.erase(id)
			check(not Cuttings.undo(sim, step), "what has been planted can't be undone")
			check(Cuttings.is_ready(sim, place, id, now + Patches.back(sim)), "there is another after a while")
	Patches.shift(sim, -1000.0)
	check(Cuttings.is_ready(sim, "middle", "boronia", now + Patches.back(sim) - 1000.0), "also when the clock was moved")
	var state: Dictionary = {"cuttings": {"middle": {"boronia": 5, "tree_fern": {"back_utc": 3.0}, "later_tree": {"back_utc": 4.0, "x": 1}}, "later": 7}}
	Cuttings.mend(state, PackedStringArray())
	check(state.cuttings == {"middle": {"tree_fern": {"back_utc": 3.0}, "later_tree": {"back_utc": 4.0, "x": 1}}}, "broken ones go and later ones stay: %s" % state.cuttings)
	check(Friends.thing_name(sim.content, {"kind": "seed", "id": "tree_fern"}) == "a tree fern cutting" and Friends.thing_name(sim.content, {"kind": "seed", "id": "taro"}) == "a taro seed", "it is called a cutting")
	sim.state.cuttings = {}
	sim.state.bag.seeds = {}
	sim.state.steps_seen = sim.state.steps_seen.filter(func(step: String) -> bool: return not step.begins_with("told:"))


func grow(id: String, tile: Vector2i, now: float, grown := true) -> Dictionary:
	sim.state.bag.seeds[id] = 1
	var plant := sim.plant_seed(id, tile, now)
	if not plant.is_empty() and grown:
		plant.merge({"stage": int(sim.content.rules.growth_stages), "stage_ready_utc": null, "gift_ready_utc": now}, true)
	return plant


func what_they_do() -> void:
	var now: float = main.clock.now()
	var was: Dictionary = sim.state.home.duplicate(true)
	sim.state.home.items = []
	sim.state.home.plants = []
	# A tree fern hurries the forest along, and only once it is grown and only right beside it.
	var plain := float(grow("taro", Vector2i(0, 0), now, false).stage_ready_utc) - now
	var fern := grow("tree_fern", Vector2i(3, 3), now, false)
	check(absf(float(grow("taro", Vector2i(3, 2), now, false).stage_ready_utc) - now - plain) < 1.0, "a small one does nothing yet")
	fern.stage = int(sim.content.rules.growth_stages)
	check(absf(float(grow("taro", Vector2i(4, 4), now, false).stage_ready_utc) - now - plain * 0.5) < 1.0, "beside a grown one it takes half the time")
	check(absf(float(grow("taro", Vector2i(3, 5), now, false).stage_ready_utc) - now - plain) < 1.0, "two squares off it doesn't")
	check(Workshop.haste(sim, Vector2i(2, 3), {}, "pigface") == 1.0, "nor for a beach plant")
	# The bark of the hibiscus.
	var tree := grow("beach_hibiscus", Vector2i(1, 1), now)
	var had := int(sim.state.bag.materials.get("fibre", 0))
	var got := sim.pick(tree, now)
	check(int(sim.state.bag.materials.fibre) == had + 2 and Growing.unpick(sim, tree, got) and int(sim.state.bag.materials.get("fibre", 0)) == had, "it gives long grass with its flowers, and takes it back")
	# The mangrove, which has to have water.
	var mangrove := Vector2i(1, 4)
	check(grow("mangrove", mangrove, now).is_empty(), "a mangrove won't grow in the earth")
	sim.state.bag.materials.stone = 20
	for t: Vector2i in [mangrove, Vector2i(2, 4), Vector2i(1, 5), Vector2i(2, 5)]:
		check(Groundwork.change(sim, "water", t, now) == "", "a pond at %s" % t)
	check(grow("taro", mangrove, now).is_empty(), "nor taro in the water")
	var plant := grow("mangrove", mangrove, now)
	check(not plant.is_empty() and Groundwork.change(sim, "grass", mangrove, now) == "full" and Groundwork.change(sim, Groundwork.REMOVE, mangrove, now) == "full", "in a pond it does, and keeps its water")
	check(sim.move_thing(plant, Vector2i(2, 4), 0) and not sim.move_thing(plant, Vector2i(5, 5), 0) and Groups.fits(sim, Groups.in_the_way(sim, [plant]), [{"thing": plant, "tile": Vector2i(2, 5), "turn": 0}]) \
			and not Groups.fits(sim, Groups.in_the_way(sim, [plant]), [{"thing": plant, "tile": Vector2i(5, 5), "turn": 0}]), "it moves within the pond")
	check(SaveFile.version_of(sim.state) == 5 and not Fields.suits(sim, "long_sand", "mangrove") and not Revive.suits(sim, "dunes", "mangrove"), "older builds leave that home alone, and no field takes one")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(sim.state))
	var said := Mend.home(copy, sim.content, now)
	check(copy.home.plants.any(func(p: Dictionary) -> bool: return p.id == "mangrove" and Sim.tile_of(p) == Vector2i(2, 4)), "it is still there after the home was read: %s" % [said])
	sim.state.home.plants.erase(plant)
	check(SaveFile.version_of(sim.state) < 5, "without one any build that could may open it")
	sim.state.home = was
	sim.state.bag.seeds = {}
	Land.forget()
	Groundwork._known_of = []


func at_home() -> void:
	var now: float = main.clock.now()
	sim.state.home.items = []
	sim.state.home.plants = []
	Land.forget()
	Groundwork._known_of = []
	sim.state.bag.materials.stone = 20
	for t: Vector2i in [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)]:
		Groundwork.change(sim, "water", t, now)
	for each: Array in [["beach_hibiscus", 0, 1], ["tree_fern", 1, 3], ["tea_tree", 3, 0], ["boronia", 2, 5], ["white_boronia", 0, 4], ["taro", 0, 3], ["mangrove", 4, 3]]:
		check(not grow(each[0], Vector2i(each[1], each[2]), now).is_empty(), "%s grows at home" % each[0])
	main.home.refresh()
	main.walker.enter(Vector2i(2, 3), main.home.tile_middle, main.open_at_home)
	main.view.cut()
	main.hud.hush()
	await wait(1.5)
	await picture("1_home")
	var seats := Haunts.home_seats(main.home, sim).map(func(s: Dictionary) -> String: return s.kind)
	check("basin" in seats and "bowl" in seats and "flowers" in seats, "there is somewhere to be for mudskippers, kingfishers and bees: %s" % [seats])
	var tree: Dictionary = sim.state.home.plants[0]
	main.take_ripe(tree)
	await wait(0.8)
	await picture("2_picked")
	var mangrove: Dictionary = sim.state.home.plants[-1]
	var pods := int(sim.state.bag.gifts.get("mangrove", 0))
	await hold_at(on_screen(main.home.things[int(mangrove.uid)].global_position + Vector3(0, 0.9, 0)))
	await until(func() -> bool: return main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "pick" and t.at != Vector2.INF), "touched, one in the water asks first", 10.0)
	await wait(0.6)
	for token: Dictionary in main.arrange.tokens.duplicate():
		if token.kind == "pick":
			await tap_at(token.at)
	await until(func() -> bool: return int(sim.state.bag.gifts.get("mangrove", 0)) > pods, "one in the water can be picked from the bank", 10.0)
	await wait(1.0)
	# Tea.
	sim.state.bag.gifts = {"tea_tree": 1}
	check("tea_tree" in main.furniture.sets.kitchen.leaves(), "its sprigs go in a teapot")


func press(kind: String) -> void:
	await until(func() -> bool: return main.wild.tokens.any(func(t: Dictionary) -> bool: return t.kind == kind and t.at != Vector2.INF) and main.wild._out >= 1.0, "%s lies beside it" % kind, 10.0)
	await wait(0.4)
	for token: Dictionary in main.wild.tokens:
		if token.kind == kind:
			await tap_at(token.at)
			return


## Goes up to whatever stands on the first tile of this kind that can be walked up to, as a touch on it does.
func go_up_to(kind: String, area: Shore) -> void:
	for tile: Vector2i in area.kinds:
		if area.kinds[tile] == kind and not main.shore.is_cut_off(tile) and (kind != "bush" or main.ashore._tree_on(area, tile) == "shrub_pink"):
			for off: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 0), Vector2i(-2, 0)]:
				if main.shore.can_walk(tile + off):
					main.walker.enter(tile + off, main.shore.at, main.shore.can_walk)
					main.view.recentre()
					main.hud.hush()
					await wait(1.2)
					main.hud.hush()  # Nothing else may be being said: its word waits for nobody.
					main.walker.go([tile] as Array[Vector2i], true, func() -> void:
						main.hud.hush()  # Nor may anybody begin while they walk.
						main.ashore._look_at(tile))
					await until(func() -> bool: return not main.walker.is_walking(), "getting to the %s" % kind)
					return
	check(false, "there is a %s to go up to" % kind)


func by_touch() -> void:
	sim.state.bag.seeds = {}
	sim.mark_seen("made")
	await stand_on("river_mouth")
	for there: Critters in main.wildlife.ashore.values():
		there.clear()
	await go_up_to("broadleaf", main.shore)
	await until(func() -> bool: return main.words.cuttings.before in main.hud.toast_text(), "before the story there it says that it might", 5.0)
	check(main.wild.tokens.is_empty(), "and offers nothing yet")
	await picture("3_before")
	finish("river_mouth")
	await go_up_to("broadleaf", main.shore)
	await until(func() -> bool: return main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind) == ["cut", "clear"] and main.wild._out >= 1.0, "after it there is something to have", 5.0)
	await wait(0.8)
	await picture("4_offered")
	await press("cut")
	await until(func() -> bool: return int(sim.state.bag.seeds.get("beach_hibiscus", 0)) == 1, "a cutting goes into the satchel")
	await wait(1.0)
	await picture("5_cut")
	await press("back")
	await until(func() -> bool: return not sim.state.bag.seeds.has("beach_hibiscus"), "Undo gives it back")
	await press("cut")
	await until(func() -> bool: return sim.state.bag.seeds.has("beach_hibiscus"), "and it can be had again")
	await until(func() -> bool: return main.wild._id == "", "it all goes by itself", 20.0)
	await go_up_to("broadleaf", main.shore)
	await until(func() -> bool: return main.wild._id != "" and main.wild._out >= 1.0, "and then the tree says when there is another", 5.0)
	check(main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind) == ["clear"], "with none to take now")
	await picture("6_later")
	await go_up_to("mangrove", main.shore)
	await press("cut")
	await until(func() -> bool: return sim.state.bag.seeds.has("mangrove"), "a mangrove cutting")
	await through_file()
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await wait(0.5)

	await stand_on("grass_shoulder")
	for there: Critters in main.wildlife.ashore.values():
		there.clear()
	finish("grass_shoulder")
	var sight: Array = main.shore.sights.filter(func(s: Array) -> bool: return s[0] == "wind_tree")[0]
	main.ashore._say_about("wind_tree", main.shore.global_transform * (sight[1] as Vector3))
	main.walker.enter(main.ashore._seen_from(main.shore.global_transform * (sight[1] as Vector3)), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await press("cut")
	await until(func() -> bool: return sim.state.bag.seeds.has("tea_tree"), "a tea tree cutting on the headland")
	await wait(0.8)
	await picture("7_tea_tree")
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await wait(0.5)

	finish("middle")
	Revive.set_step(sim, "dunes", Revive.LAST, main.clock.now())
	await stand_on("long_sand")
	await until(func() -> bool: return main.shore.parts().any(func(p: Shore) -> bool: return p.place == "middle"), "the Middle is there", 30.0)
	for area: Shore in main.shore.parts():
		if area.place == "middle":
			await go_up_to("bush", area)
			await press("cut")
			await until(func() -> bool: return sim.state.bag.seeds.has("boronia"), "a pink boronia cutting in the Middle")
			await wait(0.8)
			await picture("8_middle")
