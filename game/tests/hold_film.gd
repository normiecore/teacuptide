extends "res://tests/hold_ground_test.gd"
## Films what fewer touches look like, with a pale dot where the finger is: every frame, as pictures to be put together with
## ffmpeg. godot --path game --fixed-fps 30 -s res://tests/hold_film.gd -- OUT_FOLDER    BEAT=ground plays one part.

var _on := false
var _n := 0
var _dot := Control.new()
var _at := Vector2.INF
var _shows := 0.0
var _down := false


func _init() -> void:
	OS.set_environment("ONLY", "film")


func touch(at: Vector2, down: bool, index := 0) -> void:
	super(at, down, index)
	_at = at
	_down = down


func slide_to(at: Vector2, from: Vector2, index := 0) -> void:
	super(at, from, index)
	_at = at


func _shoot() -> void:
	if not _on:
		return
	_shows = move_toward(_shows, float(_down), 1.0 / 5.0 if not _down else 1.0)
	_dot.queue_redraw()
	root.get_texture().get_image().save_jpg("%s/f%05d.jpg" % [OS.get_cmdline_user_args()[0], _n], 0.92)
	_n += 1


func poke(at: Vector2) -> void:
	touch(at, true)
	await wait(0.12)
	touch(at, false)


func case_film() -> void:
	RenderingServer.render_loop_enabled = false  # Nothing is drawn until the film begins. Needs --fixed-fps.
	var layer := CanvasLayer.new()
	layer.layer = 90
	root.add_child(layer)
	layer.add_child(_dot)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.draw.connect(func() -> void:
		if _shows > 0.0 and _at != Vector2.INF:
			_dot.draw_circle(_at, 17.0, Color(1, 1, 1, 0.34 * _shows))
			_dot.draw_arc(_at, 17.0, 0, TAU, 40, Color(1, 1, 1, 0.9 * _shows), 2.0, true))
	await full([["table", 0, 0], ["lantern", 5, 0], ["bench", 0, 5]], [["taro", 1, 2, 1], ["ginger", 1, 3, 1], ["pigface", 5, 2, 1]])
	if OS.get_environment("BEAT") in ["", "crab"]:
		await company()
	main.hud._fps.visible = false
	sim.mark_seen("sewed")
	sim.mark_seen("told_ground")
	sim.state.bag.gifts = {"taro": 2, "pigface": 3, "sea_spinach": 1}
	sim.state.bag.stored_items.append({"id": "bench", "from_place": "long_sand", "skin": null})
	main.walker.enter(Vector2i(0, 4), main.home.tile_middle, main.open_at_home)
	Engine.time_scale = 1.0
	root.size = Vector2i(585, 1266)
	main.light_override = "day"
	RenderingServer.render_loop_enabled = true  # The small pictures on the trays are painted a few each frame.
	for tray: String in ["ground", "place"]:
		main.holding._open_tray(tray, Vector2i(4, 4))
		await wait(0.7)
		main.hud.cloth.open = false
		await wait(0.3)
	RenderingServer.render_loop_enabled = false
	await wait(9.0)  # Until the last words have gone.
	main.hud.hush()
	await wait(1.0)
	RenderingServer.render_loop_enabled = true
	await wait(0.4)
	RenderingServer.frame_post_draw.connect(_shoot)
	var beats: Array = Array(OS.get_environment("BEAT").split(",")) if OS.has_environment("BEAT") else ["plant", "place", "ground", "crab"]
	_on = true
	for beat: String in beats:
		await wait(0.6)
		match beat:
			"plant":
				await hold(ground(Vector2i(3, 1)), 0.8)
				await wait(1.0)
				await poke(token("plant").at)
				await wait(2.0)
				await hold(ground(Vector2i(4, 2)), 0.8)
				await wait(1.6)
				main.hud.cloth.open = false
				await wait(0.8)
			"place":
				await hold(ground(Vector2i(4, 5)), 0.8)
				await wait(0.9)
				await poke(token("put").at)
				await wait(1.4)
				await poke(main.hud.cloth.middle_of(main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "log_stool")))
				await wait(2.0)
				await poke(ground(Vector2i(2, 5)))
				await wait(1.4)
			"ground":
				await hold(ground(Vector2i(3, 1)), 0.8)
				await wait(0.9)
				await poke(token("ground").at)
				await wait(1.4)
				await poke(main.hud.cloth.middle_of(main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "water")))
				await wait(1.6)
				await poke(token("back").at)
				await wait(1.4)
			"crab":
				var p: SmallCrabs.Pal = main.crabs.at_home.pals.filter(func(q: SmallCrabs.Pal) -> bool: return not q.c.has("by") and int(q.c.uid) >= 0)[0]
				await poke(on_screen(p.middle()))
				await wait(2.0)
				await poke(token("food").at)
				await wait(1.6)
				await poke(main.hud.cloth.middle_of(0))
				await wait(4.5)
	_on = false
