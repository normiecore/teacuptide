extends "res://tests/home_base.gd"
## Large things built in stages (core/stages.gd): the rules with something made up, then by touch in the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/stages_test.gd

const T0 := 1782000000.0
const SHED := {"kind": "furniture", "name": "Shed", "size": [2, 1], "phase": 1, "stages": [
	{"name": "The frame", "about": "It stands.", "cost": {"driftwood": 4}},
	{"name": "The roof", "about": "It is dry.", "cost": {"fibre": 5, "stone": 2}},
	{"name": "The door", "about": "It shuts.", "cost": {"driftwood": 1}, "after": [{"seen": "knocked"}]}]}


func play() -> void:
	every_stage()
	rules()
	special_pieces()
	await by_hand()


func every_stage() -> void:
	for m: String in Materials.SPECIAL:
		check(m in Materials.ALL and Patches.AT.get(Materials.SPECIAL[m][0], {}).merged(Patches.TIDES.get(Materials.SPECIAL[m][0], {})).has(Materials.SPECIAL[m][1]), "%s is a material and lies where something is found" % m)
	for m: String in Materials.ALL:
		var where: Dictionary = main.words.home.stuff_where
		check(main.words.home.stuff.has(m) and main.words.cards.stuff.has(m) and where.there_is.has(m) and where.what.has(m), "%s has its words" % m)
	var most := 0
	for id: String in main.content.objects:
		if not Stages.has(main.content, id):
			continue
		var stages := Stages.of(main.content, id)
		var been := []
		check(PartBuilt.has(id), "%s is drawn in stages" % id)
		for n in stages.size():
			var stage: Dictionary = stages[n]
			var what := "%s, stage %d" % [id, n + 1]
			check(stage.get("name", "") != "" and stage.get("about", "") != "", "%s says what it is" % what)
			been += stage.get("after", []) + (main.content.objects[id].get("after", []) if n == 0 else [])
			for m: String in stage.cost:
				if Stages.is_part(m):
					check(n > 0 and main.content.objects.has(m) and main.words.stages.things.has(m) and int(stage.cost[m]) > 0, "%s asks for %s, which can be made" % [what, m])
					continue
				check(m in Materials.PLAIN + Materials.MADE or been.has({"been": Materials.home_of(m)}), "%s asks for %s of somebody who knows where it is" % [what, m])
				check(m in Materials.ALL and int(stage.cost[m]) > 0 and (not Materials.SPECIAL.has(m) or int(stage.cost[m]) == 1), "%s asks for %s" % [what, m])
			for want: Dictionary in stage.get("after", []):
				check(Deeds.kind_of(want) != "", "%s waits for something there is: %s" % [what, want])
			var adds := ObjectModels.pieces("%s~+%d" % [id, n + 1]).size()
			check(adds >= 3 and adds <= 12, "%s goes up in a few pieces, not %d" % [what, adds])
			var tris := ObjectModels.whole(PartBuilt.shown(id, n + 1)).get_faces().size() / 3
			most = maxi(most, tris)
			print("%s: %d triangles" % [what, tris])


## The wheel for the rope walk lies at the caves while it is wanted, and never otherwise.
func special_pieces() -> void:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.mark_seen("made")
	s.state.places.sounding_caves = {"spots": [], "refills_utc": T0 + 9e6, "visits": 1}
	var walk := {"id": "rope_walk", "from_place": "long_sand", "skin": null, "uid": 9001, "tile": [1, 1], "turn": 0, "built": 2}
	s.state.home.items = [walk]
	check(Patches.at_tide(s, "sounding_caves", T0).patch_wood == "driftwood", "nobody sees the wheel before it is wanted")
	Patches.take(s, "sounding_caves", "patch_wood", T0)
	walk.built = 3
	check(Patches.at_tide(s, "sounding_caves", T0).patch_wood == "ship_wheel" and Patches.is_ready(s, "sounding_caves", "patch_wood", T0), "then it lies there, whatever was picked before")
	check(s.where_is("ship_wheel", T0).place == "sounding_caves" and s.where_is("ship_wheel", T0).how != "later", "and it can be asked for")
	check(Patches.take(s, "sounding_caves", "patch_wood", T0).kind == "ship_wheel" and int(s.state.bag.materials.ship_wheel) == 1, "it goes into the satchel")
	check(Patches.at_tide(s, "sounding_caves", T0).patch_wood == "driftwood" and not Patches.is_ready(s, "sounding_caves", "patch_wood", T0), "there is no second one, and the wood is still coming back")
	check(not Materials.can_give("ship_wheel"), "it can't be given away")
	Stages.put_in(s, walk, T0)
	check(Stages.wants(s, walk).has("rope") and Patches.at_tide(s, "sounding_caves", T0).patch_wood == "driftwood", "nor once it has been put in")


func page() -> StagePage:
	return main.stages.page


func token(kind: String) -> int:
	return main.arrange.tokens.find_custom(func(t: Dictionary) -> bool: return t.kind == kind)


func build_on(id: String) -> void:
	await until(func() -> bool: return token("build") >= 0 and main.arrange.token_at(main.arrange.tokens[token("build")].at) >= 0, "Build on lies beside it")
	await wait(0.3)
	await picture("beside_%d" % Stages.built(thing(id)))
	await tap_at(main.arrange.tokens[token("build")].at)
	await until(func() -> bool: return page() != null, "it opens the tray")


func by_hand() -> void:
	sim.mark_seen("planks_used")
	sim.mark_seen("tokens")
	for place: String in ["river_mouth", "sounding_caves"]:
		sim.state.places.get_or_add(place, {"spots": [], "refills_utc": 0.0}).visits = 1
	sim.state.bag.materials = {"driftwood": 5, "fibre": 4}
	put("site_rope_walk", Vector2i(2, 2))
	await wait(0.6)
	await picture("site")
	await tap_thing("site_rope_walk", Vector3(0, 0.2, 0))
	await until(func() -> bool: return int(sim.state.bag.materials.fibre) == 0, "what there is goes in")
	await wait(1.5)
	await picture("site_part")
	sim.state.bag.materials.fibre = 40
	await tap_thing("site_rope_walk", Vector3(0, 0.2, 0))
	await until(func() -> bool: return thing("rope_walk").size() > 0, "with the rest of it, it is a rope walk")
	await wait(2.0)
	await picture("stage_1")
	check(not main.stages.can_build(thing("rope_walk")), "nothing is said of a roof before any rope")
	await tap_thing("rope_walk", Vector3(0, 0.8, 0))
	var yard := func() -> YardPage: return main.furniture.sets.yard.page
	await until(func() -> bool: return yard.call() != null, "a touch opens it")
	await wait(1.2)
	await picture("load")
	check(yard.call().could == 2, "two coils at a time, to begin with")
	await tap_at(yard.call().button_box().get_center())
	check(int(sim.state.bag.materials.fibre) == 28, "for six bundles of grass")
	await wait(1.6)
	await picture("twisting")
	thing("rope_walk").look.done_utc = main.clock.now() - 1.0
	await wait(1.5)
	await picture("coils")
	await until(func() -> bool: return int(sim.state.bag.materials.get("rope", 0)) == 2, "the rope comes over by itself")
	sim.state.bag.materials.merge({"fibre": 7, "planks": 1}, true)
	await tap_thing("rope_walk", Vector3(0, 0.8, 0))
	await until(func() -> bool: return yard.call() != null, "a touch opens it again")
	await wait(0.6)
	await tap_at(Vector2(195, 160))  # Out in the world, which closes it.
	await until(func() -> bool: return yard.call() == null, "and it closes")
	await build_on("rope_walk")
	await wait(1.2)
	await picture("tray")
	check(page().lacks() == {"planks": 2, "fibre": 5} and page().can_give, "it says what is missing: %s" % [page().lacks()])
	await tap_at(page().cell_box(page().kinds.find("planks")).get_center())
	check("planks" in page().help.to_lower(), "and where that comes from: %s" % page().help)
	await tap_at(page().button_box().get_center())
	await until(func() -> bool: return page() == null and Stages.given(thing("rope_walk"), "fibre") == 7, "what there is goes in")
	await wait(2.0)
	await picture("stage_1_part")
	main.walker.go([main.walker.tile + Vector2i(1, 0), main.walker.tile + Vector2i(-1, 0)] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker._t > 0.0, "the player sets off")
	main.stages.open(thing("rope_walk"))
	await wait(1.0)
	check(page() != null and not main.walker.is_walking(), "opened in the middle of a step, it stays open")
	main.stages.close()
	await wait(0.5)
	await build_on("rope_walk")
	check(page() != null and not page().can_give, "there is nothing more to put in")
	await wait(1.0)
	await picture("tray_none")
	await tap_at(page().button_box().get_center())
	check(page().help != "", "and it says where to go: %s" % page().help)
	await tap_at(page().closer())
	await until(func() -> bool: return page() == null and not main.hud.framing, "the button puts the tray away")
	for n: int in [2, 3, 4]:
		var cost: Dictionary = Stages.next(main.content, thing("rope_walk")).cost
		sim.state.bag.materials = cost.duplicate()
		main.hands.keep_warm(int(thing("rope_walk").uid))
		await build_on("rope_walk")
		check(page().lacks().is_empty(), "there is enough")
		await wait(1.0)
		await picture("tray_%d" % n)
		await tap_at(page().button_box().get_center())
		await until(func() -> bool: return Stages.built(thing("rope_walk")) == n, "stage %d is built" % n)
		await wait(2.0)
		await picture("stage_%d" % n)
	check(Stages.is_whole(main.content, thing("rope_walk")) and not main.stages.can_build(thing("rope_walk")), "then it is whole")
	check(Deeds.met(sim, main.content.objects.hanging_bridge.after), "and a bridge can be hung")
	sim.state.home.items = []
	main.home.refresh()
	for id: String in ["swing_bench", "awning", "net_bed", "hanging_bridge"]:
		put(id, Vector2i(2, 2))
		await wait(1.0)
		await picture(id)
		main._touch_thing(thing(id))
		await until(func() -> bool: return main.person.action in PersonModel.SEATS and not main.walker.is_walking(), "somebody can be on the %s" % id)
		await wait(2.0)
		await picture(id + "_on")
		main.walker.stop()
		sim.state.home.items = []
		main.home.refresh()
		await wait(0.5)


func rules() -> void:
	var content := Content.new()
	content.objects.shed = SHED.duplicate(true)
	Sites.add_to(content.objects)
	var s := Sim.new(content, 7)
	s.start_new(T0)
	var happened := []
	s.happened.connect(func(kind: String, id: String) -> void:
		if kind == "built":
			happened.append(id))
	check(content.objects.shed.cost == {"driftwood": 4} and content.objects.has("site_shed"), "it costs its first stage, and can be begun with nothing")
	var shed := {"id": "site_shed", "from_place": "long_sand", "skin": null, "uid": 9001, "tile": [1, 1], "turn": 0}
	s.state.home.items = [shed]
	s.state.bag.materials = {"driftwood": 4, "fibre": 3, "stone": 9}
	check(Stages.built(shed) == 0 and not Stages.is_open(s, shed), "none of it is done while it is marked out")
	Stages.put_in(s, shed, T0)
	check(shed.id == "shed" and Stages.built(shed) == 1 and not shed.has("given"), "the first stage makes it the thing")
	check(Stages.wants(s, shed) == {"fibre": 5, "stone": 2} and Stages.is_open(s, shed), "and then it wants the second")
	check(Stages.put_in(s, shed, T0) == {"fibre": 3, "stone": 2} and int(s.state.bag.materials.stone) == 7, "some of it goes in")
	check(Stages.wants(s, shed) == {"fibre": 2} and Stages.built(shed) == 1 and Stages.put_in(s, shed, T0).is_empty(), "and it says what is left")
	check(not Deeds.met(s, [{"built": "shed", "n": 2}]) and Deeds.met(s, [{"built": "shed", "n": 1}]), "the second isn't done")
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 60)
	check(Stages.wants(again, again.by_uid(9001)) == {"fibre": 2}, "a save keeps it")
	again.put_away(again.by_uid(9001))
	var stored: Array = again.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "shed")
	check(stored.size() == 1 and Stages.given(stored[0], "fibre") == 3, "and so does the satchel")
	s.state.bag.materials.fibre = 2
	Stages.put_in(s, shed, T0)
	check(Stages.built(shed) == 2 and happened == ["shed:2"] and Deeds.met(s, [{"built": "shed", "n": 2}]), "the second is done, and heard of")
	check(not Stages.is_open(s, shed) and Stages.standing(s).is_empty() and Stages.put_in(s, shed, T0).is_empty(), "nobody hears of the third yet")
	s.mark_seen("knocked")
	check(Stages.standing(s, "shed") == shed, "until they can")
	Stages.put_in(s, shed, T0)
	s.state.bag.materials.driftwood = 1
	Stages.put_in(s, shed, T0)
	check(Stages.is_whole(content, shed) and Stages.next(content, shed).is_empty(), "then it is whole")
	check(Stages.tidy(content, "shed", {"built": 99, "given": {"stone": 5}}) == {"built": 3}, "a friend's phone can't make it more than that")
	check(Stages.tidy(content, "shed", {"built": 1, "given": {"stone": 50, "gold": 3}}) == {"built": 1, "given": {"stone": 2}}, "nor put in what it doesn't want")
	for bad: Variant in ["x", 0, [], null]:
		var broken := {"id": "shed", "built": bad, "given": {"stone": "x", "fibre": 1}}
		Stages.mend(broken, PackedStringArray())
		check(Stages.built(broken) == 1 and broken.given == {"fibre": 1}, "a damaged one is mended: %s" % [bad])
	content.objects.shed.stages.append({"name": "The floor", "about": "It is yours.", "cost": {"stone": 1, "clay_tile": 3}})
	for of: String in ["wattle", "banksia"]:
		s.state.bag.stored_items.append({"id": "clay_tile", "from_place": "long_sand", "skin": null, "look": {"glaze": of}})
	s.state.bag.materials.stone = 1
	check(Stages.put_in(s, shed, T0) == {"stone": 1, "clay_tile": 2} and s.stored_count("clay_tile") == 0 and Stages.wants(s, shed) == {"clay_tile": 1}, "things the player made go in, too")
	check(Stages.parts(shed, "clay_tile").map(func(t: Dictionary) -> String: return t.look.glaze) == ["banksia", "wattle"], "and stay what they are")
	var hurt := {"id": "shed", "parts": [{"id": "clay_tile"}, 3, {"look": {}}]}
	Layered.mend(hurt, PackedStringArray())
	check(hurt.parts == [{"id": "clay_tile"}], "a damaged one is left out")
	PartBuilt.many.erase("shed")
