extends "res://tests/home_base.gd"
## How much there is in the satchel, what too much does, and where it goes at home: the rules, then by touch on the beach and
## back up. godot --headless --path game --fixed-fps 160 -s res://tests/full_satchel_test.gd

const T0 := 1782000000.0


## The game without the main story: a new home begins at Long Sand.
func _init() -> void:
	Story.switch(false)


func play() -> void:
	weighing()
	never_refused()
	what_is_at_hand()
	packing_for_something()
	nothing_is_lost()
	the_pile()
	room_in_the_storehouse()
	what_nipper_says()
	await too_much_to_carry()
	await the_walk_home()
	await put_it_on_the_pile()
	await a_storehouse_takes_it_in()
	await more_than_it_holds()


func fresh(own := {}) -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.visit.number = 5
	s.mark_seen("made")
	s.state.home.items = []
	s.state.home.plants = []
	s.state.bag.materials = own
	return s


## The beach with so many of a kind lying on it, one piece each.
func strew(s: Sim, kind: String, n: int) -> void:
	s.go_ashore(T0)
	s.state.places[s.here()].spots = range(n).map(func(_i: int) -> Dictionary: return {"kind": kind, "taken": false})


func has(s: Sim, what: String) -> int:
	return int(s.state.bag.materials.get(what, 0))


func weighing() -> void:
	var s := fresh({"driftwood": 300})
	strew(s, "stone", 40)
	check(Carry.part(s) == 0.0 and Carry.pace(s) == 1.0 and Carry.looks(s) == 0, "what is at home weighs nothing here")
	for i in 40:
		check(s.take("long_sand", i, T0) == "stone", "piece %d goes in" % i)
		if i == 9:
			check(Carry.looks(s) == 1, "half full")
		if i == 19:
			check(is_equal_approx(Carry.part(s), 1.0) and Carry.pace(s) == 1.0 and not Carry.is_heavy(s), "twenty stones are all it is made for")
		if i == 20:
			check(is_equal_approx(Carry.pace(s), 0.95) and Carry.is_heavy(s) and Carry.looks(s) == 2, "a twentieth over is a twentieth slower")
	check(is_equal_approx(Carry.pace(s), Carry.SLOWEST), "and it never gets slower than that")
	s.state.fishing = {"giant": {"id": "mulloway"}}
	check(is_equal_approx(Carry.pace(s), Carry.SLOWEST), "a giant fish makes that no faster")
	s.state.pack = {}
	s.had = s.state.bag.materials.duplicate()
	check(is_equal_approx(Carry.pace(s), Carry.WITH_GIANT), "and alone it slows them as well")
	s.state.erase("fishing")
	s.state.pack = {"stone": 40}
	check(Carry.weight({"fibre": 1, "driftwood": 1, "stone": 1}) == 6, "grass is light, wood is not, and stone is heavy")
	s.come_home(T0 + 60.0)
	check(Carry.is_heavy(s) and Carry.unload(s) == {"stone": 40} and Carry.pace(s) == 1.0 and has(s, "stone") == 40, "it stays in the satchel until it is put down, and all of it is still there")


func never_refused() -> void:
	var s := fresh()
	strew(s, "stone", 40)
	for i in 40:
		s.take("long_sand", i, T0)
	var part := Carry.part(s)
	s.state.places.long_sand.spots.append({"kind": "seed:pigface", "taken": false})
	check(s.take("long_sand", 40, T0) == "seed:pigface" and Carry.part(s) == part, "a seed weighs nothing")
	for id: String in Patches.of(s, "long_sand"):
		check(not Patches.take(s, "long_sand", id, T0).is_empty(), "%s can still be picked" % id)
	for kind: String in Materials.SPECIAL:
		check(not Carry.counts(kind), "%s weighs nothing" % kind)
	s.state.bag.materials.driftwood = has(s, "driftwood") + 5
	check(int(Carry.pack(s).driftwood) == has(s, "driftwood"), "what somebody ashore hands over goes in as well")


func what_is_at_hand() -> void:
	var s := fresh({"driftwood": 8})
	check(Carry.at_hand(s, "driftwood") == 8, "at home there is all of it")
	strew(s, "driftwood", 6)
	check(Carry.at_hand(s, "driftwood") == 0, "ashore none of what stayed at home")
	for i in 6:
		s.take("long_sand", i, T0)
	check(Carry.at_hand(s, "driftwood") == 6 and Carry.all_at_hand(s).driftwood == 6, "only what is in the satchel")
	s.state.bag.materials.driftwood = 12
	check(Carry.at_hand(s, "driftwood") == 4, "and what is used there comes out of it")
	s.come_home(T0 + 60.0)
	s.state.bag.materials.driftwood = 5
	check(int(Carry.pack(s).driftwood) == 4, "at home what lies there is used first")
	s.state.bag.materials.driftwood = 1
	check(int(Carry.pack(s).driftwood) == 1, "then what is in the satchel")
	var field := fresh(Fields.PLOUGH.duplicate())
	check(Fields.can_mend_plough(field), "a plough could be mended with all there is")
	field.go_ashore(T0)
	check(not Fields.can_mend_plough(field), "but not ashore with what stayed at home")
	field.come_home(T0 + 60.0)
	field.state.pack = Fields.PLOUGH.duplicate()
	field.go_ashore(T0 + 120.0)
	check(Fields.can_mend_plough(field) and Fields.mend_plough(field) and Carry.pack(field).is_empty(), "with it brought along it can, and it is used up")


func packing_for_something() -> void:
	var s := fresh({"driftwood": 40, "stone": 9, "fibre": 9})
	lay(s, Carry.STORE)
	Carry.want(s, Fields.PLOUGH, "plough")
	check(not Carry.wants(s), "at home nothing has to be brought")
	s.go_ashore(T0)
	Carry.want(s, {"driftwood": 99}, "plough")
	check(s.state.along.is_empty(), "there isn't that much at home either")
	Carry.want(s, Fields.PLOUGH, "plough")
	s.come_home(T0 + 60.0)
	check(Carry.wants(s) and Guide.ideas(s, T0).any(func(i: Dictionary) -> bool: return i.id == "take_along"), "what was missing down there is remembered at home")
	s.go_ashore(T0 + 90.0)
	check(not Fields.can_mend_plough(s), "going down without it changes nothing")
	s.come_home(T0 + 100.0)
	check(Carry.wants(s) and Carry.pack_wanted(s) == Fields.PLOUGH and not Carry.wants(s), "one touch packs all of it")
	Carry.unload(s)
	check(Carry.wants(s), "put back, it can be packed again")
	Carry.pack_wanted(s)
	s.go_ashore(T0 + 120.0)
	check(Fields.mend_plough(s) and s.state.along.is_empty(), "and down there it is enough")
	var bare := fresh(Fields.PLOUGH.duplicate())
	bare.go_ashore(T0)
	Carry.want(bare, Fields.PLOUGH, "plough")
	bare.come_home(T0 + 60.0)
	bare.go_ashore(T0 + 90.0)
	check(Fields.can_mend_plough(bare), "with no storehouse and no pile they bring it by themselves")


func nothing_is_lost() -> void:
	var s := fresh({"stone": 5})
	strew(s, "stone", 12)
	for i in 12:
		s.take("long_sand", i, T0)
	Carry.pack(s)
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 60.0)
	check(has(again, "stone") == 17 and Carry.pack(again) == {"stone": 12}, "the game closed on the beach keeps it all, and what was in the satchel is still in it")
	var older: Dictionary = SaveFile.decode(SaveFile.encode(s.state))
	older.erase("pack")
	again.resume(older, T0 + 60.0)
	check(has(again, "stone") == 17 and Carry.pack(again).is_empty(), "in an older home all of it is at home")


func the_pile() -> void:
	var s := fresh({"driftwood": 11})
	check(Carry.begin_pile(s, T0, Vector2i(1, 5)).is_empty(), "a few pieces are no pile")
	s.state.bag.materials.stone = 1
	s.state.visit.number = 1
	check(Carry.begin_pile(s, T0, Vector2i(1, 5)).is_empty(), "nor is there one on the first visit")
	s.state.visit.number = 2
	var before := s.things_placed()
	var pile := Carry.begin_pile(s, T0, Vector2i(1, 5))
	check(not pile.is_empty() and s.things_placed() == before, "then there is one, which is nothing the player has made")
	check(Carry.begin_pile(s, T0, Vector2i(1, 5)).is_empty(), "and only one")
	check(not Presents.can_be_given(main.content, {"kind": "stored", "id": Carry.PILE}), "nobody gives it away")
	s.put_away(pile)
	check(Carry.where(s, Carry.PILE).is_empty() and Carry.begin_pile(s, T0, Vector2i(1, 5)).is_empty(), "put away, it stays away")
	lay(s, Carry.STORE)
	Carry.end_pile(s)
	check(s.stored_count(Carry.PILE) == 0, "a storehouse ends that one as well")
	var away := fresh({"stone": 21})
	away.state.pack = {"stone": 21}
	away.put_away(Carry.begin_pile(away, T0, Vector2i(1, 5)))
	check(not Carry.begin_pile(away, T0, Vector2i(1, 5)).is_empty() and away.stored_count(Carry.PILE) == 0, "but with too much to carry it comes back, or there would be nowhere to put it")
	var two := fresh({"driftwood": 40})
	Carry.begin_pile(two, T0, Vector2i(1, 5))
	check(Carry.end_pile(two).is_empty() and Carry.stands(two, Carry.PILE), "it stays while there is no storehouse")
	lay(two, Carry.STORE)
	check(not Carry.end_pile(two).is_empty() and not Carry.stands(two, Carry.PILE) and has(two, "driftwood") == 40, "and goes when there is, with nothing lost")
	var full := fresh({"driftwood": 40})
	for level: String in full.state.home.terraces:
		for t: Vector2i in full.tiles_of(level):
			full.state.home.items.append({"id": "flat_stone", "from_place": "long_sand", "skin": null, "uid": full._uid(), "tile": [t.x, t.y], "turn": 0})
	check(Carry.begin_pile(full, T0, Vector2i(1, 5)).is_empty() and has(full, "driftwood") == 40, "with no room anywhere there is none, and nothing is lost")


func lay(s: Sim, id: String) -> void:
	s.state.home.items.append({"id": id, "from_place": "long_sand", "skin": null, "uid": s._uid(), "tile": [1, 1], "turn": 0})


func room_in_the_storehouse() -> void:
	var s := fresh({"stone": 133})
	lay(s, Carry.STORE)
	check(Carry.fits(s) and Carry.begin_pile(s, T0, Vector2i(1, 5)).is_empty(), "so much fits")
	s.state.bag.materials.stone = 150
	s.state.pack = {"stone": 17}
	check(Carry.fits(s), "what is in the satchel takes no room there yet")
	Carry.unload(s)
	check(not Carry.fits(s) and not Carry.begin_pile(s, T0, Vector2i(1, 5)).is_empty(), "what doesn't fit lies beside it")
	check(Carry.end_pile(s).is_empty(), "and stays while it doesn't")
	check(Carry.place(s).id == Carry.STORE, "the storehouse is still where things go")
	s.state.bag.materials.stone = 100
	check(not Carry.end_pile(s).is_empty(), "until enough has been used")
	var site := fresh({"stone": 20})
	lay(site, Sites.MARK + Carry.STORE)
	check(not Carry.fits(site), "one that is still being built holds nothing")


func what_nipper_says() -> void:
	var s := fresh()
	strew(s, "stone", 30)
	for i in 21:
		s.take("long_sand", i, T0)
	var ids := func() -> Array: return Guide.ideas(s, T0).map(func(i: Dictionary) -> String: return i.id)
	var ashore: Array = ids.call()
	check("full" in ashore and "climb" not in ashore and "extra" not in ashore, "a heavy satchel is a reason to go home: %s" % [ashore])
	s.come_home(T0 + 60.0)
	check("put_down" not in ids.call(), "with nowhere to put it down nobody says so")
	lay(s, Carry.STORE)
	check("put_down" in ids.call(), "with a storehouse somebody does")
	Carry.unload(s)
	check("put_down" not in ids.call(), "until it is done")


# --- By touch -----------------------------------------------------------------------------------------------------


func open(own: Dictionary) -> void:
	sim.state.visit.number = 5
	for step: String in ["made", "planted", "watered", "picked", "nudged", "shore"]:
		sim.mark_seen(step)
	sim.state.home.items = []
	sim.state.bag.materials = own
	main.home.refresh()
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "they are on the beach", 30.0)
	await wait(2.0)


func touch_piece(i: int) -> void:
	var node: Node3D = main.shore.pickup_nodes[i]
	main.walker.enter(main.shore.life.pickup_tile(i) + Vector2i(0, 2), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(1.2)
	main.hud.hush()
	await tap_at(on_screen(node.global_position + Vector3(0, 0.15, 0)))


func a_piece() -> int:
	var spots: Array = sim.state.places[sim.here()].spots
	for i in spots.size():
		if not spots[i].taken and spots[i].kind in Materials.ALL:
			return i
	return -1


## So much is in the satchel, on top of what is owned.
func load_up(amounts: Dictionary) -> void:
	for kind: String in amounts:
		sim.state.bag.materials[kind] = has(sim, kind) + int(amounts[kind])
	if not sim.ashore:
		sim.state.pack = amounts.duplicate()
		sim.state.packed = {}  # As if it had been carried home, and not chosen at the shelves.
	main.fill_satchel()


## Metres a second, over a walk along the sand.
func speed_of(from: Vector2i, by: Vector2i) -> float:
	main.walker.enter(from, main.shore.at, main.shore.can_walk)
	await wait(0.3)
	main.walker.go([from + by] as Array[Vector2i], false)
	await wait(0.6)
	var was: Vector3 = main.person.position
	await wait(0.6)
	return was.distance_to(main.person.position) / 0.6


func too_much_to_carry() -> void:
	await open({"driftwood": 9, "stone": 4})
	var from: Vector2i = main.shore.spot("entry")
	var usual := await speed_of(from, Vector2i(0, -4))
	await picture("empty")
	load_up({"stone": 19})
	check(not Carry.is_heavy(sim), "nearly full")
	for i in 3:
		var had := Carry.owned(sim)
		await touch_piece(a_piece())
		await until(func() -> bool: return Carry.owned(sim) > had, "piece %d goes in" % i, 9.0)
		if i == 0:
			await wait(1.0)
			await picture("nearly")
	check(Carry.is_heavy(sim) and sim.state.sayings.has("told full"), "that is more than it is made for, and Nipper has explained it")
	await wait(1.2)
	await picture("heavy")
	load_up({"stone": 40})
	var slow := await speed_of(from, Vector2i(0, -4))
	check(slow < usual * 0.75 and slow > 0.8, "they walk slower: %.2f instead of %.2f" % [slow, usual])
	await picture("burdened")
	main.satchel.open("")
	await wait(1.0)
	check(int(main.hud.cloth.purse_of.get("driftwood", 0)) == Carry.at_hand(sim, "driftwood"), "the satchel shows what is in it, and not what is at home")
	main.hud.close()
	await wait(0.6)


## As far away as there is ground to stand on.
func far_away() -> Vector2i:
	var best: Vector2i = main.shore.spot("entry")
	var most := 0
	for x in range(-40, 41):
		for y in range(-40, 41):
			var way: Array[Vector2i] = main.walker.find_path(main.walker.tile, {Vector2i(x, y): true}, {}, {}, true) if main.shore.can_walk(Vector2i(x, y)) else ([] as Array[Vector2i])
			if way.size() > most:
				most = way.size()
				best = Vector2i(x, y)
	return best


func the_walk_home() -> void:
	main.walker.enter(main.shore.spot("entry"), main.shore.at, main.shore.can_walk)
	var far := far_away()
	main.walker.enter(far, main.shore.at, main.shore.can_walk)
	await wait(0.5)
	main.ashore.walk_home()
	await wait(2.5)
	check(main.walker.is_walking() and main.mode == main.Mode.SHORE, "they walk back by themselves")
	await picture("walking_home")
	var here: Vector2i = main.walker.tile
	main.hud.hush()
	await tap_at(on_screen(main.person.global_position + Vector3(0.9, 0, 0.6)))
	await wait(2.5)
	check(main.mode == main.Mode.SHORE and not main.walker.is_walking(), "a touch on the ground stops them on the way, at %s from %s" % [main.walker.tile, here])
	main.walker.enter(far, main.shore.at, main.shore.can_walk)
	await wait(0.3)
	var began: float = main.clock.now()
	main.ashore.walk_home()
	await until(func() -> bool: return main.mode != main.Mode.SHORE, "they get there", 25.0)
	check(main.clock.now() - began < 20.0, "in %.1f seconds, however far it was" % (main.clock.now() - began))
	await until(func() -> bool: return main.mode == main.Mode.HOME, "and are home", 30.0)


func fly(called: String) -> void:
	for i in 9 if pictures else 0:
		await wait(0.12)
		await picture(called)


func page_of(id: String) -> void:
	main.hud.hush()
	if not Carry.pack(sim).is_empty():
		await tap_thing(id, Vector3(0, 0.25, 0))
		await until(func() -> bool: return Carry.pack(sim).is_empty(), "one touch on the %s empties the satchel" % id, 10.0)
		await fly("into_" + id)
		await wait(2.5)
		check(main.furniture.sets.yard.page == null and not main.hud.framing, "and the view stays where it is")
	await tap_thing(id, Vector3(0, 0.25, 0))
	await until(func() -> bool: return main.furniture.sets.yard.page != null, "with nothing to put down, a touch goes up close", 8.0)
	await wait(1.0)
	await picture("page_" + id)
	main.furniture.sets.yard._close()
	await wait(1.0)


func put_it_on_the_pile() -> void:
	var own := Carry.owned(sim)
	await wait(4.0)
	check(not Carry.where(sim, Carry.PILE).is_empty() and Carry.is_heavy(sim), "a pile has been begun, and the satchel is as full as it was")
	await picture("home_heavy")
	await page_of(Carry.PILE)
	check(Carry.owned(sim) == own and main.walker.pace == 1.0, "nothing is lost, and they walk as they always did")
	await page_of(Carry.PILE)


func a_storehouse_takes_it_in() -> void:
	var own := Carry.owned(sim)
	put(Carry.STORE, Vector2i(1, 2) if Carry.where(sim, Carry.PILE).tile[1] > 3 else Vector2i(3, 4))
	await until(func() -> bool: return Carry.where(sim, Carry.PILE).is_empty(), "the pile goes into the storehouse", 6.0)
	await picture("moving_in")
	await wait(2.0)
	load_up({"stone": 9, "driftwood": 12, "fibre": 6})
	await page_of(Carry.STORE)
	check(Carry.owned(sim) == own + 27 and Carry.where(sim, Carry.PILE).is_empty(), "with nothing lost, and no pile")


func more_than_it_holds() -> void:
	sim.state.along = {"cost": Fields.PLOUGH.duplicate(), "what": "plough"}
	main.hud.hush()
	await tap_thing(Carry.STORE, Vector3(0, 0.25, 0))
	await until(func() -> bool: return main.furniture.sets.yard.page != null, "the shelves", 10.0)
	await wait(0.6)
	await picture("take_along")
	await tap_at(main.furniture.sets.yard.page.pack_box().get_center())
	await wait(0.5)
	check(Carry.pack(sim) == Fields.PLOUGH, "one touch packs what the plough needs: %s" % [Carry.pack(sim)])
	await wait(2.0)
	load_up({"stone": 120})
	await page_of(Carry.STORE)
	check(Carry.stands(sim, Carry.PILE), "what doesn't fit lies beside it")
	sim.state.bag.materials.stone = 20
	await until(func() -> bool: return not Carry.stands(sim, Carry.PILE), "and goes in once there is room", 4.0)
