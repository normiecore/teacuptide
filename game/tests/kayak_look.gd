extends "res://tests/pastime_kit.gd"
## Pictures of the ride up and the way down the river. Not a test.
## godot --path game -s res://tests/kayak_look.gd -- FOLDER


func shot(what: String) -> void:
	var speed := Engine.time_scale
	Engine.time_scale = 1.0
	RenderingServer.render_loop_enabled = true
	await wait(0.15)
	await picture(what)
	var info := RenderingServer.get_rendering_info
	print("%s: %d draws, %d triangles" % [what, info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = speed


func play() -> void:
	light(OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day")
	main.weather.want = "clear"
	for id: String in ["wombat", "platypus", "water_dragon", "kookaburra"]:
		Wildlife.meet(sim, id, 0, main.clock.now())
	await stand_on("river_mouth")
	await wait(0.5)
	var k: Pastime = pastime("kayak")
	var pool: Shore = k._part()
	main.walker.enter(pool.spot("rope") + Vector2i(1, 0), main.shore.at, main.shore.can_walk)
	await until(func() -> bool: return sim.here() == "green_pool", "at the pool")
	await wait(1.5)
	await shot("0_post")
	for i in 3:
		Named.do(sim, "monty", "rope", 0.0)
	await wait(1.0)
	k.start()
	await wait(1.5)
	await shot("1_basket")
	k._go_up()
	for i in 3:
		await wait(5.0 if i else 2.5)
		await shot("2_up%d" % i)
	await until(func() -> bool: return k.stage == k.LANDING, "up there", 30.0)
	await wait(1.6)
	await shot("3_landing")
	k._push_off()
	if OS.has_environment("FROM"):  # Only the end of it: FROM=70 begins 70 m down.
		await wait(0.5)
		k.boat.put(float(OS.get_environment("FROM")), River.clear(float(OS.get_environment("FROM"))))
	await wait(1.2)
	Engine.time_scale = 3.0
	var t := 0.0
	var stops := [4.0, 14.0, 26.0, 47.0, 57.0, 61.0, 82.0, 92.0, 104.0, 106.0, 120.0, 131.0, 135.5]
	var next := 0
	while stops[next] < k.boat.s:
		next += 1
	while k.stage == k.RUN:
		await process_frame
		t += root.get_process_delta_time()
		if next < stops.size() and k.boat.s > stops[next]:
			await shot("4_run%02d" % next)
			next += 1
	print("the run took %.1f s" % t)
	Engine.time_scale = 1.0
	await wait(0.3)
	await shot("5_fall")
	await until(func() -> bool: return k.stage == k.POOL, "in the pool", 10.0)
	await shot("6_splash")
	await wait(1.2)
	await shot("6_after")
	Engine.time_scale = 3.0
	await wait(6.0)
	Engine.time_scale = 1.0
	await shot("7_bank")
	k.leave()
	await wait(1.5)
	await shot("8_back")
