extends "res://tests/faults_drawnrooms_test.gd"
## Animals who live at home come indoors after the player: into a hut and a cottage, and into a room that is drawn in the
## garden. Few at a time, never on top of the player, and out again with them.
## godot --headless --path game --fixed-fps 160 -s res://tests/housemates_test.gd


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["a_cottage", "a_hut", "who_wants_the_bed", "the_bed_is_put_away", "a_bowl_indoors", "up_to_the_table", "through_the_doorway", "side_by_side", "a_small_crab", "somebody_sits_down", "small_crabs_in_a_drawn_room", "a_drawn_room", "nobody_to_come", "what_they_like"]))


## A grown quokka, a dragon and a frog live here, and a small crab.
func company() -> void:
	sim.state.kin = {"mine": [], "next_uid": 1, "news": [], "came": true}
	var c := Kin.arrive(sim, main.clock.now())
	c.merge({"met": true, "name": "Pocket", "age": "grown", "cared": 20, "shared": 20, "made": {"bowl": {}, "nest": {}}}, true)
	for id: String in ["tree_frog", "water_dragon"]:
		sim.state.creatures[id] = {"step": "settled", "since_utc": main.clock.now() - 90000.0, "home_uid": null}
	Kin.step(sim, main.clock.now())
	main.home.refresh()
	main.home.show_animals()
	main.kin.begin()
	main.light_override = "day"
	main.ideas_on = false


func go_in(id: String) -> void:
	main.stories.go_in(thing(id))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "into the %s" % id, 40.0)


func go_out() -> void:
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "out again", 20.0)


func furnish(what: Array) -> void:
	sim.state.home.items = []
	for each: Array in what:
		sim.state.bag.stored_items.append({"id": each[0], "from_place": "long_sand", "skin": null})
		check(not sim.place_stored(each[0], Vector2i(each[1], each[2]), each[3] if each.size() > 3 else 0, main.clock.now()).is_empty(), "%s fits" % each[0])
	main.home.refresh()


func mates() -> Array:
	return main.housemates.out.ones if is_instance_valid(main.housemates.out) else []


## Nobody stands in or lies on the player, or on anybody else.
func apart(what: String) -> void:
	for one: Critters.One in mates():
		var gap := Vector2(one.node.position.x - main.person.position.x, one.node.position.z - main.person.position.z).length()
		if one.flight.is_empty() and one.path.is_empty() and not main.walker.is_walking() and gap < 0.3:
			check(false, "%s: %s is %.2f from the player" % [what, one.id, gap])
		for other: Critters.One in mates():
			if other != one and one.flight.is_empty() and other.flight.is_empty() and one.node.position.distance_to(other.node.position) < 0.25:
				check(false, "%s: %s and %s are in one place" % [what, one.id, other.id])


# --- Cases ------------------------------------------------------------------------------------------------------------


func case_a_cottage() -> void:
	await quiet_home([["cottage", 1, 1], ["water_bowl", 0, 5], ["flat_stone", 5, 5]])
	company()
	await wait(1.0)
	await go_in("cottage")
	var level: String = main.rooms.room.level
	var r := Content.rect_of(level).position
	furnish([["stove", r.x, r.y], ["rug", r.x + 2, r.y + 2], ["armchair", r.x + 4, r.y], ["floor_cushion", r.x, r.y + 3]])
	sim.switch(thing("stove"))
	main.home.refresh()
	check(mates().is_empty(), "nobody is in yet")
	await until(func() -> bool: return mates().size() == 1, "somebody comes in", 20.0)
	check(mates()[0].own.name == "Pocket", "the one that knows the player best comes first")
	check(main.housemates.inside().size() == 1, "and others can ask who is in")
	await until(func() -> bool: return mates().size() == 2, "then one more", 60.0)
	var lay := {}
	var most := 0
	for i in 200:
		await wait(1.0)
		apart("a cottage")
		most = maxi(most, mates().size())
		for one: Critters.One in mates():
			if one.seat.get("cosy", false):
				lay[sim.by_uid(int(one.seat.uid)).id] = true
	check(most == 2, "no more than two animals at once (%d)" % most)
	check(not lay.is_empty(), "they lie down on something: %s" % [lay.keys()])
	check(main.housemates.crabs.pals.size() == mini(1, sim.crabs.out().size()), "and a small crab, if there is one")
	var c: Dictionary = mates()[0].own
	c.done = false
	for i in 12:
		await until(func() -> bool: return not KinPlay._moves(mates()[0]), "it keeps still")
		await tap_at(on_screen(mates()[0].middle()))
		await wait(1.0)
		if not c.done and main.arrange.tokens.size() == 2 and main.arrange.tokens[0].at != Vector2.INF:
			await tap_at(main.arrange.tokens[0].at)  # Asleep, so Stroke is there to choose.
		await wait(2.0)
		if c.done:
			break
	check(c.done, "a touch is a stroke in here too")
	await go_out()
	check(not is_instance_valid(main.housemates.out), "nobody is left behind")
	var one: Critters.One = main.kin._one_of(int(Kin.about(sim)[0].uid))
	check(one != null and one.node.position.distance_to(main.person.position) < 5.0, "and Pocket has come out as well")


func case_a_hut() -> void:
	await quiet_home([["hut", 1, 1]])
	company()
	await go_in("hut")
	await wait(90.0)
	check(mates().size() == 1, "a hut has room for one (%d)" % mates().size())
	await go_out()


func case_who_wants_the_bed() -> void:
	await quiet_home([["cottage", 1, 1]])
	company()
	await go_in("cottage")
	var r := Content.rect_of(main.rooms.room.level).position
	furnish([["bed", r.x + 1, r.y]])
	await until(func() -> bool: return mates().any(func(o: Critters.One) -> bool: return o.seat.get("cosy", false) and o.asleep), "somebody is asleep on the bed", 90.0)
	main.uses.touch(thing("bed"), Vector2(195, 400))
	await until(func() -> bool: return main.person.action == "lie", "the player lies down", 30.0)
	apart("the bed")
	check(mates().all(func(o: Critters.One) -> bool: return not o.seat.get("cosy", false)), "and whoever was there has made room")
	main.hud.close()
	await go_out()


## Whoever lies on something that goes in the satchel gets down, and doesn't hang in the air.
func case_the_bed_is_put_away() -> void:
	await quiet_home([["cottage", 1, 1]])
	company()
	await go_in("cottage")
	var r := Content.rect_of(main.rooms.room.level).position
	furnish([["bed", r.x + 1, r.y]])
	await until(func() -> bool: return mates().any(func(o: Critters.One) -> bool: return o.seat.get("cosy", false) and o.asleep), "somebody is asleep on the bed", 90.0)
	main.arrange.put_away([thing("bed")])
	check(thing("bed").is_empty(), "the bed is in the satchel")
	await wait(4.0)
	for one: Critters.One in mates():
		check(not one.seat.get("cosy", false) and (KinPlay._moves(one) or one.node.position.y < main.home.tile_middle(one.tile).y + 0.1), "%s is down on the floor" % one.id)
	await go_out()


func case_a_bowl_indoors() -> void:
	await quiet_home([["cottage", 1, 1]])
	company()
	var c: Dictionary = Kin.about(sim)[0]
	c.made = {}
	c.name = ""
	await go_in("cottage")
	var r := Content.rect_of(main.rooms.room.level).position
	sim.state.bag.stored_items.append({"id": "clay_bowl", "from_place": "long_sand", "skin": null, "look": {"rings": Pottery.low(Pottery.lump()), "glaze": "", "bands": []}})
	sim.place_stored("clay_bowl", r + Vector2i(1, 1), 0, main.clock.now())
	main.home.refresh()
	await until(func() -> bool: return c.made.has("bowl"), "it drinks from a bowl in the house", 60.0)
	await until(func() -> bool: return c.name == "Pocket", "and has its name", 30.0)
	thing("clay_bowl").look.full = false
	main.kin.at_bowl(int(thing("clay_bowl").uid))
	check(thing("clay_bowl").look.full, "the bowl can be filled in here")
	await go_out()


## Something laid at the other chair is for whoever is in, once the player sits. Nobody goes near it before that.
func case_up_to_the_table() -> void:
	await quiet_home([["cottage", 1, 1]])
	company()
	await go_in("cottage")
	var r := Content.rect_of(main.rooms.room.level).position
	sim.state.kitchen.dishes = {"roast_taro": 2}
	furnish([["dining_table", r.x + 2, r.y + 2, 1], ["dining_chair", r.x + 1, r.y + 2], ["dining_chair", r.x + 3, r.y + 2]])
	var dining: Node = main.furniture.sets.dining
	check(dining.put(thing("dining_table"), "dish", "roast_taro") and dining.put(thing("dining_table"), "dish", "roast_taro"), "two dishes are laid")
	check(dining.guest_places().size() == 2, "each at a chair")
	await until(func() -> bool: return mates().size() == 1, "somebody comes in", 20.0)
	await wait(15.0)
	check(Holds.count(thing("dining_table")) == 2, "nobody helps themselves before the player sits")
	dining.sit(thing("dining_chair"))
	await until(func() -> bool: return main.person.action == "sit", "the player sits down", 30.0)
	await until(func() -> bool: return mates().any(func(o: Critters.One) -> bool: return o.act == "drink"), "somebody sits up and eats", 40.0)
	await until(func() -> bool: return dining.guest_places().is_empty(), "all of it", 20.0)
	await wait(4.0)
	check(sim.seen("told:at_table"), "and it is said once")
	check(Holds.count(thing("dining_table")) == 1, "the player's own is still there")
	apart("the table")
	await go_out()


## With a wall across the cottage they go by the doorway, on foot and in a hop.
func case_through_the_doorway() -> void:
	await quiet_home([["cottage", 1, 1], ["water_bowl", 0, 5], ["flat_stone", 5, 5]])
	company()
	await wait(1.0)
	await go_in("cottage")
	var r := Content.rect_of(main.rooms.room.level)
	furnish([["rug", r.position.x + 2, r.position.y], ["armchair", r.position.x, r.position.y + 3], ["floor_cushion", r.position.x, r.position.y]])
	for x in range(r.position.x, r.end.x):
		sim.state.bag.stored_items.append({"id": Inner.ID, "from_place": "long_sand", "skin": null})
		check(not sim.place_stored(Inner.ID, Vector2i(x, r.position.y + 1), 2, main.clock.now()).is_empty(), "a piece of wall")
	House.forget()
	main.home.refresh()
	check(Inner.part_round(sim, r.position).size() < r.get_area(), "there are two rooms now")
	check(main.home.is_walled(r.position, r.position + Vector2i(0, 3)) or main.home.is_walled(r.position + Vector2i(1, 0), r.position + Vector2i(1, 3)), "and a wall is in the way of a hop")
	await until(func() -> bool: return mates().size() == 2, "both are in", 90.0)
	var sides := {}
	for turn in 6:
		stand(r.position + Vector2i(3, 1 if turn % 2 == 0 else 3))
		var was := mates().map(func(o: Critters.One) -> Vector2i: return o.tile)
		for f in 160 * 30:
			await process_frame
			for i in 2:
				var one: Critters.One = mates()[i]
				if one.tile != was[i]:
					check(not main.home.is_walled(was[i], one.tile), "%s goes from %s to %s through no wall" % [one.id, was[i], one.tile])
					was[i] = one.tile
					sides[one.tile.y > r.position.y + 1] = true
	check(sides.size() == 2, "they have been in both rooms")
	await go_out()


## The other half of a sofa is for whoever comes to sit beside the player.
func case_side_by_side() -> void:
	await quiet_home([["cottage", 1, 1]])
	company()
	await go_in("cottage")
	var r := Content.rect_of(main.rooms.room.level).position
	furnish([["sofa", r.x + 1, r.y]])
	await wait(1.0)
	main._use(thing("sofa"))
	await until(func() -> bool: return main.person.action == "sit", "the player sits down", 30.0)
	await until(func() -> bool: return mates().any(func(o: Critters.One) -> bool: return o.seat.get("cosy", false) and o.asleep), "somebody lies down beside them", 60.0)
	await wait(5.0)
	var one: Critters.One = mates()[0]
	var gap := Vector2(one.node.position.x - main.person.position.x, one.node.position.z - main.person.position.z).length()
	check(one.seat.get("cosy", false) and gap > 0.6 and gap < 1.1, "on the other half, and stays (%.2f)" % gap)
	await go_out()


func case_a_small_crab() -> void:
	await quiet_home([["cottage", 1, 1]])
	company()
	sim.crabs.data.mine = Homes.full(main.content).crabs.mine.filter(func(c: Dictionary) -> bool: return c.out).slice(0, 1)
	var c: Dictionary = sim.crabs.data.mine[0]
	await go_in("cottage")
	await until(func() -> bool:
		main.housemates._next = 0.0
		return main.housemates.crabs.pals.size() == 1, "a small crab comes in", 60.0)
	await wait(8.0)
	var p: SmallCrabs.Pal = main.housemates.crabs.pals[0]
	c.extra_day = ""
	c.last_day = ""
	var had := int(c.shared)
	for i in 8:
		await tap_at(on_screen(p.middle()))
		await wait(1.0)
		if int(c.shared) > had:
			break
	check(int(c.shared) > had, "a touch is a pat")
	await wait(3.0)
	var eats := ""
	for id: String in main.content.plants:
		sim.state.bag.gifts[id] = 2
		if main.kin.fed(id, on_screen(p.middle()), on_screen(p.middle())) and int(sim.state.bag.gifts.get(id, 0)) < 2:
			eats = id
			break
	check(eats != "", "and it can be fed in here")
	await wait(3.0)
	await go_out()


func case_somebody_sits_down() -> void:
	await quiet_home([["cottage", 1, 1]])
	company()
	await go_in("cottage")
	var r := Content.rect_of(main.rooms.room.level).position
	furnish([["bench", r.x + 1, r.y]])
	await until(func() -> bool: return mates().size() == 1, "somebody comes in", 20.0)
	await wait(3.0)
	main.uses.sit(thing("bench"))
	await until(func() -> bool: return main.person.action == "sit", "the player sits", 20.0)
	await until(func() -> bool: return mates()[0].node.position.distance_to(main.person.position) < 2.6 and not KinPlay._moves(mates()[0]), "and it comes to see them", 40.0)
	apart("a bench")
	await go_out()


## They find their own way in where there is a door.
func case_small_crabs_in_a_drawn_room() -> void:
	await plot()
	sim.crabs.data.mine = Homes.full(main.content).crabs.mine.filter(func(c: Dictionary) -> bool: return c.out)
	build(square(Vector2i(1, 1), 4, 3))
	stand(Vector2i(2, 2))
	var came := {}
	for i in 240:
		await wait(1.0)
		for p in main.crabs.at_home.pals:
			if main.home.is_in_room(p.tile):
				came[int(p.c.uid)] = true
	print("small crabs who came into the drawn room: %d of %d" % [came.size(), main.crabs.at_home.pals.size()])
	check(not came.is_empty(), "somebody small has been in")


func case_a_drawn_room() -> void:
	await plot()
	company()
	build(square(Vector2i(1, 1), 4, 3))
	for each: Array in [["armchair", 1, 1], ["floor_cushion", 4, 1]]:
		sim.state.bag.stored_items.append({"id": each[0], "from_place": "long_sand", "skin": null})
		sim.place_stored(each[0], Vector2i(each[1], each[2]), 0, main.clock.now())
	main.home.refresh()
	stand(Vector2i(2, 3))
	await wait(1.0)
	check(main.housemates.inside().is_empty(), "nobody is in yet")
	await until(func() -> bool: return main.housemates.inside().size() == 1, "somebody comes in where the player is", 60.0)
	await until(func() -> bool: return main.kin.out.ones[0].seat.get("cosy", false), "and lies down", 60.0)
	stand(Vector2i(0, 5))
	await wait(2.0)
	check(main.housemates.inside().is_empty(), "outside there is no room to be in")


func case_nobody_to_come() -> void:
	await quiet_home([["hut", 1, 1]])
	sim.state.kin = {"mine": [], "next_uid": 1, "news": []}
	main.kin.begin()
	await go_in("hut")
	await wait(30.0)
	check(mates().is_empty(), "a home without animals has none indoors")
	await go_out()


func case_what_they_like() -> void:
	await quiet_home([["stove", 1, 1], ["floor_cushion", 3, 1], ["water_bowl", 4, 3]])
	var all := {Vector2i(1, 1): true, Vector2i(3, 1): true, Vector2i(4, 3): true}
	check(Cosy.choose(sim, "quokka", all, {}, 0.0).id == "floor_cushion", "a cold stove is nothing to lie by")
	sim.switch(thing("stove"))
	check(Cosy.choose(sim, "water_dragon", all, {}, 0.0).id == "stove", "a dragon wants the warmth")
	check(Cosy.choose(sim, "tree_frog", all, {}, 0.0).id == "water_bowl", "and a frog the water")
	check(Cosy.choose(sim, "quokka", all, {int(thing("stove").uid): true}, 0.0).id == "floor_cushion", "what is taken is left alone")
	check(Cosy.choose(sim, "quokka", {}, {}, 0.0).is_empty(), "and nothing outside the room counts")
