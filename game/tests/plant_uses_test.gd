extends "res://tests/faults.gd"
## What plants are good for besides being pretty: shade from grown trees, food for the animals at home, long grass from
## plumes and fronds, and the card that says so.

const T0 := 1782000000.0


## A quiet home some weeks in, with only these plants, grown: [[id, across, along], ...].
func garden(plants := []) -> Dictionary:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content)
	s.home.items = []
	s.home.plants = []
	for i in plants.size():
		s.home.plants.append({"uid": i + 1, "id": plants[i][0], "tile": [plants[i][1], plants[i][2]], "planted_utc": now, "from_place": "long_sand", "stage": 2,
			"stage_ready_utc": null, "cared_this_stage": true, "gift_ready_utc": now + 90000.0})
	s.home.next_uid = plants.size() + 1
	return s


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.plants.clear()
	s.state.home.items.clear()
	return s


func put(s: Sim, id: String, at: Vector2i, stage := 0) -> Dictionary:
	var plant := s._add_plant(id, at, "long_sand", T0)
	if stage > 0:
		plant.merge({"stage": stage, "cared_this_stage": true}, true)
	if s.is_grown(plant):
		plant.merge({"stage_ready_utc": null, "gift_ready_utc": T0 + 9e6}, true)
	return plant


func case_a_grown_tree_keeps_its_neighbours_damp() -> void:
	var s := fresh()
	s.mark_seen("water")
	var most := int(s.content.rules.growth_stages)
	var tree := put(s, "lilly_pilly", Vector2i(2, 2), 1)
	var by := put(s, "sea_daisy", Vector2i(3, 3))
	var off := put(s, "sea_daisy", Vector2i(4, 2))
	s.tick(T0 + 1.0)
	check(s.can_care(by) and not Shade.helps(s), "a young tree gives no shade")
	tree.merge({"stage": most, "stage_ready_utc": null, "gift_ready_utc": T0 + 9e6}, true)
	var dry: float = by.stage_ready_utc
	s.tick(T0 + 2.0)
	check(not s.can_care(by) and by.stage_ready_utc < dry, "a grown one waters what stands beside it, as a hand would")
	check(s.can_care(off), "and nothing two steps off")
	check(Shade.helps(s), "it can be told")
	Links.step(s, T0 + 3.0)
	check(Links.has(s, "shade"), "and is written down")
	# Nobody here for days: each stage starts damp.
	var alone := fresh()
	alone.mark_seen("water")
	put(alone, "lilly_pilly", Vector2i(2, 2), most)
	var under := put(alone, "taro", Vector2i(2, 3))
	var open := put(alone, "taro", Vector2i(5, 5))
	alone.tick(T0 + 1.0)
	for i in 40:
		alone.tick(T0 + i * 3600.0)
		if alone.is_grown(under):
			break
	check(alone.is_grown(under) and not alone.is_grown(open), "so it grows up sooner, also while nobody is here")


func case_what_gives_shade() -> void:
	var s := fresh()
	for id: String in ["lilly_pilly", "coconut", "mango", "tree_fern", "banana", "banksia"]:
		check(Shade.gives(s, id), "%s is tall enough" % id)
	for id: String in ["taro", "pigface", "ginger", "grass_tree", "nothing"]:
		check(not Shade.gives(s, id), "%s isn't" % id)
	var most := int(s.content.rules.growth_stages)
	var tree := put(s, "banana", Vector2i(0, 0), most)
	check(Shade.under(s, tree).all(func(t: Vector2i) -> bool: return s.terrace_of(t) == s.terrace_of(Vector2i.ZERO)) and Shade.under(s, tree).size() < 9, "its shade ends where the ground does")
	check(not Shade.over(s, [tree], Vector2i.ZERO), "and it doesn't water itself")


func case_a_room_has_no_tree_over_it() -> void:
	var s := fresh()
	s.mark_seen("water")
	put(s, "lilly_pilly", Vector2i(2, 2), int(s.content.rules.growth_stages))
	var inside := put(s, "taro", Vector2i(2, 3))
	s.state.home.plants.erase(inside)
	s.state.rooms = {"1": {"plants": [inside], "items": [], "terraces": ["terrace_1"], "next_uid": 50}}
	s.tick(T0 + 1.0)
	check(s.can_care(inside), "the same square in a room stays as it was")


func case_somebody_likes_every_flower_and_fruit() -> void:
	var liked := {}
	var all := Content.new("res://data/content.json", "release")  # With those of places that aren't open yet.
	for who: Dictionary in Kin.data.settled.values() + Kin.data.alone.values():
		for id: String in who.likes:
			check(all.plants.has(id), "%s grows here" % id)
			liked[id] = true
	for id: String in Crosses.ALL.keys() + ["mango", "fig", "lychee", "starfruit", "papaya"]:
		check(liked.has(id), "somebody at home likes %s" % id)


func case_a_favourite_can_always_be_had() -> void:
	var rare := Crosses.ALL.keys() + ["mango", "fig", "lychee", "starfruit", "papaya", "boronia", "white_boronia"]
	var found := {}
	for i in 60:
		var s := fresh()
		s.state.save_id = "home %d" % i
		s.state.bag.gifts = {"mango": 1, "fig": 1} if i >= 30 else {}
		found[Kin._new(s, "flying_fox", "settled", T0, {"creature": "flying_fox"}).favourite] = i
		check(Kin.mine(s)[-1].favourite in (["mango", "fig"] if i >= 30 else []) or Kin.mine(s)[-1].favourite not in rare, "nobody's heart is set on what hasn't grown here")
	check(found.has("mango") or found.has("fig"), "what has grown here can be it: %s" % [found.keys()])


func case_plumes_and_fronds_do_as_long_grass() -> void:
	var s := fresh()
	s.state.bag.gifts = {"silver_grass": 2, "nest_fern": 3, "taro": 4}
	s.state.bag.materials.fibre = 1
	check(Twist.enough_for(s, {"fibre": 5}) == 5 and Twist.enough_for(s, {"fibre": 6}) == 0 and Twist.enough_for(s, {"fibre": 1, "stone": 1}) == 0, "only where it is all that is missing")
	check(not Twist.into_grass(s, 6) and s.state.bag.gifts.nest_fern == 3, "too few change nothing")
	check(Twist.into_grass(s, 4) and int(s.state.bag.materials.fibre) == 5, "one for one")
	check(Twist.spare(s) == 1 and int(s.state.bag.gifts.taro) == 4, "out of those two and nothing else")


func case_short_of_grass_the_button_uses_them() -> void:
	await open_home(garden())
	sim.mark_seen("made")
	sim.state.bag.materials = {"driftwood": 9, "stone": 9, "fibre": 0}
	sim.state.bag.gifts = {"silver_grass": 9}
	var id: String = main.content.objects.keys().filter(func(o: String) -> bool:
		return main.content.objects[o].cost.has("fibre") and int(main.content.objects[o].cost.fibre) < 9 and main.content.objects[o].cost.keys().all(func(m: String) -> bool: return m in Materials.PLAIN) and o in main.satchel._known())[0]
	var need := int(main.content.objects[id].cost.fibre)
	main.satchel.open()
	await wait(0.5)
	main.satchel.mode = "making"
	main.satchel._add_one_made(id)
	var cloth: Cloth = main.hud.cloth
	main.satchel._chosen = "made:" + id if Satchel._key(cloth.things[-1]) == "made:" + id else Satchel._key(cloth.things[-1])
	main.satchel._offer()
	check(cloth.act.get("twist", 0) == need, "it offers just what is missing: %s" % [cloth.act])
	check("plume" in str(cloth.act.get("says")) or "grass" in str(cloth.act.get("says")), "by name: %s" % cloth.act.get("says"))
	main.satchel._do()
	check(int(sim.state.bag.materials.fibre) == need and int(sim.state.bag.gifts.silver_grass) == 9 - need, "a touch makes it long grass, and no more than that")
	main.hud.cloth.open = false


func case_a_card_fills_up_as_they_go() -> void:
	await open_home(garden([["taro", 2, 2], ["lilly_pilly", 4, 2]]))
	sim.state.colours = []
	sim.state.steps_seen = sim.state.steps_seen.filter(func(t: String) -> bool: return t not in ["fire_lit", "cooked", "tokens"])
	Links.of(sim).found = {}
	check(UsesOf.signs(sim, "taro").is_empty(), "nothing they haven't found out is told")
	main.cards.open("taro")
	await wait(0.6)
	check(main.hud._sheet.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text in [main.words.signs.young, main.words.signs.none]), "which says when there will be more")
	main.hud.close()
	await wait(0.6)
	Colours.learn(sim, "taro")
	sim.mark_seen("cooked")
	sim.mark_seen("tokens")
	check(UsesOf.signs(sim, "taro").map(func(s: Array) -> String: return s[0]) == ["cook", "colour"], "then what they know")
	Links.of(sim).found.shade = T0
	check(["shade", "seed:taro"] in UsesOf.signs(sim, "lilly_pilly"), "a tree's shade, once it has been seen")
	main.satchel.open_shelf("plants")
	await wait(0.6)
	var cells: Array = main.crabs.book.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return b.has_meta("plant"))
	check(cells.map(func(b: Node) -> String: return b.get_meta("plant")).slice(0, 2).has("taro"), "what grows here is in the book of plants, picked or not")
	cells.filter(func(b: Node) -> bool: return b.get_meta("plant") == "taro")[0].pressed.emit()
	await wait(0.6)
	check(main.hud.is_open() and main.crabs.book == null, "a touch there opens its card")
	var shown: Array = main.hud._sheet.find_children("*", "VBoxContainer", true, false).filter(func(c: Node) -> bool: return c.has_meta("use")).map(func(c: Node) -> String: return c.get_meta("use"))
	check(shown == ["cook", "colour"], "with a picture for each: %s" % [shown])
	main.cards._back()
	await wait(0.4)
	check(main.crabs.book is PlantBook, "and Back is the book")
	main.crabs.close_book()


func case_every_plant_picked_has_something_to_tell() -> void:
	await open_home(garden())
	Links.of(sim).found = {"shade": T0, "bees": T0, "moths": T0}
	for step: String in ["cooked", "tokens", "made"]:
		sim.mark_seen(step)
	for id: String in sim.content.plants:
		sim.state.bag.gifts = {id: 1}
		check(not UsesOf.signs(sim, id).is_empty(), "%s is good for something" % id)
