extends "res://tests/home_base.gd"
## The tiled table, the captain's chest and the canopy bed: what goes into them, the pattern laid by touch, the lid, and that
## everything comes back. godot --headless --path game --fixed-fps 160 -s res://tests/inlay_test.gd. ONLY=pattern does one part.

const GLAZES := ["pigface", "wattle", "blue_glory", "ginger"]


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["rules", "damage", "pictures_of", "made", "pattern", "meal", "chest", "chest_away", "bed"]:
		sim.state.home.items = []
		main.arrange.clear()
		sim.state.kitchen.dishes = {"roast_taro": 2}
		sim.state.bag.stored_items = []
		sim.state.bag.keepsakes = []
		main.home.refresh()
		await call(part)


func tile(glaze: String) -> Dictionary:
	return {"id": "clay_tile", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("tiles"), "glaze": glaze})}


func inlay() -> Node:
	return main.furniture.sets.inlay


## A table made of four different tiles, by the same rules as from the satchel.
func table_at(at: Vector2i, turn := 0) -> Dictionary:
	Patterns.learn(sim, "tiled_table", main.clock.now())
	sim.state.bag.materials.planks = 4
	for glaze: String in GLAZES:
		sim.state.bag.stored_items.append(tile(glaze))
	check(sim.make("tiled_table"), "a table is made of four tiles")
	var out := sim.place_stored("tiled_table", at, turn, main.clock.now())
	check(not out.is_empty(), "there is room for it")
	main.home.refresh()
	return out


func rules() -> void:
	var faces := GLAZES.map(func(g: String) -> Dictionary: return TileLay.face(tile(g).look))
	for which in TileLay.READY:
		for some: Array in [faces, faces.slice(0, 1), [faces[0], faces[1], faces[0], faces[1]], []]:
			check(TileLay.is_one(TileLay.ready(which, some)), "ready pattern %d is one, of %d tiles" % [which, some.size()])
	var lay := TileLay.ready(0, faces)
	var seen := {}
	for i in 8:
		seen[lay[3]] = true
		lay = TileLay.next(lay, 3, faces)
	check(seen.size() == 8 and lay == TileLay.ready(0, faces), "a square goes through four tiles two ways and comes round: %s" % [seen.keys()])
	seen = {}
	for i in TileLay.READY:
		seen[str(lay)] = true
		lay = TileLay.another(lay, faces)
	check(seen.size() == TileLay.READY, "another way goes through all of them")
	check(TileLay.another(TileLay.ready(0, faces.slice(0, 1)), faces.slice(0, 1)) != TileLay.ready(0, faces.slice(0, 1)), "even with four tiles alike there is another way")
	for bad: Variant in [null, "x", [], [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 3, 4, 5, 6, 16], [0, 1, 2, 3, 4, 5, 6, -1], [0, 1, 2, 3, 4, 5, 6, 0.5], [0, 1, 2, 3, 4, 5, 6, NAN], [0, 1, 2, 3, 4, 5, 6, "a"]]:
		check(not TileLay.is_one(bad), "%s is no pattern" % [bad])
	check(TileLay.is_one([0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 15.0]), "a saved one is")
	check(Friends._tidy_look({"id": "tiled_table", "look": {"lay": [0, 1, 2, 3, 4, 5, 6, 7]}}).get("lay") is Array, "friends see it")
	check(not Friends._tidy_look({"id": "tiled_table", "look": {"lay": [0, 1, 2, 3, 4, 5, 6, 99]}}).has("lay"), "and nothing that is no pattern")


## Whatever was damaged is drawn as something, and mended.
func damage() -> void:
	for bad: Variant in [null, 3, "x", {}, {"lay": 3}, {"lay": [1]}, {"stripes": 5}, {"stripes": [4, "no_such", null]}]:
		for parts: Variant in [null, 5, [], [4], [{}], [{"id": "clay_tile"}], [{"id": "clay_tile", "look": 4}], [{"id": "patchwork", "sewn": 5}], [{"id": "ship_compass", "look": "x"}]]:
			for id: String in ["tiled_table", "captains_chest", "canopy_bed"]:
				var thing := {"id": id, "look": bad, "parts": parts}
				if parts is int or parts is Array and not parts.is_empty() and parts[0] is int:  # Layered.mend takes those out before anything is drawn.
					var said := PackedStringArray()
					Layered.mend(thing, said)
				var mesh := ObjectModels.get_mesh(id, FurnitureModels.dye_of(thing))
				check(mesh != null and mesh.get_surface_count() == 1, "%s is drawn with %s and %s" % [id, bad, parts])
	for own: String in ["", "{", "5", "{\"tiles\": 4, \"lay\": 5}", "{\"tiles\": [3], \"find\": \"nothing\", \"stripes\": 4, \"sewn\": 5}"]:
		for id: String in ["tiled_table", "captains_chest", "captains_chest__lid", "canopy_bed", "canopy_bed~bare"]:
			check(ObjectModels.get_mesh(id, "~" + own) != null, "%s is drawn from %s" % [id, own])
	var said := PackedStringArray()
	var broken := {"id": "tiled_table", "look": {"lay": [1, 2]}}
	Mend._look(broken, said)
	check(not broken.look.has("lay") and not said.is_empty(), "a broken pattern is taken off")


## How many triangles each has, with the most that can be in it.
func pictures_of() -> void:
	var many := func(thing: Dictionary) -> int:
		var own := FurnitureModels.dye_of(thing)
		var out := ObjectModels.get_mesh(thing.id, own).surface_get_array_index_len(0) / 3
		for part: String in FurnitureModels.moves(thing.id):
			out += ObjectModels.get_mesh(thing.id + "__" + part, own).surface_get_array_index_len(0) / 3
		return out
	var all := [{"id": "tiled_table", "parts": GLAZES.map(tile)}, {"id": "canopy_bed", "look": {"stripes": ["blue_glory", "wattle", "white", "pigface", "ginger"]}, "parts": [{"id": "patchwork", "sewn": SewingModels.SAMPLE}]}, {"id": "canopy_bed", "look": {"stripes": ["wattle"]}}]
	for find: String in sim.content.objects.captains_chest.parts[0].of:
		check(find in Shelf.FINDS, "%s is a find" % find)
		all.append({"id": "captains_chest", "parts": [{"id": find}]})
	for one: Dictionary in all:
		var n: int = many.call(one)
		print("%s of %s: %d triangles" % [one.id, one.get("parts", [{"id": "nothing"}])[0].id, n])
		check(n <= 4000, "%s is light enough" % one.id)
	for i in 60:
		ObjectModels.get_mesh("tiled_table", FurnitureModels.dye_of({"id": "tiled_table", "look": {"lay": [i % 16, i / 16, 0, 0, 0, 0, 0, 0]}}))
	check(ObjectModels._made.keys().filter(func(k: String) -> bool: return k.begins_with("tiled_table:~")).size() <= 25, "a pattern that was tried isn't kept for ever")


## Everything that went in comes back.
func made() -> void:
	var table := table_at(Vector2i(1, 1))
	var were := GLAZES.map(tile)
	check(TileLay.tiles(table).size() == 4, "its four tiles are in it")
	table.look = {"lay": TileLay.ready(3, [])}
	main.arrange.put_away([table])
	await wait(1.0)
	check(sim.stored_count("tiled_table") == 1, "it can be put away")
	check(sim.next_stored("tiled_table").get("look", {}).get("lay") == TileLay.ready(3, []), "with its pattern")
	sim.unmake("tiled_table")
	var back: Array = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "clay_tile")
	check(back.size() == 4 and were.all(func(w: Dictionary) -> bool: return back.any(func(b: Dictionary) -> bool: return b.look == w.look)), "taken apart, it gives back the same four tiles")
	check(int(sim.state.bag.materials.get("planks", 0)) == 4, "and its planks")


func pattern() -> void:
	var table := table_at(Vector2i(2, 2))
	var before := TileLay.of(table)
	main.hands.keep_warm(int(table.uid))
	await wait(2.0)
	await token("pattern")
	await until(func() -> bool: return inlay().is_laying(), "the pattern is shown close by")
	await until(func() -> bool: return main.close.has_view() and not main.view.is_leaving(), "the view has come")
	await wait(1.0)
	await picture("pattern")
	for square in [0, 5, 7]:
		var on: Vector3 = main.home.things[int(table.uid)].global_transform * Vector3((square % 4 + 0.5) * 0.43 - 0.86, 0.685, (square / 4 + 0.5) * 0.40 - 0.40)
		var at: Vector2 = main.view.unproject_position(on)
		check(at.x > 20 and at.x < 370 and at.y > 60 and at.y < 640, "square %d can be reached: %s" % [square, at])
		check(inlay().square_at(at) == square, "a touch there means that square")
		await tap_at(at)
		await wait(0.4)
		check(TileLay.of(table)[square] == TileLay.next(before, square, TileLay.tiles(table))[square], "a touch lays the next tile on square %d" % square)
	await wait(0.6)
	check(main.arrange.tokens.all(func(t: Dictionary) -> bool: return t.at.y > 560.0), "the buttons lie under the table")
	await picture("pattern_touched")
	await token("undo_lay")
	await until(func() -> bool: return TileLay.of(table) == before and not table.look.has("lay"), "undo puts it as it was")
	await token("other_way")
	await until(func() -> bool: return TileLay.of(table) == TileLay.ready(1, TileLay.tiles(table)), "one touch lays a whole pattern")
	await wait(0.6)
	await picture("pattern_other")
	await token("keep")
	await until(func() -> bool: return not inlay().is_laying(), "and it is kept")
	check(TileLay.of(table) == TileLay.ready(1, TileLay.tiles(table)), "as it was laid")
	await until(func() -> bool: return not main.close.has_view() and not main.view.is_leaving(), "the view goes back")
	await wait(1.5)
	var read: Dictionary = JSON.parse_string(JSON.stringify(table))
	check(TileLay.of(read) == TileLay.of(table), "it is the same once saved")
	await token("pattern")
	await until(func() -> bool: return inlay().is_laying() and not main.view.is_leaving() and main.close.has_view(), "it opens again")
	await wait(1.0)
	await tap_at(Vector2(30, 420))
	await until(func() -> bool: return not inlay().is_laying(), "a touch beside it ends it")
	await wait(2.0)


## Presses the round button of a kind once it is there.
func token(kind: String) -> void:
	await until(func() -> bool: return main.arrange._out >= 1.0 and main.arrange.tokens.any(func(t: Dictionary) -> bool: return t.kind == kind), "there is a button for %s" % kind)
	var found: Array = main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == kind)
	if not found.is_empty():
		await wait(0.5)
		await tap_at(found[0].at)


func meal() -> void:
	table_at(Vector2i(2, 2))
	put("dining_chair", Vector2i(3, 3))
	await tap_thing("tiled_table", Vector3(0, 0.68, 0))
	await until(func() -> bool: return main.hud.cloth.open, "a touch lays out the dishes")
	await tap_on_cloth("dish", "roast_taro")
	await until(func() -> bool: return Holds.count(thing("tiled_table")) == 1, "one is on the table")
	await wait(0.6)
	await picture("meal")
	await until(func() -> bool: return not main.hud.cloth.act.is_empty(), "there is a button to press")
	await tap_act()
	await until(func() -> bool: return main.person.eating > 0.0, "they sit down and eat", 30.0)
	await until(func() -> bool: return Holds.count(thing("tiled_table")) == 0, "the empty bowl clears itself away", 30.0)
	check("tiled_table" in Meals.TABLES, "tea can be served on it")


func pot(glaze: String) -> Dictionary:
	return {"id": "clay_pot", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("pot"), "glaze": glaze})}


func open_chest() -> Dictionary:
	await tap_thing("captains_chest", Vector3(0, 0.5, 0.2))
	await until(func() -> bool: return main.shelf.is_on(), "a touch opens the chest")
	await until(func() -> bool: return main.home.part_of(int(thing("captains_chest").uid), "lid").rotation.x < -1.2, "the lid is up")
	return thing("captains_chest")


func chest() -> void:
	sim.state.bag.stored_items = [pot("white")]
	sim.state.bag.keepsakes = ["k_sea_glass"]
	put("captains_chest", Vector2i(2, 2))
	var mine: Dictionary = await open_chest()
	await tap_on_cloth("keepsake", "k_sea_glass")
	await until(func() -> bool: return Shelf.shows(mine) == ["k_sea_glass"], "a find goes in")
	var key := Sim.look_key(pot("white"))
	var there: Array = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.get("key", "") == key or t.get("id", "") == "clay_pot")
	check(there.size() == 1, "the pot can go in too")
	if there.size() == 1:
		await tap_at(main.hud.cloth.middle_of(main.hud.cloth.things.find(there[0])))
	await until(func() -> bool: return Shelf.pots(mine).size() == 1, "and it does")
	check(sim.state.bag.keepsakes.is_empty() and sim.stored_count("clay_pot") == 0, "neither is in the satchel now")
	await wait(1.2)
	await picture("chest_open")
	var node: Node3D = main.home.things[int(mine.uid)]
	var inside := node.get_child_count()
	await tap_at(Vector2(195, 60))
	await until(func() -> bool: return not main.shelf.is_on() and Shelf.is_shut(mine), "a touch beside it shuts the lid")
	await wait(1.0)
	node = main.home.things[int(mine.uid)]
	check(node.get_child_count() == inside - 2 and is_zero_approx(node.get_node("lid").rotation.x), "what is in it isn't drawn while it is shut")
	await picture("chest_shut")
	await open_chest()
	check(main.home.things[int(mine.uid)].get_child_count() == inside, "and lies there when it opens again")
	main.shelf.take(mine, 0)
	await until(func() -> bool: return sim.state.bag.keepsakes == ["k_sea_glass"] and Shelf.shows(mine).is_empty(), "the find comes out again")
	main.hud.cloth.open = false
	await until(func() -> bool: return Shelf.is_shut(mine), "it shuts when the tray goes down")
	await wait(1.5)


## Put away with things in it and a find in its lid.
func chest_away() -> void:
	sim.state.bag.stored_items = [pot("ginger")]
	sim.state.bag.keepsakes = ["k_spoon"]
	var mine := put("captains_chest", Vector2i(2, 2))
	mine.parts = [{"id": "sea_globe", "from_place": "long_sand", "skin": null}]
	Shelf.set_at(sim, mine, 0, "keepsake", "k_spoon")
	Shelf.set_at(sim, mine, 5, "stored", Sim.look_key(pot("ginger")))
	var read: Dictionary = JSON.parse_string(JSON.stringify(mine))
	check(Shelf.shows(read) == ["k_spoon"] and Shelf.pots(read).size() == 1, "what is in it is saved")
	main.home.refresh()
	await open_chest()
	await wait(0.6)
	await picture("chest_find")
	main.hud.cloth.open = false
	main.arrange.put_away([thing("captains_chest")])
	await wait(1.5)
	check(sim.stored_count("captains_chest") == 1 and Shelf.open_chest == -1, "it can be put away")
	check(sim.state.bag.keepsakes == ["k_spoon"] and sim.stored_count("clay_pot") == 1, "what was in it is in the satchel")
	check(sim.next_stored("captains_chest").parts[0].id == "sea_globe", "and what is set in the lid stays there")


func bed() -> void:
	var one := put("canopy_bed", Vector2i(2, 2))
	one.look = {"stripes": ["blue_glory", "white"]}
	one.parts = [{"id": "patchwork", "from_place": "long_sand", "skin": null, "sewn": SewingModels.SAMPLE}]
	main.home.refresh()
	await wait(1.0)
	await picture("bed")
	await tap_thing("canopy_bed", Vector3(0, 0.5, 0))
	await until(func() -> bool: return main.person.action == "lie", "a touch lies them down", 30.0)
	await wait(1.0)
	main.hud.close()
	await wait(1.0)
	await picture("bed_lying")
	check("canopy_bed" in Blankets.BEDS and Linen.FROM.has("canopy_bed"), "it has bedclothes like a bed")
	for part: String in ["", "~bare"]:
		check(ObjectModels.get_mesh("canopy_bed" + part, FurnitureModels.dye_of(one)).get_aabb().end.y < House.TALL, "it fits under a roof")
