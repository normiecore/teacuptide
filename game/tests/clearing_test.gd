extends "res://tests/pastime_kit.gd"
## The island's own trees cleared away ashore, and a plant of the player's own in their place: by the rules, as they are drawn,
## and by touch. With a folder it keeps pictures:
##   godot --path game --fixed-fps 30 -s res://tests/clearing_test.gd -- FOLDER [rules|drawn|touch]

const RIVER := "tree_0_6"


func play() -> void:
	light("day")
	sim.mark_seen("made")
	for place: String in Cuttings.TREES:
		sim.state.places.get_or_add(place, {"refills_utc": main.clock.now() + 9e6, "spots": [], "visits": 1})
	if wants("rules"):
		by_the_rules()
	if wants("drawn"):
		await as_drawn()
	if wants("touch"):
		await by_touch()


func done_at(place: String) -> void:
	for each: Dictionary in Cuttings.AFTER[place]:
		if each.has("seen"):
			sim.mark_seen(each.seen)
		else:
			for i in int(each.n):
				Named.do(sim, "doris", "dug", main.clock.now())
	check(Cuttings.is_open(sim, place), "the story at %s is done" % place)


func by_the_rules() -> void:
	var now: float = main.clock.now()
	var bag: Dictionary = sim.state.bag
	bag.seeds = {}
	bag.potted = []
	sim.state.wild = {}
	check(Wild.clear(sim, "river_mouth", RIVER, now).is_empty(), "before the story there the tree stays")
	for place: String in Cuttings.TREES:
		done_at(place)
		for id: String in Cuttings.TREES[place]:
			var kind := Cuttings.tree(place, id)
			check(kind != "" and Wild.dig_up(sim, place, id, now).is_empty(), "%s at %s is too big to dig up" % [id, place])
			var before := JSON.stringify([bag, sim.state.wild])
			var step := Wild.clear(sim, place, id, now)
			check(Wild.is_bare(sim, place, id) and int(bag.seeds.get(kind, 0)) == 1, "%s at %s can be cleared, and leaves a cutting" % [id, place])
			check(Wild.undo(sim, step) and JSON.stringify([bag.seeds, sim.state.wild]) == JSON.stringify([JSON.parse_string(before)[0].seeds, JSON.parse_string(before)[1]]), "Undo stands it back")
	Wild.clear(sim, "river_mouth", RIVER, now)
	check(not Patches.of(sim, "river_mouth").has(RIVER), "bare ground gives nothing")
	check(Wild.let_grow(sim, "river_mouth", RIVER, now) and Wild.look_after(sim, now + 97.0 * 3600.0) == ["river_mouth"] and not Wild.is_gone(sim, "river_mouth", RIVER), "it grows back by itself, given time")

	# A plant of the player's own.
	Wild.clear(sim, "river_mouth", RIVER, now)
	bag.seeds = {"taro": 1, "mangrove": 1, "beach_hibiscus": 1}
	check(Wild.could_plant(sim, "river_mouth", RIVER) == [["seed", "taro"]], "taro can go there, and neither what stands in water nor what comes back by itself")
	var had := SaveFile.version_of(sim.state)
	var step := Wild.plant(sim, "river_mouth", RIVER, "seed", "taro", now)
	check(not step.is_empty() and not bag.seeds.has("taro") and Wild.is_young(sim, "river_mouth", RIVER), "a seed goes in and begins to grow")
	check(had < 5 and SaveFile.version_of(sim.state) == 5, "and an older build leaves this home alone")
	check(Wild.undo(sim, step) and bag.seeds.taro == 1 and Wild.is_bare(sim, "river_mouth", RIVER), "Undo gives the seed back")
	Wild.plant(sim, "river_mouth", RIVER, "seed", "taro", now)
	var takes: float = sim.content.plants.taro.grow_hours * 3600.0
	var young := Wild.dig_up(sim, "river_mouth", RIVER, now + takes * 0.75)
	check(bag.potted.size() == 1 and bag.potted[0].stage == 1 and absf(bag.potted[0].stage_ready_utc - takes * 0.25) < 2.0, "half grown, it can be dug up as it is: %s" % [bag.potted])
	check(Wild.undo(sim, young) and bag.potted.is_empty() and Wild.is_own(sim, "river_mouth", RIVER), "and Undo sets it back")
	Patches.shift(sim, -50.0)
	Wild.look_after(sim, now + takes)
	check(Patches.is_ready(sim, "river_mouth", RIVER, now + takes) and Patches.of(sim, "river_mouth")[RIVER] == "taro", "grown up it is there to be picked from")
	check(Patches.take(sim, "river_mouth", RIVER, now + takes).kind == "taro" and not Patches.is_ready(sim, "river_mouth", RIVER, now + takes), "and is")
	var read: Dictionary = JSON.parse_string(SaveFile.encode(sim.state))
	check(read.wild.river_mouth[RIVER].own == "taro", "it is saved")
	Wild.dig_up(sim, "river_mouth", RIVER, now + takes)
	check(sim.is_grown(bag.potted[0]) and Wild.is_bare(sim, "river_mouth", RIVER), "and it can be dug up again, whole")
	check(not Wild.plant(sim, "river_mouth", RIVER, "potted", "taro", now).is_empty() and Wild.own_at(sim, "river_mouth") == {RIVER: "taro"}, "a grown one stands there as it is")
	bag.seeds = {"taro": 1}
	Wild.clear(sim, "long_sand", "patch_flower", now)
	sim.state.places.get_or_add("long_sand", {"refills_utc": now + 9e6, "spots": [], "visits": 1})
	Wild.plant(sim, "long_sand", "patch_flower", "seed", "taro", now)
	Wild.look_after(sim, now + takes)
	check(Patches.of(sim, "long_sand").patch_flower == "taro", "the same goes for ground where a wild flower was")
	bag.seeds = {}
	bag.potted = []
	sim.state.wild = {}


## How much is drawn over these tiles.
func drawn_at(area: Shore, tile: Vector2i) -> float:
	var high := 0.0
	for node: Node in area.get_children() + area.get_children().reduce(func(all: Array, n: Node) -> Array: return all + n.get_children().filter(func(c: Node) -> bool: return c.has_meta("piece")), []):
		if node is MeshInstance3D and node.material_override == area._look.tall and node.mesh and node.mesh.get_surface_count() > 0:
			var a: Array = node.mesh.surface_get_arrays(0)
			if a[Mesh.ARRAY_CUSTOM1] == null:
				continue
			for i in a[Mesh.ARRAY_VERTEX].size():
				if Shore.tile_under(a[Mesh.ARRAY_CUSTOM1][i * 2], a[Mesh.ARRAY_CUSTOM1][i * 2 + 1]) == tile:
					high = maxf(high, a[Mesh.ARRAY_VERTEX][i].y)
	return high


func area_of(place: String) -> Shore:
	for area: Shore in main.shore.parts():
		if area.place == place:
			return area
	return null


func as_drawn() -> void:
	for each: Array in [["river_mouth", "river_mouth"], ["grass_shoulder", "grass_shoulder"], ["long_sand", "middle"], ["river_mouth", "green_pool"]]:
		var place: String = each[1]
		done_at(place)
		Revive.set_step(sim, "dunes", Revive.LAST, main.clock.now())
		sim.mark_seen("pool_way")
		await stand_on(each[0])
		await wait(1.0)
		var area := area_of(place)
		if area == null:
			for behind: Shore in main.shore.drawn():
				area = behind if behind.place == place else area
		check(area != null, "%s is there" % place)
		if area == null:
			continue
		var tiles: Array = Cuttings.TREES[place].keys().map(area.spot)
		var was := {}
		for id: String in Cuttings.TREES[place]:
			var tile := area.spot(id)
			was[id] = drawn_at(area, tile)
			var what: String = main.ashore._tree_on(area, tile)
			var seen := area.sights.any(func(s: Array) -> bool: return s[0] == Cuttings.TREES[place][id] and Shore.tile_under(s[1].x, s[1].z) == tile)
			check(was[id] > 0.5 and (what == Cuttings.TREES[place][id] or seen), "%s at %s stands where the list says: %.2f %s" % [id, place, was[id], what])
			sim.state.wild.get_or_add(place, {})[id] = {"t": main.clock.now(), "grows_utc": null}
		var others := {}
		for node: Node in area.get_children():
			if node is MeshInstance3D and node.material_override == area._look.tall and node.mesh and node.mesh.get_surface_count() > 0 and node.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM1] != null:
				others[node] = RenderingServer.mesh_get_surface(node.mesh.get_rid(), 0).get("lods", []).size()
		var from := Time.get_ticks_usec()
		main.ashore._lay_out(area)
		print("%s: clearing all took %.0f ms" % [place, (Time.get_ticks_usec() - from) / 1000.0])
		for id: String in Cuttings.TREES[place]:
			check(drawn_at(area, area.spot(id)) < 0.1, "%s at %s is gone" % [id, place])
		for node: MeshInstance3D in others:
			check(RenderingServer.mesh_get_surface(node.mesh.get_rid(), 0).get("lods", []).size() == others[node], "what is left keeps its simpler copies")
		check(not tiles.any(func(t: Vector2i) -> bool: return area.kinds.has(t)), "and nobody is told about them")
		print("%s reached: %s" % [place, tiles.map(func(t: Vector2i) -> bool: return main.shore.can_walk(t))])
		await picture("drawn_" + place)
		sim.state.wild = {}
		main.ashore._lay_out(area)
		for id: String in was:
			check(absf(drawn_at(area, area.spot(id)) - was[id]) < 0.01, "%s at %s stands there again" % [id, place])
		main.ashore.leave_now()
		main.set_mode(main.Mode.HOME)
		await wait(0.5)


func press(kind: String) -> void:
	await until(func() -> bool: return main.wild.tokens.any(func(t: Dictionary) -> bool: return t.kind == kind and t.at != Vector2.INF) and main.wild._out >= 1.0, "%s lies beside it" % kind, 10.0)
	await wait(0.4)
	for token: Dictionary in main.wild.tokens:
		if token.kind == kind:
			await tap_at(token.at)
			return


func by_touch() -> void:
	var bag: Dictionary = sim.state.bag
	bag.seeds = {"lilly_pilly": 1}
	bag.potted = []
	await stand_on("river_mouth")
	done_at("river_mouth")
	for there: Critters in main.wildlife.ashore.values():
		there.clear()
	var area: Shore = main.shore
	var tile := area.spot(RIVER)
	main.walker.enter(tile + Vector2i(2, 1), area.at, area.can_walk)
	main.view.recentre()
	await wait(1.5)
	main.hud.hush()
	main.walker.go([tile] as Array[Vector2i], true, main.ashore._look_at.bind(tile))
	await until(func() -> bool: return not main.walker.is_walking(), "getting to the tree")
	await wait(1.0)
	await picture("1_tree")
	await press("clear")
	await until(func() -> bool: return Wild.is_bare(sim, "river_mouth", RIVER), "Clear takes the tree away")
	await wait(1.2)
	check(area.can_walk(tile) and drawn_at(area, tile) < 0.1, "the ground is bare, and can be walked on")
	await picture("2_cleared")
	await press("back")
	await until(func() -> bool: return not Wild.is_gone(sim, "river_mouth", RIVER) and drawn_at(area, tile) > 1.0, "Undo stands it back")
	main.wild._forget()
	main.hud.hush()
	main.ashore._look_at(tile)
	await press("clear")
	await until(func() -> bool: return main.wild._id == "", "Undo goes by itself", 20.0)
	main.hud.hush()
	main.wild._look_at(area, RIVER)
	await until(func() -> bool: return main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind) == ["grow", "plant", "put"], "bare ground offers to let it grow, to plant there, or to put something there", 5.0)
	await wait(1.0)
	await picture("3_bare")
	await press("plant")
	await until(func() -> bool: return main.hud.cloth.open and not main.hud.cloth.things.is_empty(), "the satchel shows what could go in")
	await wait(1.0)
	await picture("4_choose")
	main.wild.act(main.hud.cloth.things[0])
	await until(func() -> bool: return Wild.is_own(sim, "river_mouth", RIVER), "it goes in")
	await wait(1.2)
	await picture("5_planted")
	sim.state.wild.river_mouth[RIVER].grows_utc = main.clock.now() + 0.5
	await until(func() -> bool: return area.patches.has(RIVER) and area.patches[RIVER].gift.visible, "and grows up", 10.0)
	main.hud.hush()
	main.wild.ask_patch(area, RIVER)
	await until(func() -> bool: return main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind) == ["pick", "dig"], "to be picked from or dug up", 5.0)
	await wait(1.2)
	await picture("6_grown")
	await press("dig")
	await until(func() -> bool: return bag.potted.size() == 1 and Wild.is_bare(sim, "river_mouth", RIVER), "and it comes home whole")
	await through_file()
