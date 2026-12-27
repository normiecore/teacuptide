extends SceneTree
## Things made of things somebody made (core/layered.gd): the parts go in as they are, stay as they are, and come back.

const T0 := 1790000000.0
var failed := 0


func check(yes: bool, what: String) -> void:
	if not yes:
		failed += 1
		print("FAILED  ", what)


func _initialize() -> void:
	var content := Content.new()
	content.objects.test_lamp = {"id": "test_lamp", "name": "Lamp", "phase": "first", "cost": {"wax": 2}, "tags": ["lantern"], "parts": [{"of": ["clay_pot", "clay_vase"]}, {"of": ["clay_cup"], "n": 2}]}
	var sim := Sim.new(content, 1)
	sim.start_new(T0)
	sim.state.bag.stored_items = []
	sim.state.bag.materials = {"wax": 2}
	check(not sim.can_make("test_lamp"), "it can be made of nothing")
	var pot := {"id": "clay_pot", "from_place": "long_sand", "skin": null, "look": {"glaze": "white"}}
	var vase := {"id": "clay_vase", "from_place": "long_sand", "skin": null, "look": {"glaze": "ginger"}}
	var cups := [{"id": "clay_cup", "from_place": "x", "skin": null, "look": {"glaze": "a"}}, {"id": "clay_cup", "from_place": "x", "skin": null, "look": {"glaze": "b"}}]
	sim.state.bag.stored_items = [pot, vase, cups[0]].duplicate(true)
	check(not sim.can_make("test_lamp"), "one cup does for two")
	sim.state.bag.stored_items.append(cups[1].duplicate(true))
	var before: Array = sim.state.bag.stored_items.duplicate(true)
	sim.state.wanted_parts = {"test_lamp": [Sim.look_key(pot)]}
	check(sim.make("test_lamp"), "it can't be made")
	var lamp: Dictionary = sim.next_stored("test_lamp")
	check(lamp.parts.size() == 3 and lamp.parts[0] == pot, "the pot they chose isn't in it: %s" % [lamp])
	check(sim.stored_count("clay_vase") == 1 and sim.stored_count("clay_cup") == 0 and sim.stored_count("clay_pot") == 0, "the wrong things were taken")
	check(int(sim.state.bag.materials.wax) == 0, "the wax is still there")
	sim.unmake("test_lamp")
	var after: Array = sim.state.bag.stored_items
	check(after.size() == before.size() and before.all(func(b: Dictionary) -> bool: return b in after), "not everything came back as it was: %s" % [after])
	check(int(sim.state.bag.materials.wax) == 2, "the wax didn't come back")
	content.objects.test_bed = {"id": "test_bed", "name": "Bed", "phase": "first", "cost": {}, "tags": [], "parts": [{"of": ["clay_cup"]}, {"of": ["clay_vase"], "maybe": true}]}
	check(sim.make("test_bed") and sim.next_stored("test_bed").parts.size() == 1, "it took what nobody chose")
	sim.unmake("test_bed")
	sim.state.wanted_parts = {"test_bed": ["", Sim.look_key(vase)]}
	check(sim.make("test_bed") and sim.next_stored("test_bed").parts.size() == 2, "it left out what was chosen as well")
	content.objects.test_light = {"id": "test_light", "name": "Light", "phase": "first", "cost": {"wax": 1}, "tags": [], "parts": [{"of": ["clay_cup"]}, {"of": ["flower"], "n": 2}, {"of": ["dish:toasted_coconut"]}]}
	sim.state.bag.stored_items = [cups[0].duplicate(true)]
	sim.state.bag.gifts = {"pigface": 1}
	sim.state.kitchen.dishes = {"toasted_coconut": 2}
	check(not sim.can_make("test_light"), "one flower does for two")
	sim.state.bag.gifts = {"pigface": 2, "taro": 1}
	var had := JSON.stringify([sim.state.bag, sim.state.kitchen.dishes], "", true)
	check(sim.make("test_light") and sim.next_stored("test_light").parts.map(func(p: Dictionary) -> String: return p.id) == ["clay_cup", "gift:pigface", "gift:pigface", "dish:toasted_coconut"], "flowers and food didn't go in: %s" % [sim.next_stored("test_light")])
	check(not sim.state.bag.gifts.has("pigface") and Kitchen.bowls(sim, "toasted_coconut") == 1, "or weren't taken")
	var spots: Array = sim.tiles_of("terrace_1").filter(func(t: Vector2i) -> bool: return sim.can_place("lantern", t, 0))
	var light: Dictionary = sim.next_stored("test_light")
	light.id = "lantern"
	light.erase("fresh")
	var stands := sim.place_stored("lantern", spots[0], 0, T0)
	stands.id = "test_light"
	check(Layered.take_apart(sim, stands) and sim.stored_count("test_light") == 0, "it can't be taken apart where it stands")
	sim.state.bag.gifts = {"pigface": int(sim.state.bag.gifts.pigface), "taro": 1}
	check(JSON.stringify([sim.state.bag, sim.state.kitchen.dishes], "", true) == had, "not everything came back:\n%s\n%s" % [had, JSON.stringify([sim.state.bag, sim.state.kitchen.dishes], "", true)])
	_prices(content, sim)
	_from_friends()
	var hung := {"home": {"items": [{"id": "hung_framed_painting"}]}}
	check(Hanging.since(hung) == 6 and Hanging.since({"home": {"items": [{"id": "hung_painting"}]}}) == 4, "builds that don't know what hangs there leave the home alone")
	print("layered: %s" % ("ok" if failed == 0 else "%d failed" % failed))
	quit(mini(failed, 1))


## What a price shows beside materials, and going through the ways to put a thing together.
func _prices(content: Content, sim: Sim) -> void:
	var tile := func(glaze: String) -> Dictionary: return {"id": "clay_tile", "from_place": "long_sand", "skin": null, "look": {"glaze": glaze}}
	sim.state.wanted_parts = {}
	sim.state.bag.stored_items = [tile.call("white"), tile.call("white"), tile.call("ginger")]
	check(Layered.wants(content, "tiled_table") == {"of:clay_tile": 4} and Layered.short(sim, "tiled_table") == {"of:clay_tile": 1}, "one tile is still missing")
	check(Layered.ways(sim, "tiled_table").is_empty() and Layered.other_way(sim, "tiled_table").is_empty(), "with too few there is nothing to choose")
	sim.state.bag.stored_items.append(tile.call("taro"))
	check(Layered.short(sim, "tiled_table").is_empty() and Layered.most(sim, "tiled_table") == 1 and Layered.ways(sim, "tiled_table").size() == 1, "four of four is one way")
	sim.state.bag.stored_items.append(tile.call("wattle"))
	var ways := Layered.ways(sim, "tiled_table")
	check(ways.size() > 1 and ways.size() <= 5, "five give a few ways: %d" % ways.size())
	var seen := {}
	for i in ways.size():
		var now := Layered.chosen(sim, "tiled_table")
		now.sort()
		seen[now] = true
		Layered.choose(sim, "tiled_table", Layered.other_way(sim, "tiled_table"))
	check(seen.size() == ways.size(), "one button goes through all of them: %d of %d" % [seen.size(), ways.size()])
	sim.state.bag.stored_items = [{"id": "patchwork", "from_place": "x", "skin": null, "sewn": "aa"}]
	check(Layered.wants(content, "canopy_bed").is_empty() and Layered.chosen(sim, "canopy_bed") == [""], "a patchwork is never asked for")
	Layered.choose(sim, "canopy_bed", Layered.other_way(sim, "canopy_bed"))
	check(Layered.as_made(sim, "canopy_bed").parts.size() == 1, "it can be laid on the bed")
	Layered.choose(sim, "canopy_bed", Layered.other_way(sim, "canopy_bed"))
	check(Layered.as_made(sim, "canopy_bed").parts.is_empty(), "and left off again")
	for id: String in content.objects:
		for key: String in Layered.wants(content, id):
			if not id.begins_with("test_"):
				check(key.trim_prefix(Layered.MARK) in words().home.part_where, "%s says where to get %s" % [id, key])


func words() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))


## Whatever another phone says a thing is made of, only what belongs in it gets through.
func _from_friends() -> void:
	var cup := {"id": "clay_cup", "look": Pottery.tidy({"rings": Pottery.form("cup"), "glaze": "white"}), "note": "hello"}
	var got: Array = Friends.story_of({"id": "tea_box", "parts": [cup, {"id": "tea_dresser"}, 4, cup, cup]}).get("parts", [])
	check(got.size() == 2 and got.all(func(p: Dictionary) -> bool: return p.id == "clay_cup" and p.look.glaze == "white" and not p.has("note")), "two cups, as they were made: %s" % [got])
	check(not Friends.story_of({"id": "lantern", "parts": [cup]}).has("parts") and not Friends.story_of({"id": "tea_box", "parts": "x"}).has("parts"), "and nothing where nothing belongs")
	var framed: Dictionary = Friends.story_of({"id": "framed_painting", "parts": [{"id": "painting", "look": {"painting": "p1"}}]})
	check(framed.parts.size() == 1 and not "p1" in JSON.stringify(framed), "a frame, and not the picture in it")
	var lit: Array = Friends.story_of({"id": "paper_lantern", "parts": [{"id": "gift:pigface"}, {"id": "gift:not_a_flower"}]}).get("parts", [])
	check(lit == [{"id": "gift:pigface"}], "flowers there are: %s" % [lit])
