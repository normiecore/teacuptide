extends "res://tests/home_base.gd"
## Lights every lamp and puts it out again, by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_light_test.gd


func play() -> void:
	put("candle_jars", Vector2i(2, 2))
	put("shell_lamp", Vector2i(4, 3))
	for id: String in ["candle_jars", "shell_lamp"]:
		check(sim.is_on(thing(id)), "%s starts lit" % id)
		await tap_thing(id, Vector3(0, ObjectModels.height(id) * 0.5, 0))
		await until(func() -> bool: return not sim.is_on(thing(id)), "a touch puts %s out" % id)
		check(main.home.lamps().is_empty() == (id == "shell_lamp"), "its light goes too")
	await tap_thing("shell_lamp", Vector3(0, 0.25, 0))
	await until(func() -> bool: return sim.is_on(thing("shell_lamp")), "and another lights it")
	await standing()
	await sparks()
	await sitting_by()
	await beam()
	await many_lamps()
	kind_light()


## More lamps than can throw light at once: which ones do goes by what is looked at, not by the side it is seen from.
func many_lamps() -> void:
	await clear()
	for y: int in [0, 1, 2, 3]:
		for x: int in [0, 2, 4]:
			put("shell_lamp", Vector2i(x, y))
	main.light_override = "night"
	main.view.recentre()
	await wait(2.0)
	var dark := func() -> Array:  # Lamps with no light at them.
		return sim.state.home.items.filter(func(item: Dictionary) -> bool:
			var at: Vector3 = main.home.things[int(item.uid)].global_position
			return not Array(main.look._lamps_sent).any(func(l: Vector4) -> bool: return Vector2(l.x - at.x, l.z - at.z).length() < LampLight.SHARE * 0.5 + 0.1 and l.w > 0.3)).map(func(item: Dictionary) -> Array: return item.tile)
	check(main.look._lamps_sent.size() <= LampLight.MOST and dark.call().is_empty(), "each has a light, of its own or shared: %s" % [dark.call()])
	var turned: float = main.view.turn
	for i in 3:
		main.view.turn = turned + PI * 0.5 * (i + 1)
		await wait(1.5)
		check(dark.call().is_empty(), "and has it from every side: %s" % [dark.call()])
	main.view.turn = turned


## People and animals have a light of their own, and everything else that is the same for all things.
func kind_light() -> void:
	var folk: ShaderMaterial = main.look.folk
	for each: Array in [["the player", main.person.rig], ["Nipper", main.nipper.body.rig], ["an animal", Animal.make(main.look, "quokka")]]:
		check(each[1].material_override == folk, "%s is drawn in that light" % each[0])
		if each[0] == "an animal":
			each[1].free()
	check(folk.get_shader_parameter("lamps") == main.look.joined.get_shader_parameter("lamps"), "lamps shine on them as on all else")
	for paint: ShaderMaterial in [main.look.paint, main.look.joined, folk, main.look.tall, main.look.ground, main.look.melting]:
		check((paint.get_shader_parameter("kind_light") != null) == (paint == folk) and paint.get_shader_parameter("round_here") != null, "nothing else has it, and the ground throws light on all")


func clear() -> void:
	main.walker.stop()
	sim.state.home.items = []
	main.home.refresh()
	await wait(1.5)


func standing() -> void:
	await clear()
	put("stone_lantern", Vector2i(2, 2))
	put("harbour_lamp", Vector2i(4, 2))
	for id: String in ["stone_lantern", "harbour_lamp"]:
		check(sim.is_on(thing(id)), "%s starts lit" % id)
		await tap_thing(id, Vector3(0, 0.6, 0))
		await until(func() -> bool: return not sim.is_on(thing(id)), "a touch puts %s out" % id)


func sparks() -> void:
	await clear()
	main.light_override = "night"
	var jar := put("spark_jar", Vector2i(3, 2))
	var lights: HomeSet = main.furniture.sets.light
	var water := func() -> Mesh: return main.home.part_of(int(jar.uid), "water").get_child(0).mesh
	var asleep: Mesh = water.call()
	await tap_thing("spark_jar", Vector3(0, 0.28, 0))
	await until(func() -> bool: return lights.glint(int(jar.uid)) == 5, "shaken, it lights up")
	check(water.call() != asleep and sim.seen("used:spark_jar"), "and looks it")
	await picture("sparks")
	await until(func() -> bool: return lights.glint(int(jar.uid)) in [2, 3], "it fades", 40.0)
	await until(func() -> bool: return lights.glint(int(jar.uid)) == 0, "and goes out", 40.0)
	await wait(0.2)
	check(water.call() == asleep and absf(main.home.things[int(jar.uid)].rotation.z) < 0.001, "as it was before")
	main._touch_thing(jar)
	sim.put_away(jar)
	main.home.refresh()
	await wait(1.0)
	check(lights._sparks.is_empty(), "one put away while it glows is forgotten")


func sitting_by() -> void:
	await clear()
	put("fire_bowl", Vector2i(3, 2))
	put("log_stool", Vector2i(3, 3))
	check(not sim.is_on(thing("fire_bowl")) and main.home.lamps().is_empty(), "a fire bowl starts out")
	sim.state.kitchen.hot_until_utc = null
	await tap_thing("log_stool", Vector3(0, 0.3, 0))
	await until(func() -> bool: return main.person.action == "sit", "somebody sits by it")
	await wait(1.5)
	check(not Kitchen.is_hot(sim, main.clock.now()), "it doesn't warm anybody before it is lit")
	await tap_thing("fire_bowl", Vector3(0, 0.3, 0.2))
	await until(func() -> bool: return sim.is_on(thing("fire_bowl")), "a touch lights it")
	await until(func() -> bool: return Kitchen.is_hot(sim, main.clock.now()), "and now it does")
	var saved := SaveFile.decode(SaveFile.encode(sim.state))
	check(saved.home.items.any(func(i: Dictionary) -> bool: return i.id == "fire_bowl" and i.get("on", false)), "it is still lit after closing the game")
	await wait(1.0)
	await tap_thing("fire_bowl", Vector3(0, 0.3, 0.2))
	await until(func() -> bool: return not sim.is_on(thing("fire_bowl")), "another puts it out")


func beam() -> void:
	await clear()
	main.light_override = "night"
	var tower := put("lighthouse", Vector2i(2, 1))
	await wait(1.5)
	var arm := func() -> Node3D: return main.home.part_of(int(tower.uid), "beam")
	check(arm.call() != null and arm.call().visible, "its beam shows at night")
	var was: float = arm.call().rotation.y
	var spot: Vector4 = main.home.lamps()[0]
	await wait(1.0)
	check(arm.call().rotation.y != was and main.home.lamps()[0].distance_to(spot) > 0.2, "and goes round, and its light with it")
	await picture("lighthouse")
	main.light_override = "day"
	await until(func() -> bool: return not arm.call().visible, "but not by day")
	await tap_thing("lighthouse", Vector3(0, 0.6, 0.6))
	await until(func() -> bool: return not sim.is_on(thing("lighthouse")) and arm.call() == null, "a touch puts it out")
