extends "res://tests/together_test.gd"
## A friend at a home whose ground slopes: they see the same hill, walk over it, water on it and sit down on it.
## Also run with: ONE=1
## Also run with: NTH=6
##   scripts/test.py slope_visit


func _initialize() -> void:
	await set_up(["ann", "ben"])
	await play([arrive, over_the_hill, water_there, sit_there, side_by_side, she_moves_something])
	finish("Slope visit test")


func home_for(who: String) -> Dictionary:
	var s := super(who)
	if who != "ann":
		return s
	for id: String in ["terrace_2", "terrace_3"]:
		if id not in s.home.terraces:
			s.home.terraces.append(id)
	s.home.items = []
	s.home.plants = []
	s.shell = Shell.fresh()
	if OS.has_environment("NTH"):  # On one of the shells in data/shells.json.
		s.shell.nth = OS.get_environment("NTH").to_int()
		s.home.terraces = Shell.heights(s).keys()
		return s
	var steep := OS.has_environment("STEEP")
	s.shell.slopes = {"all": "one"} if OS.has_environment("ONE") else {"terrace_2": "steep" if steep else "lean", "terrace_3": "steep_hill" if steep else "hill"}
	return s


func lay(id: String, tile: Vector2i, plant := false) -> Dictionary:
	var ann: Sim = phones.ann.sim
	var h: Dictionary = ann.state.home
	var one := {"id": id, "from_place": "long_sand", "uid": int(h.next_uid), "tile": [tile.x, tile.y]}
	if plant:
		one.merge({"planted_utc": GameClock.time(), "stage": 1, "stage_ready_utc": GameClock.time() + 90000.0, "cared_this_stage": false, "gift_ready_utc": null})
		h.plants.append(one)
	else:
		one.merge({"skin": null, "turn": 0, "placed_utc": GameClock.time(), "placed_at": "long_sand", "memory": null})
		h.items.append(one)
	h.next_uid = int(h.next_uid) + 1
	phones.ann.main.home.refresh()
	return one


func arrive() -> void:
	await gather(["ben"])
	var ann: Home = phones.ann.main.home
	var ben: Home = away("ben").home
	check(Slope.any(away("ben").sim.state), "the hill comes along to the friend")
	var apart := 0.0
	for y in range(-10, -2):
		for x in range(-3, 6):
			if ann.sim.terrace_of(Vector2i(x, y)) != "":
				apart = maxf(apart, absf(ann.tile_middle(Vector2i(x, y)).y - ben.tile_middle(Vector2i(x, y)).y))
	check(apart < 0.001, "both see it equally high: %.3f m apart at most" % apart)


func over_the_hill() -> void:
	var main: Node = phones.ben.main
	for to: Vector2i in [Vector2i(3, -4), Vector2i(1, -8), Vector2i(3, -8), Vector2i(2, -3)]:
		to = main.free_tile_near(to)
		main.walker.go(main.walker.way_to({to: true}) if main.walker.has_method("way_to") else ([to] as Array[Vector2i]), false)
		await until(func() -> bool: return main.walker.tile == to and not main.walker.is_walking(), "Ben gets to %s" % to, 30.0)
		await until(func() -> bool: return company("ann").people.ben.walker.tile == to, "and Ann sees him at %s" % to)
		await wait(0.8)
		var hers: Vector3 = company("ann").people.ben.person.position
		check(hers.distance_to(main.person.position) < 0.1, "in the same place at %s: %.2f m apart" % [to, hers.distance_to(main.person.position)])
		check(absf(hers.y - phones.ann.main.home.on_ground(hers, to).y) < 0.05, "with his feet on her ground")
	await picture("ann", "slope_friend")


func water_there() -> void:
	var plant := lay("taro", Vector2i(1, -4), true)
	await until(func() -> bool: return away("ben").home.things.has(int(plant.uid)), "Ben sees what she planted")
	if not phones.ann.sim.can_care(plant):
		check(false, "there is something to water")
		return
	await tap_thing("ben", int(plant.uid))
	await until(func() -> bool: return not phones.ann.sim.can_care(plant), "Ben waters Ann's plant on the slope")


func sit_there() -> void:
	var bench := lay("bench", Vector2i(3, -4))
	await until(func() -> bool: return away("ben").home.things.has(int(bench.uid)), "Ben sees her bench")
	var hers: float = phones.ann.main.home.things[int(bench.uid)].position.y
	check(absf(hers - away("ben").home.things[int(bench.uid)].position.y) < 0.001, "equally high")
	await tap_thing("ben", int(bench.uid))
	await until(func() -> bool: return phones.ben.main.person.action == "sit", "Ben sits down on it")
	await until(func() -> bool: return company("ann").people.ben.person.action == "sit", "and Ann sees him sit")
	await wait(1.0)
	check(company("ann").people.ben.person.position.distance_to(phones.ben.main.person.position) < 0.1, "in the same place")
	await picture("ann", "slope_sits")


## Sitting down on the grass beside a friend.
func side_by_side() -> void:
	var main: Node = phones.ann.main
	var ben: Company.Guest = main.together.company.people.ben  # Put down on each square in turn, as she would see him there.
	ben.wants = null
	ben.person.action = ""
	ben.stance = {}
	var some := 0
	var all := 0
	for y in range(-10, -2):
		for x in range(-3, 6):
			var tile := Vector2i(x, y)
			if not main.open_at_home(tile) or main.sim.terrace_of(tile) == "":
				continue
			all += 1
			ben.walker.stop()
			ben.walker.tile = tile
			ben.person.position = main.home.tile_middle(tile)
			some += int(not main.together.settle._grass_by("ben").is_empty())
	print("SLOPE a friend can sit down beside somebody on %d of %d squares" % [some, all])


func she_moves_something() -> void:
	var bench: Dictionary = phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "bench")[0]
	var to := Vector2i(1, -8)
	if phones.ann.sim.terrace_of(to) == "":  # Bare shell, on some.
		to = phones.ann.main.free_tile_near(to)
	bench.tile = [to.x, to.y]
	phones.ann.main.home.refresh()
	await until(func() -> bool: return absf(away("ben").home.things[int(bench.uid)].position.z - phones.ann.main.home.things[int(bench.uid)].position.z) < 0.01, "Ben sees it moved")
	check(Slope.look(phones.ann.sim, "terrace_3") == Slope.look(away("ben").sim, "terrace_3"), "and the ground dug in under it is the same")
