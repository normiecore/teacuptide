extends "res://tests/home_base.gd"
## Ladders, ziplines and rope baskets: where they can go, putting a pair up one post at a time, riding, and taking them down.
## Give it a folder after `--`, and a real display, for pictures.


func play() -> void:
	RenderingServer.render_loop_enabled = pictures == ""
	sim.state.bag.materials.merge({"planks": 20, "rope": 20}, true)
	for id: String in ["terrace_2", "terrace_3", "terrace_4", "terrace_5", "terrace_6", "terrace_7", "terrace_8"]:
		if id not in sim.state.home.terraces:
			sim.state.home.terraces.append(id)
			main.home.open_terrace(id)
	main.home.refresh()
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["rules", "raised", "ladder", "basket", "halfway", "zip", "walking", "by_hand", "apart"]:
		await call(part)
		clear()


## Only what is saved is drawn, which is most of the time a picture takes. It needs --fixed-fps.
func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await super(what)
	RenderingServer.render_loop_enabled = false


func clear() -> void:
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.bag.stored_items = []
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40, "planks": 30, "rope": 30}
	main.home.refresh()
	main.walker.enter(Vector2i(5, 5), main.home.tile_middle, main.open_at_home)


## A pair made from the satchel and put up at once.
func pair(id: String, a: Vector2i, b: Vector2i) -> Array:
	Patterns.learn(sim, id, main.clock.now())
	check(sim.make(id), "%s can be made" % id)
	var out := []
	for tile: Vector2i in [a, b]:
		out.append(sim.place_stored(id, tile, 0, main.clock.now()))
		check(not out[-1].is_empty(), "a post of %s stands at %s" % [id, tile])
	main.home.refresh()
	return out


func rules() -> void:
	var a := Vector2i(1, 4)
	var b := Vector2i(1, -12)
	check(RopePosts.why(sim, RopePosts.BASKET, a, b) == "", "a basket goes from the first terrace to the last: %s" % RopePosts.look_along(sim, RopePosts.BASKET, a, b))
	check(RopePosts.why(sim, RopePosts.BASKET, a, Vector2i(2, 4)) == "near", "not to the next square")
	check(RopePosts.why(sim, RopePosts.ZIP, a, Vector2i(5, 2)) == "level", "a zipline needs a slope")
	check(RopePosts.why(sim, RopePosts.ZIP, a, Vector2i(1, -6)) == "", "and has one from the third terrace: %s" % RopePosts.look_along(sim, RopePosts.ZIP, a, Vector2i(1, -6)))
	put("hut", Vector2i(0, 0))
	check(RopePosts.look_along(sim, RopePosts.BASKET, a, b).get("id") == "hut", "a hut is in the way, and is said to be")
	var made := pair(RopePosts.BASKET, a, b)
	check(RopePosts.numbers(made[0]) == RopePosts.numbers(made[1]) and RopePosts.ways(sim)[0].wrong.why == "thing", "so no rope goes up")
	var again := pair(RopePosts.BASKET, Vector2i(4, 4), Vector2i(4, -12))
	check(RopePosts.numbers(again[0]) != RopePosts.numbers(made[0]), "another pair has another number")
	check(RopePosts.ways(sim).size() == 2, "and is another way")
	sim.put_away(again[0])
	check(RopePosts.ways(sim).size() == 1, "in the satchel it has no rope")
	var back := sim.place_stored(RopePosts.BASKET, Vector2i(5, 4), 0, main.clock.now())
	check(RopePosts.numbers(back) == RopePosts.numbers(again[1]), "and it remembers the other one")
	clear()
	check(not sim.can_place(Ladders.ID, Vector2i(2, 2), 0), "no ladder on the level")
	check(sim.can_place(Ladders.ID, Vector2i(2, 0), 0), "one against the ledge")
	check(not sim.can_place(Ladders.ID, Vector2i(2, -1), 2), "and not hanging from the top of it")
	var chain := RopePosts.stand(sim, RopePosts.BASKET, [Vector2i(5, 4), Vector2i(6, -2), Vector2i(3, -12)], main.clock.now())
	check(chain.size() == 3 and RopePosts.ways(sim).size() == 2, "ground can come with a way of three posts")
	check(not chain.is_empty() and not RopePosts.can_part(sim, chain[0]), "which nobody made, so it gives nothing back")
	check(not Ladders.stand(sim, Vector2i(2, 0), 0, main.clock.now()).is_empty(), "and with a ladder")


## A ledge that is only there because the player has raised the ground. The home is opened again, and the ladder still stands.
func raised() -> void:
	var second := Sim.new(sim.content, 3)
	second.resume(preload("res://tests/homes.gd").full(sim.content), main.clock.now())
	second.state.home.items = []
	second.state.home.plants = []
	second.state.home.terraces = Shell.SECOND.keys()
	second.state.shell = Shell.fresh().merged({"nth": 2, "steps": {"terrace_2": 2, "terrace_3": 2, "terrace_4": -2}}, true)
	var stood := 0
	for level: String in second.state.home.terraces:
		for tile: Vector2i in second.tiles_of(level):
			for turn in 4:
				var beyond := second.terrace_of(tile + Rims.SIDES[turn])
				if stood < 8 and beyond != "" and not Ladders.is_rise(Shell.top({}, beyond) - Shell.top({}, level)) and not Ladders.stand(second, tile, turn, main.clock.now()).is_empty():
					stood += 1
	check(stood == 8, "ladders stand where the ground was raised: %d" % stood)
	var said := Mend.home(second.state, sim.content, main.clock.now())
	check(second.state.home.items.size() == stood, "and still do when the home is opened: %s" % said)


func ladder() -> void:
	var one := put(Ladders.ID, Vector2i(2, 0), 0)
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	await wait(0.6)
	await picture("ladder")
	await tap_thing(Ladders.ID, Vector3(0, 0.6, -0.35))
	var climbed := {"yes": false}
	await until(func() -> bool:
		if main.person.action == "climb":
			climbed.yes = true
		return climbed.yes, "they climb it")
	await picture("climbing")
	await until(func() -> bool: return main.walker.tile == Vector2i(2, -1) and not main.walker.is_walking(), "and are at the top")
	check(main.person.action == "", "where they stand")
	main.furniture.sets.ropes.touch(one, Vector2.ZERO)
	await until(func() -> bool: return main.walker.tile == Vector2i(2, 0) and not main.walker.is_walking(), "and down again")
	await until(func() -> bool: return sim.seen("used:" + Ladders.ID), "it has been used")


func rides() -> bool:
	return main.home.ropes.is_riding(main.person)


func basket() -> void:
	var posts := pair(RopePosts.BASKET, Vector2i(1, 3), Vector2i(1, -12))
	main.walker.enter(Vector2i(3, 3), main.home.tile_middle, main.open_at_home)
	await wait(1.0)
	await picture("basket")
	await tap_thing(RopePosts.BASKET, Vector3(0, 0.9, -0.44))
	await until(rides, "they get into the basket")
	await until(func() -> bool: return main.person.action == "floor", "and sit down")
	await wait(0.8)
	await picture("basket_up")
	await wait(3.0)
	await picture("basket_over")
	await until(func() -> bool: return not rides() and not main.walker.is_walking(), "it gets there", 40.0)
	check(sim.terrace_of(main.walker.tile) == "terrace_4", "on the last terrace (%s)" % main.walker.tile)
	check(main.person.action == "" and main.person.position.distance_to(main.walker._spot(main.walker.tile)) < 0.05, "and they stand on the ground")
	await picture("basket_there")
	main.furniture.sets.ropes.touch(posts[0], Vector2.ZERO)
	await until(rides, "the same post brings them back from there", 40.0)
	await wait(2.5)
	await tap_at(Vector2(195, 400))
	await until(func() -> bool: return not rides() and sim.terrace_of(main.walker.tile) == "terrace_1", "a touch leaves out the rest", 1.5)
	main.furniture.sets.ropes.touch(posts[1], Vector2.ZERO)
	await until(rides, "once more", 40.0)
	await wait(1.5)
	sim.put_away(posts[1])
	main.home.refresh()
	await until(func() -> bool: return not main.walker.is_walking() and main.open_at_home(main.walker.tile), "if it is taken down on the way they are on the ground")
	check(main.person.action == "", "and stand there")


## A row of three posts is one ride, and from the one in the middle they go on the way they came.
func halfway() -> void:
	var posts := RopePosts.stand(sim, RopePosts.BASKET, [Vector2i(1, 3), Vector2i(1, -5), Vector2i(1, -12)], main.clock.now())
	check(posts.size() == 3, "three posts stand in a row")
	if posts.size() < 3:
		return
	main.home.refresh()
	main.walker.enter(Vector2i(2, 3), main.home.tile_middle, main.open_at_home)
	var ropes: Node = main.furniture.sets.ropes
	var arrives := func(post: Dictionary, what: String) -> void:
		await until(rides, what, 40.0)
		await until(func() -> bool: return not rides() and not main.walker.is_walking(), what + " and get off", 60.0)
		check((main.walker.tile - Sim.tile_of(post)).length_squared() <= 2, "%s: %s" % [what, main.walker.tile])
		check(main.home.ropes._cars.values().all(func(c: Dictionary) -> bool: return c.rider == null), "and nobody is left in a basket")
	ropes.touch(posts[2], Vector2.ZERO)
	await until(func() -> bool: return rides() and main.person.position.z < main.home.tile_middle(Vector2i(1, -6)).z, "they ride on past the middle", 60.0)
	await picture("halfway")
	await arrives.call(posts[2], "to the far end")
	ropes.touch(posts[1], Vector2.ZERO)
	await arrives.call(posts[1], "back to the middle")
	ropes.touch(posts[1], Vector2.ZERO)
	await arrives.call(posts[0], "and on to the first")
	ropes.touch(posts[0], Vector2.ZERO)
	await until(rides, "once more the whole way", 40.0)
	await wait(1.0)
	await tap_at(Vector2(195, 400))
	await until(func() -> bool: return not rides() and (main.walker.tile - Sim.tile_of(posts[2])).length_squared() <= 2, "a touch leaves out all of it", 1.5)
	# Two who set off from both ends meet in the middle, and both get there.
	var ways: RopeWays = main.home.ropes
	var line := ways.row(posts[0])
	var out := []
	for going: Array in [[0, 2], [2, 0]]:
		var who := PersonModel.new()
		main.home.add_child(who)
		who.position = main.home.tile_middle(Sim.tile_of(line.posts[going[0]]))
		out.append([ways.board(who, RopeWays.legs(line, going[0], going[1])), main.home.tile_middle(Sim.tile_of(line.posts[going[1]])), false])
	for i in 4000:
		for one: Array in out:
			one[2] = one[2] or ways.carry(one[0], one[1], 1.0 / 30.0)
		ways.step(1.0 / 30.0)
	check(out.all(func(one: Array) -> bool: return one[2]), "two who meet halfway both get there")
	for one: Array in out:
		one[0].who.queue_free()


func zip() -> void:
	var posts := pair(RopePosts.ZIP, Vector2i(4, 4), Vector2i(1, -6))
	main.walker.enter(Vector2i(0, -5), main.home.tile_middle, main.open_at_home)
	await wait(1.0)
	await picture("zip")
	main.furniture.sets.ropes.touch(posts[0], Vector2.ZERO)
	check(not main.walker.is_walking() and main.hud.toast_text() != "", "the lower post says that it only goes down")
	main.furniture.sets.ropes.touch(posts[1], Vector2.ZERO)
	await until(rides, "they take the seat", 40.0)
	await until(func() -> bool: return main.person.action == "swing", "and hold on")
	await wait(2.2)
	await picture("zip_on")
	await until(func() -> bool: return not rides() and not main.walker.is_walking(), "it gets there", 40.0)
	check(sim.terrace_of(main.walker.tile) == "terrace_1", "at the bottom")
	await until(func() -> bool: return main.home.ropes._cars.values()[0].at == 0.0 and main.home.ropes._cars.values()[0].low == 1.0, "the seat goes back up by itself", 60.0)


func walking() -> void:
	var w: Walker = main.walker
	w.enter(Vector2i(1, 4), main.home.tile_middle, main.open_at_home)
	var far := Vector2i(1, -13)
	var on_foot := w.find_path(w.tile, {far: true}, {}, {}, true)
	pair(RopePosts.BASKET, Vector2i(1, 3), Vector2i(1, -12))
	var now := w.find_path(w.tile, {far: true}, {}, {}, true)
	print("        on foot %d squares, and with a basket %d" % [on_foot.size(), now.size()])
	w.ropes = false
	check(w.find_path(w.tile, {far: true}, {}, {}, true).size() >= on_foot.size(), "nobody else is sent by rope")
	w.ropes = true
	var near := w.find_path(w.tile, {Vector2i(1, 1): true}, {}, {}, true)
	check(near.size() <= 4, "and nobody rides to go round the corner")


## The whole of it with a finger: make, set down, walk, and set down the other.
func by_hand() -> void:
	await recentre()
	var first := await make_by_hand(RopePosts.BASKET)
	check(not first.is_empty() and sim.stored_count(RopePosts.BASKET) == 1, "one post stands, and the other is in the satchel")
	if first.is_empty():
		return
	await wait(1.0)
	await picture("first_post")
	main.walker.go([Vector2i(2, -11)] as Array[Vector2i], false)
	await until(func() -> bool: return not main.walker.is_walking(), "they walk to the other end", 30.0)
	await wait(1.0)
	main.furniture.sets.ropes.touch(first, Vector2.ZERO)
	await until(func() -> bool: return main.hud.cloth.open and main.hud.cloth.out > 0.95, "a touch on the post brings up the other one")
	await wait(0.6)
	await picture("other_post")
	main.hands.finger = Vector2(195, 400)
	await close_cloth()
	main.hands.take_out("stored", RopePosts.BASKET)
	for i in 30:
		main.hands.finger = Vector2(195, 400)
		await process_frame
	await wait(0.5)
	await picture("carrying")
	check(main.home.ropes._reach != null, "a string lies round where a rope would reach")
	check(main.home.ropes._try != null or main.hud.toast_text() != "", "and the rope shows, or why not is said")
	main.hands.let_go()
	await wait(1.5)
	check(main.home.ropes._reach == null and main.home.ropes._try == null, "all that goes again")


func apart() -> void:
	var before: Dictionary = sim.state.bag.materials.duplicate()
	var posts := pair(RopePosts.ZIP, Vector2i(4, 4), Vector2i(1, -6))
	check(sim.state.bag.materials != before, "a pair costs something")
	sim.put_away(posts[1])
	check(RopePosts.take_apart(sim, posts[0]), "taken apart with the other in the satchel")
	check(sim.state.bag.materials == before and sim.state.home.items.is_empty() and sim.stored_count(RopePosts.ZIP) == 0, "both are gone and all of it is back")
	sim.make(RopePosts.ZIP)
	sim.make(RopePosts.ZIP)
	sim.unmake(RopePosts.ZIP)
	sim.unmake(RopePosts.ZIP)
	check(sim.state.bag.materials == before and sim.stored_count(RopePosts.ZIP) == 0, "one that was never put down costs nothing")
