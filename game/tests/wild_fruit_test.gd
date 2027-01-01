extends "res://tests/pastime_kit.gd"
## Fruit off the big trees ashore: by the rules, as it is drawn, and by touch. With a folder it keeps pictures:
##   godot --path game --fixed-fps 30 -s res://tests/wild_fruit_test.gd -- FOLDER [rules|drawn|touch|behind]

const PALM := "tree_2_10"


## The game without the main story: the dunes are open from the start, as in every home from before the story.
func _init() -> void:
	Story.switch(false)


func play() -> void:
	light("day")
	sim.mark_seen("made")
	if wants("rules"):
		by_the_rules()
	Revive.set_step(sim, "dunes", Revive.LAST, main.clock.now())
	await stand_on("long_sand")
	await wait(1.0)
	if wants("drawn"):
		await as_drawn()
	if wants("touch"):
		await by_touch()
	if wants("behind"):
		await from_behind()


func by_the_rules() -> void:
	var now: float = main.clock.now()
	var bag: Dictionary = sim.state.bag
	bag.gifts = {}
	var seeds := JSON.stringify(bag.seeds)
	sim.state.wild_fruit = {}
	Revive.set_step(sim, "dunes", 1, now)
	check(not WildFruit.is_ripe(sim, "dunes", "tree_13_8", now) and WildFruit.take(sim, "dunes", "tree_13_8", now).is_empty(), "nothing hangs on a tree that hasn't grown yet")
	Revive.set_step(sim, "dunes", Revive.LAST, now)
	for place: String in WildFruit.TREES:
		if not sim.content.places.has(place):
			continue
		for id: String in WildFruit.TREES[place]:
			var kind: String = WildFruit.TREES[place][id]
			check(sim.content.plants.has(kind) and "fruit" in sim.content.plants[kind].tags, "%s is a fruit" % kind)
			var had := int(bag.gifts.get(kind, 0))
			var step := WildFruit.take(sim, place, id, now)
			check(int(bag.gifts.get(kind, 0)) == had + 1 and WildFruit.take(sim, place, id, now + 60.0).is_empty(), "%s at %s gives one, and no more for now" % [id, place])
			check(WildFruit.undo(sim, step) and int(bag.gifts.get(kind, 0)) == had and WildFruit.is_ripe(sim, place, id, now), "and Undo hangs it back")
	check(bag.gifts.values().all(func(n: Variant) -> bool: return int(n) == 0) and sim.state.wild_fruit.is_empty() and JSON.stringify(bag.seeds) == seeds, "all of that leaves nothing behind")
	var step := WildFruit.take(sim, "long_sand", PALM, now)
	check(WildFruit.bare(sim, "long_sand", now) == [PALM], "one tree is bare, and the others are not")
	check(not WildFruit.is_ripe(sim, "long_sand", PALM, now + WildFruit.BACK - 60.0) and WildFruit.is_ripe(sim, "long_sand", PALM, now + WildFruit.BACK), "there is another the next evening")
	Patches.shift(sim, -1000.0)
	check(WildFruit.is_ripe(sim, "long_sand", PALM, now + WildFruit.BACK - 1000.0), "also when the clock was moved")
	var read: Dictionary = JSON.parse_string(SaveFile.encode(sim.state))
	check(read.wild_fruit.long_sand.has(PALM), "it is saved")
	bag.gifts = {}
	check(not WildFruit.undo(sim, step), "what has been used can't be undone")
	var state := {"wild_fruit": {"long_sand": {"tree_1_4": 5, PALM: {"back_utc": 3.0}, "later_tree": {"back_utc": 4.0, "x": 1}}, "later": 7}}
	WildFruit.mend(state, PackedStringArray())
	check(state.wild_fruit == {"long_sand": {PALM: {"back_utc": 3.0}, "later_tree": {"back_utc": 4.0, "x": 1}}}, "broken ones go and later ones stay: %s" % state.wild_fruit)
	sim.state.wild_fruit = {}


func grounds() -> Array[Shore]:
	return (main.shore as Shore).grounds()


## How many points of this tree's fruit are drawn where it hangs, in everything that is drawn or throws a shadow.
func hanging(on: Shore, id: String) -> int:
	var many := 0
	for node: Node in on.find_children("*", "MeshInstance3D", true, false):
		if node.material_override != on._look.tall or node.mesh == null or node.mesh.get_surface_count() == 0:
			continue
		var a: Array = node.mesh.surface_get_arrays(0)
		var feet: Variant = a[Mesh.ARRAY_CUSTOM1]
		if feet == null:
			continue
		for i in a[Mesh.ARRAY_VERTEX].size():
			if Vector2(feet[i * 2], feet[i * 2 + 1]).distance_to(on.bears[id][0]) < 0.01 and a[Mesh.ARRAY_VERTEX][i].distance_to(on.bears[id][1]) < 1.0:
				many += 1
	return many


func owner_of(place: String, id: String) -> Shore:
	for each: Shore in grounds():
		if Shore.BESIDE.get(each.place, each.place) == place and each.bears.has(id):
			return each
	return null


func as_drawn() -> void:
	var now: float = main.clock.now()
	for place: String in WildFruit.TREES:
		if place == "hill_terraces":  # hill_test.gd has those.
			continue
		for id: String in WildFruit.TREES[place]:
			var on := owner_of(place, id)
			check(on != null, "%s at %s stands where the list says" % [id, place])
			if on == null:
				continue
			var tile: Vector2i = main.wild._tile_of(on, id)
			check(on.bears_on.get(tile, "") == id and on.kinds.has(tile), "a touch on it finds it")
			check(hanging(on, id) > 20, "%s at %s has its fruit: %d" % [id, place, hanging(on, id)])
			var near := false
			for x in range(-2, 3):
				for y in range(-2, 3):
					near = near or main.shore.can_walk(tile + Vector2i(x, y))
			check(near, "%s at %s can be walked up to" % [id, place])
			sim.state.wild_fruit.get_or_add(place, {})[id] = {"back_utc": now + 9999.0}
	for area: Shore in grounds():
		var from := Time.get_ticks_usec()
		if Shore.BESIDE.has(area.place):
			continue
		main.wild.show_fruit(area)
		print("%s: picking all took %.0f ms" % [area.place, (Time.get_ticks_usec() - from) / 1000.0])
	for each: Shore in grounds():
		for id: String in each.bears:
			check(hanging(each, id) == 0, "%s is bare" % id)
	sim.state.wild_fruit = {}
	for area: Shore in main.shore.parts():
		main.wild.show_fruit(area)
	for each: Shore in grounds():
		for id: String in each.bears:
			check(hanging(each, id) > 20, "%s has some again" % id)


func press(kind: String) -> void:
	await until(func() -> bool: return main.wild.tokens.any(func(t: Dictionary) -> bool: return t.kind == kind and t.at != Vector2.INF) and main.wild._out >= 1.0, "%s lies beside it" % kind, 10.0)
	await wait(0.4)
	for token: Dictionary in main.wild.tokens:
		if token.kind == kind:
			await tap_at(token.at)
			return


func go_up_to(tile: Vector2i) -> void:
	main.hud.hush()
	main.ashore._mean(tile)
	main.walker.go([tile] as Array[Vector2i], true, main.ashore._look_at.bind(tile))
	await until(func() -> bool: return not main.walker.is_walking(), "getting to the tree")
	await wait(0.6)


func by_touch() -> void:
	var gifts: Dictionary = sim.state.bag.gifts
	gifts.erase("coconut")
	gifts.erase("pandanus")
	sim.state.wild_fruit = {}
	for there: Critters in main.wildlife.ashore.values():
		there.clear()
	for each: Array in [["long_sand", PALM, "coconut", Vector2i(3, 12)], ["long_sand", "tree_1_0", "pandanus", Vector2i(3, 3)], ["dunes", "tree_13_8", "pandanus", Vector2i(11, -7)], ["long_sand", "tree_18_6", "coconut", Vector2i(19, 9)]]:
		var on := owner_of(each[0], each[1])
		var tile: Vector2i = main.wild._tile_of(on, each[1])
		var had := int(gifts.get(each[2], 0))
		main.walker.enter(each[3], main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.0)
		await go_up_to(tile)
		main.view.tilt = -0.15
		await until(func() -> bool: return main.wild._out >= 1.0, "%s asks" % each[1], 5.0)
		check(is_equal_approx(main.ashore._stands, 1.0), "it stays up while they are at it, whichever side they stand on")
		check(main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind) == ["pick"] and int(gifts.get(each[2], 0)) == had, "a touch only asks")
		await picture("%s_%s_1_asks" % [each[0], each[1]])
		await press("pick")
		await until(func() -> bool: return int(gifts.get(each[2], 0)) == had + 1, "Pick gives one")
		check(hanging(on, each[1]) == 0, "and it no longer hangs there")
		await wait(1.5)
		await picture("%s_%s_2_picked" % [each[0], each[1]])
		await press("back")
		await until(func() -> bool: return int(gifts.get(each[2], 0)) == had and hanging(on, each[1]) > 20, "Undo hangs it back")
		await press("pick")
		await until(func() -> bool: return int(gifts.get(each[2], 0)) == had + 1, "and it can be picked again")
		main.wild._forget()
		await go_up_to(tile)
		await until(func() -> bool: return main.wild._out >= 1.0, "a bare tree says when there is more", 5.0)
		check(main.wild.tokens.is_empty() and main.wild._tree.get("fruit", "") == each[1], "with nothing to choose")
		await picture("%s_%s_3_bare" % [each[0], each[1]])
		sim.state.wild_fruit[each[0]][each[1]].back_utc = main.clock.now() + 0.5
		await until(func() -> bool: return hanging(on, each[1]) > 20, "and it grows back in front of them", 8.0)
		main.wild._forget()


## From behind the palm it is still there, with its fruit, and sinks once they are done with it.
func from_behind() -> void:
	main.wild._forget()
	sim.state.wild_fruit = {}
	main.wild.show_fruit(main.shore)
	var tile: Vector2i = main.wild._tile_of(owner_of("long_sand", PALM), PALM)
	var eye: Vector3 = main.view.global_position
	var foot: Vector3 = main.shore.global_transform * main.shore.at(tile)
	var far := Vector2i.ZERO
	var best := 0.0
	for x in range(-2, 3):
		for y in range(-2, 3):
			var t := tile + Vector2i(x, y)
			var at: Vector3 = main.shore.global_transform * main.shore.at(t)
			if main.shore.can_walk(t) and maxi(absi(x), absi(y)) == 1 and (at - foot).normalized().dot((foot - eye).normalized()) > best:
				best = (at - foot).normalized().dot((foot - eye).normalized())
				far = t
	check(best > 0.5, "there is room behind it")
	main.walker.enter(far, main.shore.at, main.shore.can_walk)
	await wait(1.5)
	await picture("behind_1_passing")
	check(main.ashore._stands == 0.0, "a tree nobody touched makes way")
	await go_up_to(tile)
	await until(func() -> bool: return main.wild._out >= 1.0, "it asks from behind too", 5.0)
	await picture("behind_2_touched")
	check(main.ashore._stands == 1.0 and Vector2(main.ashore._meant.x - foot.x, main.ashore._meant.z - foot.z).length() < 0.8, "and stays up")
	main.wild.leave()
	await wait(1.5)
	check(main.ashore._stands == 0.0, "until they are done with it")
