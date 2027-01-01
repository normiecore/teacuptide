extends "res://tests/pastime_kit.gd"
## The hill behind Washing Cove (world/hill.gd, data/places): three places one behind another, a gate that the letters open,
## and nine dark houses. Players don't have it yet, so it is checked here with everything open.


func _initialize() -> void:
	Content.early = Places.ALL
	Story.switch(false)  # With it the village comes home by its own scenes and post.
	await super()


func play() -> void:
	light("day")
	if wants("shut"):
		as_players_have_it()
	if wants("data"):
		what_is_written()
	await stand_on("washing_cove")
	if wants("gate"):
		await up_to_the_gate()
	if wants("top"):
		await to_the_top()
	if wants("folk"):
		who_comes_home()
		await the_post()
	if wants("older"):
		for_a_build_without_it()


func as_players_have_it() -> void:
	var was := Content.early
	Content.early = []
	var usual := Content.new()
	Content.early = was
	for place: String in Places.ALL:
		check(usual.is_open(place), "%s is open to players" % place)


func what_is_written() -> void:
	for place: String in Places.ALL.filter(func(id: String) -> bool: return Places.of(id).has("behind")):
		check(sim.content.landing_of(place) == "washing_cove", "%s belongs to Washing Cove" % place)
		check(main.words.arrive.has(place) and main.words.nipper.has(place) and CrabBook.FAR.has(place) and Gauge.PLACES.has(place) and main.words.home.stuff_where.has(place), "%s is announced" % place)
		check((Places.of(place).layout as Array).all(func(row: String) -> bool: return row.length() == Shore.SIZE) and Places.of(place).layout.size() == Shore.SIZE, "%s has sixteen rows of sixteen" % place)
		var lying: int = sim.content.places[place].get("later", []).size()
		for kind: String in sim.content.places[place].spots:
			lying += int(sim.content.places[place].spots[kind])
		check(lying <= Shore.SPOTS[place].pickups.size(), "%s: there is room for the %d things that lie there" % [place, lying])
	for what: String in ["field_wall", "old_quince", "town_house", "town_basin"]:
		check(main.words.steps.look_at.has(what), "there is a word about a %s" % what)


func part(place: String) -> Shore:
	return main.shore.parts().filter(func(s: Shore) -> bool: return s.place == place)[0]


## What can't be walked to, from where the player stands.
func out_of_reach(place: String) -> Array:
	var gone := []
	for what: String in Shore.SPOTS[place]:
		for t: Array in (Shore.SPOTS[place].pickups if what == "pickups" else [Shore.SPOTS[place][what]]):
			var there := Vector2i(t[0], t[1]) + part(place)._origin
			var beside := [there, there + Vector2i.LEFT, there + Vector2i.RIGHT, there + Vector2i.UP, there + Vector2i.DOWN] if what.begins_with("patch_") else [there]
			if not beside.any(func(b: Vector2i) -> bool: return main.shore.can_walk(b) and (b == main.walker.tile or not main.walker.find_path(main.walker.tile, {b: true}).is_empty())):
				gone.append([what, t])
	return gone


func up_to_the_gate() -> void:
	var path := part("hill_path")
	var hill := pastime("hill")
	await wait(0.5)
	check(out_of_reach("hill_path").is_empty(), "all of the first field can be walked to, but for %s" % [out_of_reach("hill_path")])
	check(main.walker.find_path(main.walker.tile, {part("hill_terraces").spot("entry"): true}).is_empty(), "nobody gets past the gate")
	main.walker.go([Hill.FROM.gate + path._origin] as Array[Vector2i], false)
	await until(func() -> bool: return not main.walker.is_walking() and sim.here() == "hill_path", "walking up to the gate", 20.0)
	check(main.view.shot == "hill_path", "the view looks up the hill")
	hill._arrive("gate")
	check(main.hud.toast_text() == main.words.hill.gate, "the gate says what it is for")
	hill._arrive("side_gate")
	check(main.hud.toast_text() == main.words.hill.side_gate, "and so does the one at the other end of the wall")
	hill._arrive("boxes")
	check(not Hill.is_open(sim) and path.extras.post.visible, "the letters stay where they are while nobody knows whose they are")
	Hill.asked = true
	hill._arrive("gate")
	check(main.hud.toast_text() == main.words.hill.gate_soon, "then it says where the letters are")
	hill._arrive("boxes")
	await wait(2.5)
	check(Hill.is_open(sim) and not path.extras.post.visible and absf(path.extras.gate.rotation.y - Hill.OPEN) < 0.05, "taking them opens the gate")
	check(main.shore.can_walk(Hill.SIDE_GATE[0] + path._origin) and absf(path.extras.side_gate.rotation.y - Hill.SIDE_OPEN) < 0.05, "and the other one")


func to_the_top() -> void:
	if not sim.seen(Hill.TAKEN):
		pastime("hill")._take()
	await wait(1.0)
	for place: String in ["hill_terraces", "hill_town"]:
		var to := part(place).spot("entry") - Vector2i(0, 4 if place == "hill_town" else 1)
		main.walker.go([to] as Array[Vector2i], false)
		await until(func() -> bool: return not main.walker.is_walking() and sim.here() == place, "walking up to %s" % place, 60.0)
		check(out_of_reach(place).is_empty(), "%s: all of it can be walked to, but for %s" % [place, out_of_reach(place)])
		if place == "hill_terraces":
			await the_quinces()
	var town := part("hill_town")
	check(town.extras.lamps.filter(func(l: Node3D) -> bool: return l.visible).size() == 1 and town.lamps().size() == 1, "one window is lit")
	var each := {}
	for day in 9:
		each[Hill.lit(sim, day * 86400.0 + 5.0)[0]] = true
	check(each.size() == 9, "and in nine days it is every house's turn")
	await breakfast(town)


## The first thing seen up there is somebody with a donkey.
func breakfast(town: Shore) -> void:
	check(Folk.guests_at(sim, "hill_town") == ["keyholder"], "somebody is there on the very walk the post was taken")
	check(main.shore.people.has("keyholder"), "and can be seen")
	main.walker.go([Hill.BESIDE[Hill.slept(sim, main.clock.now())] + Vector2i(0, 1) + town._origin] as Array[Vector2i], true)
	await until(func() -> bool: return not main.scenes.now.is_empty(), "the scene at breakfast begins", 60.0)
	check(main.scenes.now.get("id", "") == "ht_breakfast", "and is that one")
	await until(func() -> bool: return main.scenes.now.is_empty(), "and ends", 40.0)
	check(Scenes.is_seen(sim, "ht_breakfast"), "to the end")


## The orchard's fruit is there to pick, one tree after another, and a piece of the tree grows at home.
func the_quinces() -> void:
	var orchard := part("hill_terraces")
	sim.mark_seen("made")
	check(sim.content.plants.has("quince"), "it comes with the place it grows in")
	check(orchard.bears.keys().size() == WildFruit.TREES.hill_terraces.size() and orchard.bears.keys().all(func(id: String) -> bool: return WildFruit.TREES.hill_terraces.has(id)), "every tree in the list bears")
	var tile := Vector2i(8, 12) + orchard._origin
	main.walker.go([tile] as Array[Vector2i], true)
	await until(func() -> bool: return not main.walker.is_walking(), "getting to the tree")
	main.hud.hush()
	main.ashore._look_at(tile)
	await wait(0.6)
	check(main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind) == ["pick", "cut"], "it offers a quince and a cutting: %s" % [main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind)])
	main.wild._act("pick")
	check(sim.state.bag.gifts.get("quince") == 1 and orchard._bare == ["tree_8_12"], "one goes into the satchel, and that tree is bare")
	main.wild._act("undo")
	check(int(sim.state.bag.gifts.get("quince", 0)) == 0 and orchard._bare.is_empty(), "and back")
	main.wild._act("cut")
	check(sim.state.bag.seeds.get("quince") == 1, "a cutting can be had")
	main.wild._act("undo")
	check(not sim.state.bag.seeds.has("quince"), "and put back")
	await past_the_grass(orchard)


## Long grass grows right behind one of the trees, and took every touch on its fruit.
func past_the_grass(orchard: Shore) -> void:
	var tree := "tree_13_12"
	var tile: Vector2i = main.wild._tile_of(orchard, tree)
	check(orchard.patches.patch_grass.gift.visible and orchard.spot("patch_grass") == tile - Vector2i(0, 1), "there is grass behind it")
	for from: Vector2i in [Vector2i(-2, 1), Vector2i(-3, 0), Vector2i(-1, 2)]:
		main.wild._forget()
		main.hud.hush()
		main.walker.enter(tile + from, main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.5)
		var middle: Vector3 = orchard.landing().to_global(orchard.bears[tree][1])
		var at: Vector2 = main.view.unproject_position(middle)
		print("from %s: crown at %s, grass at %s" % [from, at, main.view.unproject_position(orchard.patch_middle("patch_grass"))])
		check(Rect2(20, 100, 350, 560).has_point(at), "the tree is in view")
		await picture("quince_%d_%d" % [from.x, from.y])
		await tap_at(at)
		await until(func() -> bool: return not main.walker.is_walking() and main.wild._tree.get("fruit", "") == tree, "a touch on its fruit goes to the tree", 12.0)
		check("pick" in main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind), "and offers a quince")
	main.wild._forget()
	var grass: Vector2 = main.view.unproject_position(orchard.patch_middle("patch_grass"))
	if main.ashore._fruit_under(grass).is_empty():
		await tap_at(grass)
		await until(func() -> bool: return not orchard.patches.patch_grass.gift.visible, "and the grass can still be taken", 12.0)


func told(who: String) -> Dictionary:
	var what := Folk.next(sim, who)
	Folk.heard(sim, who, what, main.clock.now())
	if what.has("asks"):
		Folk.answer(sim, what.id, what.asks.options[0], main.clock.now())
	return what


## The crab goes off and comes back.
func again() -> void:
	Folk.landed(sim)
	Favours.landed(sim)


## One keeper of nine keys at first, and then the others, one after another, each with a lit window and an open door.
func who_comes_home() -> void:
	var now: float = main.clock.now()
	sim.state.places.washing_cove.visits = maxi(1, int(sim.state.places.washing_cove.visits))
	again()
	check(Folk.guests_at(sim, "hill_town") == ["keyholder"], "at first there is one: %s" % [Folk.guests_at(sim, "hill_town")])
	check(Folk.usual_place(sim, "keyholder") == "hill_town" and Hill.lit(sim, now).size() == 1, "and one window")
	var nights := {}
	for day in 9:
		nights[Hill.slept(sim, now + day * 86400.0)] = true
		check(Hill.slept(sim, now + day * 86400.0) == Hill.donkey_at(now + day * 86400.0), "the donkey is at the door where the lamp was")
	check(nights.size() == 9, "in nine nights it is every house's turn")
	check(told("keyholder").kind == "first" and told("keyholder").id == "f_nine_doors", "the post is what is asked about")
	for i in 9:
		check(not Favours.is_met(sim, "f_nine_doors"), "nine doors, and no fewer")
		sim.mark_seen(Hill.POSTED % i)
	check(told("keyholder").kind == "thanks" and int(sim.state.bag.get("meals", {}).get("jam_quince", 0)) + int(Kitchen.dishes().has("jam_quince")) > 0, "there is something for it")
	check(told("keyholder").id == "m_edie_roof", "then it comes out")
	check(Folk.guests_at(sim, "hill_town") == ["keyholder"], "nobody walks in while the player looks on")
	again()
	check(Folk.guests_at(sim, "hill_town").has("roofer") and Hill.back(sim) == [0] and 0 in Hill.lit(sim, now) and Hill.lit(sim, now).size() == 2, "one has come home")
	for day in 9:
		check(Hill.slept(sim, now + day * 86400.0) != 0, "nobody else sleeps in that house now")
	var heard := []
	for visit in 6:
		for turn in 3:
			heard.append(told("roofer").id)
		again()
	check("m_gus_pillow" in heard and "m_gus_slates" in heard, "both of what the first has to say: %s" % [heard])
	check(Folk.guests_at(sim, "hill_town").has("pianist") and Hill.back(sim).size() == 2, "and then the next")
	heard = []
	for visit in 6:
		for turn in 3:
			heard.append(told("pianist").id)
		again()
	check("m_edie_tenth" in heard and Hill.slept(sim, now) == Hill.HERS and Hill.lit(sim, now) == Hill.back(sim), "after that nobody goes from house to house")
	# Whoever comes up from below isn't in two places.
	Favours.tell(sim, "r_maud", now)
	again()
	check("gardener" in Folk.guests_at(sim, "hill_town") and "gardener" not in Folk.guests_at(sim, "washing_cove") and Folk.usual_place(sim, "gardener") == "hill_town", "somebody from below is up there")
	var seeds := int(sim.state.bag.seeds.get("quince", 0))
	for turn in 4:
		told("gardener")
	check(Favours.is_told(sim, "m_maud_quince") and int(sim.state.bag.seeds.get("quince", 0)) == seeds + 1, "with a cutting to give")
	again()
	check("gardener" in Folk.guests_at(sim, "washing_cove") and "gardener" not in Folk.guests_at(sim, "hill_town"), "and down again the next time")


## Everybody can be got to, whichever house they are at, and a letter goes through a door that is touched.
func the_post() -> void:
	var town := part("hill_town")
	for i in 9:
		sim.state.steps_seen.erase(Hill.POSTED % i)
		for tile: Vector2i in [Hill.STEPS[i], Hill.BESIDE[i]]:
			var there := tile + town._origin
			check(there in main.shore.stands.values() or main.shore.can_walk(there) and (there == main.walker.tile or not main.walker.find_path(main.walker.tile, {there: true}).is_empty()), "door %d: %s can be walked to" % [i, tile])
			check(absf(main.shore.at(there).y - Hill.door(town, i).y) < 1.6, "door %d is on a level with %s" % [i, tile])
	for who: String in Hill.HOME:
		check(main.shore.can_walk(Hill.HOME[who][1] + town._origin), "%s has somewhere to stand" % who)
	var hill := pastime("hill")
	main.hud.hush()
	hill._arrive("door_3")
	check(sim.seen(Hill.POSTED % 3) and main.hud.toast_text() == main.words.hill.cards[3].say, "a letter goes through, and there is a line of it to read")
	hill._arrive("door_2")
	hill._arrive("door_2")
	check(main.hud.toast_text() == main.words.hill.door_home["2"], "after that a door says who is in")
	main.shore.show_life(sim)
	await wait(0.6)
	for who: String in ["keyholder", "roofer", "pianist"]:
		check(main.shore.people.has(who) and main.shore.people[who].visible, "%s is there" % who)
	check(town.extras.doors.filter(func(d: Node3D) -> bool: return d.visible).size() == 2, "two doors stand open")
	check(main.scenes.node_of("donkey") != null, "and the donkey is about")


## Somebody who has been up there opens their home with a build that doesn't know the hill, and nothing of it is lost.
func for_a_build_without_it() -> void:
	sim.mark_seen(Hill.TAKEN)
	sim.state.bag.seeds.quince = 2
	sim.state.bag.gifts.quince = 3
	sim.state.kitchen.recipes_utc.baked_quince = 5.0
	sim.state.bag.meals = {"baked_quince": 1}
	sim.state.wild.hill_town = {"patch_grass": {"t": 5.0, "grows_utc": null}}
	sim.state.places.hill_town = sim.state.places.washing_cove.duplicate(true)
	Folk.of(sim).about.hill_town = ["keyholder", "gardener"]
	Favours.of(sim).asked.f_nine_doors = 5.0
	Favours.tell(sim, "m_edie_roof", 5.0)
	sim.state.people.keyholder = {"talks": 3}
	var before := SaveFile.encode(sim.state)
	var was := Content.early
	Content.early = []
	var older := Sim.new(Content.new(), 1)
	Content.early = was
	older.resume(SaveFile.decode(before), float(sim.state.last_seen_utc) + 5.0)
	for i in 5:
		older.tick(float(sim.state.last_seen_utc) + 10.0 + i)
	var after: Dictionary = SaveFile.decode(SaveFile.encode(older.state))
	var whole: Dictionary = SaveFile.decode(before)
	for part_of: Array in [["bag", "seeds", "quince"], ["bag", "gifts", "quince"], ["bag", "meals", "baked_quince"], ["kitchen", "recipes_utc", "baked_quince"], ["wild", "hill_town"],
			["places", "hill_town"], ["favours", "asked", "f_nine_doors"], ["favours", "told", "m_edie_roof"], ["people", "keyholder"]]:
		var a: Variant = whole
		var b: Variant = after
		for key: String in part_of:
			a = a[key]
			b = b.get(key) if b is Dictionary else null
		check(JSON.stringify(a) == JSON.stringify(b), "%s is as it was: %s, %s" % [part_of, a, b])
	check(older.seen(Hill.TAKEN), "and the gate is still open")
