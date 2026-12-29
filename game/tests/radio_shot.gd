extends "res://tests/home_base.gd"
## Pictures of the radio, from close by with each thing it can be mended with, and standing at home by day and at night.
## xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile -s res://tests/radio_shot.gd -- OUT

const KINDS := [["copper", "copper"], ["reeds", "reeds"], ["driftwood", "shells"], ["", ""]]


func play() -> void:
	main.hud.hush()
	for i in KINDS.size():
		sim.state.bag.stored_items.append({"id": "washed_radio", "from_place": "long_sand", "skin": null, "look": {"aerial": KINDS[i][0], "cover": KINDS[i][1]}.merged({"polish": "wax"} if i == 0 else {})})
		sim.place_stored("washed_radio", Vector2i(2 + i % 2 * 3, 3 + i / 2 * 2), 0, main.clock.now())
	main.home.refresh()
	main.person.hide()
	for light: String in ["day", "night"]:
		main.light_override = light
		await wait(1.5)
		var radios: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "washed_radio")
		for i in radios.size():
			var node: Node3D = main.home.things[int(radios[i].uid)]
			main.furniture.sets.finds._live = []
			main.furniture.sets.finds._count = 100.0
			if node.has_node("light"):
				node.get_node("light").visible = light == "night"
			var cam := Camera3D.new()
			main.look.stage.add_child(cam)
			cam.fov = 26.0
			cam.look_at_from_position(node.global_transform * Vector3(0.45, 0.75, 1.75), node.global_transform * Vector3(0.03, 0.22, 0))
			cam.make_current()
			await picture("%s_%s_%s" % [light, KINDS[i][0], KINDS[i][1]])
			main.view.make_current()
			cam.queue_free()
		await picture("home_" + light)
