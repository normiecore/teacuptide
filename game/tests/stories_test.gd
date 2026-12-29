extends "res://tests/play_test.gd"
## The headland, the caves and Washing Cove: every find, choice and person, going indoors, the shelf and the rare sights.
## godot --headless --path game -s res://tests/stories_test.gd
## Add `-- FOLDER` (and a real display) to save a picture after each step. ONLY=caves runs one part.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 2.0 if pictures else 12.0
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://stories_test_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.WAKING and main._page <= 0.05, "the first scene opens")
	var shot: Object = load("res://tests/shot.gd") as GDScript
	shot.furnish(main)
	shot._build(main, PackedStringArray(["built"]))
	main.person.action = ""
	main.crab.drowsy = false
	main.set_mode(main.Mode.HOME)
	main.crabs.step(0.0)
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else parts():
		await call(part)
	for f in failures:
		printerr("FAILED: " + f)
	print("Stories test passed" if failures.is_empty() else "Stories test failed")
	quit(0 if failures.is_empty() else 1)


func parts() -> Array:
	return ["grass", "caves", "cove", "pool", "home", "sights"]


func land_at(place: String) -> void:
	sim.state.crab.place = place
	sim.crabs.data.waiting.erase(place)
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	main.set_mode(main.Mode.HOME)
	await wait(0.5)
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "down at %s" % place)
	sim.crabs.data.waiting.erase(place)
	await wait(1.0)


func home_again() -> void:
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	main.walker.enter(Vector2i(2, 4), main.home.tile_middle, main.open_at_home)
	main.view.recentre()
	await wait(1.0)


## Walks near, then touches a point of the world.
func touch_point(at: Callable, near := Vector2i(-99, 0)) -> void:
	if near.x > -99:
		main.walker.go([near] as Array[Vector2i], false)
		await until(func() -> bool: return not main.walker.is_walking(), "walking to %s" % near, 40.0)
		check(main.walker.tile == near, "%s can be reached, stopped at %s" % [near, main.walker.tile])
	await wait(1.2)
	var on := func() -> Vector2: return on_screen(at.call())
	await bring(on)
	await tap_at(on.call())


func story_point(id: String) -> Callable:
	return func() -> Vector3:
		for p: Array in main.stories.points(main.shore):
			if p[0] == id:
				return p[1]
		return Vector3.INF


func read_on(option := "") -> void:
	await wait(0.4)
	for i in 30:
		if not main.hud.is_open():
			break
		if option != "" and button(option):
			await wait(0.3)
			await press(option)
			await wait(0.6)
			return
		await tap_at(Vector2(195, 300))
		await wait(0.4)
	check(option == "", "%s is offered" % option)


func meet(who: String, near: Vector2i) -> void:
	await touch_point(func() -> Vector3: return main.shore.people[who].global_position + Vector3(0, 0.8, 0), near)
	await until(func() -> bool: return main.hud.is_open(), "%s talks" % who, 20.0)


## Touching something that only stands there gets a word about it, and there is a word for everything.
func looks(kind: String, tile: Vector2i, near: Vector2i) -> void:
	var all: Dictionary = main.words.steps.look_at
	for part: Shore in main.shore.parts():
		for t: Vector2i in part.kinds:
			check(not all.get(part.kinds[t], []).is_empty(), "there is something to say about a %s" % part.kinds[t])
	await touch_point(func() -> Vector3: return main.shore.global_transform * main.shore.at(tile) + Vector3(0, 1.0, 0), near)
	for again in 6:  # Nipper may be in the middle of a sentence, and is not talked over.
		await wait(1.0)
		if main.hud.toast_text() in all[kind]:
			return
		await until(func() -> bool: return main.hud.toast_text() == "", "Nipper finishing", 40.0)
		await tap_at(on_screen(main.shore.global_transform * main.shore.at(tile) + Vector3(0, 1.0, 0)))
	check(false, "a word about the %s, not %s" % [kind, main.hud.toast_text()])


func can_go(to: Vector2i) -> bool:
	return main.shore.can_walk(to) and not main.walker.find_path(main.walker.tile, {to: true}).is_empty()


func grass() -> void:
	await land_at("grass_shoulder")
	check(main.stories.points(main.shore).is_empty(), "the old shell is not given away")
	check(not can_go(Vector2i(11, 4)), "the way up is grown over")
	await touch_point(func() -> Vector3: return main.shore.to_global(main.shore.at(main.shore.spot("secret"))), Vector2i(9, 10))
	await until(func() -> bool: return "s_old_shell" in sim.state.secrets, "following the gap to the old shell", 25.0)
	await picture("old_shell")
	await read_on("Clear a path")
	check(sim.state.choices.get("c_garden") == "clear", "the garden choice is kept")
	await picture("cleared")
	check(can_go(Vector2i(11, 4)), "the garden on the old shell can be walked in")
	await touch_point(story_point("bench"), Vector2i(11, 4))
	await until(func() -> bool: return main.person.action == "sit" and main.view.shot == "vista", "sitting on the bench for the view", 20.0)
	await wait(3.0)
	await picture("vista")
	main.walker.go([Vector2i(11, 8)] as Array[Vector2i], false)
	await wait(2.0)
	check(main.view.shot != "vista", "the view comes back after the bench")
	await in_sight()
	await home_again()


func caves() -> void:
	await land_at("sounding_caves")
	check(not main.shore.can_walk(Vector2i(4, 7)), "the boulder shuts the cave mouth")
	await until(func() -> bool: return main.scenes.now.is_empty(), "the small scene there is over, and nobody stands where Ines is talked to", 60.0)
	await touch_point(story_point("stone_1"), Vector2i(9, 7))
	await wait(1.5)
	check("s_marks" not in sim.state.secrets, "the wrong note opens nothing")
	await touch_point(story_point("stone_2"), Vector2i(11, 6))
	await until(func() -> bool: return "s_marks" in sim.state.secrets, "the right note opens the side cave", 30.0)
	await picture("marks")
	await read_on()
	await wait(1.0)
	await meet("ines", Vector2i(11, 9))
	await picture("ines")
	await read_on()
	await meet("ines", Vector2i(11, 9))
	await read_on("Push it aside")
	check(sim.state.choices.get("c_stone") == "push", "the stone choice is kept")
	await wait(6.0)
	await picture("pushed")
	check(can_go(Vector2i(4, 7)), "the cave mouth is open once the stone has gone")
	await in_sight()
	await home_again()


## On every tile, from all round and from low down to high up, the player can be seen: the view looks over whatever stands
## behind them, and the cave's roof is either gone or nowhere in front of them.
func in_sight() -> void:
	var shore: Shore = main.shore
	var gone := 0
	var there := 0
	for y in 14:
		for x in 16:
			if not shore.can_walk(Vector2i(x, y)):
				continue
			main.walker.enter(Vector2i(x, y), shore.at, shore.can_walk)
			for tilt: float in [-0.6, 0.0, 0.6]:
				for turn: float in [-0.3, 0.3, 1.6, 3.1, -1.6]:
					main.travel.touched()  # Or they would settle down to rest, and the view with them.
					main.view.tilt = tilt
					main.view.turn = turn
					main.view.cut()
					await wait(0.05)
					var where := "%d,%d, tilt %.1f, turn %.1f" % [x, y, tilt, turn]
					var eye := shore.to_local(main.view.global_position)
					var over: String = ""
					for k in range(1, 60):
						var p := eye.lerp(main.person.position + Vector3(0, 1.35, 0), k / 60.0)
						if over == "" and Vector2(p.x, p.z).distance_to(Vector2(main.person.position.x, main.person.position.z)) > 0.6 and p.y < shore.sight_floor(p.x, p.z):
							over = "%.1v" % p
					check(over == "", "nothing hides the player on %s (at %s)" % [where, over])
					if not shore.extras.has("roof"):
						continue
					await wait(1.0)
					for i in 10:  # The view may have only just come to rest.
						if shore.extras.stay not in [0.0, 1.0]:
							await wait(0.1)
					var hides := Headland.roof_hides(shore, main.view.global_position, main.person.global_position, 0.3)
					var stay: float = shore.extras.stay
					gone += int(stay == 0.0)
					there += int(stay == 1.0)
					check(stay == 0.0 or (stay == 1.0 and not hides), "the roof keeps off the player on " + where)
	if shore.extras.has("roof"):
		check(gone > 0 and there > 0, "the roof goes and comes back (gone %d times, there %d)" % [gone, there])
	main.view.recentre()


func cove() -> void:
	await land_at("washing_cove")
	await looks("hut", Vector2i(3, 6), Vector2i(4, 7))
	await meet("nell", Vector2i(9, 10))
	await picture("nell")
	await read_on()
	await meet("nell", Vector2i(9, 10))
	await read_on("Leave the nest")
	check(sim.state.choices.get("c_boat") == "leave", "the boat choice is kept")
	await touch_point(story_point("socks"), Vector2i(6, 9))
	await until(func() -> bool: return Tales.of(sim).sock == "held", "taking an odd sock", 20.0)
	await picture("sock")
	await wait(1.0)
	await home_again()
	await touch_point(func() -> Vector3: return line_point(Vector3(-0.6, 1.2, 0)))
	await until(func() -> bool: return Tales.of(sim).sock == "hung", "hanging the sock up", 20.0)
	sim.state.visit.number += 1
	await wait(1.5)
	await touch_point(func() -> Vector3: return line_point(Vector3(1.14, 1.42, 0)))
	await until(func() -> bool: return "s_sock" in sim.state.secrets, "finding the other sock", 20.0)
	await picture("pair")
	await read_on()
	await wait(1.0)
	await touch_point(func() -> Vector3: return line_point(Vector3(1.14, 1.42, 0)))
	await until(func() -> bool: return Wardrobe.worn(sim).get("feet", {}).get("id") == "odd_socks", "wearing the pair", 20.0)
	await wait(1.0)
	await picture("socks_on")


func made(id: String) -> Dictionary:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0]


func line_point(on: Vector3) -> Vector3:
	return main.home.things[int(made("washing_line").uid)].global_transform * on


func home() -> void:
	await home_again()
	# Behind each door is a room (home_indoors_test.gd). With more houses than rooms, the last are only looked into.
	var rooms := {}
	for i in range(1, Rooms.MOST + 1):
		rooms[str(i)] = {"items": [], "plants": [], "terraces": ["room_hut"], "next_uid": 1, "style": 0}
		sim.state.bag.stored_items.append({"id": "hut", "from_place": "long_sand", "skin": null, "room": i})
	sim.state.rooms = rooms
	main.stories.go_in(made("hut"))
	await until(func() -> bool: return main.stories.inside == int(made("hut").uid) and not main.person.visible, "going into the hut", 40.0)
	await until(func() -> bool: return main.hud.is_open(), "what to do indoors", 10.0)
	await picture("indoors")
	await press("Come out")
	await wait(1.0)
	check(main.person.visible and main.stories.inside < 0, "coming out again")
	main.stories.go_in(made("cottage"))
	await until(func() -> bool: return main.stories.inside == int(made("cottage").uid), "going into the cottage", 40.0)
	await until(func() -> bool: return main.hud.is_open(), "what to do indoors", 10.0)
	var slept := int(sim.state.sleep.n)
	await press("In the morning")
	await until(func() -> bool: return not main.sleeping.is_on(), "a night in the cottage", 20.0)
	await wait(1.0)
	check(main.light_now() == "dawn" and int(sim.state.sleep.n) == slept + 1 and main.person.visible, "staying in until morning")
	main.light_override = "day"
	var shelf := made("keepsake_shelf")
	check(Shelf.shows(shelf).size() == 4, "the shelf shows its four finds")
	var kept: int = sim.state.bag.keepsakes.size()
	sim.put_away(shelf)
	check(sim.state.bag.keepsakes.size() == kept + 4, "putting the shelf away gives them back")
	main.home.refresh()
	for id: String in ["shell_chime", "perch_post", "small_pond", "arbour", "little_boat", "low_wall", "burrow_box"]:
		main.uses.touch(made(id), Vector2(195, 400))
		await wait(4.0)
		main.person.action = ""
	main.stories._brush()
	await until(func() -> bool: return "s_doorway" in sim.state.secrets, "brushing off the old doorstep", 20.0)
	await picture("doorstep")
	await read_on()


## A small crab sitting right beside something to pick up must not take the touch meant for it, and from the near end
## the camera can be slid far enough to see the far one.
func pool() -> void:
	await land_at("river_mouth")
	main.walker.enter(Vector2i(2, -7), main.shore.at, main.shore.can_walk)
	await wait(3.0)
	await looks("fig", Vector2i(13, -7), Vector2i(13, -6))
	main.walker.enter(Vector2i(2, -7), main.shore.at, main.shore.can_walk)
	var area: Shore = main.ashore.part()
	var spots: Array = sim.state.places.green_pool.spots
	var now: int = main.clock.now()
	sim.crabs.data.waiting.long_sand = {"kind": sim.crabs.kinds.keys()[0], "glaze": 0, "from_utc": now, "met": false, "shell": ""}
	sim.crabs.meet("long_sand", now)
	var pal: SmallCrabs.Pal = main.crabs.ashore.add(sim.crabs.bring_home("long_sand", now), Vector2i(3, -7))
	for far: bool in [false, true]:
		var i: int = range(spots.size()).reduce(func(a: int, b: int) -> int:
			return b if (area.pickup_tile(b).x > area.pickup_tile(a).x) == far else a)
		spots[i].taken = false
		area.pickup_nodes[i].visible = true
		main.walker.enter(Vector2i(2, -7), main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.5)
		var at := func() -> Vector2: return on_screen(area.pickup_nodes[i].global_position + Vector3(0, 0.15, 0))
		await bring(at)
		check(in_view(at.call()), "the pickup at %s can be seen from the near end of the pool" % area.pickup_tile(i))
		pal.stay = true
		pal.path.clear()
		pal.tile = area.pickup_tile(i)
		pal.node.global_position = area.pickup_nodes[i].global_position + Vector3(0.4, 0, 0)
		check(main.crabs._pal_at(at.call(), 34.0) == pal, "the small crab is under the finger too")
		await tap_at(at.call())
		await until(func() -> bool: return spots[i].taken, "picking up %s with a small crab beside it" % area.pickup_tile(i), 15.0)


func sights() -> void:
	await home_again()
	for id: String in ["answering_lights", "cave_song", "other_shell"]:
		main.stories.sight(id)
		await wait(9.0)
		await picture(id)
	var over := func() -> bool: return main.stories._other_t < 0.0 and main.stories._light_t < 0.0 and main.stories.sea_glow == Vector3.ZERO
	await until(over, "the rare sights end", 74.0)
	await wait(1.0)
	check(over.call(), "the rare sights come to an end")
