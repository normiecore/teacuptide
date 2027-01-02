extends "res://tests/evening_kit.gd"
## The games on the table in the penguins' cafe, with nobody but somebody from the island: each from the box to the end, by touch,
## and what is kept of it. The rules by themselves are in table_rules_test.gd, and friends in table_together_test.gd.
##   godot --headless --path game -s res://tests/cafe_table_test.gd


func cafe() -> Pastime:
	return pastime("cafe")


func table() -> TablePlay:
	return cafe().table


func sit_down() -> void:
	await quiet_home([], [], "river_mouth")
	sim.state.people["postie"] = {"talks": 2}
	await go_ashore()
	cafe().start()
	await wait(1.0)
	cafe()._order("cafe_coffee")
	await until(func() -> bool: return cafe()._served, "a cup is served")
	table()._rng.seed = 11


## The player's own move, with touches: the thing, and then whatever it asks for.
func by_touch() -> void:
	for touch in 30:
		var before := table().n
		var step: Dictionary = table().next_step()
		if step.has("do"):
			step.do.call()
		else:
			var spots: Array = table().look.spots()
			if spots.is_empty():
				return
			table().look.touch(spots[(touch * 5) % spots.size()][0])
		await until(func() -> bool: return table().n != before or not table().look.is_busy(), "it settles")
		if table().n != before:
			return


func case_every_game_to_its_end() -> void:
	await sit_down()
	check(cafe().also().get("say", "") == TableGames.data.words.play, "there is something to play")
	cafe().also().do.call()
	await wait(0.3)
	check(main.hud.is_open(), "the box opens into a list")
	main.hud.close()
	for id: String in TableGames.RULES:
		var t := table()
		t.begin(id)
		check(t.is_out() and t.s.g == id, "%s lies on the table" % id)
		var turns := 0
		while not TableGames.is_over(t.s) and turns < 160:
			await until(func() -> bool: return TableGames.is_over(t.s) or t.is_my_turn() and not t.look.is_busy(), "%s goes on" % id, 60.0)
			if TableGames.is_over(t.s):
				break
			var before := t.n
			if turns < 3:
				check(t.next_step().has("say"), "%s says what to do" % id)
				await by_touch()
				check(t.n > before, "%s is played by touch" % id)
			if t.n == before and not t.look.is_busy():
				check(t.move(TableGames.RULES[id].think(t.s, t.my_place(), t._rng)), "a move of %s is taken" % id)
			turns += 1
		check(TableGames.is_over(t.s), "%s comes to an end after %d turns" % [id, turns])
		await wait(3.0)
		check(t.next_step().get("say", "") == TableGames.data.words.another, "and then there may be another")
		check(Calm.part(sim, "table").n.get(id, 0) == 1, "it is counted")
		cafe().also().do.call()
		check(not t.is_out(), "the table is clear")
	check(TableGames.isles(sim).size() == 1 and TableGames.isles(sim)[0].with.size() == 1, "the island is kept, with who laid it: %s" % [TableGames.isles(sim)])
	var in_bag: Array = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == TableGames.ISLE)
	check(in_bag.size() == 1 and TableGames.isle_of(in_bag[0]) == TableGames.isles(sim)[0].isle, "and comes home")


func case_it_waits_as_it_lies() -> void:
	await sit_down()
	var t := table()
	t.begin("sowing")
	await until(func() -> bool: return t.is_my_turn() and not t.look.is_busy(), "the first move is mine")
	t.move(TableGames.RULES.sowing.think(t.s, t.my_place(), t._rng))
	await until(func() -> bool: return t.is_my_turn() and not t.look.is_busy(), "and the next")
	var lay: String = JSON.stringify(t.s.b if t.s.has("b") else t.s)
	# While somebody writes nothing is asked of them, and nothing is lost.
	main.hud.keyboard = func() -> float: return 336.0
	await wait(1.5)
	check(not t.look.mine.visible and t.next_step().is_empty(), "the table is out of the way while they write")
	main.hud.keyboard = func() -> float: return 0.0
	await wait(1.5)
	check(t.look.mine.visible and t.is_my_turn(), "and back afterwards")
	cafe().also().do.call()
	check(not t.is_out() and not TableGames.put_by_with(sim, "sowing", []).is_empty(), "it is put by")
	cafe().leave()
	await wait(1.0)
	check(not cafe().on, "they go out")
	cafe().start()
	await wait(1.0)
	cafe()._order("cafe_coffee")
	await until(func() -> bool: return cafe()._served, "another day, another cup")
	t = table()
	t.begin("sowing")
	check(JSON.stringify(t.s.b if t.s.has("b") else t.s) == lay, "it lies as it lay")
	cafe().leave()
	await wait(1.0)
	check(not TableGames.put_by_with(sim, "sowing", []).is_empty(), "getting up puts it by too")


func case_the_island_at_home() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	await quiet_home([], [], "river_mouth")
	for i in 2:
		var s := TableGames.begin("tiles", [0], sim, 1, rng)
		for turn in 200:
			if TableGames.is_over(s):
				break
			TableGames.play(s, TableGames.whose(s, [0]), TableGames.RULES.tiles.think(s, 0, rng), rng)
		TableGames.finished(sim, s, ["me", ""], 1782000000.0 + i, ["Wren"])
	check(TableGames.isles(sim).size() == 2, "two islands")
	var thing: Dictionary = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == TableGames.ISLE)[0]
	sim.state.bag.stored_items.erase(thing)
	thing.merge({"uid": 7001, "tile": [3, 3], "turn": 0}, true)
	sim.state.home.items.append(thing)
	main.home.refresh(true)
	var first := TableGames.isle_of(thing)
	var node: Node3D = main.home.things[7001]
	check(node != null, "it stands at home")
	main.furniture.sets.boxes._next_isle(7001)
	check(TableGames.isle_of(thing) != first, "a touch turns to the other")
	main.furniture.sets.boxes._next_isle(7001)
	check(TableGames.isle_of(thing) == first, "and back again")
	for bad: Variant in [7, "x", "x;y", ",,,;", []]:
		thing.look = {"isle": bad}
		Mend.home(sim.state, sim.content, 1782000000.0)
		main.home.refresh(true)
		check(TableGames.isle_of(thing) == "", "%s is no island" % [bad])
	main.furniture.sets.boxes._next_isle(7001)
	check(TableGames.isle_of(thing) != "", "and it finds one again")
