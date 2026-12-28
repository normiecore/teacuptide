extends SceneTree
## Checks the data and models of everything in data/home, and how fast it arrives. Draws nothing. Run with:
## godot --headless --path game -s res://tests/furniture_test.gd

const DAY := 86400.0
const START := 1_798_000_000.0
const SEAMS := 0.16  ## How far a thing may reach over the edge of its tiles, in metres.
var failures := 0
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func later() -> Array:
	return content.objects.keys().filter(func(id: String) -> bool: return content.objects[id].has("set"))


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	for test: String in ["words", "learning", "models", "colours", "pace", "older_home", "planters", "piles"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func test_words() -> void:
	var names := {}
	for id: String in content.objects:
		if Sites.is_site(id) or Hanging.is_hung(id):
			continue  # Something only begun goes by the name of what it will be, and on a wall by that of what it is.
		check(not names.has(content.objects[id].name), "%s has a name of its own" % id)
		names[content.objects[id].name] = true
	for id: String in later():
		if Hanging.is_hung(id):
			continue
		var about: Dictionary = content.objects[id]
		check(about.get("about", "") != "", "%s has a line about it" % id)
		check(about.get("cost", {}) != {} or id in Shelf.FINDS or SeaFinds.is_big(id) or Sizes.kind(id) != id or id == Carry.PILE or content.layer_of(id) in [Content.LAND, Content.SURFACE], "%s is made of something" % id)  # Ground is paid for as it is drawn, and a pile is only what lies on it.
		for text: String in [about.name, about.get("about", ""), about.get("idea", "")] + about.get("try", {}).values():
			check("—" not in text and "–" not in text and "!" not in text.trim_suffix("!"), "plain words about %s: %s" % [id, text])
		check(about.get("about", "").length() <= 110, "the line about %s is short enough to read in passing" % id)
		if about.has("try"):
			check(about.try.has("goal") and about.try.has("say") and about.try.has("stuck"), "all three lines for trying %s" % id)


func test_learning() -> void:
	for id: String in later():
		if Hanging.is_hung(id):
			continue
		var about: Dictionary = content.objects[id]
		if about.get("found", false):
			continue
		check(Patterns.waits(about), "%s says when it can be learnt" % id)
		check(about.get("from") == "reward" or about.get("idea", "") != "", "somebody says where the idea for %s came from" % id)
		check(Deeds.fault(content, about.get("after", [])) == "", "%s waits for something that exists: %s" % [id, Deeds.fault(content, about.get("after", []))])


func test_models() -> void:
	for id: String in later():
		check(FurnitureModels.has(id), "%s has a model" % id)
		if not FurnitureModels.has(id):
			continue
		var size := content.size_of(id, 0)
		var mesh := ObjectModels.whole(id)
		var count := mesh.surface_get_array_index_len(0) / 3
		check(count <= (8500 if SeaFinds.is_big(id) else 6000 if id in Shelf.FINDS else 2000 if size.x * size.y == 1 else 5500 if Stages.has(content, id) else 4000), "%s is light enough to draw: %d triangles" % [id, count])
		var box := mesh.get_aabb()
		check(box.position.x > -size.x * 0.5 - SEAMS and box.end.x < size.x * 0.5 + SEAMS and box.position.z > -size.y * 0.5 - SEAMS and box.end.z < size.y * 0.5 + SEAMS,
				"%s keeps to its tiles: %s" % [id, box])
		check(absf(box.end.y - ObjectModels.height(id)) < 0.12, "%s is as tall as it says: %.2f, not %.2f" % [id, box.end.y, ObjectModels.height(id)])
		if not Stages.has(content, id):  # Those go up a stage at a time, which stages_test.gd counts.
			check(ObjectModels.pieces(id).size() in range(1, 13), "%s goes together in a few steps: %d" % [id, ObjectModels.pieces(id).size()])


func test_colours() -> void:
	for id: String in later() + ObjectModels.PAINT.keys():
		if ObjectModels.paint(id) == null:
			continue
		var plain: PackedColorArray = ObjectModels.whole(id).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var dyed: PackedColorArray = ObjectModels.whole(id, "beach_glory").surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var changed := range(plain.size()).filter(func(i: int) -> bool: return not plain[i].is_equal_approx(dyed[i])).size()
		check(changed > plain.size() * 0.02, "a flower changes the colour of %s (%d of %d points)" % [id, changed, plain.size()])


## What has a "day" comes in that order, one at a time, one for every three things made, sewn, cooked or heard. Days alone bring
## nothing, and doing everything at once brings no heap.
func test_pace() -> void:
	var sim := Sim.new(content, 5)
	sim.start_new(START)
	check(Patterns.days_played(sim) == 1, "the first day is a day")
	var row := func() -> Array: return sim.state.patterns_utc.keys().filter(func(id: String) -> bool: return content.objects.get(id, {}).has("day"))
	for day in range(1, 9):
		sim.resume(SaveFile.decode(SaveFile.encode(sim.state)), START + day * DAY)
		sim.tick(START + day * DAY + 1.0)
		check(Patterns.days_played(sim) == day + 1, "day %d is counted" % (day + 1))
	check(row.call().size() <= Patterns.done(sim) / Patterns.EACH, "and days by themselves bring nothing: %s" % [row.call()])
	for id: String in content.objects:  # Everything asked for by what is waiting has happened.
		sim._event("made", id, START + 9 * DAY)
	for place: String in content.places:
		sim.state.places.get_or_add(place, {"visits": 1, "refills_utc": START, "spots": []}).visits = 1
	var now := START + 9 * DAY
	var last: Array = row.call()
	var most := 0
	for i in 1200:
		now += 60.0
		sim.tick(now)
		most = maxi(most, row.call().size() - last.size())
		last = row.call()
	check(most == 1, "never two at once: %d" % most)
	check(last.size() > 40, "and nobody who does things waits for a date: %d of %d" % [last.size(), content.by_day().size()])
	var left := content.by_day().filter(func(id: String) -> bool: return not sim.state.patterns_utc.has(id))
	print("        not reached by this test: ", left)


## A home from before any of this goes on from where it was, and nothing it could make is taken away.
func test_older_home() -> void:
	var sim := Sim.new(content, 5)
	var old := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	var before: Array = content.objects.keys().filter(func(id: String) -> bool: return not content.objects[id].has("set"))
	sim.resume(old, float(old.last_seen_utc) + 10.0 * DAY)
	for id: String in before:
		check(Patterns.knows(sim, id) or Patterns.waits(content.objects[id]), "%s can still be made" % id)
	var got: Array = sim.state.patterns_utc.keys().filter(func(id: String) -> bool: return content.objects.get(id, {}).has("day"))
	check(got.size() <= 1, "and new things still come one at a time: %s" % [got])
	for id: String in content.by_day().slice(0, 40):  # Forty of them came with the days, and it had done far less than that takes now.
		sim.state.patterns_utc[id] = 1.0
	sim.state.patterns_days.erase("ahead")
	var now: float = float(sim.state.last_seen_utc) + DAY
	sim.tick(now)
	var had: int = sim.state.patterns_utc.size()
	for id: String in content.objects.keys().filter(func(o: String) -> bool: return not Deeds.met(sim, [{"made": o}])).slice(0, Patterns.EACH):
		sim._event("made", id, now)
	sim.tick(now + 3600.0)
	check(sim.state.patterns_utc.size() > had, "a home that was given more than it had done isn't kept waiting for the next")


## Whatever is planted in a trough goes where the trough goes, whichever way it is turned.
func test_planters() -> void:
	for id: String in content.objects:
		if not content.is_planter(id):
			continue
		var size := content.size_of(id, 0)
		for turn in 4:
			var sim := Sim.new(content, 3)
			sim.start_new(START)
			sim.state.home.items = []
			sim.state.home.plants = []
			sim.state.bag.stored_items = [{"id": id, "from_place": "long_sand", "skin": null}]
			var thing := sim.place_stored(id, Vector2i(1, 1), 0, START)
			var kinds := ["taro", "pigface", "moonflower", "sea_spinach", "ginger", "banana"]
			var cells := sim.own_cells(id, Vector2i(1, 1), 0)
			check(cells == cells.duplicate() and cells.size() == size.x * size.y, "%s has a cell for each tile" % id)
			var beds := range(cells.size()).filter(func(i: int) -> bool: return UnderGlass.is_bed(sim, thing, cells[i]))  # All but a walk down the middle.
			for i: int in beds:
				sim.state.bag.seeds[kinds[i % 6]] = 1
				check(not sim.plant_seed(kinds[i % 6], cells[i], START).is_empty(), "%s takes a seed in cell %d" % [id, i])
			check(sim.move_thing(thing, Vector2i(2, 2), turn), "%s can be moved and turned with plants in it" % id)
			var now_at := sim.own_cells(id, Vector2i(2, 2), turn)
			var there := sim.cells(id, Vector2i(2, 2), turn)
			for i: int in beds:
				check(sim.plant_at(now_at[i]).get("id", "") == kinds[i % 6] and now_at[i] in there, "plant %d of %s went along, turned %d" % [i, id, turn])


## Two of a kind that look different are two piles in the satchel, and the one that is asked for comes out.
func test_piles() -> void:
	var sim := Sim.new(content, 3)
	sim.start_new(START)
	sim.state.home.items = []
	sim.state.bag.stored_items = []
	for skin: Variant in [null, "pigface", null, "ginger"]:
		sim.state.bag.stored_items.append({"id": "rug", "from_place": "long_sand", "skin": skin})
	var keys := {}
	for item: Dictionary in sim.state.bag.stored_items:
		keys[Sim.look_key(item)] = true
	check(keys.size() == 3, "three piles: %s" % [keys.keys()])
	check(sim.pick_stored("rug:pigface").skin == "pigface" and sim.place_stored("rug", Vector2i(0, 0), 0, START).skin == "pigface", "the pink one comes out")
	check(sim.stored_count("rug") == 3 and sim.pick_stored("rug:pigface").is_empty(), "and there was only one of it")
