extends "res://tests/shot.gd"
## Pictures of the small crabs who water, bring things home and help at the saw, as they really do it. Run as shot.gd is, with any of: offer,
## boots, watch, pour, row, small, wood, page, sawing, saw_offer, corner.

var main: Node


func _initialize() -> void:
	seed(7)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://crab_help_shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	furnish(main)
	await create_timer(0.5).timeout
	main.set_mode(main.Mode.HOME)
	main._page = 0.0
	main.cover.visible = false
	main.light_override = "day"
	for shot: String in OS.get_cmdline_user_args().slice(1):
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		await call(shot)
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], shot])
		print("%s: %d draws, %dk triangles" % [shot, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
	quit()


func with(kinds: Dictionary, n: int, ages := ["little", "grown", "grand"]) -> Array:
	var rules: Crabs = main.sim.crabs
	var now: float = main.clock.now()
	main.crabs.helping.stop()
	rules.data.mine.clear()
	main.crabs.at_home.show_these([], Vector2i(3, 4))
	load("res://tests/crab_film.gd").fill(main, kinds.keys(), ages)
	for c: Dictionary in rules.mine():
		c.shared = 12
		c.skill = kinds[c.kind].duplicate()
	var sim: Sim = main.sim
	sim.state.home.plants = []
	for i: Dictionary in sim.state.home.items.duplicate():
		if i.id in ["path", "flat_stone", "pot"]:
			sim.state.home.items.erase(i)
	var what := ["taro", "sea_spinach", "taro", "taro", "sea_spinach", "taro"]
	for i in n:
		sim.state.bag.seeds[what[i]] = 1
		var plant := sim.plant_seed(what[i], Vector2i(i, 4), now - 60.0)
		plant.merge({"stage": 1, "stage_ready_utc": now + 9000.0, "cared_this_stage": false}, true)
	rules.data.erase("watered_utc")
	rules.data.brought_utc = now
	main.home.refresh()
	main.crabs.helping._asked = -INF
	main.crabs.helping._rest = 0.0
	main.view.zoom = 0.5
	main.hud.close()
	main.hud.hush()
	main.walker.enter(Vector2i(2, 5), main.home.tile_middle, main.open_at_home)
	main.person.action = ""
	main.nipper.body.position = Vector3(0, -50, 0)
	return rules.mine()


func until(what: Callable, seconds := 60.0) -> void:
	var left := seconds
	while left > 0.0 and not what.call():
		await process_frame
		left -= 1.0 / 15.0


func work() -> CrabHelping.Work:
	return main.crabs.helping.works[0] if not main.crabs.helping.works.is_empty() else null


func there(part: String, t := 1.6) -> void:
	await until(func() -> bool: return work() != null and work().part == part and work().t > t and CrabHelping._is_there(work().p))
	if work() == null or work().part != part:
		print("nobody does ", part)


func offer() -> void:
	with({"mudpie": {}}, 1)
	await there("offers", 4.0)


func boots() -> void:
	await offer()
	main.crabs.pet(work().p)
	await there("boots", 1.0)


func pour() -> void:
	with({"moss": {"water": 4}}, 4)
	await there("pours", 1.2)


func row() -> void:
	with({"moss": {"water": 20}, "teacup": {"water": 5}, "biscuit": {}}, 6)
	await there("pours", 1.2)


func watch() -> void:
	with({"pebble": {}}, 4)
	main.chores.tend(main.sim.state.home.plants[1], "water")
	await until(func() -> bool: return main.sim.crabs.mine()[0].skill.has("seen"))
	main.chores.tend(main.sim.state.home.plants[2], "water")
	await until(func() -> bool: return main.person.action == "water")
	await create_timer(0.6).timeout


func small() -> void:
	with({"biscuit": {"bring": 1}}, 0)
	main.sim.state.bag.material_sources.shells = "long_sand"
	main.sim.crabs.data.erase("brought_utc")
	await there("holds_up", 1.0)


func wood() -> void:
	with({"teacup": {"bring": 20}}, 0, ["grown"])
	main.sim.state.bag.materials.driftwood = 1
	main.sim.crabs.data.erase("brought_utc")
	await there("holds_up", 1.0)


func page() -> void:
	with({"teacup": {"bring": 5, "water": 9}}, 0, ["grown"])
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(int(main.sim.crabs.mine()[0].uid))
	await create_timer(1.0).timeout


## A load in the saw beside them.
func _loaded() -> void:
	var sim: Sim = main.sim
	sim.state.bag.stored_items.append({"id": "saw_bench", "from_place": "", "skin": null})
	var bench := {}
	for x: int in [4, 3, 2, 1]:
		if bench.is_empty():
			bench = sim.place_stored("saw_bench", Vector2i(x, 5), 0, main.clock.now())
	sim.state.bag.materials.driftwood = 12
	Refine.fill(sim, bench, 1, main.clock.now())
	sim.crabs.data.erase("sawn_utc")
	main.home.refresh()


func sawing() -> void:
	with({"reed": {"saw": 5}}, 0, ["grown"])
	_loaded()
	await _near("saws", 1.5)


func saw_offer() -> void:
	with({"reed": {}}, 0, ["grown"])
	_loaded()
	await _near("by_the_saw", 3.0)


## Five of them with no nook: where they keep to.
func corner() -> void:
	with({"reed": {}, "moss": {}, "biscuit": {}, "teacup": {}, "button": {}}, 4)
	main.crabs.helping._rest = INF
	await create_timer(25.0).timeout
	print(main.crabs.at_home._corner)


func _near(part: String, t: float) -> void:
	main.walker.enter(Vector2i(2, 5), main.home.tile_middle, main.open_at_home)
	main.view.zoom = 0.5
	await until(func() -> bool: return main.crabs.helping._begin_sawing(main.crabs.helping._free()), 600.0)  # Before the person sits down.
	await there(part, t)
