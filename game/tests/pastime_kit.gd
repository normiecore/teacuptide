extends "res://tests/play_test.gd"
## What the tests, pictures and films of the small quiet things in play/pastimes share. A test extends this and fills in
## play(). Played without a screen it is an ordinary test. With a folder and a screen it also keeps pictures:
##   scripts/test.py cup                             plays tests/cup_test.gd
##   godot --path game --fixed-fps 30 -s res://tests/cup_test.gd -- FOLDER [ONLY,THESE]
## picture("name") keeps one picture. film("name") ... cut() keeps every frame between them as FOLDER/name/0001.jpg.

var only := PackedStringArray()  ## Parts asked for by name. Ask wants("part") before each when a test has several.
var _film := ""
var _frame := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	only = args[1].split(",") if args.size() > 1 else PackedStringArray()
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(int(OS.get_environment("WIDE")) if OS.has_environment("WIDE") else 390, 844)
	Engine.time_scale = 1.0 if pictures else 5.0
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://pastime_test_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	while main.mode == main.Mode.LOADING:
		await process_frame
	(load("res://tests/shot.gd") as Script).furnish(main)
	main.cover.visible = false
	main._page = 0.0
	sim.state.options = {}
	sim.state.visit.number = 4
	sim.mark_seen("rested")
	main.person.action = ""
	main.crab.drowsy = false
	main.set_mode(main.Mode.HOME)
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.home.refresh()
	main.home.show_animals()
	main.dressing.refresh()
	main.pastimes.begin()
	RenderingServer.frame_post_draw.connect(_keep_frame)
	await wait(1.0)
	await play()
	for f in failures:
		printerr("FAILED: " + f)
	print("Test passed" if failures.is_empty() else "Test failed")
	quit(0 if failures.is_empty() else 1)


## What the test does.
func play() -> void:
	pass


func wants(part: String) -> bool:
	return only.is_empty() or part in only


## The one being tried out.
func pastime(id: String) -> Pastime:
	return main.pastimes.named(id)


## dawn, day, dusk or night, as the dial in the corner does it.
func light(which: String) -> void:
	main.light_override = which


## Sets a thing down in the garden and returns it.
func put(id: String, tile: Vector2i, turned := 0) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "sea", "skin": null, "memory": "test"})
	var item := sim.place_stored(id, tile, turned, main.clock.now())
	check(not item.is_empty(), "%s can stand at %s" % [id, tile])
	main.home.refresh()
	return item


## Down on a beach, as quickly as it goes. Places are long_sand, river_mouth, washing_cove, grass_shoulder and sounding_caves.
func stand_on(place: String) -> void:
	sim.state.crab.place = place
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	await process_frame
	main.ashore.go_down()
	await quickly(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "getting down to %s" % place)


## Waits for something without drawing it.
func quickly(done: Callable, what: String, limit := 60.0) -> void:
	var speed := Engine.time_scale
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 6.0
	await until(done, what, limit)
	Engine.time_scale = speed
	RenderingServer.render_loop_enabled = true


## A finger that goes through these points in that many seconds. It stays down with `lift` false.
func stroke(points: Array, seconds: float, lift := true) -> void:
	touch(points[0], true)
	await process_frame
	var t := 0.0
	var at: Vector2 = points[0]
	while t < seconds:
		t += root.get_process_delta_time()
		var way := clampf(t / seconds, 0.0, 1.0) * (points.size() - 1)
		var i := mini(int(way), points.size() - 2)
		var to: Vector2 = points[i].lerp(points[i + 1], way - i)
		slide_to(to, at)
		at = to
		await process_frame
	if lift:
		touch(at, false)
		await process_frame


## The home as it is after the game was closed and opened: everything through a file and back.
func through_file() -> void:
	sim.state = JSON.parse_string(JSON.stringify(sim.state))
	main.pastimes.leave()
	main.pastimes.begin()
	await process_frame


func film(what: String) -> void:
	if pictures == "":
		return
	_film = "%s/%s" % [pictures, what]
	_frame = 0
	DirAccess.make_dir_recursive_absolute(_film)


func cut() -> void:
	_film = ""


func _keep_frame() -> void:
	if _film != "":
		_frame += 1
		root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [_film, _frame], 0.92)


## One picture, kept as FOLDER/name.png, with what it costs to draw.
func picture(what: String) -> void:
	if pictures == "":
		return
	var usual := root.size
	if OS.has_environment("SHARP"):  # Twice as fine, for a picture somebody will look at.
		root.size = usual * 2
		for i in 3:
			await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [pictures, what])
	print("%s: %d draws, %dk triangles" % [what, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
	root.size = usual
