extends "res://tests/home_base.gd"
## While an animal is being dressed the view starts close to it, one finger on the world turns the view round it, two bring
## it closer, and all of it goes back afterwards. The clothes stay out meanwhile.
##   scripts/test.py dress_look


func play() -> void:
	main.nipper._hush = 99.0
	for id: String in ["scarf", "neckerchief", "bell_ribbon"]:
		Wardrobe.find(sim, id, main.clock.now())
	put("sewing_basket", Vector2i(0, 5))
	put("washing_line", Vector2i(3, 2))
	put("rain_barrel", Vector2i(3, 3))
	put("water_bowl", Vector2i(1, 4))
	for id: String in ["flying_fox", "tree_frog"]:
		sim.state.creatures[id] = {"step": "settled", "since_utc": main.clock.now() - 90000.0}
	sim.crabs.data.waiting["long_sand"] = {"kind": "pebble", "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
	sim.crabs.bring_home("long_sand", main.clock.now())
	sim.tick(main.clock.now())
	main.home.refresh()
	main.home.show_animals()
	main.crabs._show_home()
	await wait(3.0)
	for who: String in [Kin.key(Kin.settled(sim, "flying_fox")), Kin.key(Kin.settled(sim, "tree_frog")), CrabPlay.key(main.crabs.at_home.pals[0].c)]:
		await look_at(who)


func look_at(who: String) -> void:
	var before := [main.view.zoom, main.view.slide]
	main.view.slide = Vector3(3, 0, 2)
	main.dressing.dress_up(who)
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "the clothes are laid out")
	await wait(2.5)
	var node: Node3D = main.dressing._nodes_of(who)[0]
	var room := CloseUp.room_of(node)
	var top: Vector2 = main.view.unproject_position(room.get_center() + Vector3(0, room.size.y * 0.5, 0))
	var foot: Vector2 = main.view.unproject_position(room.get_center() - Vector3(0, room.size.y * 0.5, 0))
	print("%s: %.2f m is %d points, view %.2f" % [who, room.size.y, foot.y - top.y, main.view.zoom])
	check(foot.y - top.y > 90.0, "%s is seen from close by: %d points high" % [who, foot.y - top.y])
	check(top.y > 60.0 and foot.y < main.hud.cloth.position.y and top.x > 40.0 and top.x < 350.0, "and is in the picture, over the tray: %s to %s, tray at %d" % [top, foot, main.hud.cloth.position.y])
	await picture("dress_%s" % who.replace(":", "_"))
	var turn: float = main.view.turn
	finger_on(0, Vector2(120, 150), true)
	for i in 10:
		finger_to(0, Vector2(120 + 14 * (i + 1), 150), Vector2(14, 0))
		await process_frame
	finger_on(0, Vector2(260, 150), false)
	await wait(1.0)
	check(absf(wrapf(main.view.turn - turn, -PI, PI)) > 0.8, "one finger turns the view round them: %.2f" % (main.view.turn - turn))
	check(main.hud.cloth.open and main.satchel.mode == "dress", "and the clothes stay out")
	await picture("dress_%s_turned" % who.replace(":", "_"))
	var near: float = main.view.zoom
	finger_on(0, Vector2(100, 200), true)
	finger_on(1, Vector2(200, 200), true)
	for i in 8:
		finger_to(1, Vector2(200 - 6 * (i + 1), 200), Vector2(-6, 0))
		await process_frame
	finger_on(1, Vector2(152, 200), false)
	finger_on(0, Vector2(100, 200), false)
	await wait(1.0)
	check(main.view.zoom > near * 1.5, "two fingers take it further off, and it stays there: %.2f from %.2f" % [main.view.zoom, near])
	check(main.hud.cloth.open, "with the clothes still out")
	finger_on(0, Vector2(120, 150), true)
	await process_frame
	finger_on(0, Vector2(120, 150), false)
	await wait(4.0)
	check(not main.hud.cloth.open, "a touch on the world ends it, as with every tray")
	check(absf(main.view.zoom - before[0]) < 0.05, "and the view is as far off as it was: %.2f" % main.view.zoom)


func finger_on(finger: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func finger_to(finger: int, at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = root.get_final_transform() * at
	e.relative = root.get_final_transform().basis_xform(by)
	Input.parse_input_event(e)
	Input.flush_buffered_events()
