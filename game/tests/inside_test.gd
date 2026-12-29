extends "res://tests/home_base.gd"
## Lives in a hut, a cottage and a drawn house as play/inside_view.gd shows them: the view comes round behind them and never
## in a hurry, what is overhead is what was built, what is in the way goes and comes back, the whole room is there while
## something is moved or when they pinch out, and stairs, doors and the button lead where they say.
## Godot --headless --path game --fixed-fps 160 -s res://tests/inside_test.gd

var view: View
var fastest := 0.0  ## Radians a second that the view was ever turned by itself.


func play() -> void:
	InsideView.off = false
	view = main.view
	await hut()
	await cottage()
	await drawn()
	still()


func into(id: String) -> void:
	main.uses.touch(thing(id), Vector2(195, 400))
	await until(func() -> bool: return main.rooms.on() and here(), "through the door of the %s" % id, 40.0)
	await wait(0.3)


func here() -> bool:
	return main.mode == main.Mode.HOME and main._page <= 0.05 and not view.is_leaving() and view.held <= 0.0


## How far the eye is from straight behind their back.
func off_behind() -> float:
	var way: Vector3 = view.global_position - main.person.global_position
	return absf(wrapf(atan2(way.x, way.z) - main.person.global_rotation.y - PI, -PI, PI))


func overhead() -> Array:
	return (main.rooms.room._cover if main.rooms.on() else main.home.houses._groups.values().filter(func(g: Dictionary) -> bool: return main.walker.tile in g.tiles)[0].cover).filter(func(p: Dictionary) -> bool: return p.node.visible)


## Walks there and watches the view meanwhile.
func walk(tile: Vector2i) -> void:
	main.walker.go([tile] as Array[Vector2i], false)
	var was := view.global_rotation.y
	for i in 1200:
		await process_frame
		var now := view.global_rotation.y
		fastest = maxf(fastest, absf(wrapf(now - was, -PI, PI)) / maxf(main.get_process_delta_time(), 0.001))
		was = now
		if not main.walker.is_walking():
			break
	check(main.walker.tile == tile, "they walk to %s and are at %s" % [tile, main.walker.tile])


## What a picture taken here is drawn again from.
func redrawn() -> Dictionary:
	return DrawnAgain.read(DrawnAgain.line(main, main.postcards.lens_of(Rect2(20, 150, 350, 460))))


func hut() -> void:
	put("hut", Vector2i(1, 1))
	await into("hut")
	check(view.shot == "in_high", "inside, the view is the closer one: " + view.shot)
	check(off_behind() < InsideView.ASIDE + 0.1, "from behind them: %.2f" % off_behind())
	check(main.rooms.room.roofed_with() == "hut" and overhead().size() > 0, "with the hut's own roof over them")
	check(main.hud.way_home.says == "Go outside", "and a way out in the corner")
	var line := redrawn()
	check(line.get("over", []).size() == 1, "a picture drawn again has the roof over it: %s" % [line.get("over")])
	await picture("hut")
	var corner := Content.rect_of("room_hut").position
	for tile: Vector2i in [corner + Vector2i(1, 2), corner + Vector2i(1, 0), corner + Vector2i(3, 1)]:
		if main.open_at_home(tile):
			await walk(tile)
	check(fastest < 1.3, "it never turns fast: %.2f radians a second" % fastest)
	# Arranging shows all of it.
	var stool := put("log_stool", corner + Vector2i(2, 1))
	await wait(1.0)
	var at := on_screen(main.home.things[int(stool.uid)].global_position + Vector3(0, 0.25, 0))
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "holding it lifts it")
	await wait(1.6)
	check(main.hands.busy() and view.shot == "room_hut" and overhead().is_empty(), "with something in the hand all of the room is seen, without the roof: " + view.shot)
	await picture("hut_arranging")
	touch(at, false)
	main.hands.cancel()
	await until(func() -> bool: return view.shot == "in_high" and here(), "and the closer view comes back once it is put down")
	# Pinching out, in and out.
	pinch_out()
	await wait(1.6)
	check(view.shot == "room_hut" and main.rooms.on(), "pinching out sees all of the room")
	main._stepped = false
	for i in 30:
		main._zoom(0.9)
	await wait(1.6)
	check(view.shot == "in_high", "and pinching in comes back")
	pinch_out()
	await wait(1.6)
	pinch_out()
	await until(func() -> bool: return not main.rooms.on() and here(), "pinching out twice leaves")
	check(view.shot == "home" and view.turn == 0.0 and view.rests == 0.0, "and the garden is as ever: %s %.2f" % [view.shot, view.turn])
	check(main.hud.way_home.says == "", "with nothing in the corner")
	# Out by the button.
	await into("hut")
	main._tap(main.hud.way_home.position + Vector2(20, 20))
	await until(func() -> bool: return not main.rooms.on() and here(), "the button leads out")
	sim.put_away(thing("hut"))
	main.home.refresh()


func pinch_out() -> void:
	main._stepped = false
	for i in 60:
		if not main._stepped:
			main._zoom(1.08)


func cottage() -> void:
	var house := put("cottage", Vector2i(1, 1))
	var roofs := {0: ["tile", "in_high", ""], 2: ["tile", "in_high", ""], 3: ["floor", "in_low", ""], 4: ["floor", "in_low", "canvas"], 5: ["floor", "in_low", "tile"]}
	for built: int in roofs:
		if built > 0:
			house = thing("cottage")
			house.built = built
			Rooms.number_of(sim, house)
			Loft.raise(sim, house)
			main.home.refresh()
		await into("cottage")
		check(main.rooms.room.roofed_with() == roofs[built][0] and view.shot == roofs[built][1], "%d stages up it is %s overhead, seen %s" % [built, main.rooms.room.roofed_with(), view.shot])
		await picture("cottage%d" % built)
		if built >= 3:
			check(view.global_position.y < main.rooms.room.global_position.y + main.rooms.room.middle.y + 2.3, "the eye is under the ceiling")
			if built == 3:
				await names_of_ways()
			main.rooms.climb()
			await until(func() -> bool: return main.rooms.is_upstairs() and here(), "up the stairs")
			check(main.rooms.room.roofed_with() == roofs[built][2] and view.shot == ("in_open" if built == 3 else "in_high"), "and up there it is \"%s\"" % main.rooms.room.roofed_with())
			check(overhead().is_empty() == (built == 3) and main.look._sky.visible == (built == 3), "only the deck is open to the sky")
			await picture("loft%d" % built)
		main.rooms.leave()
		await until(func() -> bool: return not main.rooms.on() and here(), "and out")
		check(main.look._sky.visible or main.look._outside, "the sky is back")
	sim.put_away(thing("cottage"))
	main.home.refresh()


func names_of_ways() -> void:
	for key: String in ["told:stairs", "told:way_out"]:
		sim.state.steps_seen.erase(key)
	var stair: Vector2i = Loft.stair(sim.state.home)
	var beside: Vector2i = main.rooms.beside_stairs(stair, sim)
	main.walker.enter(main.free_tile_near(beside + (beside - stair) * 2), main.home.tile_middle, main.open_at_home)
	main.person.rotation.y = atan2(stair.x - main.walker.tile.x, stair.y - main.walker.tile.y)
	main.inside.begin()
	view.cut()
	await wait(0.5)
	check("Stairs" in main.inside._ways(), "the stairs have a name on them the first time")
	await picture("stairs")
	var points: Array = main.home.stair_points()
	var at := on_screen(main.home.to_global(points[2]))
	check(in_view(at), "and are in the picture: %s" % at)
	main._tap(at)
	await until(func() -> bool: return main.rooms.is_upstairs() and here(), "a touch on them goes up")
	main.rooms.climb()
	await until(func() -> bool: return not main.rooms.is_upstairs() and here(), "and down")
	await wait(0.3)
	check("Stairs" not in main.inside._ways(), "after that they need no name")


func drawn() -> void:
	sim.state.bag.materials = {"driftwood": 300, "stone": 300, "fibre": 300, "glass": 90}
	var room := Rect2i(1, 0, 4, 3)
	for roof: String in ["glass", "thatch"]:
		for x in range(room.position.x, room.end.x):
			for y in range(room.position.y, room.end.y):
				Groundwork.change(sim, "wall_timber+" + roof if roof == "glass" else "roof_" + roof, Vector2i(x, y), main.clock.now())
		main.home.refresh()
		main.walker.enter(Vector2i(5, 5), main.home.tile_middle, main.open_at_home)
		main.person.rotation.y = PI
		view.recentre()
		view.turn = 0.4
		await wait(1.5)
		check(view.shot == "home" and not main.inside.is_on(), "outside it is the garden's own view")
		await walk(Vector2i(2, 1))
		await until(func() -> bool: return view.shot == "in_high" and here(), "in the room it is the closer one")
		check(overhead().size() > 0, "under its %s" % roof)
		var line := redrawn()
		check(line.get("on", []).size() == 2 and line.things.filter(func(t: Array) -> bool: return t[0] == House.ID).size() == room.get_area(), "a picture drawn again has all of the house: %s" % [line.get("on")])
		await picture("drawn_" + roof)
		check(main.hands.thing_at(Vector2(195, 300)).is_empty() or main.inside.reaches(Sim.tile_of(main.hands.thing_at(Vector2(195, 300)))), "nothing behind a wall is touched")
		for x in range(20, 390, 30):
			for y in range(60, 800, 40):
				var bare: Variant = main.holding.bare_at(Vector2(x, y))
				check(bare == null or main.inside.reaches(bare), "no garden is held through a wall: %s at %s" % [bare, Vector2(x, y)])
		main._tap(main.hud.way_home.position + Vector2(20, 20))
		await until(func() -> bool: return not main.inside.is_on() and here() and not main.walker.is_walking(), "the button walks them out by the door")
		check(absf(view.turn - 0.4) < 0.01, "and the view is as they had left it: %.2f" % view.turn)
	# Whatever stands between goes, and comes back.
	put("bookcase", Vector2i(2, 2))
	main.walker.enter(Vector2i(2, 1), main.home.tile_middle, main.open_at_home)
	main.person.rotation.y = PI
	await until(func() -> bool: return view.shot == "in_high" and here(), "inside again")
	await wait(1.0)
	var uid := int(thing("bookcase").uid)
	check(not main.home.things[uid].visible and main.inside._gone.has(uid), "a bookcase between the eye and them melts away")
	view.turn += PI
	await wait(2.0)
	check(main.home.things[uid].visible and Melt.going == 0, "and is there again from the other side")
	view.recentre()
	await wait(1.5)
	main.build.open()
	await wait(1.5)
	check(view.shot == "home" and main.home.things[uid].visible, "building sees all of it")
	main.build.close()
	await wait(2.0)
	await until(func() -> bool: return view.shot == "in_high" and here(), "and then it is close again")
	check(main.inside._cuts != [InsideView.NO_CUT, InsideView.NO_CUT], "what stands outside behind the eye is left out")
	# A thing under a finger that is still stays where it stood, though the whole room comes into view.
	put("log_stool", Vector2i(3, 0))
	main.home.refresh()
	await wait(0.5)
	var stool := thing("log_stool")
	var stood := Vector2i(int(stool.tile[0]), int(stool.tile[1]))
	var at := view.unproject_position(main.home.things[int(stool.uid)].global_position + Vector3(0, 0.25, 0))
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "held, it is in the hand")
	await until(func() -> bool: return view.shot == "home" and here(), "and all of the room is there")
	await wait(1.0)
	touch(at, false)
	await wait(1.0)
	stool = thing("log_stool")
	check(Vector2i(int(stool.tile[0]), int(stool.tile[1])) == stood, "let go, it stands where it stood: %s and not %s" % [stood, stool.tile])
	await tap_at(view.unproject_position(main.home.to_global(main.home.tile_middle(Vector2i(2, 1)))))  # Its buttons stay until something else is touched.
	await until(func() -> bool: return view.shot == "in_high" and here(), "and then it is close once more")
	# With something before every way out the button leads out all the same.
	main.inside._put_out()  # A door that is built up comes out on another side, so this is hard to bring about.
	await until(func() -> bool: return not main.inside.is_on() and here() and not House.is_room(sim, main.walker.tile), "and still they are outside")
	check(main.inside._cuts == [InsideView.NO_CUT, InsideView.NO_CUT], "where nothing is left out")
	main.walker.enter(main.free_tile_near(room.position + Vector2i(1, 1)), main.home.tile_middle, main.open_at_home)
	await until(func() -> bool: return view.shot == "in_high" and here(), "back inside")
	# A floor above.
	for x in range(room.position.x, room.end.x):
		for y in range(room.position.y, room.end.y):
			Groundwork.change(sim, "wall_timber+tile", House.up(Vector2i(x, y)), main.clock.now())
	main.home.refresh()
	await until(func() -> bool: return view.shot == "in_low" and here(), "with a floor above they are under its boards")
	await picture("drawn_below")
	var stairs: Array = House.plan(sim).stairs.keys().filter(House.is_up)
	check(stairs.size() == 1, "which has stairs")
	main._climb(House.down(stairs[0]))
	await until(func() -> bool: return House.is_up(main.walker.tile) and not main.walker.is_walking(), "up them")
	await until(func() -> bool: return view.shot == "in_high" and here(), "and up there under the roof")
	await wait(0.5)
	await picture("drawn_above")
	main._tap(main.hud.way_home.position + Vector2(20, 20))
	await until(func() -> bool: return not main.inside.is_on() and here() and not House.is_up(main.walker.tile), "and out from there", 30.0)


## With less movement the view is never turned by itself.
func still() -> void:
	view.still = true
	main.walker.enter(Vector2i(2, 1), main.home.tile_middle, main.open_at_home)
	await wait(2.5)
	var was := view.turn
	main.walker.go([Vector2i(4, 1)] as Array[Vector2i], false)
	await wait(2.0)
	check(view.turn == was or view.held > 0.0 or absf(wrapf(view.turn - view.rests, -PI, PI)) < 0.01, "with less movement it doesn't turn")
