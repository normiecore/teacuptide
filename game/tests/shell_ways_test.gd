extends "res://tests/slope_test.gd"
## The ladders, baskets and ziplines that come with a shell, each used once and by touch.
##   NTH=6 scripts/test.py shell_ways
## Also run with: NTH=3
## Also run with: NTH=4
## Also run with: NTH=5
## Give it a folder after `--`, and a real display, for pictures.


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", "ladders_are_climbed,ropes_are_ridden")
	if not OS.has_environment("NTH"):
		OS.set_environment("NTH", "6")


func open_with_ways() -> void:
	await open_sloping()
	ShellWays.put_up(sim, [], main.clock.now())
	main.home.refresh()
	await wait(0.5)


func ways(rope: bool) -> Array:
	return ShellWays.all(Shell.nth(sim.state)).filter(func(w: Dictionary) -> bool: return (w.id == Ladders.ID) != rope)


func at(id: String, tile: Vector2i) -> Dictionary:
	var found: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id and Sim.tile_of(i) == tile)
	check(not found.is_empty(), "a %s stands at %s" % [id, tile])
	return found[0] if found else {}


func case_ladders_are_climbed() -> void:
	await open_with_ways()
	for way: Dictionary in ways(false):
		var one := at(way.id, way.tiles[0])
		main.walker.enter(main.free_tile_near(way.tiles[0] * 2 - way.tiles[1]), main.home.tile_middle, main.open_at_home)
		await wait(4.0)  # The view follows.
		await picture("way_ladder_%d_%d" % [way.tiles[0].x, way.tiles[0].y])
		if one.is_empty():
			continue
		await tap_at(await spot(int(one.uid)))
		await until(func() -> bool: return main.person.action == "climb", "%s: a touch and they climb" % way.tiles[0], 20.0)
		await until(func() -> bool: return main.walker.tile == way.tiles[1] and not main.walker.is_walking(), "%s: up to %s" % way.tiles, 20.0)
		check(absf(main.person.position.y - main.home.tile_middle(way.tiles[1]).y) < 0.05, "%s: their feet are on the ground there" % way.tiles[1])


func case_ropes_are_ridden() -> void:
	await open_with_ways()
	check(RopePosts.ways(sim).all(func(w: Dictionary) -> bool: return w.wrong.is_empty()), "every rope has a free way")
	for way: Dictionary in ways(true):
		var tiles: Array = way.tiles.duplicate()
		if way.id == RopePosts.ZIP and main.home.tile_middle(tiles[0]).y < main.home.tile_middle(tiles[-1]).y:
			tiles.reverse()
		stand(main.free_tile_near(tiles[0]))
		await wait(1.0)
		await picture("way_%s" % way.id)
		for i in range(1, tiles.size()):
			var post := at(way.id, tiles[i - 1])
			if post.is_empty():
				return
			if i == 1:
				await tap_at(await spot(int(post.uid)))
				await until(func() -> bool: return main.home.ropes.is_riding(main.person), "%s: a touch and they get in" % tiles[0], 30.0)
				await wait(3.0)
				await picture("way_%s_over" % way.id)
			elif (main.walker.tile - tiles[-1]).length() < 2.5:
				break
			elif not main.home.ropes.is_riding(main.person):  # The post they want to get to brings the basket as well.
				main.furniture.sets.ropes.touch(at(way.id, tiles[i]), Vector2.ZERO)
				await until(func() -> bool: return main.home.ropes.is_riding(main.person), "%s: and on from the one halfway" % tiles[i - 1], 30.0)
			await until(func() -> bool: return not main.home.ropes.is_riding(main.person) and not main.walker.is_walking(), "%s: it gets there" % tiles[i], 60.0)
			print("WAYS rode to %s, now at %s" % [tiles[i], main.walker.tile])
		check((main.walker.tile - tiles[-1]).length() < 2.5, "they are at the last post, %s, and not at %s" % [tiles[-1], main.walker.tile])
