extends "res://tests/home_base.gd"
## Goes through the doors of a hut and a cottage, furnishes the rooms by touch, uses everything in them, and checks that
## they are kept wherever the house goes and never count for the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_indoors_test.gd


func play() -> void:
	put("hut", Vector2i(1, 1))
	await into("hut")
	await a_new_room()
	await new_walls()
	await furnish_it()
	await lie_down()
	await use_things()
	await grow_something()
	await out_and_in()
	await house_moves()
	await opened_again()
	for_visitors()
	damaged()
	await many_houses()


func into(id: String) -> void:
	main.uses.touch(thing(id), Vector2(195, 400))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "through the door of the %s" % id, 40.0)
	await wait(0.5)


func out() -> void:
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "out again", 20.0)
	await wait(0.5)


func garden() -> Dictionary:
	return Rooms.garden(sim)


func a_new_room() -> void:
	check(sim.state.home.items.map(func(i: Dictionary) -> String: return i.id) == ["bed_roll"], "a new room has a bed-roll in it and nothing else")
	check(main.hud.toast_text() == main.content.said.indoors.first, "and one line about it")
	check(not main.crab.visible, "the garden is out of sight")
	check(main.home is Room and sim.terrace_of(main.walker.tile) == "room_hut", "the player stands in the room")
	main.save()
	var saved: Dictionary = main.save_file.read()
	check(saved.home.items.size() == 1 and saved.home.items[0].id == "hut" and "terrace_1" in saved.home.terraces, "what is saved meanwhile has the garden for its home")
	check(saved.rooms["1"].items.size() == 1, "and the room beside it")
	sim.tick(main.clock.now())
	check(sim.state.home.terraces == ["room_hut"], "time passing leaves the room in place")
	check(not sim.can_place("cottage", Vector2i(20, 0), 0) and not sim.can_plant(Vector2i(21, 1)), "no houses in houses, and no seeds in floorboards")
	await picture("new")


func new_walls() -> void:
	check(main.sound.indoors, "the sea is heard through the wall")
	await recentre()
	for look: String in ["Sea green", "Ship's cabin"]:
		var side := ""
		for each: String in main.home._walls:
			if main.home._walls[each].visible and each != "right":
				side = each
		var wall: Node3D = main.home._walls[side]
		await tap_at(on_screen(wall.global_transform * Vector3(main.home._long(side) * 0.36, 1.9, 0)))
		await until(func() -> bool: return main.hud.cloth.open, "a touch on the %s wall lays out the looks" % side)
		await wait(0.6)
		check(main.hud.cloth.things.map(func(t: Dictionary) -> String: return t.name) == ["White boards", "Sea green", "Ship's cabin", "Honey floor", "Pale floor", "Dark floor"], "three walls, then three floors")
		await picture("looks")
		await tap_on_cloth("look", "shells" if look == "Sea green" else "cabin")
		await wait(1.2)
		check(main.home.style == ("shells" if look == "Sea green" else "cabin") and not main.hud.cloth.open, "the room is done up as %s" % look)
		await picture("walls_" + main.home.style)
	main.rooms.dress(0)
	await wait(1.0)


func furnish_it() -> void:
	var made := await make_by_hand("armchair")
	check(made.get("id") == "armchair" and sim.terrace_of(Sim.tile_of(made)) == "room_hut", "something is made and set down indoors")
	check(garden().items.size() == 1, "and not in the garden")
	var uid := int(thing("armchair").uid)
	await recentre()
	var from := on_screen(main.home.things[uid].global_position + Vector3(0, 0.4, 0))
	var was := Sim.tile_of(thing("armchair"))
	touch(from, true)
	await until(func() -> bool: return main.hands.busy(), "holding it lifts it")
	var to := Vector2i(20, 3) if was != Vector2i(20, 3) else Vector2i(22, 3)
	await set_down(on_screen(main.home.to_global(main.home.tile_middle(to))) + Vector2(0, 60.0))
	check(Sim.tile_of(thing("armchair")) != was, "it is put somewhere else")
	var turn := int(thing("armchair").turn)
	await wait(0.6)
	await hold_at(on_screen(main.home.things[uid].global_position + Vector3(0, 0.4, 0)))
	touch(main.hands.finger, false)
	await turn_by_token()
	await until(func() -> bool: return int(thing("armchair").turn) != turn, "its tokens are beside it, as outside, and one turns it")
	await wait(6.5)
	await picture("furnished")


func lie_down() -> void:
	await tap_thing("bed_roll", Vector3(0, 0.15, 0))
	await until(func() -> bool: return main.person.action == "lie" and main.hud.is_open(), "lying on the bed-roll")
	main.light_override = "dusk"
	await wait(0.2)
	main.sleeping.ask()
	await press("Once it's dark")
	await until(func() -> bool: return main.light_now() == "night" and not main.sleeping.is_on() and main.mode == main.Mode.HOME and main._page <= 0.05, "getting up at night")
	check(main.rooms.on() and main.home.lamps().size() == 1, "still in the room, with a little warmth in it")
	await picture("night")
	main.light_override = "day"


func use_things() -> void:
	sim.state.home.items = []
	main.home.refresh()
	put("bed", Vector2i(20, 0))
	put("stove", Vector2i(22, 0))
	put("floor_lamp", Vector2i(23, 0))
	put("mirror", Vector2i(20, 2), 3)
	put("armchair", Vector2i(21, 3), 2)
	await tap_thing("bed", Vector3(0, 0.5, 0))
	await until(func() -> bool: return main.person.action == "lie" and main.hud.is_open(), "lying in bed")
	await press("Now")
	await until(func() -> bool: return main.mode == main.Mode.HOME and main._page <= 0.05 and main.person.action == "", "up again")
	check(not sim.is_on(thing("stove")), "a stove starts cold")
	await tap_thing("stove", Vector3(0, 0.45, 0.2))
	await until(func() -> bool: return sim.is_on(thing("stove")), "a touch lights it")
	await wait(3.0)
	check(main.home.lamps().size() == 3, "the stove and the lamp give light")
	sim.state.bag.gifts["taro"] = 1
	await tap_thing("stove", Vector3(0, 0.45, 0.2))
	await until(func() -> bool: return main.hud.cloth.open and main.satchel.mode == "cooking", "touched again, it cooks")
	main.cooking.act({"kind": "food", "id": "taro"})
	main.cooking.start()
	await until(func() -> bool: return not main.cooking.busy(), "the pot is done")
	check(Kitchen.bowls(sim, "roast_taro") == 1 and sim.is_on(thing("stove")), "a dish comes off the stove, which stays lit")
	sim.state.kitchen.dishes = {}
	await wait(3.0)
	await tap_thing("floor_lamp", Vector3(0.1, 1.35, 0))
	await until(func() -> bool: return not sim.is_on(thing("floor_lamp")), "a touch puts the lamp out")
	await tap_thing("mirror", Vector3(0, 0.95, 0))
	await until(func() -> bool: return main.crabs.book is LooksPage, "the mirror shows how you look")
	main.crabs.close_book()
	await close_cloth()
	sim.put_away(thing("stove"))
	main.home.refresh()
	put("dresser", Vector2i(22, 0))
	await tap_thing("dresser", Vector3(0, 0.5, 0.2))
	await until(func() -> bool: return main.hud.cloth.open, "the drawers bring out the clothes")
	await close_cloth()
	sim.put_away(thing("dresser"))
	main.home.refresh()
	put("bookcase", Vector2i(22, 0))
	await tap_thing("bookcase", Vector3(0, 0.85, 0.1))
	await until(func() -> bool: return main.hud.toast_text() == main.content.said.indoors.no_tales, "no letters yet")
	sim.state.secrets.append("s_marks")
	await tap_thing("bookcase", Vector3(0, 0.85, 0.1))
	await until(func() -> bool: return main.hud.is_open(), "a tale to read again")
	main.hud.close()
	sim.state.secrets.erase("s_marks")
	await wait(1.0)
	# Into the satchel from under the person.
	await tap_thing("armchair", Vector3(0, 0.45, 0))
	await until(func() -> bool: return main.person.action == "sit", "sitting in the armchair")
	touch(on_screen(main.home.things[int(thing("armchair").uid)].global_position + Vector3(0, 0.3, 0)), true)
	await until(func() -> bool: return main.hands.busy(), "it is lifted with somebody in it")
	await set_down(main.hud.satchel.position + main.hud.satchel.size * 0.5)
	await wait(1.0)
	check(not sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "armchair") and sim.stored_count("armchair") == 1 and main.person.action == "", "put away, and the person is on their feet")


func grow_something() -> void:
	put("pot", Vector2i(23, 1))
	var before: Array = garden().plants.duplicate()
	var plant := plant("pigface", Vector2i(23, 1))
	check(sim.is_grown(plant), "a plant in a pot grows indoors")
	check(garden().plants == before, "and is not in the garden")
	var room := Rooms.step_out(sim)
	check(sim.state.home.plants.is_empty() and sim.things_placed() == Rooms.items(sim).size() + 1, "everything in the rooms counts as placed")
	Rooms.step_in(sim, room)
	sim.put_away(sim.item_at(Vector2i(23, 1)))
	check(sim.plant_at(Vector2i(23, 1)).is_empty() and MakeSpace.next_potted(sim, "pigface").get("stage") == plant.stage, "with the pot put away, nothing grows out of the floorboards and the plant waits in the satchel")
	put("pot", Vector2i(23, 1))
	MakeSpace.set_down(sim, "pigface", Vector2i(23, 1), sim.state.last_seen_utc)
	main.home.refresh()


func out_and_in() -> void:
	await recentre()
	var door := func() -> Vector2: return on_screen(main.home.to_global(main.home.door_points()[0]))
	await tap_at(door.call())
	await out()
	check(main.home.visible and main.home.get_parent() == main.crab.back, "the garden is there again")
	check(main.crab.visible and main.view.shot == "home" and sim.outdoors.is_empty(), "and everything outside")
	check(sim.terrace_of(main.walker.tile) == "terrace_1", "the player is on the doorstep")
	await into("hut")
	check(sim.state.home.items.size() == 5 and not main.hud.toast_text() == main.content.said.indoors.first, "it is as it was left")
	for i in 14:  # Pinching out steps back into the garden.
		if not main.rooms.on() or main.mode == main.Mode.MOVING:
			break
		await two_fingers(Vector2(60, 300), Vector2(330, 560), Vector2(150, 390), Vector2(240, 470))
	await out()
	await into("hut")
	main._come_back(main.clock.now() + 4000.0)
	check(not main.rooms.on() and main.view.shot != "room_hut" and main.home.visible, "after some hours away the game opens outside")
	await wait(1.0)


func house_moves() -> void:
	var n := int(thing("hut").room)
	sim.put_away(thing("hut"))
	main.home.refresh()
	sim.tick(main.clock.now())
	check(sim.place_stored("hut", Vector2i(3, 2), 1, main.clock.now()).room == n, "a house keeps its room in the satchel")
	main.home.refresh()
	await into("hut")
	check(sim.state.home.items.size() == 5, "and everything in it")
	main.rooms.leave()
	await out()


func opened_again() -> void:
	await into("hut")
	main.save()
	main.swap_home(main.clock.skipped)
	await wait(2.0)
	check(not main.rooms.on() and sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "hut"), "the game opens in the garden")
	check(Rooms.all(sim)["1"].items.size() == 5 and Rooms.all(sim)["1"].plants.size() == 1, "with the room as it was")
	main.nipper.body.visible = false
	main.ideas_on = false
	await into("hut")
	check(main.home.things.size() == 6, "and all of it is drawn")
	main.rooms.leave()
	await out()


func for_visitors() -> void:
	var state := SaveFile.decode(SaveFile.encode(Friends.for_friends(Rooms.whole(sim))))
	check(not state.has("rooms"), "friends are not sent the rooms")
	state.rooms = {"1": {"items": "nonsense"}}
	state.home.terraces.append("room_hut")
	state.home.items.append({"id": "bench", "uid": 900, "tile": [21, 1], "turn": 0})
	var visit := Friends.tidy_visit(state.duplicate(true), main.content)
	check(visit.home.terraces == sim.state.home.terraces and not visit.home.items.any(func(i: Dictionary) -> bool: return int(i.uid) == 900), "nor can a friend's home have a floor out there")
	var kept := Visits.as_seen(state.duplicate(true), sim)
	check(kept.get("rooms", {}).is_empty() and "room_hut" not in kept.home.terraces, "nor one that is kept here")


func many_houses() -> void:
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != "hut")
	var had: int = sim.state.bag.stored_items.size()
	var seeds := int(sim.state.bag.seeds.get("pigface", 0))
	Rooms.sweep(sim)
	check(sim.state.rooms.is_empty() and sim.state.bag.stored_items.size() == had + 5 and int(sim.state.bag.seeds.pigface) == seeds + 1, "when a house is gone for good its furniture is in the satchel")
	for i in Rooms.MOST + 1:
		sim.state.bag.stored_items.append({"id": "cottage", "from_place": "long_sand", "skin": null})
	var numbers := []
	for house: Dictionary in sim.state.bag.stored_items.slice(-Rooms.MOST - 1):
		numbers.append(Rooms.number_of(sim, house))
	check(numbers == [1, 2, 3, 4, 0], "as many rooms as there may be: %s" % [numbers])
	main.home.refresh()
	sim.state.bag.stored_items.pop_back()
	sim.place_stored("cottage", Vector2i(1, 2), 0, main.clock.now())
	main.home.refresh()
	await into("cottage")
	check(sim.state.home.terraces == ["room_cottage"], "a cottage has a wider room")
	await tap_at(on_screen(main.home.to_global(main.home.tile_middle(Vector2i(29, 3)))))
	await until(func() -> bool: return main.walker.tile == Vector2i(29, 3) and not main.walker.is_walking(), "walking about in it")
	await picture("cottage")
	main.rooms.leave()
	await out()


## One bad piece in a room never costs the rest of it.
func damaged() -> void:
	var state: Dictionary = Rooms.whole(sim).duplicate(true)
	var n: String = state.rooms.keys()[0]
	state.rooms[n].items = [{"id": "armchair", "uid": 901, "tile": "nowhere", "turn": 0}, 7, {"id": "stove", "uid": 902, "tile": [22, 0], "turn": 0}]
	state.rooms[n].plants = [{"id": "taro", "uid": 903}]
	state.rooms["what"] = 3
	var stored: int = state.bag.stored_items.size()
	var seeds := int(state.bag.seeds.get("taro", 0))
	var other := Sim.new(sim.content, 4)
	other.resume(state, main.clock.now())
	check(state.rooms[n].items.size() == 1 and state.rooms[n].items[0].id == "stove", "what is sound stays in the room")
	check(state.bag.stored_items.size() == stored + 1 and int(state.bag.seeds.taro) == seeds + 1 and not state.rooms.has("what"), "the rest is in the satchel")
