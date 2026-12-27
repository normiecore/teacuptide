extends "res://tests/faults_animals_test.gd"
## Washing day: marks, the wash, the line, rain, the rail, a flower in the water, and a home that kept nonsense.
##   scripts/test.py laundry


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1 or OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["marks", "drying", "rain", "odd_saves", "round_by_hand", "a_flower", "the_rail", "a_bath", "taking_in", "nothing_to_tell"]))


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
	check(dress.at == "basket" and shirt.at == "worn", "the dress is off, and the clean shirt on")
	await wait(1.5)
	await swirl()
	check(main.pastimes.named("suds").clean and not dress.has("marks") and Laundry.is_wet(dress), "clean and wet")
	await wait(1.2)
	check(main.pastimes._step.get("say") == main.words.what_next.suds.hang, "what comes next is on show")
	main.pastimes._step.do.call()
	await until(func() -> bool: return dress.at == "line", "it hangs on the line")
	check(int(dress.line_uid) == int(line().uid) and main.mode == main.Mode.HOME, "in the garden")
	# Left half way, nothing is lost.
	Laundry.mark(sim, "sand")
	main.wash_day.go(tub())
	await until(func() -> bool: return main.pastimes.now == main.pastimes.named("suds"), "it begins again")
	main.pastimes.leave()
	await wait(0.3)
	check(shirt.at == "basket" and shirt.get("marks") == "sand" and Wardrobe.items(sim).size() == 2, "left half way, it is as it was")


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


func case_a_bath() -> void:
	await set_up()
	var dress := add("sun_dress", true)
	Laundry.mark(sim, "earth")
	main.wash_day.bathing()
	check(dress.at == "basket" and dress.get("marks") == "earth" and Wardrobe.worn(sim).is_empty(), "what is marked waits for the wash")
	check(int(dress.uid) in Laundry.to_wash(sim), "and goes in next")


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
