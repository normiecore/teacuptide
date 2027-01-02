extends SceneTree
## Takes pictures of the game in chosen states, for looking at during development.
## xvfb-run godot --path game --rendering-driver opengl3 -s res://tests/shot.gd -- OUT_FOLDER NAME...


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	Content.early = Places.ALL
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	if OS.has_environment("TEXT"):  # Larger words, such as 1.45.
		main._on_settings("text")
		main.hud.close()
		main.sim.state.options.text = float(OS.get_environment("TEXT"))
		main.apply_wishes()
	print("ready after %d ms" % Time.get_ticks_msec())
	for shot: String in args.slice(1):
		await _set_up(main, shot)
		for i in 6 if shot.begins_with("claw") else int(OS.get_environment("SETTLE") if OS.has_environment("SETTLE") else "60"):
			await process_frame
		var began := Time.get_ticks_usec()
		for i in 10:
			await process_frame
		var each := (Time.get_ticks_usec() - began) / 10000.0
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], shot])
		print("%s: %.0f ms, %d draws, %dk triangles" % [shot, each, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
	quit()


static func furnish(main: Node) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	if sim.seen("water"):
		return
	sim.state.home.items = []
	Wardrobe.ensure(sim, now)
	sim.state.home.plants.resize(1)
	for step: String in ["water", "shore", "made", "planted", "met", "nudged", "turned", "sky", "nipper", "asked_you", "packed"]:
		sim.mark_seen(step)
	sim.state.crab.name = "Biscuit"
	main._approach = 0.0
	sim.care(sim.state.home.plants[0], now - 200)
	sim.state.bag.materials = {"driftwood": 60, "stone": 60, "fibre": 60}
	var layout := [["tarp_shelter", 0, 0, 0], ["washing_line", 3, 0, 0], ["lantern", 2, 2, 0], ["bench", 3, 3, 0], ["water_bowl", 5, 2, 0], ["rug", 3, 1, 0],
		["table", 4, 1, 0], ["pot", 0, 5, 0], ["flat_stone", 2, 5, 0], ["path", 5, 5, 0], ["path", 5, 4, 0], ["path", 4, 4, 0], ["sewing_basket", 5, 1, 0], ["fire_ring", 1, 3, 0]]
	for l: Array in layout:
		if sim.stored_count(l[0]) == 0:
			sim.make(l[0])
		sim.place_stored(l[0], Vector2i(l[1], l[2]), l[3], now)
	for p: Array in [["moonflower", 0, 3], ["moonflower", 1, 5], ["taro", 0, 5], ["taro", 1, 2], ["sea_spinach", 0, 4], ["sea_spinach", 1, 4], ["pigface", 3, 5]]:
		sim.state.bag.seeds[p[0]] = 1
		sim.plant_seed(p[0], Vector2i(p[1], p[2]), now - 400000)
	sim.state.creatures = {"crablets": {"step": "settled", "since_utc": now, "home_uid": null}, "tree_frog": {"step": "settled", "since_utc": now, "home_uid": null},
		"hawk_moths": {"step": "settled", "since_utc": now, "home_uid": null}}
	preload("res://tests/homes.gd").know_the_four(sim.state)
	sim.state.visit.creature_stepped = true
	sim.tick(now)
	main.nipper.body.visible = true


## Somebody who has been to most places, finished a few things and left others.
static func half_way(main: Node) -> void:
	furnish(main)
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	for place: String in ["long_sand", "river_mouth", "green_pool", "sounding_caves", "washing_cove"]:
		sim.state.places.get_or_add(place, {"spots": [], "visits": 0, "refills_utc": now + 9000.0}).visits = 2
	for step: String in ["picked", "hut_open", "hut", "told:hut", "boathouse_open", "hook"]:
		sim.mark_seen(step)
	sim.state.visit.number = 6
	sim.state.crab.gifts = 3
	sim.state.people = {"bartle": {"talks": 3}, "nell": {"talks": 2}}
	sim.state.choices = {"c_lamp": "lit", "c_boat": "leave"}
	sim.state.secrets = ["s_teapot", "s_steps"]
	Favours.of(sim).asked = {"f_line": now - 9000.0, "f_sandwich": now - 90000.0}
	Favours.of(sim).done = {"f_sandwich": now - 4000.0}


func _set_up(main: Node, shot: String) -> void:
	var parts := shot.split("_")
	if main.postcards.is_open():
		main.postcards.close()
	main.light_override = parts[-1] if parts[-1] in ["dawn", "day", "dusk", "night"] else "day"
	main.hud.close()
	if parts[0] == "wake":
		return
	main.cover.visible = false
	main.crabs.close_book()
	if parts[0] in ["testing", "runs"]:
		main.open_testing()
		if parts[0] == "runs":
			main.gauge.data = {"version": main.version_text(), "played": 1260.0, "heat": [900.0, 360.0, 0.0, 0.0], "less_sharp": 0.0, "battery_from": [0.82, 0.0], "asked": true,
				"places": {"home": [36000, 601.0, 12, 0.061], "long_sand": [14800, 249.0, 30, 0.11], "seat": [9000, 151.0, 2, 0.04]}}
			main.gauge.phone = {"heat": 1, "saving": false, "battery": 0.76, "charging": false, "model": "iPhone16,1", "system": "20.1"}
			main._on_settings("runs")
		return
	if parts[0] == "note":  # The guide at the top left: "note_day", "note_open_day", "note_tucked_night", "note_more_day" for one that counts.
		furnish(main)
		main.home.refresh()
		main.home.show_animals()
		main.set_mode(main.Mode.HOME)
		main.hud.note.tucked = "tucked" in parts
		await create_timer(2.5).timeout
		main.hud.hush()
		if "more" in parts:
			main.nipper.choose(main.nipper._key(main.nipper._all.filter(func(i: Dictionary) -> bool: return int(i.need) > 0)[0]))
			main.hud.hush()
			await create_timer(1.5).timeout
		if "open" in parts:
			main.nipper.touched_line()
			if "early" in parts:
				await create_timer(0.09).timeout
		return
	if parts[0] == "signs":  # Every round button, large, and at the size they are used.
		var sheet := Control.new()
		var back := ColorRect.new()
		back.color = Cloth.DYE
		back.size = Vector2(390, 844)
		sheet.add_child(back)
		var on := Control.new()
		sheet.add_child(on)
		on.draw.connect(func() -> void:
			for i in SignModels.KINDS.size() + 1:
				var kind: String = (SignModels.KINDS + ["mind"])[i]
				Glyphs.button(on, kind, Vector2(75 + i % 3 * 120, 80 + i / 3 * 120), 50.0)
				Glyphs.button(on, kind, Vector2(25 + i * 34, 600), 16.0)
				Glyphs.button(on, kind, Vector2(40 + i % 6 * 60, 680 + i / 6 * 60), 20.0))
		main.hud.add_over(sheet)
		return
	if parts[0] == "known":  # Everybody who has been met: "known_day", "known_one_day" for one of them, "known_told_day" for all he has told, "known_satchel_day" for the way in, "known_large_day" with the largest words.
		half_way(main)
		var sim: Sim = main.sim
		sim.state.people.merge({"olive": {"talks": 1}, "baker": {"talks": 2}, "ines": {"talks": 1}})
		Named.of(sim).button = Named.NEW.duplicate(true)
		Named.of(sim).button.told.met = main.clock.now()
		for who: String in Residents.LINE:
			Named.of(sim)[who] = Named.NEW.duplicate(true)
			Named.of(sim)[who].told.met = main.clock.now()
		sim.state.creatures.crablets = {"step": "settled", "since_utc": main.clock.now() - 9.0 * 86400.0, "home_uid": null}
		main.home.refresh()
		main.home.show_animals()
		main.set_mode(main.Mode.HOME)
		if "satchel" in parts:
			main.satchel.open()
			return
		for id: String in Tides.all():
			sim.state.tides.last_utc[id] = main.clock.now()
			break
		Wildlife.meet(sim, "quokka", 0, main.clock.now())
		sim.state.get_or_add("options", {}).text = Paper.SIZES[-1] if "large" in parts else 1.0
		main.apply_wishes()
		main.known.open_page()
		if "told" in parts:
			main.known.page.show_told(Known.all(sim, main.words)[0])
		if "one" in parts:
			main.known.page.show_one(Known.all(sim, main.words)[-1 if "animal" in parts else 0])
		return
	if parts[0] == "mind":  # Everything there is to do: "mind_day", "mind_animal_day", "mind_story_day" with steps out, "mind_done_day".
		half_way(main)
		main.home.refresh()
		main.set_mode(main.Mode.HOME)
		if "satchel" in parts:
			main.satchel.open()
			return
		main.hopes.open_page()
		main.hopes.page._unrolled = "animal_penguin" if "animal" in parts else ("landing" if "story" in parts else "")
		main.hopes.page._lay("done" in parts)
		if "animal" in parts:
			main.hopes.page._scroll_to(700)
		return
	if parts[0] in ["settings", "credits"]:
		if parts[0] == "settings":
			furnish(main)
			main.home.refresh()
			main.set_mode(main.Mode.HOME)
		main.open_settings()
		if parts[0] == "credits":
			var began := Time.get_ticks_msec()
			main._on_settings("credits")
			await process_frame
			await process_frame
			print("credits opened in %d ms" % (Time.get_ticks_msec() - began))
		return
	if parts[0] == "first":
		sim_first(main)
		await create_timer(2.5).timeout
		if "nipper" in parts:
			main.view.zoom = 0.34
			main.nipper._place(Vector2i(1, 4))
			main.nipper._move_in = 9.0
			main.walker.enter(Vector2i(2, 4), main.home.tile_middle, main.open_at_home)
			main.person.rotation.y = -0.4
			main.nipper.say("Shells don't lie in a ring by themselves.")
		return
	furnish(main)
	main.home.refresh()
	main.home.show_animals()
	main.hands.cancel()
	main.travel.leave()
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	main.person.action = ""
	if "forest" in parts:  # What comes from the Green Pool, at home.
		var now: float = main.clock.now()
		for uid: int in main.sim.state.home.plants.map(func(p: Dictionary) -> int: return int(p.uid)):
			var plant: Dictionary = main.sim.by_uid(uid)
			var to: String = {"moonflower": "banana", "taro": "nest_fern", "sea_spinach": "ginger"}.get(plant.id, plant.id)
			plant.id = to
		main.sim.make("flat_stone")
		main.sim.place_stored("flat_stone", Vector2i(4, 3) if main.sim.can_place("flat_stone", Vector2i(4, 3), 0) else Vector2i(5, 3), 0, now)
		main.sim.state.creatures = {"water_dragon": {"step": "settled", "since_utc": now, "home_uid": null}, "flying_fox": {"step": "settled", "since_utc": now, "home_uid": null}}
		main.home.refresh()
		main.home.show_animals()
	if "grown" in parts and not Shell.is_second(main.sim.state):
		main.sim.state.shell.nth = 2
		main.sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"] + Grown.GROUND + Grown.LATER
		main._build_home()
		main.home.refresh()
	main.hud.labels_on = "names" in parts  # "beach_names_ashore_day".
	if "land" in parts and Land.map(main.sim).is_empty():
		lay_all(main)
	# Choices and finds, named in the shot: "caves_push_ashore", "grass_found_ashore".
	main.sim.state.choices = {}
	main.sim.state.secrets = []
	for c: Array in [["clear", "c_garden"], ["wild", "c_garden"], ["push", "c_stone"], ["keep", "c_stone"], ["leave", "c_boat"], ["move", "c_boat"]]:
		if c[0] in parts:
			main.sim.state.choices[c[1]] = c[0]
	if "found" in parts or main.sim.state.choices.has("c_garden"):
		main.sim.state.secrets = ["s_old_shell", "s_marks", "s_sock"]
	if parts[0] in ["beach", "dunes", "middle", "burrows", "river", "cove", "hill", "pool", "hook", "grass", "caves", "bay"]:
		main.sim.state.crab.place = {"grass": "grass_shoulder", "caves": "sounding_caves", "beach": "long_sand", "dunes": "long_sand", "middle": "long_sand", "burrows": "grass_shoulder", "river": "river_mouth", "cove": "washing_cove", "hill": "washing_cove", "pool": "river_mouth", "hook": "river_mouth", "bay": "bay"}[parts[0]]
		main.sim.state.crab.whims = {}
		main.sim._choose_heading(main.clock.now())
		var pose: Array = main.crab_pose()
		main.crab.jump_to(pose[0], pose[1])
	for p: String in parts:  # who-baker is on the beach, aboard-baker sits on the crab, home-baker has come home.
		if p.begins_with("who-"):
			Folk.of(main.sim).about[main.sim.state.crab.place] = [p.substr(4)] + Folk.of(main.sim).about.get(main.sim.state.crab.place, [])
		elif p.begins_with("aboard-"):
			Folk.board(main.sim, Folk.rides().keys().filter(func(id: String) -> bool: return Folk.rides()[id].who == p.substr(7))[0])
		elif p.begins_with("home-"):
			Favours.tell(main.sim, Folk.about(p.substr(5)).home, main.clock.now())
	main.islanders.refresh()
	if "berg" in parts:
		Berg.arrive(main.sim, main.clock.now())
		main.chill.place()
	if "warm" in parts:
		Wardrobe.wear(main.sim, int(Wardrobe.sew(main.sim, "patchwork_jacket", 0.0).uid), 1.0)
		Wardrobe.wear(main.sim, int(Wardrobe.sew(main.sim, "woolly_hat", 0.0).uid), 1.0)
		main.dressing.refresh()
	for i in 3:
		await process_frame
	if "letters" in parts:  # The gate on the hill stands open.
		main.sim.mark_seen(Hill.TAKEN)
		if "full" in parts:  # Everybody who has come home, and somebody up from below: "hill_full_ashore_x8y-19_day".
			for told: String in ["f_nine_doors", "m_edie_roof", "m_gus_slates", "r_maud"]:
				Favours.tell(main.sim, told, 1.0)
			Folk.landed(main.sim)
	if "ashore" in parts:
		main.ashore.go_down()
		await _until(func() -> bool: return main.mode == main.Mode.SHORE)
		if "mid" in parts:
			main.walker.enter(Vector2i(7, 8), main.shore.at, main.shore.can_walk)
		if "berg" in parts:
			main.walker.enter(Vector2i(-2, 14), main.shore.at, main.shore.can_walk)
			if "warm" in parts:
				main.chill.place()
				main.chill._visit_seal()
				await create_timer(5.0).timeout
		for p: String in parts:  # x7y8 stands on that tile.
			if p.begins_with("x") and "y" in p:
				main.walker.enter(Vector2i(p.substr(1).split("y")[0].to_int(), p.split("y")[1].to_int()), main.shore.at, main.shore.can_walk)
				await create_timer(1.6).timeout
				main.hud.hush()
	if parts[0] == "bay" and "ashore" not in parts:  # bay_far_day is from home at Long Sand, bay_trip50_day half way there, bay_back50_day half way back. With "seat" from between the eyes.
		for i in 3:
			Named.tell(main.sim, "nettle", main.clock.now(), "", Named.chapters("nettle")[i])
		for p: String in parts:
			if p == "far" or p.begins_with("trip"):
				main.sim.state.crab.place = Bay.FROM
			if p.begins_with("trip") or p.begins_with("back"):
				main.sim.state.crab.merge({"next_place": Bay.PLACE if p.begins_with("trip") else Bay.FROM, "state": "walking", "walk_started_utc": main.clock.now()}, true)
				main.sim.state.crab.walk_started_utc -= CrabWalk.walk_seconds(main.sim) * p.to_int() / 100.0
		var at: Array = main.crab_pose()
		main.crab.jump_to(at[0], at[1])
		if "seat" in parts and "far" in parts:
			main.travel.go_and_show(Bay.PLACE)
			await create_timer(4.0).timeout
		elif "seat" in parts:
			main.travel.go()
			await create_timer(6.0).timeout
			main.view.turn = main.travel.bearing(Bay.PLACE if "back" not in shot else Bay.FROM)
	if parts[0] == "bay" and "ashore" in parts:  # bay_ashore_see3_day has the home on the third shell. bay_ashore_ask3_day asks about it.
		await _until(func() -> bool: return main.bank_shells.all_there() and main.ashore.is_dressed())
		for p: String in parts:
			if p.begins_with("see"):
				await main.bank_shells.show_home(p.to_int())
			elif p.begins_with("ask"):
				main.bank_shells.ask(p.to_int())
			elif p.begins_with("grown"):  # bay_ashore_grown6_day is the sixth in its second size, with the grass that it had.
				main.sim.state.bag.seeds.merge({"ginger": 9, "banksia": 9}, true)
				for x in 5:
					Raising.plant(main.sim, p.to_int(), Vector2i(x, x), "seed", ["ginger", "banksia"][x % 2], main.clock.now() - 8640000.0)
				main.sim.state.story = {"began": {}, "ended": {"2": 0.0}}
				Story.on = true
				await _until(main.bank_shells.on)
				Story.on = false
				await create_timer(1.0).timeout
			elif p.begins_with("grass"):  # bay_ashore_grass6x20_day: twenty hours after the first was planted.
				main.sim.state.bag.seeds.merge({"ginger": 9, "banksia": 9}, true)
				var n := int(p.trim_prefix("grass").get_slice("x", 0))
				Raising.plant(main.sim, n, Vector2i(1, 1), "seed", "ginger", main.clock.now() - 3600.0 * int(p.get_slice("x", 1)))
				Raising.plant(main.sim, n, Vector2i(5, 4), "seed", "banksia", main.clock.now() - 3600.0)
				main.bank_shells.show_plants(n)
				main.pastimes.named("raise").climb(n)
			elif p.begins_with("left"):  # bay_ashore_left5_day: a full home moved from the fifth onto the third. left2 had today's larger one.
				var from := p.trim_prefix("left").to_int()
				Moving._across(main.sim, main.clock.now(), from, 0)
				main.sim.state.shell.paint = ["rust", "slate"]
				Raising.park(main.sim, main.clock.now())
				Moving._across(main.sim, main.clock.now(), 3, 0)
				main.bank_shells.anew()
				await _until(main.bank_shells.in_sight)
				await create_timer(2.0).timeout
				for n: int in main.bank_shells.shells:
					var body: MeshInstance3D = main.bank_shells.shells[n].body
					var box := Bay.landing().affine_inverse() * body.global_transform * body.get_aabb()
					print("PLACE box ", n, " x ", snappedf(box.position.x, 0.1), " to ", snappedf(box.end.x, 0.1), " z ", snappedf(box.position.z, 0.1), " to ", snappedf(box.end.z, 0.1))
				if from != 2:
					main.pastimes.named("raise").climb(from)
				print("PLACE left ", Raising.plants(main.sim, from).size(), " of ", main.sim.state.home.plants.size())
			elif p.begins_with("busy"):  # bay_ashore_busy5_day: a planted one with whoever comes for that.
				main.sim.state.bag.seeds.merge({"paper_daisy": 9, "banksia": 9, "sea_daisy": 9, "coast_rosemary": 9}, true)
				for id: String in ["lorikeet", "fairy_wren", "galah", "butterfly"]:
					Wildlife.meet(main.sim, id, 0, main.clock.now())
				for x in 4:
					for y in 3:
						Raising.plant(main.sim, p.to_int(), Vector2i(x + 1, y + int(y > 0)), "seed", ["paper_daisy", "banksia", "sea_daisy", "coast_rosemary"][(x + y) % 4], main.clock.now() - 8640000.0)
				main.bank_shells.show_plants(p.to_int())
				main.pastimes.named("raise").climb(p.to_int())
				await create_timer(3.0).timeout
				print("PLACE visitors ", main.bank_shells.visitors.about.ones.map(func(o: Critters.One) -> String: return o.id))
			elif p.begins_with("up"):  # bay_ashore_up5_day is on top of the fifth, with a few things planted.
				for i in 7:
					var id: String = ["pigface", "banksia", "pigface", "ginger", "pigface", "taro", "banksia"][i]
					main.sim.state.bag.seeds[id] = 5
					Raising.plant(main.sim, p.to_int(), Vector2i([0, 1, 1, 4, 5, 4, 0][i], [0, 1, 4, 1, 3, 4, 3][i]), "seed", id, main.clock.now() - 86400.0 * i)
				main.bank_shells.show_plants(p.to_int())
				main.pastimes.named("raise").climb(p.to_int())
	if parts[0] == "tow":  # tow_50_day is half-way to Long Sand with the shell from the bay behind the crab. tow_100_day: it lies there.
		main.sim.state.bag.seeds.merge({"sea_daisy": 9, "banksia": 9}, true)
		main.sim.state.bay.size = 4
		for x in 5:
			Raising.plant(main.sim, 6, Vector2i(x, x), "seed", ["sea_daisy", "banksia"][x % 2], main.clock.now() - 8640000.0)
		main.sim.state.bay.towed = true
		var c: Dictionary = main.sim.state.crab
		c.place = "bay" if parts[1] != "100" else "long_sand"
		c.next_place = "long_sand" if parts[1] != "100" else "river_mouth"
		if parts[1] != "100":
			c.state = "walking"
			c.walk_started_utc = main.clock.now() - CrabWalk.walk_seconds(main.sim) * parts[1].to_int() / 100.0
		var at: Array = main.crab_pose()
		main.crab.jump_to(at[0], at[1])
		main.view.turn = float(parts[3]) if parts.size() > 3 and parts[3].is_valid_float() else 2.6
		main.view.cut()
		await create_timer(2.0).timeout
		if parts.size() > 3 and parts[3] == "out":  # From a gull's place.
			main.set_process(false)
			main.view.set_process(false)
			var middle: Vector3 = main.crab.global_position - main.crab.global_basis.z.normalized() * 15.0
			main.view.fov = 50.0
			main.view.look_at_from_position(middle + main.crab.global_basis.x.normalized() * (float(parts[4]) if parts.size() > 4 else 75.0) + Vector3(0, 26, 0), middle + Vector3(0, 6, 0))
			await create_timer(1.0).timeout
	match parts[0]:
		"built", "indoors", "garden", "third":
			_build(main, parts)
			if parts[0] == "indoors":
				var house: Dictionary = main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == ("cottage" if "cottage" in parts else "hut"))[0]
				main.walker.enter(Sim.tile_of(house) + Vector2i(1, 3), main.home.tile_middle, main.open_at_home)
				main.stories.go_in(house)
				await create_timer(1.2).timeout
		"pool":
			if "shell" in parts:
				main.sim.crabs.data.waiting.green_pool = {"kind": "", "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
				main.sim.crabs.data.waiting.green_pool.kind = main.sim.crabs.kinds.keys().filter(func(id: String) -> bool: return "green_pool" in main.sim.crabs.kinds[id].where)[0]
			main.ashore.go_down()
			await _until(func() -> bool: return main.mode == main.Mode.SHORE)
			if "steps" in parts:
				main.sim.find_secret("s_steps", main.clock.now())
				main.ashore.dress()
			main.walker.enter({"near": Vector2i(6, -4), "bank": Vector2i(3, -7), "fern": Vector2i(3, -6), "way": Vector2i(4, -2), "stone": Vector2i(11, -5)}.get(parts[1], Vector2i(7, -4)), main.shore.at, main.shore.can_walk)
			await process_frame
			await process_frame
			main.hud.hush()
			if "rain" in parts:
				main.shore.inland.start_rain()
				await create_timer(9.0).timeout
		"dunes":  # dunes_1_day is the first step. dunes_2_planted_day has something in every bed. A tile such as x7y-9 may follow.
			main.ashore.go_down()
			await _until(func() -> bool: return main.mode == main.Mode.SHORE)
			var step := parts[1].to_int()
			Revive.set_step(main.sim, "dunes", step, main.clock.now())
			if "family" in parts:  # The quokkas, once they are back.
				Named.do(main.sim, "marram", "way", main.clock.now())
				main.whereabouts.begin()
			if "planted" in parts:
				for i in Dunes.PLOTS.size():
					Revive.plant(main.sim, "dunes", Dunes.PLOTS[i], ["pigface", "silver_grass", "sea_daisy", "coast_rosemary", "grass_tree", "banksia"][i], main.clock.now() - 9000.0 * 3600.0 * maxi(step - 1, 0) / 2.0)
			if "swamp" in parts or "creek" in parts:  # A full circle with the water in.
				_wet_circle(main, "swamp" in parts)
			main.ashore.dress()
			for c: Node in main.wildlife.ashore.values():  # They came before it did, and look round again.
				c.queue_free()
			main.wildlife.ashore.clear()
			var tile := Vector2i(7, -3)
			for p: String in parts:
				if p.begins_with("x") and "y" in p:
					tile = Vector2i(p.substr(1).split("y")[0].to_int(), p.split("y")[1].to_int())
			main.walker.enter(tile, main.shore.at, main.shore.can_walk)
			await create_timer(1.6).timeout
			main.hud.hush()
		"middle", "burrows":  # middle_day, or middle_x9y-24_t90_day to stand elsewhere and look another way.
			main.ashore.go_down()
			await _until(func() -> bool: return main.mode == main.Mode.SHORE)
			Revive.set_step(main.sim, "dunes", 2, main.clock.now())
			main.ashore.dress()
			var stand := Vector2i(7, -25) if parts[0] == "middle" else Vector2i(7, -7)
			for p: String in parts:
				if p.begins_with("x") and "y" in p:
					stand = Vector2i(p.substr(1).split("y")[0].to_int(), p.split("y")[1].to_int())
			main.walker.enter(stand, main.shore.at, main.shore.can_walk)
			await create_timer(1.6).timeout
			main.hud.hush()
		"hook":
			if "lit" in parts:
				main.sim.find_secret("s_hook", main.clock.now())
				main.ashore.dress()
			main.walker.enter(main.ashore.hook_tile(), main.home.tile_middle, main.open_at_home)
			await process_frame
		"looks":  # looks, or looks_chosen for somebody quite different. looks_hair and looks_extras for the other tabs.
			if "chosen" in parts:
				main.sim.state.looks = {"skin": 5, "hair": "curls", "shade": "black", "eyes": "green", "extras": ["glasses"]}
			main.dressing.open_looks()
			for tab: String in ["hair", "extras"]:
				if tab in parts:
					main.crabs.book._turn_to(tab)
		"beside":  # What lies beside yourself, and Nipper telling of it: beside_day.
			main.view.recentre()
			await create_timer(1.5).timeout
			main.arrange.beside_me(12.0)
			main.nipper.say(main.words.nipper.looks_hint)
		"sewing":
			main.satchel.open("sewing")
		"book":  # book, book_kind, book_new or book_mine.
			load("res://tests/crab_film.gd").fill(main, ["garden", "teacup", "berry"])
			main.crabs.open_book("mine" if "mine" in parts else "kinds")
			if "kind" in parts:
				main.crabs.book.show_kind("lantern_keeper" if "new" in parts else "teacup")
			elif "crab" in parts:
				main.crabs.book.show_crab(int(main.sim.crabs.mine()[0].uid))
		"talk":
			main.nipper.say("We've stopped at a beach. Touch the sand and {crab} will help you down.", 60.0)
		"choice":
			main.hud.open_choice("Would you send us how smoothly Teacup Tide runs on your phone? It's only numbers, and you see them first.", [["Show me", main.hud.close], ["No thanks", main.hud.close]])
		"card":
			main.postcards.open()
		"sight":  # "sight_answering-lights_night"
			_build(main, parts)
			main.sim.state.home.plants = []
			for i in 5:
				main.sim.state.bag.seeds.moonflower = 1
				main.sim.plant_seed("moonflower", Vector2i(1 + i % 3, 1 + 2 * (i / 3)), main.clock.now() - 4000000)
			main.home.refresh()
			main.stories.sight(parts[1].replace("-", "_"))
			await create_timer(4.2 if parts[1].begins_with("a") else 9.0).timeout
			main.hud.hush()
		"look":
			main.set_mode(main.Mode.LOOKING)
		"prow":
			main.travel.go()
			await _until(func() -> bool: return main.travel.seated)
			await create_timer(3.4).timeout
			if "answer" in parts:
				main.travel._show(main.travel.wish())
				await create_timer(1.0).timeout
		"claw":
			main.ashore.go_down()
			await _until(func() -> bool: return main.ashore.riding)
			await create_timer(0.5 if "low" in parts else 0.05).timeout
		"cloth":
			if "dishes" in parts:
				main.sim.state.kitchen.dishes = {"shore_stew": 2, "berry_cakes": 1, "green_soup": 3}
			main.sim.state.tides.last_utc[Tides.all().keys()[0]] = main.clock.now()  # So that every page is there.
			main.satchel.open()
		"sew", "dress":
			main.walker.enter(Vector2i(5, 3), main.home.tile_middle, main.open_at_home)
			main.person.rotation.y = -0.3
			main.sim.state.bag.gifts = {"pigface": 3, "sea_spinach": 2}
			if parts[0] == "sew":
				main.satchel.open("sewing")
			else:
				for id: String in ["woolly_hat", "patchwork_jacket"]:
					main.sim.state.wardrobe.items = main.sim.state.wardrobe.items
					Wardrobe.wear(main.sim, int(Wardrobe.sew(main.sim, id, 0.0).uid), 1.0)
				main.dressing.refresh()
		"fire", "cook", "stir", "eat":
			main.sim.state.bag.gifts = {"taro": 3, "sea_spinach": 2, "lilly_pilly": 4}
			main.sim.state.kitchen.recipes_utc = {"shore_stew": 1.0, "berry_cakes": 1.0}
			var fire: Dictionary = main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "fire_ring")[0]
			fire.on = true
			main.home.refresh()
			main.walker.enter(Vector2i(2, 4), main.home.tile_middle, main.open_at_home)
			main.person.rotation.y = -2.36
			main.cooking._fire = int(fire.uid)
			if parts[0] == "cook":
				main.satchel.open("cooking")
			elif parts[0] == "stir":
				main.cooking.pot.assign(["taro", "sea_spinach"])
				main.cooking.start()
				main.cooking._left = 60.0
			elif parts[0] == "eat":
				main.sim.state.kitchen.dishes = {"berry_cakes": 1}
				main.cooking.eat("berry_cakes")
				await _until(func() -> bool: return main.cooking._bites > 0.0)
				main.cooking._bites = 60.0
		"table":
			var table: Dictionary = main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "table")[0]
			if table.get("holds") == null:
				main.sim.state.kitchen.dishes = {"everything_pot": 1}
				main.uses.lay(table, "dish", "everything_pot")
		"carry":
			var item: Dictionary = main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "table")[0]
			main.hands.finger = Vector2(180, 560)
			main.hands.lift({"id": "table", "how": "move", "thing": item, "plant": false, "turn": 0, "uid": int(item.uid)}, main.home.things[int(item.uid)])
		"terrace":
			main.sim.state.home.terraces = ["terrace_1", "terrace_2"]
			main.home.open_terrace("terrace_2")
			main.walker.enter(Vector2i(2, -2), main.home.tile_middle, main.open_at_home)
	main._page = 0.0
	main.cover.visible = false
	if parts[0] not in ["prow", "claw", "sight"]:
		main.view.recentre()
	for p: String in parts:  # t90 turns the camera 90 degrees, z50 halves the distance.
		if p.length() > 1 and p.substr(1).is_valid_int():
			if p[0] == "t":
				main.view.turn = deg_to_rad(p.substr(1).to_int())
			elif p[0] == "z":
				main.view.zoom = p.substr(1).to_int() / 100.0
	if parts[0] not in ["claw", "sight"]:
		main.view.cut()


## Every square of extra garden there may be, all lawn and all planted: "full_land_day".
func lay_all(main: Node) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now() - 4000000.0  # Long enough ago for the grass to be thick and the plants grown.
	var kinds: Array = sim.content.plants.keys()
	kinds.sort()
	var left := []
	for level: String in Content.LAND_RECTS:
		left.append_array(Content.land_tiles(level))
	var turn := 0
	while Land.map(sim).size() < Land.MOST:
		# A row from each terrace in turn, so that all three have some.
		var open := left.filter(func(t: Vector2i) -> bool: return Land.fits(sim, Land.BOARDS, t))
		var levels := Content.LAND_RECTS.keys().filter(func(l: String) -> bool: return open.any(func(t: Vector2i) -> bool: return Content.land_level(t) == l))
		if levels.is_empty():
			break
		var tile: Vector2i = open.filter(func(t: Vector2i) -> bool: return Content.land_level(t) == levels[turn % levels.size()])[0]
		sim.state.bag.stored_items.append({"id": Land.BOARDS, "from_place": "long_sand", "skin": null})
		sim.place_stored(Land.BOARDS, tile, 0, now)
		Land.sow(sim, tile, now)
		var kind: String = kinds[turn % kinds.size()]
		sim.state.bag.seeds[kind] = 1
		if not sim.plant_seed(kind, tile, now):
			print("no room for ", kind, tile)
		turn += 1
	sim.tick(main.clock.now())
	print("LAND %d squares, %d plants" % [Land.map(sim).size(), sim.state.home.plants.size()])
	main.home.refresh()


## The things and plants from the headland and the cove, on three terraces.
static func _build(main: Node, parts: PackedStringArray) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	sim.state.home.items = []
	sim.state.home.plants = []
	for t: String in ["terrace_2", "terrace_3"]:
		if t not in sim.state.home.terraces:
			sim.state.home.terraces.append(t)
			main.home.open_terrace(t)
	var layout := [["washing_line", 0, 0, 0], ["lantern", 4, 0, 0], ["low_wall", 0, 5, 0], ["perch_post", 5, 1, 0], ["small_pond", 3, 2, 0], ["keepsake_shelf", 0, 2, 0], ["shell_chime", 5, 4, 0], ["steps", 2, 5, 0], ["bench", 3, 5, 0]]
	if parts[0] == "garden":
		layout = [["burrow_box", 4, 1, 0], ["perch_post", 5, 3, 0], ["lantern", 0, 0, 0]]
	var up: Rect2i = Content.TERRACE_RECTS.terrace_2
	var top: Rect2i = Content.TERRACE_RECTS.terrace_3
	layout += [["cottage", up.position.x, up.position.y, 0], ["arbour", up.position.x + 4, up.position.y + 1, 0], ["little_boat", up.position.x + 4, up.position.y + 3, 0], ["hut", top.position.x, top.position.y + 1, 0], ["burrow_box", top.position.x + 4, top.position.y + 2, 0]]
	sim.state.bag.materials = {"driftwood": 200, "stone": 200, "fibre": 200}
	for l: Array in layout:
		sim.make(l[0])
		if not sim.place_stored(l[0], Vector2i(l[1], l[2]), l[3], now):
			print("no room for ", l)
	sim.state.bag.keepsakes = ["s_old_shell", "k_key", "k_button", "s_doorway"]
	for i: Dictionary in sim.state.home.items:
		if i.id == "keepsake_shelf":
			for id: String in sim.state.bag.keepsakes.duplicate():
				Shelf.put(sim, i, id)
	var seeds := [["silver_grass", 1, 3], ["paper_daisy", 1, 4], ["coast_rosemary", 2, 3]]
	if parts[0] == "garden":
		seeds = [["silver_grass", 3, 1], ["silver_grass", 5, 1], ["paper_daisy", 3, 4], ["coast_rosemary", 2, 2], ["finger_lime", 1, 3], ["banksia", 2, 0], ["grass_tree", 0, 3], ["sea_daisy", 4, 4], ["beach_glory", 2, 4], ["coconut", 0, 1], ["pandanus", 5, 5]]
	for p: Array in seeds:
		sim.state.bag.seeds[p[0]] = 1
		if not sim.plant_seed(p[0], Vector2i(p[1], p[2]), now - (4000000 if "young" not in parts else 60000)):
			print("no room for ", p)
	sim.state.creatures = {}
	for id: String in ["gull", "honeyeater", "penguin"]:
		sim.state.creatures[id] = {"step": "settled", "since_utc": now, "home_uid": null}
	main.home.refresh()
	main.home.show_animals()
	var stand: Vector2i = {"third": top.position + Vector2i(3, 4)}.get(parts[0], Vector2i(2, 4) if parts[0] != "garden" else Vector2i(4, 5))
	main.walker.enter(stand, main.home.tile_middle, main.open_at_home)


## A new home just after the crab has its name.
func sim_first(main: Node) -> void:
	main.sim.mark_seen("water")
	main.sim.mark_seen("nipper")
	main.sim.state.crab.name = "Biscuit"
	main._approach = 0.0
	main.person.action = ""
	main.crab.drowsy = false
	main.set_mode(main.Mode.HOME)
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.view.cut()


func _until(done: Callable) -> void:
	for i in 4000:
		if done.call():
			return
		await process_frame
	print("gave up waiting")


## The circle with something grown in all its beds and the creek let in, and with the swamp if `spread`.
func _wet_circle(main: Node, spread: bool) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	sim.state.fields.plough = true
	while Fields.plough(sim, "dunes") >= 0:
		pass
	var ids := ["taro", "ginger", "nest_fern", "moonflower", "sea_daisy", "silver_grass"]
	for b: String in Fields.ploughed(sim, "dunes"):
		var id: String = ids[(Fields.row_of(b) + int(b.get_slice("_", 1))) % ids.size()]
		sim.state.bag.seeds[id] = 1
		Fields.put_in(sim, "dunes", b, "seed", id, now - 9.0e6)
	Fields.let_in(sim, now)
	for each: Dictionary in Wildlife.all().values():  # Known, so that they are about.
		if each.where.any(func(w: Dictionary) -> bool: return w.place == "dunes"):
			Wildlife.meet(sim, each.id, 0, now - 9.0e5)
	Swamp.ensure(sim)
	sim.state.swamp.visits = Swamp.VISITS if spread else 0
