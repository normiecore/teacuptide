extends "res://tests/faults.gd"
## Faults once found in lifting, carrying, setting down and putting away what the player owns.


## A quiet home some weeks in, holding only these: things as [id, across, along], plants as [id, across, along, stage].
func calm(items := [], plants := []) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content)
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.materials = {"driftwood": 10, "stone": 10, "fibre": 10}
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	for p: Array in plants:
		s.home.plants.append({"uid": int(s.home.next_uid), "id": p[0], "tile": [p[1], p[2]], "planted_utc": now, "from_place": "long_sand", "stage": p[3],
			"stage_ready_utc": now + 9000.0, "cared_this_stage": true, "gift_ready_utc": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	await open_home(s)


## A point on the screen where a touch meets this very thing.
func spot(uid: int) -> Vector2:
	var at := func() -> Vector2: return on_screen(main.home.things[uid].global_position + Vector3(0, 0.15, 0))
	await bring(at)
	for r in 10:
		for i in 12:
			var p: Vector2 = at.call() + Vector2.from_angle(i * TAU / 12.0) * r * 7.0
			if in_view(p) and int(main.hands.thing_at(p).get("uid", -1)) == uid:
				return p
	check(false, "the %s can be touched" % sim.by_uid(uid).id)
	return at.call()


## Holds a thing until it is in the hand, and returns where the finger is.
func lift(id: String) -> Vector2:
	var at: Vector2 = await spot(int(thing(id).uid))
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "holding the %s lifts it" % id, 3.0)
	return at


# --- Cases ------------------------------------------------------------------------------------------------------------


## The plant was drawn anew as it grew and the hand kept hold of the old picture, so it froze in the air and every frame
## was a script fault until it was let go. A plant in a carried pot vanished.
func case_a_plant_that_grows_in_the_hand_stays_in_it() -> void:
	for held: String in ["taro", "pot"]:
		await calm([["pot", 2, 3]], [["taro", 2 if held == "pot" else 4, 3, 1]])
		var at: Vector2 = await lift(held)
		var plant := thing("taro")
		plant.stage_ready_utc = main.clock.now()
		await until(func() -> bool: return int(plant.stage) == 2, "it grows", 3.0)
		await carry(at, at + Vector2(50, -60))
		var node: Node3D = main.home.things[int(plant.uid)]
		check(node.position.y > 10.2, "it is up in the hand, and not at %s" % node.position)
		touch(at + Vector2(50, -60), false)
		await wait(1.0)
		check(main.home.things[int(plant.uid)].position.is_equal_approx(main.home.rest_of(plant).origin), "it stands where it was set down")


## The shell a small crab was about to move into could still be lifted. Put in the satchel, it was gone when the crab got
## there, the scene never ended, and every touch at home after that did nothing.
func case_the_shell_a_crab_is_moving_into_is_not_lifted() -> void:
	await calm([["shell_smooth", 3, 3]])
	var uid := int(thing("shell_smooth").uid)
	sim.crabs.data.mine = [{"uid": 1, "kind": "bell", "glaze": 0, "name": "", "met_utc": 1.0, "met_at": "long_sand", "age": "little", "shell": "", "shared": 90,
		"last_day": "", "extra_day": "", "out": true, "ready_utc": main.clock.now(), "for_uid": uid}]
	sim.crabs.data.next_uid = 2
	await until(func() -> bool: return main.crabs.busy(), "somebody starts to move house", 20.0)
	var at: Vector2 = on_screen(main.home.things[uid].global_position + Vector3(0, 0.15, 0))
	touch(at, true)
	await wait(0.6)
	slide_to(main.hud.satchel.get_global_rect().get_center(), at)
	await wait(0.2)
	touch(main.hud.satchel.get_global_rect().get_center(), false)
	await until(func() -> bool: return not main.crabs.busy(), "the move comes to an end", 15.0)
	check(sim.crabs.mine()[0].age == "grown" and thing("shell_smooth").is_empty() and sim.stored_count("shell_smooth") == 0, "the crab has its new shell")


## A touch in the instant after letting go stopped the fall. The thing hung in the air, and one just made stayed a pale
## shape that nobody put together.
func case_a_thing_touched_as_it_falls_still_lands() -> void:
	await calm()
	await pick_from_cloth("made", "lantern")
	await carry(main.hands.finger, Vector2(170, 480))
	touch(Vector2(170, 480), false)
	var item := thing("lantern")
	await process_frame
	var at: Vector2 = on_screen(main.home.things[int(item.uid)].global_position + Vector3(0, 0.3, 0))
	check(int(main.hands.thing_at(at).get("uid", -1)) == int(item.uid), "the touch meets it on its way down")
	await tap_at(at)
	await until(func() -> bool: return main.chores.has(int(item.uid)), "it is put together", 3.0)
	await until(func() -> bool: return not main.chores.busy(), "it is finished")
	check(main.home.things[int(item.uid)].position.is_equal_approx(main.home.rest_of(item).origin), "it stands on the ground")


## The two things made of metal had no weight. They stood where they were let go at once, without a sound, and a touch
## did not turn them.
func case_a_thing_of_metal_lands_too() -> void:
	await calm()
	var lands: int = main.home.falling.size()
	for id: String in ["tin_bath", "door_lamp"]:
		sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
		main.hands.finger = on_screen(main.home.to_global(main.home.tile_middle(Vector2i(2 if id == "tin_bath" else 4, 3))))
		main.hands.take_out("stored", id)
		await wait(0.4)
		main.hands.let_go()
		check(main.home.falling.size() == lands + 1 and main.hands.warm_thing() == thing(id), "the %s falls, and can be turned" % id)
		await wait(0.8)
		check(main.home.falling.size() == lands, "the %s has landed" % id)


## Somebody's parcel was left out as soon as there was more than a row of things in the satchel.
func case_a_parcel_is_seen_in_a_full_satchel() -> void:
	await calm()
	Favours.ask(sim, "f_bun", main.clock.now())
	for i in Satchel.CROWDED + 1:
		sim.state.bag.stored_items.append({"id": "lantern", "from_place": "long_sand", "skin": null})
	for id: String in ["taro", "ginger", "pigface", "sea_spinach", "lime"]:
		sim.state.bag.seeds[id] = 1
	main.satchel.fill()
	check(main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "material") and not main.hud.cloth.chips.all.is_empty(), "the satchel is full")
	check(main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "carry" and t.id == "f_bun"), "the parcel lies in it")


## Makes something, leaves it to finish by itself, and sends the person to use `id` instead.
func leave_work_for(id: String) -> void:
	await pick_from_cloth("made", "tarp_shelter")
	await carry(main.hands.finger, Vector2(130, 520))
	touch(Vector2(130, 520), false)
	await until(main.chores.busy, "something is being put together", 3.0)
	await tap_at(await spot(int(thing(id).uid)))


## While something else was still putting itself together, a bench could be taken from under somebody, who went on
## sitting in the air.
func case_whoever_sits_on_a_thing_gets_up_when_it_is_lifted() -> void:
	await calm([["bench", 2, 2]])
	await leave_work_for("bench")
	await until(func() -> bool: return main.person.action == "sit", "they sit down")
	check(main.chores.busy(), "the other thing is not finished yet")
	await put_in_satchel(await lift("bench"))
	check(main.person.action == "" and absf(main.person.position.y - main.home.height_of("terrace_1")) < 0.01, "nobody sits where the bench was (%s, \"%s\")" % [main.person.position, main.person.action])


## In the same way a washing line could be put away while somebody was hanging their coat on it. The coat then hung on a
## line that was not there: neither worn, nor in the basket.
func case_a_coat_is_not_hung_on_a_line_that_was_put_away() -> void:
	await calm([["washing_line", 1, 1]])
	await leave_work_for("washing_line")
	var at: Vector2 = await lift("washing_line")
	var bag: Vector2 = main.hud.satchel.get_global_rect().get_center()
	slide_to(bag, at)
	for i in 600:
		if main.person.action == "tie" and main.walker.tile.distance_to(Vector2i(2, 1)) < 3.0:
			break
		await process_frame
	touch(bag, false)
	await wait(1.0)
	for garment: Dictionary in sim.state.wardrobe.items:
		check(garment.at == "worn", "the %s is still worn, and not on a line in the satchel" % garment.id)


## A long thing turned where somebody stood beside it went straight through them, and they stayed there.
func case_nobody_is_left_standing_inside_a_thing_that_was_turned() -> void:
	await calm([["washing_line", 1, 2]])
	var line := thing("washing_line")
	touch(await lift("washing_line"), false)
	await wait(0.6)
	var beside := Sim.tile_of(line) + Vector2i(0, 1)
	main.walker.go([beside] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == beside and not main.walker.is_walking(), "they stand beside it", 5.0)
	main.hands.turn(line)
	await wait(1.5)
	check(int(line.turn) == 1, "the line has turned")
	check(main.open_at_home(main.walker.tile), "nobody stands in the line")


## Something flicked up out of the satchel and let go at once was said to have no room, in an empty garden.
func case_a_quick_flick_is_not_told_there_is_no_room() -> void:
	await calm()
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	var cloth: Cloth = main.hud.cloth
	await until(func() -> bool: return cloth.out > 0.95, "the cloth rolls out")
	var index: int = cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == "made" and cloth.middle_of(cloth.things.find(t)).x > 20.0)
	var at := cloth.middle_of(index)
	touch(at, true)
	await process_frame
	slide_to(at - Vector2(0, 50), at)
	check(main.hands.busy(), "it is in the hand")
	touch(at - Vector2(0, 60), false)
	await wait(0.3)
	check(main.hud.toast_text() != main.words.hints.no_room, "nothing is said about room")
	check(sim.state.bag.materials.values().all(func(n: Variant) -> bool: return int(n) == 10) and sim.state.bag.stored_items.is_empty(), "it is all back as it was")


## A pot with a plant in it could be set down on a rug, where nothing may be planted. With the pot put away, the plant
## grew out of the rug.
func case_a_potted_plant_does_not_end_up_growing_out_of_a_rug() -> void:
	await calm([["pot", 1, 2], ["rug", 3, 2]], [["taro", 1, 2, 0]])
	var at: Vector2 = await lift("pot")
	var rug: Vector2 = on_screen(main.home.global_transform * (main.home.tile_middle(Vector2i(3, 3)) + Vector3(0, 0.85, 0))) + Vector2(0, Hands.ABOVE)  # Where the finger is, with the pot over the rug.
	await carry(at, rug)
	touch(rug, false)
	await wait(1.0)
	check(Sim.tile_of(thing("pot")) != Vector2i(1, 2), "the pot was moved")
	await put_in_satchel(await lift("pot"))
	check(sim.stored_count("pot") == 1, "the pot is put away")
	check(sim.state.home.plants.is_empty() and MakeSpace.potted(sim, "taro") == 1, "the plant is not on the rug, and waits in the satchel")


## A plant could never be taken out again, so a garden that was once planted full stayed that way for good.
func case_a_plant_goes_into_the_satchel_and_out_again() -> void:
	await calm([], [["taro", 2, 3, 2]])
	await put_in_satchel(await lift("taro"))
	check(sim.state.home.plants.is_empty() and MakeSpace.potted(sim, "taro") == 1, "the plant is in the satchel")
	main.satchel.fill()
	var shown: Array = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "potted")
	check(shown.size() == 1 and shown[0].id == "taro", "and can be seen there")
	main.hands.finger = on_screen(main.home.to_global(main.home.tile_middle(Vector2i(3, 3))))
	check(main.hands.take_out("potted", "taro"), "it comes out")
	await wait(0.4)
	main.hands.let_go()
	await wait(0.6)
	check(sim.state.home.plants.size() == 1 and int(thing("taro").stage) == 2 and sim.state.bag.potted.is_empty(), "as grown as it went in")


## Something large could not be set down in a full garden, and the only advice was to clear nine places by hand.
func case_things_make_way_for_a_hut() -> void:
	var plants := []
	for x in 6:
		for y in 6:
			plants.append(["taro", x, y, 1])
	plants.remove_at(14)
	await calm([["bench", 0, -4]], plants)
	sim.state.bag.stored_items.append({"id": "site_hut", "from_place": "long_sand", "skin": null})
	main.hands.finger = on_screen(main.home.to_global(main.home.tile_middle(Vector2i(2, 3))))
	main.hands.take_out("stored", "site_hut")
	await wait(0.6)
	check(main.hands.carrying.tile != null, "there is somewhere to set it down")
	main.hands.let_go()
	await wait(1.2)
	check(not Sites.standing(sim).is_empty(), "the hut is marked out")
	check(sim.state.home.plants.size() + sim.state.bag.potted.size() == 35, "every plant is still somewhere")
	for plant: Dictionary in sim.state.home.plants:
		var gap: float = main.home.things[int(plant.uid)].position.distance_to(main.home.rest_of(plant).origin)
		check(gap < 0.02, "a plant that hopped aside landed where it belongs (%.2f)" % gap)
	var hut := Sites.standing(sim)
	check(main.space.can_undo(int(hut.uid)), "it can all be put back")
	await until(func() -> bool: return main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "back"), "Put back lies beside the hut", 4.0)
	main.arrange.put_back()
	await wait(1.0)
	check(Sites.standing(sim).is_empty() and sim.state.home.plants.size() == 35 and sim.state.bag.potted.is_empty(), "the hut is gone and every plant is back in the ground")


## On a full shelf, a table with something on it or a full cabinet, nearly every point took a find off, so they could
## hardly be moved. A shelf and a cabinet now come up whole from anywhere, a table from beside what lies on it.
func case_a_full_shelf_can_be_picked_up() -> void:
	for id: String in ["keepsake_shelf", "table", "cabinet"]:
		await calm([[id, 2, 2]])
		var uid := int(thing(id).uid)
		var places := Shelf.places(thing(id)).size()
		for i in places:
			var find: String = ["k_key", "s_teapot"][i % 2]
			sim.state.bag.keepsakes = [find]
			check(Shelf.set_at(sim, thing(id), i, "keepsake", find), "place %d of the %s is filled" % [i, id])
		main.home.refresh()
		await spot(uid)
		await wait(0.5)
		var all := 0
		var whole := 0
		for x in range(0, 390, 6):
			for y in range(80, 700, 6):
				var p := Vector2(x, y)
				if int(main.hands.thing_at(p).get("uid", -1)) == uid:
					all += 1
					whole += int(id != "table" or main.shelf.place_at(thing(id), p, ShelfView.HOLD_REACH, true) < 0)
		check(whole * 5 > all * 2, "the full %s comes up from a good part of it: %d of %d points" % [id, whole, all])
		var find: Vector2 = on_screen(main.shelf._spot(thing(id), 0) + Vector3(0, 0.12, 0))
		check(main.uses.pick_up(thing(id), find) == (id == "table"), "a finger right on a find is for the find on a table only: %s" % id)


## A hat held right over a free peg went to an animal standing further off, and one let go over nothing said nothing.
func case_clothes_go_where_they_are_let_go() -> void:
	Story.switch(false)  # A new home that skips its first hour, in which the story holds things back.
	await calm([["washing_line", 2, 2]])
	var hat: Dictionary = Wardrobe.find(sim, "straw_hat", main.clock.now())
	sim.crabs.data.waiting["long_sand"] = {"kind": "dapple", "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
	sim.crabs.bring_home("long_sand", main.clock.now())
	main.crabs._show_home()
	main.home.refresh()
	await wait(1.0)
	var p: SmallCrabs.Pal = main.crabs.at_home.pals[0]
	var line: Node3D = main.home.things[int(thing("washing_line").uid)]
	p.path.clear()
	p.node.global_position = line.global_position + Vector3(0, 0, 0.25)
	var peg := on_screen(line.global_transform * (ObjectModels.peg(0) - Vector3(0, 0.32, 0)))
	check(not main.dressing.who_at(peg, peg).is_empty(), "the crab is near enough to be meant")
	main.dressing.drop_garment(int(hat.uid), peg, peg)
	check(hat.at == "line", "the nearer peg has it: %s" % hat.at)
	var crab := on_screen(p.middle())
	Wardrobe.take_off(sim, int(hat.uid))
	main.dressing.drop_garment(int(hat.uid), crab, crab)
	check(hat.at == "friend", "right over the crab, it is the crab's: %s" % hat.at)
	main.hud.hush()
	main.dressing.give(main.dressing.who_at(crab, crab), hat)
	check("already" in main.hud.toast_text(), "offered it again, somebody says so: %s" % main.hud.toast_text())
	Wardrobe.wear(sim, int(hat.uid), main.clock.now())
	main.hud.hush()
	main.dressing.drop_garment(int(hat.uid), Vector2(20, 90), Vector2(20, 90))
	check(hat.at == "worn" and main.hud.toast_text() == Wardrobe.words().missed_worn, "let go over nothing, it stays on and says how to take it off: %s" % main.hud.toast_text())


## An empty planter answered only for seeds, and not when all there was to plant had been dug up.
func case_an_empty_pot_wants_a_plant_that_was_dug_up() -> void:
	await calm([["pot", 2, 2]], [["taro", 4, 3, 1]])
	sim.state.bag.seeds = {}
	check(not main.uses.has_to_plant(), "there is nothing to plant")
	MakeSpace.lift_out(sim, thing("taro"), main.clock.now())
	main.home.refresh()
	check(main.uses.has_to_plant(), "now there is")
	main.uses.touch(thing("pot"), Vector2.ZERO)
	await until(func() -> bool: return main.hud.cloth.open, "a touch on the pot opens the satchel", 5.0)
	main.hud.close()
