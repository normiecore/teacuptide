extends "res://tests/pastime_kit.gd"
## The bowerbird's stage beside the Green Pool, in every state his story leaves it in, and put up again by touch.

const PATH := [Vector2i(5, -1), Vector2i(5, -2), Vector2i(4, -3), Vector2i(4, -4)]

var river: Shore


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func play() -> void:
	light("day")
	await stand_on("river_mouth")
	river = main.shore
	main.walker.enter(Vector2i(4, -2), river.at, river.can_walk)
	await wait(2.0)
	if wants("states"):
		await the_states()
	if wants("touch"):
		await the_touches()
	if wants("planks"):
		await the_planks()
	if wants("light"):
		await by_other_light()


func tell(chapters: Dictionary) -> void:
	sim.state.neighbours = {}
	for who: String in chapters:
		var told := {}
		for c: String in chapters[who]:
			told[c] = main.clock.now()
		sim.state.neighbours[who] = Named.NEW.duplicate(true).merged({"told": told}, true)
	river.show_life(sim)
	PoolStage.dress(river, sim)


func size_of() -> int:
	var sum := 0
	for node: MeshInstance3D in PoolStage.root(river).find_children("*", "MeshInstance3D", true, false):
		sum += (node.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return sum


func the_states() -> void:
	for each: Array in [["whole", {}, "leaf"], ["whole_empty", {"sid": ["leaf"]}, "empty"], ["down", {"monty": ["stage_down"]}, "leaf"],
			["mended", {"monty": ["stage_down", "crooked"]}, "leaf"], ["opening", {"monty": ["stage_down", "crooked", "opening"], "button": ["leaf"]}, "wrong_leaf"]]:
		tell(each[1])
		check(PoolStage.root(river) != null and PoolStage.seat(sim) == each[2], "%s stands, with the right seat" % each[0])
		var nodes := PoolStage.root(river).find_children("*", "MeshInstance3D", true, false).size()
		check(nodes <= 3 and size_of() <= 9000, "%s is light: %d draws, %d triangles" % [each[0], nodes, size_of()])
		print(each[0], " ", nodes, " draws ", size_of(), " triangles")
		for tile: Vector2i in PATH:
			check(river.can_walk(tile) and not river.is_cut_off(tile), "%s leaves the path open at %s" % [each[0], tile])
		check(not river.can_walk(PoolStage.TILE) and not river.can_walk(PoolStage.FRONT), "and nobody walks through it")
		var before := river.details.size()
		var node := PoolStage.root(river)
		river.show_life(sim)
		PoolStage.dress(river, sim)
		check(PoolStage.root(river) == node and river.details.size() == before, "and it isn't built twice")
		await look(each[0])


func look(called: String) -> void:
	if pictures == "":
		return
	await wait(1.2)
	main.hud.hush()
	await wait(0.6)
	await picture(called)
	print("cost ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var view: Camera3D = main.view
	var was := [view.global_transform, view.fov]
	main.process_mode = Node.PROCESS_MODE_DISABLED  # Or the view would go back to the player.
	var on := PoolStage.root(river).global_transform
	view.fov = 38.0
	view.look_at_from_position(on * Vector3(-0.2, 1.75, 3.7), on * Vector3(0.15, 0.30, 0.45))
	await picture(called + "_near")
	view.global_transform = was[0]
	view.fov = was[1]
	main.process_mode = Node.PROCESS_MODE_INHERIT


func the_touches() -> void:
	tell({})
	var stage := pastime("stage")
	await wait(1.0)
	var on := PoolStage.root(river).global_transform
	await tap_at(on_screen(on * StageModels.BLUES[4]))
	check(stage._hopping >= 0, "a blue thing hops when it is touched")
	await until(func() -> bool: return stage._hopping < 0, "and lies down again", 6.0)
	check(PoolStage.root(river).get_node_or_null("blues") != null, "with the others")
	await tap_at(on_screen(on * (StageModels.ROW[1] + Vector3(0, 0.12, 0))))
	await wait(3.0)
	check(main.person.action != "sit", "nobody sits on the seat that is kept")


func the_planks() -> void:
	tell({"monty": ["stage_down"]})
	var stage := pastime("stage")
	main.walker.enter(Vector2i(5, -2), river.at, river.can_walk)
	await wait(1.5)
	for i in PoolStage.PLANKS:
		var at := river.global_transform * (PoolStage.lying(river, i) * Vector3(0, 0.5, 0))
		if i == 1:  # A blue thing is still in the air when this one is taken up.
			stage._hop(4)
			stage._pick_up(i)
		else:
			await tap_at(on_screen(at))
		await until(func() -> bool: return PoolStage.is_up(sim, i), "branch %d is picked up" % (i + 1), 15.0)
		await process_frame
		var swings := PoolStage.root(river).get_instance_id()
		if i == 0:
			await wait(0.8)
			await picture("swinging")
		else:
			await wait(0.8)
		check(PoolStage.root(river).get_instance_id() == swings, "and is seen going up, and not put there at once")
		await until(func() -> bool: return not stage._busy, "and stands", 3.4)  # Before the watch over it lets go.
		check(main.person.action != "pick", "and nobody stays bent over")
		check(stage._hopping < 0, "and the blue things can hop again")
		check(PoolStage.planks(sim) == i + 1, "%d are up" % (i + 1))
		if i < 2:
			await look("planks_%d" % (i + 1))
	await look("planks_3")
	through_file()
	await wait(0.5)
	check(PoolStage.planks(sim) == 3 and PoolStage.root(river) != null, "they are still up after the game was closed")


func by_other_light() -> void:
	tell({"monty": ["stage_down", "crooked", "opening"]})
	for hour: String in ["dusk", "night"]:
		light(hour)
		await wait(1.0)
		await look("opening_" + hour)
	tell({})
	await look("whole_night")
