extends SceneTree
## A film of a small scene at a beach, as the player sees it on the way down and standing there.
##   ... -s res://tests/scene_shot.gd -- OUT SCENE SECONDS [close]     `close` looks at it from nearby, and not as the player does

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
	main.set_mode(main.Mode.HOME)
	main.sim.state.crab.place = s.place
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	await wait(1.0)
	main.ashore.go_down()
	while main.mode != main.Mode.SHORE:
		await process_frame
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


## Makes what a scene waits for true, and puts its people there.
static func ready_for(sim: Sim, s: Dictionary) -> void:
	for d: Dictionary in s.get("after", []):
		if d.has("choice"):
			sim.state.choices[d.choice] = "x"
		elif d.has("met"):
			sim.talk(d.met)
		elif d.has("favour"):
			Favours.finish(sim, d.favour, sim.state.last_seen_utc)
	for who: String in s.with:
		if Folk.people().has(who):
			if s.get("after", []).any(func(d: Dictionary) -> bool: return d.get("met") == who or d.has("seen")):
				sim.talk(who)
			if Folk.usual_place(sim, who) != s.place:
				Folk.of(sim).about[s.place] = Folk.of(sim).about.get(s.place, []) + [who]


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
