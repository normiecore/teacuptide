extends "res://tests/faults.gd"
## Faults found among the animals and small crabs in a garden with rooms and floors above in it.

const TIMBER := "wall_timber+shingle"


func square(from: Vector2i, wide: int, deep: int) -> Array:
	var out := []
	for x in wide:
		for y in deep:
			out.append(from + Vector2i(x, y))
	return out


func draw(tiles: Array, what := TIMBER) -> void:
	sim.state.bag.materials.merge({"driftwood": 400, "stone": 400, "fibre": 400}, true)
	for t: Vector2i in tiles:
		check(Groundwork.change(sim, what, t, main.clock.now()) == "", "%s is drawn at %s" % [what, t])
	House.settle(sim)
	main.home.refresh()


## A room with a floor above it.
func tall(from: Vector2i, wide: int, deep: int) -> void:
	draw(square(from, wide, deep))
	draw(square(from, wide, deep).map(House.up))


func put(id: String, tile: Vector2i, look := {}) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null}.merged({"look": look} if not look.is_empty() else {}))
	var item := sim.place_stored(id, tile, 0, main.clock.now())
	check(not item.is_empty(), "the %s goes to %s" % [id, tile])
	main.home.refresh()
	return item


func clay(glaze := "") -> Dictionary:
	return {"rings": Pottery.low(Pottery.lump()), "glaze": glaze, "bands": []}


func stand(t: Vector2i) -> void:
	main.walker.enter(t, main.home.tile_middle, main.open_at_home)


## A tile of a room, on either floor, with nothing on it.
func free_in(tiles: Array) -> Vector2i:
	return tiles.filter(func(t: Vector2i) -> bool: return main.open_at_home(t))[-1]


## A quokka that is grown, has a name and has had a bowl and a nest, unless `more` says otherwise.
func quokka(more := {}) -> Dictionary:
	var now: float = main.clock.now()
	var c := Kin.arrive(sim, now)
	Kin.meet(sim, c, now)
	c.merge({"name": "Pocket", "age": "grown", "shared": 3, "made": {"bowl": Pottery.tidy(clay()), "nest": Pottery.tidy(clay())}}.merged(more, true), true)
	return c


func one_of(c: Dictionary) -> Critters.One:
	return main.kin._one_of(int(c.uid))


func is_here(c: Dictionary) -> void:
	await until(func() -> bool: return one_of(c) != null, "it is in the garden")


## Puts it down here, with nothing on its mind.
func move_to(c: Dictionary, t: Vector2i) -> void:
	var one := one_of(c)
	main.kin._errand.clear()
	one.path.clear()
	one.on_step = {}
	one.flight = {}
	one.spot = "ground"
	one.tile = t
	one.node.position = main.home.tile_middle(t)
	one.range_ = main.kin.out._reach(one, {})
	one.wait = 60.0


## Steps through a wall by whoever `ones` gives, for so long or until `done`. Whoever is drawn small isn't seen to go through.
func through_walls(ones: Callable, seconds: float, done := func() -> bool: return false) -> Array:
	var was := {}
	var out := []
	var t := 0.0
	while t < seconds and not done.call():
		await process_frame
		t += root.get_process_delta_time()
		for one: Critters.One in ones.call():
			var p := one.node.position
			var tile := Vector2i(roundi(p.x + 2.8), roundi(p.z + 5.5 - Home.FRONT))
			var big := one.node.scale.x / (Regulars.grown(one.id) * one.as_big)
			if was.has(one) and tile != was[one]:
				var d: Vector2i = tile - was[one]
				if big > 0.2 and maxi(absi(d.x), absi(d.y)) == 1 and p.y < main.home.tile_middle(tile).y + 1.0 and not main.home.can_cross(was[one], d):
					out.append([one.id, was[one], tile, one.act])
			was[one] = tile
	return out


# --- How they look ----------------------------------------------------------------------------------------------------


## The page, the portrait and the postcard drew one of its colourings by chance, and the garden always the first.
func case_settled_animals_look_the_same_in_their_book() -> void:
	for i in 40:
		var s := Sim.new(main.content, i)
		s.start_new(1782000000.0)
		s.state.save_id = "home%d" % i
		for id: String in Kin.data.settled:
			s.state.creatures[id] = {"step": "settled", "since_utc": 1782000000.0}
		Kin.step(s, 1782000000.0)
		for id: String in Kin.data.settled:
			var c := Kin.settled(s, id)
			check(Kin.colouring(c) == 0, "%s is on its page as it is in the garden, not %s" % [id, c.kind])
			c.kind = Wildlife.all()[c.id].kinds[-1].id  # As an older build may have saved it.
		s.dirty = false
		Kin.step(s, 1782000001.0)
		check(Kin.data.settled.keys().all(func(id: String) -> bool: return Kin.colouring(Kin.settled(s, id)) == 0) and s.dirty, "and one saved otherwise is put right")


# --- The floor above --------------------------------------------------------------------------------------------------


## The quokka jumped through walls and floor to whoever was upstairs, and later stood in the air over the room below.
func case_nobody_jumps_to_the_floor_above() -> void:
	await quiet_home([])
	tall(Vector2i(1, 1), 3, 2)
	var c := quokka({"shared": 9, "made": {}})
	await is_here(c)
	var upstairs := House.floors(sim).keys()
	stand(free_in(upstairs))
	put("clay_bowl", free_in(upstairs.filter(func(t: Vector2i) -> bool: return t != main.walker.tile)), clay("white"))
	var highest := [-INF]
	var look := func(seconds: float) -> void:
		var t := 0.0
		while t < seconds:
			await process_frame
			t += root.get_process_delta_time()
			highest[0] = maxf(highest[0], one_of(c).node.position.y)
	main.kin.call_all()
	await look.call(10.0)
	stand(free_in(square(Vector2i(1, 1), 3, 2)))
	await look.call(15.0)
	check(not House.is_up(one_of(c).tile) and highest[0] < main.home.height_of("above_terrace_1") - 1.0, "it stays below: %s, height %.1f" % [one_of(c).tile, highest[0]])
	check(not c.made.has("bowl"), "and doesn't look for its bowl up there")


## One that slept in a nest which was carried upstairs went along, and one that hatches up there would begin there.
func case_a_nest_upstairs_is_nobodys_bed() -> void:
	await quiet_home([])
	tall(Vector2i(1, 1), 3, 2)
	var c := quokka()
	await is_here(c)
	var nest := put("clay_nest", main.free_tile_near(Vector2i(4, 4)), clay())
	await until(func() -> bool: return main.kin._welcomed and main.kin._errand.is_empty(), "it has said hello")
	move_to(c, main.free_tile_near(Vector2i(4, 4)))
	KinPlay.into_nest(main.kin.out, one_of(c), nest, main.home)
	await wait(2.0)
	check(one_of(c).spot == "nest", "it sleeps in the nest")
	var up := free_in(House.floors(sim).keys())
	check(sim.move_thing(nest, up, 0), "the nest goes upstairs")
	main.home.refresh()
	await wait(4.0)
	check(one_of(c).spot == "ground" and not House.is_up(one_of(c).tile) and one_of(c).node.position.y < main.home.height_of("above_terrace_1") - 1.0, "it has got up, and is below: %s" % one_of(c).node.position)
	main.kin._idle[int(c.uid)] = 999.0
	await wait(3.0)
	check(one_of(c).spot != "nest", "and doesn't go up to sleep")


## A bowl or a nest up there is no use to anybody, and nobody said so.
func case_a_bowl_upstairs_says_where_to_put_it() -> void:
	Story.switch(false)  # A new home that skips its first hour, in which the story holds things back.
	await quiet_home([])
	tall(Vector2i(1, 1), 3, 2)
	var c := quokka({"made": {}})
	await is_here(c)
	stand(free_in(House.floors(sim).keys()))
	await wait(1.0)
	var free: Array = House.floors(sim).keys().filter(func(t: Vector2i) -> bool: return t != main.walker.tile and main.open_at_home(t))
	var bowl := put("clay_bowl", free[0], clay())
	await wait(1.0)
	var over := func(t: Vector2i) -> void:
		var from := on_screen(main.home.things[int(bowl.uid)].global_position + Vector3(0, 0.12, 0))
		touch(from, true)
		await wait(1.0)
		check(main.hands.busy(), "the bowl is in the hand")
		for i in 30:  # Until it is held over the tile.
			var finger: Vector2 = main.hands.finger
			slide_to(finger + (on_screen(main.home.to_global(main.home.tile_middle(t))) - finger).limit_length(12.0) if main.hands.carrying.get("tile") != t else finger, finger)
			await process_frame
		touch(main.hands.finger, false)
		await wait(0.5)
	await over.call(free[1])
	check(House.is_up(Sim.tile_of(bowl)), "and is put down upstairs")
	check("stairs" in main.hud.toast_text() and "garden" in main.hud.toast_text(), "it says where the bowl should go: '%s'" % main.hud.toast_text())
	main.hud.hush()
	await over.call(free[0])
	check(not "stairs" in main.hud.toast_text(), "and says it once: '%s'" % main.hud.toast_text())
	var ideas := Guide.ideas(sim, main.clock.now()).filter(func(i: Dictionary) -> bool: return i.id.begins_with("kin_"))
	check(ideas.any(func(i: Dictionary) -> bool: return i.id == "kin_down"), "and Nipper knows that it is upstairs: %s" % [ideas])
	c.made.bowl = Pottery.tidy(clay())
	c.merge({"age": "young", "want": "water"}, true)
	check(Kin.wish(sim, c) == "stroke", "nobody asks for water in a bowl they can't get to, but %s" % Kin.wish(sim, c))
	main.hud.hush()
	main.kin.at_bowl(int(bowl.uid))
	check(not "on the way" in main.hud.toast_text(), "and nobody is said to be coming: '%s'" % main.hud.toast_text())


## Whatever stands on a floor above is hidden while somebody is below it. The animals on it were not.
func case_animals_go_with_the_floor_they_are_on() -> void:
	await quiet_home([])
	tall(Vector2i(0, 0), 4, 3)
	var upstairs := House.floors(sim).keys()
	for id: String in ["water_bowl", "flat_stone", "perch_post", "lantern", "burrow_box", "pot"]:
		put(id, upstairs.filter(func(t: Vector2i) -> bool: return sim.can_place(id, t, 0))[0])
	sim._add_plant("banksia", Sim.tile_of(thing("pot")), "long_sand", main.clock.now())
	sim.state.home.plants[0].merge({"stage": 3, "gift_ready_utc": main.clock.now()}, true)
	for id: String in ["tree_frog", "hawk_moths", "gull", "water_dragon", "honeyeater", "penguin"]:
		sim.state.creatures[id] = {"step": "settled", "since_utc": main.clock.now() - 9.0 * 86400.0, "home_uid": null}
	main.home.refresh()
	main.home.show_animals()
	stand(free_in(upstairs))
	await wait(1.5)
	var up: Array = main.home.animals.keys().filter(func(id: String) -> bool: return main.home.animals[id].visible)
	check(up.size() >= 4, "they are there while the floor is: %s" % [up])
	stand(free_in(square(Vector2i(0, 0), 4, 3)))
	await wait(1.5)
	check(not main.home.things[int(thing("water_bowl").uid)].visible, "the floor above is out of the way")
	for id: String in main.home.animals:
		check(not main.home.animals[id].visible, "%s is too, at height %.1f" % [id, main.home.animals[id].position.y])


## With the only pigface in a pot upstairs the four crablets lived up there, and hung in the air.
func case_the_crablets_stay_below() -> void:
	await quiet_home([])
	tall(Vector2i(1, 0), 4, 3)
	sim.state.creatures[Residents.CRABLETS] = {"step": "settled", "since_utc": main.clock.now() - 9.0 * 86400.0, "home_uid": null}
	var up := House.up(Vector2i(3, 1))
	put("pot", up)
	sim._add_plant("pigface", up, "long_sand", main.clock.now())
	await close_and_open()
	var line: Crablets = main.home.crablets()
	check(line != null and not House.is_up(line.middle) and line.position.y < main.home.height_of("above_terrace_1") - 1.0, "they are in the garden: %s" % [line.middle if line else null])
	main.home.call_to_drink(up, 5.0)
	check(not House.is_up(main.home._parade()), "and no bowl upstairs calls them up")


# --- Walls ------------------------------------------------------------------------------------------------------------


## They only asked whether a tile is free, and walls stand between two tiles.
func case_animals_go_round_by_the_door() -> void:
	await quiet_home([])
	draw(square(Vector2i(1, 1), 2, 2))
	stand(Vector2i(5, 5))
	var c := quokka({"made": {}})
	await is_here(c)
	move_to(c, Vector2i(0, 1))
	var one := one_of(c)
	for from: Vector2i in one.range_:
		one.tile = from
		for to: Vector2i in one.range_:
			one.path.clear()
			if not main.kin.out._go(one, to):
				continue
			var at := from
			for t in one.path:
				check(main.home.can_cross(at, t - at), "from %s to %s it goes through no wall at %s, %s" % [from, to, at, t])
				at = t
	move_to(c, Vector2i(0, 1))
	put("clay_bowl", Vector2i(1, 1), clay("white"))
	var bad := await through_walls(func() -> Array: return [one], 40.0, func() -> bool: return c.made.has("bowl"))
	check(c.made.has("bowl"), "it finds its bowl in the room")
	check(bad.is_empty(), "and came in by the door: %s" % [bad])
	main.kin._errand.clear()
	one.wait = 0.0
	bad = await through_walls(func() -> Array: return [one], 90.0)
	check(bad.is_empty(), "and goes through no wall by itself: %s" % [bad])


## From one terrace to another it is one long hop. That ends outside the room, and it walks in from there.
func case_a_hop_between_terraces_ends_at_the_door() -> void:
	await quiet_home([])
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	main.home.refresh()
	var r: Rect2i = Content.TERRACE_RECTS.terrace_2
	var room := square(r.position + Vector2i(1, 0), 2, 2)
	draw(room)
	House.set_side(sim, room[0], 3, "door")  # At the side, so that there is a wall towards the garden below.
	main.home.refresh()
	check(not main.home.can_cross(room[1], Vector2i(0, 1)) and not main.home.can_cross(room[3], Vector2i(0, 1)), "the front is shut")
	stand(Vector2i(5, 5))
	var c := quokka({"made": {}})
	await is_here(c)
	move_to(c, Vector2i(2, 3))
	put("clay_bowl", room[2], clay("white"))
	var bad := await through_walls(func() -> Array: return [one_of(c)], 40.0, func() -> bool: return c.made.has("bowl"))
	check(c.made.has("bowl"), "it finds its bowl up on the next terrace, from %s" % one_of(c).tile)
	check(bad.is_empty() and main.home.can_cross(room[2], one_of(c).tile - room[2]), "with no wall between: %s, from %s" % [bad, one_of(c).tile])


## Pots all round a small room leave it without a way out. It must still come when it is called.
func case_a_room_without_a_way_out_traps_nobody() -> void:
	await quiet_home([])
	var c := quokka({"made": {}, "shared": 0})
	await is_here(c)
	stand(Vector2i(5, 5))
	draw([Vector2i(1, 1)])
	for d in Rims.SIDES:
		put("pot", Vector2i(1, 1) + d)
	check(House.plan(sim).stops.size() == 4, "there is no way out: %s" % [House.plan(sim).stops])
	move_to(c, Vector2i(1, 1))
	main.kin.call_all()
	var near := func() -> bool: return one_of(c).flight.is_empty() and one_of(c).node.position.distance_to(main.person.position) < 2.5
	var bad := await through_walls(func() -> Array: return [one_of(c)], 12.0, near)
	check(near.call(), "it has come: %s" % one_of(c).tile)
	check(bad.is_empty(), "without being seen to go through the wall: %s" % [bad])
	check(one_of(c).node.scale.x > 0.9 * Regulars.grown(c.id), "and is as big as it was")


## What nobody can get to was tried again for ever, and nothing else was done meanwhile.
func case_a_plant_nobody_can_get_to_holds_nothing_up() -> void:
	await quiet_home([], [["taro", 1, 1, 1], ["taro", 5, 3, 1]])
	sim.state.home.plants[0].cared_this_stage = false
	sim.state.home.plants[1].cared_this_stage = false
	draw([Vector2i(1, 1)])
	for d in Rims.SIDES:
		put("pot", Vector2i(1, 1) + d)
	var c := quokka({"job": "water", "can": ["water"]})
	await is_here(c)
	stand(Vector2i(5, 5))
	move_to(c, Vector2i(5, 1))
	await until(func() -> bool: return sim.state.home.plants[1].cared_this_stage, "the plant further on is watered", 60.0)


## Wild ones were put out inside closed rooms, where nobody saw them.
func case_wild_animals_stay_out_of_rooms() -> void:
	await quiet_home([])
	draw(square(Vector2i(1, 1), 4, 3))
	stand(Vector2i(2, 5))
	var c := Critters.new()
	main.home.add_child(c)
	c.build(main.look, main.home.tile_middle, main.open_at_home)
	c.home = main.home
	var bad := 0
	for i in 12:
		c.show_these([{"id": "quokka", "kind": 0, "spot": "ground", "count": 3}], i, main.wildlife._not_for_them(), main.free_tile_near(Vector2i(2, 5)), "day", func(_id: String) -> bool: return false)
		while not c.all_here():
			c._bring()
		check(not c.ones.is_empty(), "somebody comes")
		bad += c.ones.filter(func(one: Critters.One) -> bool: return not House.at(sim, one.tile).is_empty() or one.range_.keys().any(func(t: Vector2i) -> bool: return not House.at(sim, t).is_empty())).size()
	check(bad == 0, "%d of them are in the room or on the way there" % bad)
	c.queue_free()


# --- Bowls and nests --------------------------------------------------------------------------------------------------


## With two bowls, filling the older one was met as a new bowl each time, and then so was the other.
func case_the_older_of_two_bowls_is_not_new() -> void:
	await quiet_home([])
	stand(Vector2i(5, 5))
	var c := quokka({"made": {}})
	await is_here(c)
	var older := put("clay_bowl", Vector2i(3, 3), clay())
	await until(func() -> bool: return c.made.has("bowl"), "it drinks", 30.0)
	var newer := put("clay_bowl", Vector2i(1, 3), clay("white"))
	await until(func() -> bool: return c.made.bowl.glaze == "white", "and tries the new one", 30.0)
	await until(func() -> bool: return main.kin._errand.is_empty(), "and is done with it")
	older.look.full = false
	newer.look.full = false
	main.hud.hush()
	main.kin.at_bowl(int(older.uid))
	var heard := {}
	for i in 400:
		await wait(0.05)
		heard[main.hud.toast_text()] = true
		check(c.made.bowl.glaze == "white", "the last thing made for it stays that")
		if c.made.bowl.glaze != "white":
			break
	check(not heard.keys().any(func(s: String) -> bool: return "new bowl" in s), "it doesn't take either for new: %s" % [heard.keys()])
	check(not newer.look.full, "and nobody fills the other by itself")


## The egg went by which nest had stood there longest, so putting its nest away and out again moved it into another.
func case_an_egg_stays_in_its_nest() -> void:
	await quiet_home([])
	stand(Vector2i(5, 5))
	var c := quokka()
	await is_here(c)
	var nest := put("clay_nest", Vector2i(3, 3), clay())
	var his := put("clay_nest", Vector2i(1, 3), clay("white"))
	sim.state.creatures.tree_frog = {"step": "settled", "since_utc": main.clock.now(), "home_uid": null}
	Kin.step(sim, main.clock.now())
	Young._lay(sim, Kin.settled(sim, "tree_frog"), main.clock.now())
	check(int(Young.nest(sim).uid) == int(nest.uid), "it lies in the free one")
	sim.put_away(nest)
	main.home.refresh()
	await wait(1.0)
	check(Young.nest(sim).is_empty(), "it is in the satchel with its nest")
	nest = sim.place_stored("clay_nest", Vector2i(4, 1), 0, main.clock.now())
	main.home.refresh()
	await wait(1.0)
	check(int(Young.nest(sim).get("uid", -1)) == int(nest.uid), "and comes out with it, not under Pocket")
	check(int(main.kin._house("nest").get("uid", -1)) == int(his.uid), "who keeps the other one")
	await close_and_open()
	check(Sim.tile_of(Young.nest(sim)) == Vector2i(4, 1), "the same after the game was closed")
	var old: Dictionary = sim.by_uid(int(Young.nest(sim).uid))
	for item: Dictionary in sim.state.home.items:  # As an older build saved it.
		item.erase("egg")
	check(not Young.nest(sim).is_empty(), "an egg from an older build has a nest")
	Young.step(sim, main.clock.now())
	check(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.has("egg")).size() == 1, "and keeps that")
	old = sim.by_uid(int(Young.nest(sim).uid))
	Young.egg(sim).days = 2
	Young.egg(sim).day = "2000-01-01"
	Young.step(sim, main.clock.now())
	check(not Young.born(sim).is_empty() and not old.has("egg") and not sim.state.home.items.any(func(i: Dictionary) -> bool: return i.has("egg")), "once hatched, a nest is a nest again")


# --- Small crabs ------------------------------------------------------------------------------------------------------


func small_crab(more := {}) -> SmallCrabs.Pal:
	var now: float = main.clock.now()
	sim.crabs.data.mine = [{"uid": 1, "kind": "biscuit", "glaze": 0, "name": "", "met_utc": now, "met_at": "long_sand", "age": "little", "shell": "", "shared": 60, "last_day": "", "extra_day": "",
		"out": true, "ready_utc": null, "for_uid": -1, "keeps": []}.merged(more, true)]
	sim.crabs.data.next_uid = 2
	await until(func() -> bool: return main.crabs.at_home != null and main.crabs.at_home.find_pal(1) != null, "the small crab is out")
	return main.crabs.at_home.find_pal(1)


func sit(p: SmallCrabs.Pal, t: Vector2i) -> void:
	p.path.clear()
	p.hop = {}
	p.next = {}
	p.perch = {}
	p.tile = t
	p.node.position = main.home.tile_middle(t)
	main.crabs.at_home.set_pose(p, "nap", 60.0)


## The scene was played inside a closed house, and a crab from the garden went to its shell through the wall.
func case_moving_house_in_a_room_can_be_seen() -> void:
	await quiet_home([])
	draw(square(Vector2i(1, 1), 3, 2))
	stand(Vector2i(2, 5))
	var shell := put("shell_smooth", Vector2i(1, 1))
	var p := await small_crab()
	await until(func() -> bool: return int(p.c.for_uid) == int(shell.uid), "it likes the shell")
	p.c.ready_utc = main.clock.now() - 1.0
	var bad := []
	var shut := 0
	var played := [0]
	var tile := p.tile
	for i in 20000:
		if not main.crabs._scene:
			if played[0] > 0:
				break
			sit(p, Vector2i(0, 1))
			tile = p.tile
		else:
			played[0] += 1
			if played[0] > 3 and not main.home.houses.shut_round(Vector2i(1, 1)).is_empty():
				shut += 1
			var here := Crablets._tile_under(p.node.position)
			var d := here - tile
			if p.node.scale.x > 0.2 and maxi(absi(d.x), absi(d.y)) == 1 and not main.home.can_cross(tile, d):
				bad.append([tile, here])
			tile = here
		await process_frame
	check(played[0] > 0, "it moves house")
	check(shut == 0, "and the house is open meanwhile, not shut for %d of %d" % [shut, played[0]])
	check(bad.is_empty(), "it went by the door: %s" % [bad])
	check(p.c.age == "grown" and not House.at(sim, p.tile).is_empty(), "it has grown, and is in the room: %s" % p.tile)
	await wait(1.0)
	check(not main.home.houses.shut_round(Vector2i(1, 1)).is_empty(), "and then the house is shut again")


## A shell upstairs was chosen, and the crab flew up to it through the roof.
func case_a_shell_upstairs_is_out_of_reach() -> void:
	await quiet_home([])
	tall(Vector2i(1, 1), 3, 2)
	stand(Vector2i(2, 5))
	var shell := put("shell_smooth", free_in(House.floors(sim).keys()))
	var p := await small_crab()
	await wait(3.0)
	check(int(p.c.for_uid) == -1, "nobody waits for it")
	main.hud.hush()
	main.crabs.touch_thing(shell)
	check("stairs" in main.hud.toast_text(), "a touch says why: '%s'" % main.hud.toast_text())
	check(sim.move_thing(shell, Vector2i(5, 2), 0), "it comes down")
	main.home.refresh()
	await until(func() -> bool: return int(p.c.for_uid) == int(shell.uid), "and is chosen")


## A finger held on a closed house picked up whoever was behind its wall.
func case_a_crab_in_a_closed_house_is_left_there() -> void:
	await quiet_home([])
	draw(square(Vector2i(1, 1), 3, 3))
	stand(Vector2i(2, 5))
	var p := await small_crab()
	sit(p, Vector2i(2, 2))
	await wait(1.0)
	sit(p, Vector2i(2, 2))
	check(not main.home.houses.shut_round(p.tile).is_empty(), "the house is shut")
	var at := on_screen(p.middle())
	touch(at, true)
	await wait(0.9)
	check(main.hands.carrying.get("how", "") != "crab", "it stays where it is")
	touch(at, false)
	await wait(0.5)
	stand(Vector2i(2, 3))
	sit(p, Vector2i(2, 2))
	await wait(1.0)
	sit(p, Vector2i(2, 2))
	check(main.crabs._pal_at(on_screen(p.middle())) == p, "with the house open it can be touched")


## It stepped to the first free tile, wall or not, to let somebody past.
func case_making_way_goes_through_no_wall() -> void:
	await quiet_home([])
	draw(square(Vector2i(1, 1), 3, 3))
	stand(Vector2i(3, 1))
	var p := await small_crab()
	var o: SmallCrabs = main.crabs.at_home
	for i in 6:
		stand(Vector2i(3, 1))
		sit(p, Vector2i(3, 2))
		await wait(0.3)
		main.walker.go([Vector2i(3, 3)] as Array[Vector2i], false)
		var was := p.tile
		for n in 200:
			await process_frame
			if p.tile != was:
				check(main.home.can_cross(was, p.tile - was), "it goes through no wall from %s to %s" % [was, p.tile])
				was = p.tile
	sit(p, Vector2i(3, 2))
	for t: Vector2i in [Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3)]:  # Beside somebody on the other side of the wall is not beside them.
		var to := o._way_beside(p, t)
		check(main.home.can_cross(t, to - t) if (to - t).length_squared() <= 2 else true, "beside %s is not %s" % [t, to])
	var find := o._find
	o._find = func(_from: Vector2i, _ends: Dictionary, _taken: Dictionary) -> Array[Vector2i]: return []  # Somebody is in the doorway just now.
	for t: Vector2i in [Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3)]:
		var to := o._way_beside(p, t)
		check(to != p.tile and main.home.can_cross(t, to - t), "with the way shut, beside %s is not %s" % [t, to])
	o._find = find
