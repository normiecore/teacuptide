extends "res://tests/home_base.gd"
## A teapot in the middle of a dining table, and the cups it fills.
## godot --headless --path game --fixed-fps 160 -s res://tests/tea_table_test.gd

const Models := preload("res://look/models/home/dining.gd")


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["fits", "on_and_off", "from_the_room", "undo", "pour", "drink", "off_the_wheel", "goes_with_the_table", "saved", "seen_by_friends"]:
		main.tea.clear()
		main.hud.cloth.open = false
		main.person.action = ""
		main.walker.enter(Vector2i(5, 5), main.home.tile_middle, main.open_at_home)
		sim.state.home.items = []
		sim.state.kitchen.dishes = {"roast_taro": 2}
		sim.state.bag.stored_items = []
		sim.state.bag.gifts = {"ginger": 2}
		main.home.refresh()
		await call(part)


func dining() -> Node:
	return main.furniture.sets.dining


func tray(skin: Variant = null) -> Dictionary:
	return {"id": "tea_tray", "from_place": "long_sand", "skin": skin}


## A table with a pot on it.
func laid(id := "dining_table", at := Vector2i(2, 2)) -> Dictionary:
	var table := put(id, at)
	sim.state.bag.stored_items.append(tray())
	check(dining().put_pot(table, sim.state.bag.stored_items[-1]), "a pot goes on %s" % id)
	return table


func pot_node(table: Dictionary) -> Node3D:
	return main.home.things[int(table.uid)].get_node_or_null("teapot")


## The pot, a vase and a dish in every place all have room, on every table.
func fits() -> void:
	for id: String in Meals.TABLES:
		var pot: Array = Models.POT_AT[id]
		var wide: float = Models.POT_WIDE * pot[2]
		var gap := func(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
		check(gap.call(pot[0], Models.VASE_AT[id]) > wide + Models.VASE * 0.5, "a vase has room beside the pot on %s" % id)
		for at: Vector3 in Models.SLOTS[id]:
			check(gap.call(pot[0], at) > wide + 0.18 * Models.FULL, "a bowl has room beside the pot on %s: %.3f" % [id, gap.call(pot[0], at) - wide - 0.18 * Models.FULL])
			check(gap.call(Models.VASE_AT[id], at) > Models.VASE * 0.5 + 0.18 * Models.FULL, "and beside the vase: %.3f" % (gap.call(Models.VASE_AT[id], at) - Models.VASE * 0.5 - 0.18 * Models.FULL))


func on_and_off() -> void:
	var table := put("dining_table", Vector2i(2, 2))
	sim.state.bag.stored_items.append(tray("pigface"))
	await tap_thing("dining_table", Vector3(0, 0.68, 0))
	await until(func() -> bool: return main.hud.cloth.open, "the table lays out what could go on it")
	check(main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "pot" and t.name == "Teapot"), "a teapot among it")
	await tap_on_cloth("pot", "tea_tray")
	await until(func() -> bool: return not Tea.pot_on(table).is_empty(), "it stands on the table")
	check(sim.stored_count("tea_tray") == 0 and pot_node(table) != null, "and not in the satchel")
	await until(func() -> bool: return not main.hud.cloth.open, "the tray is gone")
	await wait(1.0)
	main.furniture.touch(table, on_screen(pot_node(table).global_position))
	await touch_button("take")
	await until(func() -> bool: return Tea.pot_on(table).is_empty(), "it can be taken off", 30.0)
	check(sim.stored_count("tea_tray") == 1 and sim.next_stored("tea_tray").skin == "pigface", "the same one as before")
	check(table.get("look") == null and pot_node(table) == null, "and the table is bare")


## A tray that stands in the garden gives its pot to the table.
func from_the_room() -> void:
	var table := put("round_table", Vector2i(2, 2))
	put("tea_tray", Vector2i(4, 4))
	check(Tea.pots(sim).size() == 1 and dining().put_pot(table, Tea.pots(sim)[0]), "it is moved")
	check(not sim.state.home.items.any(Tea.is_pot) and sim.stored_count("tea_tray") == 0 and Tea.pot_on(table).id == "tea_tray", "and there is still one of it")
	check(not Tea.put_pot(sim, table, tray()), "one pot is enough")


func undo() -> void:
	var table := laid()
	Holds.put(sim, table, "dish", "roast_taro", 0.0, 0)
	var gone := []
	Layouts._stow(sim, table, 0.0, Callable(), gone)
	check(sim.stored_count("tea_tray") == 1 and sim.stored_count("dining_table") == 1 and sim.next_stored("dining_table").get("look") == null, "with the table put away the pot is in the satchel")
	Layouts._take_out(sim, gone[0], 0.0)
	var back := thing("dining_table")
	check(not Tea.pot_on(back).is_empty() and Holds.count(back) == 1 and sim.stored_count("tea_tray") == 0, "and undo brings both back, once")
	gone = []
	Layouts._stow(sim, back, 0.0, Callable(), gone)
	var pot := Tea.take_stored(sim, tray())
	Layouts._take_out(sim, gone[0], 0.0)
	back = thing("dining_table")
	check(not pot.is_empty() and Tea.pot_on(back).is_empty() and Holds.count(back) == 1, "a pot that is used elsewhere by then stays there")


func pour() -> void:
	for id: String in Meals.TABLES:
		sim.state.home.items = []
		sim.state.kitchen.dishes = {"roast_taro": 2}
		var table := laid(id)
		Holds.put(sim, table, "dish", "roast_taro", 0.0, 1)
		main.home.refresh()
		var rest: Transform3D = pot_node(table).transform
		var got := []
		var hear := func(at: Dictionary, blend: String) -> void: got.append([at, blend])
		main.tea.poured.connect(hear)
		main.tea.fill(table, [{"id": "ginger", "dry": false}])
		check(main.tea.is_pouring() and not main.tea.is_on(table) and got.is_empty(), "the pot is lifted")
		await until(func() -> bool: return pot_node(table).rotation.length() > 0.3, "and tipped")
		await until(func() -> bool: return not got.is_empty(), "until all are poured")
		main.tea.poured.disconnect(hear)
		check(is_same(got[0][0], table) and got[0][1] == "ginger" and main.tea.blend() == "ginger", "it says which tea and where")
		check(pot_node(table).transform.is_equal_approx(rest), "the pot is down again")
		check(main.tea.is_on(table) and is_same(main.tea.table(), table), "there is tea on %s" % id)
		for place in Holds.ROOM[id]:
			check(main.tea.cup_at(place) == (place != 1), "a cup only where there is no dish, %d on %s" % [place, id])
			check(place == 1 or main.tea.cup_spot(place).distance_to(main.home.things[int(table.uid)].global_transform * (Models.SLOTS[id][place] as Vector3)) < 0.02, "at its place")
		for i in main.tea.SIPS:
			check(main.tea.sip(0), "there is more in it")
		check(not main.tea.sip(0) and not main.tea.sip(1), "until it is empty, and there is nothing where there is no cup")
		main.tea.top_up(0)
		await until(func() -> bool: return main.tea.is_left(0) and not main.tea.is_pouring(), "it is filled again")
		dining().put(table, "dish", "roast_taro")
		await process_frame
		await process_frame
		check(range(Holds.ROOM[id]).all(func(p: int) -> bool: return main.tea.cup_at(p) == (Holds.on(table)[p] == null)), "a cup makes way for a dish")
		main.tea.clear()
		check(main.tea.table().is_empty() and not main.tea.is_on(table) and not main.tea.cup_at(0), "and all of it can go")


func drink() -> void:
	var table := laid()
	put("dining_chair", Vector2i(2, 3))
	main.tea.fill(table, [])
	await until(func() -> bool: return not main.tea.is_pouring(), "poured")
	sim.state.kitchen.hot_until_utc = null
	main.furniture.touch(table, on_screen(pot_node(table).global_position))
	await touch_button("drink")
	await until(func() -> bool: return main.person.sipping, "they sit down and drink", 30.0)
	await wait(0.6)
	check(main.person.action == "sit" and dining()._sits_at(table) == 0, "at the place with a chair")
	await until(func() -> bool: return not main.person.sipping, "and put it down")
	check(Kitchen.is_hot(sim, main.clock.now()), "it warms them as a cup from the tray does")
	check(is_equal_approx(main.tea._cups[0].full, 1.0 - 1.0 / main.tea.SIPS) and main.tea._cups[0].node.visible, "there is a little less in it")
	main.furniture.touch(table, on_screen(main.tea.cup_spot(0) + Vector3(0, 0.12, 0)))
	await process_frame
	check(main.person.sipping, "a touch on their own cup is another sip")
	await until(func() -> bool: return not main.person.sipping, "")
	while main.tea.sip(0):
		pass
	main.furniture.touch(table, on_screen(main.tea.cup_spot(0) + Vector3(0, 0.12, 0)))
	await until(func() -> bool: return main.tea.is_left(0), "with nothing left the pot comes round")
	await until(func() -> bool: return not main.tea.is_pouring(), "")
	dining()._for = int(table.uid)
	check(dining().offer().get("says", "") == "Drink", "the one button says so too")


## Moved, resized or put away in the middle of it, or with the pot gone, there are no cups left behind.
## A teapot and cups the player made themselves.
func off_the_wheel() -> void:
	var table := put("dining_table", Vector2i(2, 2))
	var pot := {"id": ClayThings.TEAPOT, "from_place": "long_sand", "skin": null, "look": {"rings": Pottery.form("teapot"), "glaze": "white"}}
	sim.state.bag.stored_items.append(pot.duplicate(true))
	check(dining().put_pot(table, sim.state.bag.stored_items[-1]), "their own teapot goes on")
	check(Models.fits(pot) * PotteryModels.size_of(pot.id, pot.look).x <= Models.POT_WIDE + 0.001, "and is no wider than there is room for")
	var cupboard := put(Meals.CUPBOARD, Vector2i(5, 2))
	sim.state.bag.stored_items.append({"id": ClayThings.CUP, "from_place": "long_sand", "skin": null, "look": {"rings": Pottery.form("cup")}})
	check(dining().put_ware(cupboard, {"kind": "thing", "id": ClayThings.CUP, "key": Sim.look_key(sim.state.bag.stored_items[-1])}), "their own cup is in the cupboard")
	check(Tea.own_cups(sim).size() == 1, "and could be out")
	main.home.refresh()
	main.tea.fill(table, [{"id": "ginger", "dry": false}])
	check(Tea.own_cups(sim).is_empty() and Meals.out_of(sim, cupboard).size() == 1, "it is on the table, and not in the cupboard too")
	await until(func() -> bool: return main.tea.is_on(table) and not main.tea.is_pouring(), "it is poured")
	check(not main.tea._cups[0].own.is_empty() and main.tea._cups[1].own.is_empty(), "the others are plain ones")
	main.tea.clear()
	check(Meals.out_of(sim, cupboard).is_empty() and Meals.bowls_in(cupboard).size() == 1, "and it is back afterwards")
	check(Friends._tidy_look(table).get("tea", {}).get("look", {}).has("rings"), "friends see how it was made")
	check(Tea.take_pot(sim, table).get("look", {}).get("glaze") == "white", "and it comes off as it was")


func goes_with_the_table() -> void:
	for how: String in ["moved", "away", "pot", "size", "pouring"]:
		sim.state.home.items = []
		sim.state.bag.stored_items = []
		var table := laid()
		main.tea.fill(table, [])
		if how != "pouring":
			await until(func() -> bool: return not main.tea.is_pouring(), "poured")
		var holder: Node3D = main.tea._holder
		match how:
			"moved": sim.move_thing(table, Vector2i(3, 3), 0)
			"away", "pouring": sim.put_away(table)
			"pot": dining().take_pot(table)
			"size": table.id = "long_dining_table"
		main.home.refresh()
		for i in 3:
			await process_frame
		check(main.tea.table().is_empty() and not is_instance_valid(holder), "%s: the cups are gone" % how)
		if how == "size" or how == "moved":
			check(pot_node(table) != null, "and the pot is still on it")


func saved() -> void:
	var table := laid()
	main.tea.fill(table, [])
	var again := SaveFile.decode(SaveFile.encode(sim.state))
	check(Tea.pot_on(again.home.items[0]).get("id") == "tea_tray" and again.home.items[0].look.keys() == ["tea"], "the pot is saved, and nothing of the cups")
	Meals.sweep(sim)
	check(not Tea.pot_on(table).is_empty(), "clearing the table leaves it")
	for wrong: Variant in [null, 3, "tea_tray", [], {}, {"id": 4}]:
		var home: Dictionary = again.duplicate(true)
		home.home.items[0].look.tea = wrong
		Mend.home(home, sim.content, 0.0)
		check(home.home.items[0].id == "dining_table" and Tea.pot_on(home.home.items[0]).is_empty() and not Tea.has_pot(home.home.items[0]), "%s is no pot, and the table is still there" % [wrong])
	var later: Dictionary = again.duplicate(true)
	later.home.items[0].look.tea = {"id": "later_pot", "from_place": "long_sand", "skin": null}
	Mend.home(later, sim.content, 0.0)
	check(later.home.items[0].look.tea.id == "later_pot", "a pot from a newer build is carried along")


func seen_by_friends() -> void:
	var table := laid()
	var seen := Friends._tidy_look(table)
	check(Tea.pot_on({"id": "dining_table", "look": seen}).get("id") == "tea_tray", "friends see the pot")
	check(not Friends._tidy_look({"id": "dining_table", "look": {"tea": {"id": "somebody"}}}).has("tea"), "and nothing that isn't one")
