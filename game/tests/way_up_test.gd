extends "res://tests/home_base.gd"
## Ledges that are too high to step up: a ladder is offered at the foot, nobody is ever shut in, and homes from before have theirs.
## Give it a folder after `--`, and a real display, for pictures.

const ALL := ["terrace_2", "terrace_3", "terrace_4", "terrace_5", "terrace_6", "terrace_7", "terrace_8"]


func play() -> void:
	RenderingServer.render_loop_enabled = pictures == ""
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["low", "offer", "short", "stored", "down", "old_home", "guest", "shells", "crab"]:
		clear()
		await call(part)


func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await super(what)
	RenderingServer.render_loop_enabled = false


## The first shell with every garden and no ladder anywhere.
func clear() -> void:
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.bag.stored_items = []
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	sim.mark_seen(WayUp.DONE % 1)
	for id: String in ALL:
		if id not in sim.state.home.terraces:
			sim.state.home.terraces.append(id)
			main.home.open_terrace(id)
	main.home.refresh()
	main.arrange.something_new()
	main.walker.enter(Vector2i(5, 5), main.home.tile_middle, main.open_at_home)


func still() -> bool:
	return not main.walker.is_walking()


func ladders() -> Array:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Ladders.ID)


func offered() -> bool:
	return main.arrange._beside.get("key", "") == WayUp.KEY and main.arrange.tokens.size() == 1


func middle_of(garden: String) -> Vector2i:
	var all: Array = sim.tiles_of(garden)
	return all[all.size() / 2]


## The first hour's steps are as they were.
func low() -> void:
	for garden: String in ["terrace_2", "terrace_3", "terrace_4"]:
		main.walker.go([middle_of(garden)] as Array[Vector2i], false)
		await until(still, "they stop")
		check(sim.terrace_of(main.walker.tile) == garden, "%s is reached with no ladder" % garden)


func offer() -> void:
	var to := middle_of("terrace_5")
	main.walker.go([to] as Array[Vector2i], false)
	var sent: int = main.walker.errand
	await until(offered, "a ladder is offered at the foot")
	check(main.walker.errand != sent, "whoever sent them is let off")
	check(sim.terrace_of(main.walker.tile) != "terrace_5" and ladders().is_empty(), "and nothing has happened yet")
	var foot: Vector2i = main.walker.tile
	await wait(0.6)
	await picture("offer")
	main.arrange.press_at(main.arrange.tokens[0].at)
	await until(func() -> bool: return ladders().size() == 1, "a touch puts one up")
	check(sim.state.bag.materials.driftwood == 37 and sim.state.bag.materials.fibre == 38, "for what it costs")
	check(foot in Ladders.ends(ladders()[0]), "where they stand")
	await wait(2.0)
	await picture("putting_up")
	var climbed := {"yes": false}
	await until(func() -> bool:
		climbed.yes = climbed.yes or main.person.action == "climb"
		return main.walker.tile == to, "and then they go on to where they were going", 60.0)
	check(climbed.yes or pictures != "", "by the ladder")  # A picture is taken while they climb.
	await picture("up_there")


func short() -> void:
	sim.state.bag.materials = {"driftwood": 1, "stone": 0, "fibre": 0}
	main.walker.go([middle_of("terrace_5")] as Array[Vector2i], false)
	await until(offered, "it is offered without the wood as well")
	await wait(0.6)
	await picture("short")
	main.arrange.press_at(main.arrange.tokens[0].at)
	await until(func() -> bool: return main.hud.cloth.open and main.satchel.mode == "making", "and a touch shows what it takes")
	check(ladders().is_empty(), "nothing stands")
	await wait(0.6)
	await picture("its_page")
	main.hud.cloth.open = false
	await wait(0.6)


func stored() -> void:
	sim.state.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}
	sim.state.bag.stored_items.append({"id": Ladders.ID, "from_place": "long_sand", "skin": null})
	main.walker.go([middle_of("terrace_7")] as Array[Vector2i], false)
	await until(offered, "one in the satchel is offered")
	main.way_up.tapped(main.way_up._rect(main.way_up._pale, 1.0).get_center())
	await until(func() -> bool: return ladders().size() == 1, "a touch on the pale one puts that up")
	check(sim.state.bag.stored_items.is_empty(), "and it is out of the satchel")


## The ladder they came by is gone, and there is no wood. Nothing leads out of the side gardens, so they scramble.
func down() -> void:
	for garden: String in ["terrace_5", "terrace_7"]:
		sim.state.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}
		main.walker.enter(middle_of(garden), main.home.tile_middle, main.open_at_home)
		await wait(0.3)
		check(main.way_up.is_cut_off(), "%s is shut in" % garden)
		main.walker.go([Vector2i(2, 4)] as Array[Vector2i], false)
		await until(func() -> bool: return main.walker.tile == Vector2i(2, 4), "out of %s all the same" % garden, 60.0)
		check(not offered() and ladders().is_empty(), "with nothing asked of them")
	var guest: Callable = main.walker.needs_ladder  # Somebody who can't put one up slides down.
	main.walker.needs_ladder = Callable()
	main.walker.enter(middle_of("terrace_3"), main.home.tile_middle, main.open_at_home)
	var slid := {"yes": false}
	main.walker.go([middle_of("terrace_5")] as Array[Vector2i], false)
	await until(func() -> bool:
		slid.yes = slid.yes or main.person.action == "floor"
		return main.walker.tile == middle_of("terrace_5"), "a guest gets down", 40.0)
	check(slid.yes, "sitting")
	check(main.person.action == "", "and is on their feet after it")
	main.walker.needs_ladder = guest


## Every garden had something in it, and could only be climbed to.
func old_home() -> void:
	sim.state.steps_seen.erase(WayUp.DONE % 1)
	await until(func() -> bool: return not ladders().is_empty(), "a home from before gets its ladders")
	var start: Vector2i = main.free_tile_near(Vector2i(5, 5))
	var near: Dictionary = main.walker.reach(start, Walker.Bare.NONE)
	for garden: String in sim.state.home.terraces:
		check(near.has(middle_of(garden)), "%s can be walked to and back" % garden)
	check(ladders().size() <= 4, "with no more than it takes: %d" % ladders().size())
	check(sim.state.bag.materials.driftwood == 40, "for nothing")
	check(not ladders().any(func(l: Dictionary) -> bool: return RopePosts.can_part(sim, l)), "so they give nothing back")
	var n := ladders().size()
	sim.put_away(ladders()[0])
	main.home.refresh()
	await wait(3.0)
	check(ladders().size() == n - 1, "only once")
	await picture("old_home")
	if pictures != "":
		main.walker.go([middle_of("terrace_6")] as Array[Vector2i], false)
		await until(func() -> bool: return main.person.action == "climb" and main.person.position.y > 11.0, "they climb one", 60.0)
		await picture("on_the_way")


## Whoever can't put one up is never cut off.
func guest() -> void:
	var one := Walker.new(main.person)
	one._middle = main.home.tile_middle
	one._open = main.open_at_home
	check(one.reach(Vector2i(5, 5), Walker.Bare.BOTH).has(middle_of("terrace_5")), "a guest gets up")
	one.tile = Vector2i(5, 5)
	check(one.has_way([middle_of("terrace_5")] as Array[Vector2i]), "also by themselves")
	check(not main.walker.has_way([middle_of("terrace_5")] as Array[Vector2i]), "and the player needs a ladder")
	main.mode = main.Mode.MOVING
	check(main.walker.has_way([middle_of("terrace_5")] as Array[Vector2i]), "but not in a scene")
	main.mode = main.Mode.HOME


## With nothing on them, all shells can be walked with what they come with.
func shells() -> void:
	for n in range(2, 7):
		var second := Sim.new(sim.content, 3)
		second.start_new(main.clock.now())
		second.state.home.items = []
		second.state.home.plants = []
		second.state.shell = Shell.fresh().merged({"nth": n}, true)
		second.state.home.terraces = (Shell.SECOND if n == 2 else Shell.NEWER[n].high).keys()
		ShellWays.put_up(second, [], main.clock.now())
		var home := Home.new()
		root.add_child(home)
		home.build(main.look, second)
		home.refresh()
		var one := Walker.new(null)
		one.ropes = true
		one._middle = home.tile_middle
		one._open = func(t: Vector2i) -> bool: return second.terrace_of(t) != "" and second.item_at(t).is_empty()
		var start: Vector2i = second.tiles_of(second.state.home.terraces[0])[0]
		var near := one.reach(start, Walker.Bare.NONE)
		var whole := one.reach(start, Walker.Bare.BOTH)
		var gone := whole.keys().filter(func(t: Vector2i) -> bool: return not near.has(t)).map(func(t: Vector2i) -> String: return second.terrace_of(t))
		check(gone.is_empty(), "shell %d: every garden has a way up, not so: %s" % [n, gone])
		home.queue_free()
		await process_frame


## A small crab walks up a high side and down it again, and doesn't fly.
func crab() -> void:
	var one: Dictionary = preload("res://tests/homes.gd").full(main.content).crabs.mine[2].merged({"out": true}, true)
	sim.crabs.data.mine = [one]
	main.crabs._show_home()
	await until(func() -> bool: return main.crabs.at_home.pals.size() > 0, "a small crab is about", 30.0)
	var small: SmallCrabs = main.crabs.at_home
	var p: SmallCrabs.Pal = small.pals[0]
	if pictures != "":
		main.walker.enter(p.tile + Vector2i(1, 1), main.home.tile_middle, main.open_at_home)
		main.view.zoom = 0.6
		main.view.cut()
		small.go(p, Vector2i(p.tile.x, -2))
		await until(func() -> bool: return p.hop.has("climb"), "it comes to the side", 60.0)
		main.walker.enter(main.home.tile_at(p.hop.from) + Vector2i(0, 2), main.home.tile_middle, main.open_at_home)
		main.view.zoom = 0.6
		main.view.cut()
		await until(func() -> bool:
			return absf(p.node.rotation.x) > 1.5 and p.hop.t > 0.5, "and is on it", 60.0)
		await picture("crab_climbing")
		main.view.zoom = 1.0
		main.walker.enter(Vector2i(8, 4), main.home.tile_middle, main.open_at_home)
	for to: Vector2i in [middle_of("terrace_3"), Vector2i(3, 3)]:
		var seen := {"climbed": false, "flew": false, "upright": false, "shown": false}
		await until(func() -> bool:
			if p.path.is_empty() and p.hop.is_empty() and p.tile != to:
				small.go(p, to)
			if p.hop.has("climb"):
				seen.climbed = true
				seen.upright = seen.upright or absf(absf(p.node.rotation.x) - PI * 0.5) < 0.05
			elif not p.hop.is_empty() and absf(p.hop.to.y - p.hop.from.y) > SmallCrabs.CLIMBS:
				seen.flew = true
			return p.tile == to and p.hop.is_empty(), "it gets to %s" % to, 90.0)
		check(seen.climbed and seen.upright and not seen.flew, "on its feet all the way: %s" % seen)
		await wait(0.3)
		check(p.node.rotation.x == 0.0 and p.paces_at == Vector3.INF, "and level again after it")
		check(is_finite(p.whole._speed) and is_finite(p.whole._going.x), "with legs that know where they are")
