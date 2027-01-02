extends "res://tests/faults.gd"
## Finding out about a material: its card from every price that can be touched, what there is none of among the materials in
## the satchel, and the looking glass over it all.
##   scripts/test.py find_out        scripts/test.py find_out with a folder after -- takes pictures


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func _home(materials := {}, items := [], more := {}) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Taro", "place": "river_mouth", "next_place": "long_sand", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9, "gifts": 2}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content).filter(func(step: String) -> bool: return not step.begins_with("used:") and step not in ["made:planks", "made:bricks", "made:rope", "planks_used", Arranging.READY])
	s.places = {"river_mouth": {"refills_utc": now + 7200.0, "visits": 2, "spots": []}, "long_sand": {"refills_utc": now + 7200.0, "visits": 2, "spots": []}}
	s.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}.merged(materials, true)
	s.bag.material_sources = {}
	for kind: String in materials:
		s.bag.material_sources[kind] = "long_sand"
	s.bag.merge({"seeds": {}, "gifts": {}, "stored_items": []}, true)
	s.bag.merge(more, true)
	s.home.items = []
	s.home.plants = []
	await open_home(s)
	for i in items.size():
		sim.state.home.items.append({"uid": sim._uid(), "id": items[i], "tile": [1 + i * 3, 2], "turn": 0, "placed_utc": GameClock.time(), "skin": null})
	main.home.refresh()
	await wait(1.0)


func _said() -> String:
	return " ".join(main.hud._sheet.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)) if main.hud._sheet else ""


func _press(says: String) -> bool:
	for b: Button in main.hud._sheet.find_children("*", "Button", true, false) if main.hud._sheet else []:
		if b.text == says and b.is_visible_in_tree():
			await tap_at(b.get_global_rect().get_center())
			await wait(0.6)
			return true
	return false


func _name_on_card(kind: String) -> bool:
	return main.hud._sheet != null and main.words.home.stuff[kind] in _said()


func _find(id: String) -> int:
	return main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == id)


func _touch_price(i: int) -> void:
	var cloth: Cloth = main.hud.cloth
	cloth.slide = clampf((i - 1) * Cloth.each(), 0.0, cloth.widest())
	await wait(0.3)
	var at := cloth.middle_of(i) + Vector2(0, (Cloth.LOW if cloth.spread else Cloth.PICTURE) * 0.5 - 1.0 + 25.5 * Paper.text)
	check(not cloth.price_at(at).is_empty(), "there is a price to touch at %s" % at)
	await tap_at(at)
	await wait(0.8)


func spot(uid: int) -> Vector2:
	var at := func() -> Vector2: return on_screen(main.home.things[uid].global_position + Vector3(0, 0.15, 0))
	await bring(at)
	for r in 10:
		for i in 12:
			var p: Vector2 = at.call() + Vector2.from_angle(i * TAU / 12.0) * r * 7.0
			if in_view(p) and int(main.hands.thing_at(p).get("uid", -1)) == uid:
				return p
	check(false, "the %s can be touched" % sim.by_uid(uid).id)
	return at.call()


func case_how_many_there_are() -> void:
	await _home({"clay": 1})
	var said: Dictionary = main.words.cards.have
	check(Names.card(sim, main.words, "clay", main.where_from, 2).have == said.of.format({"n": 1, "need": 2}), "one of the two it takes")
	check(Names.card(sim, main.words, "clay", main.where_from).have == said.some.format({"n": 1}), "or only how many")
	check(Names.card(sim, main.words, "copper", main.where_from).have == said.none, "or none")


func case_a_price_in_the_satchel() -> void:
	await _home({"driftwood": 1})
	Patterns.learn(sim, "workbench", main.clock.now())
	main.satchel.pocket = "craft"
	main.satchel.open("making", "workbench")
	await wait(0.8)
	var i := _find("workbench")
	await _touch_price(i)
	check(main.hud._sheet != null and not main.hud.cloth.open, "a card opens over it")
	check("this takes" in _said(), "with how many it takes: " + _said())
	await picture("find_out_price")
	check(await _press("Back"), "with a way back")
	check(main.hud.cloth.open and main.satchel.mode == "making" and main.satchel._chosen == "made:workbench", "to the same thing: %s" % main.satchel._chosen)


func case_none_of_it_in_the_satchel() -> void:
	await _home({"shells": 3}, ["potters_wheel"], {"seeds": {"sea_daisy": 2}, "gifts": {"sea_daisy": 2}})
	check("clay" in main.satchel._asked_stuff(), "the wheel has asked for clay: %s" % [main.satchel._asked_stuff()])
	for m: String in Materials.SPECIAL:
		check(m not in main.satchel.known_stuff(), "%s stays a surprise" % m)
	main.satchel.open()
	await wait(2.5)
	var cloth: Cloth = main.hud.cloth
	if cloth.chips.all.is_empty():
		var pile := cloth.piles.find_custom(func(p: Array) -> bool: return p[2] == "clay")
		check(pile >= 0, "it is counted at the top: %s" % [cloth.piles.map(func(p: Array) -> String: return p[2])])
		main.satchel._crowded = true
		main.satchel.fill()
		await wait(0.3)
	main.satchel.show_shelf(Shelves.MATERIALS)
	await wait(1.5)
	var i := _find("clay")
	check(i >= 0 and cloth.things[i].get("none", false) and cloth.things[i].under == "0", "and lies under Materials with a nought")
	await picture("find_out_materials")
	cloth.slide = clampf((i - 1) * Cloth.each(), 0.0, cloth.widest())
	await wait(0.3)
	await tap_at(cloth.middle_of(i))
	await wait(0.8)
	check(_name_on_card("clay") and main.where_from("clay") in _said(), "a touch says where it comes from: " + _said())
	await picture("find_out_clay")
	check(await _press("Back") and main.satchel.only == Shelves.MATERIALS, "and Back is to Materials")
	main.hud.cloth.open = false


func case_an_empty_tab_has_materials() -> void:
	await _home({}, [], {"seeds": {"sea_daisy": 2}})
	main.satchel.open()
	main.satchel._crowded = true
	main.satchel.fill()
	await wait(0.5)
	check(main.hud.cloth.chips.all.any(func(c: Dictionary) -> bool: return c.id == Shelves.MATERIALS), "Materials is there with nothing in it")
	main.hud.cloth.open = false


func case_search() -> void:
	await _home({"driftwood": 4}, ["potters_wheel"], {"seeds": {"sea_daisy": 2}})
	main.satchel.open()
	await wait(0.8)
	var cloth: Cloth = main.hud.cloth
	check(cloth.finds, "there is a looking glass, clear of the way out")
	await tap_at(cloth.position + cloth.help_at())
	await wait(0.8)
	var field: LineEdit = main.satchel.finder._field
	check(is_instance_valid(field) and main.hud._sheet != null, "a touch on it opens a line to write in")
	for ask: Array in [["clay", "clay"], ["mud", "clay"], ["pottery", "clay"], ["Mug", "clay"], ["wood", "driftwood"], ["daisy", "sea_daisy"], ["potters", "potters_wheel"]]:
		field.text = ask[0]
		main.satchel.finder.look(ask[0])
		await process_frame
		var rows: Array = _rows()
		check(ask[1] in rows, "%s finds %s: %s" % [ask[0], ask[1], rows])
	main.satchel.finder.look("qqq")
	check(main.words.find.nothing in _said(), "what isn't there is said to be so")
	field.text = "mud"
	main.satchel.finder.look("mud")
	await wait(0.4)
	check(_row("clay").size.x > 250.0, "a row is as wide as the page: %s" % _row("clay").size)
	await picture("find_out_search")
	await tap_at(_row("clay").get_global_rect().get_center())
	await wait(0.8)
	check(_name_on_card("clay"), "a touch on clay opens its card: " + _said())
	check(await _press("Back") and "clay" in _rows(), "and Back is to what was found")
	main.satchel.finder.look("daisy")
	await wait(0.3)
	await tap_at(_row("sea_daisy").get_global_rect().get_center())
	await wait(0.8)
	check(cloth.open and main.satchel._chosen == "seed:sea_daisy", "what they have is chosen in the satchel: %s" % main.satchel._chosen)
	main.hud.cloth.open = false


func _rows() -> Array:
	return main.hud._sheet.find_children("*", "MarginContainer", true, false).filter(func(r: Control) -> bool: return r.has_meta("find")).map(func(r: Control) -> String: return r.get_meta("find"))


func _row(id: String) -> Control:
	return main.hud._sheet.find_children("*", "MarginContainer", true, false).filter(func(r: Control) -> bool: return r.has_meta("find") and r.get_meta("find") == id)[0]


func case_nothing_is_given_away() -> void:
	await _home({"driftwood": 4})
	var all: Array = main.satchel.finder.everything().map(func(t: Dictionary) -> String: return t.id)
	for id: String in sim.content.plants:
		check(Names.known(sim, id) or id not in all, "%s hasn't been met" % id)
	for id: String in sim.content.objects:
		check(Patterns.knows(sim, id) or sim.stored_count(id) > 0 or id not in all, "%s can't be made yet" % id)


func case_the_wheel_says_about_clay() -> void:
	await _home({"driftwood": 4}, ["potters_wheel"])
	var craft = main.furniture.sets.craft
	await tap_at(await spot(int(thing("potters_wheel").uid)))
	await until(func() -> bool: return craft.potting != null, "the wheel is worked at", 20.0)
	await wait(4.0)  # Until the view is there. A touch before that only hurries it.
	var page: Potting = craft.potting
	page.could = ["pot", "cup"]
	page.make("cup")
	check(not page.picking and page.makes == "cup" and page.lacking() != "", "a cup, and there is no clay for it: " + page.lacking())
	await wait(0.3)
	await tap_at(page.keep_box().get_center())
	await wait(0.8)
	check(not page.visible and _name_on_card("clay"), "the button that says what is short opens the card: " + _said())
	check("2" in _said() and "this takes" in _said(), "with how many a cup takes: " + _said())
	await picture("find_out_wheel")
	check(await _press("Back") and craft.potting == page and page.visible, "Back is to the clay")
	page.ways = [Firing.TWO]
	await wait(0.2)
	var at := page.strip_box().position + Vector2(page._price_wide() * 0.5, 27.0)
	check(page.price_at(at) == ["clay", 2], "the price is there to touch: %s" % page.strip_box())
	await tap_at(at)
	await wait(0.8)
	check(not page.visible and _name_on_card("clay"), "and a touch on it does the same")
	main.hud.close()
	await wait(0.3)
	check(page.visible, "shut by something else, the clay is there again")
	page.done.emit()
	await wait(1.0)


func case_build_counts_have_cards() -> void:
	await _home({"driftwood": 4})
	main.build.open()
	await wait(1.0)
	check(not main.build._counted.is_empty(), "what there is to build with is counted")
	var first: Array = main.build._counted[0]
	await tap_at(first[1].get_center())
	await wait(0.8)
	check(_name_on_card(first[0]) and not main.build.on, "a touch on a count opens its card: " + _said())
	check(await _press("Back") and main.build.on, "and Back is to Build")
	main.build.close()


func case_the_way_there() -> void:
	await _home({"driftwood": 4}, ["potters_wheel"])
	for kind: String in Materials.ALL:
		var way: Dictionary = main.cards._stuff.to(kind)
		check(way.is_empty() or way.says != "" and way.go.is_valid(), "%s: %s" % [kind, way.get("says", "no way")])
		main.cards.open(kind, "", Callable(), false, [], 3)
		await process_frame
		await process_frame
		check(main.hud._sheet.get_global_rect().position.y > 0.0, "%s fits" % kind)
	main.hud.close()
