extends "res://tests/home_base.gd"
## Blends tea by touch alone: fresh, dried from the rack, two things, taking one out again, pouring, and keeping one.


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["first", "dried", "keeping", "on_a_table", "cold_and_dyes"]:
		await call(part)


func cloth() -> Cloth:
	return main.hud.cloth


func cup() -> bool:
	return main.person._bowl != null


func open_tray() -> void:
	await tap_thing("tea_tray", Vector3(-0.12, 0.42, 0))
	await until(func() -> bool: return cloth().open and cloth().out > 0.95, "the things to put in are laid out")


func in_pot() -> int:
	return cloth().brew.holds.size()


## Which of the things for tea is lit up.
func lit() -> Array:
	return cloth().things.filter(func(t: Dictionary) -> bool: return t.get("in", false)).map(func(t: Dictionary) -> String: return t.kind + ":" + t.id)


func pour_it() -> void:
	await tap_act()
	await until(cup, "it is poured")
	check(not cloth().open, "and the tray goes away")
	await until(func() -> bool: return not cup(), "and drunk")


func gifts() -> Dictionary:
	return {"ginger": 3, "lilly_pilly": 3, "coast_rosemary": 2, "sea_spinach": 2, "taro": 2, "beach_glory": 2}


func first() -> void:
	put("tea_tray", Vector2i(2, 2))
	sim.state.bag.gifts = gifts()
	await open_tray()
	var brew := cloth().brew
	check(brew.on and brew.called == "Hot water" and brew.room == 1, "an empty pot is hot water, with room for one")
	check(brew.next == "One more kind of tea and two things fit", "it says what opens: %s" % brew.next)
	check(cloth().act.says == "Pour hot water", "hot water can be poured as it is")
	check(not cloth().things.any(func(t: Dictionary) -> bool: return t.id == "beach_glory"), "only what belongs in tea is there")
	var water := brew.color
	await tap_on_cloth("tea", "ginger")
	check(in_pot() == 1 and brew.called == "Ginger tea" and brew.color != water and lit() == ["tea:ginger"], "ginger colours it")
	check(cloth().act.says == "Pour", "and can be poured")
	await tap_on_cloth("tea", "lilly_pilly")
	check(in_pot() == 1 and main.hud.toast_text().begins_with("The pot takes one thing"), "a second doesn't fit yet, and it says why")
	check(sim.state.bag.gifts == gifts(), "nothing has been used up")
	await tap_at(cloth().middle_of_brew(0))
	check(in_pot() == 0 and brew.color == water, "a touch on it in the pot takes it out")
	await tap_on_cloth("tea", "ginger")
	await tap_on_cloth("tea", "ginger")
	check(in_pot() == 0, "so does touching it again below")
	await tap_on_cloth("tea", "ginger")
	await close_cloth()
	check(sim.state.bag.gifts == gifts() and not cup(), "closing it changes nothing")
	await open_tray()
	check(in_pot() == 0, "and the pot is empty the next time")
	await tap_on_cloth("tea", "ginger")
	await tap_act()
	await until(cup, "poured")
	await until(func() -> bool: return main.hud.toast_text().begins_with("Ginger tea."), "ginger by itself says what it always did")
	check(int(sim.state.bag.gifts.ginger) == 2, "one is used up")
	await until(func() -> bool: return not cup(), "drunk")
	await until(func() -> bool: return "Two things fit" in main.hud.toast_text(), "and it says that two fit now")
	check(Tea.of(sim).told.has("two"), "once")
	await wait(5.0)
	await open_tray()
	check(cloth().brew.room == 2 and cloth().brew.next == "Three more kinds of tea and three things fit", "with room for two: %s" % cloth().brew.next)
	await tap_on_cloth("tea", "ginger")
	await tap_on_cloth("tea", "lilly_pilly")
	check(in_pot() == 2 and cloth().brew.called == "Berry and ginger tea" or cloth().brew.called == "Ginger and berry tea", "two make a blend: %s" % cloth().brew.called)
	await tap_on_cloth("tea", "taro")
	check(in_pot() == 2 and main.hud.toast_text().begins_with("Two things fit"), "a third doesn't fit yet")
	await tap_at(cloth().middle_of_brew(0))
	check(in_pot() == 1 and cloth().brew.called == "Berry tea", "the first comes out, and the other stays")
	await tap_on_cloth("tea", "coast_rosemary")
	await pour_it()
	check(int(sim.state.bag.gifts.lilly_pilly) == 2 and int(sim.state.bag.gifts.coast_rosemary) == 1 and int(sim.state.bag.gifts.ginger) == 2, "both are used up, and what came out isn't")
	check(int(Tea.of(sim).n) == 2, "two kinds so far")


func dried() -> void:
	sim.state.home.items = []
	put("tea_tray", Vector2i(2, 2))
	var rack := put("drying_rack", Vector2i(4, 2))
	sim.state.tea = {"n": 1, "blends": {"ginger": 1.0}, "kept": [], "told": {"two": true}}
	sim.state.bag.gifts = {"ginger": 3, "coast_rosemary": 3, "lilly_pilly": 1}  # One of each goes up on the rack.
	var now: float = main.clock.now()
	Holds.put(sim, rack, "gift", "ginger", now - 200000.0)
	Holds.put(sim, rack, "gift", "coast_rosemary", now)
	main.home.refresh()
	await open_tray()
	check(cloth().things.filter(func(t: Dictionary) -> bool: return t.kind == "dried").map(func(t: Dictionary) -> String: return t.id) == ["ginger"], "only what has dried is there as dried")
	check(cloth().things[0].kind == "tea" and cloth().things[-1].kind == "dried" and cloth().things[-1].under == "dried, 1", "picked ones first, and it says which are dried")
	await tap_on_cloth("tea", "ginger")
	var fresh := cloth().brew.color
	await tap_on_cloth("dried", "ginger")
	check(in_pot() == 1 and lit() == ["dried:ginger"] and cloth().brew.color.v < fresh.v, "the dried one takes its place, and is deeper")
	await tap_on_cloth("tea", "coast_rosemary")
	check(cloth().brew.called == "Headland tea", "it has a name of its own")
	await picture("tea_page")
	check(Holds.count(thing("drying_rack")) == 2, "it still hangs there")
	await pour_it()
	check(Holds.count(thing("drying_rack")) == 1 and int(sim.state.bag.gifts.ginger) == 2 and int(sim.state.bag.gifts.coast_rosemary) == 1, "now it has gone from the rack, and the picked one from the satchel")


func keeping() -> void:
	sim.state.home.items = []
	put("tea_tray", Vector2i(2, 2))
	sim.state.bag.gifts = {"ginger": 2, "coast_rosemary": 2, "lilly_pilly": 3}
	sim.state.tea = {"n": 7, "blends": {}, "kept": [], "told": {"two": true, "three": true}}
	await open_tray()
	check(cloth().brew.room == 3 and cloth().brew.next == "One more kind of tea and you can keep some", "keeping comes next: %s" % cloth().brew.next)
	await tap_on_cloth("tea", "ginger")
	await tap_on_cloth("tea", "coast_rosemary")
	check(not cloth().more.has("keep"), "not yet")
	await pour_it()
	await until(func() -> bool: return "touch Keep" in main.hud.toast_text(), "it says that some can be kept")
	await wait(5.0)
	await open_tray()
	check(cloth().brew.next == "Six more kinds of tea and you can pour it cold", "then cold tea: %s" % cloth().brew.next)
	check(not cloth().more.has("cold"), "which isn't there yet")
	await tap_on_cloth("tea", "ginger")
	check(not cloth().more.has("keep"), "ginger by itself hasn't been poured since")
	await tap_on_cloth("tea", "coast_rosemary")
	check(cloth().more.get("keep") == "Keep", "one that has been poured can be kept")
	await tap_at(cloth().position + cloth().more_box("keep").get_center())
	check(Tea.of(sim).kept == ["coast_rosemary+ginger"] and cloth().things[0].kind == "kept" and cloth().things[0].name == "Headland tea", "kept, it lies first")
	check(cloth().more.get("keep") == "Let go", "and can be let go")
	await tap_at(cloth().middle_of_brew(0))
	await tap_at(cloth().middle_of_brew(0))
	check(in_pot() == 0, "out again")
	cloth().slide = 0.0
	await tap_on_cloth("kept", "coast_rosemary+ginger")
	check(in_pot() == 2 and cloth().brew.called == "Headland tea", "one touch puts it all back in")
	await picture("tea_kept")
	await pour_it()
	check(int(sim.state.bag.gifts.get("ginger", 0)) == 0, "the last ginger")
	await wait(2.0)
	await open_tray()
	check(cloth().things[0].get("short") == "rosemary and ginger" or cloth().things[0].get("short") == "ginger and rosemary", "what is missing: %s" % cloth().things[0].get("short"))
	await tap_on_cloth("kept", "coast_rosemary+ginger")
	check(in_pot() == 0 and "still needs" in main.hud.toast_text(), "which it says when it is touched")
	await close_cloth()


## A pot on a table opens the same page. Where there are cups on the table, those are filled.
func on_a_table() -> void:
	sim.state.home.items = []
	var table := put("dining_table", Vector2i(2, 2))
	sim.state.bag.gifts = {"ginger": 2}
	main.furniture.sets.kitchen.open_pot(table)
	await until(func() -> bool: return cloth().open and cloth().out > 0.95, "the page opens at a table")
	await tap_on_cloth("tea", "ginger")
	await tap_act()
	check(int(sim.state.bag.gifts.ginger) == 1 and not cloth().open, "and pours")
	await wait(6.0)


## Late things: a cold one, and its leaves in the sewing basket for dyeing what the player has on.
func cold_and_dyes() -> void:
	sim.state.home.items = []
	put("tea_tray", Vector2i(2, 2))
	sim.state.bag.gifts = {"ginger": 1}
	sim.state.tea = {"n": 21, "blends": {}, "kept": [], "told": {"two": true, "three": true, "keep": true, "cold": true}}
	await open_tray()
	check(cloth().more.is_empty(), "nothing to pour cold in an empty pot")
	await tap_on_cloth("tea", "ginger")
	await tap_at(cloth().position + cloth().more_box("cold").get_center())
	check(cloth().brew.called == "Cold ginger tea" and cloth().more.cold == "Hot", "one touch makes it cold, and the next would make it hot")
	await picture("tea_cold")
	sim.state.kitchen.hot_until_utc = null
	await pour_it()
	check(Kitchen.does(sim, "greens", main.clock.now()) and sim.state.kitchen.hot_until_utc == null, "it cools")
	await until(func() -> bool: return "sewing basket" in main.hud.toast_text(), "it says what the leaves are good for")
	var mine: Dictionary = Wardrobe.find(sim, "scarf", main.clock.now())
	Wardrobe.wear(sim, int(mine.uid), main.clock.now())
	main.dressing.refresh()
	main.satchel.mode = "sewing"
	main.satchel.fill()
	main.hud.cloth.open = true
	await until(func() -> bool: return cloth().out > 0.95, "the basket is open")
	var i := cloth().things.find_custom(func(t: Dictionary) -> bool: return t.kind == "dye" and t.id == Tea.WET + "ginger")
	check(i >= 0, "the leaves lie in it")
	if i < 0:
		return
	await picture("tea_leaves")
	check(int(sim.state.bag.gifts.get("ginger", 0)) == 0, "no ginger in the satchel")
	var on: Vector2 = on_screen(main.person.global_transform * Vector3(0, 0.95, 0))
	check(main.dressing.drop_dye(Tea.WET + "ginger", on) and mine.dye == "ginger" and Tea.wet(sim).is_empty(), "let go over the scarf they colour it")
	main.dressing._undye(int(mine.uid), null, "ginger", Tea.WET + "ginger")
	check(mine.dye == null and Tea.wet(sim) == ["ginger"], "and undone they are back")
