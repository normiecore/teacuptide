extends "res://tests/home_base.gd"
## The tiled table, the captain's chest and the canopy bed standing in the garden among other things, for looking at:
##   ... --rendering-method mobile --resolution 390x844 -s res://tests/inlay_shot.gd -- FOLDER


func play() -> void:
	sim.state.bag.stored_items = []
	var table := put("tiled_table", Vector2i(1, 4))
	table.parts = [["white", ""], ["blue_glory", ""], ["wattle", ""], ["sky_daisy", ""]].map(func(g: Array) -> Dictionary: return {"id": "clay_tile", "look": Pottery.tidy({"rings": Pottery.form("tiles"), "glaze": g[0]})})
	put("dining_chair", Vector2i(1, 5), 2)
	put("dining_chair", Vector2i(2, 5), 2)
	var chest := put("captains_chest", Vector2i(3, 2))
	chest.parts = [{"id": "ship_compass"}]
	var bed := put("canopy_bed", Vector2i(0, 1))
	bed.look = {"stripes": ["sky_daisy", "white"]}
	bed.parts = [{"id": "patchwork", "sewn": SewingModels.SAMPLE}]
	var laid := put("patchwork", Vector2i(3, 0))
	laid.sewn = SewingModels.SAMPLE
	main.home.refresh()
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.view.pinch(0.75)
	for light: String in ["day", "dusk"]:
		main.light_override = light
		await wait(3.0)
		main.hud.hush()
		await picture("inlay_" + light)
		print(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
