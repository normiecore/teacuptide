extends "res://tests/home_base.gd"
## What comes off the wheel later and stands at home: a touch on each does what it is for, on the ground and on a table, and
## whoever moves into a jar is found, saved and never lost.


func play() -> void:
	main.light_override = "day"
	for case: Callable in [_rules, _cup, _jug, _jar, _table, _teapot, _fountain, _great_jar, _tiles, _saved]:
		sim.state.home.items = []
		sim.state.home.plants = []
		sim.state.bag.stored_items = []
		main.home.refresh()
		main.hands.cancel()
		main.hud.cloth.open = false
		await case.call()


func look(what: String, more := {}) -> Dictionary:
	return Pottery.tidy({"rings": Pottery.form(what), "glaze": "white"}).merged(more)


## One of them on the ground, as it came out of the fire.
func stands(what: String, tile: Vector2i) -> Dictionary:
	var item := put(Pottery.MAKES[what], tile)
	item.look = look(what)
	main.home.refresh()
	return item


func on_table(table: Dictionary, what: String, place: int) -> Dictionary:
	var made := {"id": Pottery.MAKES[what], "from_place": "long_sand", "skin": null, "look": look(what)}
	sim.state.bag.stored_items.append(made)
	check(Shelf.set_at(sim, table, place, "stored", Sim.look_key(made)), "a %s goes in place %d of a table" % [what, place])
	main.home.refresh()
	return ClayThings.on_table(table, place)


## Touches what stands in a place of a table.
func tap_place(table: Dictionary, place: int) -> void:
	await recentre()
	var at := func() -> Vector2: return on_screen(main.shelf._spot(table, place) + Vector3(0, 0.12, 0))
	await bring(at)
	await tap_at(at.call())


func clay() -> ClayTouches:
	return main.furniture.sets.craft.clay


func _rules() -> void:
	for what: String in ["cup", "jug", "jar", "teapot", "tiles", "great_jar", "fountain"]:
		var id: String = Pottery.MAKES[what]
		check(main.content.objects.has(id) and FurnitureModels.has(id), "%s is a thing at home" % id)
		check(not sim.can_make(id), "%s only comes off the wheel" % id)
	check(not Shelf.is_for_show({"id": "clay_great_jar"}) and Shelf.is_for_show({"id": "clay_teapot"}), "a teapot goes on a shelf, a great jar doesn't")
	var cupboard := put("dish_cupboard", Vector2i(2, 2))
	for what: String in ["cup", "bowl", "plate"]:
		var made := {"id": Pottery.MAKES[what], "from_place": "long_sand", "skin": null, "look": look(what)}
		sim.state.bag.stored_items.append(made)
		check(Holds.put(sim, cupboard, "thing", made.id, 0.0) >= 0, "a %s lies in the cupboard" % what)
	for what: String in ["cup", "bowl", "plate"]:
		var free := Meals.free_ware(sim, what)
		check(free.size() == 2 and Holds.on(cupboard)[free[1]].id == Pottery.MAKES[what], "and a %s is found there when one is wanted: %s" % [what, free])
	# What damaged or older homes hold.
	var said := PackedStringArray()
	var odd := {"id": "clay_jar", "lodger": 7, "stood_day": "x", "more": 3}
	ClayThings.mend(odd, said)
	check(said.size() == 2 and ClayThings.lodger(odd) != "" and not odd.has("stood_day") and odd.more == 3, "a jar is mended, and whoever lived there still does: %s" % [odd])


func _cup() -> void:
	var cup := stands("cup", Vector2i(3, 3))
	ClayThings.fill(sim, cup, true)
	main.home.refresh()
	await tap_thing("clay_cup", Vector3(0, 0.08, 0))
	await until(func() -> bool: return main.person.sipping, "the cup is drunk from")
	check(not clay().drawing(ClayTouches.standing(thing("clay_cup"))).visible, "and isn't on the ground meanwhile")
	await until(func() -> bool: return not main.person.sipping, "and set down")
	await wait(0.3)
	check(not ClayThings.is_full(thing("clay_cup")) and clay().drawing(ClayTouches.standing(thing("clay_cup"))).visible, "empty, where it stood")
	check(main.person._bowl == null, "with nothing left in the hand")
	ClayThings.fill(sim, thing("clay_cup"), true)
	main.home.refresh()
	sim.put_away(thing("clay_cup"))
	check(not ClayThings.is_full(sim.state.bag.stored_items[-1]), "nobody carries tea in the satchel")
	main.home.refresh()


func _jug() -> void:
	stands("jug", Vector2i(3, 3))
	await tap_thing("clay_jug", Vector3(0, 0.2, 0))
	await until(func() -> bool: return sim.seen("said:jug"), "with nothing thirsty it is filled")
	await wait(2.0)
	for at: Vector2i in [Vector2i(2, 3), Vector2i(4, 4), Vector2i(1, 1)]:
		sim.state.bag.seeds["taro"] = 1
		sim.plant_seed("taro", at, main.clock.now())
	sim.tick(main.clock.now())
	main.home.refresh()
	var dry: int = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return sim.can_care(p)).size()
	check(dry == 3, "three plants are thirsty: %d" % dry)
	await tap_thing("clay_jug", Vector3(0, 0.2, 0))
	await until(func() -> bool: return sim.state.home.plants.filter(func(p: Dictionary) -> bool: return sim.can_care(p)).size() == 1, "the two beside it are watered and the third isn't")
	await wait(1.5)
	var part := clay().drawing(ClayTouches.standing(thing("clay_jug")))
	check(part.transform.is_equal_approx(Transform3D.IDENTITY), "and it stands as it stood")


func _jar() -> void:
	var jar := stands("jar", Vector2i(3, 3))
	check(int(jar.stood_day) == Patterns.days_played(sim), "the day it was stood there is known")
	await tap_thing("clay_jar", Vector3(0, 0.22, 0))
	await until(func() -> bool: return sim.seen("said:jar"), "somebody looks in, and it is empty")
	await wait(3.0)
	check(ClayThings.lodger(thing("clay_jar")) == "" and not sim.seen("met:jar"), "nobody lives there yet")
	sim.state.patterns_days.n = int(sim.state.patterns_days.n) + ClayThings.QUIET_DAYS
	await until(func() -> bool: return ClayThings.lodger(thing("clay_jar")) != "", "after some days somebody does")
	check(not sim.seen("met:jar"), "and nothing says so")
	var second := stands("jar", Vector2i(1, 1))
	second.stood_day = 0
	await wait(3.0)
	check(ClayThings.lodger(second) == "", "one home has one such jar")
	await tap_thing("clay_jar", Vector3(0, 0.22, 0))
	await until(func() -> bool: return sim.seen("met:jar"), "until somebody looks in")
	await picture("lodger")
	await wait(3.0)
	check(clay().drawing(ClayTouches.standing(jar)).get_child_count() == 0, "the lid is back on it")
	var kind := ClayThings.lodger(jar)
	sim.put_away(jar)
	main.home.refresh()
	var kept: Array = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.get("lodger") == kind)
	check(kept.size() == 1, "it comes along into the satchel")
	check(Presents.stays(sim, "stored", "clay_jar", kept[0]) == "stays_lodger", "and is no present")
	var shelf := put("tall_shelf", Vector2i(3, 3))
	check(Shelf.set_at(sim, shelf, 0, "stored", Sim.look_key(kept[0])) and ClayThings.lodger(Shelf.at(shelf, 0).thing) == kind, "and onto a shelf")
	check(ClayThings.jars(sim).filter(func(j: Dictionary) -> bool: return ClayThings.lodger(j) != "").size() == 1, "where it still counts as the one")


func _table() -> void:
	var table := put("table", Vector2i(3, 3))
	on_table(table, "jar", 1)
	var cup := on_table(table, "cup", 2)
	check(not Shelf.takes(table, 0, "stored"), "the first place is still for a dish")
	await tap_place(table, 2)
	await until(func() -> bool: return main.person.sipping, "a cup on a table is drunk from")
	await wait(0.4)
	check(main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind) == ["take", "add"], "and what else can be done lies beside it: %s" % [main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind)])
	await until(func() -> bool: return not main.person.sipping, "it is set down")
	check(is_same(ClayThings.on_table(table, 2), cup), "and stands there still")
	sim.put_away(table)
	main.home.refresh()
	check(sim.stored_count("clay_cup") == 1 and sim.stored_count("clay_jar") == 1, "put away, all of it is in the satchel")


func _teapot() -> void:
	var table := put("long_table", Vector2i(3, 3))
	on_table(table, "teapot", 2)
	on_table(table, "cup", 1)
	on_table(table, "cup", 4)
	await tap_place(table, 2)
	await until(func() -> bool: return ClayThings.cups_on(table).values().all(ClayThings.is_full), "it pours into both cups on the table")
	await wait(2.0)
	await picture("poured")
	var piece := {"thing": ClayThings.on_table(table, 2), "host": int(table.uid), "place": 1}
	var part := clay().drawing(piece)
	check(part.transform.origin.y < 0.7 and absf(part.transform.basis.get_euler().z) < 0.01, "and stands where it stood: %s" % part.transform)
	sim.state.home.items = []
	main.home.refresh()
	stands("teapot", Vector2i(3, 3))
	var near := stands("cup", Vector2i(4, 3))
	var far := stands("cup", Vector2i(1, 1))
	await tap_thing("clay_teapot", Vector3(0, 0.15, 0))
	await until(func() -> bool: return ClayThings.is_full(near), "on the ground it pours into a cup close by")
	await wait(2.0)
	check(not ClayThings.is_full(far), "and not into one far off")


func _fountain() -> void:
	var fountain := stands("fountain", Vector2i(3, 3))
	check(main.home.part_of(int(fountain.uid), "water") != null, "water falls in it")
	await tap_thing("clay_fountain", Vector3(0, 0.3, 0.4))
	await until(func() -> bool: return main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "flow"), "the water can be turned off beside it")
	await until(func() -> bool: return main.furniture.sets.garden.life.are_at(thing("clay_fountain")) > 0, "a hand in the water, and birds come")
	clay().switch(thing("clay_fountain"))
	check(not ClayThings.runs(thing("clay_fountain")) and main.home.part_of(int(fountain.uid), "water") == null, "off, it is still")
	await tap_thing("clay_fountain", Vector3(0, 0.3, 0.4))
	await until(func() -> bool: return ClayThings.runs(thing("clay_fountain")), "and a touch brings it back")
	var bare := {"id": "clay_fountain", "uid": 1}
	clay().switch(bare)
	check(not ClayThings.runs(bare) and bare.look.has("rings"), "one with nothing saved about it too")


func _great_jar() -> void:
	var jar := stands("great_jar", Vector2i(3, 3))
	check(main.content.is_planter(jar.id), "it holds earth")
	var room := FurnitureModels.room(jar)
	check(room.y > 0.85 and room.x > 0.7, "enough for a tree: %s" % room)
	var tree := plant("lilly_pilly", Vector2i(3, 3))
	tree.stage = 3
	main.home.refresh()
	var node: Node3D = main.home.things[int(tree.uid)]
	check(absf(node.position.y - main.home.things[int(jar.uid)].position.y - room.x) < 0.03, "out of the earth at its top")


func _tiles() -> void:
	for x in 4:
		for z in 4:
			stands("tiles", Vector2i(2 + x, 2 + z))
	stands("teapot", Vector2i(3, 3))
	check(main.open_at_home(Vector2i(4, 4)), "and people walk on them")


func _saved() -> void:
	var jar := stands("jar", Vector2i(3, 3))
	jar.lodger = "moss"
	var table := put("table", Vector2i(5, 3))
	on_table(table, "cup", 1)
	ClayThings.fill(sim, ClayThings.on_table(table, 1), true)
	var fountain := stands("fountain", Vector2i(1, 1))
	clay().switch(fountain)
	var back: Dictionary = JSON.parse_string(JSON.stringify(sim.state))
	Mend.home(back, main.content, main.clock.now())
	var by := func(id: String) -> Dictionary: return back.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0]
	check(ClayThings.lodger(by.call("clay_jar")) == "moss" and int(by.call("clay_jar").stood_day) == int(jar.stood_day), "saved and opened, somebody still lives in the jar")
	check(ClayThings.is_full(ClayThings.on_table(by.call("table"), 1)), "the tea is still in the cup")
	check(not ClayThings.runs(by.call("clay_fountain")), "and the water is still off")
