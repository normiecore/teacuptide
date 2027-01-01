extends SceneTree
## Pictures of what a touch on an animal at home brings, as on a phone.
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   --resolution 400x860 -s res://tests/name_shot.gd -- OUT_PREFIX [who=id:kind] [light=day] [turn=degrees] [near=metres] [add=yes]


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out: String = args.pop_front()
	var opt := {"who": "wagtail:0", "light": "day", "turn": "", "near": "", "add": "", "seed": "7", "seen": "yes"}
	for a: String in args:
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	seed(int(opt.seed))
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://name_shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.light_override = opt.light
	(load("res://tests/shot.gd") as GDScript).furnish(main)
	main.sim.state.visit.number = int(opt.seed)
	main.cover.visible = false
	main.crabs.close_book()
	main.home.refresh()
	main.home.show_animals()
	main.set_mode(main.Mode.HOME)
	if opt.seen == "yes":
		main.sim.mark_seen("held_animal")
	var id: String = opt.who.get_slice(":", 0)
	for where: Dictionary in Wildlife.all()[id].where:
		if where.place == "home":
			main.wildlife._drawn["home %d %s" % [int(opt.seed), opt.light]] = [{"id": id, "kind": opt.who.get_slice(":", 1).to_int(), "spot": where.spot, "count": 1}]
			break
	for i in 5:
		await process_frame
	while not main.wildlife.at_home.all_here():
		await process_frame
	main.view.recentre()
	if opt.turn != "":
		main.view.turn = deg_to_rad(opt.turn.to_float())
	if opt.near != "":  # Zoomed in on it, as two fingers would.
		main.view.zoom = opt.near.to_float()
	await create_timer(3.0).timeout
	main.hud._fps.visible = false
	if opt.near != "":  # On the free square nearest the middle of the picture.
		var size: Vector2 = root.get_visible_rect().size
		var least := INF
		var him: Critters.One = main.wildlife.at_home.ones[0]
		for x in 12:
			for y in 12:
				var t := Vector2i(x, y)
				if main.sim.terrace_of(t) == "" or not main.open_at_home(t) or not main.holding.is_bare(t):
					continue
				var gap: float = main.view.unproject_position(main.home.to_global(main.home.tile_middle(t))).distance_to(size * Vector2(0.74, 0.475))
				if gap < least:
					least = gap
					him.tile = t
		him.path.clear()
		him.flight = {}
		him.node.position = main.home.tile_middle(him.tile)
		him.wait = 60.0
		him.held = true
		await create_timer(0.8).timeout
	main.cover.visible = false
	main.hud.hush()
	var one: Critters.One = main.wildlife.at_home.ones[0]
	print(one.id, " ", one.spot, " ", main.view.unproject_position(one.middle()), " ", one.node.about.size)
	await _save(out + "-0.png")
	main._tap(main.view.unproject_position(one.middle()))
	await create_timer(0.5).timeout
	print("called ", main._called.get("name"), " ", main.hud.label_rect(main._called.get("name", "")))
	await _save(out + "-1.png")
	if opt.add == "yes":
		var tag: Rect2 = main.hud.label_rect(main._called.name)
		main._called.left = 99.0
		var own := CloseUp.room_of(one.node)
		own.position -= one.node.global_position
		main.arrange.lay_beside({"key": "name", "node": one.node, "offers": [["about", func() -> void: pass], ["photo", func() -> void: pass]],
			"rect": func() -> Rect2: return tag.merge(main.arrange._box_on_screen(one.node, own))})
		await create_timer(1.2).timeout
		await _save(out + "-2.png")
		main._called.left = 99.0
		main._tap(tag.get_center())
		await create_timer(1.5).timeout
		await _save(out + "-3.png")
	quit()


func _save(to: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(to)
