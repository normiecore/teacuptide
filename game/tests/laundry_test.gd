extends "res://tests/faults_animals_test.gd"
## Washing day: marks, the wash, the line, rain, the rail, a flower in the water, and a home that kept nonsense.
##   scripts/test.py laundry


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1 or OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["marks", "drying", "rain", "odd_saves", "round_by_hand", "a_flower", "the_rail", "a_bath", "never_chosen", "taking_in", "nothing_to_tell", "in_the_wind", "crabs_come", "whose_it_is", "given_back", "washed_from_their_page", "somebody_notices", "a_quilt", "a_towel", "linen_kept"]))


func set_up(more := []) -> void:
	await garden([["washing_line", 1, 1], ["ferry_bucket", 3, 4], ["sewing_basket", 5, 1]] + more)
	sim.state.wardrobe = {"items": [], "next_uid": 1}
	main.weather.want = "clear"
	main.weather.begin()
	main.light_override = "day"
	await wait(0.5)


func add(id: String, worn := false) -> Dictionary:
	var item := Wardrobe.find(sim, id, main.clock.now())
	if worn:
		Wardrobe.wear(sim, int(item.uid), main.clock.now())
		main.dressing.refresh()
	return item


func line() -> Dictionary:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "washing_line")[0]


func tub() -> Dictionary:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "ferry_bucket")[0]


func case_marks() -> void:
	await set_up()
	var dress := add("sun_dress", true)
	var hat := add("straw_hat", true)
	for i in 3 * WashDay.ENOUGH:
		main.person.action = "dig"
		main.wash_day._watch_hands()
		main.person.action = ""
		main.wash_day._watch_hands()
	check(dress.get("marks") == "earth" and not hat.has("marks"), "digging leaves earth on a dress and not on a hat")
	check(not Laundry.mark(sim, "sand") and dress.marks == "earth", "it never gets worse")
	sim.state.visit.number += 5
	Laundry.dry(sim, main.clock.now() + 9e5, 1.0)
	check(dress.get("marks") == "earth", "it stays until it is washed")
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != "ferry_bucket")
	main.home.refresh()
	dress.erase("marks")
	check(not Laundry.mark(sim, "earth"), "nothing is marked while there is nothing to wash it in")


func case_drying() -> void:
	await set_up()
	var now: float = main.clock.now() + 1000.0
	var shirt := add("striped_shirt", true)
	Laundry.wash(sim, [int(shirt.uid)], now)
	Wardrobe.put_up(sim, int(shirt.uid), int(line().uid), 0, now)
	check(Laundry.stage(shirt) == 3, "it hangs there dripping")
	for i in 5:
		Laundry.dry(sim, now + 30.0 * (i + 1), 1.0)
	check(Laundry.stage(shirt) in [1, 2], "half dry after two and a half minutes of sun")
	for i in 3:
		Laundry.dry(sim, now + 150.0 + 40.0 * (i + 1), 1.0)
	check(not shirt.has("wet") and not shirt.has("wet_utc") and shirt.get("aired") == true, "dry in a little over four")
	check(Wardrobe.wear(sim, int(shirt.uid), now + 300.0) and Wardrobe.is_warm(sim), "and warm at once")
	Laundry.wash(sim, [int(shirt.uid)], now)
	check(not Wardrobe.is_warm(sim), "wet again, it is not")
	Laundry.dry(sim, now + 3600.0, 0.0)
	check(not Laundry.is_wet(shirt), "whatever is worn or away dries by itself")


func case_rain() -> void:
	await set_up()
	var now: float = main.clock.now() + 1000.0
	var shirt := add("striped_shirt")
	var hat := add("straw_hat")
	Wardrobe.put_up(sim, int(shirt.uid), int(line().uid), 0, now)
	check(Laundry.rain(sim, now) and Laundry.stage(shirt) == 3 and not Laundry.is_wet(hat), "a shower wets what hangs out, and nothing in the basket")
	check(not Laundry.rain(sim, now + 1.0), "wet is as wet as it gets")
	Laundry.dry(sim, now + 60.0, 0.0)
	check(Laundry.stage(shirt) == 3, "it doesn't dry in the rain")
	Laundry.dry(sim, now + 8000.0, 1.0)
	check(shirt.get("aired") == true and not shirt.has("marks"), "and is as good as before afterwards")


func case_odd_saves() -> void:
	await set_up()
	var item := add("striped_shirt")
	item.merge({"wet": "very", "wet_utc": [], "marks": 7, "scent": {}, "aired": "yes"}, true)
	var said := PackedStringArray()
	Laundry.mend(item, said)
	check(said.size() == 5 and not item.has("wet") and not item.has("wet_utc") and not item.has("marks") and not item.has("scent") and not item.has("aired"), "nonsense is left out: %s" % [said])
	item.merge({"marks": "jam", "scent": "later_flower", "wet": 1e9, "wet_utc": 5.0}, true)
	Laundry.mend(item, said)
	check(item.marks == "jam" and item.scent == "later_flower" and item.wet == Laundry.DRY, "what a newer build knows is kept")
	sim.state.quiet.suds = {"flower": 4, "uid": "x"}
	check(main.wash_day.in_water(1) == "", "and an odd flower is none")
	await wait(1.5)


func swirl() -> void:
	var middle: Vector2 = main.view.unproject_position(main.pastimes.named("suds")._root.global_position)
	for i in 30:
		if main.pastimes.named("suds").clean:
			return
		await drag(middle + Vector2.from_angle(i * 1.2) * 70.0, middle + Vector2.from_angle(i * 1.2 + 1.2) * 70.0)


func case_round_by_hand() -> void:
	await set_up()
	var dress := add("sun_dress", true)
	var shirt := add("striped_shirt")
	Laundry.mark(sim, "earth")
	main.hands.keep_warm(int(tub().uid))
	await until(func() -> bool: return main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == "wash" and t.at != Vector2.INF and t.age > 0.5), "the button to wash lies beside the bucket")
	var token: Dictionary = main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == "wash")[0]
	await tap_at(token.at)
	await until(func() -> bool: return main.pastimes.now == main.pastimes.named("suds"), "it begins")
	check(dress.at == "worn" and drawn().is_empty() and shirt.at == "basket", "the dress is off, and nothing was put on instead")
	await wait(1.5)
	await swirl()
	check(main.pastimes.named("suds").clean and not dress.has("marks") and Laundry.is_wet(dress) and dress.at == "basket" and shirt.at == "basket", "clean and wet, and the shirt still waits to be chosen")
	await wait(1.2)
	check(main.pastimes._step.get("say") == main.words.what_next.suds.hang, "what comes next is on show")
	main.pastimes._step.do.call()
	await until(func() -> bool: return dress.at == "line", "it hangs on the line")
	check(int(dress.line_uid) == int(line().uid) and main.mode == main.Mode.HOME, "in the garden")
	# Left half way, nothing is lost and nothing has changed.
	Wardrobe.wear(sim, int(shirt.uid), main.clock.now())
	Laundry.mark(sim, "sand")
	main.wash_day.go(tub())
	await until(func() -> bool: return main.pastimes.now == main.pastimes.named("suds"), "it begins again")
	main.pastimes.leave()
	await wait(0.3)
	check(shirt.at == "worn" and drawn().has("body") and shirt.get("marks") == "sand" and Wardrobe.items(sim).size() == 2, "left half way, it is on as it was")


func case_a_flower() -> void:
	await set_up()
	sim.state.bag.gifts = {"pigface": 1, "sea_daisy": 1}
	var at := on_screen(main.home.things[int(tub().uid)].global_position + Vector3(0, 0.5, 0))
	check(main.wash_day.flower("pigface", at, at) and int(sim.state.bag.gifts.get("pigface", 0)) == 0, "a flower goes in the water")
	check(main.wash_day.flower("sea_daisy", at, at) and int(sim.state.bag.gifts.get("pigface", 0)) == 1, "another takes its place, and the first comes back")
	var dress := add("sun_dress", true)
	main.wash_day.go(tub())
	await until(func() -> bool: return main.pastimes.now == main.pastimes.named("suds"), "it begins")
	await wait(1.0)
	await swirl()
	main.pastimes.leave()
	check(dress.get("scent") == "sea_daisy" and dress.dye == null and main.wash_day.in_water(int(tub().uid)) == "", "the dress smells of it, and has kept its colour")
	Wardrobe.put_up(sim, int(dress.uid), int(line().uid), 0, main.clock.now())
	Laundry.dry(sim, main.clock.now() + 5000.0, 1.0)
	Wardrobe.wear(sim, int(dress.uid), main.clock.now())
	await wait(1.0)
	check(Laundry.scent(sim) == "sea_daisy" and is_instance_valid(main.wash_day._flies), "and butterflies come along")
	sim.state.visit.number += 1
	await wait(0.5)
	check(not is_instance_valid(main.wash_day._flies), "for that visit")


func case_the_rail() -> void:
	await set_up()
	var now: float = main.clock.now() + 500.0
	var shirt := add("striped_shirt")
	var room := Rooms.garden(sim)
	room.items.append({"id": "towel_rail", "uid": 990, "tile": [0, 0], "turn": 0})
	room.items.append({"id": "stove", "uid": 991, "tile": [2, 1], "turn": 0, "on": false})
	Laundry.wash(sim, [int(shirt.uid)], now)
	Wardrobe.put_up(sim, int(shirt.uid), 990, 0, now)
	check(not Laundry.rain(sim, now) and Laundry.speed(sim, shirt, 0.0) == Laundry.SLOW, "indoors the rain is nothing to it")
	if not sim.is_on(room.items[-1]):
		sim.switch(room.items[-1])
	check(Laundry.speed(sim, shirt, 0.0) == 1.0, "and by a fire it is as good as sunshine")
	Wardrobe.ensure(sim, now)
	check(shirt.at == "line", "a rail counts as something to hang on")
	room.items = room.items.filter(func(i: Dictionary) -> bool: return int(i.uid) < 990)
	Wardrobe.ensure(sim, now)
	check(shirt.at == "basket" and Laundry.is_wet(shirt), "and without it, it is in the basket")


## Puts this somewhere in the garden where there is room.
func stand(id: String) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	for y in range(8, -1, -1):
		for x in 8:
			if sim.can_place(id, Vector2i(x, y), 0):
				var item := sim.place_stored(id, Vector2i(x, y), 0, main.clock.now())
				main.home.refresh()
				return item
	check(false, "there is room for the %s" % id)
	return {}


## What the person is seen in.
func drawn() -> Dictionary:
	return main.dressing.seen_on()


func case_a_bath() -> void:
	for id: String in ["bath_tub", "bath_house"]:
		await set_up()
		if id == "bath_house":  # It takes four squares by three.
			sim.state.home.terraces = ["terrace_1", "terrace_2"]
			sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "ferry_bucket")
		var bath := stand(id)
		await wait(0.5)
		var dress := add("sun_dress", true)
		var shirt := add("striped_shirt")
		var hat := add("straw_hat", true)
		Laundry.mark(sim, "earth")
		main._touch_thing(bath)
		await until(func() -> bool: return not main.dressing.off.is_empty(), "they get into the %s" % id)
		await wait(2.5)
		check(main.furniture.sets.rest.is_on(bath) and drawn().keys() == ["head"], "what is marked lies beside the %s: %s" % [id, drawn()])
		check(dress.at == "worn" and shirt.at == "basket", "and nothing else is put on them")
		main.walker.go([main.free_tile_near(Vector2i(5, 5))] as Array[Vector2i], false)
		await until(func() -> bool: return main.dressing.off.is_empty(), "they are out again")
		check(drawn().get("body", {}).get("id") == "sun_dress" and dress.get("marks") == "earth" and hat.at == "worn", "the dress is back on, marks and all")
		check(int(dress.uid) in Laundry.to_wash(sim), "and goes in the next wash")


## Whatever they do with their clothes, they have on what they chose, also after the game was closed and opened again.
func case_never_chosen() -> void:
	await set_up()
	stand("bath_tub")
	var dress := add("sun_dress", true)
	add("striped_shirt")
	add("dungarees")
	add("straw_hat", true)
	var chosen := func() -> Array:
		var out: Array = Wardrobe.worn(sim).values().map(func(i: Dictionary) -> String: return i.id)
		out.sort()
		return out
	var states := {
		"clean": func() -> void: pass,
		"marked": func() -> void: Laundry.mark(sim, "earth"),
		"in the bath": func() -> void:
			main._touch_thing(thing("bath_tub"))
			await until(func() -> bool: return not main.dressing.off.is_empty(), "into the bath"),
		"half washed": func() -> void:
			main.wash_day.go(tub())
			await until(func() -> bool: return main.pastimes.now == main.pastimes.named("suds"), "the wash begins"),
		"wet and worn": func() -> void:
			Laundry.wash(sim, [int(Wardrobe.worn(sim).body.uid)], main.clock.now()),
	}
	for state: String in states:
		await states[state].call()
		for hours: float in [0.0, 30.0]:
			await close_and_open(hours)
			check(chosen.call() == ["straw_hat", "sun_dress"] and drawn().size() == 2, "%s, closed and opened %d hours later: %s, seen in %s" % [state, hours, chosen.call(), drawn()])
	check(not dress.is_empty(), "it was there")


func case_taking_in() -> void:
	await set_up()
	var ids := ["sun_dress", "striped_shirt", "scarf"]
	for i in 3:
		Wardrobe.put_up(sim, int(add(ids[i]).uid), int(line().uid), i, main.clock.now())
	main.home.refresh()
	var spot := func(peg: int) -> Vector2: return on_screen(main.home.things[int(line().uid)].global_transform * (ObjectModels.peg(peg) - Vector3(0, 0.32, 0)))
	var dress := Wardrobe.on_line(sim, int(line().uid))[0] as Dictionary
	main.dressing.touch_line(line(), spot.call(0))
	await wait(1.5)
	check(dress.at == "line" and main.arrange.is_asking(int(line().uid)), "a touch on it only shows what can be done")
	await touch_button("wear")
	await until(func() -> bool: return dress.at == "worn", "the dress goes on")
	main.dressing.touch_line(line(), spot.call(1))
	await touch_button("gather")
	await until(func() -> bool: return Wardrobe.on_line(sim, int(line().uid)).is_empty(), "the rest is taken in with one")
	check(Wardrobe.in_basket(sim).size() == 2 and dress.at == "worn", "into the basket")
	Laundry.wash(sim, [int(Wardrobe.in_basket(sim)[0].uid)], main.clock.now())
	main.dressing.touch_line(line(), spot.call(2))
	await until(func() -> bool: return Wardrobe.on_line(sim, int(line().uid)).size() == 1, "a wet piece goes up with one touch")
	main.dressing.touch_line(line(), spot.call(Wardrobe.on_line(sim, int(line().uid)).keys()[0]))
	await touch_button("down")
	await until(func() -> bool: return Wardrobe.on_line(sim, int(line().uid)).is_empty(), "and one comes down")


## Friends on a visit see the washing clean and dry. Nothing is sent for it while it dries, or gets rained on.
func case_nothing_to_tell() -> void:
	await set_up()
	var now: float = main.clock.now() + 1000.0
	var shirt := add("striped_shirt")
	Laundry.wash(sim, [int(shirt.uid)], now, "pigface")
	Wardrobe.put_up(sim, int(shirt.uid), int(line().uid), 0, now)
	var mirror := Mirror.new()
	mirror.changes(sim.state)
	Laundry.dry(sim, now + 60.0, 1.0)
	check(shirt.wet < Laundry.DRY and mirror.changes(sim.state).is_empty(), "nothing is sent while it dries")
	Laundry.rain(sim, now + 61.0)
	check(mirror.changes(sim.state).is_empty(), "nor when it is rained on")
	Laundry.dry(sim, now + 9000.0, 1.0)
	check(shirt.get("aired") == true and mirror.changes(sim.state).is_empty(), "nor when it is dry")
	Wardrobe.take_off(sim, int(shirt.uid))
	check(not mirror.changes(sim.state).is_empty(), "taking it down is told")


## How far the wind takes the hem of the first thing on the line, as it is drawn now.
func hem() -> float:
	var node: Node3D = main.home.things[int(line().uid)]
	var cloth: MeshInstance3D = node.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and n.position.is_equal_approx(ObjectModels.peg(0)))[0]
	var parts := Better.parts_of(cloth.mesh)
	var most := 0.0
	for e: Vector2 in parts[0][Mesh.ARRAY_TEX_UV2]:
		most = maxf(most, e.x)
	return most


func case_in_the_wind() -> void:
	await set_up()
	var now: float = main.clock.now()
	var coat := add("yellow_coat")
	Wardrobe.put_up(sim, int(coat.uid), int(line().uid), 0, now)
	main.home.refresh()
	var dry := hem()
	Laundry.wash(sim, [int(coat.uid)], now)
	main.home.refresh()
	var wet := hem()
	check(dry > 0.1 and wet > 0.0 and wet < dry * 0.4, "dripping it hangs heavy, and dry it flies: %.3f and %.3f" % [wet, dry])
	main.view.still = true
	main.wash_day._go_on()
	check(hem() < wet * 0.5, "with less movement it hardly stirs")
	main.view.still = false
	main.wash_day._go_on()
	main.home.join_now()
	check(main.home.things[int(line().uid)].get_children().all(func(n: Node) -> bool: return not n is MeshInstance3D or n.layers == 0), "and it is drawn as one with the rest")


func case_crabs_come() -> void:
	await set_up()
	for kind: String in ["biscuit", "pebble", "dapple"]:
		sim.crabs.data.waiting.long_sand = {"kind": kind, "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": ""}
		sim.crabs.meet("long_sand", main.clock.now())
		sim.crabs.bring_home("long_sand", main.clock.now())
	await open_home(sim.state)
	main.weather.want = "clear"
	main.light_override = "day"
	await until(func() -> bool: return main.crabs.at_home != null and main.crabs.at_home.pals.size() == 3, "three small crabs live here")
	add("sun_dress", true)
	main.wash_day.go(tub())
	var suds: Pastime = main.pastimes.named("suds")
	await until(func() -> bool: return main.pastimes.now == suds, "it begins")
	check(suds._crabs.size() == 2, "two of them come")
	await until(func() -> bool: return suds._crabs.all(func(p: SmallCrabs.Pal) -> bool: return p.path.is_empty() and p.pose == "peer"), "and are there")
	var tiles: Array = suds._crabs.map(func(p: SmallCrabs.Pal) -> Vector2i: return p.tile)
	check(main.walker.tile not in tiles and Sim.tile_of(tub()) not in tiles and tiles[0] != tiles[1], "each in a place of its own: %s" % [tiles])
	suds._swirl(0.4, 1.0)
	await until(func() -> bool: return not suds._stray.is_empty() and suds._stray.t > 0.5, "a bubble gets away")
	await picture("washing_crabs")
	await until(func() -> bool: return suds.popped > 0, "and one of them has it")
	var came: Array = suds._crabs.duplicate()
	main.pastimes.leave()
	await wait(5.0)
	check(suds._crabs.is_empty() and came.all(func(p: SmallCrabs.Pal) -> bool: return p.pose != "peer" or p.wait < 20.0), "afterwards they go about their day")
	# Alone, it is only washing.
	sim.crabs.data.mine.clear()
	await open_home(sim.state)
	main.wash_day.go(tub(), [int(Wardrobe.items(sim)[0].uid)])
	await until(func() -> bool: return main.pastimes.now == main.pastimes.named("suds"), "it begins without them")
	await wait(1.0)
	check(main.pastimes.named("suds")._crabs.is_empty(), "and nobody comes")
	main.pastimes.leave()


## A small crab at home with a bow on: [its key, the bow].
func dressed_crab() -> Array:
	sim.crabs.data.waiting["long_sand"] = {"kind": "pebble", "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
	sim.crabs.bring_home("long_sand", main.clock.now())
	main.crabs._show_home()
	await wait(1.0)
	var who := "crab:%d" % int(main.crabs.at_home.pals[0].c.uid)
	var bow := add("bow")
	Wardrobe.lend_to(sim, int(bow.uid), who)
	return [who, bow]


func case_whose_it_is() -> void:
	await set_up()
	var now: float = main.clock.now()
	var got: Array = await dressed_crab()
	var who: String = got[0]
	var bow: Dictionary = got[1]
	Laundry.undress(sim, [int(bow.uid)])
	check(bow.at == "basket" and not bow.has("who") and bow.get("whose") == who, "off for the wash, it is still somebody's")
	Wardrobe.put_up(sim, int(bow.uid), int(line().uid), 0, now)
	Wardrobe.ensure(sim, now)
	check(bow.get("whose") == who and bow.at == "line", "also when the home is opened again")
	check(Friends.clothes_out(sim.state).all(func(i: Dictionary) -> bool: return not i.has("whose")), "friends on a visit aren't told")
	Wardrobe.wear(sim, int(bow.uid), now)
	check(not bow.has("whose"), "worn by the player, it is nobody else's")
	bow.whose = who
	Wardrobe.lend_to(sim, int(bow.uid), "named:norris")
	check(not bow.has("whose") and bow.who == "named:norris", "nor on somebody else")
	Wardrobe.take_off(sim, int(bow.uid))
	bow.whose = "crab:987654"
	Wardrobe.ensure(sim, now)
	check(not bow.has("whose") and bow.at == "basket", "and nobody's once they no longer live here")
	bow.whose = 4
	var said := PackedStringArray()
	Laundry.mend(bow, said)
	check(not bow.has("whose") and said.size() == 1, "nonsense is left out")


func case_given_back() -> void:
	await set_up()
	var got: Array = await dressed_crab()
	var bow: Dictionary = got[1]
	main.dressing.drop_garment(int(bow.uid), Vector2.INF, Vector2.INF)
	check(bow.at == "friend", "let go over nothing, it stays on them")
	var at := on_screen(main.home.things[int(tub().uid)].global_position + Vector3(0, 0.5, 0))
	main.crabs.at_home.visible = false  # Whoever walks past the bucket just now would get it.
	for p: SmallCrabs.Pal in main.crabs.at_home.pals:
		p.node.visible = false
	main.dressing.drop_garment(int(bow.uid), at, at)
	await until(func() -> bool: return main.pastimes.now == main.pastimes.named("suds"), "let go over the bucket, it is washed")
	check(bow.at == "basket" and bow.get("whose") == got[0], "and off")
	main.crabs.at_home.visible = true
	main.pastimes.leave()
	await wait(0.5)
	Laundry.wash(sim, [int(bow.uid)], main.clock.now(), "pigface")
	Wardrobe.put_up(sim, int(bow.uid), int(line().uid), 0, main.clock.now())
	Laundry.dry(sim, main.clock.now() + 9000.0, 1.0)
	main.home.refresh()
	main.dressing.touch_line(line(), on_screen(main.home.things[int(line().uid)].global_transform * (ObjectModels.peg(0) - Vector3(0, 0.32, 0))))
	check(bow.at == "line", "a touch only shows what can be done")
	check(main.arrange._ask.offers[0][0] == "return", "giving it back comes first")
	await touch_button("return")
	await until(func() -> bool: return bow.at == "friend", "it goes back on")
	check(bow.who == got[0] and not bow.has("whose") and bow.get("scent") == "pigface", "on the one it belongs to, and it still smells nice")


func case_washed_from_their_page() -> void:
	await set_up()
	var got: Array = await dressed_crab()
	main.dressing.dress_up(got[0])
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "their clothes are laid out")
	var washes: Array = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "wash")
	check(washes.size() == 1, "with a way to wash them: %s" % [main.hud.cloth.things])
	if washes.is_empty():
		return
	main.dressing.act_for(washes[0])
	await until(func() -> bool: return main.pastimes.now == main.pastimes.named("suds"), "which begins it")
	check(got[1].at == "basket" and got[1].get("whose") == got[0], "with what they had on")
	main.pastimes.leave()
	await wait(0.5)
	main.dressing.dress_up(got[0])
	await wait(0.5)
	check(not main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "wash"), "nothing on, nothing to wash")
	main.hud.close()


## Nell and Olive have a word for washing on the line, while there is some.
func case_somebody_notices() -> void:
	await set_up()
	var about := [{"hung": 1}]
	check(not Deeds.met(sim, about) and Deeds.fault(sim.content, about) == "" and not Deeds.is_lasting(about), "an empty line is nothing to talk about")
	Wardrobe.put_up(sim, int(add("scarf").uid), int(line().uid), 0, main.clock.now())
	check(Deeds.met(sim, about) and not Deeds.met(sim, [{"hung": 3}]), "one thing on it is, and is only one")
	var says_so := func(line_: Dictionary) -> bool: return line_.get("after", []).any(func(w: Dictionary) -> bool: return w.has("hung"))
	for who: Array in [["nell", "home"], ["olive", "beach"], ["olive", "aboard"]]:
		sim.state.people[who[0]] = {"talks": 9}
		var heard := []
		for i in 60:
			var line_: Dictionary = Folk._line_for(sim, who[0], [who[1]])
			if line_.is_empty():
				break
			heard.append(says_so.call(line_))
			Folk._say(sim, Folk._name(who[0], line_))
		check(heard.count(true) == 1, "%s says so once in a while (%s)" % who)
	Wardrobe.take_off(sim, int(Wardrobe.on_line(sim, int(line().uid))[0].uid))
	Folk.of(sim).today.clear()
	Folk.of(sim).said.clear()
	check(not says_so.call(Folk._line_for(sim, "nell", ["home"])), "and not of an empty one")


func thing(id: String) -> Dictionary:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0]


func drawn_as(id: String) -> String:
	return main.home.drawn(thing(id))


## Off the bed, through the water, up on the line, and back with the sun in it.
func case_a_quilt() -> void:
	await set_up([["bed", 0, 3]])
	var bed := thing("bed")
	bed.skin = "pigface"
	main.hands.keep_warm(int(bed.uid))
	await touch_button("strip")
	await until(func() -> bool: return main.pastimes.now == main.pastimes.named("suds"), "the quilt goes to the water")
	var quilt := Linen.off(sim, bed)
	check(quilt.get("dye") == "pigface" and drawn_as("bed") == "bed~bare", "in the colour of its bed, which is bare now")
	await wait(1.5)
	await swirl()
	check(Laundry.is_wet(quilt), "it is wet")
	main.pastimes.leave()
	await wait(0.3)
	main.dressing.touch_line(line(), on_screen(main.home.things[int(line().uid)].global_transform * (ObjectModels.peg(0) - Vector3(0, 0.32, 0))))
	await until(func() -> bool: return quilt.at == "line", "a touch hangs it up")
	check(not Wardrobe.wear(sim, int(quilt.uid), 0.0) and not Wardrobe.lend_to(sim, int(quilt.uid), "crab:1") and not Wardrobe.lend(sim, int(quilt.uid), 1) and not Wardrobe.dye(sim, int(quilt.uid), "sea_daisy"), "nobody wears a quilt")
	Laundry.dry(sim, main.clock.now() + 50.0, 9.0)
	check(quilt.get("aired") == true and quilt.at == "line", "dry, it waits on the line")
	main.dressing.ask_hung(line(), int(quilt.peg))
	await wait(0.8)
	check(not main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind in ["wear", "down"]), "it can't be worn")
	await touch_button("make")
	await until(func() -> bool: return Linen.off(sim, bed).is_empty(), "it goes back")
	check(drawn_as("bed") == "bed" and Wardrobe.items(sim).is_empty(), "on its bed")
	sim.state.kitchen.hot_until_utc = null
	main.wash_day.enjoy(bed)
	check(Kitchen.is_hot(sim, main.clock.now()) and Linen.enjoy(sim, bed) == "", "and it is warm to lie in, once")
	# Off again, and back without washing.
	main.hands.keep_warm(int(bed.uid))
	Linen.take(sim, bed, main.clock.now())
	main.home.refresh()
	check(Laundry.to_wash(sim).size() == 1, "whatever is off a bed goes in the next wash")
	await touch_button("make")
	await until(func() -> bool: return Linen.off(sim, bed).is_empty(), "it can go back as it is")


## A towel is wet after a bath, and is back over the side in the end, whoever forgets it.
func case_a_towel() -> void:
	await set_up([["bath_tub", 0, 3]])
	var bath := thing("bath_tub")
	main.wash_day.out_of_bath(int(bath.uid))
	var towel := Linen.off(sim, bath)
	check(Laundry.is_wet(towel) and towel.at == "basket" and drawn_as("bath_tub") == "bath_tub~bare", "the towel is wet, and not on the bath")
	check(Laundry.to_wash(sim).is_empty(), "it wants no washing")
	main.wash_day.out_of_bath(int(bath.uid))
	check(Wardrobe.items(sim).size() == 1, "there is only the one")
	Laundry.dry(sim, main.clock.now() + 5000.0, 1.0)
	check(Linen.off(sim, bath).is_empty() and Wardrobe.items(sim).is_empty(), "dry, it is back by itself")


func case_linen_kept() -> void:
	await set_up([["picnic_blanket", 0, 3]])
	var rug := thing("picnic_blanket")
	var cloth := Linen.take(sim, rug, main.clock.now())
	Wardrobe.put_up(sim, int(cloth.uid), int(line().uid), 1, main.clock.now())
	Wardrobe.ensure(sim, main.clock.now())
	check(cloth.at == "line" and Wardrobe.about(cloth.id).slot == Linen.SLOT, "a cloth on the line is kept")
	check(Friends.clothes_out(sim.state).size() == 1 and not Friends.clothes_out(sim.state)[0].has("of"), "friends see it there")
	cloth.at = "worn"  # As an older build may have done with something it didn't know.
	Wardrobe.ensure(sim, main.clock.now())
	check(cloth.at == "basket", "nobody has it on")
	sim.state.home.items.erase(rug)
	Linen.tidy(sim)
	main.home.refresh()
	check(Wardrobe.items(sim).is_empty(), "without its thing there is none")
