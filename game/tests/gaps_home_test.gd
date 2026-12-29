extends "res://tests/faults_arranging_test.gd"
## Gaps once found in building, moving and putting away at home by asking of every step: none, too much, too little, too
## early, too late, reversed. Each refusal says why, and what is said is so.


## Only what is in this file. The rest has a test of its own.
func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", "the_words_fit_one_and_many,a_pond_is_not_called_tall,undo_is_only_there_while_it_can_work,a_fifth_house_says_why_it_is_bare,what_hung_inside_is_told_of,the_only_way_in_stays,a_bench_through_the_wall_is_told_of,a_view_in_a_frame_comes_back,a_roof_needs_no_walls")


func home(items := [], plants := []) -> void:
	await open_home(garden(items + [["lantern", 0, 0], ["lantern", 1, 0], ["lantern", 4, 0], ["lantern", 5, 0]], plants))


func room(tiles: Array) -> void:
	for t: Vector2i in tiles:
		check(Groundwork.change(sim, "wall_timber+tile", t, main.clock.now()) == "", "a room is drawn")
	House.settle(sim)
	main.home.refresh()


func kind(t: Vector2i, side: int) -> String:
	return House.plan(sim).sides[Rims.line(t, side)][2]


## Opens the tray at Doors with one of them chosen, and touches the front of a square, or its right side.
func touch_side(what: String, t: Vector2i, side := 2) -> String:
	if not main.build.on:
		main.build.open()
		await wait(1.5)
	main.build.show_tab(3)
	main.build.what = "side_" + what
	main.hud.hush()
	var out: Vector2i = Rims.SIDES[side]
	await tap_at(on_screen(main.home.to_global(main.home.tile_middle(t) + Vector3(out.x * 0.5, 1.2, out.y * 0.5))))
	await wait(0.4)
	return main.hud.toast_text()


# --- Cases ------------------------------------------------------------------------------------------------------------


## "The candle jars is in your satchel."
func case_the_words_fit_one_and_many() -> void:
	await home([["candle_jars", 3, 3]])
	check(Layouts.keep(sim, main.clock.now()), "this is how it stands")
	main.arrange.put_away([thing("candle_jars")])
	await wait(0.4)
	check("the candle jars" in main.hud.toast_text() and " is " not in main.hud.toast_text(), "put away: " + main.hud.toast_text())
	main.arrange.put_away([thing("lantern"), sim.state.home.items[1], sim.state.home.items[2]])
	await wait(0.4)
	check("the lantern and 2 more" in main.hud.toast_text(), "and how many went: " + main.hud.toast_text())
	main.build.things.go_back()
	await wait(0.4)
	sim.state.bag.stored_items.clear()
	main.build.things._go_back_to(0)
	await wait(0.4)
	check("the candle jars" in main.hud.toast_text() and "isn't" not in main.hud.toast_text(), "and gone: " + main.hud.toast_text())


## A room drawn over a pond was refused with "That is taller than a roof."
func case_a_pond_is_not_called_tall() -> void:
	await home()
	var tile := Vector2i(2, 3)
	check(Groundwork.change(sim, "water", tile, main.clock.now()) == "", "there is a pond")
	main.home.refresh()
	main.build.open()
	await wait(1.5)
	main.build.show_tab(1)
	main.build.what = "wall_timber"
	await tap_at(ground(tile))
	await wait(0.4)
	check(House.map(sim).is_empty() and main.hud.toast_text() == main.words.hints.house_wet, "it is said that there is a pond: " + main.hud.toast_text())
	check(Groundwork.change(sim, "stone", tile, main.clock.now()) == "" and House.change(sim, "wall_timber+tile", tile, main.clock.now()) == "", "and other ground over it helps, as was said")
	main.home.refresh()


## Undo beside a thing that was moved did nothing at all once something else stood where it came from. It isn't there then,
## and comes back once that place is free.
func case_undo_is_only_there_while_it_can_work() -> void:
	await home([["table", 2, 3], ["bench", 1, 5]])
	var table := thing("table")
	var before := [{"uid": int(table.uid), "tile": Vector2i(2, 3), "turn": 0, "id": "table"}]
	sim.move_thing(table, Vector2i(4, 4), 0)
	sim.move_thing(thing("bench"), Vector2i(2, 3), 0)
	main.home.refresh()
	main.arrange.moved(before)
	main.hands.keep_warm(int(table.uid))
	await wait(1.0)
	var undo := func() -> Array: return main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == "back")
	check(undo.call().is_empty() and not main.arrange.tokens.is_empty(), "no Undo that could only refuse")
	sim.move_thing(thing("bench"), Vector2i(1, 5), 0)
	main.home.refresh()
	main.hands.stay_warm()
	await wait(0.8)
	check(undo.call().size() == 1, "Undo lies beside it once it can work")
	if undo.call().is_empty():
		return
	await tap_at(undo.call()[0].at)
	await wait(0.8)
	check(Sim.tile_of(table) == Vector2i(2, 3), "and takes it back")


## Only four huts and cottages have a room of their own. The fifth could only be looked into, and nothing said why.
func case_a_fifth_house_says_why_it_is_bare() -> void:
	check(Rooms.MOST == 4 and "Four houses" in main.words.tales.inside_full, "it says how many there can be")
	var s := garden([["cottage", 1, 2]])
	s.rooms = {}
	for i in range(1, 5):
		s.rooms[str(i)] = {"items": [], "plants": [], "terraces": ["room_hut"], "next_uid": 1, "style": 0}
		s.bag.stored_items.append({"id": "hut", "from_place": "long_sand", "skin": null, "room": i})
	await open_home(s)
	main.stories.go_in(thing("cottage"))
	await until(func() -> bool: return main.stories.inside >= 0, "in they go", 15.0)
	check(not main.rooms.on() and main.hud.toast_text() == main.words.tales.inside_full, "and are told why it is bare: " + main.hud.toast_text())
	await until(func() -> bool: return main.hud.is_open(), "asked how long to stay", 8.0)
	await press("Come out")


## A painting went into the satchel with the house, and only the wood was spoken of.
func case_what_hung_inside_is_told_of() -> void:
	await home()
	await room([Vector2i(2, 3), Vector2i(3, 3), Vector2i(2, 4), Vector2i(3, 4)])
	House.set_side(sim, Vector2i(2, 3), 0, "wall")
	sim.state.bag.stored_items.append({"id": "wall_lamp", "from_place": "long_sand", "skin": null})
	check(not sim.place_stored("wall_lamp", Vector2i(2, 3), 0, main.clock.now()).is_empty(), "a lamp hangs inside")
	main.home.refresh()
	main.build.take_down(Vector2i(2, 3))
	await wait(0.4)
	check(sim.stored_count("wall_lamp") == 1 and main.hud.toast_text() == main.words.hints.house_down_hung, "it is said where that went: " + main.hud.toast_text())


## Doors: the only way into a room can't be shut. That was refused with a tap and no word, and the wall that had been asked
## for came by itself as soon as there was another way in.
func case_the_only_way_in_stays() -> void:
	await home([["bench", 2, 2], ["table", 1, 3], ["table", 3, 3]])
	await room([Vector2i(2, 3)])
	check(kind(Vector2i(2, 3), 2) == "door", "the front is the only way out")
	var said := await touch_side("wall", Vector2i(2, 3))
	check(kind(Vector2i(2, 3), 2) == "door" and said == main.words.hints.house_only, "it stays, and is told why: " + said)
	check(House.at(sim, Vector2i(2, 3)).sides.is_empty() and not main.build.undo.can(sim), "nothing waits to change by itself")
	sim.put_away(thing("table"))
	sim.put_away(thing("table"))
	main.home.refresh()
	said = await touch_side("wall", Vector2i(2, 3))
	check(kind(Vector2i(2, 3), 2) == "wall" and House.ways_in(sim).size() == 1 and said == main.words.hints.house_door_moved, "with another way in it is a wall, and it is said where the door went: " + said)
	said = await touch_side("wall", Vector2i(2, 3))
	check(said == "", "a wall that is one already needs no words: " + said)


func case_a_bench_through_the_wall_is_told_of() -> void:
	await home([["bench", 3, 3]])
	await room([Vector2i(2, 3), Vector2i(3, 3)])
	check(kind(Vector2i(3, 3), 1) == "open", "a bench half out keeps the wall open")
	var said := await touch_side("wall", Vector2i(3, 3), 1)
	check(kind(Vector2i(3, 3), 1) == "open" and said == main.words.hints.house_across, "and that is said: " + said)


## A touch on a frame to look at its view painted another over it, and the first was gone for good.
func case_a_view_in_a_frame_comes_back() -> void:
	await home([["picture_frame", 2, 3]])
	var frame := thing("picture_frame")
	var shows := func() -> String: return frame.look.shows if frame.get("look") is Dictionary else ""
	for id: String in ["p1", "p2"]:
		main._touch_thing(frame)
		await until(func() -> bool: return shows.call() == id, "a touch keeps the view", 10.0)
	check(Paintings.ids(sim) == ["p2"], "the second is painted over the first")
	var undo := func() -> Array: return main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == "back" and t.age > 0.5)
	await until(func() -> bool: return not undo.call().is_empty(), "Undo lies beside it", 5.0)
	check(main.arrange._says(undo.call()[0]) == "Undo", "and is called that")
	await tap_at(undo.call()[0].at)
	await wait(0.4)
	check(shows.call() == "p1" and Paintings.ids(sim) == ["p1"] and frame.look.mine == "p1", "the first view is back: %s %s" % [frame.look, Paintings.ids(sim)])


## At Roof it was said that walls come first, and then a touch on the ground drew a porch. At Doors a porch had walls to touch.
func case_a_roof_needs_no_walls() -> void:
	await home()
	main.build.open()
	await wait(1.5)
	main.build.show_tab(2)
	await wait(0.2)
	check("ground" in main.hud.toast_text() and "walls first" not in main.hud.toast_text(), "a roof can go on the ground: " + main.hud.toast_text())
	await tap_at(ground(Vector2i(2, 3)))
	await wait(0.4)
	check(House.at(sim, Vector2i(2, 3)).get("wall", "-") == "", "and does")
	main.build.show_tab(3)
	await wait(0.2)
	check(main.hud.toast_text() == main.words.hints.house_no_wall, "but there is no wall for a door yet: " + main.hud.toast_text())
