extends "res://tests/faults.gd"
## What lies loose on a beach lies somewhere else each time the sea brings it, and now and then there is something rarer.
##   scripts/test.py washed


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func refill(s: Sim, place: String, now: float) -> void:
	s.state.places[place].refills_utc = now - 1.0
	s.pickups(place, now)


func case_how_often_it_comes() -> void:
	await quiet_home([], [], "long_sand")
	var now: float = main.clock.now()
	sim.state.steps_seen.erase("made")
	sim.state.places.erase("long_sand")
	sim.pickups("long_sand", now)
	refill(sim, "long_sand", now)
	check(not sim.state.places.long_sand.has("lies") and not sim.state.places.long_sand.has("find"), "the first evening lies as it always has")
	sim.mark_seen("made")
	sim.state.bag.material_sources = {"glass": "long_sand", "driftwood": "long_sand"}
	var amount: int = sim.state.places.long_sand.spots.size()
	var got := {"uncommon": 0, "rare": 0, "once_in_a_tide": 0}
	var apart := got.duplicate()
	var longest := got.duplicate()
	var ids := []
	var ways := {}
	for i in 400:
		refill(sim, "long_sand", now)
		var here: Dictionary = sim.state.places.long_sand
		ways[int(here.lies)] = true
		check(here.spots.size() == amount, "never more or less of the everyday things")
		for r: String in apart:
			apart[r] += 1
		var find := Washed.lying(sim, "long_sand")
		if not find.is_empty():
			if find.rarity == "uncommon":
				check(find.id == "glass", "only a material they know: %s" % find.id)
			else:
				ids.append(find.id)
			got[find.rarity] += 1
			longest[find.rarity] = maxi(longest[find.rarity], apart[find.rarity])
			apart[find.rarity] = 0
			var has: int = int(sim.state.bag.materials.get("glass", 0))
			check(Washed.take(sim, "long_sand", now).id == find.id and Washed.take(sim, "long_sand", now).is_empty(), "it is picked up once")
			check(find.rarity != "uncommon" or int(sim.state.bag.materials.glass) == has + 1, "a single piece")
	print("In 400: %s, longest wait %s" % [got, longest])
	check(ways.size() > 300, "a new way each time")
	check(got.uncommon > got.rare and got.rare > got.once_in_a_tide and got.once_in_a_tide > 0, "the rarer the fewer: %s" % got)
	check(longest.uncommon <= Washed.AT_LAST.uncommon + 2 and longest.rare <= Washed.AT_LAST.rare + 2 and longest.once_in_a_tide <= Washed.AT_LAST.once_in_a_tide, "nobody waits for ever: %s" % longest)
	for all: Array in [Washed.RARE, Washed.ONCE]:
		var first := ids.filter(func(id: String) -> bool: return id in all).slice(0, all.size())
		first.sort()
		var want: Array = all.duplicate()
		want.sort()
		check(first == want, "each is found before any comes again: %s" % [first])
	sim.state.places.long_sand.find = {"id": "k_urchin", "rarity": "rare", "taken": false}
	var since: Dictionary = sim.state.washed.duplicate()
	refill(sim, "long_sand", now)
	check(Washed.lying(sim, "long_sand").id == "k_urchin" and sim.state.washed == since, "what was left lying is there the next time")


func case_every_tile_can_be_reached() -> void:
	await quiet_home([], [], "long_sand")
	for place: String in main.content.places.keys().filter(func(id: String) -> bool: return not main.content.neighbours(id).is_empty()):
		await home_at(place)
		sim.mark_seen("made")
		await down()
		for area: Shore in main.ashore.land().parts():
			var here: Dictionary = sim.state.places[area.place]
			var shut := {}
			for lies in range(1, 41):
				area.life._spread(lies)
				var tiles := range(here.spots.size() + 1).map(func(i: int) -> Vector2i: return area.pickup_tile(i))
				for i in tiles.size():
					check(tiles.count(tiles[i]) == 1, "%s: two things on %s" % [area.place, tiles[i]])
					if not area.can_walk(tiles[i]):
						shut[tiles[i]] = true
			check(shut.is_empty(), "%s: nothing lies where nobody can go: %s" % [area.place, shut.keys()])
			here.lies = 7
			here.find = {"id": Washed.RARE[hash(area.place) % 4], "rarity": "rare", "taken": false}
		main.ashore._lay_out(main.shore)
		await picture(place)


func case_a_shell_is_picked_up() -> void:
	await quiet_home([], [], "long_sand")
	await home_at("long_sand")
	sim.mark_seen("made")
	await down()
	var here: Dictionary = sim.state.places.long_sand
	here.lies = 3
	here.find = {"id": "k_cowrie", "rarity": "rare", "taken": false}
	main.ashore._lay_out(main.shore)
	await wait(0.5)
	var node: Node3D = main.shore.life.find()
	check(node != null, "a shell lies there")
	await bring(func() -> Vector2: return on_screen(node.global_position), Vector2(195, 430))
	await picture("a_shell")
	await tap_at(on_screen(node.global_position + Vector3(0, 0.15, 0)))
	await until(func() -> bool: return "k_cowrie" in sim.state.bag.keepsakes, "a touch picks it up", 30.0)
	await wait(0.6)
	check("Tiger cowrie, rare." in main.hud._said.text, "and says what it is: %s" % main.hud._said.text)
	await picture("picked_up")
	main.ashore._lay_out(main.shore)
	check(main.shore.life.find() == null, "and it is gone")
