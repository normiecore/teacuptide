extends SceneTree
## A film of a small scene at a beach, as the player sees it on the way down and standing there.
##   ... -s res://tests/scene_shot.gd -- OUT SCENE SECONDS [close]     `close` looks at it from nearby, and not as the player does
##   ... -s res://tests/scene_shot.gd -- OUT SCENE steps               only one picture of each step

var main: Node
var out := ""
var n := 0
var on := false
var eye: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://scene_%s.json" % args[1])
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	(load("res://tests/shot.gd") as GDScript).furnish(main)
	main.light_override = "day"
	main.hud._fps.modulate.a = 0.0  # A film is for showing.
	var s: Dictionary = Scenes.all().filter(func(each: Dictionary) -> bool: return each.id == args[1])[0]
	for each: Dictionary in Scenes.all():
		if each.id != args[1] and each.place == s.place:
			Scenes.saw(main.sim, each.id)
	ready_for(main.sim, s)
	main.cover.visible = false
	main.crabs.close_book()
	main.home.refresh()
	main.home.company.show_animals()
	main.set_mode(main.Mode.HOME)
	var beach: String = main.content.places.get(s.place, {}).get("walk_in_from", s.place)
	main.sim.state.crab.place = beach if beach != "home" else "long_sand"
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	var steps := args[2] == "steps"
	RenderingServer.render_loop_enabled = not steps
	await wait(1.0)
	if s.place != "home":
		main.ashore.go_down()
		while main.mode != main.Mode.SHORE:
			await process_frame
	if beach != s.place:
		var at: Array = Shore.SPOTS[s.place].entry
		main.walker.enter(Vector2i(at[0] + (2 if s.place == "green_pool" else 0), at[1] - 2) + Shore.ORIGIN[s.place], main.shore.at, main.shore.can_walk)
		main.view.cut()
	if steps:
		await _each_step(args[1])
		quit()
		return
	on = true
	if args.size() > 3:
		eye = Camera3D.new()
		main.view.get_parent().add_child(eye)
		eye.fov = 38
		eye.make_current()
	for i in ceili(float(args[2]) * 2.0):
		await wait(0.5)
		if main.sim.seen("scene:" + args[1]):
			print("seen after ", n)
			break
	await wait(3.0)
	print(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " triangles")
	print(n, " pictures, on: ", main.scenes.now.get("id", "-"))
	quit()


func _each_step(id: String) -> void:
	var last := -9
	for i in 15 * 150:
		await process_frame
		if main.scenes.now.get("id", "") == id and main.scenes._step != last:
			if last == -9:  # Where everybody stands, in tiles.
				for w: String in main.scenes.now.with + ["you"]:
					var p: Vector3 = (main.scenes.node_of(w) if w != "you" else main.person).global_position
					p = (main.ashore.land() if main.shore else main.home).to_local(p)
					print("at ", w, " %.1f %.1f" % [p.x + 7.5, p.z + 7.5])
			last = main.scenes._step
			await wait(0.9)
			RenderingServer.render_loop_enabled = true
			for f in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s-%02d.jpg" % [out, id, last], 0.9)
			RenderingServer.render_loop_enabled = false
		elif last > -9 and main.scenes.now.is_empty():
			break
	if last == -9:  # Why not.
		print("in ", main.scenes.place(), ", free: ", main.scenes._is_free(), ", quiet: ", main.scenes._quiet)
		for s: Dictionary in Scenes.all():
			if s.id == id:
				print("after: ", Deeds.met(main.sim, s.get("after", [])), ", there: ", s.with.map(func(w: String) -> bool: return main.scenes.node_of(w) != null), ", away: ", main.scenes._gap(s))
	print("steps to ", last, ", seen: ", main.sim.seen("scene:" + id))


## Makes what a scene waits for true, and puts its people there.
static func ready_for(sim: Sim, s: Dictionary) -> void:
	var t: float = sim.state.last_seen_utc
	if s.on != "ashore":
		sim.mark_seen("due:" + s.id)
	if s.on == "made":
		sim.state.home.items.clear()  # Room for it.
		sim.state.home.plants.clear()
		sim.state.bag.stored_items.append({"id": s.what, "from_place": "long_sand", "skin": null})
		for at: Vector2i in _garden():
			if not sim.place_stored(s.what, at, 0, t).is_empty():
				break
		for at: Vector2i in _garden():  # What the small crabs live by.
			if sim.item_at(at).is_empty() and sim.plant_at(at).is_empty() and sim.terrace_of(at) != "":
				sim._add_plant("pigface", at, "long_sand", t)
				break
		sim.state.creatures.crablets = {"step": "settled", "since_utc": t, "home_uid": null}
	for d: Dictionary in s.get("after", []):
		if d.has("choice"):
			sim.state.choices[d.choice] = "x"
		elif d.has("been"):
			sim.state.places.get_or_add(d.been[0] if d.been is Array else d.been, {"refills_utc": 0.0, "spots": []}).visits = 1
		elif d.has("met"):
			sim.talk(d.met)
		elif d.has("favour"):
			Favours.finish(sim, d.favour, t)
		elif d.has("told"):
			Favours.tell(sim, d.told, t)
		elif d.has("chapter"):
			var who: String = d.chapter.get_slice(":", 0)
			for c: Dictionary in Named.chapters(who):
				Named._kept(sim, who).told[c.id] = t
				if c.id == d.chapter.get_slice(":", 1):
					break
		elif d.has("seen"):
			sim.mark_seen(d.seen)
		elif d.has("visits"):
			sim.state.visit.number = maxi(int(sim.state.visit.number), int(d.visits))
	for who: String in s.with:
		if Residents.LINE.has(who):
			Named._kept(sim, who).told["met"] = t
		if Folk.people().has(who):
			if s.get("after", []).any(func(d: Dictionary) -> bool: return d.get("met") == who or d.has("seen")):
				sim.talk(who)
			if Folk.usual_place(sim, who) != s.place:
				Folk.of(sim).about[s.place] = Folk.of(sim).about.get(s.place, []).filter(func(w: String) -> bool: return w != who) + [who]


static func _garden() -> Array:
	return range(144).map(func(i: int) -> Vector2i: return Vector2i(i % 12 - 4, i / 12 - 5))


func wait(seconds: float) -> void:
	for i in ceili(seconds * float(OS.get_environment("FPS") if OS.has_environment("FPS") else "15")):
		if eye:
			var h: Transform3D = main.shore.global_transform
			eye.look_at_from_position(h * Vector3(-10.5, 3.6, 6.5), h * Vector3(-4.0, 0.6, 3.8))
		await process_frame
		if on:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/f%05d.jpg" % [out, n], 0.9)
			n += 1
