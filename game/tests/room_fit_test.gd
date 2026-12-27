extends "res://tests/build_play_test.gd"
## A room drawn round what grows, and against a cottage, by touch: the plants make way and come back with Undo, the floor
## is whole, and a door leads from one house into the other and back.


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1:  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["plants_make_way", "what_was_meant_stays", "nowhere_to_go", "a_door_joins_them", "the_door_can_be_moved", "its_own_front_door", "nothing_free_by_the_wall", "beside_the_stairs", "every_side"]))


func _cottage(tile := Vector2i(0, -4), turn := 0) -> Dictionary:
	sim.state.bag.stored_items.append({"id": "cottage", "from_place": "long_sand", "skin": null})
	var out := sim.place_stored("cottage", tile, turn, main.clock.now())
	check(not out.is_empty(), "there is room for the cottage")
	main.home.refresh()
	return out


func _plant(id: String, tile: Vector2i) -> Dictionary:
	sim.state.bag.seeds[id] = 1
	var out := sim.plant_seed(id, tile, main.clock.now() - 400000.0)
	check(not out.is_empty(), "%s grows at %s" % [id, tile])
	main.home.refresh()
	return out


## As a finger draws it, but for the finger.
func _draw_room(r: Rect2i, of := "wall_timber") -> void:
	main.build.open()
	main.build.show_tab(1)
	main.build.what = of
	main.build.stroke = Groundwork.Stroke.new(sim, main.build._brush(), main.clock.now())
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			main.build.stroke.add(Vector2i(x, y))
	main.build._finish()


func _begin() -> void:
	await open_home(begun())
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	sim.state.bag.materials = {"driftwood": 200, "stone": 200, "fibre": 200, "glass": 90}
	Land.forget()
	House.forget()
	main.home.refresh()


func _as_text() -> String:
	return JSON.stringify([sim.state.home.items, sim.state.home.plants, sim.state.bag.materials, sim.state.bag.potted, sim.state.bag.stored_items, sim.state.bag.seeds])


func case_plants_make_way() -> void:
	await _begin()
	_plant("taro", Vector2i(2, 1))
	_plant("pigface", Vector2i(3, 2))
	sim.state.bag.stored_items.append({"id": "pot", "from_place": "long_sand", "skin": null})
	sim.place_stored("pot", Vector2i(2, 2), 0, main.clock.now())
	_plant("sea_spinach", Vector2i(2, 2))
	var before := _as_text()
	_draw_room(Rect2i(2, 1, 3, 2))
	check(House.map(sim).size() == 6, "the room stands")
	check(sim.state.home.plants.size() == 3 and sim.state.bag.potted.is_empty(), "no plant is lost")
	check(sim.state.home.plants.all(func(p: Dictionary) -> bool: return House.map(sim).has(Sim.tile_of(p)) == (p.id == "sea_spinach")), "both in the ground are outside, the one in a pot is in")
	check(House.map(sim).keys().all(func(t: Vector2i) -> bool: return House.is_bare(sim, t)), "the floor is whole")
	check(sim.state.home.plants.all(func(p: Dictionary) -> bool: return main.home.things.has(int(p.uid))), "all are seen")
	await tap_at(main.build._undo_box().get_center())
	await wait(0.3)
	check(_as_text() == before, "one Undo puts back all of it, just as it was")
	main.build.close()


func case_what_was_meant_stays() -> void:
	await _begin()
	_plant("taro", Vector2i(2, 1))
	_draw_room(Rect2i(2, 1, 2, 2), "wall_glass")
	check(House.is_bed(sim, Vector2i(2, 1)), "under glass it stays, in a bed")
	Groundwork.change(sim, "soil", Vector2i(5, 1), main.clock.now())
	_plant("pigface", Vector2i(5, 1))
	_draw_room(Rect2i(5, 1, 1, 2))
	check(not sim.plant_at(Vector2i(5, 1)).is_empty(), "on soil that was drawn, too")
	_draw_room(Rect2i(2, 1, 2, 2), "wall_stone")
	check(not sim.plant_at(Vector2i(2, 1)).is_empty(), "and new walls for an old room move nothing")
	main.build.close()


func case_nowhere_to_go() -> void:
	await _begin()
	for t: Vector2i in sim.tiles_of("terrace_1"):
		_plant("taro", t)
	var n: int = sim.state.home.plants.size()
	var before := _as_text()
	_draw_room(Rect2i(2, 1, 2, 2))
	check(sim.state.bag.potted.size() == 4 and sim.state.home.plants.size() == n - 4, "with no lawn free they wait in the satchel")
	main.build.go_back()
	check(sim.state.home.plants.size() == n and sim.state.bag.potted.is_empty() and House.map(sim).is_empty(), "and come back")
	check(JSON.parse_string(before)[2] == JSON.parse_string(JSON.stringify(sim.state.bag.materials)), "with everything it was made of")
	main.build.close()


func case_a_door_joins_them() -> void:
	await _begin()
	var cottage := _cottage()
	Rooms.number_of(sim, cottage)
	_draw_room(Rect2i(4, -4, 3, 3))
	var line: Array = House.plan(sim).joins.get(int(cottage.uid), [])
	check(not line.is_empty() and line[2] == "house" and line[1] == 3, "a door leads into the cottage: %s" % [line])
	check(House.ways_in(sim).size() == 1, "and the room has its own way out")
	main.build.close()
	main.walker.enter(Vector2i(6, -2), main.home.tile_middle, main.open_at_home)
	main.stories.go_in(cottage)
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "they go in", 30.0)
	check(main.rooms.room.side_tile() != null and (main.walker.tile - main.rooms.room.side_tile()).length_squared() <= 2, "and come in by the second door")
	check(Hanging.wall_at(sim, main.rooms.room.side_tile(), 3) == "door", "nothing is hung over that")
	await main.rooms.leave(true)
	check(not main.rooms.on() and main.walker.tile in House.plan(sim).rooms[0], "back through it they are in the room again")
	check(sim.side_door.is_empty(), "and it is forgotten")
	main.stories.go_in(cottage)
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "in again", 30.0)
	await main.rooms.leave()
	check(main.walker.tile not in House.plan(sim).rooms[0], "the front door still leads out")


func case_the_door_can_be_moved() -> void:
	await _begin()
	var uid := int(_cottage().uid)
	_draw_room(Rect2i(4, -4, 2, 3))
	main.build.close()
	var line: Array = House.plan(sim).joins[uid].duplicate()
	var other: Vector2i = House.plan(sim).rooms[0].filter(func(t: Vector2i) -> bool: return t.x == 4 and t != line[0])[0]
	check(House.set_side(sim, other, 3, "door") and House.plan(sim).joins[uid][0] == other, "a door drawn on the shared wall is the one")
	check(House.set_side(sim, other, 3, "wall") and House.plan(sim).joins.get(uid, line)[0] == line[0], "a wall there, and it is where it was")
	check(House.set_side(sim, line[0], 3, "wall") and not House.plan(sim).joins.has(uid), "a wall there too, and there is none")
	check(House.set_side(sim, line[0], 3, "door") and House.plan(sim).joins.has(uid), "and it can come back")


func case_its_own_front_door() -> void:
	await _begin()
	var cottage := _cottage(Vector2i(1, 0))
	_draw_room(Rect2i(1, 3, 4, 2))
	check(House.plan(sim).joins[int(cottage.uid)][2] == "front" and House.plan(sim).joins[int(cottage.uid)][0] == main.stories.doorstep(cottage), "a room round the doorstep has the front door in it")
	main.build.close()
	main.walker.enter(Vector2i(4, 4), main.home.tile_middle, main.open_at_home)
	main.stories.go_in(cottage)
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "they go in", 30.0)
	check(main.rooms.room.side_tile() == null, "which needs no second one")
	await main.rooms.leave()
	check(main.walker.tile in House.plan(sim).rooms[0], "and out is into the room")


func case_nothing_free_by_the_wall() -> void:
	await _begin()
	var cottage := _cottage()
	var room: Dictionary = Rooms.all(sim)[str(Rooms.number_of(sim, cottage))]
	var r := Content.rect_of("room_cottage")
	_draw_room(Rect2i(4, -4, 2, 3))
	main.build.close()
	check(House.side_door(sim, cottage) == Vector2i(r.position.x, r.end.y - 1), "it is at the front end of the wall")
	room.items = [{"id": "stool", "uid": 9001, "tile": [r.position.x, r.end.y - 1], "turn": 0}]
	check(House.side_door(sim, cottage) == r.position, "or at the back, if something stands there")
	room.items.append({"id": "stool", "uid": 9002, "tile": [r.position.x, r.position.y], "turn": 0})
	check(House.side_door(sim, cottage) == null, "or nowhere")
	main.walker.enter(Vector2i(5, -3), main.home.tile_middle, main.open_at_home)
	main.stories.go_in(cottage)
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "and they can go in all the same", 30.0)
	await main.rooms.leave()
	check(not main.rooms.on(), "and out")


func case_beside_the_stairs() -> void:
	await _begin()
	var cottage := _cottage()
	var n := Rooms.number_of(sim, cottage)
	var room: Dictionary = Rooms.all(sim)[str(n)]
	room.items = []
	var r := Content.rect_of("room_cottage")
	cottage.built = Loft.ROOF
	Loft.raise(sim, cottage)
	var other := Vector2i(r.position.x + 2, r.position.y)
	var front := Vector2i(r.position.x, r.end.y - 1)
	check(Loft.move(sim, n, front), "the stairs stand at the front end of the wall")
	_draw_room(Rect2i(4, -4, 3, 3))
	main.build.close()
	check(House.side_door(sim, cottage) == r.position, "so the door is at the back")
	main.walker.enter(Vector2i(6, -2), main.home.tile_middle, main.open_at_home)
	main.stories.go_in(cottage)
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "they go in", 30.0)
	check(main.rooms.room.side_tile() == r.position and (main.walker.tile - r.position).length_squared() <= 2, "by that one")
	check(not Loft.can_stand(sim, room, r.position), "the stairs can't be put in front of it")
	check(Loft.can_stand(sim, room, other), "but elsewhere they can")
	await main.rooms.climb()
	check(main.rooms.is_upstairs() and main.rooms.room.side_tile() == null, "upstairs there is no such door")
	check(not Loft.move(sim, n, Loft.other_floor(room, r.position)), "nor can they be put there from above")
	await main.rooms.climb()
	check(not main.rooms.is_upstairs() and main.rooms.room.side_tile() == r.position, "down again it is where it was")
	check((main.walker.tile - front).length_squared() <= 2, "and they stand by the stairs")
	await main.rooms.leave(true)
	check(main.walker.tile in House.plan(sim).rooms[0], "and it leads back into the room")


func case_every_side() -> void:
	for id: String in Rooms.TOO_BIG:
		for turn in 4:
			await _begin()
			sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
			var house := sim.place_stored(id, Vector2i(1, 1), turn, main.clock.now())
			main.home.refresh()
			check(House.front_of(sim, house) == main.stories.doorstep(house), "%s turned %d: the front door is where it is drawn" % [id, turn])
			var size := sim.content.size_of(id, turn)
			for r: Rect2i in [Rect2i(0, 1, 1, size.y), Rect2i(1 + size.x, 1, 1, size.y), Rect2i(1, 0, size.x, 1), Rect2i(1, 1 + size.y, size.x, 1)]:
				if not Rect2i(0, 0, 6, 6).encloses(r):
					continue
				_draw_room(r)
				check(House.plan(sim).joins.size() == 1, "%s turned %d, a room at %s: they are joined" % [id, turn, r])
				main.build.go_back()
			main.build.close()
