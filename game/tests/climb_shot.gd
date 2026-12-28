extends SceneTree
## A film of somebody getting on at a beach and coming up the ladder, or getting off and going down it.
##   ... -s res://tests/climb_shot.gd -- OUT PLACE WHO RIDE up|down [side]     `side` looks from beside the giant crab, and not as the player does

var main: Node
var out := ""
var n := 0
var eye: Camera3D
var on := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://climb_%s.json" % args[4])
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	(load("res://tests/shot.gd") as GDScript).furnish(main)
	main.light_override = "day"
	main.hud._fps.modulate.a = 0.0  # A film is for showing.
	main.sim.state.visit.number = 7
	main.cover.visible = false
	main.crabs.close_book()
	main.home.refresh()
	main.set_mode(main.Mode.HOME)
	var place := args[1]
	var who := args[2]
	main.sim.talk(who)
	main.sim.state.crab.place = place
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	if args[4] == "down":
		Folk.board(main.sim, args[3])
	else:
		Folk.of(main.sim).about[place] = [who]
	await wait(1.0)
	if args[4] == "up":
		main.ashore.go_down()
		while main.mode != main.Mode.SHORE:
			await process_frame
		await wait(1.0)
		main.islanders._come_aboard(who, args[3])
		await wait(1.0)
		while main.hud.has_bubble():
			main.hud.touched_at = Vector2.ZERO
			main.hud._outside.call()
			await wait(0.5)
		on = true
		await wait(5.0)
		main.ashore.go_up()
		while main.mode != main.Mode.HOME:
			await wait(0.1)
	if args.size() > 5:
		eye = Camera3D.new()
		main.view.get_parent().add_child(eye)
		eye.fov = 45
		eye.make_current()
	on = true
	if args[4] == "down":
		await wait(1.0)
		main.islanders._see_off(who)
	await wait(14.0)
	print(n, " pictures")
	quit()


func wait(seconds: float) -> void:
	for i in ceili(seconds * float(OS.get_environment("FPS") if OS.has_environment("FPS") else "15")):
		if eye:
			var h: Transform3D = main.home.global_transform
			eye.look_at_from_position(h * Vector3(9.5, 9, 13), h * Vector3(2.7, 7.6, 5.0))
		await process_frame
		if on:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/f%05d.jpg" % [out, n], 0.9)
			n += 1
