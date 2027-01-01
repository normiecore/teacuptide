extends "res://tests/shot.gd"
## Pictures of choosing who lives at home, and of one who went back to its beach. Run as shot.gd is, with any of: mine, goes,
## chosen, keep, page, away, settled, asks.

var main: Node


func _initialize() -> void:
	seed(7)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://crab_choose_shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	if OS.has_environment("TEXT"):
		main.sim.state.get_or_add("options", {}).text = float(OS.get_environment("TEXT"))
		main.apply_wishes()
	furnish(main)
	await create_timer(0.5).timeout
	main.set_mode(main.Mode.HOME)
	main._page = 0.0
	main.cover.visible = false
	main.light_override = "day"
	for shot: String in OS.get_cmdline_user_args().slice(1):
		await call(shot)
		await create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], shot])
		print("%s: %d draws, %dk triangles" % [shot, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
	quit()


func with(home: int, away: int) -> Array:
	var rules: Crabs = main.sim.crabs
	main.crabs.close_book()
	rules.data.mine.clear()
	rules.rules.merge({"live_at_home_max": 99}, true)  # Only to get them here.
	load("res://tests/crab_film.gd").fill(main, ["moss", "button", "reed", "teacup", "garden", "pebble", "straw", "bell"].slice(0, home + away), ["little", "grown"])
	rules.rules.live_at_home_max = 5
	for i in rules.mine().size():
		var c: Dictionary = rules.mine()[i]
		c.met_at = "long_sand"
		c.out = i < mini(home, 5)
		if i >= home:
			c.away = true
	return rules.mine()


func mine() -> void:
	with(5, 2)
	main.crabs.open_book("mine")


func goes() -> void:
	with(5, 0)
	main.crabs.ask_who_goes("the thistle crab", func(_c: Dictionary) -> void: pass)


func chosen() -> void:
	var all := with(5, 0)
	main.crabs.ask_who_goes("the thistle crab", func(_c: Dictionary) -> void: pass)
	main.crabs.book.show_who_goes("the thistle crab", int(all[1].uid))


func keep() -> void:
	var all := with(8, 0)
	main.crabs.open_book("mine")
	main.crabs.book.show_who_stays([int(all[0].uid), int(all[2].uid), int(all[3].uid)])


func page() -> void:
	var all := with(5, 0)
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(int(all[3].uid))


func away() -> void:
	var all := with(5, 1)
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(int(all[5].uid))


func settled() -> void:
	with(5, 1)
	main.crabs.close_book()
	main.ashore.go_down()
	await _until(func() -> bool: return main.mode == main.Mode.SHORE)
	await create_timer(5.0).timeout
	var at: Vector2i = main.crabs.settled.tile
	for d: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		if main.shore.can_walk(at + d):
			main.walker.enter(at + d, main.shore.at, main.shore.can_walk)
			break
	main.view.recentre()
	main.hud.hush()
	await create_timer(1.5).timeout


func asks() -> void:
	await settled()
	main.crabs.settled.tap()
	await create_timer(3.0).timeout
