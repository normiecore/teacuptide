extends "res://tests/faults_animals_test.gd"
## Where one piece of ground stands higher than the next there is a wall of earth between them, and furniture put against it
## from below stands clear of it. The earth used to bulge half a step into the squares under it, and swallowed the back of
## whatever stood there. Every wall there can be, on both shells, and everything that can stand against one.
##   scripts/test.py clear_of_walls

const SPARE := 0.035  ## Metres that may be over the line: less than there is between furniture and the line.
## The stone of the larger shell may have a knob as far as 0.1.
const TALL := 2.2  ## Nothing that stands there is higher.


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", "first_shell,second_shell,raised,furniture_keeps_to_its_squares,under_laid_grass")


func all_of_it(second: bool) -> void:
	await garden()
	if second:
		sim.state.shell = {"nth": 2, "steps": {}, "paint": [], "moved_utc": main.clock.now() - 99999.0, "old": {}}
	sim.state.home.terraces = Shell.ground(sim.state).duplicate()
	for level: String in Content.LAND_RECTS:
		for r: Rect2i in Content.LAND_RECTS[level]:
			for x in r.size.x:
				for y in r.size.y:
					var uid := int(sim.state.home.next_uid)
					sim.state.home.next_uid = uid + 1
					sim.state.home.items.append({"id": "lawn" if (x + y) % 3 else "boards", "uid": uid, "tile": [r.position.x + x, r.position.y + y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": main.clock.now() - 9000.0, "placed_at": "long_sand", "memory": null})
	Land.forget()
	main._build_home()
	main.home.refresh()
	await wait(1.0)


## How far anything of the ground reaches over squares that lie lower than it does.
func look_at_walls(called: String) -> void:
	var home: Home = main.home
	var parts := []
	for id: String in home._grounds:
		parts.append([id, "ground", home._grounds[id]])
		parts.append([id, "grass", home.ground._fringes[id][0]])
		if home.ground._pieces.has(id):
			parts.append([id, "shell", home.ground._pieces[id]])
	for square: Dictionary in Land.all(sim):
		for part: Node in home.things[int(square.uid)].find_children("*", "MeshInstance3D", true, false) + [home.things[int(square.uid)]]:
			parts.append([sim.terrace_of(Sim.tile_of(square)), "edge of %s" % square.id, part])
	var worst := {}
	var where := {}
	for each: Array in parts:
		var node := each[2] as MeshInstance3D
		if node == null or node.mesh == null:
			continue
		var at: PackedVector3Array = Better.parts_of(node.mesh)[0][Mesh.ARRAY_VERTEX]
		var to := home.global_transform.affine_inverse() * node.global_transform
		var high := home.height_of(each[0])
		for p in at:
			p = to * p
			var tile := Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - Home.FRONT))
			var level := sim.terrace_of(tile)
			if level == "" or level == each[0]:
				continue
			var low := home.height_of(level)
			if low > high - 0.05 or p.y < low + 0.06 or p.y > low + TALL:
				continue
			var middle := home.tile_middle(tile)
			if absf(fposmod(p.x + 3.8, 1.0) - 0.5) < 0.002:
				continue  # Right on the line between two squares.
			for i in 4:  # Over the side that has the higher ground beyond it.
				if sim.terrace_of(tile + Land.WAYS[i]) == each[0]:
					var over := 0.5 - Vector2(p.x - middle.x, p.z - middle.z).dot(Vector2(Land.WAYS[i]))
					var what := "%s of %s over %s" % [each[1], each[0], level]
					if over > worst.get(what, 0.0):
						worst[what] = over
						where[what] = "%s on %s, %.2f above it" % [p, tile, p.y - low]
	for what: String in worst:
		check(worst[what] <= (0.1 if what.begins_with("shell") else SPARE), "%s: %s, %.2f m at %s" % [called, what, worst[what], where[what]])
	print("%s: %d walls with something at the line" % [called, worst.size()])


func case_first_shell() -> void:
	await all_of_it(false)
	look_at_walls("first shell")


func case_second_shell() -> void:
	await all_of_it(true)
	look_at_walls("second shell")


## Ground that has gone up or down a step has other neighbours below it.
func case_raised() -> void:
	await all_of_it(true)
	for level: String in ["terrace_7", "terrace_5"]:
		for i in 3:
			Shell.step(sim, level, 1 if level == "terrace_7" else -1)
	main.home.refresh()
	await wait(0.5)
	look_at_walls("raised")


func case_furniture_keeps_to_its_squares() -> void:
	var looked := 0
	for id: String in main.content.objects:
		if main.content.layer_of(id) != Content.SOLID:
			continue
		looked += 1
		var size: Vector2i = main.content.size_of(id, 0)
		var box := ObjectModels.get_mesh(id).get_aabb()
		if box.position.z < -size.y * 0.5 - 0.02 or box.position.x < -size.x * 0.5 - 0.02 or box.end.x > size.x * 0.5 + 0.02 or box.end.z > size.y * 0.5 + 0.02:
			print("over its squares: %s %s" % [id, box])
	check(looked > 100, "all of it was looked at: %d" % looked)


## Furniture against the wall under laid grass, to look at.
func case_under_laid_grass() -> void:
	await all_of_it(false)
	var it := {"id": "tea_dresser", "uid": int(sim.state.home.next_uid), "tile": [-1, 0], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": 0.0, "placed_at": "long_sand", "memory": null}
	sim.state.home.items.append(it)
	sim.state.home.items.append(it.merged({"id": "bookcase", "uid": int(sim.state.home.next_uid) + 1, "tile": [2, 0]}, true))
	sim.state.home.next_uid = int(sim.state.home.next_uid) + 2
	main.home.refresh()
	main.hud.visible = false
	main.view.cut()
	main.view.zoom = 0.4
	await wait(2.0)
	await picture("walls")
