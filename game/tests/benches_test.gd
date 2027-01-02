extends "res://tests/evening_kit.gd"
## The benches with a view: walked to, sat on, left again, and nothing in the way of anybody.
##   godot --headless --path game -s res://tests/benches_test.gd


func benches() -> Pastime:
	return pastime("benches")


func _each(place: String) -> void:
	await quiet_home([], [], place)
	await go_ashore()
	var it := benches()
	var some := 0
	for one: Dictionary in it.data.benches:
		if one.place != place:
			continue
		some += 1
		var beach: Shore = main.shore
		check(it.all.has(one.id) and it.all[one.id].is_inside_tree(), "the %s bench stands there" % one.id)
		check(beach.can_walk(it.tile_by(one)) and not beach.is_cut_off(it.tile_by(one)), "somebody can get to the %s bench" % one.id)
		check(beach.at(it.tile_by(one)).distance_to(it.spot(one, beach)) < 1.6, "and stands right beside it")
		if not one.get("deck", false):
			check(not beach.can_walk(beach.tile_under(one.at[0], one.at[1])), "nobody walks through it")
		it.sit_on(one)
		await until(func() -> bool: return it.on, "they walk to the %s bench and sit down" % one.id, 60.0)
		await wait(1.5)
		check(it.sits() and main.person.action == "sit", "they sit")
		check(main.person.position.distance_to(it.seat(one, beach, 0).origin) < 0.05, "on the bench")
		await wait(18.0)
		var eye: Vector3 = main.view.global_position
		check(eye.distance_to(beach.global_transform * it.spot(one, beach)) > float(one.eye.back) * 0.95, "the view has drawn back")
		check(main.view.is_position_in_frustum(main.person.face()), "and they are in it")
		check(eye.y > Island.ground(eye.x, eye.z) + 0.5, "it isn't in the ground")
		await wait(3.0)
		check(main.view.global_position.distance_to(eye) < 0.05, "and it stays still")
		var was: Vector3 = main.view.global_basis.z
		await drag(Vector2(200, 400), Vector2(320, 400))
		await wait(2.0)
		check(main.view.global_basis.z.angle_to(was) > 0.2, "a finger looks round")
		it.leave()
		await wait(1.5)
		check(main.mode == main.Mode.SHORE and main.walker.tile == it.tile_by(one) and main.person.action == "", "they are on their feet beside it")
	check(some == 1, "one bench at %s" % place)


func case_grass_shoulder() -> void:
	await _each("grass_shoulder")


func case_long_sand() -> void:
	await _each("long_sand")


func case_sounding_caves() -> void:
	await _each("sounding_caves")


func case_washing_cove() -> void:
	await _each("washing_cove")
	check(main.shore.can_walk(Vector2i(8, 15)) and main.shore.can_walk(Vector2i(7, 15)), "the end of the jetty is free")


## With less movement it is there at once.
func case_less_movement() -> void:
	await quiet_home([], [], "sounding_caves")
	await go_ashore()
	main.view.still = true
	var it := benches()
	var one: Dictionary = it.data.benches.filter(func(b: Dictionary) -> bool: return b.place == "sounding_caves")[0]
	main.walker.enter(it.tile_by(one), main.shore.at, main.shore.can_walk)
	it.here = one
	it.start()
	await wait(0.5)
	var eye: Vector3 = main.view.global_position
	await wait(4.0)
	check(main.view.global_position.distance_to(eye) < 0.05, "nothing slides")
	main.view.still = false
