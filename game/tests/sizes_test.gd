extends "res://tests/home_base.gd"
## A shelf becomes wide, tall or low where it stands, by touch and in the rules, and nothing on it is lost.


func _vase() -> Dictionary:
	return {"id": "clay_vase", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("pot"), "glaze": "white"})}


func play() -> void:
	rules()
	every_kind()
	dinner()
	pictures_up()
	await washing()
	await by_touch()
	await shapes()
	await to_rest()
	on_a_wall()


func wood() -> int:
	return int(sim.state.bag.materials.driftwood)


func rules() -> void:
	for id: String in content_ids():
		check(sim.content.objects.has(id) and Shelf.places({"id": id}).size() == Shelf.room({"id": id}) * int(id in Shelf.CHOSEN) + int(id in Shelf.TABLES), "%s has all its places" % id)
	var item := put("keepsake_shelf", Vector2i(2, 2))
	var vase := _vase()
	sim.state.bag.stored_items.append(vase)
	sim.state.bag.keepsakes = ["k_key", "k_button", "k_spoon", "s_sock", "s_teapot"]
	Shelf.set_at(sim, item, 5, "stored", Sim.look_key(vase))
	for i in 5:
		Shelf.set_at(sim, item, i, "keepsake", sim.state.bag.keepsakes[0])
	var full := JSON.stringify(range(6).map(func(i: int) -> String: return Shelf.at(item, i).id))
	var had := wood()
	for id: String in ["wide_shelf", "tall_shelf", "low_shelf"]:
		var was := Sizes.change(sim, item, id)
		check(item.id == id and was.off.is_empty() and sim.state.bag.keepsakes.is_empty(), "all of it stays on the %s: %s" % [id, was])
		check(wood() == had - int(Sizes.about(id).worth.driftwood) + 4, "%s costs the difference" % id)
		check(Sizes.undo(sim, item, was) and item.id == "keepsake_shelf" and wood() == had and Sim.tile_of(item) == Vector2i(2, 2), "Undo hands it back")
		check(JSON.stringify(range(6).map(func(i: int) -> String: return Shelf.at(item, i).id)) == full, "and everything stands as it did: %s" % [item])
	Sizes.change(sim, item, "wide_shelf")
	for i in 4:
		sim.state.bag.keepsakes.append("s_hook")
		Shelf.set_at(sim, item, Shelf.first_free(item, "keepsake"), "keepsake", "s_hook")
	var was := Sizes.change(sim, item, "keepsake_shelf")
	check(was.off.size() == 4 and Shelf.shows(item).size() + Shelf.pots(item).size() == 6, "made small, what doesn't fit comes off: %s" % [was])
	check(sim.state.bag.keepsakes.size() + sim.stored_count("clay_vase") == 4, "into the satchel")
	check(Sizes.undo(sim, item, was) and sim.state.bag.keepsakes.is_empty() and sim.stored_count("clay_vase") == 0, "and Undo puts all of it up again")
	sim.put_away(item)
	check(sim.stored_count("wide_shelf") == 1 and sim.state.bag.keepsakes.size() == 9 and sim.stored_count("clay_vase") == 1, "put away, it is as wide as it was and nothing is lost")
	sim.state.bag.stored_items.clear()

	item = put("keepsake_shelf", Vector2i(2, 2))
	put("lantern", Vector2i(3, 2))
	check(Sizes.place(sim, item, "wide_shelf") == Vector2i(1, 2), "with something on its right it grows to the left")
	put("lantern", Vector2i(1, 2))
	check(Sizes.place(sim, item, "wide_shelf") == null and Sizes.change(sim, item, "wide_shelf").is_empty() and item.id == "keepsake_shelf", "between two things there is no room")
	check(not Sizes.change(sim, item, "tall_shelf").is_empty(), "but it can still be tall")
	sim.state.bag.materials.driftwood = 0
	check(Sizes.short(sim, "keepsake_shelf", "wide_shelf") == {"driftwood": 4} and Sizes.short(sim, "wide_shelf", "low_shelf").is_empty(), "a larger one takes wood, a smaller one none")
	sim.state.bag.materials.driftwood = 40
	var told := Friends.tidy_thing(item.merged({"by": ["n_fern"]}), sim.content)
	check(told.id == "tall_shelf", "friends see which it is")
	sim.state.home.items.clear()
	sim.state.bag.keepsakes.clear()
	main.home.refresh()


func content_ids() -> Array:
	return Sizes.ALL.reduce(func(out: Array, sizes: Array) -> Array: return out + sizes.map(func(s: Dictionary) -> String: return s.id), [])


func token(kind: String, id := "") -> void:
	var there := func() -> Array: return main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == kind and t.id == id and t.at != Vector2.INF and t.age > 0.3)
	await until(func() -> bool: return main.arrange._out >= 1.0 and not there.call().is_empty(), "there is a button %s %s: %s" % [kind, id, main.arrange.tokens])
	if not there.call().is_empty():
		await tap_at(there.call()[0].at)


## Touched, looked at from close by and left again, the shelf has its buttons beside it.
func by_touch() -> void:
	sim.mark_seen("made")
	put("keepsake_shelf", Vector2i(2, 2))
	sim.state.bag.keepsakes = ["s_teapot"]
	await tap_thing("keepsake_shelf", Vector3(0, 0.8, 0))
	await until(func() -> bool: return main.shelf.is_on() and main.hud.cloth.out > 0.95 and main.view.held == 0.0, "the shelf is seen from close by")
	await tap_on_cloth("keepsake", "s_teapot")
	await tap_at(Vector2(30, 160))
	await until(func() -> bool: return not main.close.has_view() and main.view.held == 0.0 and not main.hud.cloth.open, "and left")
	await token("size")
	await wait(0.5)
	await picture("sizes")
	await token("one", "wide_shelf")
	check(thing("wide_shelf").get("shows") == ["s_teapot"], "it is wide, with the teapot on it")
	await wait(1.0)
	await picture("wide")
	await token("back")
	check(not thing("keepsake_shelf").is_empty(), "Undo makes it small again")
	sim.state.bag.materials.driftwood = 1
	await token("one", "wide_shelf")
	check(not thing("keepsake_shelf").is_empty() and "3 wood" in main.hud.toast_text(), "without the wood it says what is missing: %s" % main.hud.toast_text())
	sim.state.bag.materials.driftwood = 40
	await token("one", "wide_shelf")
	main.arrange.clear()


## Free places show the shape of what is still to be found, from close by only, and never of what is hidden.
func shapes() -> void:
	sim.state.bag.keepsakes = ["k_spoon"]
	main.hands._warm_for = 0.0
	await wait(1.0)
	await tap_thing("wide_shelf", Vector3(0, 0.8, 0))
	await until(func() -> bool: return main.shelf.is_on() and main.hud.cloth.out > 0.95 and main.view.held == 0.0, "the wide one opens too")
	await wait(0.5)
	var shown: Array = main.shelf._shades.values().map(func(s: Array) -> String: return s[0])
	check(shown.size() >= 6 and "k_spoon" not in shown and shown.all(func(id: String) -> bool: return id.begins_with("k_")), "shapes of what isn't found: %s" % [shown])
	await picture("shapes")
	var place: int = main.shelf._shades.keys()[-1]
	await tap_at(on_screen(main.shelf._spot(thing("wide_shelf"), place) + Vector3(0, 0.1, 0)))
	await wait(0.3)
	check(main.shelf._place == place and "haven't found" in main.hud.toast_text(), "a touch on one says what it is and picks the place: %s" % main.hud.toast_text())
	await tap_on_cloth("keepsake", "k_spoon")
	check(Shelf.at(thing("wide_shelf"), place).get("id") == "k_spoon" and not main.shelf._shades.has(place), "and anything can stand there")
	await tap_at(Vector2(30, 160))
	await until(func() -> bool: return not main.close.has_view(), "and back")
	check(main.shelf._shades.is_empty(), "from further off there are none")


func empty() -> void:
	sim.state.home.items = []
	sim.state.bag.stored_items = []
	sim.state.bag.keepsakes = []
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	sim.state.bag.gifts = {"pigface": 3, "taro": 3}
	main.home.refresh()


## Each kind of thing becomes each of its sizes and back, for what the difference costs.
func every_kind() -> void:
	for sizes: Array in Sizes.ALL:
		var usual: Array = sizes.filter(func(s: Dictionary) -> bool: return s.has("usual"))
		check(usual.size() == 1, "one of them is the usual one: %s" % [sizes])
		var kind: String = usual[0].id
		for size: Dictionary in sizes:
			var about: Dictionary = sim.content.objects[size.id]
			check(Sizes.kind(size.id) == kind and sim.content.layer_of(size.id) == sim.content.layer_of(kind), "%s is a %s, and lies where that does" % [size.id, kind])
			check(size.id == kind or about.get("found", false) and about.cost.is_empty() and not sim.can_make(size.id), "%s is never made by itself" % size.id)
			check(ObjectModels.get_mesh(size.id) != null and not ObjectModels.touch_points(size.id).is_empty(), "%s can be seen and touched" % size.id)
		if sim.content.layer_of(kind) == Content.WALL:
			continue
		for turn in 2:
			for size: Dictionary in sizes:
				if size.id == kind:
					continue
				empty()
				var item := put(kind, Vector2i(3, 3), turn)
				var had := JSON.stringify(sim.state.bag.materials)
				var was := Sizes.change(sim, item, size.id)
				check(item.id == size.id and not was.is_empty(), "%s becomes %s, turned %d" % [kind, size.id, turn])
				main.home.refresh()
				check(Deeds.met(sim, [{"placed": kind}]), "and somebody who asked for a %s has it" % kind)
				check(Sizes.undo(sim, item, was) and item.id == kind and JSON.stringify(sim.state.bag.materials) == had, "%s is a %s again, and it cost nothing: %s" % [size.id, kind, sim.state.bag.materials])
	empty()


## A table laid for four keeps its dishes when it seats six, and hands two back when it seats two.
func dinner() -> void:
	sim.state.kitchen.dishes = {"roast_taro": 4}
	var item := put("dining_table", Vector2i(3, 3))
	for i in 4:
		check(Holds.put(sim, item, "dish", "roast_taro", main.clock.now(), i) == i, "dish %d is on the table" % i)
	var large := Sizes.change(sim, item, "long_dining_table")
	check(large.off.is_empty() and Holds.count(item) == 4 and Kitchen.bowls(sim, "roast_taro") == 0, "all four stay on the long one")
	check(Sizes.undo(sim, item, large) and Holds.count(item) == 4, "and on the way back")
	var small := Sizes.change(sim, item, "round_table")
	check(small.off.size() == 2 and Holds.count(item) == 2 and Kitchen.bowls(sim, "roast_taro") == 2, "two stay on the small one, two are in the satchel")
	check(Sizes.undo(sim, item, small) and Holds.count(item) == 4 and Kitchen.bowls(sim, "roast_taro") == 0, "and Undo lays it again")
	empty()
	sim.state.kitchen.dishes = {"roast_taro": 2}
	sim.state.bag.keepsakes = ["k_key", "k_spoon"]
	var crates := put("table", Vector2i(3, 3))
	sim.set_on(crates, "dish", "roast_taro")
	Shelf.put(sim, crates, "k_key", 1)
	var longer := Sizes.change(sim, crates, "long_table")
	check(longer.off.is_empty() and crates.holds.id == "roast_taro" and "k_key" in Shelf.shows(crates), "a crate table keeps its dish and its find: %s" % [crates])
	check(Sizes.undo(sim, crates, longer) and crates.holds.id == "roast_taro" and Shelf.at(crates, 2).get("id") == "k_key", "both ways: %s" % [crates])
	empty()


## Clothes stay on the line, as wet as they were, and an older build that knows of no such line puts them in the basket.
func washing() -> void:
	empty()
	for g: Dictionary in Wardrobe.items(sim):
		if g.at == "line":
			Wardrobe.take_off(sim, int(g.uid))
		g.peg = null
	var line := put("washing_line", Vector2i(2, 2))
	var up: Array = ["striped_shirt", "wool_hat", "striped_shirt", "wool_hat"].map(func(id: String) -> int: return int(Wardrobe.find(sim, id, main.clock.now()).uid))
	Laundry.wash(sim, [up[0]], main.clock.now())
	var ago: float = main.clock.now() - 500.0
	for i in 4:
		check(not Wardrobe.put_up(sim, up[i], int(line.uid), i, ago).is_empty(), "peg %d holds something" % i)
	var on := func(uid := int(line.uid)) -> Array: return range(6).map(func(i: int) -> int: return int(Wardrobe.on_line(sim, uid).get(i, {"uid": -1}).uid))
	var wet: float = Wardrobe.by_uid(sim, up[0]).wet
	var long := Sizes.change(sim, line, "long_washing_line")
	check(long.off.is_empty() and on.call().count(-1) == 2, "all four hang on the long one: %s" % [on.call()])
	check(Wardrobe.by_uid(sim, up[0]).wet == wet and Wardrobe.by_uid(sim, up[1]).hung_utc == ago, "as wet, and as long in the sun, as they were")
	main.home.refresh()
	await wait(0.5)
	await picture("long_line")
	check(main.dressing._bare_peg(int(line.uid), 0) >= 0 and main.wash_day.somewhere().get("uid") == line.uid, "and there is a peg free")
	check(Sizes.undo(sim, line, long) and on.call() == up + [-1, -1], "back on their pegs: %s" % [on.call()])
	var short := Sizes.change(sim, line, "short_washing_line")
	check(short.off.size() == 2 and on.call().count(-1) == 4 and Wardrobe.in_basket(sim).filter(func(g: Dictionary) -> bool: return int(g.uid) in up).size() == 2, "two hang on the short one, and two are in the basket")
	main.home.refresh()
	check(Sizes.undo(sim, line, short) and on.call() == up + [-1, -1], "and Undo hangs them up again: %s" % [on.call()])
	Sizes.change(sim, line, "long_washing_line")
	var kept: Array = on.call()
	sim.put_away(line)
	check(sim.stored_count("long_washing_line") == 1 and Sizes.stored(sim, "washing_line") == "long_washing_line", "put away, it is as long as it was")
	line = sim.place_stored("long_washing_line", Vector2i(2, 2), 1, main.clock.now())
	check(on.call(int(line.uid)) == kept, "and its washing goes up with it: %s" % [on.call(int(line.uid))])
	line.id = "a_line_from_later"
	Wardrobe.ensure(sim, main.clock.now())
	check(up.all(func(uid: int) -> bool: return Wardrobe.by_uid(sim, uid).at == "basket"), "a line nobody knows leaves its washing in the basket")
	empty()


func pictures_up() -> void:
	var item := put("photo_line", Vector2i(3, 3))
	var before := int(sim.state.bag.gifts.pigface)
	sim.give_away("pigface")
	sim.give_away("taro")
	item.look = {"pegs": ["flower:pigface", "", "", "", "", "flower:taro"]}
	var long := Sizes.change(sim, item, "long_photo_line")
	check(long.off.is_empty() and item.look.pegs.size() == 8 and item.look.pegs.count("") == 6 and sim.state.bag.gifts.pigface == before - 1, "both flowers hang on the long one: %s" % [item])
	check(Sizes.undo(sim, item, long) and item.look.pegs == ["flower:pigface", "", "", "", "", "flower:taro"], "and where they were: %s" % [item])
	item.look.pegs = ["flower:pigface", "", "flower:taro", "flower:taro", "", "flower:pigface"]
	sim.state.bag.gifts = {}
	var short := Sizes.change(sim, item, "short_photo_line")
	check(short.off.is_empty() and item.look.pegs.size() == 4 and "" not in item.look.pegs, "four fit on the short one: %s" % [item])
	check(sim.state.bag.gifts.values().all(func(n: int) -> bool: return n == 0), "and none is there twice")
	check(Sizes.undo(sim, item, short) and item.look.pegs == ["flower:pigface", "", "flower:taro", "flower:taro", "", "flower:pigface"], "and where they were: %s" % [item])
	empty()


func on_a_wall() -> void:
	empty()
	sim.state.bag.materials = {"driftwood": 90, "stone": 90, "fibre": 90}
	for x in range(1, 5):
		for y in range(1, 5):
			check(Groundwork.change(sim, "wall_timber+shingle", Vector2i(x, y), main.clock.now()) == "", "a room is drawn")
	House.settle(sim)
	for x in range(1, 5):
		House.set_side(sim, Vector2i(x, 1), 0, "wall")
	main.home.refresh()
	sim.state.bag.stored_items.append({"id": "keepsake_shelf", "from_place": "long_sand", "skin": null})
	var item := sim.place_stored("hung_keepsake_shelf", Vector2i(2, 1), 0, main.clock.now())
	sim.state.bag.keepsakes = ["k_key", "k_button", "k_spoon", "k_shell"]
	for i in 4:
		Shelf.set_at(sim, item, i, "keepsake", sim.state.bag.keepsakes[0])
	for id: String in ["three_wall_shelf", "one_wall_shelf"]:
		var was := Sizes.change(sim, item, id)
		main.home.refresh()
		check(item.id == id and was.off.size() == (2 if id == "one_wall_shelf" else 0), "%s hangs there with what fits: %s" % [id, was])
		check(Hanging.at(sim, Vector2i(2, 1), 0).get("id") == id, "on the same wall")
		check(Sizes.undo(sim, item, was) and Shelf.shows(item) == ["k_key", "k_button", "k_spoon", "k_shell"], "and back: %s" % [item])
	empty()


## Every new seat and bed is one, by touch.
func to_rest() -> void:
	for each: Array in [["short_bench", "sit"], ["long_bench", "sit"], ["long_sofa", "sit"], ["wide_bed", "lie"], ["wide_bed_roll", "lie"], ["small_round_rug", ""], ["large_rug", ""], ["longest_mat", ""]]:
		empty()
		main.person.action = ""
		main.walker.enter(Vector2i(5, 5), main.home.tile_middle, main.open_at_home)  # Out of the way: a touch on yourself only puts the view back.
		put(each[0], Vector2i(2, 2))
		await tap_thing(each[0], ObjectModels.touch_points(each[0])[0])
		await until(func() -> bool: return main.person.action != "", "%s is used" % each[0], 25.0)
		check(each[1] == "" or main.person.action == each[1], "%s: they %s" % [each[0], main.person.action])
		await picture("rest_" + each[0])
		if each[1] == "lie":
			await until(func() -> bool: return main.hud.is_open(), "they may choose when to get up")
			await press("Now")
			await until(func() -> bool: return main.mode == main.Mode.HOME and main._page <= 0.05 and main.person.action == "", "up again")
	main.person.action = ""
	empty()
