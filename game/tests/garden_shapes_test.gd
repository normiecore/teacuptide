extends "res://tests/slope_test.gd"
## Gardens that aren't rectangles (data/shells.json, "parts"), in every one of them, by touch: each square is found, walked
## to, planted, watered and built on, small crabs go about, and nothing stands on the bare shell between.
##   NTH=6 scripts/test.py garden_shapes
## Also run with: HALF=2
## Also run with: NTH=3
## Also run with: NTH=3 HALF=2
## Also run with: NTH=4
## Also run with: NTH=4 HALF=2
## Also run with: NTH=5
## Also run with: NTH=5 HALF=2

var n := 6


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", "plants_in_each,a_bench_in_each,nobody_floats" if OS.get_environment("HALF") == "2" else "finds_every_square,everybody_gets_about,a_room_in_the_widest,nothing_on_bare_shell")
	if OS.has_environment("NTH"):
		n = OS.get_environment("NTH").to_int()
	OS.set_environment("NTH", str(n))


func gardens() -> Array:
	return Shell.NEWER[n].high.keys().filter(func(id: String) -> bool: return id != Shell.FIXED)


## The corner of a free piece as wide and deep as this, the nearest to the middle of a garden, or null.
func room_in(id: String, size: Vector2i) -> Variant:
	var b := Content.rect_of(id)
	var tiles := Content.tiles_in(id).filter(func(t: Vector2i) -> bool:
		return range(size.x * size.y).all(func(i: int) -> bool:
			var at := t + Vector2i(i % size.x, i / size.x)
			return Content.has_tile(id, at) and sim.is_bare(at)))
	tiles.sort_custom(func(a: Vector2i, c: Vector2i) -> bool: return (a - b.get_center()).length_squared() < (c - b.get_center()).length_squared())
	return tiles[0] if not tiles.is_empty() else null


func case_finds_every_square() -> void:
	await open_sloping()
	var wrong := []
	var all := 0
	for id: String in Shell.heights(sim.state):
		for t: Vector2i in sim.tiles_of(id):
			all += 1
			check(sim.terrace_of(t) == id, "%s is in %s" % [t, id])
			var at: Vector3 = main.home.to_global(main.home.tile_middle(t))
			var eye: Vector3 = at + Vector3(0.3, 9, 0.6)
			if main.home.tile_under(eye, (at - eye).normalized()) != t:
				wrong.append(t)
	check(wrong.is_empty(), "a touch finds each of %d squares, but not %s" % [all, wrong])


func case_everybody_gets_about() -> void:
	await open_sloping()
	var far := []
	var easy := {Vector2i(2, 2): true}
	var ahead := [Vector2i(2, 2)]
	while not ahead.is_empty():
		var t: Vector2i = ahead.pop_back()
		for way: Vector2i in Land.WAYS:
			if not easy.has(t + way) and sim.terrace_of(t + way) != "" and main.open_at_home(t + way) and absf(main.home.tile_middle(t).y - main.home.tile_middle(t + way).y) <= 0.81:
				easy[t + way] = true
				ahead.append(t + way)
	var all := 0
	for id: String in Shell.heights(sim.state):
		for t: Vector2i in sim.tiles_of(id):
			all += 1
			if main.walker.find_path(Vector2i(3, 0), {t: true}, {}, {}, true).is_empty() and t != Vector2i(3, 0):
				far.append(t)
	check(far.is_empty(), "people get to every square, but not %s" % [far])
	check(easy.size() == all, "no step on the way is over 0.8 m: %d of %d" % [easy.size(), all])
	for id: String in gardens():  # And on their own feet, once into each.
		var to: Vector2i = room_in(id, Vector2i.ONE)
		main.walker.go([to] as Array[Vector2i], false)
		await until(func() -> bool: return main.walker.tile == to and not main.walker.is_walking(), "they walk into %s" % id, 40.0)
		check(absf(main.person.position.y - main.home.tile_middle(to).y) < 0.05, "%s: their feet are on the ground" % id)


func case_plants_in_each() -> void:
	await open_sloping()
	for id: String in gardens():
		var at: Vector2i = room_in(id, Vector2i.ONE)
		var plant := sim._add_plant("taro", at, "long_sand", main.clock.now())
		check(not plant.is_empty() and sim.terrace_of(Sim.tile_of(plant)) == id, "%s: something grows" % id)
		plant.merge({"stage": 1, "cared_this_stage": false}, true)
		main.home.refresh()
		stand(main.free_tile_near(at))
		await wait(1.0)
		await tap_at(await spot(int(plant.uid)))
		await until(func() -> bool: return not sim.can_care(plant), "%s: a touch waters it" % id, 20.0)


func case_a_bench_in_each() -> void:
	await open_sloping()
	for id: String in gardens():
		var at: Variant = room_in(id, sim.content.size_of("bench", 0))
		check(at != null, "%s has room for a bench" % id)
		if at == null:
			continue
		sim.state.bag.stored_items = [{"id": "bench", "from_place": "long_sand", "skin": null}]
		var bench := sim.place_stored("bench", at, 0, main.clock.now())
		check(not bench.is_empty(), "%s: it may stand there" % id)
		main.home.refresh()
		stand(main.free_tile_near(at))
		await wait(1.0)
		await tap_at(await spot(int(bench.uid)))
		await until(func() -> bool: return main.person.action == "sit", "%s: it is sat on" % id, 15.0)


func case_a_room_in_the_widest() -> void:
	await open_sloping()
	var wide := gardens().filter(func(id: String) -> bool: return room_in(id, Vector2i(4, 5)) != null or room_in(id, Vector2i(5, 4)) != null)
	check(wide.size() + int(Content.rect_of(Shell.FIXED).size.x >= 5) >= 2, "two houses of twenty squares have room, in %s and the first garden" % [wide])
	var id: String = wide[0] if not wide.is_empty() else gardens()[0]
	var at: Vector2i = room_in(id, Vector2i(2, 2))
	stand(main.free_tile_near(at + Vector2i(0, 3)))
	sim.state.bag.materials = {"driftwood": 99, "stone": 99, "fibre": 99}
	for i in 4:
		check(House.change(sim, "wall_stone+shingle", at + Vector2i(i % 2, i / 2), main.clock.now()) == "", "a wall goes up")
	main.home.refresh()
	await wait(1.0)
	check(House.map(sim).size() == 4, "a room of four squares stands in %s: %s" % [id, House.map(sim).keys()])
	main.walker.go([at] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == at and not main.walker.is_walking(), "and can be gone into", 20.0)


func case_nothing_on_bare_shell() -> void:
	await open_sloping()
	var tried := 0
	var b := gardens().map(func(id: String) -> Rect2i: return Content.rect_of(id)).reduce(func(a: Rect2i, r: Rect2i) -> Rect2i: return a.merge(r)) as Rect2i
	for y in range(b.position.y, b.end.y):
		for x in range(b.position.x, b.end.x):
			var t := Vector2i(x, y)
			if sim.terrace_of(t) == "" and Land.level_at(sim, t) == "":
				tried += 1
				check(not sim.can_plant(t) and not sim.can_place("bench", t, 0) and not Land.fits(sim, Land.BOARDS, t) and not main.open_at_home(t), "%s is bare shell, and stays so" % t)
	print("SHAPES %d squares of bare shell" % tried)


## Whoever is about at home, for a while, in the gardens there are.
func case_nobody_floats() -> void:
	var s := sloping([["lantern", 1, 1]])
	s.crabs = preload("res://tests/homes.gd").full(Content.new()).crabs
	await open_home(s)
	main.ideas_on = false
	stand(Vector2i(3, 2))
	var on := {}
	var astray := {}
	for i in 400:
		await wait(0.1)
		for p: SmallCrabs.Pal in main.crabs.at_home.pals:
			if p.node.visible and p.rides == null and p.perch.is_empty():
				on[sim.terrace_of(p.tile)] = true
				if sim.terrace_of(p.tile) == "":
					astray[p.tile] = p.c.kind
	check(astray.is_empty(), "small crabs keep to the gardens, not %s" % [astray])
	check(not on.is_empty(), "and go about in %s" % [on.keys()])
	print("SHAPES small crabs went about in %s" % [on.keys()])
