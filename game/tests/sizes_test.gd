extends "res://tests/home_base.gd"
## A shelf becomes wide, tall or low where it stands, by touch and in the rules, and nothing on it is lost.


func _vase() -> Dictionary:
	return {"id": "clay_vase", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("pot"), "glaze": "white"})}


func play() -> void:
	rules()
	await by_touch()
	await shapes()


func wood() -> int:
	return int(sim.state.bag.materials.driftwood)


func rules() -> void:
	for id: String in content_ids():
		check(sim.content.objects.has(id) and Shelf.places({"id": id}).size() == Shelf.room({"id": id}), "%s has all its places" % id)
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
