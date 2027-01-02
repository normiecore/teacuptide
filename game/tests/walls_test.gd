extends "res://tests/home_base.gd"
## Hangs things on the walls of a drawn house and of a cottage by touch, uses them there, and takes the walls away from
## behind them. The rules are in core/hanging.gd, what the hands do in play/on_walls.gd.
## godot --headless --path game --fixed-fps 160 -s res://tests/walls_test.gd

const WALL := Vector2i(2, 1)  ## A tile against the back wall of the drawn house.


func play() -> void:
	outside()
	await in_a_drawn_house()
	await the_wall_goes()
	await the_house_goes()
	await in_a_cottage()


func draw_house() -> void:
	sim.state.bag.materials = {"driftwood": 90, "stone": 90, "fibre": 90}
	for x in range(1, 5):
		for y in range(1, 5):
			check(Groundwork.change(sim, "wall_timber+shingle", Vector2i(x, y), main.clock.now()) == "", "a room is drawn")
	House.settle(sim)
	for x in range(1, 5):
		House.set_side(sim, Vector2i(x, 1), 0, "wall")
	main.home.refresh()


## Where a finger is when what it carries hangs before the middle of a place on a wall, or over a tile.
func before(tile: Vector2i, side: int) -> Vector2:
	return on_screen(main.home.to_global(main.on_walls.middle(tile, side))) + Vector2(0, Hands.ABOVE * 0.75)


func over(tile: Vector2i) -> Vector2:
	return on_screen(main.home.to_global(main.home.tile_middle(tile) + Vector3(0, 0.85, 0))) + Vector2(0, Hands.ABOVE)


## Something out of the satchel, or already in the hand, is let go somewhere.
func let_go_at(where: Callable) -> void:
	for i in 45:
		main.hands.finger = where.call()
		await process_frame
	main.hands.let_go()
	await process_frame


func take(id: String) -> void:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	main.hud.hush()
	main.hands.finger = Vector2(195, 700)
	main.hands.take_out("stored", id)


func hang(id: String, tile: Vector2i, side: int) -> Dictionary:
	take(id)
	await let_go_at(before.bind(tile, side))
	var there := Hanging.at(sim, tile, side)
	check(Hanging.of(there.get("id", "")) == id, "%s hangs at %s, side %d: %s" % [id, tile, side, main.hud.toast_text()])
	return there


func pick_up(item: Dictionary) -> void:
	main.hands.finger = on_screen(main.home.things[int(item.uid)].to_global(Vector3(0, 1.4, -0.4)))
	main.hands.lift({"id": item.id, "how": "move", "thing": item, "plant": false, "turn": int(item.turn), "uid": int(item.uid)}, main.home.things[int(item.uid)])


func tap_it(item: Dictionary) -> void:
	main.arrange.clear()
	main.hands._warm_for = 0.0
	await wait(0.4)
	var uid := int(item.uid)
	var points: Array = ObjectModels.touch_points(item.id)
	await tap_at(on_screen(main.home.things[uid].to_global(points[0])))


## A lamp for a wall can't go on the grass, and it is said why.
func outside() -> void:
	check(Hanging.places(sim).is_empty(), "there are no walls yet")
	take("wall_lamp")
	main.hands.let_go()
	check(sim.stored_count("wall_lamp") == 1 and main.hud.toast_text() == main.content.said.walls.no_wall, "it goes back, and it is said where it belongs: " + main.hud.toast_text())
	sim.state.bag.stored_items.clear()


func in_a_drawn_house() -> void:
	draw_house()
	main.walker.enter(Vector2i(3, 3), main.home.tile_middle, main.open_at_home)
	await wait(1.5)
	await recentre()
	var painting := await hang("painting", WALL, 0)
	check(painting.id == "hung_painting" and sim.stored_count("painting") == 0, "a painting on a wall is a hung one")
	check(main.open_at_home(WALL), "the floor under it is free")
	await wait(0.6)
	check(main.home.things[int(painting.uid)].visible, "it can be seen")
	var tokens: Array = main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind)
	check("turn" not in tokens and "back" in tokens, "nothing to turn, and it can be put back: %s" % [tokens])
	await hang("harbour_clock", Vector2i(3, 1), 0)
	await hang("wall_lamp", Vector2i(4, 1), 0)
	await hang("wall_hanging", Vector2i(1, 1), 0)
	take("mirror")
	await let_go_at(before.bind(WALL, 0))
	check(Hanging.at(sim, WALL, 0).id == "hung_painting", "a place that is taken stays as it was")
	for item: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return Hanging.of(i.id) == "mirror"):
		sim.put_away(item)
	sim.state.bag.stored_items.clear()
	main.home.refresh()
	await wait(1.0)
	await picture("house")

	await tap_it(painting)
	await until(func() -> bool: return sim.seen("said:closer"), "a touch walks up to the painting")
	check(main.walker.tile == WALL, "right in front of it: %s" % main.walker.tile)
	var lamp := Hanging.at(sim, Vector2i(4, 1), 0)
	var lit := sim.is_on(lamp)
	await tap_it(lamp)
	check(sim.is_on(lamp) != lit, "the lamp answers at once")
	sim.switch(lamp)
	var woven := Hanging.at(sim, Vector2i(1, 1), 0)
	await tap_it(woven)
	await until(func() -> bool: return HomeSet.own(woven, "woven") == "waves", "the hanging has another pattern")
	main.hud.hush()
	await tap_it(Hanging.at(sim, Vector2i(3, 1), 0))
	await until(func() -> bool: return main.hud.toast_text() != "", "the clock tells the time")

	pick_up(painting)
	await let_go_at(over.bind(Vector2i(3, 3)))
	check(painting.id == "painting" and Sim.tile_of(painting) == Vector2i(3, 3), "taken down, it stands on the floor: %s" % [painting])
	await wait(0.5)
	main.arrange._uid = int(painting.uid)
	main.arrange.put_back()
	check(painting.id == "hung_painting" and Sim.tile_of(painting) == WALL and int(painting.turn) == 0, "Undo hangs it up again: %s" % [painting])
	pick_up(painting)
	main.hands._put_back(main.hands.carrying)
	main.hands.carrying = {}
	check(painting.id == "hung_painting", "and let go nowhere, it stays")
	await wait(0.5)
	main.save()
	check(int(main.save_file.read().save_version) == 4, "older builds leave this home alone")


## A window takes the place of a wall. What hung there is in the satchel, and one Undo brings back both.
func the_wall_goes() -> void:
	var before_it := BuildUndo.look(sim)
	House.set_side(sim, WALL, 0, "window")
	main.build.undo.keep(sim, before_it)
	main.on_walls.sweep()
	await wait(0.3)
	check(Hanging.at(sim, WALL, 0).is_empty() and sim.stored_count("painting") == 1, "the painting is in the satchel")
	check(main.hud.toast_text().contains("painting"), "and it is said: " + main.hud.toast_text())
	main.build.go_back()
	await wait(0.3)
	check(Hanging.at(sim, WALL, 0).get("id") == "hung_painting" and sim.stored_count("painting") == 0, "one Undo brings back the wall and what hung on it")


func the_house_goes() -> void:
	main.build.take_down(Vector2i(2, 2))
	await wait(0.3)
	check(Hanging.astray(sim).is_empty() and sim.stored_count("painting") == 1 and sim.stored_count("wall_lamp") == 1 and House.map(sim).is_empty(), "the whole house goes, and everything on its walls is kept")
	main.build.go_back()
	await wait(0.3)
	check(Hanging.at(sim, WALL, 0).get("id") == "hung_painting" and Hanging.at(sim, Vector2i(4, 1), 0).get("id") == "wall_lamp" and not House.map(sim).is_empty(), "and comes back")
	main.build.take_down(Vector2i(2, 2))
	sim.state.home.items = []
	sim.state.bag.stored_items.clear()
	main.home.refresh()


func in_a_cottage() -> void:
	put("cottage", Vector2i(1, 1))
	main.uses.touch(thing("cottage"), Vector2(195, 400))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "into the cottage", 40.0)
	await wait(1.0)
	await recentre()
	var places: Array = Hanging.places(sim).filter(func(p: Array) -> bool: return main.home.wall_shows(p[0], p[1]) and Rect2(50, 150, 290, 450).has_point(on_screen(main.home.to_global(main.on_walls.middle(p[0], p[1])))))
	check(places.size() >= 4, "there is room on the walls that show: %s" % [places])
	var shelf := await hang("keepsake_shelf", places[0][0], places[0][1])
	await hang("picture_frame", places[1][0], places[1][1])
	await hang("mirror", places[-1][0], places[-1][1])
	sim.state.bag.keepsakes = ["sea_glass"]
	await wait(1.0)
	await picture("cottage")
	await tap_it(shelf)
	await until(func() -> bool: return main.shelf.is_on(), "the shelf opens")
	check(main.walker.tile != Sim.tile_of(shelf), "and they stand beside it, not in front")
	await wait(1.5)
	await picture("shelf")
	main.shelf.finish()
	await wait(1.0)
	var glass: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "hung_mirror")
	await tap_it(glass[0])
	await until(func() -> bool: return main.crabs.book is LooksPage, "the mirror shows how you look")
	main.crabs.close_book()
