extends "res://tests/faults.gd"
## Faults found among the small crabs, what the tide brings, the iceberg, cooking and letters.


## Stands near a tile ashore and touches what is on it, turning the view until it can be reached, until `done`.
func touch_ashore(tile: Vector2i, point: Callable, done: Callable, what: String) -> void:
	var near: Array = [Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(2, 0), Vector2i(0, 2)].filter(func(d: Vector2i) -> bool: return main.shore.can_walk(tile + d))
	for d: Vector2i in near:
		main.walker.enter(tile + d, main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.0)
		await bring(func() -> Vector2: return on_screen(point.call()))
		if not in_view(on_screen(point.call())):
			continue
		await tap_at(on_screen(point.call()))
		for n in 30:
			if done.call():
				return
			await wait(0.2)
	check(false, what)


func shell_point() -> Vector3:
	return main.crabs.shell.global_position + Vector3(0, 0.15, 0)


# --- The iceberg ------------------------------------------------------------------------------------------------------


## The iceberg is aground at Long Sand, where another crab and an empty shell lie as well. The frost crab is not met yet.
func icy() -> Dictionary:
	var s := Homes.full(Content.new())
	var now := GameClock.time()
	s.crab.merge({"place": "long_sand", "next_place": "river_mouth"}, true)
	s.crabs.mine = s.crabs.mine.filter(func(c: Dictionary) -> bool: return c.kind != "frost")
	s.crabs.book.erase("frost")
	s.crabs.waiting = {"long_sand": {"kind": "biscuit", "glaze": 0, "from_utc": now, "met": false, "shell": "shell_smooth"}}
	s.berg = {"place": "long_sand", "since_utc": now - 3600.0, "until_utc": now + 90000.0, "next_utc": null, "taken": [0, 1, 2], "told": true,
		"finds": ["fibre", "stone", "driftwood"]}
	# Whoever lives on the ice has said hello before. Until then the small bubble over her head takes a touch before the seal.
	s.neighbours = s.get("neighbours", {})
	s.neighbours.ingrid = {"told": {"hello": now - 86400.0}, "days": 1, "last_day": "", "choice": {}, "at": "", "said": {}}
	return s


## Once it had been met it was in the book, and so no longer counted as earned. "Not now" then meant never.
func case_the_frost_crab_waits_after_not_now() -> void:
	var s := icy()
	s.crabs.saw.iceberg_warm = 1
	await open_home(s)
	await go_ashore()
	await wait(1.0)
	await touch_ashore(main.crabs._shell_tile, shell_point, func() -> bool: return button("Not now") != null, "the frost crab comes out")
	await press("Not now")
	await wait(1.5)
	await go_home()
	await go_ashore()
	await wait(1.0)
	check(main.crabs.shell != null and main.crabs._here.kind == "frost", "the frost crab is still on the ice: %s" % main.crabs._here)


## The empty shell on the sand was looked for at the iceberg from then on. Touching it did nothing, or gave another shell.
func case_the_empty_shell_on_the_sand_can_be_taken_after_the_frost_crab_comes() -> void:
	await open_home(icy())
	await go_ashore()
	sim.state.kitchen.hot_until_utc = main.clock.now() + 3600.0
	await touch_ashore(Iceberg.BESIDE_SEAL, func() -> Vector3: return main.shore.berg.seal.global_position + Vector3(0, 0.25, 0),
		func() -> bool: return main.crabs._here.kind == "frost", "the frost crab comes to see who is sitting there")
	sim.crabs.data.waiting.iceberg.shell = "shell_ridged"  # As it is half the time.
	var had := [sim.stored_count("shell_smooth"), sim.stored_count("shell_ridged")]
	await touch_ashore(main.crabs._spare_tile, func() -> Vector3: return main.crabs.spare.global_position + Vector3(0, 0.15, 0),
		func() -> bool: return main.crabs.spare == null, "the empty shell can be taken")
	check([sim.stored_count("shell_smooth"), sim.stored_count("shell_ridged")] == [had[0] + 1, had[1]], "it is the shell that lay there")


## Nipper went on about a shell on the sand that had made way for the one on the ice, and stood where nothing was.
func case_nipper_speaks_only_of_a_shell_that_is_there() -> void:
	await open_home(icy())
	await go_ashore()
	var has_shell := func() -> bool: return main.nipper._all.any(func(i: Dictionary) -> bool: return i.id == "shell")
	await until(has_shell, "he has seen the shell on the sand")
	main.crabs.someone_on_the_ice()
	main.nipper._rethink()
	main.nipper.idea = main.nipper._all.filter(func(i: Dictionary) -> bool: return i.id == "shell")[0]
	check(main.crabs.waiting_tile() == Iceberg.SHELL and main.nipper._goal_tile() == Iceberg.SHELL, "he goes to the one on the ice: %s" % main.nipper._goal_tile())
	sim.crabs.meet("iceberg", main.clock.now())
	sim.crabs.bring_home("iceberg", main.clock.now())
	main.crabs.shell.queue_free()
	main.crabs.shell = null
	main.crabs._shell_tile = Vector2i(-99, 0)
	main.nipper._rethink()
	check(not has_shell.call(), "with that one gone he says nothing of a shell")


## Picking something up just as a meal made them warm, the find that only shows for the warm stayed hidden for that trip.
func case_the_ice_shows_everything_to_whoever_has_just_eaten() -> void:
	var s := icy()
	s.berg.taken = []
	s.kitchen.hot_until_utc = null
	for item: Dictionary in s.wardrobe.items:
		item.merge({"at": "basket", "worn_utc": null}, true)
	await open_home(s)
	await go_ashore()
	main.walker.enter(Vector2i(-2, 13), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(1.5)
	var ice: Iceberg = main.shore.berg
	check(not main.chill.is_warm() and ice.finds[0].visible and not ice.finds[2].visible, "somebody cold sees all but one")
	await until(func() -> bool: return main._tick_in > 0.85, "a second begins")
	main.cooking.eat(sim.state.kitchen.dishes.keys()[0])
	await tap_at(on_screen(ice.finds[0].global_position + Vector3(0, 0.15, 0)))
	await wait(3.0)
	check(sim.state.berg.taken.size() == 1 and main.chill.is_warm(), "they have eaten and picked it up")
	check(ice.finds[2].visible, "the last find shows")


## Once its two days were up it was gone the moment the giant crab set off, right beside it and in full view.
func case_the_iceberg_does_not_vanish_as_the_crab_walks_away() -> void:
	var s := icy()
	var now := GameClock.time()
	s.berg.merge({"since_utc": now - 2.0 * 86400.0, "until_utc": now + 20.0}, true)
	s.crab.merge({"leaves_utc": now + 100.0, "rest_until_utc": now - 100.0}, true)
	s.last_seen_utc = now - 60.0
	await open_home(s)
	var beach: Shore = main.ashore.shores.long_sand
	main.clock.skipped += 110.0
	await until(func() -> bool: return sim.is_walking(), "the crab sets off")
	await wait(3.0)
	check(sim.is_walking() and beach.berg != null, "the iceberg is still there behind them")
	main.clock.skipped += 100.0
	await wait(2.0)
	main.clock.skipped += 100.0
	await until(func() -> bool: return not sim.is_walking(), "the crab arrives")
	await wait(3.0)
	check(sim.state.berg.place == null and beach.berg == null, "and has drifted off once they are elsewhere")


# --- At home ----------------------------------------------------------------------------------------------------------


## A pat stops a crab where it is. It was put back in the middle of the last tile it had crossed, nearly a metre at once.
func case_a_crab_patted_on_its_way_does_not_jump_back() -> void:
	var s := Homes.full(Content.new())
	s.home.items = s.home.items.slice(0, 4)
	s.home.plants = s.home.plants.slice(0, 3)
	await open_home(s)
	Engine.time_scale = 1.0
	var patted := 0
	for i in 160 * 60:
		await process_frame
		for p: SmallCrabs.Pal in main.crabs.at_home.pals:
			var past: Vector3 = p.node.position - main.home.tile_middle(p.tile)
			if p.path.is_empty() or not p.hop.is_empty() or Vector2(past.x, past.z).length() < 0.45 or not in_view(on_screen(p.middle())):
				continue
			var from := p.node.position
			await tap_at(on_screen(p.middle()))
			await process_frame
			patted += int(p.path.is_empty())
			check(p.node.position.distance_to(from) < 0.2, "the %s crab moved %.2f in three frames" % [p.c.kind, p.node.position.distance_to(from)])
			break
		if patted >= 2:
			break
	Engine.time_scale = 6.0
	check(patted >= 2, "two of them were patted on their way")


## The bottle crab had a beach star of its own while it turned its shell in the light. It looked like something to pick up.
func case_no_crab_shines_like_something_to_take() -> void:
	var s := Homes.full(Content.new())
	s.crabs.mine[0].kind = "bottle"
	await open_home(s)
	var p: SmallCrabs.Pal = main.crabs.at_home.find_pal(int(s.crabs.mine[0].uid))
	check(p != null, "the bottle crab is out")
	for kind: String in SmallCrabs.HABITS:
		p.c.kind = kind
		var h: Dictionary = SmallCrabs.HABITS[kind]
		main.crabs.at_home.set_pose(p, h.pose, 3.0, h.get("prop", ""))
		check(h.get("prop", "") == "" or p.prop != null, "the %s crab has its things" % kind)
		check(p.node.find_children("star*", "", true, false).is_empty(), "no star on the %s crab" % kind)
		check(p.prop == null or p.prop.mesh != Shore._star_mesh, "nor among what it holds")
	p.c.kind = "bottle"
	main.crabs.at_home.set_pose(p, "glint", 6.0)
	await wait(1.0)
	await picture("bottle_crab")


## Five or six in a line ran on past the end of the terrace, and the last of them stood in the air.
func case_a_long_line_of_crabs_stays_on_the_ground() -> void:
	var s := Homes.full(Content.new())
	s.home.items = s.home.items.slice(0, 4)
	s.home.plants = s.home.plants.slice(0, 3)
	await open_home(s)
	for c: Dictionary in sim.crabs.out():
		c.merge({"age": "little", "shell": "", "shared": 5}, true)
	sim.state.bag.stored_items.append({"id": "shell_smooth", "from_place": "long_sand", "skin": null})
	sim.place_stored("shell_smooth", main.free_tile_near(Vector2i(3, 3)), 0, main.clock.now())
	main.home.refresh()
	await wait(2.0)
	for c: Dictionary in sim.crabs.out():
		c.ready_utc = main.clock.now()
	await until(func() -> bool: return main.crabs.busy(), "they line up")
	await wait(2.4)
	for p: SmallCrabs.Pal in main.crabs.at_home.pals:
		var under: Variant = main.home.tile_under(main.home.global_transform * (p.node.position + Vector3(0, 0.5, 0)), Vector3.DOWN)
		check(under != null, "there is ground under the %s crab" % p.c.kind)
	await until(func() -> bool: return not main.crabs.busy(), "they have all moved", 40.0)
	check(sim.crabs.out().all(func(c: Dictionary) -> bool: return c.age == "grown"), "all six have grown")
	# And wherever the shell is put.
	for level: String in s.home.terraces:
		var r: Rect2i = Content.TERRACE_RECTS[level]
		for i in r.get_area():
			var tile := r.position + Vector2i(i % r.size.x, i / r.size.x)
			var from: Vector3 = main.home.tile_middle(tile)
			var spots: Array[Vector3] = [from]
			for step: Vector2i in main.crabs._line_way(tile, 6):
				spots.append(spots[-1] + Vector3(step.x, 0, step.y) * 0.86)
			for k in range(1, 7):
				var at := tile + Vector2i(roundi(spots[k].x - from.x), roundi(spots[k].z - from.z))
				check(sim.terrace_of(at) == level, "with a shell at %s number %d stands at %s" % [tile, k, at])
				check(range(k).all(func(j: int) -> bool: return spots[j].distance_to(spots[k]) > 0.8), "and nobody stands where somebody else does")


# --- The tide ---------------------------------------------------------------------------------------------------------


## A letter and a hat took turns on the sand until somebody came for them, so whoever stayed at home for some weeks saw
## none of what goes by out at sea.
func case_things_still_go_by_for_whoever_stays_at_home() -> void:
	for letters: int in [0, 1]:
		var other := Sim.new(Content.new(), 5)
		var start := GameClock.time()
		other.start_new(start)
		other.state.tides.merge({"letters": letters, "last_utc": {"bottle": start} if letters else {}, "seen_utc": {"bottle": start} if letters else {}}, true)
		var met := {}
		for day: int in range(1, 29):
			other.resume(other.state, start + day * 86400.0)
			if Tides.waiting(other) != "" and Tides.waiting(other, "find") == "":
				met[Tides.meet(other, start + day * 86400.0).id] = day
		check(met.size() >= 5 and met.values().max() > 20, "four weeks at home, %d letters read: %s" % [letters, met])


## Neither knew of the other, so small crabs walked into the pelican and settled down inside it.
func case_small_crabs_go_round_the_pelican() -> void:
	var s := Homes.full(Content.new())
	s.home.items = s.home.items.filter(func(i: Dictionary) -> bool: return i.id in ["washing_line", "rug", "lantern", "table"])
	s.home.plants = s.home.plants.slice(0, 5)
	s.tides.merge({"now": "pelican", "drawn_utc": GameClock.time(), "done": false}, true)
	await open_home(s)
	await until(func() -> bool: return is_instance_valid(main.tides._pelican) and main.tides._pelican_way == "stay", "the pelican lands", 60.0)
	var there: Vector2i = main.tides._pelican_at
	var beside: SmallCrabs.Pal = main.crabs.at_home.pals[0]
	check(not main.crabs.at_home.tiles().has(there), "it did not land on a small crab")
	check(not main.crabs.at_home.is_free(there, beside), "no small crab goes and stands where it stands")
	check(main.nipper._busy_tiles().has(there), "nor does Nipper")


## "Butterflies have come aboard and settled on the washing", in a garden whose washing line was in the satchel.
func case_no_butterflies_on_washing_that_is_not_there() -> void:
	var s := Homes.full(Content.new())
	s.tides.merge({"now": "butterflies", "drawn_utc": GameClock.time(), "done": false}, true)
	await open_home(s)
	check(Tides.waiting(sim) == "butterflies", "with a line up, they are on their way")
	for item: Dictionary in s.home.items.duplicate():
		if Sizes.kind(item.id) == "washing_line":
			sim.put_away(sim.by_uid(int(item.uid)))
	main.home.refresh()
	for i in 40:
		main.hud.hush()  # Nobody else talks for long.
		await wait(1.0)
	check(main.tides._butterflies == null and not sim.state.tides.done, "without one, they are kept for another time")


## Every beach that had been landed on once kept the shape of its grass and rocks for good, some 20 MB each.
func case_the_shapes_of_a_beach_are_let_go_of() -> void:
	await home_at("long_sand")
	await down()
	await until(func() -> bool: return main.crabs.shell != null and main.crabs._to_learn.is_empty() and not main.crabs._shapes.is_empty(), "what stands round the shell is known")
	var most := 0
	for mesh: Mesh in main.crabs._shapes:
		var shape: TriangleMesh = main.crabs._shapes[mesh]
		var faces := shape.get_faces() if shape else PackedVector3Array()
		most = maxi(most, faces.size())
		check(faces == mesh.get_faces(), "a shape is that of the mesh itself (%d corners)" % faces.size())
	check(most > 3000, "and there is something in the way (%d corners)" % most)
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME and main.crabs._on_beach == null, "back home", 40.0)
	check(main.crabs._shapes.is_empty(), "nothing of it is kept at home")
