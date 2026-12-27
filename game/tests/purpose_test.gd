extends "res://tests/inner_walls_test.gd"
## A bathroom and a living room in one drawn house, everything in them used by touch, and what a room that is for one thing
## is good for (core/purpose.gd). Then a hut whose walls and floor are chosen each by itself.
## godot --headless --path game --fixed-fps 160 -s res://tests/purpose_test.gd


func play() -> void:
	read_again()
	rules_of_rooms()
	await used_by_touch()
	await in_a_hut()


## What hangs keeps the door away from its wall, whichever of them the door would go to if nothing hung there yet. So a home
## that is read has to hang all of it at once, or the first curtains are in the satchel after every opening.
func read_again() -> void:
	draw_house()
	var door := func() -> Array: return House.plan(sim).sides.values().filter(func(l: Array) -> bool: return l[2] == "door")[0]
	var first: Array = door.call()
	var pot := put("pot", first[0] + Rims.SIDES[first[1]])  # With something before it, the door goes elsewhere.
	check(door.call() != first, "the door is somewhere else now: %s, and it was %s" % [door.call(), first])
	for id: String in ["curtains", "wall_lamp"]:
		for p: Array in Hanging.places(sim, -1, id):
			if p[1] != 3:
				put(id, p[0], p[1])
	sim.put_away(pot)
	House.forget()
	check(not Hanging.at(sim, first[0], first[1]).is_empty() and Hanging.astray(sim).is_empty(), "what hangs where the door was stays there when the way is free again")
	var again := SaveFile.decode(SaveFile.encode(sim.state))
	House.forget()
	var said := Mend.home(again, sim.content, main.clock.now())
	House.forget()
	check(said.is_empty(), "and the home is read as it was left, with %d things on its walls: %s" % [Hanging.all(sim).size(), said])
	for part: Dictionary in sim.state.home.items.duplicate():
		if Hanging.is_on_wall(sim, part):
			sim.put_away(part)
	main.build.take_down(Vector2i(2, 2))
	sim.state.home.items.clear()
	sim.state.bag.stored_items.clear()
	House.forget()
	main.home.refresh()


func rules_of_rooms() -> void:
	draw_house()
	check(House.is_bare(sim, Vector2i(2, 2)) and not House.is_bare(sim, Vector2i(0, 0)), "a drawn room has a floor, and the garden hasn't")
	check(Purpose.of(sim, Vector2i(2, 2)) == "", "an empty room is for nothing in particular")
	put("bath_tub", Vector2i(1, 1), 0)
	check(Purpose.of(sim, Vector2i(3, 3)) == "bathroom", "with a bath it is a bathroom")
	put("sofa", Vector2i(2, 4), 2)
	check(Purpose.of(sim, Vector2i(3, 3)) == "" and Purpose.warmth(sim, Vector2i(3, 3)) == 1.0, "with a bath and a sofa it is neither")
	check(Purpose.KINDS.values().all(func(ids: Array) -> bool: return ids.all(func(id: String) -> bool: return Sizes.kind(id) == id)), "a longer sofa or a wider bed counts like the usual one")
	for x in range(1, 5):
		inner(Vector2i(x, 2), 2)
	check(Purpose.of(sim, Vector2i(3, 1)) == "bathroom" and Purpose.of(sim, Vector2i(3, 4)) == "living_room", "with a wall between them it is both")
	var now: float = main.clock.now()
	Kitchen.warm_up(sim, now, Purpose.warmth(sim, Vector2i(3, 1)))
	check(Kitchen.is_hot(sim, now + 3500.0) and not Kitchen.is_hot(sim, now + 3700.0), "the warmth lasts an hour in there")
	var windows: Array = Hanging.places(sim, -1, "curtains")
	check(not windows.is_empty() and windows.all(func(p: Array) -> bool: return Hanging.wall_at(sim, p[0], p[1]) == "window" and not sim.can_place("hung_painting", p[0], p[1])), "curtains go over windows, and pictures don't")
	var many: int = House.plan(sim).sides.values().filter(func(l: Array) -> bool: return l[2] == "window").size()
	windows = windows.filter(func(p: Array) -> bool: return p[1] == 1)
	for p: Array in windows:
		put("curtains", p[0], 1)
	check(House.plan(sim).sides.values().filter(func(l: Array) -> bool: return l[2] == "window").size() == many and Hanging.astray(sim).is_empty(), "a window with curtains stays one")
	put("washstand", Vector2i(4, 1), 0)
	put("folding_screen", Vector2i(3, 2), 0)
	put("towel_rail", Vector2i(3, 1), 0)
	put("low_table", Vector2i(2, 3), 0)
	put("floor_lamp", Vector2i(4, 4), 2)
	sim.state.bag.keepsakes = ["sea_glass"]
	main.home.refresh()


func use(id: String) -> void:
	main.hud.hush()
	main.hud.cloth.open = false
	await tap_it(thing(id))


func used_by_touch() -> void:
	main.walker.enter(Vector2i(1, 3), main.home.tile_middle, main.open_at_home)
	await wait(1.5)
	await recentre()
	main.view.zoom = 0.55
	await wait(1.0)
	await picture("living-room")
	await use("sofa")
	await until(func() -> bool: return main.person.action == "sit", "they sit on the sofa")
	await until(func() -> bool: return main.hud.toast_text() == main.content.said.parlour.living_room, "and are told what the room is good for")
	await wait(0.8)
	await picture("sofa")
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	await wait(1.5)
	await recentre()
	await picture("bathroom")
	await use("washstand")
	await until(func() -> bool: return main.person.action == "splash", "they wash")
	await until(func() -> bool: return main.hud.toast_text() == main.content.said.parlour.bathroom, "and hear about the bathroom")
	await use("towel_rail")
	await until(func() -> bool: return main.hud.toast_text() == main.content.said.parlour.dry, "they dry their hands")
	var shirt := Wardrobe.find(sim, "striped_shirt", main.clock.now())
	Laundry.wash(sim, [int(shirt.uid)], main.clock.now())
	await use("towel_rail")
	await until(func() -> bool: return shirt.at == "line" and int(shirt.line_uid) == int(thing("towel_rail").uid), "a wet shirt goes up on the rail")
	await wait(0.8)
	await picture("rail")
	await use("towel_rail")
	await touch_button("wear")
	await until(func() -> bool: return shirt.at == "worn", "and on again from there")
	await use("folding_screen")
	await until(func() -> bool: return main.hud.cloth.open, "behind the screen are their clothes")
	main.hud.cloth.open = false
	await wait(0.5)
	var curtains := thing("curtains")
	main.furniture.sets.parlour.touch(curtains, Vector2.ZERO)
	await until(func() -> bool: return HomeSet.own(curtains, "open", true) == false, "the curtains are drawn")
	await wait(1.0)
	main.view.zoom = 0.5
	await wait(1.0)
	await picture("curtains")


func in_a_hut() -> void:
	for item: Dictionary in sim.state.home.items.duplicate():
		sim.put_away(item)
	sim.state.home.items.clear()
	sim.state.bag.stored_items.clear()
	main.home.refresh()
	var hut := put("hut", Vector2i(1, 1))
	main.home.refresh()
	await wait(0.5)
	main.uses.touch(hut, Vector2(195, 400))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "they are inside", 40.0)
	main.satchel.open("home:indoors")
	await wait(1.5)
	await picture("choices")
	check(main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "look").size() == 6, "three walls and three floors")
	main.furniture.sets.indoors.act({"kind": "look", "id": "cabin"})
	check(Hanging.places(sim, -1, "curtains").is_empty() and not Hanging.places(sim).is_empty(), "made curtains are for drawn houses, for a hut has its own")
	check(int(sim.state.home.style) == 2 and Rooms.floor_of(sim.state.home) == 0, "new walls leave the floor")
	main.furniture.sets.indoors.act({"kind": "look", "id": "floor_shells"})
	check(int(sim.state.home.style) == 2 and Rooms.floor_of(sim.state.home) == 1, "and a new floor leaves the walls")
	await wait(1.0)
	await picture("hut")
