extends "res://tests/pastime_kit.gd"
## A thing of the player's own on cleared ground ashore (core/outdoors.gd): by the rules, who comes to it, and by touch.
## With a folder it keeps pictures:
##   godot --path game --fixed-fps 30 -s res://tests/outdoors_test.gd -- FOLDER [rules|guests|touch|show]

const PLACE := "river_mouth"
const SPOT := "tree_0_6"


func play() -> void:
	light("day")
	sim.mark_seen("made")
	for place: String in Cuttings.TREES:
		sim.state.places.get_or_add(place, {"refills_utc": main.clock.now() + 9e6, "spots": [], "visits": 1})
	if wants("rules"):
		by_the_rules()
	if wants("guests"):
		await who_comes()
	if wants("given"):
		await beside_the_given()
	if wants("touch"):
		await by_touch()
	if wants("show"):
		await each_shown()


func bare(place := PLACE, id := SPOT) -> void:
	sim.state.wild.get_or_add(place, {})[id] = {"t": main.clock.now(), "grows_utc": null}


func stored(id: String) -> Dictionary:
	var it := {"id": id, "from_place": "long_sand", "skin": null}
	sim.state.bag.stored_items.append(it)
	return it


func by_the_rules() -> void:
	var now: float = main.clock.now()
	var bag: Dictionary = sim.state.bag
	bag.stored_items = []
	bag.materials = {}
	bag.keepsakes = []
	sim.state.wild = {}
	stored("log_stool")
	stored("doormat" if sim.content.objects.has("doormat") else "bench")
	check(Outdoors.put(sim, PLACE, SPOT, "stored", "log_stool", now).is_empty(), "nothing goes where the island's own tree stands")
	bare()
	check(Outdoors.could_put(sim, PLACE, SPOT).map(func(each: Array) -> String: return each[2].id) == ["log_stool"], "a stool can stand on bare ground, and not just anything")
	var before := JSON.stringify([bag, sim.state.wild])
	var had := SaveFile.version_of(sim.state)
	var step := Outdoors.put(sim, PLACE, SPOT, "stored", Sim.look_key(bag.stored_items[0]), now)
	check(not step.is_empty() and Outdoors.thing(sim, PLACE, SPOT).id == "log_stool" and bag.stored_items.size() == 1, "it goes there out of the satchel")
	check(had < 8 and SaveFile.version_of(sim.state) == 8, "and an older build leaves this home alone")
	check(not Wild.is_bare(sim, PLACE, SPOT) and Outdoors.could_put(sim, PLACE, SPOT).is_empty() and not Patches.of(sim, PLACE).has(SPOT), "the spot is full, and holds one")
	check(Wild.clear(sim, PLACE, SPOT, now).is_empty() and Wild.dig_up(sim, PLACE, SPOT, now).is_empty() and not Wild.let_grow(sim, PLACE, SPOT, now), "and nothing wild is taken for it")
	Wild.look_after(sim, now + 1e7)
	check(Outdoors.thing(sim, PLACE, SPOT).id == "log_stool", "it stays, however long nobody comes")
	check(Wild.undo(sim, step) and sorted_bag(before) == sorted_bag(JSON.stringify([bag, sim.state.wild])), "Undo gives it back")

	# Something still to be made.
	bag.stored_items = []
	bag.materials = {}
	for m: String in sim.content.objects.log_stool.cost:
		bag.materials[m] = int(sim.content.objects.log_stool.cost[m])
	if Placing.can_make(sim, "log_stool"):
		var pile := JSON.stringify(bag.materials)
		var made := Outdoors.put(sim, PLACE, SPOT, "made", "log_stool", now)
		check(not made.is_empty() and bag.stored_items.is_empty(), "with the wood for a stool, one can be made there")
		check(Wild.undo(sim, made) and bag.stored_items.is_empty() and JSON.stringify(bag.materials) == pile, "and Undo gives the wood back")

	# A table and what lies on it.
	bag.keepsakes = ["float"]
	var it := stored("table")
	Outdoors.put(sim, PLACE, SPOT, "stored", Sim.look_key(it), now)
	it = Outdoors.thing(sim, PLACE, SPOT)
	check(Placing.set_on(sim, it, "keepsake", "float") and bag.keepsakes.is_empty(), "a find can lie on a table there")
	Outdoors.turn(sim, PLACE, SPOT)
	var read: Dictionary = JSON.parse_string(SaveFile.encode(sim.state))
	check(read.wild[PLACE][SPOT].thing.holds.id == "float" and int(read.wild[PLACE][SPOT].thing.turn) == 1, "it is saved as it stands")
	var stowed := Outdoors.stow(sim, PLACE, SPOT, now)
	check(bag.keepsakes == ["float"] and bag.stored_items.size() == 1 and not bag.stored_items[0].has("holds") and Wild.is_bare(sim, PLACE, SPOT), "put away, both are in the satchel")
	check(Wild.undo(sim, stowed) and bag.keepsakes.is_empty() and bag.stored_items.is_empty() and Outdoors.thing(sim, PLACE, SPOT).holds.id == "float" and int(Outdoors.thing(sim, PLACE, SPOT).turn) == 1, "and Undo sets both back as they were")
	Outdoors.stow(sim, PLACE, SPOT, now)

	# A pot, and what grows in it.
	bag.stored_items = []
	bag.seeds = {"taro": 1}
	Outdoors.put(sim, PLACE, SPOT, "stored", Sim.look_key(stored("pot")), now)
	check(Wild.could_plant(sim, PLACE, SPOT) == [["seed", "taro"]], "a pot can be planted in")
	step = Wild.plant(sim, PLACE, SPOT, "seed", "taro", now)
	check(Wild.is_young(sim, PLACE, SPOT) and Outdoors.lift(sim, PLACE, SPOT) > 0.2 and Outdoors.stow(sim, PLACE, SPOT, now).is_empty(), "the plant stands in the pot, which stays while it does")
	check(Wild.undo(sim, step) and Outdoors.thing(sim, PLACE, SPOT).id == "pot" and int(bag.seeds.taro) == 1, "Undo leaves the pot")
	Wild.plant(sim, PLACE, SPOT, "seed", "taro", now)
	Wild.dig_up(sim, PLACE, SPOT, now)
	check(Outdoors.is_empty_pot(sim, PLACE, SPOT) and bag.potted.size() + int(bag.seeds.get("taro", 0)) >= 1, "dug up, the pot is empty again")

	# What lies on a table ashore has been found, so the ice doesn't bring it again.
	sim.state.wild = {PLACE: {SPOT: {"t": now, "grows_utc": null, "thing": {"id": "table", "turn": 0, "holds": {"kind": "keepsake", "id": "float"}}}}}
	bag.keepsakes = []
	check(Berg.has_keepsake(sim, "float") and Deeds._dates(sim, "found").has("float"), "a find on a table ashore still counts as found")

	# Broken, or from a newer build.
	sim.state.wild[PLACE][SPOT].t = "late"
	sim.state.wild[PLACE][SPOT].thing.look = 5
	Mend.home(sim.state, sim.content, now)
	check(Outdoors.thing(sim, PLACE, SPOT).get("holds", {}).get("id") == "float" and not Outdoors.thing(sim, PLACE, SPOT).has("look"), "a wrong time or look costs nobody a table, or what lay on it")
	for broken: Variant in [5, {}, {"id": 3}]:
		sim.state.wild = {PLACE: {SPOT: {"t": now, "grows_utc": null, "thing": broken}}}
		Mend.home(sim.state, sim.content, now)
		check(not Wild._entry(sim, PLACE, SPOT).has("thing"), "%s is dropped" % [broken])
	sim.state.wild = {PLACE: {SPOT: {"t": now, "grows_utc": null, "thing": {"id": "not_yet_made", "turn": 2}}}}
	Mend.home(sim.state, sim.content, now)
	check(Outdoors.thing(sim, PLACE, SPOT).get("id") == "not_yet_made", "something newer is kept")
	sim.state.wild = {}
	bag.stored_items = []
	bag.potted = []


## The order in the satchel doesn't matter.
func sorted_bag(said: String) -> String:
	var read: Array = JSON.parse_string(said)
	var kept: Array = read[0].stored_items.map(func(i: Dictionary) -> String: return i.id)
	kept.sort()
	return JSON.stringify([kept, read[0].materials, read[1]])


func area_of(place: String) -> Shore:
	for area: Shore in main.shore.parts():
		if area.place == place:
			return area
	return null


## Somebody who likes a seat comes to one, somebody who likes water comes to that, and they get up when it is taken in.
func who_comes() -> void:
	var asked: Dictionary[String, int] = {}
	var known := Wildlife.of(sim)
	var knew := known.duplicate(true)
	for id: String in Wildlife.all():  # A home where they have all been met. One where nobody has been is sent nobody.
		known.get_or_add("met_utc", {})[id] = 1.0
	for n in 40:
		sim.state.visit.number = 100 + n
		for each: Dictionary in Wildlife.about(sim, "green_pool", "day", "clear", {"stool": 1, "bath": 1}):
			asked[each.spot] = asked.get(each.spot, 0) + 1
	sim.state.wildlife = knew
	print("in 40 visits: %s" % asked)
	check(asked.get("stool", 0) + asked.get("bath", 0) >= 20, "a seat or some water brings somebody on most visits")
	bare()
	sim.state.wild[PLACE][SPOT].thing = {"id": "log_stool", "from_place": "long_sand", "skin": null, "turn": 0}
	await stand_on(PLACE)
	await wait(1.0)
	var area := area_of(PLACE)
	check(area.own_seats.size() == 1 and Haunts.of(main.shore).any(func(s: Dictionary) -> bool: return s.kind == "stool"), "the stool is a seat for animals")
	var there: Critters = main.wildlife.ashore[main.shore]
	there.clear()
	there.show_these([{"id": "water_dragon", "kind": 0, "spot": "stool", "count": 1}], 1, {}, area.spot("entry"), "day", func(_id: String) -> bool: return true)
	await until(func() -> bool: return there.ones.size() == 1, "somebody comes for it", 5.0)
	var on := there.ones.filter(func(one: Critters.One) -> bool: return one.seat.get("own", "") == SPOT)
	print("on the stool: %d of %d" % [on.size(), there.ones.size()])
	check(on.size() == 1, "and sits on it")
	if not on.is_empty():
		main.walker.enter(area.spot(SPOT) + Vector2i(1, 2), area.at, area.can_walk)
		main.view.recentre()
		main.hud.hush()
		await wait(1.5)
		check(main.wild.outdoors.is_taken(area, SPOT), "whoever sits there has it")
		await picture("guest")
	main.wild.outdoors.take_in(area)
	await process_frame
	check(area.own_seats.is_empty() and not area._stands_there.get_children().any(func(n: Node) -> bool: return n.has_meta("own")), "on a friend's beach none of it stands about")
	main.ashore._lay_out(area)
	check(area.own_seats.size() == 1, "and it is there again afterwards")
	sim.state.wild[PLACE][SPOT].erase("thing")
	main.ashore._lay_out(area)
	check(area.own_seats.is_empty() and not main.wild.outdoors.is_taken(area, SPOT), "and gives it up when it goes")
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	sim.state.wild = {}
	await wait(0.5)


## A plant given to somebody (core/brought.gd) has its own ground, where nothing wild can be cleared.
func beside_the_given() -> void:
	var asked := 0
	var seen := {}
	Revive.set_step(sim, "dunes", Revive.LAST, main.clock.now())
	sim.mark_seen("pool_way")
	for place: String in ["long_sand", "river_mouth", "sounding_caves"]:
		await stand_on(place)
		await wait(0.5)
		var land: Shore = main.shore
		for area: Shore in land.parts() + land.drawn():
			var spots: Array = Patches.AT.get(area.place, {}).keys() + Cuttings.TREES.get(area.place, {}).keys()
			for who: String in Brought.SPOTS:
				for given: Array in Brought.SPOTS[who].values():
					if given[0] == area.place:
						asked += 1
						for id: String in spots:
							seen[area.place] = true
							check(area.spot(id) != given[1], "%s's plant at %s and %s stand on one tile, %s" % [who, area.place, id, given[1]])
		main.ashore.leave_now()
		main.set_mode(main.Mode.HOME)
		await wait(0.5)
	check(asked >= 8 and seen.size() >= 6, "%d of them were looked at, at %s" % [asked, seen.keys()])
	print("given: %d at %s" % [asked, seen.keys()])


func press(kind: String) -> void:
	await until(func() -> bool: return main.wild.tokens.any(func(t: Dictionary) -> bool: return t.kind == kind and t.at != Vector2.INF) and main.wild._out >= 1.0, "%s lies beside it" % kind, 10.0)
	await wait(0.4)
	for token: Dictionary in main.wild.tokens:
		if token.kind == kind:
			await tap_at(token.at)
			return


func kinds() -> Array:
	return main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind)


func go_to(tile: Vector2i) -> void:
	main.wild._forget()
	main.hud.hush()
	main.walker.get_up()
	main.walker.go([tile] as Array[Vector2i], true, main.wild._look_at.bind(main.shore, SPOT))
	await wait(0.3)
	await until(func() -> bool: return not main.walker.is_walking(), "getting there")


func by_touch() -> void:
	var bag: Dictionary = sim.state.bag
	bag.seeds = {}
	bag.potted = []
	bag.stored_items = []
	bag.keepsakes = ["float"]
	bag.materials = {}
	sim.state.wild = {}
	bare()
	stored("log_stool")
	stored("table")
	await stand_on(PLACE)
	for there: Critters in main.wildlife.ashore.values():
		there.clear()
	var area: Shore = main.shore
	var tile := area.spot(SPOT)
	main.walker.enter(tile + Vector2i(2, 1), area.at, area.can_walk)
	main.view.recentre()
	await wait(1.5)
	await go_to(tile)
	await until(func() -> bool: return kinds() == ["grow", "put"], "bare ground offers to put something there: %s" % [kinds()], 5.0)
	await wait(0.8)
	await picture("1_bare")
	await press("put")
	await until(func() -> bool: return main.hud.cloth.open and main.hud.cloth.things.size() == 2, "the satchel shows what could stand there")
	await wait(1.0)
	await picture("2_choose")
	main.wild.act(main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.id == "log_stool")[0])
	await until(func() -> bool: return not Outdoors.thing(sim, PLACE, SPOT).is_empty() and "back" in kinds(), "it stands there, with Undo beside it")
	await wait(1.0)
	await picture("3_stands")
	await press("back")
	await until(func() -> bool: return Wild.is_bare(sim, PLACE, SPOT) and bag.stored_items.size() == 2, "Undo takes it back")
	Outdoors.put(sim, PLACE, SPOT, "stored", Sim.look_key(bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "log_stool")[0]), main.clock.now())
	main.ashore._lay_out(area)
	await go_to(tile)
	await until(func() -> bool: return main.person.action == "sit", "a touch sits down on it")
	await until(func() -> bool: return kinds() == ["turn", "stow"], "with Turn and Put away beside it: %s" % [kinds()], 5.0)
	await wait(1.0)
	await picture("4_sits")
	await press("turn")
	check(int(Outdoors.thing(sim, PLACE, SPOT).turn) == 1, "Turn turns it")
	await press("stow")
	await until(func() -> bool: return Wild.is_bare(sim, PLACE, SPOT) and main.person.action != "sit", "Put away takes it in, and nobody sits on nothing")
	await wait(1.0)
	await picture("5_away")
	await press("back")
	await until(func() -> bool: return Outdoors.thing(sim, PLACE, SPOT).get("id") == "log_stool", "Undo sets it back")

	# A table.
	Outdoors.stow(sim, PLACE, SPOT, main.clock.now())
	Outdoors.put(sim, PLACE, SPOT, "stored", "table" if Sim.look_key({"id": "table"}) == "table" else Sim.look_key(bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "table")[0]), main.clock.now())
	main.ashore._lay_out(area)
	await go_to(tile)
	await press("lay")
	await until(func() -> bool: return main.hud.cloth.open and not main.hud.cloth.things.is_empty(), "the satchel shows what could lie on it")
	main.wild.act(main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "keepsake")[0])
	await until(func() -> bool: return Outdoors.thing(sim, PLACE, SPOT).get("holds") != null and "take" in kinds(), "it lies there, and can be taken off")
	await wait(1.0)
	await picture("6_table")
	await press("take")
	check(bag.keepsakes == ["float"], "and is")

	# Something there is only enough for at home.
	var table := Outdoors.thing(sim, PLACE, SPOT).duplicate(true)
	Outdoors.stow(sim, PLACE, SPOT, main.clock.now())
	main.ashore._lay_out(area)
	var had: Array = bag.stored_items
	bag.stored_items = []
	sim.state.patterns_utc.log_stool = main.clock.now()
	bag.materials = sim.content.objects.log_stool.cost.duplicate()
	sim.state.pack = {}
	sim.had = bag.materials.duplicate()  # It all lies at home.
	main.wild._forget()
	await go_to(tile)
	await until(func() -> bool: return "put" in kinds(), "with enough at home it is offered as well: %s" % [kinds()], 5.0)
	await press("put")
	await until(func() -> bool: return main.hud.cloth.open and main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.id == "log_stool"), "and laid out")
	await wait(1.0)
	await tap_at(main.hud.cloth.middle_of(main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "log_stool")))
	await wait(0.6)
	check(main.words.home.stuff_at_home in main.hud.toast_text() and sim.state.along.get("what") == "log_stool", "a touch says that there is some at home, and it is remembered: %s" % main.hud.toast_text())
	await picture("7_at_home")
	main.hud.close()
	main.wild._for = []
	bag.materials = {}
	bag.stored_items = had
	await wait(1.0)
	Outdoors.put(sim, PLACE, SPOT, "stored", Sim.look_key(table), main.clock.now())
	main.ashore._lay_out(area)
	await through_file()


## Each of them as it looks there, and a lamp by night.
func each_shown() -> void:
	sim.state.wild = {}
	bare()
	await stand_on(PLACE)
	var area: Shore = main.shore
	var tile := area.spot(SPOT)
	main.walker.enter(tile + Vector2i(1, 2), area.at, area.can_walk)
	main.view.recentre()
	for id: String in Outdoors.THINGS:
		sim.state.wild[PLACE][SPOT].thing = {"id": id, "from_place": "long_sand", "skin": null, "turn": 0}
		if Outdoors.THINGS[id] == Outdoors.LAMP:
			light("night")
		else:
			light("day")
		main.ashore._lay_out(area)
		main.hud.hush()
		await wait(0.6)
		if Outdoors.THINGS[id] == Outdoors.LAMP:
			await wait(1.0)
			check(area.own_lamps.size() == 1, "%s is lit by night" % id)
			await picture("lit_" + id)
		main.wild._look_at(area, SPOT)
		await wait(1.2)
		check(not kinds().is_empty(), "%s: something can be done with it" % id)
		await picture("each_" + id)
		main.wild._forget()
		main.walker.get_up()
