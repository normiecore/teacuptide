extends "res://tests/space_test.gd"
## What the ground is made of: drawing it, what it costs, what comes back, and what may stand and grow there. Draws nothing.


func _initialize() -> void:
	for test: String in ["past_the_edge", "on_the_lawn", "back_again", "older_boards", "turf_on_drawn", "turf_on_top", "roots", "pond", "purse", "together", "pieces", "limit", "planks", "kept", "damaged", "visited", "lose_nothing", "terraces"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func rich(wood := 20, stone := 20, grass := 20) -> Sim:
	var sim := bare()
	sim.state.bag.materials = {"driftwood": wood, "stone": stone, "fibre": grass}
	return sim


func purse(sim: Sim) -> Array:
	return ["driftwood", "stone", "fibre"].map(func(m: String) -> int: return int(sim.state.bag.materials.get(m, 0)))


func draw(sim: Sim, what: String, tiles: Array) -> Groundwork.Stroke:
	var stroke := Groundwork.Stroke.new(sim, what, START)
	for tile: Vector2i in tiles:
		stroke.add(tile)
	stroke.finish(sim, START)
	return stroke


func test_past_the_edge() -> void:
	var sim := rich()
	draw(sim, "boards", [Vector2i(6, 1)])
	check(sim.terrace_of(Vector2i(6, 1)) == "terrace_1" and purse(sim) == [19, 20, 20], "a square of boards is a wood")
	draw(sim, "grass", [Vector2i(6, 2)])
	check(Groundwork.what_is(sim, Vector2i(6, 2)) == "grass" and purse(sim) == [19, 20, 18], "grass past the edge is two grass, posts and all")
	draw(sim, "stone", [Vector2i(6, 3)])
	check(Groundwork.what_is(sim, Vector2i(6, 3)) == "stone" and purse(sim) == [19, 19, 18], "and paving a stone")
	check(sim.things_placed() == 0, "ground does not fill a garden")
	check(Groundwork.change(sim, "sand", Vector2i(7, 5), START) == "far" and Groundwork.change(sim, "sand", Vector2i(12, 5), START) == "out", "it starts at the edge")
	check(not put(sim, "bench", Vector2i(6, 2)).is_empty() or not put(sim, "lantern", Vector2i(6, 2)).is_empty(), "things stand on it")


func test_on_the_lawn() -> void:
	var sim := rich()
	check(Groundwork.what_is(sim, Vector2i(2, 2)) == "grass" and Groundwork.change(sim, "grass", Vector2i(2, 2), START) == "same", "the lawn is grass")
	draw(sim, "sand", [Vector2i(2, 2)])
	check(Groundwork.what_is(sim, Vector2i(2, 2)) == "sand" and purse(sim) == [20, 19, 20], "sand is laid on it")
	check(not put(sim, "rug", Vector2i(2, 2)).is_empty() and not put(sim, "table", Vector2i(2, 2)).is_empty(), "a rug and a table go on that")
	draw(sim, "moss", [Vector2i(2, 2)])
	check(Groundwork.what_is(sim, Vector2i(2, 2)) == "moss" and purse(sim) == [20, 20, 19], "and the ground still changes under them")
	draw(sim, "grass", [Vector2i(2, 2)])
	check(Groundwork.at(sim, Vector2i(2, 2)).is_empty() and purse(sim) == [20, 20, 20], "grass is the lawn again, and all is handed back")


func test_back_again() -> void:
	var sim := rich()
	var row := [Vector2i(6, 1), Vector2i(7, 1), Vector2i(3, 3)]
	for what: String in Groundwork.SURFACES.filter(func(s: String) -> bool: return s != "water"):  # That has a test of its own.
		draw(sim, what, row)
		check(row.all(func(t: Vector2i) -> bool: return Groundwork.what_is(sim, t) == what), "all %s" % what)
	put(sim, "lantern", Vector2i(7, 1))
	var stroke := draw(sim, Groundwork.REMOVE, row)
	check(stroke.refused.get(Vector2i(7, 1)) == "full" and stroke.refused.get(Vector2i(6, 1)) == "used", "not from under a lantern: %s" % [stroke.refused])
	sim.put_away(sim.item_at(Vector2i(7, 1)))
	draw(sim, Groundwork.REMOVE, row)
	check(purse(sim) == [20, 20, 20] and sim.state.home.items.is_empty(), "everything comes back, whichever end it is begun from: %s" % [purse(sim)])


## Boards and turf from before are what they were, whatever is drawn over them.
func test_older_boards() -> void:
	var sim := rich()
	put(sim, "boards", Vector2i(6, 1))
	put(sim, "grass_seed", Vector2i(6, 1))
	var tile := [Vector2i(6, 1)]
	draw(sim, "sand", tile)
	check(sim.stored_count("grass_seed") == 1 and sim.stored_count("boards") == 0, "the turf is rolled up")
	draw(sim, "boards", tile)
	check(purse(sim) == [20, 20, 20], "the boards under it cost nothing")
	draw(sim, "grass", tile)
	check(sim.stored_count("grass_seed") == 0 and purse(sim) == [20, 20, 20], "and turf in the satchel is used before any grass is")
	draw(sim, Groundwork.REMOVE, tile)
	check(sim.stored_count("grass_seed") == 1 and sim.stored_count("boards") == 1 and sim.stored_count("lawn") == 0, "both are in the satchel again")
	draw(sim, "boards", tile)
	check(purse(sim) == [20, 20, 20] and sim.stored_count("boards") == 0, "and go down first")
	var by_hand := rich()
	put(by_hand, "boards", Vector2i(6, 1))
	draw(by_hand, Groundwork.REMOVE, tile)
	check(by_hand.stored_count("boards") == 1, "boards that were never drawn on can be taken up too")


## Turf laid by hand on boards that were drawn.
func test_turf_on_drawn() -> void:
	var sim := rich()
	var tile := Vector2i(6, 1)
	draw(sim, "boards", [tile])
	put(sim, "grass_seed", tile)
	check(Groundwork.what_is(sim, tile) == "grass" and sim.stored_count("grass_seed") == 0, "it is lawn")
	draw(sim, Groundwork.REMOVE, [tile])
	check(sim.stored_count("grass_seed") == 1 and purse(sim) == [20, 20, 20], "the turf comes back with the wood")


## Turf went in under what is drawn on a square past the edge, where nobody could see it.
func test_turf_on_top() -> void:
	for what: String in ["sand", "water"]:
		var sim := rich()
		draw(sim, what, [Vector2i(6, 1)])
		put(sim, "grass_seed", Vector2i(6, 1))
		check(Groundwork.what_is(sim, Vector2i(6, 1)) == what and sim.stored_count("grass_seed") == 1, "turf stays in the hand over %s" % what)


func test_roots() -> void:
	var sim := rich()
	draw(sim, "soil", [Vector2i(1, 1), Vector2i(6, 1)])
	draw(sim, "stone", [Vector2i(2, 1)])
	check(sim.can_plant(Vector2i(1, 1)) and sim.can_plant(Vector2i(6, 1)) and not sim.can_plant(Vector2i(2, 1)), "plants go in soil, not in paving")
	grow(sim, "taro", Vector2i(1, 1))
	check(Groundwork.change(sim, "stone", Vector2i(1, 1), START) == "full" and Groundwork.change(sim, "moss", Vector2i(1, 1), START) == "", "and it is not paved under them")
	check(Groundwork.change(sim, Groundwork.REMOVE, Vector2i(1, 1), START) == "" and not sim.plant_at(Vector2i(1, 1)).is_empty(), "a plant stays when it is lawn again")


func test_pond() -> void:
	var sim := rich()
	put(sim, "lantern", Vector2i(3, 3))
	check(Groundwork.change(sim, "water", Vector2i(3, 3), START) == "full", "no pond under a lantern")
	draw(sim, "water", [Vector2i(4, 3), Vector2i(6, 3)])
	check(purse(sim) == [20, 16, 20] and Groundwork.is_wet(sim, Vector2i(4, 3)) and Groundwork.is_wet(sim, Vector2i(6, 3)), "two stones a square, past the edge too")
	check(put(sim, "lantern", Vector2i(4, 3)).is_empty() and put(sim, "rug", Vector2i(4, 3)).is_empty() and not sim.can_plant(Vector2i(4, 3)), "nothing stands, lies or grows in it")
	check(House.change(sim, "wall_timber+shingle", Vector2i(4, 3), START) != "", "and no room is built on it")
	check(not MakeSpace.would_fit(sim, "bench", Vector2i(3, 3), 0), "nothing makes way for a bench that would stand in it")
	var lamp := sim.item_at(Vector2i(3, 3))
	check(not Groups.fits(sim, Groups.in_the_way(sim, [lamp]), [{"thing": lamp, "tile": Vector2i(4, 3), "turn": 0}]), "and nothing is carried into it")
	draw(sim, "moss", [Vector2i(4, 3)])
	check(purse(sim) == [20, 18, 19] and Groundwork.what_is(sim, Vector2i(4, 3)) == "moss", "it is filled in with whatever is drawn over it")


func test_purse() -> void:
	var sim := rich(2, 0, 3)
	var stroke := draw(sim, "boards", [Vector2i(6, 0), Vector2i(6, 1), Vector2i(6, 2)])
	check(stroke.tiles.size() == 2 and stroke.short_of() == "driftwood" and stroke.cost() == {"driftwood": 2}, "as far as the wood goes")
	check(purse(sim) == [0, 0, 3], "and no further")
	stroke = draw(sim, "grass", [Vector2i(6, 0), Vector2i(6, 1)])
	check(stroke.tiles.size() == 1 and purse(sim) == [1, 0, 1], "what lay there pays for some: %s" % [purse(sim)])


## A stroke comes to the same as it said it would, whichever way it is drawn.
func test_together() -> void:
	var sim := rich()
	var stroke := Groundwork.Stroke.new(sim, "sand", START)
	for tile: Vector2i in [Vector2i(7, 3), Vector2i(6, 3), Vector2i(5, 3), Vector2i(4, 3)]:
		stroke.add(tile)
	check(purse(sim) == [20, 20, 20] and sim.state.home.items.is_empty(), "nothing is paid while the finger is down")
	check(stroke.tiles.size() == 4 and stroke.cost() == {"stone": 4}, "from the outside in as well: %s %s" % [stroke.tiles, stroke.refused])
	check(stroke.finish(sim, START).size() == 4 and purse(sim) == [20, 16, 20], "then it is")


func test_pieces() -> void:
	var sim := rich()
	check("path" in Groundwork.choices(sim) and "mosaic" not in Groundwork.choices(sim), "what has been learnt is offered")
	draw(sim, "path", [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)])
	check(sim.item_at(Vector2i(4, 1), true).get("id") == "path" and purse(sim)[1] == 18 and sim.stored_count("path") == 2, "three to a stone")
	draw(sim, "sand", [Vector2i(1, 1)])
	check(sim.stored_count("path") == 3 and Groundwork.what_is(sim, Vector2i(1, 1)) == "sand", "ground takes its place")
	draw(sim, Groundwork.REMOVE, [Vector2i(2, 1)])
	check(sim.stored_count("path") == 4, "and it can be taken up")


func test_limit() -> void:
	var sim := rich(200, 200, 200)
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	var tiles := []
	for level: String in sim.state.home.terraces:
		tiles.append_array(Content.land_tiles(level))
	var stroke := draw(sim, "moss", tiles)
	check(Land.map(sim).size() == Land.PLAIN and stroke.short_of() == "planks", "plain boards go as far as they did before, and then it takes planks")
	sim.state.bag.materials.planks = 100
	draw(sim, "moss", tiles)
	check(Land.map(sim).size() == Land.MOST and tiles.size() == Land.MOST and not Land.can_grow(sim), "with those all of it is garden")
	check(int(sim.state.bag.materials.planks) == 100 - 2 * (Land.MOST - Land.PLAIN), "two for each square: %d left" % sim.state.bag.materials.planks)


func test_planks() -> void:
	var sim := rich(200, 200, 200)
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	check(SaveFile.version_of(sim.state) == 1, "any build can read a small garden")
	var tiles := Content.land_tiles("terrace_1") + Content.land_tiles("terrace_2")
	draw(sim, "boards", tiles)
	check(SaveFile.version_of(sim.state) == 1, "or one on plain boards")
	var had := purse(sim)
	var next: Vector2i = tiles.filter(func(t: Vector2i) -> bool: return Land.fits(sim, Land.BOARDS, t))[0]
	sim.state.bag.materials.planks = 1
	check(Groundwork.change(sim, "boards", next, START) == "short" and int(sim.state.bag.materials.planks) == 1, "one plank is too few")
	sim.state.bag.materials.planks = 5
	draw(sim, "boards", [next])
	check(int(sim.state.bag.materials.planks) == 3 and purse(sim) == had, "boards there are the planks themselves")
	check(SaveFile.version_of(sim.state) == 4, "older builds leave this home alone")
	draw(sim, "sand", [next])
	check(int(sim.state.bag.materials.planks) == 3 and purse(sim)[1] == had[1] - 1, "sand goes on top of them")
	draw(sim, "grass", [next])
	check(int(sim.state.bag.materials.planks) == 3 and purse(sim) == [had[0], had[1], had[2] - 2], "and so does lawn")
	draw(sim, "boards", [next])
	check(int(sim.state.bag.materials.planks) == 3 and purse(sim) == had, "bare again, for nothing")
	var again := Sim.new(sim.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), START + 10.0)
	check(Land.map(again).size() == Land.PLAIN + 1, "it is all there after a save")
	Land.forget()
	draw(sim, "sand", [next])
	draw(sim, Groundwork.REMOVE, [next])
	check(int(sim.state.bag.materials.planks) == 5 and purse(sim) == had and Land.map(sim).size() == Land.PLAIN, "and everything comes back")


func test_kept() -> void:
	var sim := rich()
	draw(sim, "sand", [Vector2i(6, 1), Vector2i(7, 1), Vector2i(1, 1)])
	draw(sim, "grass", [Vector2i(6, 2)])
	draw(sim, "soil", [Vector2i(2, 1)])
	grow(sim, "taro", Vector2i(2, 1))
	grow(sim, "taro", Vector2i(7, 1))
	var saved := SaveFile.decode(SaveFile.encode(sim.state))
	var said: PackedStringArray = Mend.home(saved, content, START)
	check(said.is_empty(), "nothing in it needs mending: %s" % [said])
	var later := Sim.new(content, 3)
	later.resume(saved, START + 60.0)
	check(Groundwork.what_is(later, Vector2i(7, 1)) == "sand" and Groundwork.what_is(later, Vector2i(6, 2)) == "grass" and later.state.home.plants.size() == 2, "it is all there")
	later.put_away(later.item_at(Vector2i(9, 9)) if false else Groundwork.at(later, Vector2i(1, 1)))
	check(purse(later)[1] == purse(sim)[1] + 1 and later.stored_count("ground_sand") == 0, "a surface is never a thing in the satchel")


func test_damaged() -> void:
	var sim := rich()
	draw(sim, "sand", [Vector2i(6, 1), Vector2i(7, 1)])
	var saved: Dictionary = SaveFile.decode(SaveFile.encode(sim.state))
	saved.home.items = saved.home.items.filter(func(i: Dictionary) -> bool: return not (i.id == "boards" and int(i.tile[0]) == 6))
	saved.home.items[-1].back = "nothing"
	Mend.home(saved, content, START)
	check(saved.home.items.is_empty() and saved.bag.stored_items.is_empty(), "nothing hangs in the air, or lies in the satchel that never was a thing")
	check(int(saved.bag.materials.stone) in [19, 20], "and what is known to have been paid comes back: %s" % [saved.bag.materials])


func test_visited() -> void:
	var sim := rich()
	draw(sim, "sand", [Vector2i(6, 1), Vector2i(1, 1)])
	put(sim, "rug", Vector2i(1, 1))
	put(sim, "lantern", Vector2i(1, 1))
	var out := Visits._where_there_is_room(sim.state.home.items, content, sim.state.home.terraces, sim.state.home.items)
	check(out.size() == 5, "a friend sees all of it")


## Whatever is drawn over whatever, in any order, everything comes back in the end.
func test_lose_nothing() -> void:
	var sim := rich(15, 15, 15)
	for i in 4:
		sim.state.bag.stored_items.append({"id": ["boards", "grass_seed"][i % 2], "from_place": "long_sand", "skin": null})
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var tiles := Content.land_tiles("terrace_1") + sim.tiles_of("terrace_1")
	for i in 400:
		var from: Vector2i = tiles[rng.randi() % tiles.size()]
		var row := range(rng.randi_range(1, 5)).map(func(j: int) -> Vector2i: return from + Vector2i(j, 0))
		var what: String = (Groundwork.SURFACES + [Groundwork.REMOVE])[rng.randi() % 8]
		var stroke := Groundwork.Stroke.new(sim, what, START)
		for tile: Vector2i in row:
			stroke.add(tile)
		var was := purse(sim)
		var cost := stroke.cost()
		var changed := stroke.finish(sim, START)
		check(changed.size() == stroke.tiles.size(), "it does what it said")
		check(purse(sim) == [was[0] - int(cost.get("driftwood", 0)), was[1] - int(cost.get("stone", 0)), was[2] - int(cost.get("fibre", 0))], "for what it said")
		check(purse(sim).min() >= 0, "and never on credit")
	for again in 3:
		draw(sim, Groundwork.REMOVE, tiles)
	check(sim.state.home.items.is_empty() and purse(sim) == [15, 15, 15], "every wood, stone and grass: %s, %d left" % [purse(sim), sim.state.home.items.size()])
	check(sim.stored_count("boards") == 2 and sim.stored_count("grass_seed") == 2, "and every board and roll of turf")


## However full the garden is, more of it opens by going to beaches (core/old_crust.gd).
func test_terraces() -> void:
	var sim := bare()
	for tile in sim.tiles_of("terrace_1").slice(0, 20):
		put(sim, "lantern", tile)
	sim.tick(START + 1.0)
	check(sim.state.home.terraces == ["terrace_1"], "twenty things open nothing")
