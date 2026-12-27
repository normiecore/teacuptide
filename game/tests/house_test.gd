extends "res://tests/groundwork_test.gd"
## Rooms: what drawing them costs and hands back, where their doors go, who can walk through, and that no save is hurt. Draws nothing.

const ROOM := [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2)]
const TIMBER := "wall_timber+shingle"


func _initialize() -> void:
	for test: String in ["cost", "swapped", "found", "glazed", "way_in", "walls_stop", "chosen_sides", "half_out", "porch", "refused", "land_under", "kept_house", "damaged_house", "seen_by_a_friend", "at_random"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func kind(sim: Sim, tile: Vector2i, side: int) -> String:
	return House.plan(sim).sides.get(Rims.line(tile, side), [0, 0, ""])[2]


func test_cost() -> void:
	var sim := rich()
	var stroke := Groundwork.Stroke.new(sim, TIMBER, START)
	for t: Vector2i in ROOM:
		stroke.add(t)
	check(stroke.cost() == {"driftwood": 12} and purse(sim) == [20, 20, 20] and House.map(sim).is_empty(), "it is known before it is paid: %s" % [stroke.cost()])
	stroke.finish(sim, START)
	check(purse(sim) == [8, 20, 20] and House.map(sim).size() == 4 and House.plan(sim).rooms.size() == 1, "one room, twelve wood")
	check(sim.things_placed() == 0, "a room does not fill a garden")
	stroke = draw(rich(4, 0, 0), TIMBER, ROOM)
	check(stroke.tiles.size() == 1 and stroke.short_of() == "driftwood", "as far as the wood goes")
	draw(sim, House.REMOVE, ROOM)
	check(purse(sim) == [20, 20, 20] and sim.state.home.items.is_empty(), "and all of it comes back")


func test_swapped() -> void:
	var sim := rich()
	put(sim, "lantern", ROOM[0])
	draw(sim, TIMBER, ROOM)
	draw(sim, "wall_stone+thatch", ROOM)
	check(purse(sim) == [16, 12, 20] and House.at(sim, ROOM[0]).roof == "shingle", "other walls, the same roof, and the wood is back: %s" % [purse(sim)])
	draw(sim, "roof_thatch", ROOM)
	check(purse(sim) == [20, 12, 12] and House.at(sim, ROOM[0]).wall == "stone", "another roof over the same walls")
	check(sim.item_at(ROOM[0]).id == "lantern" and House.map(sim).size() == 4, "what stands inside stays")
	draw(sim, TIMBER, [Vector2i(3, 1)])
	check(House.at(sim, Vector2i(3, 1)).roof == "thatch" and House.plan(sim).rooms.size() == 1, "a room that grows keeps its roof")


## Walls and roofs of what is found at one place only go on like any other, and an old satchel that never held any is no trouble.
func test_found() -> void:
	var sim := rich()
	draw(sim, TIMBER, ROOM)
	var stroke := draw(sim, "wall_clay+copper", ROOM)
	check(stroke.tiles.is_empty() and stroke.short_of() == "clay" and House.at(sim, ROOM[0]).wall == "timber", "without any clay nothing changes")
	sim.state.bag.materials.merge({"clay": 5, "copper": 9}, true)
	stroke = draw(sim, "wall_clay+copper", ROOM)
	check(stroke.tiles.size() == 2 and int(sim.state.bag.materials.clay) == 1 and purse(sim)[0] == 12, "two squares of brick, and their wood is back: %s" % [sim.state.bag.materials])
	draw(sim, "roof_copper", ROOM)
	check(House.at(sim, ROOM[3]).roof == "copper" and int(sim.state.bag.materials.copper) == 5, "a copper roof over both")
	draw(sim, House.REMOVE, ROOM)
	check(purse(sim) == [20, 20, 20] and int(sim.state.bag.materials.clay) == 5 and int(sim.state.bag.materials.copper) == 9, "and all of it comes back")
	for made: String in ["wall_shells+glass", "wall_glass+copper"]:
		sim.state.bag.materials.merge({"shells": 8, "glass": 12, "copper": 4}, true)
		check(draw(sim, made, ROOM).tiles.size() == 4, "%s can be drawn" % made)


## Glazed walls are paid for in bricks. They wait for the first of those, and each for its glaze to be known at the wheel.
func test_glazed() -> void:
	var sim := rich()
	check(not House.walls(sim).any(House.is_glazed) and House.walls(sim).size() == House.WALLS.filter(func(w: String) -> bool: return not House.is_glazed(w)).size(), "without a kiln there are the walls there always were")
	Tides.of(sim).seen_utc["piece_persia"] = START
	check(not House.walls(sim).any(House.is_glazed), "a glaze alone is no brick")
	sim.mark_seen("made:bricks")
	check(House.walls(sim).filter(House.is_glazed) == ["glazed_nagashi", "glazed_kashan"], "the first bricks bring the cream one and what has been found: %s" % [House.walls(sim)])
	Tides.of(sim).seen_utc["piece_china"] = START
	check(House.walls(sim) == House.WALLS, "and China brings the rest")
	for wall: String in House.WALLS.filter(House.is_glazed):
		check(Wares.is_one(wall.trim_prefix(House.GLAZED)) and HouseView.WALL.has(wall) and HouseView.FRIEZE.has(wall) and BuildTray.NAMES.has("wall_" + wall), "%s is a ware, and has a look and a name" % wall)
	sim.state.bag.materials.bricks = 11
	var stroke := draw(sim, "wall_glazed_jun+tile", ROOM)
	check(stroke.tiles.size() == 2 and stroke.short_of() == "bricks" and int(sim.state.bag.materials.bricks) == 3, "two squares, and then the bricks are gone")
	check(SaveFile.version_of(sim.state) == 6, "older builds would put another wall in its place, so they leave this home alone")
	var large: Dictionary = sim.state.duplicate(true)
	for i in Land.PLAIN + 1:
		large.home.items.append({"id": Land.BOARDS, "tile": [i, 20], "turn": 0, "uid": 9000 + i})
	check(SaveFile.version_of(large) == 6, "and a large garden beside it doesn't make it older")
	var wet: Dictionary = sim.state.duplicate(true)
	wet.home.plants.append({"id": Cuttings.IN_WATER[0], "tile": [2, 20]})
	check(SaveFile.version_of(wet) == 6, "nor does a mangrove")
	var again: Dictionary = JSON.parse_string(JSON.stringify(House.at(sim, ROOM[0])))
	check(House.mend(again) and again.wall == "glazed_jun", "it is saved as it is")
	check(Friends.tidy_thing(again, sim.content).get("wall") == "glazed_jun", "and friends see it")
	draw(sim, "wall_timber", ROOM)
	check(int(sim.state.bag.materials.bricks) == 11 and SaveFile.version_of(sim.state) == 1, "drawn over, the bricks are back")


func test_way_in() -> void:
	var sim := rich(90)
	draw(sim, TIMBER, ROOM)
	var ways: Array = House.plan(sim).sides.values().filter(func(l: Array) -> bool: return l[2] == "door")
	check(ways.size() == 1 and ways[0][1] == 2, "one door, at the front: %s" % [ways])
	put(sim, "path", Vector2i(3, 1))
	check(kind(sim, Vector2i(2, 1), 1) == "door", "or where a path comes to it")
	for t: Vector2i in ROOM:
		for side in 4:
			House.set_side(sim, t, side, "window")
	check(House.plan(sim).sides.values().any(func(l: Array) -> bool: return l[2] == "door"), "nobody is walled in")


func test_walls_stop() -> void:
	var sim := rich(90)
	check(House.can_cross(sim, Vector2i(0, 1), Vector2i(1, 0)), "nothing stops anybody on the lawn")
	draw(sim, TIMBER, ROOM)
	var door: Array = House.plan(sim).sides.values().filter(func(l: Array) -> bool: return l[2] == "door")[0]
	check(House.can_cross(sim, door[0], Vector2i(0, 1)) and House.can_cross(sim, door[0] + Vector2i(0, 1), Vector2i(0, -1)), "in and out at the door")
	check(not House.can_cross(sim, Vector2i(0, 1), Vector2i(1, 0)) and not House.can_cross(sim, Vector2i(1, 1), Vector2i(-1, 0)), "and through no wall")
	check(House.can_cross(sim, Vector2i(1, 1), Vector2i(1, 1)) and not House.can_cross(sim, Vector2i(0, 0), Vector2i(1, 1)), "nor round its corner")


func test_chosen_sides() -> void:
	var sim := rich(90)
	draw(sim, TIMBER, ROOM)
	check(House.set_side(sim, Vector2i(0, 1), 1, "door") and kind(sim, Vector2i(1, 1), 3) == "door", "a line is the same from both sides")
	check(House.plan(sim).sides.values().filter(func(l: Array) -> bool: return l[2] == "door").size() == 1, "and the door that was there by itself goes")
	check(not House.set_side(sim, Vector2i(1, 1), 1, "door"), "there is no wall inside a room")
	draw(sim, TIMBER, [Vector2i(0, 1)])
	check(kind(sim, Vector2i(1, 1), 3) == "", "a room can grow past a door")


func test_half_out() -> void:
	var sim := rich(90)
	put(sim, "bench", Vector2i(2, 1))
	sim.state.bag.stored_items.append({"id": "log_edging", "from_place": "long_sand", "skin": null})
	sim.place_stored("log_edging", Vector2i(1, 2), 2, START)
	draw(sim, TIMBER, ROOM)
	check(House.map(sim).size() == 4 and kind(sim, Vector2i(2, 1), 1) == "open", "a bench half outside leaves that side open")
	check(kind(sim, Vector2i(1, 2), 2) == "open", "and so does edging that was there")


func test_porch() -> void:
	var sim := rich(90)
	draw(sim, "roof_tile", ROOM)
	check(House.map(sim).size() == 4 and House.plan(sim).sides.is_empty() and purse(sim) == [90, 16, 20], "a roof by itself is a porch")
	draw(sim, "wall_reed+tile", [ROOM[0], ROOM[1]])
	check(House.plan(sim).rooms[0].size() == 2 and House.plan(sim).roofs.size() == 1 and kind(sim, ROOM[0], 2) != "", "with a room behind it")


func test_refused() -> void:
	var sim := rich(90, 90, 90)
	check(Groundwork.change(sim, TIMBER, Vector2i(6, 1), START) == "bare" and Groundwork.change(sim, TIMBER, Vector2i(15, 1), START) == "out", "not in the air")
	put(sim, "hut", Vector2i(3, 3))
	check(Groundwork.change(sim, TIMBER, Vector2i(3, 3), START) == "tall", "no house over a house")
	draw(sim, TIMBER, ROOM)
	check(not sim.can_place("hut", Vector2i(1, 1), 0) and sim.can_place("table", Vector2i(1, 1), 0), "nor in one")
	check(Groundwork.change(sim, TIMBER, ROOM[0], START) == "same", "twice is once")
	var full := rich(990, 990, 990)
	full.state.home.terraces.append("terrace_2")
	var all := []
	for t in full.tiles_of("terrace_1"):
		all.append(t)
	check(draw(full, TIMBER, all).tiles.size() == House.MOST and House.map(full).size() == House.MOST, "there is an end to it")


func test_land_under() -> void:
	var sim := rich(90)
	draw(sim, "boards", [Vector2i(6, 1)])
	draw(sim, TIMBER, [Vector2i(5, 1), Vector2i(6, 1)])
	check(Groundwork.change(sim, Groundwork.REMOVE, Vector2i(6, 1), START) == "full", "the ground stays under a room")
	draw(sim, "moss", [Vector2i(6, 1), Vector2i(5, 1)])
	check(Groundwork.what_is(sim, Vector2i(5, 1)) == "moss" and House.map(sim).size() == 2, "but it can be changed")


func test_kept_house() -> void:
	var sim := rich(90)
	draw(sim, "wall_lime+tile", ROOM)
	House.set_side(sim, ROOM[0], 0, "door")
	var again := Sim.new(sim.content, 1)
	again.state = JSON.parse_string(JSON.stringify(sim.state))
	Mend.home(again.state, sim.content, START)
	check(House.map(again).size() == 4 and kind(again, ROOM[0], 0) == "door" and House.at(again, ROOM[0]).wall == "lime", "a home that is opened again has its room")
	draw(again, House.REMOVE, ROOM)
	check(purse(again) == [90, 20, 20], "and hands back the same: %s" % [purse(again)])


func test_damaged_house() -> void:
	for bad: Dictionary in [{"wall": 3}, {"wall": "gold"}, {"roof": null}, {"sides": []}, {"sides": {"9": "door", "1": 4}}, {"back": "x"}, {"roof_back": [1]}, {"tile": [99, 1]}, {"back": {"stone": -4}}]:
		var sim := rich(90)
		draw(sim, TIMBER, ROOM)
		House.at(sim, ROOM[1]).merge(bad, true)
		Mend.home(sim.state, sim.content, START)
		House.forget()
		check(House.map(sim).size() == (3 if bad.has("tile") else 4) and House.plan(sim).rooms.size() == 1, "%s is mended" % [bad])
		draw(sim, House.REMOVE, ROOM)


func test_seen_by_a_friend() -> void:
	var sim := rich(90)
	draw(sim, TIMBER, [ROOM[0]])
	var seen := Friends.tidy_thing(JSON.parse_string(JSON.stringify(House.at(sim, ROOM[0]))), sim.content)
	check(seen.get("wall") == "timber" and seen.get("roof") == "shingle" and seen.get("sides") is Dictionary, "a visitor sees the room")
	check(Friends.tidy_thing({"id": "house", "uid": 3, "tile": [1, 1], "wall": {}, "roof": 7}, sim.content).get("wall") in House.WALLS, "whatever is sent")


func test_at_random() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var sim := rich(60, 60, 60)
	sim.state.home.terraces.append("terrace_2")
	put(sim, "bench", Vector2i(3, 3))
	var brushes := [House.REMOVE, Groundwork.REMOVE, "boards", "moss", "sand"]
	for w: String in House.WALLS:
		brushes.append("wall_%s+%s" % [w, House.ROOFS[rng.randi() % 4]])
	for r: String in House.ROOFS:
		brushes.append("roof_" + r)
	for i in 300:
		var from := Vector2i(rng.randi_range(-2, 8), rng.randi_range(-4, 5))
		var tiles := []
		for k in rng.randi_range(1, 6):
			tiles.append(from)
			from += Rims.SIDES[rng.randi() % 4]
		draw(sim, brushes[rng.randi() % brushes.size()], tiles)
		for line: Array in House.plan(sim).sides.values():
			if rng.randf() < 0.05:
				House.set_side(sim, line[0], line[1], House.SIDES[rng.randi() % 4])
				break
		for room: Array in House.plan(sim).rooms:
			var out: Array = House.plan(sim).sides.values().filter(func(l: Array) -> bool: return l[0] in room)
			check(out.any(func(l: Array) -> bool: return l[2] in ["door", "open"]) or not out.any(func(l: Array) -> bool: return House.is_way_out(sim, l[0], l[1])), "stroke %d: a room without a way in" % i)
		check(purse(sim).min() >= 0, "never less than nothing")
	var every := []
	for level: String in sim.state.home.terraces:
		every.append_array(sim.tiles_of(level))
	draw(sim, House.REMOVE, every)
	for i in 3:
		draw(sim, Groundwork.REMOVE, every)
	check(purse(sim) == [60, 60, 60] and sim.state.home.items.size() == 1, "after 300 strokes everything comes back: %s" % [purse(sim)])
