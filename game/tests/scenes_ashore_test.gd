extends "res://tests/stories_test.gd"
## Every scene of the other shores and the places behind them, from its first step to its last, and everybody back in their
## place after it. SCENE=gs_boulder plays one.
## godot --headless --path game -s res://tests/scenes_ashore_test.gd

const Shot := preload("res://tests/scene_shot.gd")


func parts() -> Array:
	return ["everywhere", "at_home"]


func everywhere() -> void:
	for s: Dictionary in Scenes.all():
		if s.place in ["river_mouth", "home"] or OS.has_environment("SCENE") and s.id != OS.get_environment("SCENE"):
			continue
		if s.place in ["hill_path", "hill_terraces", "hill_town"]:  # Their gate has to be opened first, so hill_test.gd plays them.
			continue
		for other: Dictionary in Scenes.all():
			if other.id != s.id:
				Scenes.saw(sim, other.id)
		sim.state.steps_seen.erase("scene:" + s.id)
		Named.of(sim).clear()
		Favours.of(sim).told.clear()
		sim.state.people.clear()
		Folk.landed(sim)
		Shot.ready_for(sim, s)
		var beach: String = main.content.places[s.place].get("walk_in_from", s.place)
		await land_at(beach)
		if beach != s.place:
			var at: Array = Shore.SPOTS[s.place].entry
			main.walker.enter(Vector2i(at[0], at[1] - 2) + Shore.ORIGIN[s.place], main.shore.at, main.shore.can_walk)
			await until(func() -> bool: return sim.here() == s.place, "into %s" % s.place)
		var was := {}
		for who: String in s.with:
			var node: Node3D = main.scenes.node_of(who)
			check(node != null, "%s is there for %s" % [who, s.id])
			was[who] = node.position if node else Vector3.ZERO
		var steps := []
		main.scenes.stepped.connect(func(_id: String, n: int) -> void: steps.append(n))
		await until(func() -> bool: return main.scenes.now.get("id") == s.id, "%s begins" % s.id, 30.0)
		check(main.mode == main.Mode.SHORE and not main.hud.is_open(), "nothing holds the player in %s" % s.id)
		await until(func() -> bool: return Scenes.is_seen(sim, s.id), "%s comes to its end, it is at step %d" % [s.id, main.scenes._step], 90.0)
		check(steps.size() >= s.steps.size(), "%s went through all its steps" % s.id)
		await wait(14.0)
		check(main.scenes._walkers.is_empty() and main.scenes._led.is_empty() and main.scenes._sunk.is_empty() and main.shore.led.is_empty(), "%s lets everybody go" % s.id)
		for who: String in s.with:
			var node: Node3D = main.scenes.node_of(who)
			if node is PersonModel:
				check(node.position.distance_to(was[who]) < 0.15, "%s is back after %s, %.2f off" % [who, s.id, node.position.distance_to(was[who])])
		for t: Dictionary in Scenes.things(sim, s.place):
			check(t in main.scenes._lying, "%s still lies there after %s" % [t.id, s.id])
		await home_again()


## The four small crabs go and look at the first house.
func at_home() -> void:
	if OS.has_environment("SCENE") and OS.get_environment("SCENE") != "hm_house":
		return
	var s: Dictionary = Scenes.all().filter(func(each: Dictionary) -> bool: return each.id == "hm_house")[0]
	sim.state.steps_seen.erase("scene:hm_house")
	Shot.ready_for(sim, s)
	main.home.refresh()
	main.home.company.show_animals()
	await until(func() -> bool: return main.scenes.now.get("id") == s.id, "the first house brings them out", 30.0)
	await until(func() -> bool: return Scenes.is_seen(sim, s.id), "they have had their look, it is at step %d" % main.scenes._step, 90.0)
	var house: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "cottage")[0]
	check(Vector2(main.home.crablets().middle - Vector2i(house.tile[0], house.tile[1])).length() < 6.0, "and stand near it: %s, the house %s" % [main.home.crablets().middle, house.tile])
	check(main.scenes.now.is_empty() and main.scenes._led.is_empty(), "then they are let go")
