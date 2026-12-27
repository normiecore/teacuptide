extends "res://tests/walls_test.gd"
## Three stems on a hook indoors: what a bunch does in its room, by touch and by the rules. See core/bunches.gd.


func play() -> void:
	for id: String in Holds.STEMS:
		check(Bunches.sort_of(id) != "", "%s goes into some kind of bunch" % id)
	for kind: String in Bunches.KINDS:
		for id: String in Bunches.KINDS[kind]:
			check(id in Holds.STEMS and sim.content.plants.has(id), "%s has a stem" % id)
	outside()
	sim.state.home.items = []
	draw_house()
	main.light_override = "day"
	await wait(0.5)
	var hook := await hang(Bunches.ID, WALL, 0)
	var set_: Node = main.furniture.sets.kitchen
	sim.state.bag.gifts = {}
	main.walker.tile = Vector2i(2, 3)
	main.person.position = main.home.tile_middle(Vector2i(2, 3))
	await recentre()
	await tap_it(hook)
	await until(func() -> bool: return main.hud.toast_text() == set_.line("hook_none"), "with nothing to hang it says so: " + main.hud.toast_text())
	sim.state.bag.gifts = {"sea_daisy": 2, "coast_rosemary": 4, "silver_grass": 3, "moonflower": 3, "taro": 2}
	await tap_it(hook)
	await until(func() -> bool: return main.hud.cloth.open, "then the stems are laid out")
	check(main.hud.cloth.things.all(func(t: Dictionary) -> bool: return t.id != "taro"), "and nothing without one")
	for id: String in ["sea_daisy", "sea_daisy"]:
		main.furniture.act(main.satchel.mode, {"kind": "gift", "id": id})
	check(Bunches.does(hook) == "" and main.hud.cloth.open, "two stems are no bunch yet")
	main.furniture.act(main.satchel.mode, {"kind": "gift", "id": "coast_rosemary"})
	check(Bunches.does(hook) == "day" and not main.hud.cloth.open, "two of three decide it")
	check(main.hud.toast_text() == set_.line("bunch_day"), "it is told: " + main.hud.toast_text())
	check(not set_.takes(hook, "gift", "coast_rosemary"), "a fourth doesn't go in")
	await wait(2.5)
	check(_round_it(hook).size() == 1 and _round_it(hook)[0] == "day", "butterflies come")
	main.light_override = "night"
	await wait(2.5)
	check(_round_it(hook).is_empty(), "and go after dark")
	fill(hook, ["moonflower", "moonflower", "moonflower"])
	await wait(2.5)
	check(_round_it(hook) == ["night"], "when moths come to moonflowers")
	main.light_override = "day"
	fill(hook, ["coast_rosemary", "silver_grass", "sea_daisy"])
	check(Bunches.is_whole(hook) and Bunches.does(hook) == "", "three kinds are only pretty")
	fill(hook, ["coast_rosemary", "coast_rosemary", "silver_grass"])
	sim.state.kitchen.hot_until_utc = null
	main.walker.tile = Vector2i(2, 2)
	await wait(2.5)
	check(Kitchen.is_hot(sim, main.clock.now()), "whoever is in a room with herbs is warm")
	fill(hook, ["silver_grass", "silver_grass", "silver_grass"])
	var room := Inner.part_round(sim, Vector2i(2, 2))
	check(Bunches.has_in(sim, room, "soft") and not Bunches.has(sim, Vector2i(6, 6), "soft"), "soft leaves count in their own room, and nowhere else")
	check(Cosy.most("", true) == Cosy.MOST + 1 and Cosy.stay("day", 0.5, true) > Cosy.stay("day", 0.5), "one more animal comes, and stays longer")
	var home := SaveFile.decode(SaveFile.encode(sim.state))
	check(Mend.home(home, sim.content, GameClock.time()).is_empty(), "nothing in it wants mending")
	var had := int(sim.state.bag.gifts.get("silver_grass", 0))
	set_.take_off(hook, 1)
	check(int(sim.state.bag.gifts.get("silver_grass", 0)) == had + 1 and Bunches.does(hook) == "", "a stem comes down again, and the bunch is none")


func fill(hook: Dictionary, ids: Array) -> void:
	hook.look = {"on": ids.map(func(id: String) -> Dictionary: return {"kind": "gift", "id": id, "t": main.clock.now()})}
	main.home.refresh()


func _round_it(hook: Dictionary) -> Array:
	var all: Dictionary = main.furniture.sets.kitchen._bunches._round
	return [all[int(hook.uid)][0]] if all.has(int(hook.uid)) else []
