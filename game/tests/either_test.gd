extends "res://tests/plant_uses_test.gd"
## Things with two prices (core/either.gd): the first always works, the second is only told of once it was found, a small
## button changes between them, and what is taken back returns what was paid.


func with(s: Sim, has: Dictionary) -> void:
	s.state.bag.materials = has.duplicate()
	s.state.bag.material_sources = {}
	s.state.bag.stored_items = []


## Without the fractions a file gives whole numbers.
func whole(cost: Dictionary) -> Dictionary:
	var out := {}
	for m: String in cost:
		if int(cost[m]) != 0:
			out[m] = int(cost[m])
	return out


func case_every_second_price_can_be_paid() -> void:
	var uses := {}
	for id: String in main.content.objects:
		var other := Either.second(main.content, id)
		if other.is_empty():
			continue
		check(not main.content.objects[id].cost.is_empty() and other != main.content.objects[id].cost, "%s has a first price too" % id)
		check(other.keys().any(func(m: String) -> bool: return not main.content.objects[id].cost.has(m)) and main.content.objects[id].cost.keys().any(func(m: String) -> bool: return not other.has(m)), "each price of %s has something to call it by" % id)
		for m: String in other:
			check((m in Materials.PLAIN + Materials.FOUND or Refine.maker_of(m) != "") and int(other[m]) > 0, "%s for %s lies ashore somewhere, or is made of what does" % [m, id])
			if m in Materials.FOUND:
				uses[m] = int(uses.get(m, 0)) + 1
	for m: String in ["shells", "glass", "copper", "reeds", "wax", "sandstone"]:
		check(uses.has(m), "%s is good for something more: %s" % [m, uses])
	for id: String in FurnitureModels.OF_SANDSTONE:
		check(Either.second(main.content, id).has("sandstone"), "%s can be of sandstone" % id)


func case_the_first_price_still_works() -> void:
	var s := fresh()
	for id: String in main.content.objects:
		if Either.second(main.content, id).keys().all(func(m: String) -> bool: return m in Materials.PLAIN or main.content.objects[id].cost.has(m)):  # Or of what everybody knows from the start, such as wood in place of planks.
			continue
		var cost: Dictionary = main.content.objects[id].cost
		s.state.patterns_utc = {id: T0}
		with(s, cost)
		check(Either.price(s, id) == cost and Either.instead(s, id).is_empty() and not Either.is_known(s, id), "%s costs what it did" % id)
		if not s.can_make(id):
			continue  # Something they have to learn first.
		check(s.make(id) and not s.state.bag.stored_items[-1].has("other") and s.state.bag.materials.values().all(func(n: Variant) -> bool: return int(n) == 0), "%s is paid for" % id)
		s.unmake(id)
		check(whole(s.state.bag.materials) == whole(cost) and s.state.bag.stored_items.is_empty(), "%s goes back to what it was" % id)


func case_the_second_is_paid_back() -> void:
	var s := fresh()
	with(s, {"sandstone": 5})
	check(s.can_make("low_wall") and s.make("low_wall") and int(s.state.bag.materials.sandstone) == 3 and s.stored_count("low_wall") == 3, "three pieces of wall for two sandstone")
	check(s.state.bag.stored_items.all(func(i: Dictionary) -> bool: return i.other), "each knows what it is of")
	s.unmake("low_wall")
	check(whole(s.state.bag.materials) == {"sandstone": 5} and s.stored_count("low_wall") == 0, "and it is sandstone again: %s" % s.state.bag.materials)
	s.make("low_wall")
	var item := s.place_stored("low_wall", Vector2i(2, 2), 0, T0)
	check(item.get("other", false) and whole(Either.paid(main.content, item)) == {"sandstone": 2}, "still so where it stands")
	s.put_away(item)
	s.unmake("low_wall")
	check(int(s.state.bag.materials.sandstone) == 5, "and after it was taken up again")


func case_putting_back_leaves_the_other_kind() -> void:
	var s := fresh()
	with(s, {"sandstone": 2})
	s.make("low_wall")
	var golden: Array = s.state.bag.stored_items.duplicate()
	s.state.bag.stored_items.insert(2, {"id": "low_wall", "from_place": "long_sand", "skin": null})
	s.unmake("low_wall")
	check(golden.size() == 3 and s.stored_count("low_wall") == 1 and not s.state.bag.stored_items[0].has("other") and int(s.state.bag.materials.sandstone) == 2, "the grey one stays: %s" % [s.state.bag.stored_items])
	s.unmake("low_wall")
	check(s.stored_count("low_wall") == 1, "one alone is not three")


func case_another_is_of_the_same() -> void:
	await open_home(garden())
	with(sim, {"stone": 3, "sandstone": 6})
	sim.make("steps")
	sim.place_stored("steps", Vector2i(3, 3), 0, GameClock.time())
	main.home.refresh()
	var grey := thing("steps")
	check(not grey.has("other") and not main.arrange.can_more(grey.id, grey), "grey steps don't use up the sandstone")
	grey.other = true
	check(main.arrange._one_more(grey) and sim.state.bag.stored_items.is_empty() == false and int(sim.state.bag.materials.sandstone) == 3, "golden ones do: %s" % sim.state.bag.materials)
	check(sim.state.bag.stored_items[-1].get("other", false), "and are golden again")
	main.hands.drop() if main.hands.has_method("drop") else null


func case_a_kept_layout_tells_them_apart() -> void:
	var s := fresh()
	with(s, {"stone": 3, "sandstone": 3})
	s.make("steps", true)
	s.place_stored("steps", Vector2i(2, 2), 0, T0)
	s.make("steps", false)
	s.place_stored("steps", Vector2i(3, 2), 0, T0)
	var skins := Layouts.parts({"line": Layouts.line(s)}).map(func(p: Dictionary) -> String: return p.skin)
	check(skins.has("=other") and skins.has(""), "%s" % [skins])


func case_a_choice_lasts_while_it_can_be_paid() -> void:
	var s := fresh()
	s.state.patterns_utc = {"shell_lamp": T0}
	with(s, {"stone": 6, "shells": 4})
	check(whole(Either.price(s, "shell_lamp")) == {"stone": 2} and whole(Either.instead(s, "shell_lamp")) == {"shells": 2}, "the usual price, and what would do instead")
	Either.swap(s, "shell_lamp")
	check(Either.is_other(s, "shell_lamp") and whole(Either.instead(s, "shell_lamp")) == {"stone": 2}, "and the other way about")
	s.make("shell_lamp")
	s.make("shell_lamp")
	check(int(s.state.bag.materials.shells) == 0 and int(s.state.bag.materials.stone) == 6, "two for shells")
	check(s.can_make("shell_lamp") and not Either.is_other(s, "shell_lamp"), "then stone does again")
	s.state.bag.materials.shells = 2
	Either.swap(s, "shell_lamp")
	check(not Either.is_other(s, "shell_lamp") and s.state.either.is_empty(), "taken back")


func case_two_walls_are_two_heaps() -> void:
	var s := fresh()
	with(s, {"sandstone": 2})
	s.make("low_wall")
	s.state.bag.materials = {"stone": 2}
	s.make("low_wall")
	var keys := {}
	for i: Dictionary in s.state.bag.stored_items:
		keys[Sim.look_key(i)] = int(keys.get(Sim.look_key(i), 0)) + 1
	check(keys.values() == [3, 3], "grey and golden lie apart: %s" % keys)
	check(FurnitureModels.dye_of(s.state.bag.stored_items[0]) != FurnitureModels.dye_of(s.state.bag.stored_items[-1]), "and look different")


func case_the_button_changes_the_price() -> void:
	await open_home(garden())
	sim.mark_seen("made")
	with(sim, {"driftwood": 9, "stone": 9, "fibre": 9, "sandstone": 6})
	main.satchel.open()
	await wait(0.5)
	main.satchel.mode = "making"
	var cloth: Cloth = main.hud.cloth
	main.satchel.pocket = main.satchel._pocket_of("low_wall")
	main.satchel._chosen = "made:low_wall"
	main.satchel.fill()
	check(cloth.chosen >= 0, "the wall is on the page")
	if cloth.chosen < 0:
		return
	check(whole(cloth.things[cloth.chosen].cost) == {"stone": 2} and "sandstone" in str(main.satchel.tucked.get("either")), "it says what else would do: %s" % main.satchel.tucked)
	main.satchel._do_more("either")
	check(whole(cloth.things[cloth.chosen].cost) == {"sandstone": 2} and "Use stone" in str(main.satchel.tucked.get("either")), "one touch, and the price is the other: %s" % main.satchel.tucked)
	await wait(0.5)
	main.satchel._do()
	await wait(0.5)
	check(int(sim.state.bag.materials.sandstone) == 4 and int(sim.state.bag.materials.stone) == 9, "and that is what it takes: %s" % sim.state.bag.materials)
	main.hud.cloth.open = false


func case_damage_is_mended() -> void:
	var s := fresh()
	s.state.either = {"low_wall": 3, "steps": true, "from_later": true}
	with(s, {"stone": 0})
	s.state.bag.stored_items = [{"id": "low_wall", "from_place": "long_sand", "skin": null, "other": "yes"}]
	Mend.home(s.state, main.content, T0)
	check(s.state.either == {"steps": true, "from_later": true} and not s.state.bag.stored_items[0].has("other"), "what is wrong goes, what is not known stays")
