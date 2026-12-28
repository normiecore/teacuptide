extends "res://tests/space_test.gd"
## Boards beside the garden, grass over them, and edging along the lines between tiles. Draws nothing. Run with:
## godot --headless --path game -s res://tests/land_test.gd


func _initialize() -> void:
	for test: String in ["boards", "grass", "lifting", "large", "moving", "edging", "every_line", "kept", "damaged", "visited", "older_home", "all_of_it"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func has_room(sim: Sim, id: String, at: Vector2i, turn := 0) -> bool:
	return sim.can_place(id, at, turn)


func test_boards() -> void:
	var sim := bare()
	check(sim.terrace_of(Vector2i(6, 2)) == "" and not has_room(sim, "bench", Vector2i(5, 2)), "past the edge there is nothing")
	check(not has_room(sim, "boards", Vector2i(7, 2)), "boards start next to the garden")
	check(not has_room(sim, "boards", Vector2i(2, 2)) and not has_room(sim, "boards", Vector2i(6, -2)), "and not on it, nor by a terrace that is closed")
	check(not put(sim, "boards", Vector2i(6, 2)).is_empty(), "one goes down")
	check(sim.terrace_of(Vector2i(6, 2)) == "terrace_1" and not has_room(sim, "boards", Vector2i(6, 2)), "and is garden now")
	check(has_room(sim, "boards", Vector2i(7, 2)), "the next can go on from it")
	check(has_room(sim, "bench", Vector2i(5, 2)), "a bench stands half on it")
	check(sim.can_plant(Vector2i(6, 2)), "a plant can grow there")
	var taro := grow(sim, "taro", Vector2i(6, 2))
	check(not taro.is_empty() and not Land.can_lift(sim, Land.at(sim, Vector2i(6, 2))), "and the board stays while it does")
	check(put(sim, "grass_seed", Vector2i(6, 2)).get("id") == "lawn" and not sim.plant_at(Vector2i(6, 2)).is_empty(), "grass goes in round it")
	MakeSpace.lift_out(sim, taro, START)
	sim.put_away(Land.at(sim, Vector2i(6, 2)))
	put(sim, "boards", Vector2i(6, 2))
	put(sim, "pot", Vector2i(6, 2))
	check(sim.can_plant(Vector2i(6, 2)), "and a pot can stand there")
	check(sim.things_placed() == 1, "ground is not counted as a thing in the garden")


func test_grass() -> void:
	var sim := bare()
	check(not has_room(sim, "grass_seed", Vector2i(2, 2)), "there is grass there already")
	put(sim, "boards", Vector2i(6, 2))
	var bench := put(sim, "bench", Vector2i(5, 2))
	check(not bench.is_empty(), "the bench is there")
	var square := put(sim, "grass_seed", Vector2i(6, 2))
	check(square.get("id") == "lawn" and sim.state.home.items.size() == 2 and sim.stored_count("grass_seed") == 0, "the grass goes in under it")
	check(not has_room(sim, "grass_seed", Vector2i(6, 2)), "once")
	sim.put_away(bench)
	check(sim.can_plant(Vector2i(6, 2)) and not grow(sim, "taro", Vector2i(6, 2)).is_empty(), "and things grow in it")


func test_lifting() -> void:
	var sim := bare()
	var near := put(sim, "boards", Vector2i(6, 2))
	var far := put(sim, "boards", Vector2i(7, 2))
	check(not Land.can_lift(sim, near) and Land.can_lift(sim, far), "the outer one comes first")
	put(sim, "boards", Vector2i(6, 3))
	put(sim, "boards", Vector2i(7, 3))
	check(Land.can_lift(sim, near), "unless there is another way round")
	put(sim, "grass_seed", Vector2i(7, 2))
	var taro := grow(sim, "taro", Vector2i(7, 2))
	check(not Land.can_lift(sim, far) and not sim.move_thing(far, Vector2i(6, 4), 0), "not while something grows there")
	MakeSpace.lift_out(sim, taro, START)
	sim.put_away(far)
	check(sim.stored_count("boards") == 1 and sim.stored_count("grass_seed") == 1 and sim.stored_count("lawn") == 0, "lawn is boards and grass again in the satchel")
	check(sim.terrace_of(Vector2i(7, 2)) == "", "and nothing is left there")


func test_large() -> void:
	var sim := bare()
	for y in 5:
		for x in 6:
			grow(sim, "taro", Vector2i(x, y))
	check(not has_room(sim, "cottage", Vector2i(3, 0)), "a full garden has no room for a cottage")
	var size := content.size_of("cottage", 0)
	var small := Vector2i.ZERO
	for turn in 2:
		size = content.size_of("cottage", turn)
		for tile in Content.land_tiles("terrace_1"):
			if Sim.tile_of({"tile": [tile.x, tile.y]}).x >= 6:
				put(sim, "boards", tile)
		for tile in sim.tiles_of("terrace_1"):
			if has_room(sim, "cottage", tile, turn):
				small = tile
	print("  a cottage takes %s" % size)
	check(sim.tiles_of("terrace_1").size() == 48, "twelve more tiles on the right")
	var hut_fits := false
	for tile in sim.tiles_of("terrace_1"):
		hut_fits = hut_fits or has_room(sim, "table", tile)
	check(hut_fits, "and things fit there")
	check(MakeSpace.would_fit(sim, "cottage", Vector2i(0, 0), 0), "the cottage can have others make way")
	var before := all_of(sim)
	MakeSpace.clear(sim, "cottage", Vector2i(0, 0), 0, START)
	sim.state.bag.stored_items.append({"id": "cottage", "from_place": "long_sand", "skin": null})
	check(not sim.place_stored("cottage", Vector2i(0, 0), 0, START).is_empty(), "and stands")
	check(all_of(sim).size() == before.size() + 1, "nothing is lost")


func test_moving() -> void:
	var sim := bare()
	var one := put(sim, "boards", Vector2i(6, 0))
	check(sim.move_thing(one, Vector2i(6, 5), 0) and sim.terrace_of(Vector2i(6, 0)) == "" and sim.terrace_of(Vector2i(6, 5)) == "terrace_1", "a square moves, and the ground with it")
	check(not sim.move_thing(one, Vector2i(7, 5), 0), "but not to where only itself would hold it")
	var lawn := put(sim, "grass_seed", Vector2i(6, 5))
	check(sim.move_thing(lawn, Vector2i(-1, 1), 0) and sim.can_plant(Vector2i(-1, 1)), "lawn moves whole")


func test_edging() -> void:
	var sim := bare()
	var one := put(sim, "log_edging", Vector2i(2, 2))
	check(not one.is_empty() and sim.can_plant(Vector2i(2, 2)) and has_room(sim, "bench", Vector2i(2, 2)), "edging takes no room")
	check(not has_room(sim, "pebble_edging", Vector2i(2, 1), 2) and has_room(sim, "pebble_edging", Vector2i(2, 2), 1), "one to a line, from either side of it")
	check(not has_room(sim, "bench", Vector2i(2, 1), 1), "nothing large stands across it")
	put(sim, "bench", Vector2i(3, 4))
	check(not has_room(sim, "log_edging", Vector2i(3, 4), 1), "and it doesn't go through anything")
	check(MakeSpace.would_fit(sim, "small_pond", Vector2i(1, 1), 0), "something large may have it lifted")
	MakeSpace.clear(sim, "small_pond", Vector2i(1, 1), 0, START)
	check(sim.stored_count("log_edging") == 1, "and then it is in the satchel")
	check(sim.things_placed() == 1, "it isn't counted")


## Somebody lifting edging asks about every line at once, with the garden gone through once. It must be told the same.
func test_every_line() -> void:
	var sim := bare()
	sim.state = SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json"))
	put(sim, "log_edging", Vector2i(2, 2))
	var known := [Rims.all(sim), sim.standing()]
	var lines := 0
	var differ := 0
	var free := 0
	for level: String in sim.state.home.terraces:
		for tile: Vector2i in sim.tiles_of(level):
			for side in 4:
				var quick := Rims.fits(sim, tile, side, -1, known)
				lines += 1
				free += int(quick)
				differ += int(quick != Rims.fits(sim, tile, side))
	check(differ == 0 and free > 0 and free < lines, "every line has the same answer both ways")


func test_kept() -> void:
	var sim := bare()
	put(sim, "boards", Vector2i(6, 0))
	put(sim, "boards", Vector2i(7, 0))
	put(sim, "grass_seed", Vector2i(7, 0))
	grow(sim, "taro", Vector2i(7, 0))
	put(sim, "pebble_edging", Vector2i(7, 0))
	var later := Sim.new(content, 3)
	later.resume(SaveFile.decode(SaveFile.encode(sim.state)), START + 2 * 86400.0)
	check(all_of(sim).all(func(id: String) -> bool: return id in all_of(later)) and later.plant_at(Vector2i(7, 0)).get("id") == "taro" and later.terrace_of(Vector2i(7, 0)) == "terrace_1", "all there two days later: %s, was %s" % [all_of(later), all_of(sim)])


func test_damaged() -> void:
	var sim := bare()
	put(sim, "boards", Vector2i(6, 0))
	put(sim, "boards", Vector2i(7, 0))
	put(sim, "grass_seed", Vector2i(7, 0))
	grow(sim, "taro", Vector2i(7, 0))
	put(sim, "lantern", Vector2i(6, 0))
	var kept := SaveFile.decode(SaveFile.encode(sim.state))
	kept.home.items.reverse()  # What stands on them comes before them.
	var later := Sim.new(content, 3)
	later.resume(kept.duplicate(true), START + 60.0)
	check(later.state.home.items.size() == 3 and later.state.home.plants.size() == 1, "in any order")
	kept.home.items = kept.home.items.filter(func(i: Dictionary) -> bool: return i.id != "boards")
	later = Sim.new(content, 3)
	Mend.home(kept, content, START + 60.0)
	later.resume(kept, START + 60.0)
	check(is_sound(later) or later.state.home.items.all(func(i: Dictionary) -> bool: return later.terrace_of(Sim.tile_of(i)) != ""), "nothing is left hanging in the air")
	check("lantern" in all_of(later) and "boards" in all_of(later) and "grass_seed" in all_of(later) and "taro" in all_of(later), "and nothing is lost: %s" % [all_of(later)])


## The copy of a garden that friends are sent has the ground in it.
func test_visited() -> void:
	var sim := bare()
	put(sim, "boards", Vector2i(-1, 1))
	put(sim, "boards", Vector2i(-2, 1))
	put(sim, "grass_seed", Vector2i(-1, 1))
	grow(sim, "taro", Vector2i(-1, 1))
	put(sim, "log_edging", Vector2i(-1, 1), )
	put(sim, "log_edging", Vector2i(2, 2))
	sim.state.home.items[-1].turn = 1
	put(sim, "log_edging", Vector2i(2, 2))
	var out := Visits._where_there_is_room(sim.state.home.items, content, sim.state.home.terraces, sim.state.home.items)
	check(out.size() == sim.state.home.items.size(), "all of it")
	var loose: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != "lawn")
	out = Visits._where_there_is_room(loose, content, sim.state.home.terraces, loose)
	check(not out.any(func(i: Dictionary) -> bool: return int(i.tile[0]) < 0), "and none that hangs in the air")


## A home from before any of this.
func test_older_home() -> void:
	var state := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	var sim := Sim.new(content, 3)
	var had: Array = state.home.items.map(func(i: Dictionary) -> String: return "%s %s" % [i.id, i.tile])
	sim.resume(state.duplicate(true), float(state.last_seen_utc) + 3600.0)
	check(sim.state.home.items.map(func(i: Dictionary) -> String: return "%s %s" % [i.id, i.tile]) == had, "everything stands where it stood")
	check(Land.map(sim).is_empty() and Land.can_grow(sim), "and there is room to add to it")


func test_all_of_it() -> void:
	var sim := bare()
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	var laid := 0
	for again in 4:
		for level: String in sim.state.home.terraces:
			for tile in Content.land_tiles(level):
				laid += int(has_room(sim, "boards", tile) and not put(sim, "boards", tile).is_empty())
	check(not Land.can_grow(sim), "all of it can be laid")
	var tiles := 0
	for level: String in sim.state.home.terraces:
		tiles += sim.tiles_of(level).size()
	print("  %d squares, %d tiles in all" % [laid, tiles])
	check(laid == Land.MOST and tiles == 100 + laid, "and all of it is garden")


func _free(sim: Sim, id: String) -> Vector2i:
	for tile in sim.tiles_of("terrace_1"):
		if sim.can_place(id, tile, 0):
			return tile
	return Vector2i(-50, -50)
