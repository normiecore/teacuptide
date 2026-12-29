extends "res://tests/home_base.gd"
## What isn't wanted goes out of the satchel: a pot is clay again, and the rest goes to a neighbour. And how full it is, on the
## bar under it. godot --headless --path game --fixed-fps 160 -s res://tests/letting_go_test.gd

const T0 := 1782000000.0


func play() -> void:
	clay_again()
	what_stays()
	to_somebody()
	teaches_once()
	await by_hand()


func fresh(things := []) -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.mark_seen("made")
	s.state.home.items = []
	s.state.bag.stored_items = things.map(func(id: String) -> Dictionary: return {"id": id, "from_place": "long_sand", "skin": null})
	s.state.bag.seeds = {}
	s.state.bag.materials = {"driftwood": 4, "clay": 2}
	return s


func has(s: Sim, what: String) -> int:
	return int(s.state.bag.materials.get(what, 0))


func one(id: String, kind := "stored") -> Dictionary:
	return {"kind": kind, "id": id}


func clay_again() -> void:
	for id: String in ["clay_pot", "clay_vase", "clay_bowl", "clay_plate", "clay_cup", "clay_jug", "clay_teapot", "clay_nest"]:
		var s := fresh([id])
		var before: Dictionary = SaveFile.decode(SaveFile.encode(s.state)).bag.materials
		check(LettingGo.way(s, one(id)) == "clay", "%s would be clay" % id)
		var done := LettingGo.go(s, one(id))
		check(s.stored_count(id) == 0 and has(s, "clay") > 2, "%s is clay again: %d" % [id, has(s, "clay") - 2])
		check(LettingGo.undo(s, done) and s.stored_count(id) == 1 and has(s, "clay") == 2 and has(s, "fibre") == int(before.get("fibre", 0)), "and a %s after Undo" % id)
	var s := fresh(["clay_jug"])
	var done := LettingGo.go(s, one("clay_jug"))
	s.state.bag.materials.clay = 0
	check(not LettingGo.undo(s, done) and s.stored_count("clay_jug") == 0, "clay that was used since can't be a jug again")


func what_stays() -> void:
	var s := fresh(["guest_book", "hut", "clay_pot"])
	check(LettingGo.way(s, one("guest_book")) == "" and LettingGo.go(s, one("guest_book")).is_empty() and s.stored_count("guest_book") == 1, "what comes once stays")
	check(LettingGo.way(s, one("hut")) == "", "and so does a house")
	check(LettingGo.way(s, one("driftwood", "material")) == "" and LettingGo.way(s, one("bench")) == "", "nor is there a way for materials, or for what isn't there")
	s.state.bag.stored_items[2].look = Pottery.tidy({}).merged({"stems": [Arranging.stem("pigface", 0.0, 0.0, 0.3, 0.0)]})
	check(LettingGo.way(s, {"kind": "stored", "id": "clay_pot", "key": Sim.look_key(s.state.bag.stored_items[2])}) == "neighbour", "a pot with flowers in it is a present")


func to_somebody() -> void:
	var s := fresh(["bench"])
	s.state.bag.seeds = {"taro": 2}
	check(LettingGo.way(s, one("bench")) == "neighbour" and LettingGo.somebody(s) == "", "somebody new knows nobody by name")
	var bench := LettingGo.go(s, one("bench"))
	var seed_ := LettingGo.go(s, one("taro", "seed"))
	check(s.stored_count("bench") == 0 and int(s.state.bag.seeds.get("taro", 0)) == 1, "one of each goes")
	check(LettingGo.undo(s, seed_) and LettingGo.undo(s, bench) and s.stored_count("bench") == 1 and int(s.state.bag.seeds.taro) == 2, "both come back")


## Or a pot could be made and unmade all evening to learn the wheel.
func teaches_once() -> void:
	var s := fresh(["clay_jug"])
	Firing.ensure(s)
	var n := Firing.lumps(s)
	LettingGo.go(s, one("clay_jug"))
	Firing.add(s, 2)
	check(Firing.lumps(s) == n, "two of its three lumps teach nothing the second time")
	Firing.add(s, 3)
	check(Firing.lumps(s) == n + 2, "and after the third, clay counts as it did")


func by_hand() -> void:
	sim.state.bag.stored_items = [{"id": "clay_jug", "from_place": "long_sand", "skin": null}, {"id": "bench", "from_place": "long_sand", "skin": null}]
	sim.state.pack = {}
	sim.mark_seen("made")
	main.satchel.open()
	await wait(1.0)
	var cloth: Cloth = main.hud.cloth
	check(cloth.full.part == 0.0 and cloth.full.says.contains("30"), "an empty satchel has room for thirty pieces of wood: %s" % cloth.full.says)
	for id: String in ["clay_jug", "bench"]:
		var i := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == id)
		main.satchel._chosen = main.satchel._key(cloth.things[i])
		main.satchel.fill()
		check(cloth.more.has("let_go") or main.satchel.tucked.has("let_go"), "%s can go: %s %s" % [id, cloth.more, main.satchel.tucked])
		main.satchel._do_more("let_go")
		await wait(0.3)
		check(sim.stored_count(id) == 0 and cloth.more.has("undo"), "it has gone, and Undo is there")
	main.satchel._do_more("undo")
	main.satchel._do_more("undo")
	check(sim.stored_count("clay_jug") == 1 and sim.stored_count("bench") == 1 and not cloth.more.has("undo"), "both are back, the last one first")
	sim.state.pack = {"driftwood": 40}
	main.satchel.fill()
	check(cloth.full.part > 1.0 and cloth.load_high() > 0.0, "too full, it says so: %s" % cloth.full.says)
	main.satchel.open("sewing")
	check(cloth.full.is_empty() and cloth.load_high() == 0.0, "and no other tray has the bar")
