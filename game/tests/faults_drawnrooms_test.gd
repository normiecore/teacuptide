extends "res://tests/build_play_test.gd"
## Faults once found where rooms, ponds, stairs and ground are drawn, and in how people get about between them.

const ROOM := "wall_timber+shingle"


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["a_pond_drawn_where_somebody_is_going", "a_pond_that_undo_brings_back", "a_wall_drawn_across_the_way", "stairs_put_where_somebody_stands",
			"undo_leaves_no_floor_without_stairs", "the_tray_closed_at_once", "a_bench_that_faces_a_wall", "a_mirror_a_basket_and_a_loom_beside_a_wall", "a_floor_nobody_can_get_to", "a_touch_on_the_way_down_the_stairs",
			"ground_between_two_terraces_stays"]))


func square(from: Vector2i, w: int, h: int) -> Array:
	var out := []
	for x in w:
		for y in h:
			out.append(from + Vector2i(x, y))
	return out


func build(tiles: Array, what := ROOM) -> void:
	for t: Vector2i in tiles:
		var said := Groundwork.change(sim, what, t, main.clock.now())
		check(said == "", "%s is drawn at %s %s" % [what, t, said])
	House.settle(sim)
	main.home.refresh()


## A quiet garden with enough to build with, some of it `turned`.
func plot(items := [], turned := {}) -> void:
	await quiet_home(items)
	sim.state.bag.materials = {"driftwood": 300, "stone": 300, "fibre": 300}
	for id: String in turned:
		thing(id).turn = turned[id]
	main.home.refresh()


func stand(t: Vector2i) -> void:
	main.walker.enter(t, main.home.tile_middle, main.open_at_home)


func walk(to: Vector2i) -> void:
	main.walker.go([to] as Array[Vector2i], false)


## Until they stand still. Nobody goes through a wall, over water, or from floor to floor but by the stairs.
func watch(what: String) -> void:
	var was: Vector2i = main.walker.tile
	for i in 2400:
		if not main.walker.is_walking() and main.walker._hop.is_empty() and i > 5:
			break
		await process_frame
		var now: Vector2i = main.walker.tile
		if now != was:
			if House.is_up(now) != House.is_up(was):
				check(House.other_end(sim, was) == now, "%s: from %s to %s without stairs" % [what, was, now])
			else:
				check(House.can_cross(sim, was, now - was), "%s: through a wall from %s to %s" % [what, was, now])
			check(not Groundwork.is_wet(sim, now), "%s: over water at %s" % [what, now])
		was = now
	check(main.open_at_home(main.walker.tile), "%s: they stand somewhere, at %s" % [what, main.walker.tile])


# --- Cases ------------------------------------------------------------------------------------------------------------


## Somebody on their way walked over a pond that was drawn meanwhile, or stopped in the middle of it.
func case_a_pond_drawn_where_somebody_is_going() -> void:
	await open_home(begun())
	stand(Vector2i(0, 5))
	await open_tray()
	await choose("water")
	walk(Vector2i(5, 2))
	await draw([Vector2i(4, 2), Vector2i(5, 2)])
	check(main.walker.is_walking() and main.walker.tile.x < 4, "they are on their way")
	touch(ground(Vector2i(5, 2)), false)
	await process_frame
	check(Groundwork.is_wet(sim, Vector2i(5, 2)), "there is a pond")
	await watch("a new pond")


func case_a_pond_that_undo_brings_back() -> void:
	await open_home(begun())
	stand(Vector2i(0, 5))
	await open_tray()
	await choose("water")
	await draw([Vector2i(4, 2), Vector2i(5, 2)])
	await lift_finger(Vector2i(5, 2))
	await choose(Groundwork.REMOVE)
	await draw([Vector2i(4, 2), Vector2i(5, 2)])
	await lift_finger(Vector2i(5, 2))
	check(not Groundwork.is_wet(sim, Vector2i(5, 2)), "the pond is gone")
	walk(Vector2i(5, 2))
	await wait(0.4)
	main.build.go_back()
	check(Groundwork.is_wet(sim, Vector2i(5, 2)) and main.walker.is_walking(), "and there again while they walk")
	await watch("a pond that is back")


## The same with the wall of a room.
func case_a_wall_drawn_across_the_way() -> void:
	await plot([["lantern", 0, 0]])
	stand(Vector2i(0, 2))
	await wait(0.5)
	main.build.open()
	await wait(1.0)
	await open_tab(1)
	await choose("wall_timber")
	walk(Vector2i(5, 2))
	await draw([Vector2i(3, 1), Vector2i(3, 2), Vector2i(4, 2), Vector2i(4, 1)])
	check(main.walker.is_walking() and main.walker.tile.x < 3, "they are on their way: %s" % main.walker.tile)
	touch(ground(Vector2i(4, 1)), false)
	await process_frame
	check(not House.can_cross(sim, Vector2i(2, 2), Vector2i(1, 0)), "there is a wall across it")
	await watch("a new wall")


## Stairs that were moved to where the player stood came up through them.
func case_stairs_put_where_somebody_stands() -> void:
	await plot()
	build(square(Vector2i(1, 1), 3, 2))
	build(square(Vector2i(1, 1), 3, 2).map(House.up))
	var to := Vector2i(2, 2)
	check(not House.is_stair(sim, to), "the stairs are somewhere else")
	stand(to)
	await wait(0.5)
	main.build.open()
	await wait(1.0)
	await open_tab(3)
	await choose("stairs")
	await tap_at(ground(to))
	check(House.is_stair(sim, to), "now they are here")
	await watch("new stairs")


## Undo took the only square away that had room for the stairs, and the next start put lanterns in the satchel.
func case_undo_leaves_no_floor_without_stairs() -> void:
	for low: bool in [false, true]:
		await plot()
		var undo := BuildUndo.new()
		var row := [Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)]
		build(row)
		build([House.up(row[0]), House.up(row[1])])
		var before := BuildUndo.look(sim)
		build([House.up(row[2])])
		undo.keep(sim, before)
		before = BuildUndo.look(sim)
		check(House.set_stair(sim, House.up(row[2])), "the stairs come up on the third")
		undo.keep(sim, before)
		for t: Vector2i in row.slice(0, 2):
			sim.state.bag.stored_items.append({"id": "lantern", "from_place": "long_sand", "skin": null})
			check(not sim.place_stored("lantern", t if low else House.up(t), 0, main.clock.now()).is_empty(), "a lantern stands at %s" % t)
		for i in 2:
			undo.back(sim)
			check(not House.plan(sim).stairs.is_empty(), "there are stairs after Undo number %d" % (i + 1))
		main.home.refresh()
		await close_and_open()
		check(sim.stored_count("lantern") == 0, "both lanterns stand where they were put: %d in the satchel" % sim.stored_count("lantern"))


## Closed before the view had come close, the tray left it halfway there for good.
func case_the_tray_closed_at_once() -> void:
	await open_home(begun())
	await until(func() -> bool: return main.build.is_shown() and main.build._here > 0.9, "the button is there", 6.0)
	var was: float = main.view.zoom
	check(was > main.build.CLOSER, "the view is farther off than it will be: %.2f" % was)
	main.build.open()
	await wait(0.2)
	main.build.close()
	await wait(1.5)
	check(absf(main.view.zoom - was) < 0.01, "closed at once, the view goes back: %.2f" % main.view.zoom)
	main.build.open()
	await wait(1.0)
	main.build.close()
	await wait(0.2)
	main.build.open()
	await wait(1.0)
	check(absf(main.view.zoom - main.build.CLOSER) < 0.01, "opened again at once, it is close: %.2f" % main.view.zoom)
	main.build.close()
	await wait(1.5)
	check(absf(main.view.zoom - was) < 0.01, "and goes all the way back: %.2f" % main.view.zoom)


## To sit on a bench that faced the wall, the player went out of the door, round the house, and through the wall onto it.
func case_a_bench_that_faces_a_wall() -> void:
	await plot([["bench", 1, 3]])
	build(square(Vector2i(1, 1), 4, 3))
	stand(Vector2i(2, 2))
	await wait(0.5)
	main._touch_thing(thing("bench"))
	await until(func() -> bool: return main.walker.is_seated(), "they sit down", 15.0)
	await wait(0.6)
	check(main.walker.tile in square(Vector2i(1, 1), 4, 3), "from inside, and not from %s" % main.walker.tile)
	check(main.home.houses.shut_round(Vector2i(1, 3)).is_empty(), "and the house is open round them")


func case_a_mirror_a_basket_and_a_loom_beside_a_wall() -> void:
	for id: String in ["mirror", "knitting_basket", "loom"]:
		await plot([[id, 2, {"mirror": 3, "knitting_basket": 1, "loom": 2}[id]]])
		var room := square(Vector2i(1, 1), 3, 3)
		if id == "loom":  # Its two ends are outside, and its long sides are not.
			var own: Array = sim.own_cells("loom", Vector2i(2, 2), 0)
			room = square(own[0] - Vector2i(0, 1), 2, 3) if own[1].y == own[0].y else square(own[0] - Vector2i(1, 0), 3, 2)
		build(room)
		var inside: Vector2i = room.filter(main.open_at_home)[-1]
		stand(inside)
		await wait(0.5)
		main._touch_thing(thing(id))
		await watch("to the " + id)
		await wait(1.0)
		check(main.walker.tile in room, "the %s is used from inside, and not from %s" % [id, main.walker.tile])
		main.hud.close()
		main.walker.stop()


## A floor of one square has no stairs. A touch on it lifted the player straight up into it.
func case_a_floor_nobody_can_get_to() -> void:
	for what: String in [ROOM, House.BALCONY]:
		await plot()
		build(square(Vector2i(1, 1), 3, 2))
		build([House.up(Vector2i(2, 2))], what)
		stand(Vector2i(2, 5))
		await wait(1.5)
		await tap_at(above(Vector2i(2, 2), 1.0 if what == ROOM else 0.0))
		check(main.walker.is_walking(), "a touch on it is answered")
		await watch("a floor of one square")
		check(main.walker.tile in square(Vector2i(1, 1), 3, 2), "they go into the room below it: %s" % main.walker.tile)
		walk(House.up(Vector2i(2, 2)))
		await watch("sent there")
	# A seat up there is not sat on from below, either.
	sim.state.bag.stored_items.append({"id": "armchair", "from_place": "long_sand", "skin": null})
	check(not sim.place_stored("armchair", House.up(Vector2i(2, 2)), 0, main.clock.now()).is_empty(), "a chair stands on the balcony")
	main.home.refresh()
	main._touch_thing(thing("armchair"))
	await watch("a chair on a balcony")
	await wait(0.6)
	check(not main.walker.is_seated() and main.person.position.y < main.home.height_of("above_terrace_1") - 1.0, "nobody flies up to it")
	# Whoever was left on a floor that lost its stairs can still get down.
	stand(Vector2i(2, 5))
	sim.put_away(thing("armchair"))
	main.home.refresh()
	stand(House.up(Vector2i(2, 2)))
	walk(Vector2i(2, 5))
	await until(func() -> bool: return main.walker.tile == Vector2i(2, 5), "down again", 8.0)


## Each touch on the garden on the way down the stairs began the way from the top again.
func case_a_touch_on_the_way_down_the_stairs() -> void:
	await plot()
	build(square(Vector2i(1, 1), 3, 2))
	build(square(Vector2i(1, 1), 3, 2).map(House.up))
	var top: Vector2i = House.plan(sim).stairs.keys().filter(House.is_up)[0]
	for down_first: bool in [true, false]:
		stand(House.up(Vector2i(2, 2)) if down_first else Vector2i(2, 2))
		await wait(0.5)
		var goal := Vector2i(2, 5) if down_first else House.up(Vector2i(2, 2))
		walk(goal)
		await until(func() -> bool: return main.walker.tile == (top if down_first else House.down(top)) and main.walker._t > 0.6, "halfway on the stairs", 10.0)
		var last: float = main.person.position.y
		walk(goal)
		var worst := 0.0
		while main.walker.is_walking():
			await process_frame
			worst = maxf(worst, (main.person.position.y - last) * (1.0 if down_first else -1.0))
			last = main.person.position.y
		check(worst < 0.1, "they go on from where they are, and not %.2f back" % worst)
		check(main.walker.tile == goal, "and arrive")
	# And somebody who thinks better of it goes back up them.
	walk(Vector2i(2, 5))
	await until(func() -> bool: return main.walker.tile == top and main.walker._t > 0.4, "halfway down again", 10.0)
	var jump := 0.0
	var before: Vector3 = main.person.position
	walk(House.up(Vector2i(2, 2)))
	while main.walker.is_walking():
		await process_frame
		jump = maxf(jump, main.person.position.distance_to(before))
		before = main.person.position
	check(jump < 0.15 and main.walker.tile == House.up(Vector2i(2, 2)), "back up without a jump: %.2f, to %s" % [jump, main.walker.tile])


## Squares between two terraces were put back before those they hang on, and came off with what stood on them.
func case_ground_between_two_terraces_stays() -> void:
	await plot()
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	build([Vector2i(7, -1), Vector2i(6, 1), Vector2i(7, 1), Vector2i(7, 0)], "boards")
	sim.state.bag.seeds.taro = 1
	check(not sim.plant_seed("taro", Vector2i(7, 0), main.clock.now()).is_empty(), "a taro is planted on the last")
	main.home.refresh()
	var wood := int(sim.state.bag.materials.driftwood)
	var again := SaveFile.decode(SaveFile.encode(sim.state))
	var said := Mend.home(again, sim.content, main.clock.now())
	check(said.is_empty() and int(again.bag.materials.driftwood) == wood, "nothing is moved when the home opens: %s" % [said])
	check(Sim.tile_of(again.home.plants[-1]) == Vector2i(7, 0), "the taro is where it was: %s" % [again.home.plants[-1].tile])
