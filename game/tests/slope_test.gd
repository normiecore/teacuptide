extends "res://tests/undo_play_test.gd"
## Everything that is done on level ground, done on ground that slopes (core/slope.gd), by touch: walking, planting, watering,
## building, moving, taking back. Once for a gentle slope and once for a steep one.
## Also run with: ONE=1
## Also run with: NTH=3
## Also run with: NTH=5

const MIDDLE := "terrace_2"
const BACK := "terrace_3"
var steep := OS.has_environment("STEEP")


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["rules", "every_thing_stands_level", "saved_and_left_alone", "who_gets_where", "walking", "planting_and_watering", "a_bench_is_put_moved_and_taken_back", "a_room_is_built", "fences_and_paths_run_on", "one_hillside", "a_ledge_is_even", "nobody_floats"]))


## On a shell of data/shells.json instead, by its number.
func on_a_newer() -> bool:
	return OS.has_environment("NTH")


func sloping(items := [], plants := []) -> Dictionary:
	var s := garden(items, plants)
	for id: String in [MIDDLE, BACK]:
		if id not in s.home.terraces:
			s.home.terraces.append(id)
	s.shell = Shell.fresh()
	if on_a_newer():  # On one of those in data/shells.json.
		s.shell.nth = OS.get_environment("NTH").to_int()
		s.home.terraces = Shell.heights(s).keys()
		return s
	if not OS.has_environment("LEVEL"):  # To see whether a failure comes from the slope at all.
		s.shell.slopes = {"all": "one"} if OS.has_environment("ONE") else {MIDDLE: "steep" if steep else "lean", BACK: "steep_hill" if steep else "hill"}
	return s


func open_sloping(items := [], plants := [], at := Vector2i(3, -3)) -> void:
	await open_home(sloping(items, plants))
	main.ideas_on = false
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	stand(at)
	await wait(1.0)


func stand(at: Vector2i) -> void:
	main.walker.enter(at, main.home.tile_middle, main.open_at_home)
	main.view.recentre()
	main.view.cut()


func under(p: Vector3) -> float:
	var t: Vector2i = main.home.tile_at(p)
	return main.home.on_ground(p, t).y


func case_rules() -> void:
	await open_sloping()
	if on_a_newer():
		_touches()
		return
	if OS.has_environment("ONE"):
		var highest: float = main.home.tile_middle(Vector2i(2, -10)).y
		check(highest > main.home.tile_middle(Vector2i(2, -5)).y and is_equal_approx(main.home.tile_middle(Vector2i(2, 3)).y, 9.7), "up to the back, and level in front")
		check(Slope.tidy({"all": "x"}).is_empty() and Slope.tidy(sim.state.shell.slopes) == {"all": "one"}, "only what is known is taken")
		_touches()
		return
	var by: float = Slope.KINDS[sim.state.shell.slopes[MIDDLE]]
	check(is_equal_approx(main.home.tile_middle(Vector2i(2, -4)).y - main.home.tile_middle(Vector2i(2, -3)).y, by), "each square lies that much higher than the one before")
	check(main.home.tile_middle(Vector2i(0, -8)).y > main.home.tile_middle(Vector2i(-2, -8)).y + by and main.home.tile_middle(Vector2i(1, -8)).y > main.home.tile_middle(Vector2i(3, -8)).y + by, "low to high to low")
	check(Slope.rise(sim, Vector2i(2, 2)) == 0.0 and Slope.tidy({Shell.FIXED: "hill", BACK: "x", "terrace_9": 4}).is_empty(), "the front stays level, and only what is known is taken")
	_touches()


func _touches() -> void:
	for y in range(-10, -4):
		for x in range(-2, 4):
			var at: Vector3 = main.home.to_global(main.home.tile_middle(Vector2i(x, y)))
			var eye: Vector3 = at + (Vector3(0.5, 8, 1) if on_a_newer() else Vector3(1.5, 6, 7))  # There a higher garden hides the foot of its ledge.
			check(main.home.tile_under(eye, (at - eye).normalized()) == Vector2i(x, y), "a touch on %s finds it, not %s" % [Vector2i(x, y), main.home.tile_under(eye, (at - eye).normalized())])


## One of everything there is, in the middle of the hill.
func case_every_thing_stands_level() -> void:
	await open_sloping()
	var bare := Slope.look(sim, BACK)
	var tried := 0
	var most := 0.0
	var which := ""
	for id: String in sim.content.objects:
		if sim.content.layer_of(id) != Content.SOLID or Joins.joins(id):
			continue
		sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
		var item := sim.place_stored(id, Vector2i(-1, -9), 0, main.clock.now())
		if item.is_empty():
			sim.state.bag.stored_items.pop_back()
			continue
		tried += 1
		var highs := sim.cells(id, Vector2i(-1, -9), 0).map(func(t: Vector2i) -> float: return main.home.tile_middle(t).y)
		check(highs.all(func(h: float) -> bool: return is_equal_approx(h, highs[0])) and is_equal_approx(main.home.rest_of(item).origin.y, highs[0]), "%s has level ground under it" % id)
		for t: Vector2i in sim.cells(id, Vector2i(-1, -9), 0):
			for way: Vector2i in Land.WAYS:
				var gap := absf(main.home.tile_middle(t + way).y - highs[0])
				if gap > most:
					most = gap
					which = id
		sim.state.home.items.erase(item)
	check(tried > 150, "there was room for %d" % tried)
	check(Slope.look(sim, BACK) == bare, "once it has gone the ground is as it was")
	print("SLOPE %d things tried. The most the ground is cut or filled at the edge of one: %.2f m, %s" % [tried, most, which])


func case_saved_and_left_alone() -> void:
	await open_sloping([["bench", 0, -8]])
	check(SaveFile.version_of(sim.state) == 11, "no older build opens it")
	var back := SaveFile.decode(SaveFile.encode(sim.state))
	back.save_version = 11
	Mend.home(back, sim.content, main.clock.now())
	if on_a_newer():
		check(Shell.nth(back) == Shell.nth(sim.state), "it comes back as it was")
		return
	check(back.shell.slopes == sim.state.shell.slopes, "it comes back as it was")
	sim.state.shell.erase("slopes")
	check(SaveFile.version_of(sim.state) < 11, "a home without any opens in older builds as before")


## Every square can be walked to by people. By how many animals and small crabs could go is only counted.
func case_who_gets_where() -> void:
	await open_sloping([["hut", -2, -10], ["table", 2, -8], ["bench", 0, -4]], [], Vector2i(3, 0))
	var all := 0
	var far := 0
	var easy := 0
	for level: String in [MIDDLE, BACK]:
		var start := Vector2i(3, -1) if level == MIDDLE else Vector2i(3, -5)
		var seen := {start: true}
		var ahead := [start]
		while not ahead.is_empty():
			var t: Vector2i = ahead.pop_back()
			for way: Vector2i in Land.WAYS:
				if not seen.has(t + way) and sim.terrace_of(t + way) == level and main.open_at_home(t + way) and main.home.can_cross(t, way) and absf(main.home.tile_middle(t).y - main.home.tile_middle(t + way).y) < Slope.EASY:
					seen[t + way] = true
					ahead.append(t + way)
		for t: Vector2i in sim.tiles_of(level):
			if main.open_at_home(t):
				all += 1
				easy += int(seen.has(t))
				far += int(not main.walker.find_path(Vector2i(3, 0), {t: true}, {}, {}, true).is_empty())
	check(far == all, "people get to every free square: %d of %d" % [far, all])
	print("SLOPE of %d free squares, small crabs can go about on %d" % [all, easy])
	if not steep:
		check(easy == all, "on a gentle slope so do small crabs: %d of %d" % [easy, all])


func case_walking() -> void:
	await open_sloping([["path", 1, -8], ["bench", 1, -6]], [["taro", 0, -7, 1]], Vector2i(3, -1))
	for to: Vector2i in [Vector2i(0, -4), Vector2i(-2, -9), Vector2i(3, -9), Vector2i(5, -1)]:
		main.walker.go([to] as Array[Vector2i], false)
		var off := 0.0
		var jump := 0.0
		var was: float = main.person.position.y
		var level := sim.terrace_of(main.walker.tile)
		for i in 6000:
			await process_frame
			var p: Vector3 = main.person.position
			if main.walker.is_walking() and sim.terrace_of(main.walker.tile) == sim.terrace_of(main.walker.next_tile()) and level == sim.terrace_of(main.walker.tile):
				off = maxf(off, absf(p.y - under(p)))
				jump = maxf(jump, absf(p.y - was))
			level = sim.terrace_of(main.walker.tile)
			was = p.y
			if not main.walker.is_walking():
				break
		check(main.walker.tile == to and off < 0.03, "they walk to %s with their feet on the ground (%.3f m off at most, at %s)" % [to, off, main.walker.tile])
		print("SLOPE walk to %s: feet %.3f m off at most, %.3f m up in one frame" % [to, off, jump])


func case_planting_and_watering() -> void:
	await open_sloping([], [], Vector2i(3, -3))
	sim.state.bag.seeds = {"taro": 3}
	await pick_from_cloth("seed", "taro")
	await carry_to(Vector2i(1, -3))
	await picture("slope_seed")
	await let_go()
	await until(func() -> bool: return not sim.plant_at(Vector2i(1, -3)).is_empty(), "it is planted where it was let go")
	var plant := sim.plant_at(Vector2i(1, -3))
	if plant.is_empty():
		return
	await until(func() -> bool: return not main.chores.busy(), "and sown", 20.0)
	check(is_equal_approx(main.home.things[int(plant.uid)].position.y, under(main.home.tile_middle(Vector2i(1, -3)))), "its foot is on the ground")
	main.hud.cloth.open = false
	plant.merge({"stage": 1, "cared_this_stage": false}, true)
	main.home.refresh()
	await wait(1.0)
	check(sim.can_care(plant), "it wants water")
	await tap_at(await spot(int(plant.uid)))
	await until(func() -> bool: return not sim.can_care(plant), "a touch waters it", 20.0)


func case_a_bench_is_put_moved_and_taken_back() -> void:
	await open_sloping([], [], Vector2i(0, -5))
	sim.state.bag.stored_items = [{"id": "bench", "from_place": "long_sand", "skin": null}]
	var bare := Slope.look(sim, BACK)
	await pick_from_cloth("stored", "bench")
	await carry_to(Vector2i(0, -7))
	await let_go()
	await wait(0.6)
	var bench := thing("bench")
	check(Sim.tile_of(bench) == Vector2i(0, -7), "it stands where it was let go")
	var dug := Slope.look(sim, BACK)
	check(dug != bare, "the ground is dug in under it")
	await picture("slope_bench")
	await lift(bench)
	await carry_to(Vector2i(2, -7))
	await let_go()
	await wait(0.6)
	check(Sim.tile_of(bench) == Vector2i(2, -7) and Slope.look(sim, BACK) != dug, "carried across, and the ground goes with it")
	check(is_equal_approx(main.home.things[int(bench.uid)].position.y, main.home.tile_middle(Vector2i(2, -7)).y), "it stands on the ground there")
	await tap_at(await wait_for_token("back"))
	await wait(0.6)
	check(Slope.look(sim, BACK) == dug, "Undo puts bench and ground back")
	await tap_at(await spot(int(bench.uid)))
	await until(func() -> bool: return main.person.action == "sit", "it is sat on", 12.0)


func case_a_room_is_built() -> void:
	await open_sloping([["lantern", 0, 0], ["lantern", 1, 0], ["bench", 2, 0], ["lantern", 4, 0], ["lantern", 0, 1], ["lantern", 5, 0]], [], Vector2i(4, -2))
	var room := [Vector2i(1, -3), Vector2i(2, -3), Vector2i(2, -2), Vector2i(1, -2)]
	await open_tray()
	await choose("moss")
	await draw([Vector2i(3, -4), Vector2i(4, -4)])
	await lift_finger(Vector2i(4, -4))
	check(Groundwork.what_is(sim, Vector2i(3, -4)) == "moss" and Groundwork.what_is(sim, Vector2i(4, -4)) == "moss", "ground is drawn on the slope")
	await tap_at(main.build._tab_box(1).get_center())
	await choose("wall_stone")
	await draw(room)
	await lift_finger(room[-1])
	check(room.all(func(t: Vector2i) -> bool: return House.map(sim).has(t)) and House.map(sim).size() == 4, "a room of four squares where it was drawn: %s" % [House.map(sim).keys()])
	await tap_at(main.build._done_box().get_center())
	await wait(1.2)
	var highs := room.map(func(t: Vector2i) -> float: return main.home.tile_middle(t).y)
	check(highs.all(func(h: float) -> bool: return is_equal_approx(h, highs[0])), "its floor is level")
	await picture("slope_room")
	main.walker.go([room[0]] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == room[0] and not main.walker.is_walking(), "and it can be gone into", 20.0)
	await tap_at(main.build.middle())


func case_fences_and_paths_run_on() -> void:
	await open_sloping([["fence", -2, -6], ["fence", -1, -6], ["fence", 0, -6], ["fence", 1, -6], ["fence", 2, -6], ["fence", 3, -6], ["path", 4, -4], ["path", 4, -3], ["path", 4, -2], ["path", 4, -1]])
	var worst := 0.0
	for pair: Array in [[Vector2i(-2, -6), Vector2i(1, 0)], [Vector2i(-1, -6), Vector2i(1, 0)], [Vector2i(0, -6), Vector2i(1, 0)], [Vector2i(1, -6), Vector2i(1, 0)], [Vector2i(2, -6), Vector2i(1, 0)], [Vector2i(4, -4), Vector2i(0, 1)], [Vector2i(4, -3), Vector2i(0, 1)]]:
		var ends := []
		for side in 2:
			var tile: Vector2i = pair[0] + pair[1] * side
			var item: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return Sim.tile_of(i) == tile)[0]
			var node: Node3D = main.home.things[int(item.uid)]
			var at: Vector3 = main.home.tile_middle(tile) + Vector3(pair[1].x, 0, pair[1].y) * (0.5 if side == 0 else -0.5)
			var local: Vector3 = node.transform.affine_inverse() * at
			ends.append((node.transform * Vector3(local.x, 0, local.z)).y)
		worst = maxf(worst, absf(ends[0] - ends[1]))
	check(worst < 0.03, "each piece meets the next: %.3f m apart at most" % worst)


## No garden ends in a step where another begins, nowhere on the hillside is steep, and the drawing of it has no gap.
func case_one_hillside() -> void:
	if on_a_newer():
		return
	OS.set_environment("ONE", "1")
	await open_sloping([["lantern", 2, -4], ["bench", 1, -1]], [], Vector2i(3, 2))
	OS.unset_environment("ONE")
	var most := 0.0
	for y in range(-10, 6):
		for x in range(-2, 7):
			for way: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var a := Vector2i(x, y)
				if sim.terrace_of(a) != "" and sim.terrace_of(a + way) != "" and sim.terrace_of(a) != sim.terrace_of(a + way):
					most = maxf(most, absf(main.home.tile_middle(a).y - main.home.tile_middle(a + way).y))
					check(Slope.is_joined(sim, a, a + way), "%s is walked from to the next, not jumped" % a)
	check(most > 0.0 and most <= Slope.EASY, "from one garden to the next is no step: %.2f m at most" % most)
	for x in range(0, 24):  # Both draw the same border.
		var p := Vector2(x * 0.25, 0.0)
		var one: float = main.home.height_of(Shell.FIXED) + Slope.at(sim, Shell.FIXED, p)
		var two: float = main.home.height_of(MIDDLE) + Slope.at(sim, MIDDLE, p)
		check(absf(one - two) < 0.002, "no gap at %s: %.3f and %.3f" % [p, one, two])
	for id: String in main.home._grounds:
		check(is_instance_valid(main.home._grounds[id]) and main.home._batch._groups.has(id), "%s is drawn" % id)
	var g: HomeGround = main.home.ground  # Lawn laid beside a garden is ground like the rest once it has grown in, and a deck of boards isn't.
	var sides := g._open_sides(MIDDLE).size()
	sim.state.home.items.append_array([{"id": "lawn", "tile": [-1, -2], "turn": 0, "uid": int(sim.state.home.next_uid), "placed_utc": main.clock.now() - 9000.0}, {"id": "boards", "tile": [-1, 1], "turn": 0, "uid": int(sim.state.home.next_uid) + 1, "placed_utc": 0.0}])
	sim.state.home.next_uid += 2
	Land.forget()
	sim.state.last_seen_utc = main.clock.now()
	main.home.refresh()
	await wait(1.2)
	check(Slope.grown_over(sim) == [Vector2i(-1, -2)], "the lawn has grown in, and only that: %s" % [Slope.grown_over(sim)])
	check(g._parts_of(MIDDLE).size() == 2 and g._open_sides(MIDDLE).size() != sides, "and the outline goes round it")
	check(Slope.is_joined(sim, Vector2i(-1, -2), Vector2i(0, -2)), "it is walked on to")
	var to := Vector2i(0, -9)
	main.walker.go([to] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == to and not main.walker.is_walking(), "from the front to the very back on foot", 30.0)
	await picture("slope_one")


## A level garden behind a hillside ends in a ledge as high at one end as at the other, and where the ground slopes there is none.
func case_a_ledge_is_even() -> void:
	if on_a_newer():  # shells_test looks at those.
		return
	var s := sloping([["lantern", 2, -3]])
	s.shell.slopes = {Shell.FIXED: "one", MIDDLE: "one"}
	check(Slope.tidy(s.shell.slopes) == s.shell.slopes, "both are known")
	await open_home(s)
	main.ideas_on = false
	stand(Vector2i(3, 2))
	await wait(1.0)
	var highs := []
	for x in range(0, 17):
		highs.append(main.home.height_of(BACK) - main.home.height_of(MIDDLE) - Slope.at(sim, MIDDLE, Vector2(x * 0.25, -4.0)))
	check(highs.max() - highs.min() < 0.01 and highs.min() > 0.5, "one height all along: %.2f to %.2f m" % [highs.min(), highs.max()])
	check(Slope.kind(sim.state, BACK) == "" and not Slope.is_joined(sim, Vector2i(1, -4), Vector2i(1, -5)), "the back garden is level, and up to it is a hop")
	check(Slope.is_joined(sim, Vector2i(1, -1), Vector2i(1, 0)), "the front two are one")
	await picture("slope_ledge")


## Whoever is about at home, for a while.
func case_nobody_floats() -> void:
	var s := sloping([["crab_nook", 0, -8], ["bench", 2, -3]], [["taro", -1, -7, 2], ["moonflower", 1, -9, 2], ["ginger", 0, -3, 2], ["taro", 4, -2, 2]])
	s.crabs = preload("res://tests/homes.gd").full(Content.new()).crabs
	await open_home(s)
	main.ideas_on = false
	stand(Vector2i(3, 2))
	var on := {}
	var off := 0.0
	var who := ""
	var seen := 0
	var floats := 0
	for i in 600:
		await wait(0.1)
		for p: SmallCrabs.Pal in main.crabs.at_home.pals:
			if Slope.has(sim, p.tile) and p.perch.is_empty() and p.node.visible and not p.path.is_empty() and p.hop.is_empty() and p.rides == null:  # Between two terraces they hop.
				on[p.c.kind] = true
				var gap: float = absf(p.node.position.y - under(p.node.position))
				seen += 1
				floats += int(gap > 0.08)
				if gap > off:
					off = gap
					who = "%s at %s" % [p.c.kind, p.node.position]
	print("SLOPE small crabs on the slope: %s, %.2f m off the ground at most, %s, more than 8 cm in %d of %d looks" % [on.keys(), off, who, floats, seen])
	check(not on.is_empty(), "small crabs go about on it")
	check(off < (0.25 if steep else 0.1), "with their feet on the ground: %.2f m off it" % off)
