extends "res://tests/pastime_kit.gd"
## Pictures along the river, from the kayak and from places it is seen from. Not a test.
## godot --path game -s res://tests/river_look.gd -- FOLDER [S,S,...]


func play() -> void:
	light("day")
	main.weather.want = "clear"
	await stand_on("river_mouth")
	await wait(1.0)
	main.hud.hush()
	main.hud.visible = false
	var fine := River.water(main.look, true)
	main.add_child(fine)
	main.island.stream.visible = false
	var sides := Node3D.new()
	sides.transform = Island.landing(River.PLACE)
	main.add_child(sides)
	for piece: Callable in RiverSide.pieces(main.look, sides):
		piece.call()
	main.set_process(false)
	main.island.seen_from("")
	var land := Island.landing(River.PLACE)
	for s: String in only if not only.is_empty() else PackedStringArray(["0", "20", "45", "62", "80", "95", "120", "132"]):
		var at := float(s)
		if at < 0.0:  # Down from the sky.
			main.view.position = land * Vector3(20, 75, -40)
			main.view.look_at(land * Vector3(2, 15, -58))
			main.view.fov = 60
		else:
			main.view.fov = 66
			main.view.position = land * (River.at(at - 5.0) + Vector3(0, 2.5, 0) - River.ahead(at) * maxf(0.0, 5.0 - at))
			main.view.look_at(land * (River.at(at + 4.0) + Vector3(0, 0.7, 0)))
		main.look._sky.position = main.view.position
		await wait(0.3)
		await picture("s%s" % s)
		print("%s %d draws %d triangles" % [s, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
