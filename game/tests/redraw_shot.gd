extends "res://tests/shot.gd"
## Takes pictures with the camera and draws each again from its line of text, on another day: as taken on the left, drawn again on
## the right. Run as tests/camera_shot.gd says: OUT_FOLDER STATE... At the end
## all are drawn once more from where the last was taken. Three friends in clothes of their own stand by at home.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://redraw_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var lines := {}
	for state: String in args.slice(1):
		await _set_up(main, state)
		await frames(30)
		var guests := []
		var ids := Wardrobe.garments().keys()
		for i in 3 if state.begins_with("home") else 0:
			var g := PersonModel.new()
			main.home.add_child(g)
			g.build(main.look)
			var worn := {}
			for k in 3:
				var id: String = ids[(i * 7 + k * 5) % ids.size()]
				worn[Wardrobe.about(id).slot] = {"id": id, "dye": ""}
			g.dress(worn)
			g.set_meta("worn", worn)
			g.scale = Vector3.ONE * 0.95
			g.position = main.home.tile_middle(Vector2i(1 + i, 4))
			g.rotation.y = 0.3 * i
			g.action = "wave"
			guests.append(g)
		main.postcards.open()
		await frames(40)
		for g: PersonModel in guests:
			for i in 10:
				g.step(0.05, false)
		var lens: Dictionary = main.postcards.lens_of(main.postcards.camera.window())
		var it := Album.read(DrawnAgain.line(main, lens))
		var back: Transform3D = main.home.global_transform.affine_inverse()
		for g: PersonModel in guests:
			it.friends.append(DrawnAgain._person(g, back, g.looks, g.get_meta("worn"), false))
		var line := Album.written(it)
		lines[state] = line
		var taken: Image = await main.postcards.photograph(lens)
		main.postcards.close()
		for g: PersonModel in guests:
			g.queue_free()
		main.light_override = "night"
		await frames(20)
		var from := Time.get_ticks_msec()
		var again := await DrawnAgain.draw(main, line)
		print("%s: %d letters, %d squeezed alone, %d things, drawn in %d ms" % [state, line.length(), line.to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE).size(), it.get("things", []).size(), Time.get_ticks_msec() - from])
		if OS.has_environment("SHOW"):
			print(line)
		if again == null:
			print("NOTHING DRAWN")
			continue
		taken.convert(Image.FORMAT_RGB8)
		again.convert(Image.FORMAT_RGB8)
		var both := Image.create_empty(taken.get_width() * 2 + 10, taken.get_height(), false, Image.FORMAT_RGB8)
		both.blit_rect(taken, Rect2i(Vector2i.ZERO, taken.get_size()), Vector2i.ZERO)
		both.blit_rect(again, Rect2i(Vector2i.ZERO, again.get_size()), Vector2i(taken.get_width() + 10, 0))
		both.resize(both.get_width() / 2, both.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		both.save_jpg("%s/%s_both.jpg" % [args[0], state])
		await frames(10)
		await save(args[0], state + "_after")
	for state: String in lines:  # All of them again from wherever the last one was.
		var image := await DrawnAgain.draw(main, lines[state])
		image.convert(Image.FORMAT_RGB8)
		image.save_jpg("%s/%s_from_elsewhere.jpg" % [args[0], state])
	await frames(10)
	await save(args[0], "at_the_end")
	print("done")
	quit()


func frames(many: int) -> void:
	for i in many:
		await process_frame


func save(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
