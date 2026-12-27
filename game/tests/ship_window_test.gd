extends "res://tests/pastime_kit.gd"
## The round window off a ship lies in the old boat while the large glasshouse wants it, and a touch takes it.
## godot --headless --path game --fixed-fps 160 -s res://tests/ship_window_test.gd


func play() -> void:
	sim.state.home.items = [{"id": UnderGlass.ID, "from_place": "long_sand", "skin": null, "uid": 9001, "tile": [1, 1], "turn": 0, "built": 3}]
	sim.state.bag.materials.erase("ship_window")
	sim.mark_seen("made")
	main.light_override = "day"
	await stand_on("long_sand")
	for there: Critters in main.wildlife.ashore.values():
		there.clear()
	for spot: Dictionary in sim.state.places.long_sand.spots:
		spot.taken = true
	for node: Node3D in main.shore.pickup_nodes:
		node.hide()
	var tile: Vector2i = main.shore.spot("patch_boat")
	check(main.shore.patches.patch_boat.kind == "ship_window", "it lies in the boat: %s" % main.shore.patches.patch_boat.kind)
	var at := Vector2.ZERO
	for off: Vector2i in [Vector2i(0, 2), Vector2i(1, 2), Vector2i(-1, 2), Vector2i(2, 1), Vector2i(-2, 1), Vector2i(0, 1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(2, -2), Vector2i(0, -2)]:
		if not main.shore.can_walk(tile + off):
			continue
		main.walker.enter(tile + off, main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.6)
		at = on_screen(main.shore.patch_middle("patch_boat"))
		if Rect2(40, 200, 310, 480).has_point(at):
			break
	await picture("in_the_boat")
	main.hud.hush()
	await tap_at(at)
	await until(func() -> bool: return int(sim.state.bag.materials.get("ship_window", 0)) == 1, "a touch takes it", 8.0)
	await wait(0.6)
	await picture("taken")
	await wait(2.0)
	check(main.shore.patches.patch_boat.kind != "ship_window", "and there is no second one")
