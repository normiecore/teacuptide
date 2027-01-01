extends "res://tests/faults.gd"
## What pretend newcomers got lost in ashore: ground that looks walkable and isn't, a river that only splashed, a doorway
## that seemed to lead nowhere, and a walk that couldn't be called off.
##   scripts/test.py no_way_on

const EDGES := [["hill_path", Vector2i(7, -8)], ["sounding_caves", Vector2i(7, 9)], ["grass_shoulder", Vector2i(8, 1)]]


## A point on the screen, well away from anything that answers for itself, that `ok` says yes to.
func point(ok: Callable) -> Vector2:
	for y in range(130, 640, 20):
		for x in range(30, 370, 20):
			var at := Vector2(x, y)
			var from: Vector3 = main.view.project_ray_origin(at)
			var ray: Vector3 = main.view.project_ray_normal(at)
			if ok.call(from, ray, at) and main.ashore._under_finger(at, from, ray)[0][0] == INF and main.ashore._standing_at(at) == null:
				return at
	return Vector2.INF


func _hillside(from: Vector3, ray: Vector3, _at: Vector2) -> bool:
	return main.ashore._tile_under(from, ray)[0] == null and main.ashore.land_under(from, ray) != null and not main.ashore.on_crab(from, ray, INF)


func stand(tile: Vector2i, to_the_hills := true) -> void:
	main.walker.enter(tile, main.shore.at, main.shore.can_walk)
	await wait(1.5)
	if to_the_hills:
		main.turn_towards(main.shore.global_transform * main.shore.at(Vector2i(tile.x, tile.y - 12)))
		await wait(3.0)
	main.hud.hush()
	main.arrivals.know_all()


func case_the_edge_says_why() -> void:
	var lines: Dictionary = main.words.steps.no_further
	for edge: Array in EDGES + [["middle", Vector2i(8, -30)]]:
		await quiet_home([], [], {"middle": "long_sand", "hill_path": "washing_cove"}.get(edge[0], edge[0]))
		main.ideas_on = false
		await down()
		await stand(edge[1])
		check(sim.here() == edge[0], "standing in %s: %s" % [edge[0], sim.here()])
		var at := point(_hillside)
		if at == Vector2.INF:
			check(false, "there is a hill to touch in %s" % edge[0])
			continue
		var line: String = lines[edge[0]].format({"crab": main.crab_name()})
		main.ashore._told.clear()
		for i in 3:  # The first touch may only walk over there.
			if main.hud.toast_text() == line:
				break
			main.hud.hush()
			await tap_at(at)
			await until(func() -> bool: return not main.walker.is_walking(), "they stop", 20.0)
			await wait(0.3)
		check(main.hud.toast_text() == line, "%s says why: \"%s\"" % [edge[0], main.hud.toast_text()])
		await picture(edge[0])


func case_the_river_says_so() -> void:
	await quiet_home([], [], "river_mouth")
	sim.mark_seen("about_the_sea")
	await down()
	await stand(Vector2i(6, 8), false)
	var river := func(from: Vector3, ray: Vector3, at: Vector2) -> bool:
		if ray.y > -0.02 or main.ashore.land_under(from, ray) != null or main.ashore._tile_under(from, ray)[0] != null or main.ashore.on_crab(from, ray, INF):
			return false
		return (main.shore.global_transform.affine_inverse() * (from + ray * (from.y / -ray.y))).z < 4.0 and main.ashore.hook_gap(at) > 60.0
	var at := point(river)
	check(at != Vector2.INF, "there is water to touch")
	await tap_at(at)
	await wait(0.4)
	check(main.hud.toast_text() == main.words.steps.river[0], "the river says there is nothing to catch: %s" % main.hud.toast_text())
	await picture("river")


## Low on the round door, the player stopped in the doorway and had to touch it again.
func case_one_touch_goes_in_at_the_round_door() -> void:
	await quiet_home([], [], "grass_shoulder")
	await down()
	await stand(Vector2i(3, 3))
	var door: Vector2i = main.shore.spot("burrow_door")
	await tap_at(on_screen(main.shore.global_transform * main.shore.at(door)))
	await until(func() -> bool: return sim.walked_in == "burrows", "one touch goes in", 20.0)


func case_the_hills_over_a_beach_mean_the_beach() -> void:
	await quiet_home([], [], "grass_shoulder")
	main.travel.go()
	await until(func() -> bool: return main.travel.seated, "sitting between its eyes", 30.0)
	await wait(3.4)
	var at := Vector2.INF
	for y in range(110, 520, 10):
		for x in range(30, 370, 20):
			var p := Vector2(x, y)
			var from: Vector3 = main.view.project_ray_origin(p)
			var ray: Vector3 = main.view.project_ray_normal(p)
			var land: Variant = main.ashore.land_under(from, ray)
			if land != null and land.y > 5.0 and main.ashore.coast_under(from, ray) and main.travel.eye_gap(p) > 90.0:
				at = p
	await picture("seat")
	check(at != Vector2.INF, "the hills over the beach can be seen")
	if at == Vector2.INF:
		return
	await tap_at(at)
	await wait(0.8)
	check(button(main.words.steps.go_down) != null, "it asks about going down, and doesn't say there is no beach: %s" % main.hud.toast_text())
	await picture("hills")


func case_a_walk_can_be_turned_back() -> void:
	await quiet_home([], [], "grass_shoulder")
	sim.state.crab.last_visit_utc.erase("sounding_caves")
	check(sim.go_to("sounding_caves", main.clock.now()), "it is asked to go")
	sim.set_off(main.clock.now())
	check(sim.is_walking(), "it sets off")
	await wait(1.0)
	check(not main.turn_button.visible, "a walk begins as a walk")
	await until(func() -> bool: return main.turn_button.modulate.a >= 1.0 and main.crab_button.modulate.a >= 1.0, "then both are offered", 40.0)
	check(main.turn_button.size.y >= 48.0 and not main.turn_button.get_rect().intersects(main.crab_button.get_rect()), "large enough, and apart")
	await picture("turn_back")
	main.hud.say("Did you bring a cloak? There isn't a cloud up there. I've looked, and then I looked again, in case.", 12.0, "Nipper")
	await wait(1.0)
	check(main.hud._said.modulate.a >= 1.0 and main.turn_button.modulate.a >= 1.0, "words come while it is there")
	check(not main.hud._said.get_global_rect().intersects(main.turn_button.get_global_rect()), "and stand clear of it: %s, %s" % [main.hud._said.get_global_rect(), main.turn_button.get_global_rect()])
	await picture("turn_back_words")
	await tap_at(main.turn_button.get_global_rect().get_center())
	check(sim.bound_for() == "grass_shoulder", "back to where it was")
	await until(func() -> bool: return not sim.is_walking(), "and it is there in a few seconds", 90.0)
	check(sim.state.crab.place == "grass_shoulder", "at the same beach")
	check(not sim.state.crab.last_visit_utc.has("sounding_caves"), "and it hasn't been to the other")
	await wait(1.0)
	check(not main.turn_button.visible or not main.turn_button._may(), "nothing is left of the button")


## Whoever comes along stopped for good in front of a shell that waits on the beach.
func case_a_small_crab_goes_round_a_shell() -> void:
	await quiet_home([], [], "long_sand")
	await down()
	await wait(1.0)
	main.crabs._shell_tile = Vector2i(7, 9)
	var way: Array[Vector2i] = main.crabs._way_ashore(Vector2i(7, 11), {Vector2i(7, 7): true}, {})
	check(not way.is_empty() and Vector2i(7, 9) not in way, "round it: %s" % [way])
