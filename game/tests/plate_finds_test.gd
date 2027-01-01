extends "res://tests/pastime_kit.gd"
## The broken plates that lie about on the island: every place they lie, finding one, bringing it home and mending it, and
## standing it on a shelf or a table. See core/plates.gd and play/plate_finds.gd. With a folder it keeps a picture of each place.
##   scripts/test.py plate_finds


## The game without the main story: nothing lies beyond a fence full of sand.
func _init() -> void:
	Story.switch(false)


func play() -> void:
	main.nipper._visit = 4
	sim.state.crab.leaves_utc = main.clock.now() + 9e6
	sim.crabs.data.waiting = {}
	sim.state.tides.merge({"now": "", "done": true}, true)
	light("day")
	if wants("rules"):
		_rules()
	if wants("places"):
		await _every_place()
	if wants("home"):
		await _home_with_one()
	if wants("about"):
		await _set_about()


func finds() -> PlateFinds:
	return main.plate_finds


func its() -> Dictionary:
	return Calm.part(sim, "mending")


## As if nothing of it had happened yet, but for these.
func starts(with: Dictionary) -> void:
	sim.state.get_or_add("quiet", {}).mending = with
	Plates.taken(sim)


func up_home() -> void:
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.view.recentre()
	await wait(1.0)


func _rules() -> void:
	SeaFinds.of(sim).made = {}
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != Plates.TRAY)
	starts({})
	check(Plates.to_find(sim).is_empty() and not Plates.any_to_mend(sim), "none lie about for somebody new")
	check(Plates.ASHORE.size() == 11 and Plates.NAMES.keys() == PlateModels.IDS and Plates.FIRST not in Plates.ASHORE and Plates.ASHORE.keys().all(func(id: String) -> bool: return Plates.NAMES.has(id)), "one of each painting, and the first is at the tray")
	SeaFinds.of(sim).made = {"washed_bottle": {"n": 1, "t": 1.0}}
	check(Plates.to_find(sim).size() == 11, "they do for whoever has mended something from the sea")
	# Homes from before.
	starts({"plates": ["wave", "heron"], "taken": [0], "open": false, "at": [], "order": []})
	check(its().on == "gulls_teapot" and Plates.any_to_mend(sim), "whatever lay under the cloth is still there: %s" % its().on)
	check(Plates.to_find(sim).size() == 8 and "wave" not in Plates.to_find(sim), "what was mended counts as found")
	check(Plates.at_tray(sim) == ["plate:heron:1"], "and stays")
	var all := PlateModels.IDS + ["crab_tree", "whale_moon"]
	starts({"plates": all.duplicate(), "taken": [], "open": true, "at": [], "order": []})
	check(its().on == "gulls_teapot" and its().plates == all and Plates.at_tray(sim).size() == 14 and Plates.to_find(sim).is_empty(), "with more than twelve, nothing is lost, not even the one begun")
	# One at a landing.
	starts({"plates": [], "open": true})
	var place: String = sim.state.crab.place
	sim.state.crab.place = "long_sand"
	check(Plates.here(sim).size() == 4, "four at Long Sand and behind it")
	check(not Plates.find(sim, "fox_boat") and Plates.find(sim, "wave") and Plates.here(sim).is_empty(), "one is found, and then none until the crab has walked")
	sim.state.crab.walks = int(sim.state.crab.walks) + 1
	check(Plates.here(sim).size() == 3 and Plates.waiting(sim) == ["wave"], "then there are the rest")
	# An older build went on with one of its own.
	its().plates.append("crab_tree")
	check(Plates.lay_next(sim) and its().on == "wave" and not its().open, "what an older build did meanwhile is no trouble")
	# Nonsense.
	starts({"plates": ["heron"], "found": ["wave", 3, "x", null], "on": 7, "on_n": "a", "stop": 9})
	check(Plates.waiting(sim) == ["wave"] and Plates.lay_next(sim), "odd ones are passed over")
	sim.state.crab.place = place
	starts({})


## Every place: somebody can walk to it, nothing else is picked up or grows there, and it can be seen from there.
func _every_place() -> void:
	SeaFinds.of(sim).made = {"washed_bottle": {"n": 1, "t": 1.0}}
	for place: String in main.content.landings():
		await up_home()
		starts({})
		await stand_on(place)
		var beach: Shore = main.shore
		var others := {}
		for area: Shore in beach.grounds():
			var from: Vector2i = Shore.ORIGIN.get(area.place, Vector2i.ZERO)
			for what: String in Shore.SPOTS.get(area.place, {}):
				for t: Array in (Shore.SPOTS[area.place][what] if what == "pickups" else [Shore.SPOTS[area.place][what]]):
					others[Vector2i(t[0], t[1]) + from] = what
		for t: Array in Fields.TILES.get(place, []):
			others[Vector2i(t[0], t[1])] = "field"
		if place == "long_sand":
			for t: Array in Fields.TILES.dunes:
				others[Vector2i(t[0], t[1]) + Shore.ORIGIN.dunes] = "field"
		for id: String in Plates.ASHORE:
			if Plates.ASHORE[id][0] != place:
				continue
			var t := finds().stands(beach, id)
			check(t == Vector2i(Plates.ASHORE[id][1], Plates.ASHORE[id][2]) and not main.walker.find_path(beach.spot("entry"), {t: true}).is_empty(), "%s: %s can be walked to" % [place, id])
			check(not others.has(t), "%s: %s lies where there is nothing else, %s" % [place, id, others.get(t, "")])
			finds()._clear()
			its().found = Plates.ASHORE.keys().filter(func(o: String) -> bool: return o != id)
			await wait(0.8)
			check(finds().tile() == t, "%s: %s lies there" % [place, id])
			if pictures != "":
				await near(id)
	await up_home()


func near(id: String) -> void:
	var at: Vector3 = finds()._node.global_position
	var stood := finds().tile()  # First as whoever walks by sees it.
	main.walker.enter(stood + Vector2i(-1, 1) if main.shore.can_walk(stood + Vector2i(-1, 1)) else stood, main.shore.at, main.shore.can_walk)
	main.turn_towards(at)
	await wait(2.0)
	await picture("by_" + id)
	main.set_process(false)
	RenderingServer.render_loop_enabled = true
	main.view.frame({"yaw": 0.0, "pitch": 0.42, "distance": 6.5, "fov": 45.0, "lift": 0.0})
	main.view.cut()
	for i in 4:
		main.view.follow(1.0, 0.0, at)
		await process_frame
	await picture("at_" + id)
	main.set_process(true)
	main.view.shot = "shore"


## Found by touch, home in the satchel, under the cloth, and mended.
func _home_with_one() -> void:
	await up_home()
	sim.state.home.items = []
	starts({"plates": ["crab_tree"], "found": ["crab_tree"], "on": "", "on_n": 1, "told": true})
	var tray := put(Plates.TRAY, Vector2i(3, 4) if sim.can_place(Plates.TRAY, Vector2i(3, 4), 0) else main.quiet.beside_player(Plates.TRAY))
	await wait(1.0)
	var m := pastime("mending")
	check(m.now == m.Now.EMPTY and not m._cloth.visible and not m._still.visible, "with none found the tray is empty")
	await picture("tray_empty")
	m.use(tray)
	await wait(0.3)
	check(not m.on and main.arrange.is_asking(int(tray.uid)), "the plate that stands on it can be taken")
	check(main.words.plates.none.get_slice("{", 0) in main.hud.toast_text(), "and Nipper says where there may be more: %s" % main.hud.toast_text())
	await wait(1.0)
	await stand_on("washing_cove")
	await wait(1.0)
	check(finds()._id == "gulls_teapot", "one lies at Washing Cove")
	var at: Vector2i = finds().tile()
	main.nipper._place(main.shore.spot("entry"))
	main.walker.enter(at + Vector2i(-2, 2), main.shore.at, main.shore.can_walk)
	await wait(1.0)
	main.turn_towards(finds()._node.global_position)
	await wait(2.5)
	await picture("ashore")
	await tap_at(on_screen(finds()._node.global_position + Vector3(0, PlateFinds.HIGH, 0)))
	await until(func() -> bool: return Plates.waiting(sim) == ["gulls_teapot"], "one touch picks it up", 25.0)
	await wait(0.3)
	check(main.words.plates.found in main.hud.toast_text(), "and Nipper says what to do with it: %s" % main.hud.toast_text())
	await wait(1.0)
	check(finds().tile().x < 0, "there is none left on this beach for now")
	main.satchel.open()
	await wait(1.5)
	var cloth: Cloth = main.hud.cloth
	check(cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "broken" and (t.picture != null or pictures == "")), "it lies in the satchel, to mend")
	await picture("in_satchel")
	cloth.open = false
	await through_file()
	await up_home()
	await wait(1.0)
	check(its().on == "gulls_teapot" and m.now == m.Now.COVERED and m._cloth.visible and Plates.waiting(sim).is_empty(), "at home it is under the cloth")
	m.start()
	await wait(3.0)
	m._open()
	await until(func() -> bool: return m.now == m.Now.MENDING, "the cloth comes off")
	check(m._pieces.size() == Plates.pieces(1), "in as many pieces as a second one has")
	await picture("mending")
	for i: int in m._order.duplicate():
		m._settle(i)
	await until(func() -> bool: return m.now == m.Now.EMPTY, "mended, and nothing comes after it", 30.0)
	check(its().plates == ["crab_tree", "gulls_teapot"], "both are kept")
	await wait(1.0)
	await picture("all_done")
	# A touch on one in the rack takes it along.
	await tap_at(on_screen(m._rack[1].global_transform * Vector3(-0.08, 0, 0.12)))
	await wait(0.2)
	check(sim.state.bag.keepsakes.has("plate:gulls_teapot:1") and m._rack[1] == null and m._rack[0] != null, "a touch takes one out of the rack")
	main.pastimes.leave()
	await wait(1.0)


## On a shelf, a table and a wall, from the satchel and straight off the tray, and back again.
func _set_about() -> void:
	await up_home()
	sim.state.home.items = []
	starts({"plates": ["wave", "heron", "fox_boat", "own_crab", "lighthouse", "whale_moon"], "taken": [], "open": false})
	sim.state.bag.keepsakes = []
	put(Plates.TRAY, main.quiet.beside_player(Plates.TRAY))
	var shelf := put("keepsake_shelf", main.quiet.beside_player("keepsake_shelf"))
	var table := put("table", main.quiet.beside_player("table"))
	await wait(1.0)
	var m := pastime("mending")
	check(m._stand.count(-1) == 0, "four stand in the rack")
	for on: Dictionary in [shelf, table]:
		main.shelf.open(on)
		await wait(2.0)
		var cloth: Cloth = main.hud.cloth
		check(cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "keepsake").size() == Plates.at_tray(sim).size(), "%s: every mended one can be chosen, at the tray too" % on.id)
		for i in 2:
			var at := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == "keepsake")
			await tap_at(cloth.middle_of(at))
			await wait(0.6)
		check(Shelf.places(on).size() - main.shelf._free().size() == 2, "%s: two stand there now" % on.id)
		await picture("on_" + on.id)
		cloth.open = false
		await wait(1.5)
	check(Plates.at_tray(sim).size() == 2 and m._stand[0] >= 0 and m._stand[1] >= 0 and m._stand.count(-1) == 2, "and the last two came forward in the rack: %s" % m._stand)
	check(sim.state.bag.keepsakes.is_empty(), "none is anywhere twice")
	main.shelf.take(shelf, 0)
	await wait(0.6)
	var id: String = sim.state.bag.keepsakes[0]
	check(Plates.is_one(id), "one comes back into the satchel")
	check(main.uses.lay(table, "keepsake", id) and sim.state.bag.keepsakes.is_empty(), "and goes on the table instead")
	await through_file()
	check(Plates.at_tray(sim).size() == 2 and Shelf.shows(sim.by_uid(int(table.uid))).size() + int(sim.by_uid(int(table.uid)).get("holds") != null) == 3, "it is all in the save")
