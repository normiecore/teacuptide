extends "res://tests/home_base.gd"
## What isn't wanted is thrown away from the satchel: a pot is clay again, and the rest is gone. What lies over a thing that is
## held there (play/hold_menu.gd), and how full the satchel is, on the bar under it. godot --headless --path game --fixed-fps 160 -s res://tests/letting_go_test.gd

const T0 := 1782000000.0


func play() -> void:
	clay_again()
	what_stays()
	asked_first()
	whole_stacks()
	teaches_once()
	await by_hand()
	await give_it()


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
		check(LettingGo.refuses(s, one(id)) == "", "%s can go" % id)
		var done := LettingGo.go(s, one(id))
		check(s.stored_count(id) == 0 and has(s, "clay") > 2, "%s is clay again: %d" % [id, has(s, "clay") - 2])
		check(LettingGo.undo(s, done) and s.stored_count(id) == 1 and has(s, "clay") == 2 and has(s, "fibre") == int(before.get("fibre", 0)), "and a %s after Undo" % id)
	var s := fresh(["clay_jug"])
	var done := LettingGo.go(s, one("clay_jug"))
	s.state.bag.materials.clay = 0
	check(not LettingGo.undo(s, done) and s.stored_count("clay_jug") == 0, "clay that was used since can't be a jug again")


func what_stays() -> void:
	var s := fresh(["guest_book", "clay_pot"])
	check(LettingGo.refuses(s, one("guest_book")).begins_with("stays") and LettingGo.go(s, one("guest_book")).is_empty() and s.stored_count("guest_book") == 1, "what comes once stays")
	check(LettingGo.refuses(s, one("bench")) == "no", "nor can what isn't there")
	for why: String in ["stays_once", "stays_carry"]:
		check(Friends.say(why) != "" and Friends.say(why) != why, "%s has words" % why)
	s.state.bag.stored_items[1].look = Pottery.tidy({}).merged({"stems": [Arranging.stem("pigface", 0.0, 0.0, 0.3, 0.0)]})
	check(LettingGo.made_of(s, s.state.bag.stored_items[1]).is_empty(), "a pot with flowers in it is no lump of clay")


func asked_first() -> void:
	var s := fresh(["hut", "bench", "bench", "log_stool"])
	s.state.bag.seeds = {"taro": 2}
	s.state.bag.keepsakes = ["k_glass_float"]
	check(LettingGo.asks(s, one("hut")) == "ask_house", "a house is asked about")
	check(LettingGo.asks(s, one("bench")) == "", "a bench isn't")
	s.state.bag.stored_items[1].gifted = true
	check(LettingGo.asks(s, one("bench"), 1) == "" and LettingGo.asks(s, one("bench"), 2) == "ask_given", "unless a friend gave it")
	s.state.bag.stored_items[3].by = ["Mio"]
	check(LettingGo.asks(s, one("log_stool")) == "ask_by", "or helped to make it")
	check(LettingGo.asks(s, one("taro", "seed"), 1) == "" and LettingGo.asks(s, one("taro", "seed"), 2) == "ask_last", "the last seeds are asked about")
	s.state.home.plants = [{"id": "taro"}]
	check(LettingGo.asks(s, one("taro", "seed"), 2) == "", "but not while one grows at home")
	check(LettingGo.asks(s, one(s.state.bag.keepsakes[0], "keepsake")) == "ask_find", "and a find is")


func whole_stacks() -> void:
	var s := fresh(["bench"])
	s.state.bag.seeds = {"taro": 5}
	s.state.bag.materials.driftwood = 300
	check(LettingGo.most(s, one("driftwood", "material")) == 300, "all the wood there is can go")
	var was := SaveFile.encode(s.state)
	var wood := LettingGo.go(s, one("driftwood", "material"), 250)
	var seed_ := LettingGo.go(s, one("taro", "seed"), 9)
	var bench := LettingGo.go(s, one("bench"))
	check(has(s, "driftwood") == 50 and not s.state.bag.seeds.get("taro", 0) and s.stored_count("bench") == 0, "so many go, and never more than there are")
	check(LettingGo.undo(s, bench) and LettingGo.undo(s, seed_) and LettingGo.undo(s, wood), "they come back")
	check(has(s, "driftwood") == 300 and int(s.state.bag.seeds.taro) == 5 and s.stored_count("bench") == 1, "every one: %s" % was.length())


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


func slot(id: String, kind := "") -> Vector2:
	var cloth: Cloth = main.hud.cloth
	await until(func() -> bool: return cloth.out > 0.97, "the tray is out", 5.0)
	var i := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == id and kind in ["", t.kind])
	check(i >= 0, "%s is in the satchel: %s" % [id, cloth.things.map(func(t: Dictionary) -> String: return t.id)])
	return cloth.middle_of(maxi(i, 0))


## Holds something in the satchel and lets go.
func held(id: String, kind := "") -> void:
	var at: Vector2 = await slot(id, kind)
	touch(at, true)
	await until(func() -> bool: return main.satchel.menu.is_on(), "holding %s brings up what can be done" % id, 3.0)
	await wait(0.4)
	await picture("held_" + id)
	touch(at, false)
	await wait(0.3)
	check(main.satchel.menu.is_on(), "it stays when the finger lifts")


func press(kind: String) -> void:
	var menu: HoldMenu = main.satchel.menu
	var i := menu.tokens.find_custom(func(t: Dictionary) -> bool: return t.kind == kind)
	check(i >= 0, "%s is there: %s" % [kind, menu.tokens.map(func(t: Dictionary) -> String: return t.kind)])
	if i >= 0:
		await tap_at(menu.tokens[i].at)
	await wait(0.4)


func by_hand() -> void:
	sim.state.bag.stored_items = [{"id": "clay_jug", "from_place": "long_sand", "skin": null}, {"id": "bench", "from_place": "long_sand", "skin": null}, {"id": "hut", "from_place": "long_sand", "skin": null}]
	sim.state.pack = {}
	sim.mark_seen("made")
	main.satchel.open()
	await wait(1.0)
	var cloth: Cloth = main.hud.cloth
	var menu: HoldMenu = main.satchel.menu
	check(cloth.full.part == 0.0 and cloth.full.says.contains("30"), "an empty satchel has room for thirty pieces of wood: %s" % cloth.full.says)
	for id: String in ["clay_jug", "bench"]:
		await held(id)
		await press("throw")
		check(sim.stored_count(id) == 0 and cloth.more.has("undo") and not menu.is_on(), "%s has gone, and Undo is there: %s %s" % [id, menu.state, cloth.more])
	main.satchel._do_more("undo")
	main.satchel._do_more("undo")
	check(sim.stored_count("clay_jug") == 1 and sim.stored_count("bench") == 1 and not cloth.more.has("undo"), "both are back, the last one first")
	await held("hut")
	await press("throw")
	check(menu.state == "ask" and sim.stored_count("hut") == 1, "a house is asked about first")
	await picture("asked")
	await press("keep")
	check(not menu.is_on() and sim.stored_count("hut") == 1, "and kept")
	await held("bench")
	await tap_at(Vector2(195, 300))
	check(not menu.is_on() and cloth.open and sim.stored_count("bench") == 1, "a touch elsewhere only puts the buttons away")
	await wait(0.5)
	await held("bench")
	await press("put")
	check(not menu.is_on() and (main.hands.busy() or main.trying.id != "" or sim.stored_count("bench") == 0 or not cloth.open), "Put it out does what the button over the tray does")
	if main.hands.busy():
		main.hands.cancel()
	cloth.open = false
	await wait(1.0)
	sim.state.bag.stored_items = [{"id": "bench", "from_place": "long_sand", "skin": null}]
	main.satchel.open()
	await wait(1.0)
	var at: Vector2 = await slot("bench")
	touch(at, true)
	await until(func() -> bool: return menu.is_on(), "it is held", 3.0)
	for i in 8:
		at += Vector2(0, -30)
		slide_to(at, at + Vector2(0, 30))
		await process_frame
	check(main.hands.busy() and not menu.is_on(), "a finger that moves on carries it")
	touch(at, false)
	await wait(1.0)
	main.satchel.open()
	sim.state.pack = {"driftwood": 40}
	sim.state.bag.seeds = {"taro": 2, "pigface": 2, "sea_spinach": 1}
	sim.state.bag.materials.clay = 6  # Enough of it all for the kinds to lie along the top, wood among them.
	cloth.open = false
	await wait(0.6)
	main.satchel.open()
	main.satchel.fill()
	check(cloth.full.part > 1.0 and cloth.load_high() > 0.0, "too full, it says so: %s" % cloth.full.says)
	main.satchel.show_shelf("material")
	await wait(0.5)
	await held("driftwood")
	await press("throw")
	check(menu.state == "many" and menu.of == sim.state.bag.materials.driftwood, "how many is on a slider, up to all of it: %d" % menu.of)
	var all := menu.of
	var line := menu._line()
	var y := menu._bar().get_center().y
	touch(Vector2(line.x, y), true)
	slide_to(Vector2(line.y, y), Vector2(line.x, y))
	await wait(0.2)
	check(menu.n == all, "to the end is all of it: %d" % menu.n)
	slide_to(Vector2(lerpf(line.x, line.y, 0.5), y), Vector2(line.y, y))
	await wait(0.2)
	touch(Vector2(lerpf(line.x, line.y, 0.5), y), false)
	await picture("many")
	var n := menu.n
	check(n > 1 and n < all and menu.is_on(), "half way is some of it: %d" % n)
	await tap_at(menu._go().get_center())
	await wait(0.3)
	check(has(sim, "driftwood") == all - n and not menu.is_on(), "and so many go")
	main.satchel.open("sewing")
	check(cloth.full.is_empty() and cloth.load_high() == 0.0, "and no other tray has the bar")
	cloth.open = false
	await wait(1.0)


## Give is there only while somebody here could have it.
func give_it() -> void:
	var giving: GiveTo = main.satchel.giving
	check(not giving.can_give(one("bench")), "nobody here is after a bench")
	check(giving.can_give(one("taro", "gift")) == giving.everybody("taro").any(func(e: Dictionary) -> bool: return not e.get("no", false)), "leaves go to whoever eats them")
	main.satchel.open()
	await wait(1.0)
	if giving.can_give(one("taro", "gift")):
		await held("taro", "gift")
		await press("present")
		check(main.satchel.mode == GiveTo.MODE and not main.hud.cloth.things.is_empty(), "Give asks who it is for")
		await picture("who")
