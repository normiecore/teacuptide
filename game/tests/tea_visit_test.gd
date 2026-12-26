extends "res://tests/together_test.gd"
## Tea at a friend's table: the host pours, every phone shows it, a guest sits down with a cup, and the others see them drink.
##   scripts/test.py tea_visit

const Hostile := preload("res://tests/hard_hostile_test.gd")

var ears := Hostile.Ears.new()  ## A mistake in the game's own code is a failure here.
var table := 0


func _initialize() -> void:
	OS.add_logger(ears)
	await set_up(["ann", "ben", "cat"])
	await play([arrive, pours, drinks, more, host_drinks, rubbish, cleared, late, leaving])
	check(ears.mistakes.is_empty(), "the code makes no mistakes: %s" % [ears.mistakes.slice(0, 3)])
	finish("Tea on a visit test")


func tea(who: String) -> TeaTable:
	return phones[who].main.tea


func arrive() -> void:
	var sim: Sim = phones.ann.sim
	for item: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != "lantern"):
		sim.put_away(item)
	sim.state.bag.stored_items.append_array([{"id": "dining_table", "from_place": "long_sand", "skin": null, "look": {"tea": {"id": "tea_tray", "from_place": "long_sand", "skin": null}}}])
	var at: Dictionary = sim.place_stored("dining_table", Vector2i(2, 2), 0, 0.0)
	table = int(at.get("uid", 0))
	check(table > 0, "the table stands")
	for side: Array in [[Vector2i(3, 3), 2], [Vector2i(2, 1), 0]]:
		sim.state.bag.stored_items.append({"id": "dining_chair", "from_place": "long_sand", "skin": null})
		check(not sim.place_stored("dining_chair", side[0], side[1], 0.0).is_empty(), "and a chair")
	phones.ann.main.home.refresh()
	await gather(["ben"])


func pours() -> void:
	phones.ann.main.furniture.sets.kitchen.pour_blend(phones.ann.sim.by_uid(table), [])
	phones.ann.main.tea.clear()
	phones.ann.sim.state.bag.gifts.ginger = 3
	phones.ann.main.furniture.sets.kitchen.pour_blend(phones.ann.sim.by_uid(table), [{"id": "ginger", "dry": false}])
	await until(func() -> bool: return tea("ben").is_on(away("ben").sim.by_uid(table)), "Ben sees Ann's tea poured")
	check(tea("ben").blend() == "ginger" and tea("ben").color() == tea("ann").color(), "the same tea")
	await until(func() -> bool: return not tea("ben").is_pouring() and not tea("ann").is_pouring(), "every cup is full")
	phones.ann.main.tea_guests.ask()
	check(phones.ann.main.tea_guests.guests.is_empty() and "company already" in phones.ann.main.hud.toast_text(), "the chairs are for friends now: " + phones.ann.main.hud.toast_text())
	await picture("ben", "tea")


func drinks() -> void:
	phones.ben.sim.state.kitchen.hot_until_utc = null
	await tap_thing("ben", table)
	await until(func() -> bool: return phones.ben.main.person.action == "sit", "Ben sits down")
	await until(func() -> bool: return phones.ben.main.person.sipping, "and drinks")
	await until(func() -> bool: return company("ann").people.ben.person.sipping, "Ann sees him")
	await picture("ann", "sip")
	check(phones.ben.sim.state.kitchen.hot_until_utc != null, "it warms him")
	check("Ginger tea" in phones.ben.main.hud.toast_text(), "he reads what it is: " + phones.ben.main.hud.toast_text())
	await until(func() -> bool: return not phones.ben.main.person.sipping and not company("ann").people.ben.person.sipping, "the cup is down again")
	var place: int = phones.ben.main.together.tea._my_place(away("ben").sim.by_uid(table))
	check(place >= 0 and tea("ann")._cups[place].full == 0.75 and tea("ben")._cups[place].full == 0.75, "with less in it on both phones")
	check(tea("ann")._cups[place].node.visible and tea("ben")._cups[place].node.visible, "and stands there")


func more() -> void:
	var ben: TeaTogether = phones.ben.main.together.tea
	var place: int = ben._my_place(away("ben").sim.by_uid(table))
	for i in 3:
		check(ben.use(away("ben").sim.by_uid(table)), "another sip")
		await until(func() -> bool: return not ben._up.has("me"), "is drunk")
	await until(func() -> bool: return not tea("ann").is_left(place), "his cup is empty on Ann's phone")
	ben.use(away("ben").sim.by_uid(table))
	await until(func() -> bool: return tea("ann").is_left(place) and tea("ben").is_left(place), "and the pot comes round again on both")


func host_drinks() -> void:
	var ann: Node = phones.ann.main
	var dining: Object = ann.furniture.sets.dining
	await until(func() -> bool: return not tea("ann").is_pouring(), "the pot is down")
	var place: int = dining.place_for_tea(ann.sim.by_uid(table))
	dining.drink_at(ann.sim.by_uid(table), place)
	await until(func() -> bool: return company("ben").people.ann.person.sipping, "Ben sees Ann drink")
	await until(func() -> bool: return not company("ben").people.ann.person.sipping, "and put it down")
	await picture("ben", "both")


func rubbish() -> void:
	for value: Variant in [1, 99999, -1, "3", null, [], {}, [3], INF, NAN, 1e300, true, [[1, 2]], [["ginger", "x"], ["RUDE", true]]]:
		for who: String in ["ann", "ben"]:
			var other := "ben" if who == "ann" else "ann"
			for what: String in ["sip", "more", "tea"]:
				if what == "tea" and who == "ben":
					continue
				phones[who].main.together.party._paces.clear()
				phones[who].main.together._told(other, what, {"u": value, "n": value, "in": value, "l": value, "c": value, "p": value})
		check(TeaTogether.tidy({"u": 5, "l": value}).leaves.size() <= 1, "nothing odd is tea")
	await wait(3.0)


func cleared() -> void:
	tea("ann").clear()
	await until(func() -> bool: return tea("ben").table().is_empty(), "when Ann clears the table, Ben's is clear")


func late() -> void:
	phones.ann.main.furniture.sets.kitchen.pour_blend(phones.ann.sim.by_uid(table), [{"id": "ginger", "dry": false}], true)
	phones.cat.main.together.visit(phones.ann.main.together.door.code)
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.VISITING, "Cat comes later", 40.0)
	await until(func() -> bool: return tea("cat").is_on(away("cat").sim.by_uid(table)), "and there is tea")
	check(tea("cat").is_cold() and tea("ben").is_cold(), "a cold one")


func leaving() -> void:
	phones.cat.main.together.go_home()
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.HOME, "Cat goes home", 40.0)
	await wait(1.0)
	check(tea("cat").table().is_empty() and phones.cat.main.person._bowl == null, "without the tea")
	check(tea("ann").table().size() > 0, "Ann still has hers")
