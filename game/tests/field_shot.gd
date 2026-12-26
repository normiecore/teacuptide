extends "res://tests/shot.gd"
## Pictures of the fields, and what they cost to draw. OUT_FOLDER then any of long_sand, dunes or grass_shoulder with
## _bare, _half or _full, such as dunes_full. HIGH=1 looks down on the whole of it.

const DRY := {"long_sand": ["pigface", "sea_daisy", "sea_spinach", "beach_glory"], "dunes": ["taro", "ginger", "nest_fern", "moonflower"], "grass_shoulder": ["silver_grass", "paper_daisy", "coast_rosemary", "finger_lime"]}
const STAND := {"long_sand": Vector2i(22, 7), "dunes": Vector2i(7, -4), "grass_shoulder": Vector2i(22, 7)}


func _set_up(main: Node, shot: String) -> void:
	var how := shot.get_slice("_", shot.get_slice_count("_") - 1)
	if how not in ["bare", "half", "full"]:
		await super._set_up(main, shot)
		return
	var place := shot.trim_suffix("_" + how)
	var landing: String = main.content.landing_of(place)
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	furnish(main)
	sim.state.fields = {"plough": how != "bare", "at": {}}
	Revive.ensure(sim, "dunes")
	if how != "bare":
		if place == "dunes":
			sim.state.revive.dunes.step = 3 if how == "full" else 2
			if how == "full":
				Fields.let_in(sim, now)
		while Fields.plough(sim, place) >= 0:
			if how == "half" and Fields.rows(sim, place) >= Fields.ROWS[place].size() - 1:
				break
		for b: String in Fields.ploughed(sim, place):
			var id: String = DRY[place][(Fields.row_of(b) + (1 if how == "full" and int(b.get_slice("_", 1)) > 2 else 0)) % 4]
			sim.state.bag.seeds[id] = 1
			if how == "half" and int(b.get_slice("_", 1)) == 4:
				continue
			Fields.put_in(sim, place, b, "seed", id, now - (90000.0 * 4 if how == "full" or Fields.row_of(b) == 0 else 3.0 * 3600.0))
	await super._set_up(main, {"long_sand": "beach", "river_mouth": "river", "grass_shoulder": "grass"}[landing] + "_ashore_day")
	if place != landing:
		sim.state.places[place].visits = 1
	main.walker.enter(STAND[place], main.shore.at, main.shore.can_walk)
	if place != landing:
		sim.walk_in(now)
	main.hud.hush()
	main.nipper.body.hide()
	if OS.has_environment("HIGH"):
		main.hud.hide()
		var f: Field = main.field.view(place)
		var mid := Vector3.ZERO
		for t: Array in Fields.TILES[place]:
			mid += f.part.at(Vector2i(t[0], t[1]) + (Shore.ORIGIN.dunes if place == "dunes" else Vector2i.ZERO)) / Fields.TILES[place].size()
		mid = f.part.to_global(mid)
		var cam: Camera3D = main.view
		RenderingServer.frame_pre_draw.connect(func() -> void:
			cam.fov = 38.0
			cam.global_position = mid + f.part.global_basis * Vector3(0, 8.5, 12.0)
			cam.look_at(mid))
