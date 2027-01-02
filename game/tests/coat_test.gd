extends "res://tests/home_base.gd"
## How a hut or a cottage looks (core/coat.gd): the rules, then choosing by touch in the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/coat_test.gd [-- FOLDER for pictures]

const T0 := 1782000000.0


func play() -> void:
	rules()
	drawings()
	await by_hand()
	await before_making()


func _sim() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.items = [{"id": "cottage", "from_place": "long_sand", "skin": null, "uid": 9001, "tile": [1, 1], "turn": 0, "built": 2}]
	s.state.bag.materials = {"copper": 5, "stone": 2}
	return s


func rules() -> void:
	var s := _sim()
	var house: Dictionary = s.state.home.items[0]
	var usual := Coat.of(house)
	check([usual.roof, usual.tint] == ["tile", "terracotta"] and Coat.written("cottage", usual) == null, "a house nobody changed is saved as it always was")
	var other := usual.merged({"tint": "slate", "door": "plum"}, true)
	check(Coat.put_on(s, house, other) and s.state.bag.materials == {"copper": 5, "stone": 2} and Coat.of(house) == other, "colours cost nothing")
	var copper := other.merged({"roof": "copper", "tint": "new"}, true)
	check(Coat.price(house, copper) == [{"copper": 5}, {"stone": 5}] and Coat.put_on(s, house, copper), "another roof costs what it is made of")
	check(int(s.state.bag.materials.copper) == 0 and int(s.state.bag.materials.stone) == 7, "and the old one comes back: %s" % [s.state.bag.materials])
	check(not Coat.put_on(s, house, copper.merged({"roof": "thatch", "tint": "straw"}, true)) and Coat.of(house) == copper, "without enough nothing changes")
	check(Coat.put_on(s, house, usual) and house.skin == null and int(s.state.bag.materials.copper) == 5 and int(s.state.bag.materials.stone) == 2, "going back gives everything back")
	s.state.bag.materials = {}
	house.skin = Coat.written("cottage", usual.merged({"roof": "thatch", "tint": "straw"}, true))
	check(Coat.lacks(s, house, usual.merged({"roof": "turf", "tint": "green"}, true)).is_empty(), "the grass of the old roof does for the new one")
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 60)
	check(Coat.of(again.by_uid(9001)).roof == "thatch", "a save keeps it")
	for bad: Variant in ["=coat/", "=coat/gold.x.y.z", "=coat/tile.green.white.blue.more", 7, [], "pigface"]:
		check(Coat.of({"id": "cottage", "skin": bad}) == usual, "what makes no sense is as usual: %s" % [bad])
	check(Coat.tidy({"id": "cottage", "skin": "=coat/copper.sand.nothing.plum"}) == "=coat/copper.green.white.plum" and Coat.tidy({"id": "table", "skin": "=coat/copper.new.white.plum"}) == null, "and from a friend's phone it is put right")
	var site := {"id": "site_hut", "skin": null, "uid": 1, "tile": [0, 0], "turn": 0}
	var hut := Coat.of(site)
	check(Coat.put_on(s, site, hut.merged({"tint": "silver"}, true)) and not Coat.put_on(s, site, hut.merged({"roof": "turf", "tint": "green"}, true)), "one that is marked out takes colours, and no other roof yet")
	site.given = {"driftwood": 12, "stone": 6}
	s.state.bag.materials = {"fibre": 6}
	Sites.put_in(s, site, T0)
	check(site.id == "hut" and Coat.of(site).tint == "silver", "and is finished in them")
	# Made with another roof, and unmade again.
	s.state.bag.materials = {"driftwood": 12, "stone": 9, "fibre": 6}
	var tiled: String = Coat.written("hut", Coat.read("hut", null).merged({"roof": "tile", "tint": "slate"}, true))
	check(Coat.with_roof("hut", main.content.objects.hut.cost, tiled) == {"driftwood": 9, "stone": 9, "fibre": 6}, "a hut made with tiles wants stone for wood")
	Coat.pay_roof(s, "hut", tiled)
	check(s.make("hut"), "it is made")
	s.state.bag.stored_items[-1].skin = tiled
	check(s.state.bag.materials.values().reduce(func(a: int, n: Variant) -> int: return a + int(n), 0) == 3, "with what was left over left over: %s" % [s.state.bag.materials])
	s.unmake("hut")
	check(int(s.state.bag.materials.stone) == 9 and int(s.state.bag.materials.driftwood) == 12, "unmade, it all comes back: %s" % [s.state.bag.materials])
	for of: String in Coat.USUAL:
		for part: String in ["roof", "tint", "wall", "door"]:
			for name: String in Coat.ROOFS if part == "roof" else Coat.ROOFS.reduce(func(all: Array, r: String) -> Array: return all + Coat.TINTS[r].keys(), []) if part == "tint" else Coat.colours(of, part, "tile").keys():
				check(main.words.house_look.names.has(name), "%s has a name" % name)


func drawings() -> void:
	for drawn_as: String in ["hut", "cottage", "cottage~2", "cottage~5"]:
		var id := drawn_as.get_slice("~", 0)
		var most := 0
		for roof: String in Coat.ROOFS:
			var tris := CoatModels.bare(drawn_as, roof).get_faces().size() / 3
			most = maxi(most, tris)
			var usual := Coat.read(id, null)
			for part: String in ["tint", "wall", "door"]:
				var choices: Dictionary = Coat.colours(id, part, roof)
				var coat := usual.merged({"roof": roof, "tint": Coat.usual_tint(id, roof)}, true)
				var plain := _colours(drawn_as, id, coat)
				for name: String in choices:
					if name != coat[part]:
						check(_colours(drawn_as, id, coat.merged({part: name}, true)) != plain, "%s with %s: %s %s shows" % [drawn_as, roof, part, name])
		print("%s: %d triangles at most" % [drawn_as, most])


func _colours(drawn_as: String, id: String, coat: Dictionary) -> PackedColorArray:
	var skin: Variant = Coat.written(id, coat)
	return (ObjectModels.get_mesh(drawn_as) if skin == null else ObjectModels.get_mesh(drawn_as, skin)).surface_get_arrays(0)[Mesh.ARRAY_COLOR]


func token(kind: String) -> int:
	return main.arrange.tokens.find_custom(func(t: Dictionary) -> bool: return t.kind == kind)


func look() -> CoatPage:
	return main.house_look.page


func open_look(id: String) -> void:
	main.hands.keep_warm(int(thing(id).uid))
	await until(func() -> bool: return token("coat") >= 0 and main.arrange.token_at(main.arrange.tokens[token("coat")].at) >= 0, "Its look lies beside it")
	await wait(0.4)
	await picture(id + "_beside")
	await tap_at(main.arrange.tokens[token("coat")].at)
	await until(func() -> bool: return look() != null, "it opens the tray")
	await wait(2.0)


func choose(row: int, what: String) -> void:
	await tap_at(look().choice_box(row, look().rows()[row][1].find(what)).get_center())
	await wait(0.6)


func by_hand() -> void:
	sim.mark_seen("tokens")
	sim.state.bag.materials = {"copper": 2, "stone": 9, "driftwood": 9, "fibre": 40}
	var house := put("cottage", Vector2i(2, 2))
	house.built = 1
	main.home.refresh()
	await wait(0.6)
	await open_look("cottage")
	await picture("cottage_now")
	var before: Dictionary = sim.state.home.items[0].duplicate(true)
	check(look().tray_top() > 844.0 * 0.58, "more than half of the screen is left for the house: %d" % look().tray_top())
	for row in 2:
		for i: int in look().rows()[row][1].size():
			check(look().choice_box(row, i).size.x >= 44.0 and look().choice_box(row, i).size.y >= 44.0, "what can be chosen is large enough to touch")
	check(not main.home.things[int(house.uid)].visible, "another one stands in for the house")
	await tap_at(look().button_box().get_center())
	check(look() != null, "nothing was changed, so there is nothing to keep")
	await choose(1, "slate")
	await picture("cottage_slate")
	await choose(0, "copper")
	check(look().lacks_for.call(look().coat) == {"copper": 3}, "it says what is missing")
	await picture("cottage_copper")
	await tap_at(look().button_box().get_center())
	check(look() != null and "copper" in look().help.to_lower(), "and where that comes from: %s" % look().help)
	await tap_at(look().ahead_box().get_center())
	await wait(0.6)
	check(look().finished, "the finished house is shown")
	await picture("cottage_copper_finished")
	await choose(0, "thatch")
	await picture("cottage_thatch_finished")
	check(house == before, "and nothing about the house has changed")
	await tap_at(look().closer())
	await until(func() -> bool: return look() == null and not main.hud.framing, "the button puts the tray away")
	await wait(1.5)
	check(house == before and main.home.things[int(house.uid)].visible, "and the house is as it was")
	await picture("cottage_after")
	await open_look("cottage")
	await choose(0, "shingle")
	await choose(1, "silver")
	await tap_at(look().tab_box(1).get_center())
	await wait(0.3)
	await choose(0, "sky")
	await choose(1, "mustard")
	await picture("cottage_walls")
	await tap_at(look().button_box().get_center())
	await until(func() -> bool: return look() == null, "it is kept")
	check(Coat.of(house) == {"roof": "shingle", "tint": "silver", "wall": "sky", "door": "mustard"}, "as it was chosen: %s" % [Coat.of(house)])
	check(int(sim.state.bag.materials.driftwood) == 4 and int(sim.state.bag.materials.stone) == 14, "and paid for")
	await wait(2.5)
	await picture("cottage_kept")
	# The same house on the page where it is built on.
	sim.mark_seen("made")
	main.stages.open(house)
	if main.stages.page == null:  # Not for somebody who hasn't heard of a room upstairs.
		house.given = {"driftwood": 1}
		main.stages.open(house)
	await until(func() -> bool: return main.stages.page != null, "the page for building on opens")
	await wait(1.2)
	await picture("build_on")
	check(main.stages.page.help != "", "it says what it is all for")
	await tap_at(main.stages.page.see_box().get_center())
	await until(func() -> bool: return look() != null and look().finished, "See it finished shows it")
	await wait(2.0)
	await picture("build_on_finished")
	main.house_look.close()
	await wait(1.0)
	sim.state.home.items = []
	main.home.refresh()
	var site := put("site_hut", Vector2i(2, 2))
	await wait(0.5)
	main.house_look.open(site)
	await wait(1.5)
	check(look() != null and not look().can_roof, "one that is marked out can be seen")
	await picture("site_hut")
	await choose(0, "thatch")
	check(look().coat.roof == "shingle" and look().help == main.words.house_look.site, "its roof can be changed later")
	await tap_at(look().ahead_box().get_center())
	await choose(1, "sea")
	await picture("site_hut_finished")
	await tap_at(look().button_box().get_center())
	await until(func() -> bool: return look() == null and Coat.of(site).tint == "sea", "its colours are kept")
	sim.state.home.items = []
	main.home.refresh()
	await wait(1.0)


func before_making() -> void:
	sim.state.bag.materials = {"driftwood": 20, "stone": 30, "fibre": 20}
	main.trying.open("hut")
	await wait(1.2)
	check(main.trying.id == "hut", "a hut can be seen before it is made")
	await picture("trying")
	await tap_at(main.trying._look_box().get_center())
	await until(func() -> bool: return look() != null, "and how it is to look")
	await wait(2.0)
	await choose(0, "tile")
	await choose(1, "slate")
	await picture("trying_look")
	await tap_at(look().button_box().get_center())
	await until(func() -> bool: return look() == null, "kept")
	await wait(1.5)
	check(main.trying.id == "hut" and main.trying.skin != null, "the pale one is there again, in that look")
	await picture("trying_kept")
	await tap_at(main.trying._make_box().get_center())
	await until(func() -> bool: return not thing("hut").is_empty(), "it is made")
	check(Coat.of(thing("hut")).roof == "tile" and Coat.of(thing("hut")).tint == "slate", "with that roof")
	check(int(sim.state.bag.materials.driftwood) == 11 and int(sim.state.bag.materials.stone) == 21, "for what it costs: %s" % [sim.state.bag.materials])
	await wait(6.0)
	await picture("made")
