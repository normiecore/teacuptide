extends "res://tests/home_base.gd"
## A garden full of plants can still be walked in: people go round a plant if that is near, between them if it isn't, and
## never through what is built.

const LOW := ["sea_daisy", "taro", "silver_grass"]
const ALL := ["sea_daisy", "taro", "ginger", "banana", "lilly_pilly", "coconut"]


func play() -> void:
	sim.state.home.terraces = Shell.FIRST.keys()
	main.home.refresh()
	round_if_near()
	await planted_under_you()
	await full_terraces()
	await by_touch()
	await pots_upstairs()
	built_things_still_stand()


func clear() -> void:
	main.walker.stop()
	sim.state.home.items = []
	sim.state.home.plants = []
	main.home.refresh()


func fill(ids: Array, tiles: Array) -> void:
	var n := 0
	for t: Vector2i in tiles:
		if sim.can_plant(t):
			plant(ids[n % ids.size()], t)
			n += 1
	check(n > 1, "there is something planted")


func stand(tile: Vector2i) -> void:
	main.walker.enter(tile, main.home.tile_middle, main.open_at_home)


## Walks there and looks on every frame how near they come to the middle of what grows, and to where they should be.
func go(to: Vector2i, beside: bool) -> float:
	var least := INF
	main.walker.go([to] as Array[Vector2i], beside)
	var left := 4000
	while main.walker.is_walking() and left > 0:
		left -= 1
		await process_frame
		for p: Dictionary in sim.state.home.plants:
			var off: Vector3 = main.person.position - main.home.tile_middle(Sim.tile_of(p))
			if absf(off.y) < 0.6:
				least = minf(least, Vector2(off.x, off.z).length())
	check(left > 0, "they get there")
	return least


func round_if_near() -> void:
	clear()
	plant("taro", Vector2i(2, 2))
	stand(Vector2i(2, 4))
	main.walker.go([Vector2i(2, 0)] as Array[Vector2i], false)
	check(Vector2i(2, 2) not in main.walker._path and main.walker._path.back() == Vector2i(2, 0), "one plant is walked round: %s" % [main.walker._path])
	clear()
	fill(LOW, range(-1, 7).map(func(x: int) -> Vector2i: return Vector2i(x, 2)))
	stand(Vector2i(2, 4))
	main.walker.go([Vector2i(2, 0)] as Array[Vector2i], false)
	check(main.walker._path == [Vector2i(2, 3), Vector2i(2, 2), Vector2i(2, 1), Vector2i(2, 0)], "a row right across is walked through: %s" % [main.walker._path])
	check(main.walker.is_way_open(), "and nobody is sent off it")
	check(main.walker.find_path(Vector2i(2, 4), {Vector2i(2, 0): true}).is_empty(), "animals still go by open ground")
	main.walker.stop()


func planted_under_you() -> void:
	clear()
	stand(Vector2i(3, 3))
	plant("taro", Vector2i(3, 3))
	main.hands._make_room()
	await until(func() -> bool: return not main.walker.is_walking(), "a step aside")
	var off: float = main.person.position.distance_to(main.home.tile_middle(Vector2i(3, 3)))
	check(main.walker.tile == Vector2i(3, 3) and off > 0.25, "whoever stands where a seed goes in steps to one side: %.2f" % off)
	check(main.walker.is_way_open(), "and may stay there")


func full_terraces() -> void:
	for level: String in Shell.FIRST:
		clear()
		var tiles: Array[Vector2i] = sim.tiles_of(level)
		fill(ALL, tiles)
		stand(tiles[0])
		for to: Vector2i in [tiles[-1], tiles[tiles.size() / 2], tiles[0]]:
			var least := await go(to, true)
			var gap: Vector2i = (main.walker.tile - to).abs()
			check(maxi(gap.x, gap.y) <= 1 and sim.terrace_of(main.walker.tile) == level, "%s, full: they reach %s, not %s" % [level, to, main.walker.tile])
			check(least > 0.2, "%s: and pass beside what grows, not through it (%.2f)" % [level, least])


## Up to a full terrace from below, by touching a plant that needs nothing.
func by_touch() -> void:
	clear()
	var level: String = Shell.FIRST.keys()[1]
	var tiles: Array[Vector2i] = sim.tiles_of(level)
	fill(LOW, tiles)
	for p: Dictionary in sim.state.home.plants:
		p.stage = 0
	stand(Vector2i(2, 4))
	main.home.refresh()
	await wait(1.0)
	var middle: Vector2i = tiles[tiles.size() / 2]
	var one := sim.plant_at(middle)
	sim.care(one, main.clock.now())
	check(not sim.can_care(one) and not sim.has_gift(one, main.clock.now()), "it needs nothing")
	main._slid = 0.0
	main._tend(one)
	await until(func() -> bool: return not main.walker.is_walking(), "they walk")
	var gap: Vector2i = (main.walker.tile - middle).abs()
	check(maxi(gap.x, gap.y) <= 1, "touching a plant goes to it: %s from %s" % [main.walker.tile, middle])
	await picture("full_terrace")


func pots_upstairs() -> void:
	clear()
	var level: String = Shell.FIRST.keys()[1]
	var tiles: Array[Vector2i] = sim.tiles_of(level)
	for t: Vector2i in tiles:
		put("clay_pot", t)
	stand(Vector2i(2, 4))
	await go(tiles[-1], true)
	var gap: Vector2i = (main.walker.tile - tiles[-1]).abs()
	check(maxi(gap.x, gap.y) <= 1, "a terrace full of pots is walked in, too: %s" % main.walker.tile)


func built_things_still_stand() -> void:
	clear()
	for x in range(-1, 7):
		if sim.can_place("picket_fence", Vector2i(x, 2), 0):
			put("picket_fence", Vector2i(x, 2))
	check(main.among_at_home(Vector2i(2, 2)) == 0 and not main.can_stand_at_home(Vector2i(2, 2)), "nobody walks through a fence")
