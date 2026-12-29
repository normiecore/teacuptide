extends "res://tests/undo_test.gd"
## Moving several things at once and going back to a kept layout: nothing is made or lost, everything stands where it may,
## and Undo puts it all back. Draws nothing.

const Homes := preload("res://tests/homes.gd")
const FULL := 6  ## Full gardens tried at random.


func _initialize() -> void:
	for test: String in ["a_group_moves", "edging_and_plants_go_along", "a_group_turns", "a_group_at_random", "there_and_back", "what_came_since", "what_is_gone", "the_ground_has_changed",
			"a_pot_takes_its_plant", "contents_come_back", "edging_beside_what_was_away", "somebodys_own_stays", "undo_refuses", "undo_after_undo", "undo_goes_on_past_a_layout", "a_room_of_its_own", "a_damaged_layout", "full_gardens", "it_stays_small"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func plant(sim: Sim, id: String, tile: Vector2i, stage := 1) -> Dictionary:
	var out := sim._add_plant(id, tile, "long_sand", sim.state.last_seen_utc)
	out.stage = stage
	return out


## Everything the player owns, wherever it is, without where that is.
func owned(sim: Sim) -> Dictionary:
	var out := {}
	var add := func(what: String, n := 1) -> void: out[what] = int(out.get(what, 0)) + n
	for thing: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:
		add.call(thing.id + ":" + str(thing.get("skin")))
		for id: String in Shelf.shows(thing):
			add.call("keepsake " + id)
		if thing.get("holds") != null:
			add.call("%s %s" % [thing.holds.kind, thing.holds.id])
		for each: Variant in Holds.on(thing):
			if each != null:
				add.call("%s %s" % [each.kind, each.id])
	for p: Dictionary in Rooms.plants(sim) + sim.state.bag.potted:
		add.call("plant %s %d" % [p.id, int(p.stage)])
	for id: String in sim.state.bag.keepsakes:
		add.call("keepsake " + id)
	for id: String in sim.state.bag.gifts:
		if int(sim.state.bag.gifts[id]) > 0:
			add.call("gift " + id, int(sim.state.bag.gifts[id]))
	for id: String in sim.state.kitchen.dishes:
		if int(sim.state.kitchen.dishes[id]) > 0:
			add.call("dish " + id, int(sim.state.kitchen.dishes[id]))
	for id: String in sim.state.bag.seeds:
		add.call("seed " + id, int(sim.state.bag.seeds[id]))
	for id: String in sim.state.bag.materials:
		add.call(id, int(sim.state.bag.materials[id]))
	return out


## Read as it would be when the game opens: a sound home has nothing to mend.
func stands(sim: Sim, what: String) -> void:
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Rooms.whole(sim)))
	var said := Mend.home(copy, sim.content, sim.state.last_seen_utc)
	check(said.is_empty(), "%s: nothing to mend, not %s" % [what, said])
	Layouts._forget()


func where(sim: Sim) -> String:
	var out := Layouts.movable(sim).map(func(t: Dictionary) -> String: return "%s,%d,%d,%d,%d" % [t.id, t.uid, t.tile[0], t.tile[1], int(t.get("turn", 0))])
	out.sort()
	return ";".join(out)


func move(sim: Sim, things: Array, tile: Vector2i, turn := -1) -> bool:
	var moves := things.map(func(t: Dictionary) -> Dictionary: return Groups.along(sim, things[0], t, tile, int(things[0].get("turn", 0)) if turn < 0 else turn))
	if not Groups.fits(sim, Groups.in_the_way(sim, things), moves):
		return false
	Groups.move(sim, moves)
	return true


func test_a_group_moves() -> void:
	var sim := rich()
	var a := put(sim, "bench", Vector2i(0, 0))
	var b := put(sim, "lantern", Vector2i(3, 0))
	put(sim, "lantern", Vector2i(3, 3))
	check(move(sim, [a, b], Vector2i(0, 2)) and Sim.tile_of(a) == Vector2i(0, 2) and Sim.tile_of(b) == Vector2i(3, 2), "both go down two")
	check(not move(sim, [a, b], Vector2i(0, 3)) and Sim.tile_of(a) == Vector2i(0, 2), "not onto something else, and then neither goes")
	check(move(sim, [a, b], Vector2i(1, 2)), "over where one of them stood")
	stands(sim, "a group")


func test_edging_and_plants_go_along() -> void:
	var sim := rich()
	var rim: String = sim.content.objects.keys().filter(func(id: String) -> bool: return sim.content.layer_of(id) == Content.RIM)[0]
	var bed := [plant(sim, "taro", Vector2i(1, 1)), plant(sim, "pigface", Vector2i(2, 1)), put(sim, rim, Vector2i(1, 1)), put(sim, rim, Vector2i(2, 1))]
	bed[3].turn = 1
	check(move(sim, bed, Vector2i(1, 3)), "a bed with its edging")
	check(Sim.tile_of(bed[1]) == Vector2i(2, 3) and Sim.tile_of(bed[3]) == Vector2i(2, 3) and int(bed[3].turn) == 1, "goes as it is")
	put(sim, "bench", Vector2i(1, 0))
	check(not move(sim, [bed[2]], Vector2i(2, 0), 3), "no edging through the middle of a bench")
	check(not move(sim, [bed[0], bed[1]], Vector2i(0, 0)), "and no plant under it")
	stands(sim, "a bed")


func test_a_group_turns() -> void:
	var sim := rich()
	var group := [put(sim, "bench", Vector2i(1, 1)), put(sim, "lantern", Vector2i(3, 1)), plant(sim, "taro", Vector2i(1, 2))]
	for i in 4:
		var moves := Groups.turned(sim, group)
		check(moves.size() == 3, "there is room to turn")
		Groups.move(sim, moves)
		stands(sim, "turned %d" % i)
	check(int(group[0].turn) == 0 and Sim.tile_of(group[1]) - Sim.tile_of(group[0]) == Vector2i(2, 0) and Sim.tile_of(group[2]) - Sim.tile_of(group[0]) == Vector2i(0, 1), "four turns are none")


## Whatever fits() lets through, the rules for one thing after another let through too.
func test_a_group_at_random() -> void:
	var moved := 0
	for run in 8:  # The garden with one of everything has little room, so only about three of twelve tries fit.
		var sim := Sim.new(rich().content, run + 1)
		sim.state = Homes.full(sim.content, run + 1)
		Layouts._forget()
		var all := Layouts.movable(sim)
		for i in 20:
			var group := []
			for j in sim.rng.randi_range(2, 5):
				var thing: Dictionary = all[sim.rng.randi() % all.size()]
				if not Groups._has(group, thing) and thing.id not in Layouts.STAYS:
					group.append(thing)
			if group.is_empty():
				continue
			var way := Groups.in_the_way(sim, group)
			for tile in sim.tiles_of(sim.terrace_of(Sim.tile_of(group[0]))):
				var turn := sim.rng.randi() % 4
				var moves := group.map(func(t: Dictionary) -> Dictionary: return Groups.along(sim, group[0], t, tile, turn))
				if Groups.fits(sim, way, moves):
					var had := owned(sim)
					Groups.move(sim, moves)
					moved += 1
					check(owned(sim) == had, "nothing comes or goes")
					break
		stands(sim, "garden %d" % run)
	check(moved > 10, "enough of them went somewhere: %d" % moved)


func arrange(sim: Sim) -> Array:
	return [put(sim, "bench", Vector2i(1, 1)), put(sim, "rug", Vector2i(3, 3)), put(sim, "lantern", Vector2i(0, 0)), plant(sim, "taro", Vector2i(0, 4))]


func go_to(sim: Sim, i: int, undo: BuildUndo) -> Dictionary:
	var plan := Layouts.plan(sim, Layouts.all(sim)[i])
	if not plan.is_empty():
		undo.add(sim, Layouts.carry_out(sim, plan, 2000000000.0))
	return plan


func test_there_and_back() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	var all := arrange(sim)
	var first := where(sim)
	check(Layouts.keep(sim, 1.0) and Layouts.is_now(sim, Layouts.all(sim)[0]), "kept")
	sim.move_thing(all[0], Vector2i(3, 0), 1)
	sim.move_thing(all[2], Vector2i(1, 1), 0)
	sim.move_thing(all[3], Vector2i(5, 5), 0)
	var second := where(sim)
	check(not Layouts.is_now(sim, Layouts.all(sim)[0]) and Layouts.keep(sim, 2.0), "another")
	go_to(sim, 0, undo)
	check(where(sim) == first and Layouts.is_now(sim, Layouts.all(sim)[0]), "the first again")
	go_to(sim, 1, undo)
	check(where(sim) == second, "the second again")
	check(undo.things_back(sim, 3.0) and where(sim) == first and undo.things_back(sim, 3.0) and where(sim) == second, "and Undo, twice")
	check(Layouts.keep(sim, 3.0) and not Layouts.keep(sim, 4.0) and Layouts.all(sim).size() == Layouts.MOST, "no more than there is room for")
	stands(sim, "layouts")


func test_what_came_since() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	arrange(sim)
	Layouts.keep(sim, 1.0)
	put(sim, "table", Vector2i(4, 0))
	plant(sim, "ginger", Vector2i(5, 5))
	var had := owned(sim)
	var was := where(sim)
	var plan := go_to(sim, 0, undo)
	check(plan.stow.size() == 1 and sim.stored_count("table") == 1, "a table made since goes into the satchel")
	check(not sim.plant_at(Vector2i(5, 5)).is_empty(), "a plant stays where it grows")
	check(owned(sim) == had, "nothing is lost")
	check(undo.things_back(sim, 2.0) and where(sim) == was and owned(sim) == had, "Undo brings the table back")


func test_what_is_gone() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	var all := arrange(sim)
	Layouts.keep(sim, 1.0)
	sim.put_away(all[0])
	MakeSpace.lift_out(sim, all[3], 5.0)
	var had := owned(sim)
	var plan := go_to(sim, 0, undo)
	check(plan.bring.size() == 2 and sim.item_at(Vector2i(1, 1)).get("id") == "bench" and sim.plant_at(Vector2i(0, 4)).get("id") == "taro", "both come out of the satchel")
	check(owned(sim) == had, "and are the same ones")
	check(undo.things_back(sim, 2.0) and sim.stored_count("bench") == 1 and sim.state.bag.potted.size() == 1 and owned(sim) == had, "and go back in")
	sim.state.bag.stored_items.clear()
	plan = go_to(sim, 0, undo)
	check(plan.missing == ["bench"] and sim.item_at(Vector2i(1, 1)).is_empty(), "what was given away is left out")
	stands(sim, "without the bench")


func test_the_ground_has_changed() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	var all := arrange(sim)
	Layouts.keep(sim, 1.0)
	sim.move_thing(all[0], Vector2i(4, 0), 0)
	sim.move_thing(all[3], Vector2i(5, 5), 0)
	draw(sim, "water", [Vector2i(1, 1)])
	draw(sim, "stone", [Vector2i(0, 4)])
	var had := owned(sim)
	var plan := go_to(sim, 0, undo)
	check(plan.shifted == 2 and owned(sim) == had, "a pond and paving since: both go somewhere near: %s" % [plan.shifted])
	stands(sim, "beside the pond")
	check(undo.things_back(sim, 2.0) and Sim.tile_of(all[0]) == Vector2i(4, 0), "and back")


func test_a_pot_takes_its_plant() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	var pot := put(sim, "pot", Vector2i(1, 1))
	var in_it := plant(sim, "taro", Vector2i(1, 1))
	Layouts.keep(sim, 1.0)
	check(Layouts.parts(Layouts.all(sim)[0]).size() == 1 and Groups.whole(sim, in_it) == pot, "the two are one")
	Groups.move(sim, [{"thing": pot, "tile": Vector2i(4, 4), "turn": 0}])
	go_to(sim, 0, undo)
	check(Sim.tile_of(in_it) == Vector2i(1, 1), "the plant comes too")
	check(undo.things_back(sim, 2.0) and Sim.tile_of(in_it) == Vector2i(4, 4) and Sim.tile_of(pot) == Vector2i(4, 4), "and back")
	var had := owned(sim)
	undo.add(sim, Layouts.carry_out(sim, {"stow": [pot]}, 5.0))
	check(sim.state.home.items.is_empty() and sim.state.bag.potted.size() == 1 and owned(sim) == had, "put away, both are in the satchel")
	check(undo.things_back(sim, 6.0) and sim.plant_at(Vector2i(4, 4)).get("id") == "taro" and sim.item_at(Vector2i(4, 4)).get("id") == "pot" and owned(sim) == had, "and out again")


func test_contents_come_back() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	sim.state.bag.keepsakes = ["k_button", "s_teapot"]
	sim.state.bag.gifts = {"taro": 1, "sea_daisy": 1}
	var shelf := put(sim, "keepsake_shelf", Vector2i(1, 1))
	var table := put(sim, "table", Vector2i(3, 3))
	var line := put(sim, "washing_line", Vector2i(0, 5))
	Shelf.put(sim, shelf, "k_button", 2)
	Shelf.put(sim, shelf, "s_teapot", 0)
	sim.set_on(table, "gift", "taro")
	Wardrobe.ensure(sim, 1.0)
	var shirt: Dictionary = Wardrobe.items(sim)[0]
	Wardrobe.take_off(sim, int(shirt.uid))
	Wardrobe.put_up(sim, int(shirt.uid), int(line.uid), 1, 1.0)
	check(shirt.at == "line", "there is washing out")
	var had := owned(sim)
	var was := JSON.stringify([shelf, table].map(func(t: Dictionary) -> Array: return [t.uid, t.tile, t.get("shows"), t.get("spots"), t.get("holds")]))
	undo.add(sim, Layouts.carry_out(sim, {"stow": [shelf, table, line]}, 5.0))
	check(sim.state.bag.keepsakes.size() == 2 and owned(sim) == had, "what was on them is in the satchel")
	check(undo.things_back(sim, 6.0) and owned(sim) == had, "Undo")
	var now := JSON.stringify([shelf, table].map(func(t: Dictionary) -> Array:
		var again := sim.by_uid(int(JSON.parse_string(was)[0 if t == shelf else 1][0]))
		return [again.uid, again.tile, again.get("shows"), again.get("spots"), again.get("holds")]))
	check(now == was, "puts each find back in its place: %s, %s" % [was, now])
	check(shirt.at == "line" and int(shirt.line_uid) == int(line.uid), "and the washing out")


## Things in the satchel have no number. Edging right beside one that comes out must not take it for something it goes through.
func test_edging_beside_what_was_away() -> void:
	var sim := rich()
	Layouts.keep(sim, 1.0)
	var rim: String = sim.content.objects.keys().filter(func(id: String) -> bool: return sim.content.layer_of(id) == Content.RIM)[0]
	put(sim, "lantern", Vector2i(1, 1))
	put(sim, rim, Vector2i(1, 1))
	put(sim, "lantern", Vector2i(3, 1))
	Layouts.keep(sim, 1.0)
	var stood := where(sim)
	var undo := BuildUndo.new()
	go_to(sim, 0, undo)
	check(sim.state.bag.stored_items.size() >= 3, "all of it is in the satchel")
	check(undo.things_back(sim, 2.0) and where(sim) == stood, "Undo puts it all back")
	go_to(sim, 0, undo)
	check(int(go_to(sim, 1, undo).shifted) == 0, "and so does the layout, with nothing moved aside")
	stands(sim, "edging beside a lantern")


func test_somebodys_own_stays() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	var bench := put(sim, "bench", Vector2i(1, 1))
	Layouts.keep(sim, 1.0)
	sim.move_thing(bench, Vector2i(4, 4), 0)
	put(sim, "clay_nest", Vector2i(1, 1))
	var plan := go_to(sim, 0, undo)
	check(plan.stow.is_empty() and Sim.tile_of(bench) == Vector2i(1, 1), "the bench has its place again")
	check(sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "clay_nest"), "and the nest moved over")
	stands(sim, "beside the nest")


func test_undo_refuses() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	var bench := put(sim, "bench", Vector2i(1, 1))
	undo.add(sim, Layouts.carry_out(sim, {"moves": [{"thing": bench, "tile": Vector2i(1, 4), "turn": 0}]}, 1.0))
	put(sim, "lantern", Vector2i(1, 1))
	var was := where(sim)
	check(not undo.things_back(sim, 2.0) and where(sim) == was and not undo.can(sim), "something stands there now, so nothing happens")
	undo.add(sim, Layouts.carry_out(sim, {"stow": [bench]}, 1.0))
	sim.state.bag.stored_items.clear()
	was = where(sim)
	check(not undo.things_back(sim, 2.0) and where(sim) == was, "what was given away isn't made again")


## Drawing and moving, one after another, taken all the way back.
func test_undo_after_undo() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	var all := arrange(sim)
	var was := home_of(sim)
	stroke(sim, undo, "path", [Vector2i(5, 1), Vector2i(5, 2)])
	var path := sim.item_at(Vector2i(5, 1), true)
	undo.add(sim, Layouts.carry_out(sim, {"moves": [{"thing": path, "tile": Vector2i(5, 5), "turn": 0}]}, 1.0))
	undo.add(sim, Layouts.carry_out(sim, {"stow": [all[0], path]}, 1.0))
	undo.add(sim, Layouts.carry_out(sim, {"moves": [{"thing": all[2], "tile": Vector2i(1, 1), "turn": 2}]}, 1.0))
	for i in 3:
		check(undo.is_of_things(sim) and undo.things_back(sim, 1.0), "step %d" % i)
	check(not undo.is_of_things(sim) and not undo.back(sim).is_empty(), "then the path that was drawn")
	var now := home_of(sim)
	check(sorted(now) == sorted(was), "and all is as it was: %s, %s" % [was, now])


## Moved, put away, had back from a layout: Undo goes all the way, and not only to where they were put away.
func test_undo_goes_on_past_a_layout() -> void:
	var sim := rich()
	var undo := BuildUndo.new()
	var all := arrange(sim)
	var had := owned(sim)
	Layouts.keep(sim, 1.0)
	var first := where(sim)
	undo.add(sim, Layouts.carry_out(sim, {"moves": [{"thing": all[2], "tile": Vector2i(1, 5), "turn": 0}]}, 1.0))
	var second := where(sim)
	undo.add(sim, Layouts.carry_out(sim, {"stow": [all[0], all[2], all[3]]}, 1.0))
	go_to(sim, 0, undo)
	for i in 2:
		check(undo.is_of_things(sim) and undo.things_back(sim, 1.0), "step %d" % i)
	check(where(sim) == second and owned(sim) == had, "back to before they were put away: %s, %s" % [where(sim), second])
	check(undo.is_of_things(sim) and undo.things_back(sim, 1.0) and where(sim) == first, "and to before they were moved")
	stands(sim, "after Undo")


## Things come back at the end of the list, which nobody can see.
func sorted(home: String) -> String:
	var parts: Array = JSON.parse_string(home)
	parts[0].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.uid < b.uid)
	return JSON.stringify(parts)


func test_a_room_of_its_own() -> void:
	var sim := rich()
	var hut := put(sim, "hut", Vector2i(1, 1))
	Layouts.keep(sim, 1.0)
	var n := Rooms.number_of(sim, hut)
	Rooms.enter(sim, n)
	check(Layouts.here(sim) == str(n) and Layouts.all(sim).is_empty(), "a room has its own")
	Layouts.keep(sim, 2.0)
	var roll: Dictionary = sim.state.home.items[0]
	var undo := BuildUndo.new()
	undo.add(sim, Layouts.carry_out(sim, {"stow": [roll]}, 1.0))
	go_to(sim, 0, undo)
	check(sim.state.home.items.size() == 1, "and the bed-roll comes back out there")
	Rooms.leave(sim)
	check(Layouts.all(sim).size() == 1 and sim.state.layouts.size() == 2, "outside is outside")
	stands(sim, "with a room")
	sim.put_away(hut)
	sim.state.bag.stored_items.clear()
	Rooms.sweep(sim)
	check(not sim.state.layouts.has(str(n)), "a room that is gone takes its layouts along")
	check(not Friends.for_friends(sim.state).has("layouts"), "and friends are told nothing of them")


func test_a_damaged_layout() -> void:
	var sim := rich()
	arrange(sim)
	Layouts.keep(sim, 1.0)
	var good: String = Layouts.all(sim)[0].line
	var bad := [null, 3, "x", [], {}, {"garden": null}, {"garden": [null, 3, {}]}, {"garden": [{"t": "x", "line": good}]}, {"garden": [{"t": 1.0, "line": 4}]}, {"9": [{"t": 1.0, "line": good}]},
		{"garden": [{"t": 1.0, "line": ";;,,,;bench;bench,1;bench,a,b,c,d,;bench,99999999999999999999,1,0,3,;later_thing,2,2,0,900,;bench,1,1,-7,3"}]}, {"garden": [{"t": 1.0, "line": good + good}]}, {"garden": [{"t": 1.0, "line": good, "later": 3}]}]
	for part: Variant in bad:
		var state: Dictionary = JSON.parse_string(JSON.stringify(sim.state))
		state.layouts = part
		Mend.home(state, sim.content, sim.state.last_seen_utc)  # As when a home is opened.
		Layouts._forget()
		var other := Sim.new(sim.content, 3)
		other.resume(state, sim.state.last_seen_utc + 5.0)
		Layouts._forget()
		var had := owned(other)
		var undo := BuildUndo.new()
		for i in Layouts.all(other).size():
			go_to(other, i, undo)
		check(owned(other) == had, "nothing is made or lost by %s" % [part])
		check(other.state.home.items.size() + other.state.bag.stored_items.size() == sim.state.home.items.size() + sim.state.bag.stored_items.size(), "and all of it is there")
		stands(other, "after %s" % [part])
	check(Layouts.parts({"line": good + "later_thing,2,2,0,900,;"}).size() == 5, "what a later build knows stays in it")


func test_full_gardens() -> void:
	var worst := 0
	for run in FULL:
		var sim := Sim.new(rich().content, run + 1)
		sim.state = Homes.full(sim.content, run + 1)
		sim.state.layouts = {}
		Layouts._forget()
		var undo := BuildUndo.new()
		Layouts.keep(sim, 1.0)
		var had := owned(sim)
		var first := where(sim)
		var all := Layouts.movable(sim)
		for i in 25:  # Some of it is moved, and some put away.
			var thing: Dictionary = all.pop_at(sim.rng.randi() % all.size())
			if thing.id in Layouts.STAYS or Sites.is_site(thing.id) or thing.has("stage") and i % 5 == 0:
				continue
			if i % 5 == 0:
				Layouts.carry_out(sim, {"stow": [thing]}, 2.0)
			else:
				for tile in sim.tiles_of(sim.levels()[sim.rng.randi() % sim.levels().size()]):
					if sim.rng.randf() < 0.3 and (sim.item_at(tile).is_empty() or not thing.has("stage")) and sim.move_thing(thing, tile, int(thing.get("turn", 0))):
						break
		var second := where(sim)
		check(owned(sim) == had, "garden %d is still whole" % run)
		var began := Time.get_ticks_msec()
		var plan := go_to(sim, 0, undo)
		worst = maxi(worst, Time.get_ticks_msec() - began)
		check(not plan.is_empty() and Layouts.is_now(sim, Layouts.all(sim)[0]), "garden %d goes back: %d stowed, %d missing, %d shifted" % [run, plan.stow.size(), plan.missing.size(), plan.shifted])
		check(owned(sim) == had, "garden %d: nothing is made or lost" % run)
		stands(sim, "garden %d" % run)
		check(undo.things_back(sim, 3.0), "garden %d: Undo" % run)
		check(where(sim) == second and owned(sim) == had, "garden %d is as before that" % run)
		stands(sim, "garden %d again" % run)
		check(first != second, "it had changed")
	print("slowest: %d ms" % worst)


## A player's copies in iCloud share 700 KB.
func test_it_stays_small() -> void:
	var sim := rich()
	sim.state = Homes.full(sim.content)
	sim.state.layouts = {}
	Layouts._forget()
	var before := SaveFile.encode(sim.state).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP).size()
	for i in Layouts.MOST:
		Layouts.keep(sim, 1.0)
	var line: String = Layouts.all(sim)[0].line
	var after := SaveFile.encode(sim.state).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP).size()
	print("a full garden is a line of %d, and three make the packed home %d bytes larger than %d" % [line.length(), after - before, before])
	check(line.length() < 12000 and after - before < 8000, "three layouts of a full garden stay small")
