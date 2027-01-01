extends "res://tests/faults_arranging_test.gd"
## The Build button and its tray, by touch.

const HALL := [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3), Vector2i(2, 3), Vector2i(4, 3), Vector2i(4, 2)]


## Only what is in this file. The rest has a test of its own.
func _init() -> void:
	Story.switch(false)  # About what the story replaced. With it: story_part_N_test.gd.
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["a_new_home_has_no_button_yet", "ground_is_drawn_and_taken_away", "two_fingers_are_for_the_view", "the_phone_is_put_away_while_drawing",
			"what_stands_in_the_garden_is_left_alone", "drawn_ground_is_not_picked_up_by_hand", "large_words_fit", "a_room_is_drawn_and_walked_into", "doors_go_where_a_wall_is_touched", "nobody_walks_through_a_wall", "somebody_comes_for_a_patch",
			"a_floor_above_is_drawn_and_lived_on", "nobody_hangs_in_the_air", "only_the_stairs_go_up", "no_more_ground_says_what_else", "plants_grow_in_pots_upstairs", "glazed_walls_come_with_the_first_bricks", "what_is_found_elsewhere_is_named", "more_room_is_under_ground"]))


func begun(items := [], plants := []) -> Dictionary:
	var s := garden(items + [["lantern", 0, 0], ["lantern", 1, 0], ["bench", 2, 0], ["lantern", 4, 0], ["lantern", 0, 1], ["lantern", 5, 0]], plants)
	return s


func open_tray() -> void:
	await until(func() -> bool: return main.build.is_shown() and main.build._here > 0.9, "the button is there", 6.0)
	await tap_at(main.build.middle())
	await until(func() -> bool: return main.build.on and main.build._out >= 1.0, "a touch on it opens the tray", 4.0)
	await wait(1.0)


func choose(what: String) -> void:
	var i: int = main.build.choices().find(what)
	if i >= 0 and main.build._chip_box(i).end.x > 390.0:  # Pulled along until it shows.
		main.build._slide = minf(main.build._slide + main.build._chip_box(i).end.x - 390.0, main.build._widest())
	elif i >= 0 and main.build._chip_box(i).position.x < 0.0:
		main.build._slide = 0.0
	await tap_at(main.build._remove_box().get_center() if i < 0 else main.build._chip_box(i).get_center())
	check(main.build.what == what, "%s is chosen" % what)


func draw(tiles: Array) -> void:
	var from := ground(tiles[0])
	touch(from, true)
	await process_frame
	for tile: Vector2i in tiles.slice(1):
		var to := ground(tile)
		for i in range(1, 5):
			slide_to(from.lerp(to, i / 4.0), from.lerp(to, (i - 1) / 4.0))
			await process_frame
		from = to


func lift_finger(tile: Vector2i) -> void:
	touch(ground(tile), false)
	await wait(0.5)


func case_a_new_home_has_no_button_yet() -> void:
	await open_home(garden([["bench", 1, 1]]))
	await wait(1.0)
	check(not main.build.is_shown(), "with one bench there is no Build button")


func case_ground_is_drawn_and_taken_away() -> void:
	await open_home(begun())
	await open_tray()
	check(not main.hud.satchel_shown() and main.home._stakes != null, "string shows where the garden can go on")
	await choose("sand")
	var row := [Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3)]
	await draw(row)
	check(main.build.stroke != null and main.build.stroke.cost() == {"stone": 3} and int(sim.state.bag.materials.stone) == 40, "three stones, not paid yet: %s" % [main.build.stroke.cost() if main.build.stroke else {}])
	check(main.build._ghosts.size() == 3, "and it is there to be seen")
	await lift_finger(row[-1])
	check(row.all(func(t: Vector2i) -> bool: return Groundwork.what_is(sim, t) == "sand") and int(sim.state.bag.materials.stone) == 37, "then it is sand, and paid")
	check(main.build._ghosts.is_empty() and main.build.on, "and the next can be drawn")
	await choose(Groundwork.REMOVE)
	await draw(row)
	await lift_finger(row[-1])
	check(int(sim.state.bag.materials.stone) == 40 and Land.map(sim).is_empty(), "Remove hands it all back")
	await tap_at(main.build._done_box().get_center())
	await wait(1.0)
	check(not main.build.on and main.hud.satchel_shown() and main.home._stakes == null, "Done puts the tray away")
	check(absf(main.view.zoom - 1.0) < 0.02, "and the view goes back")


func case_two_fingers_are_for_the_view() -> void:
	await open_home(begun())
	await open_tray()
	var had := JSON.stringify(sim.state.home.items)
	touch(ground(Vector2i(3, 3)), true)
	await process_frame
	touch(ground(Vector2i(4, 4)), true, 1)
	await process_frame
	check(main.build.stroke == null and main.build._ghosts.is_empty() and main.fingers_down() == 2, "a second finger ends the drawing")
	touch(ground(Vector2i(4, 4)), false, 1)
	touch(ground(Vector2i(3, 3)), false)
	await wait(0.4)
	check(JSON.stringify(sim.state.home.items) == had and int(sim.state.bag.materials.driftwood) == 40, "and nothing was drawn")


func case_the_phone_is_put_away_while_drawing() -> void:
	await open_home(begun())
	await open_tray()
	touch(ground(Vector2i(3, 3)), true)
	await process_frame
	await put_away()
	check(main.build.stroke == null and main.build._ghosts.is_empty(), "the stroke is let go of")
	check(int(sim.state.bag.materials.driftwood) == 40, "and nothing is paid")
	await choose("moss")


func case_what_stands_in_the_garden_is_left_alone() -> void:
	await open_home(begun([], [["taro", 3, 3, 2]]))
	await open_tray()
	await choose("boards")
	var walker: Vector2i = main.walker.tile
	await tap_at(ground(Vector2i(2, 0)))
	await wait(0.5)
	check(not main.hands.busy() and main.walker.tile == walker, "a touch on a bench draws under it, and nobody sits down")
	check(Groundwork.what_is(sim, Vector2i(2, 0)) == "boards" and Sim.tile_of(thing("bench")) == Vector2i(2, 0), "the bench stays")
	await choose("stone")
	await tap_at(ground(Vector2i(3, 3)))
	check(Groundwork.what_is(sim, Vector2i(3, 3)) == "grass" and main.hud.toast_text() != "", "nothing is paved over a plant, and it is told: %s" % main.hud.toast_text())


func case_drawn_ground_is_not_picked_up_by_hand() -> void:
	await open_home(begun())
	await open_tray()
	await choose("moss")
	await draw([Vector2i(6, 2), Vector2i(7, 2)])
	await lift_finger(Vector2i(7, 2))
	await tap_at(main.build._done_box().get_center())
	await wait(1.0)
	touch(ground(Vector2i(7, 2)), true)
	await wait(1.0)
	check(not main.hands.busy(), "held, it stays where it is")
	touch(ground(Vector2i(7, 2)), false)
	await wait(0.3)
	await tap_at(ground(Vector2i(7, 2)))
	await until(func() -> bool: return main.walker.tile == Vector2i(7, 2), "and it can be walked on", 8.0)
	await open_tray()
	await choose(Groundwork.REMOVE)
	await draw([Vector2i(7, 2)])
	await lift_finger(Vector2i(7, 2))
	await wait(1.0)
	check(sim.terrace_of(main.walker.tile) != "", "nobody is left hanging in the air")


func chip(id: String) -> void:
	await tap_at(main.build._chip_box(main.build.choices().find(id)).get_center())


## Ground has everything that makes home larger or tidier in it, and the ones that aren't drawn with leave the brush alone.
func case_more_room_is_under_ground() -> void:
	var state := begun()
	state.places = {}
	state.home.terraces = ["terrace_1"]
	await open_home(state)
	await open_tray()
	check(main.build.choices().slice(0, 2) == ["boards", "room"] and "garden_bed" not in main.build.choices(), "more room lies beside the boards, and no bed before it is learnt")
	check(str(Land.MOST - Land.map(sim).size()) in main.hud.toast_text(), "boards say how many are left: %s" % main.hud.toast_text())
	check(main.build._price("room") == "1 new beach", "and more room says what it waits for: %s" % main.build._price("room"))
	await picture("more_room")
	await chip("room")
	check(main.build.on and main.build.what == "boards", "there is nothing to do there yet, so the tray stays, and boards are still chosen")
	check("crust" in main.hud.toast_text(), "and it is said how it comes: %s" % main.hud.toast_text())
	await wait(1.5)
	await picture("more_room_shown")
	for id: String in sim.content.places:
		sim.state.places[id] = {"refills_utc": main.clock.now(), "spots": [], "visits": 1, "picked": {}}
	check(OldCrust.is_loose(sim, "terrace_2"), "loose by now")
	await chip("room")
	check(not main.build.on, "once it can be had it is shown")
	check("terrace_2" not in sim.state.home.terraces and "push" in main.hud.toast_text(), "it isn't taken off by looking for it: %s" % main.hud.toast_text())
	OldCrust.clear(sim, "terrace_2", main.clock.now())
	OldCrust.clear(sim, "terrace_3", main.clock.now())
	sim.state.ledge.buds = true
	await wait(0.5)
	await open_tray()
	await chip("room")
	check("side" in main.hud.toast_text(), "new shell is shown on every side: %s" % main.hud.toast_text())
	Ledge.choose(sim, "terrace_4", main.clock.now() - Ledge.GROWS)
	await open_tray()
	await chip("room")
	check("New shell" in main.hud.toast_text(), "and what it takes: %s" % main.hud.toast_text())
	Patterns.learn(sim, "garden_bed", main.clock.now())
	await open_tray()
	await chip("garden_bed")
	check(not main.build.on and main.hud.cloth.open, "beds are made in the satchel")
	await wait(0.8)
	await picture("beds_from_build")
	main.hud.close()


func case_large_words_fit() -> void:
	await open_home(begun())
	var was := Paper.text
	Paper.text = Paper.SIZES[-1]
	await open_tray()
	check(main.build._remove_box().position.x > 40.0, "both buttons are on the screen")
	check(not main.build._remove_box().intersects(main.build._done_box()), "beside each other")
	await picture("large_words")
	Paper.text = was
	await tap_at(main.build._done_box().get_center())


func open_tab(i: int) -> void:
	await tap_at(main.build._tab_box(i).get_center())
	check(main.build.tab == i, "the %s tab opens" % main.build.TABS[i])


func case_a_room_is_drawn_and_walked_into() -> void:
	await open_home(begun())
	await open_tray()
	await open_tab(1)
	await choose("wall_stone")
	var room := [Vector2i(2, 3), Vector2i(3, 3), Vector2i(3, 4), Vector2i(2, 4)]
	await draw(room)
	check(main.build.stroke != null and main.build.stroke.cost() == {"driftwood": 4, "stone": 8}, "walls and a roof, not paid yet: %s" % [main.build.stroke.cost() if main.build.stroke else {}])
	await lift_finger(room[-1])
	check(House.map(sim).size() == 4 and int(sim.state.bag.materials.stone) == 32, "a room of four squares")
	check(not main.home.houses._groups.values()[0].roof.visible, "drawing walls, one looks in from above")
	await open_tab(2)
	check(main.home.houses._groups.values()[0].roof.visible, "and the roof is there to be drawn on")
	await choose("roof_turf")
	var on: Vector3 = main.home.to_global(main.home.tile_middle(room[2]) + Vector3(0, HouseView.STOREY + 0.3, 0))
	await tap_at(main.view.unproject_position(on))
	await wait(0.4)
	check(House.at(sim, room[2]).roof == "turf" and House.at(sim, room[0]).roof == "shingle", "a roof changes where it is touched")
	await tap_at(main.build._done_box().get_center())
	await wait(1.2)
	var seat: Vector2i = main.walker.tile
	check(seat not in room and main.home.houses._groups.values()[0].roof.visible, "the roof is on")
	check(sim.seen("told_rooms") and (main.words.nipper.rooms in main.nipper._small_news or main.hud.toast_text() == main.words.nipper.rooms), "Nipper has it in mind that one can go in")
	var wall: Vector3 = main.home.to_global(main.home.tile_middle(room[2]) + Vector3(0, 1.4, 0.5))
	await tap_at(main.view.unproject_position(wall))
	await until(func() -> bool: return main.walker.tile in room, "a touch on the house goes in", 10.0)
	await wait(0.3)
	check(not main.home.houses._groups.values()[0].roof.visible, "and then it is open to look into")
	await open_tray()
	await open_tab(1)
	await choose(House.REMOVE)
	await draw(room)
	await lift_finger(room[-1])
	check(House.map(sim).is_empty() and int(sim.state.bag.materials.stone) == 40 and int(sim.state.bag.materials.driftwood) == 40, "Remove hands it all back")


func case_what_is_found_elsewhere_is_named() -> void:
	await open_home(begun())
	await open_tray()
	main.build.roof = "shingle"  # Whatever was drawn before this.
	await open_tab(1)
	check(main.build._widest() > 0.0, "there are more walls than fit")
	main.build._slide = main.build._widest()
	await choose("wall_clay")
	check(main.build._purse() == ["clay", "driftwood"], "what it takes is counted at the top: %s" % [main.build._purse()])
	main.hud.hush()
	await draw([Vector2i(2, 3)])
	await lift_finger(Vector2i(2, 3))
	check(House.map(sim).is_empty() and "the Green Pool" in main.hud.toast_text(), "without clay it says where that is: %s" % main.hud.toast_text())
	sim.state.bag.materials.clay = 4
	await draw([Vector2i(2, 3), Vector2i(3, 3)])
	await lift_finger(Vector2i(3, 3))
	check(House.map(sim).size() == 2 and House.at(sim, Vector2i(2, 3)).wall == "clay" and int(sim.state.bag.materials.clay) == 0, "and with it there is a room of brick")


func case_glazed_walls_come_with_the_first_bricks() -> void:
	await open_home(begun())
	await open_tray()
	await open_tab(1)
	check(not main.build.choices().any(func(w: String) -> bool: return "glazed" in w), "no word of them before")
	await tap_at(main.build._done_box().get_center())
	sim.mark_seen("made:bricks")
	sim.state.bag.materials.bricks = 4
	await open_tray()
	await open_tab(1)
	main.build.roof = "shingle"
	main.build._slide = main.build._widest()
	await choose("wall_glazed_nagashi")
	check(main.build._purse() == ["bricks", "driftwood"], "bricks are counted at the top: %s" % [main.build._purse()])
	main.hud.hush()
	await draw([Vector2i(2, 3), Vector2i(3, 3)])
	await lift_finger(Vector2i(3, 3))
	check(House.map(sim).size() == 1 and House.at(sim, Vector2i(2, 3)).wall == "glazed_nagashi" and int(sim.state.bag.materials.bricks) == 0, "four bricks a square")
	check("Bricks" in main.hud.toast_text(), "and it says what ran out, and where more come from: %s" % main.hud.toast_text())


func case_doors_go_where_a_wall_is_touched() -> void:
	var s := begun()
	await open_home(s)
	for t: Vector2i in [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)]:
		Groundwork.change(sim, "wall_timber+tile", t, main.clock.now())
	main.home.refresh()
	var wood := int(sim.state.bag.materials.driftwood)
	await open_tray()
	await open_tab(3)
	await choose("side_open")
	var plan: Dictionary = House.plan(sim).sides
	var front: Array = plan[Rims.line(Vector2i(4, 3), 2)]
	check(front[2] in ["wall", "window"], "no opening at that end yet: %s" % [front])
	await tap_at(main.view.unproject_position(main.home.to_global(main.home.tile_middle(Vector2i(4, 3)) + Vector3(0, 1.2, 0.5))))
	check(House.plan(sim).sides[Rims.line(Vector2i(4, 3), 2)][2] == "open", "now there is")
	check(main.build.stroke == null and int(sim.state.bag.materials.driftwood) == wood, "and it costs nothing")


## A minute at home with a room in the middle of it: the player, Nipper and the small crabs all go round by the door.
func case_nobody_walks_through_a_wall() -> void:
	await open_home(begun())
	for t: Vector2i in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3)]:
		Groundwork.change(sim, "wall_reed+turf", t, main.clock.now())
	main.home.refresh()
	var was := {}
	for i in 1200:
		if i % 150 == 0:
			var goals := [Vector2i(3, 2), Vector2i(3, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(4, 3)]
			main.walker.go([goals[i / 150 % goals.size()]] as Array[Vector2i], false)
		await process_frame
		var now := {"player": main.walker.tile, "nipper": main.nipper._tile}
		for p: SmallCrabs.Pal in main.crabs.at_home.pals:
			if p.hop.is_empty() and not p.held and not p.rides:
				now["crab %d" % int(p.c.uid)] = p.tile
		for who: String in now:
			var d: Vector2i = now[who] - was.get(who, now[who])
			if d != Vector2i.ZERO and absi(d.x) <= 1 and absi(d.y) <= 1:
				check(House.can_cross(sim, was[who], d), "%s goes through a wall from %s to %s" % [who, was[who], now[who]])
		was = now


func case_somebody_comes_for_a_patch() -> void:
	await open_home(begun())
	main.light_override = "day"
	await wait(1.0)
	var row := [Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4)]
	var animals := func() -> Array: return main.wildlife.at_home.ones.filter(func(o: Critters.One) -> bool: return o.on != "" and not o.flight.get("away", false))
	for what: String in ["sand", "moss"]:
		await open_tray()
		main.build.show_tab(0)
		await choose(what)
		await draw(row)
		await lift_finger(row[-1])
		await tap_at(main.build._done_box().get_center())
		await until(func() -> bool: return animals.call().any(func(o: Critters.One) -> bool: return o.on == what), "somebody comes for the %s" % what, 8.0)
		await wait(1.0)
		for one: Critters.One in animals.call():
			check(one.on != what or one.tile in row, "%s is on the %s, not at %s" % [one.id, what, one.tile])
	await open_tray()
	await choose("water")
	var pond := [Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 2), Vector2i(3, 2)]
	await draw(pond)
	await lift_finger(pond[-1])
	await tap_at(main.build._done_box().get_center())
	await until(func() -> bool: return animals.call().any(func(o: Critters.One) -> bool: return o.on == "water"), "somebody comes for the pond", 8.0)
	check(not Groundwork.is_wet(sim, main.walker.tile) and not main.open_at_home(Vector2i(2, 3)), "and nobody stands in it")
	for i in 40:
		await wait(0.5)
		for one: Critters.One in main.wildlife.at_home.ones:
			check(one.spot in Critters.SWIMS or not Groundwork.is_wet(sim, one.tile) or one.flight.get("away", false), "%s keeps its feet dry" % one.id)
	for tile: Vector2i in [Vector2i(0, 5), Vector2i(1, 5), Vector2i(0, 4), Vector2i(2, 5), Vector2i(3, 5)]:  # Round where they are looked for from.
		Groundwork.change(sim, "soil", tile, main.clock.now())
	main.home.refresh()
	await until(func() -> bool: return animals.call().any(func(o: Critters.One) -> bool: return o.on == "soil"), "somebody comes for the soil behind the pond", 8.0)
	for tile: Vector2i in pond:
		Groundwork.change(sim, Groundwork.REMOVE, tile, main.clock.now())
	main.home.refresh()
	await wait(4.0)
	check(main.wildlife.at_home.ones.all(func(o: Critters.One) -> bool: return o.spot not in Critters.SWIMS), "whoever swam has gone with the water")


func furnished(items := []) -> void:
	await open_home(begun(items))
	for t: Vector2i in HALL:
		Groundwork.change(sim, "wall_timber+tile", t, main.clock.now())
	main.home.refresh()
	main.walker.enter(Vector2i(1, 4), main.home.tile_middle, main.open_at_home)
	await wait(1.0)


func above(tile: Vector2i, up := 0.0) -> Vector2:
	return main.view.unproject_position(main.home.to_global(main.home.tile_middle(House.up(tile)) + Vector3(0, up, 0)))


## The whole way: a floor is drawn on top of a room, walked up to, furnished, left again and taken down.
func case_a_floor_above_is_drawn_and_lived_on() -> void:
	await furnished()
	Kin.of(sim).came = true  # Or somebody small may turn up on the very spot that is walked to.
	await open_tray()
	await open_tab(1)
	check(main.build._floor_box().has_area(), "with a house there is a way upstairs")
	await tap_at(main.build._floor_box().get_center())
	check(main.build.is_high() and main.home._stakes != null, "string shows where a floor can go")
	await wait(0.8)
	await choose("wall_lime")
	var tiles := [HALL[0], HALL[1], HALL[2], HALL[3]]
	touch(above(tiles[0]), true)
	await process_frame
	for i in range(1, 4):
		for k in range(1, 5):
			slide_to(above(tiles[i - 1]).lerp(above(tiles[i]), k / 4.0), above(tiles[i - 1]).lerp(above(tiles[i]), (k - 1) / 4.0))
			await process_frame
	touch(above(tiles[3]), false)
	await wait(0.6)
	check(House.floors(sim).size() == 4, "four squares upstairs: %s" % [House.floors(sim).keys()])
	await choose(House.BALCONY)
	await tap_at(above(HALL[4]))
	await tap_at(above(HALL[5]))
	check(House.at(sim, House.up(HALL[5])).get("wall") == "", "and a balcony")
	check(House.plan(sim).stairs.size() == 2, "the stairs have come by themselves")
	await tap_at(main.build._done_box().get_center())
	await wait(1.2)
	var groups: Array = main.home.houses._groups.values()
	check(groups.size() == 2 and groups.all(func(g: Dictionary) -> bool: return g.roof.visible), "from outside the whole house shows")
	await tap_at(above(HALL[0], 1.4))
	await until(func() -> bool: return House.is_up(main.walker.tile) and not main.walker.is_walking(), "a touch on the room upstairs goes there", 14.0)
	await wait(0.4)
	check(absf(main.person.position.y - main.home.height_of("above_terrace_1")) < 0.05, "and stands on its floor: %.2f" % main.person.position.y)
	groups = main.home.houses._groups.values()
	check(groups.all(func(g: Dictionary) -> bool: return g.roof.visible != g.up), "upstairs is open, downstairs is shut")
	var spot: Vector2i = House.up([HALL[1], HALL[2], HALL[3]].filter(func(t: Vector2i) -> bool: return not House.is_stair(sim, t) and House.up(t) != main.walker.tile)[0])
	check(sim.can_place("lantern", spot, 0), "there is room for a lantern")
	var lantern := thing("lantern")
	lantern.tile = [spot.x, spot.y]
	main.home.refresh()
	await wait(0.3)
	check(main.home.things[int(lantern.uid)].visible and absf(main.home.things[int(lantern.uid)].position.y - main.home.height_of("above_terrace_1")) < 0.01, "it stands upstairs")
	var from: Vector2 = main.view.unproject_position(main.home.things[int(lantern.uid)].global_position + Vector3(0, 0.3, 0))
	touch(from, true)
	await wait(1.0)
	check(main.hands.busy() and main.hands.is_high(), "it can be picked up there")
	check(main.hands.carrying.get("fits", []).any(func(t: Vector2i) -> bool: return House.is_up(t)) and not main.hands.carrying.get("fits", []).any(func(t: Vector2i) -> bool: return not House.is_up(t) and t in HALL), "and put down on this floor or in the garden")
	touch(from, false)
	await wait(0.8)
	var stair: Vector2i = House.plan(sim).stairs.keys().filter(func(t: Vector2i) -> bool: return House.is_up(t))[0]
	await tap_at(main.view.unproject_position(main.home.to_global(main.home.tile_middle(stair))))
	await until(func() -> bool: return not House.is_up(main.walker.tile) and not main.walker.is_walking(), "a touch on the stairs goes down", 12.0)
	await wait(0.4)
	check(main.walker.tile in HALL and not main.home.things[int(lantern.uid)].visible, "and what is upstairs is out of the way")
	await tap_at(ground(Vector2i(0, 5)))
	await until(func() -> bool: return main.walker.tile == Vector2i(0, 5), "out into the garden", 12.0)
	await wait(0.3)
	check(main.home.things[int(lantern.uid)].visible, "the house is whole again")


func case_nobody_hangs_in_the_air() -> void:
	await furnished()
	for t: Vector2i in HALL:
		Groundwork.change(sim, House.BALCONY, House.up(t), main.clock.now())
	main.home.refresh()
	main.walker.enter(House.up(HALL[3]), main.home.tile_middle, main.open_at_home)
	await wait(0.4)
	await open_tray()
	await open_tab(1)
	check(main.build.is_high(), "the tray opens on the floor the player is on")
	await choose(House.REMOVE)
	for t: Vector2i in HALL:
		await tap_at(above(t))
	await wait(2.5)
	check(House.floors(sim).is_empty(), "the floor is gone: %s" % [House.floors(sim).keys()])
	check(sim.terrace_of(main.walker.tile) != "" and absf(main.person.position.y - main.home.height_of("terrace_1")) < 0.05, "and they stand on the ground: %s %.2f" % [main.walker.tile, main.person.position.y])


## A minute with somebody going up and down: everybody else stays downstairs, and nobody goes from floor to floor but by the stairs.
func case_only_the_stairs_go_up() -> void:
	await furnished()
	for t: Vector2i in HALL:
		Groundwork.change(sim, "wall_reed+shell", House.up(t), main.clock.now())
	main.home.refresh()
	var was: Vector2i = main.walker.tile
	var climbs := 0
	for i in 1500:
		if i % 250 == 0:
			main.walker.go([House.up(HALL[5]) if i % 500 == 0 else Vector2i(0, 4)] as Array[Vector2i], false)
		await process_frame
		var now: Vector2i = main.walker.tile
		if House.is_up(now) != House.is_up(was):
			climbs += 1
			check(House.other_end(sim, was) == now, "from %s to %s without stairs" % [was, now])
		was = now
		check(not House.is_up(main.nipper._tile) and main.crabs.at_home.pals.all(func(p: SmallCrabs.Pal) -> bool: return not House.is_up(p.tile)), "the crabs stay below")
	check(climbs >= 4, "up and down again: %d" % climbs)


## "That is as much garden as the shell can carry" was the end of it for somebody who wanted more. It says what can still be done.
func case_no_more_ground_says_what_else() -> void:
	var state := begun()
	state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	await open_home(state)
	var said: Dictionary = main.words.hints.ground_most
	var all: Array = Content.land_tiles("terrace_2") + Content.land_tiles("terrace_3") + Content.land_tiles("terrace_1")
	var lay := func() -> void:
		for again in 3:
			for tile: Vector2i in all:
				sim.state.bag.materials.stone = 40
				Groundwork.change(sim, "sand", tile, main.clock.now())
	sim.state.bag.materials.erase("planks")
	lay.call()
	check(Land.map(sim).size() == Land.PLAIN, "plain boards are laid as far as they go")
	main.home.refresh()
	await open_tray()
	await open_tab(0)
	await choose("sand")
	var last: Vector2i = all.filter(func(t: Vector2i) -> bool: return Land.fits(sim, Land.BOARDS, t))[-1]
	await draw([last])
	await lift_finger(last)
	check(main.hud.toast_text().begins_with(main.words.hints.ground_planks) and "storehouse" in main.hud.toast_text(), "it says that it takes planks, and where those come from: %s" % main.hud.toast_text())
	await picture("needs_planks")
	main.build.close()
	sim.state.bag.materials.planks = 80
	lay.call()
	check(Land.map(sim).size() == Land.MOST, "all the ground there can be is laid")
	main.home.refresh()
	await open_tray()
	await open_tab(0)
	await choose("sand")
	await tap_at(on_screen(main.home.to_global(main.home.tile_middle(Vector2i(8, 3)) + Vector3(0.4, 0, 0))))
	check(main.hud.toast_text() == said.room, "it says that a room can be built: %s" % main.hud.toast_text())
	await picture("no_more_ground")
	check(Groundwork.change(sim, "wall_timber+shingle", Vector2i(3, 3), main.clock.now()) == "", "a room")
	main.home.refresh()
	check(main.build.no_more_ground() == said.up, "and then that it can go up: %s" % main.build.no_more_ground())


## And what it says about pots is so.
func case_plants_grow_in_pots_upstairs() -> void:
	await furnished()
	Kin.of(sim).came = true
	for tile: Vector2i in HALL.slice(0, 4):
		check(Groundwork.change(sim, "wall_lime", House.up(tile), main.clock.now()) in ["", "same"], "a floor above %s" % tile)
	House.settle(sim)
	for tile: Vector2i in HALL.slice(4):
		Groundwork.change(sim, House.BALCONY, House.up(tile), main.clock.now())
	House.settle(sim)
	main.home.refresh()
	var inside: Vector2i = House.up(HALL.slice(0, 4).filter(func(t: Vector2i) -> bool: return not House.is_stair(sim, t))[0])
	var out: Vector2i = House.up(HALL.slice(4).filter(func(t: Vector2i) -> bool: return not House.is_stair(sim, t))[0])
	for spot: Vector2i in [inside, out]:
		check(not sim.can_plant(spot), "not in the floor at %s" % spot)
		check(sim.can_place("pot", spot, 0), "a pot can stand there")
		sim.state.home.items.append({"uid": sim._uid(), "id": "pot", "tile": [spot.x, spot.y], "turn": 0, "placed_utc": main.clock.now(), "from_place": "long_sand", "skin": null})
	main.home.refresh()
	sim.state.bag.seeds = {"taro": 2}
	main.walker.enter(House.up(HALL[0]) if House.up(HALL[0]) not in [inside, out] else House.up(HALL[1]), main.home.tile_middle, main.open_at_home)
	await wait(0.6)
	for spot: Vector2i in [inside, out]:
		check(House.is_up(main.walker.tile), "they are upstairs: %s" % main.walker.tile)
		var on_pot := func() -> Vector2: return main.view.unproject_position(main.home.to_global(main.home.tile_middle(spot) + Vector3(0, 0.85, 0))) + Vector2(0, Hands.ABOVE)
		main.hands.finger = on_pot.call()
		check(main.hands.take_out("seed", "taro"), "a seed is in the hand")
		for i in 3:  # The garden comes up a little.
			await wait(0.6)
			main.hands.finger = on_pot.call()
		check(spot in main.hands.carrying.get("fits", []), "it can go in the pot at %s: %s" % [spot, main.hands.carrying.get("fits", [])])
		main.hands.let_go()
		await until(func() -> bool: return not sim.plant_at(spot).is_empty() and not main.chores.busy(), "and it is planted", 12.0)
		await wait(0.5)
	await picture("pots_upstairs")
