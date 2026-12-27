extends "res://tests/shot.gd"
## Pictures of things that have two prices (core/either.gd), each beside itself made the other way, and of the button that
## changes the price. Same command as shot.gd, with OUT_FOLDER and any of: both others cloth cloth2 planks planks2 make candles short coat


func _set_up(main: Node, shot: String) -> void:
	furnish(main)
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.bag.stored_items = []
	for id: String in main.content.objects:
		if not Either.second(main.content, id).is_empty():
			sim.state.get_or_add("patterns_utc", {})[id] = now
	sim.state.bag.materials = {"driftwood": 60, "stone": 60, "fibre": 60, "sandstone": 60, "glass": 60, "copper": 60, "shells": 60, "reeds": 60, "wax": 60, "planks": 60, "bricks": 60, "rope": 60, "cloth": 60}
	sim.state.cloth = ["sea_spinach", "white", "moonflower"]
	var y := 0
	if shot in ["both", "others", "cloth", "cloth2", "planks", "planks2"]:
		var x := 0
		for id: String in (["armchair", "floor_cushion", "hanging_chair", "picnic_blanket", "flag", "tarp_shelter", "stove", "fire_ring"] if shot == "cloth2" else FurnitureModels.OF_PLANKS.slice(0, 11) if shot == "planks" else FurnitureModels.OF_PLANKS.slice(11) if shot == "planks2" else ["bed", "sofa", "deck_chair", "parasol", "kite", "hammock", "bunting"] if shot == "cloth" else ["low_wall", "steps", "stone_lantern", "stone_planter", "bread_oven"] if shot == "both" else ["shell_lamp", "candle_jars", "spark_jar", "bottle_tree", "weathervane", "harbour_lamp", "shell_chime", "shell_mobile"]):
			for other: bool in [false, true]:
				if other:
					sim.state.either = {id: true}
				sim.make(id)
				var done := false
				for t: Vector2i in sim.tiles_of("terrace_1"):
					if not done and not sim.place_stored(id, t, 0, now).is_empty():
						done = true
				if not done:
					print("no room for ", id)
				sim.state.bag.stored_items = []
	elif shot == "coat":  # The sewing basket, with what each layer could be of (core/tailoring.gd).
		sim.state.patterns_utc.winter_coat = now
		sim.state.bag.materials.clay = 60
		sim.state.bag.stored_items = [{"id": "knitting_basket", "from_place": "long_sand", "skin": null}]
		main.dressing.open_clothes()
		await create_timer(0.6).timeout
		main.satchel._chosen = "sew:winter_coat"
		main.satchel.fill()
		main.hud.cloth.slide = maxf(0.0, main.hud.cloth.chosen - 1.5) * main.hud.cloth.each()
	else:
		if shot == "short":
			sim.state.bag.materials = {"sandstone": 1, "stone": 1}
		main.satchel.open()
		await create_timer(0.6).timeout
		main.satchel.mode = "making"
		main.satchel.pocket = main.satchel._pocket_of("candle_jars" if shot == "candles" else "low_wall")
		main.satchel._chosen = "made:candle_jars" if shot == "candles" else "made:low_wall"
		main.satchel.fill()
		if shot in ["make", "candles"]:
			main.satchel._do_more("either")
		else:
			main.satchel._do()
	main.home.refresh()
	main._approach = 0.0
