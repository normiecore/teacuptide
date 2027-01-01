extends "res://tests/home_base.gd"
## Pictures of the giant crab's growths from beside it, where more of it is seen than while playing, with what each view costs.
##   TEST_CLOCK=1798340000 xvfb-run -a godot --path game --fixed-fps 160 --resolution 780x1688 -s res://tests/growths_shot.gd -- OUT [side] [plates] [lift] [slope] [top] [whole]

const SIDE := Vector3(-26, 13, 20)  ## Where the eye is, from the middle of the new side.
const OVER := Vector3(-8, 6, -4)
const TOP := {"at": Vector3(-26, 24, 34), "to": Vector3(3, 3, -8), "fov": 42.0}

var eye: Camera3D


func picture(what: String) -> void:
	RenderingServer.render_loop_enabled = true  # Needs --fixed-fps. Only what is saved is drawn.
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [pictures, what])
	print("VIEW %-10s %4d draws %7d triangles" % [what, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	RenderingServer.render_loop_enabled = false


func look_from(v: Dictionary) -> void:
	if eye == null:
		eye = Camera3D.new()
		main.look.stage.add_child(eye)
		process_frame.connect(eye.make_current)
	eye.fov = v.fov
	eye.far = main.view.far
	eye.global_position = main.home.to_global(v.at)
	eye.look_at(main.home.to_global(v.to))
	eye.make_current()


func near(id: String, by: Vector3, to := Vector3(0, -1, 0)) -> Dictionary:
	var b := Home._bounds(id)
	var middle := Vector3(b.get_center().x, main.home.height_of(id), b.get_center().y)
	print("SIDE %s %s high %.1f" % [id, b, middle.y])
	return {"at": middle + by, "to": middle + to, "fov": 46.0}


func begin(ground: Array, upto: int) -> void:
	sim.state.story = {"began": {}, "ended": {}}
	for n in upto + 1:
		sim.state.story.began[str(n)] = main.clock.now()
		sim.state.story.ended[str(n)] = main.clock.now()
	sim.state.home.terraces = ground
	sim.state.ledge = Ledge.fresh(0)
	main._build_home()
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	await wait(0.5)


func play() -> void:
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 1.0
	Story.switch(true)
	sim.mark_seen("met_crab")
	for who: String in ["olive", "nell", "gardener"]:
		sim.state.people.get_or_add(who, {}).merge({"talks": 1}, true)
	main.hud.visible = false
	var only := OS.get_cmdline_user_args().slice(1)
	main.growth.hold()
	if only.is_empty() or "side" in only:
		await side()
	if only.is_empty() or "plates" in only:
		await plates()
	if only.is_empty() or "lift" in only:
		await lift()
	if only.is_empty() or "slope" in only:
		sim.state.bag.materials.stone = 40
		await slope()
	if only.is_empty() or "top" in only:
		await top()
	if only.is_empty() or "whole" in only:
		await whole()


func side() -> void:
	await begin(["terrace_1", "terrace_2", "terrace_3"], 1)
	look_from(near(Grown.FIRST, SIDE))
	await picture("side_1_before")
	main.growth.begin()
	await wait(3.2)
	await picture("side_2_down")
	await until(func() -> bool: return main.growth._sinks < 0.0, "it is up", 20.0)
	await picture("side_3_buds")
	Ledge.choose(sim, Grown.FIRST, main.clock.now() - 7.0)
	await wait(0.5)
	await picture("side_4_half")
	sim.state.ledge.since_utc -= 20.0
	await wait(1.0)
	await picture("side_5_bare")


func plates() -> void:
	await begin(["terrace_1", "terrace_2", "terrace_3"], 0)
	look_from(TOP)
	for share: float in [0.0, 0.25, 0.5, 1.0]:
		main.growth.show_plates(share)
		await picture("plates_%d" % int(share * 100))


func lift() -> void:
	await begin(["terrace_1", "terrace_2", "terrace_3", "terrace_5"], 2)
	main.growth.begin()
	await until(func() -> bool: return main.growth._sinks < 0.0, "it is up", 20.0)
	look_from(near("terrace_4", OVER, Vector3(1, 0, 3)))
	main.growth.lift("terrace_4")
	await until(func() -> bool: return main.growth._phase == "lift", "they are there", 60.0)
	for at: float in [3.0, 4.0, 3.5]:
		await wait(at)
		await picture("lift_%d" % int(main.growth._t))
	await until(func() -> bool: return main.growth._phase == "rake", "it is up", 20.0)
	await wait(1.0)
	await picture("lift_rake")
	await until(func() -> bool: return main.growth._phase == "go", "it is garden", 20.0)
	await wait(2.5)
	await picture("lift_done")


## Each side that the third growth could be, alone beside the first garden and with everything round it.
func slope() -> void:
	for id: String in (["terrace_5", "terrace_7"] if "two" in OS.get_cmdline_user_args() else Grown.GROUND):
		for all: bool in [false, true]:
			var ground: Array = ["terrace_1", "terrace_2", "terrace_3"] + Grown.GROUND.filter(func(other: String) -> bool: return all and other != id)
			await begin(ground + [id], 3)
			Slope.raise(sim, id)
			var r: Rect2i = Content.rect_of(id)
			if all:
				put("garden_bench" if sim.content.objects.has("garden_bench") else "log_stool", r.get_center())
				plant("pigface", r.position + Vector2i.ONE)
				plant("taro", r.end - Vector2i(2, 2))
			main._build_home()
			await wait(1.0)
			var left := Home._bounds(id).get_center().x < 0.0
			look_from(near(id, Vector3(-11 if left else 11, 8, 13)))
			await picture("slope_%s_%s" % [id.trim_prefix("terrace_"), "all" if all else "alone"])


func top() -> void:
	await begin(["terrace_1", "terrace_2", "terrace_3"], 4)
	sim.state.created_utc = Time.get_unix_time_from_datetime_string("2026-06-01T00:00:00")
	Moving.look_out(sim)
	check(Moving.move(sim, main.clock.now()), "it moves")
	main._build_home()
	await wait(1.0)
	look_from(TOP)
	await picture("top_1_held")
	sim.state.story.ended["5"] = 1.0
	OldCrust.clear(sim, Growths.SUMMIT, main.clock.now())
	await wait(6.0)
	await picture("top_2_open")


## Each of the newer shells before and after its last growth.
func whole() -> void:
	for n: int in Shell.NEWER:
		await begin(["terrace_1", "terrace_2", "terrace_3"], 4)
		Moving._across(sim, main.clock.now(), n, Shell.SIZES.size() - 1)
		main._build_home()
		await wait(1.0)
		look_from({"at": Vector3(-34, 27, 42), "to": Vector3(2, 3, -6), "fov": 42.0})
		await picture("whole_%d_a" % n)
		sim.state.story.ended["5"] = 1.0
		main.growth.begin()
		await until(func() -> bool: return main.growth._sinks < 0.0 and main.home.ground._comes.is_empty(), "it is whole", 40.0)
		await wait(2.0)
		await picture("whole_%d_b" % n)
