extends "res://tests/home_base.gd"
## Mixing a glaze at the wheel, drawing in the clay, and the fires: what goes in comes out, whatever happens to the fire
## meanwhile, and no brick is in the way of a pot.


func page() -> Potting:
	return main.furniture.sets.craft.potting


func fires() -> Fires:
	return main.furniture.sets.craft.fires


func in_satchel(id: String) -> Array:
	return sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == id)


func play() -> void:
	main.light_override = "day"
	_rules()
	await _wheel()
	await _kiln()


func _rules() -> void:
	var plenty := {"stone": 60, "clay": 60, "driftwood": 60, "fibre": 60, "reeds": 60, "bark": 60, "shells": 60, "sandstone": 60, "glass": 60, "copper": 60, "wax": 9}
	sim.state.bag.materials = plenty.duplicate()
	var look := {"rings": Pottery.form("cup"), "ware": Glazes.of("reeds", "glass", "ring"), "wax": ["1010"]}
	check(Firing.needs(look) == "ring" and Firing.needs({"glaze": "white"}) == "", "a mixed glaze needs its fire, a plain one none")
	var cost := Firing.price(sim, "cup", look)
	check(cost.get("reeds") == 1 and cost.get("glass") == 1 and cost.get("wax") == 1, "two lumps take one of each, and the wax is one: %s" % [cost])
	check(Firing.price(sim, "fountain", {"ware": look.ware}).get("reeds") == ceili(Pottery.lumps_of("fountain") / Firing.COATS), "a large piece takes one for every four lumps")
	check(Firing.put_in(sim, look, "cup", 0.0).is_empty() and sim.state.bag.materials == plenty, "without a fire nothing goes in and nothing is taken")
	var ring := put("fire_ring", Vector2i(3, 3))
	var now: float = main.clock.now()
	var was := Firing.lumps(sim)
	for i in Firing.HOLDS:
		check(not Firing.put_in(sim, look, "cup", now).is_empty(), "piece %d goes in" % (i + 1))
	check(Firing.put_in(sim, look, "cup", now).is_empty(), "and no more than that")
	check(Firing.lumps(sim) == was + 2 * Firing.HOLDS and int(sim.state.bag.materials.reeds) == 60 - Firing.HOLDS, "clay is counted and paid for once")
	check(Firing.ready(sim, "ring", now).is_empty() and Firing.ready(sim, "ring", now + sim.walk_seconds() + 1.0).size() == Firing.HOLDS, "done after as long as a walk takes")
	sim.state.crab.walks += 1
	check(Firing.ready(sim, "ring", now).size() == Firing.HOLDS, "or when the crab gets somewhere")
	var done: float = sim.state.pottery.fires[0].done_utc
	Firing.shift(sim, -50.0)
	check(absf(float(sim.state.pottery.fires[0].done_utc) - (done - 50.0)) < 0.1, "the wait moves with the clock")
	var back: Dictionary = JSON.parse_string(JSON.stringify(sim.state))
	Mend.home(back, main.content, now)
	check(str(back.pottery.fires.size()) == str(Firing.HOLDS) and str(back.pottery.fires[0].item.look.ware) == look.ware, "saved and opened, all of it is still in the fire")
	var news := Firing.take(sim, sim.state.pottery.fires[0], now)
	check(news == [look.ware] and Firing.take(sim, sim.state.pottery.fires[0], now).is_empty(), "a glaze is news once")
	sim.put_away(ring)
	check(Firing.rescue(sim, now) == Firing.HOLDS - 2 and in_satchel("clay_cup").size() == Firing.HOLDS and sim.state.pottery.fires.is_empty(), "a fire that is put away gives all of it back")
	var tiles := {"rings": Pottery.form("tiles"), "ware": Glazes.of("bark", "shells", "ring")}
	put("fire_ring", Vector2i(3, 3))
	Firing.put_in(sim, tiles, "tiles", now)
	Firing.take(sim, sim.state.pottery.fires[0], now)
	check(in_satchel("clay_tile").size() == Pottery.TILES, "one firing gives four tiles")
	sim.state.bag.stored_items = []
	sim.state.home.items = []
	sim.state.pottery = {"lumps": 0, "book": {}, "fires": []}
	main.home.refresh()


## The glaze book lies at the wheel, and Back is to the same clay (a tester didn't find it among the books, 30 December).
func _book() -> void:
	sim.state.pottery.book[Glazes.of("reeds", "glass", "ring")] = {"t": main.clock.now()}
	var was := [page().ware, str(page().rings)]
	await tap_at(page().way_middle(page().shown_ways().find(Potting.BOOK)))
	await wait(0.6)
	check(main.crabs.book is GlazePage and not page().visible, "the book lies open over the wheel")
	await picture("book_at_the_wheel")
	await _press("Back")
	check(page() != null and page().visible and [page().ware, str(page().rings)] == was and main.hud.is_open(), "Back is to the clay as it was")
	check(main.crabs.book == null and main.person.action == "sit", "still sitting there")


func _press(says: String) -> void:
	for b: Button in main.crabs.book.find_children("*", "Button", true, false):
		if b.text == says and b.is_visible_in_tree():
			await tap_at(b.get_global_rect().get_center())
			await wait(0.5)
			return
	check(false, "there is a button: " + says)


## Each thing opens in turn, and a home that has thrown a little sees what comes next.
func _wheel() -> void:
	sim.state.pottery.lumps = 300
	sim.mark_seen(Firing.READY)
	Unfold.met_alone(sim, Firing.PART, main.clock.now())
	put("potters_wheel", Vector2i(2, 2))
	put("fire_ring", Vector2i(5, 2))
	await tap_thing("potters_wheel", Vector3(-0.66, 0.4, 0))
	await until(func() -> bool: return page() != null and main.person.action == "sit", "sitting at the wheel")
	await wait(1.0)
	check(Firing.knows(sim, Firing.MIX), "glazes are mixed here")
	check(page().could.has("jar") and not page().could.has("teapot"), "a jar can be made and a teapot not yet: %s" % [page().could])
	check(page().steps[0].id == "teapot", "but it is what comes next")
	check(page().ways == [Firing.TWO, Firing.DRAW, Firing.WAX], "a second glaze, drawing and wax")
	await picture("wheel_long")
	page().make("jug")
	await wait(1.5)
	page().choose(Potting.FIRE + "ring")
	await wait(0.3)
	check(page().is_mixing() and page().help != "", "the fire's own row says how it goes")
	for m: String in ["bark", "copper"]:
		await tap_at(page().colour_middle(page().choices().find(m)))
	await wait(1.0)
	check(page().ware == Glazes.of("bark", "copper", "ring") and page().needs_fire(), "two touches mix a glaze: %s" % page().ware)
	check(page().looks().ware == Glazes.RAW, "nobody knows yet how it comes out")
	await picture("mixed")
	await _book()
	await tap_at(page().way_middle(page().shown_ways().find(Firing.DRAW)))
	check(page().tool == Firing.DRAW, "a touch takes up the tool")
	await wait(1.5)
	var middle: Vector2 = page().place.call(Pottery.height(page().rings) * 0.5)
	await drag(middle + Vector2(-30, -10), middle + Vector2(-30, -10) + Vector2(60, 26))
	check(page().lines.size() == 1 and Pottery.points_of(page().lines[0]).size() > 4, "and a finger draws a line: %s" % [page().lines])
	await picture("drawn")
	var rings: Array = page().rings.duplicate(true)
	await drag(middle + Vector2(130, 0), middle + Vector2(130, 0) + Vector2(-50, 0))
	check(page().lines.size() == 1 and str(page().rings) == str(rings), "a slide beside it only turns it")
	await tap_at(page().undo_box().get_center())
	check(page().lines.is_empty(), "the line goes again")
	await drag(middle + Vector2(-30, -10), middle + Vector2(-30, -10) + Vector2(60, 26))
	await tap_at(page().way_middle(page().shown_ways().find(Firing.DRAW)))
	check(page().tool == "", "and the tool is put down")
	var missing: Dictionary = sim.state.bag.materials.duplicate()
	sim.state.bag.materials.copper = 0
	await tap_at(page().keep_box().get_center())
	await wait(0.5)
	var said := " ".join(main.hud._sheet.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)) if main.hud._sheet else ""
	check(page() != null and "copper" in said.to_lower() and "this takes 1" in said, "too little copper is said, and how much: %s" % said)
	for b: Button in main.hud._sheet.find_children("*", "Button", true, false) if main.hud._sheet else []:
		if b.text == "Back":
			b.pressed.emit()
	await wait(0.5)
	check(page() != null and page().visible, "and Back is to the clay")
	sim.state.bag.materials.merge(missing, true)
	await tap_at(page().keep_box().get_center())
	await until(func() -> bool: return page() == null, "it goes into the fire")
	check(sim.state.pottery.fires.size() == 1 and in_satchel("clay_jug").is_empty(), "and isn't in the satchel yet")
	await wait(2.0)
	await picture("in_the_fire")
	var ring: Node3D = main.home.things[int(thing("fire_ring").uid)]
	check(ring.has_node("firing") and ring.get_node("firing").get_child_count() == 1, "it can be seen at the fire")
	check(not fires().touch(thing("fire_ring")), "a touch on the fire still cooks")
	sim.state.crab.walks += 1
	await until(func() -> bool: return sim.state.pottery.fires[0].get("told", false), "somebody says when it is done")
	await tap_thing("fire_ring", Vector3(0, 0.3, 0))
	await until(func() -> bool: return in_satchel("clay_jug").size() == 1, "a touch opens it")
	await wait(0.7)
	await picture("opened")
	check(Glazes.knows(sim, Glazes.of("bark", "copper", "ring")), "and the glaze is in the book")
	check(Glazes.all()[Glazes.of("bark", "copper", "ring")].name in main.hud.toast_text(), "by its name: %s" % main.hud.toast_text())
	await wait(4.0)
	check(not ring.has_node("firing"), "nothing is left there")
	check(in_satchel("clay_jug")[0].look.lines.size() == 1, "the line is on it")


## Bricks and pots are in the same kiln, and neither is in the way of the other.
func _kiln() -> void:
	sim.state.home.items = []
	main.home.refresh()
	main.hands.cancel()
	var kiln := put("kiln", Vector2i(3, 3))
	sim.state.bag.materials.merge({"stone": 40, "driftwood": 40, "clay": 40}, true)
	var bricks := Refine.fill(sim, kiln, 1, main.clock.now())
	check(bricks > 0, "bricks go in")
	check(not Firing.put_in(sim, {"rings": Pottery.form("bowl"), "ware": Glazes.of("bark", "glass", "kiln")}, "bowl", main.clock.now()).is_empty(), "and a bowl beside them")
	var were := int(sim.state.bag.materials.get("bricks", 0))
	sim.state.crab.walks += 1
	await wait(1.0)
	await tap_thing("kiln", Vector3(0, 0.5, 0.3))
	await until(func() -> bool: return in_satchel("clay_bowl").size() == 1, "the bowl comes out")
	await until(func() -> bool: return int(sim.state.bag.materials.get("bricks", 0)) > were, "and the bricks come over by themselves")
