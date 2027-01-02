extends SceneTree
## Walks everything the data files name and says in plain words what a new piece still lacks. It draws nothing, so it is
## quick. Every list here comes from the data: a new plant, thing, animal or dish is looked at without a change. Run with:
## godot --headless --path game -s res://tests/data_test.gd

const Sentences := preload("res://tests/sentences.gd")
const TALKING := ["brought", "company", "cups", "favours", "folk", "kin", "neighbours", "replies", "tea_guests", "visiting"]  ## Files where somebody says it aloud.
const MATERIALS := ["driftwood", "stone", "fibre"]

var failures := 0
var content := Content.new()
var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	content.give_words(words)
	for test: String in ["nobody_reads_the_old_name", "better_meshes", "places", "room_to_stand", "plants", "objects", "can_be_made", "fits_its_tiles", "quick_answers", "animals", "people_and_choices", "secrets_and_wonders", "small_crabs", "dishes", "garments", "tides",
			"ideas", "cards", "nothing_left_over", "every_line_reads_well", "no_line_is_worn"]:
		var before := failures
		var began := Time.get_ticks_msec()
		call("test_" + test)
		print("%s%s (%.1f s)" % ["ok      " if failures == before else "FAILED  ", test.replace("_", " "), (Time.get_ticks_msec() - began) / 1000.0])
	quit(1 if failures else 0)


func read(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file))


func holds_something(mesh: Mesh) -> bool:
	return mesh != null and mesh.get_surface_count() > 0


## What is asked of every tile many times a frame takes short cuts. In a full home it still finds what going through
## everything does.
func test_quick_answers() -> void:
	var sim := Sim.new(content, 7)
	sim.resume(preload("res://tests/homes.gd").full(content), GameClock.time())
	var there := sim.standing()
	for x in range(-12, 16):
		for y in range(-16, 14):
			var tile := Vector2i(x, y)
			var found := sim.item_at(tile)
			if found.is_empty():
				found = sim.plant_at(tile)
			check(int(found.get("uid", -1)) == int(there[0].get(tile, {}).get("uid", -1)), "%s holds what stands there" % tile)
			check(int(sim.item_at(tile, true).get("uid", -1)) == int(there[1].get(tile, {}).get("uid", -1)), "%s holds what lies there" % tile)


## Everything written in the scripts, for what is only named there.
func all_code() -> String:
	var out := ""
	for folder: String in ["core", "play", "play/home", "ui", "world", "world/dress", "look", "look/models", "friends", "backup", "audio", "."]:
		for file: String in DirAccess.get_files_at("res://" + folder):
			if file.ends_with(".gd"):
				out += FileAccess.get_file_as_string("res://%s/%s" % [folder, file])
	return out


## Some of what is asked for, whether by one id or by a tag: every plant and thing that would do.
func would_do(want: Dictionary) -> Array:
	var all: Dictionary = content.plants.merged(content.objects)
	return all.keys().filter(func(id: String) -> bool: return id == want.get("plant", "") or want.get("tag", "none") in all[id].get("tags", []))


func can_be_grown(id: String) -> bool:
	if Crosses.is_one(id):
		return Crosses.ALL[id].of.all(can_be_grown)
	if Fruits.is_one(id):  # One of them turns up in every home, and the others come from friends.
		return true
	if Cuttings.is_one(id):
		return Cuttings.AT.keys().any(func(p: String) -> bool: return id in Cuttings.AT[p].values() and content.places.has(p) and Cuttings.AFTER.has(p))
	if id == "fan_flower":  # Beside the coast path (core/coast_walk.gd).
		return true
	var first: String = content.plants[id].get("first_at", "")
	return content.places.keys().any(func(p: String) -> bool:
		return content.places[p].spots.get("seed", 0) > 0 and content.plants[id].area in content.places[p].get("seed_areas", [content.places[p].area])) and (first == "" or content.places.has(first))


func can_be_had(id: String) -> bool:
	return can_be_grown(id) if content.plants.has(id) else not content.objects[id].get("found", false)


# --- The groups -------------------------------------------------------------------------------------------------------


func test_better_meshes() -> void:
	check(DirAccess.get_files_at(Better.FOLDER).size() > 100, "the better meshes are missing, so everything is drawn plain")


func test_places() -> void:
	for id: String in content.places:
		var place: Dictionary = content.places[id]
		check(Shore.LAYOUTS.has(id) and Shore.SPOTS.has(id), "%s has ground to stand on" % id)
		check(words.arrive.has(id), "%s is announced" % id)
		check(CrabBook.FAR.has(id) or not place.has("walk_in_from"), "%s can be named in the book of small crabs" % id)
		for other: String in place.neighbours if id != Bay.PLACE else []:  # The crab never wanders out there by itself (core/bay.gd).
			check(id in content.neighbours(other), "%s and %s are next to each other both ways" % [id, other])
		check(place.has("walk_in_from") or not place.neighbours.is_empty() and Landmarks.TOP.has(id), "%s can be reached, and told from afar" % id)
		if not Shore.LAYOUTS.has(id) or not Shore.SPOTS.has(id):
			continue
		check(Shore.LAYOUTS[id].size() == Shore.SIZE and Shore.LAYOUTS[id].all(func(row: String) -> bool: return row.length() == Shore.SIZE), "%s is as wide and deep as every place" % id)
		var lying := 0
		for what: String in place.spots:
			check(what in MATERIALS + ["seed"], "%s at %s is something to pick up" % [what, id])
			lying += int(place.spots[what])
		lying += place.get("later", []).size()
		check(place.get("later", []).all(func(what: String) -> bool: return what in MATERIALS), "more of what %s has is a material" % id)
		for patch: String in Patches.AT.get(id, {}):
			check(Shore.SPOTS[id].has(patch) and (Patches.AT[id][patch] in Materials.ALL or content.plants.has(Patches.AT[id][patch])), "%s at %s has a place and gives something" % [patch, id])
		var pickups: Array = Shore.SPOTS[id].pickups
		check(lying > 0 and lying <= pickups.size(), "%s has room for the %d things that wash up" % [id, lying])
		for what: String in Shore.SPOTS[id]:
			for tile: Array in (Shore.SPOTS[id][what] if what == "pickups" else [Shore.SPOTS[id][what]]):
				check(Shore.tile_height(id, Vector2i(tile[0], tile[1]) + Shore.ORIGIN.get(id, Vector2i.ZERO)) > 0.0 or what in ["socks", "stone_1", "stone_2", "stone_3", "nest", "tree_frog", "flying_fox", "pool_frogs", "water_dragon"], "%s at %s is on dry ground" % [what, id])


## Nobody stands in what is there to be picked up, on a beach or further in from it.
func test_room_to_stand() -> void:
	for id: String in Shore.SPOTS:
		if Shore.OUTER.has(id):  # Looked at with its landing.
			continue
		var lies := {}
		var stands := {}
		for part: String in [id, Shore.INLAND.get(id, "")]:
			for what: String in Shore.SPOTS.get(part, {}):
				for tile: Array in (Shore.SPOTS[part][what] if what == "pickups" else [Shore.SPOTS[part][what]]):
					var t: Vector2i = Vector2i(tile[0], tile[1]) + Shore.ORIGIN.get(part, Vector2i.ZERO)
					if what == "pickups" or what.begins_with("patch_"):
						lies[t] = what
					elif what in FolkModels.ALL:
						stands[what] = t
		if Passers.SPOT.has(id):
			stands["whoever is passing"] = Passers.SPOT[id][0]
		if id == FarSand.BESIDE:
			for who: String in Passers.FAR:
				stands[who + " further along"] = Passers.FAR[who][0]
		if id == "washing_cove":
			for who: String in Passers.HOME:
				stands[who] = Passers.HOME[who][0]
		for who: String in stands:
			check(not lies.has(stands[who]), "%s at %s stands clear of the %s at %s" % [who, id, lies.get(stands[who], ""), stands[who]])


func test_plants() -> void:
	for id: String in content.plants:
		var plant: Dictionary = content.plants[id]
		check(PlantModels.drawing(id).is_valid(), "%s has a drawing of its own" % id)
		check(words.plants.has(id) and words.plants[id] != "", "%s has a line for being touched" % id)
		check(plant.gift != "" and plant.grow_hours > 0 and plant.bear_hours > 0, "%s grows and gives something" % id)
		check(can_be_grown(id), "a seed of %s turns up somewhere" % id)
		check(PlantModels.height(id, 2) != 0.45 or ShorePlants.HEIGHT.has(id) or absf(_tall(PlantModels.body(id, 2)) - 0.45) < 0.25, "%s says how tall it grows" % id)
		for stage in 3:
			check(holds_something(PlantModels.body(id, stage)), "%s is drawn at stage %d" % [id, stage])
		check(holds_something(PlantModels.gift(id)), "what %s gives can be seen on it" % id)
		check("nectar" not in plant.tags or ShorePlants.PERCH.has(id), "a honeyeater knows where to sit on %s" % id)
		check(Kitchen.is_edible(content, id) or Wardrobe.dyes().has(id) or id in Twist.FROM or Cuttings.is_one(id) or id == Fleece.COTTON, "what %s gives is good for something" % id)


func test_objects() -> void:
	var givers: String = all_code() + ["friends", "crabs", "folk", "favours", "tides"].map(func(file: String) -> String: return FileAccess.get_file_as_string("res://data/%s.json" % file)).reduce(func(a: String, b: String) -> String: return a + b, "")
	for id: String in content.objects:
		if Sites.is_site(id):  # Something large that is still being built. It is made from the thing itself.
			continue
		var thing: Dictionary = content.objects[id]
		check(ObjectModels.drawing(id).is_valid() and holds_something(ObjectModels.get_mesh(id)), "%s has a drawing of its own" % id)
		check(words.objects.has(id) and words.objects[id] != "", "%s has a line for being touched" % id)
		check(Hands.MATTER.has(id) or FurnitureModels.fact("MATTER", id) != null, "%s sounds like what it is made of when it is put down" % id)
		check(Hands.HEAVY.has(Hands.matter(id)), "%s has a weight, or it never lands" % id)
		for m: String in thing.cost:
			check((m in MATERIALS + Materials.MADE or (thing.get("found", false) or thing.get("after", []).has({"been": Materials.home_of(m)})) and m in Materials.ALL) and thing.cost[m] > 0, "%s is paid for with what washes up, not %s" % [id, m])
		if Groundwork.is_surface(id):
			check(Groundwork.COST.has(id.trim_prefix("ground_")), "%s has a price in the Build tray" % id)
		elif thing.get("found", false):
			check((thing.cost.is_empty() or thing.has("set")) and (Hanging.is_hung(id) or ("\"%s\"" % id) in givers), "%s is given by somebody or lies somewhere" % id)
		else:
			check(not thing.cost.is_empty(), "%s costs something" % id)
			var most := 0
			for m: String in thing.cost:
				most = maxi(most, int(thing.cost[m]))
			check(most <= 24, "%s does not take more than anybody carries home" % id)
		if "seat" in thing.tags or "rest" in thing.tags and Furniture.SETS.values().all(func(set_: GDScript) -> bool: return ("\"%s\"" % id) not in set_.source_code):
			check(ObjectModels.is_seat(id), "%s says where to sit" % id)
		if "lamp" in thing.tags and not BuildModels.PANES.has(id):
			check(ObjectModels.lamp_point(id) != Vector3.ZERO, "%s says where its light is" % id)
			check(ObjectModels.shown_as(id, false) != id, "%s looks different when it is out" % id)


## A thing to make is learnt by some route that the game follows, and then lies in one pocket of the satchel.
func test_can_be_made() -> void:
	var sim := Sim.new(content, 5)
	sim.start_new(1_798_000_000.0)
	var comes: Array = Patterns.all(sim).keys() + content.by_day() + Shop.FIRST + Shop.KEPT  # Doris draws the last of these for whoever has had one.
	for group: Dictionary in [content.objects, Wardrobe.garments()]:
		for id: String in group:
			if group[id].get("found", false):
				continue
			var fault := Deeds.fault(content, group[id].get("after", []))
			check((not Patterns.waits(group[id]) or id in comes) and fault == "", "%s can be learnt some day %s" % [id, fault])
	for ware: String in Wares.all():
		var fault := Deeds.fault(content, Wares.all()[ware].get("after", []))
		check(fault == "", "%s can be made some day %s" % [ware, fault])
	for id: String in content.objects:
		if not content.objects[id].get("found", false):
			var pockets: Array = content.sets.filter(func(pocket: Dictionary) -> bool: return id in pocket.things)
			check(pockets.size() == 1, "%s lies in one pocket of the satchel, not %d" % [id, pockets.size()])


func _tall(mesh: Mesh) -> float:
	return mesh.get_aabb().end.y


## How much ground a thing takes is written in one file and how it is drawn in another.
func test_fits_its_tiles() -> void:
	for id: String in content.objects:
		var size := content.size_of(id, 0)
		var box := ObjectModels.whole(id).get_aabb()
		check(box.end.x < size.x * 0.5 + 0.35 and box.position.x > -size.x * 0.5 - 0.35 and box.end.z < size.y * 0.5 + 0.35 and box.position.z > -size.y * 0.5 - 0.35,
			"%s stays inside its %d by %d tiles: %.2v to %.2v" % [id, size.x, size.y, box.position, box.end])
		var said := ObjectModels.height(id)
		check(absf(said - box.end.y) < 0.35 or Sites.is_site(id), "%s is %.2f high and says %.2f" % [id, box.end.y, said])
		var turned := content.size_of(id, 1)
		check(turned == Vector2i(size.y, size.x), "%s takes the same ground when it is turned" % id)
		check(content.TERRACE_RECTS.terrace_1.size.x >= maxi(size.x, size.y), "%s fits in the garden" % id)


func test_animals() -> void:
	for id: String in content.creatures:
		var animal: Dictionary = content.creatures[id]
		check(content.places.has(animal.seen_at) and Shore.SPOTS[animal.seen_at].has(id), "%s can be met at %s" % [id, animal.seen_at])
		check(words.creatures_ashore.get(id, []).size() > 0, "%s has something said of it ashore" % id)
		check(Guide.MET_AT.has(id) or id == "crablets", "Nipper knows about %s" % id)
		for step: String in content.rules.creature_steps:
			var line: String = words.creatures_home.get(id, {}).get(step, "")
			check(line != "", "%s has a line for %s" % [id, step])
			check(not line.contains("tonight") and not line.contains("this morning"), "%s may come at any hour: \"%s\"" % [id, line])
		var may_do := []
		for want: Dictionary in animal.needs:
			var good := would_do(want)
			may_do.append_array(good)
			check(good.any(can_be_had), "%s wants %s, which nobody can have" % [id, want])
		_names_only_what_must_be_there(id, animal.needs)
		check(int(animal.needs.reduce(func(n: int, w: Dictionary) -> int: return n + int(w.count), 0)) <= 12, "%s asks for a garden full" % id)


## An animal comes for anything of a kind, so what is told of it may not name one of them: a frog may have come for a pond.
func _names_only_what_must_be_there(id: String, needs: Array) -> void:
	for want: Dictionary in needs:
		var good := would_do(want)
		if good.size() < 2:
			continue
		for step: String in words.creatures_home[id]:
			for each: String in good:
				var called := content.name_of(each).to_lower()
				check(not words.creatures_home[id][step].to_lower().contains(called), "\"%s\" is not true when %s came for %s" % [words.creatures_home[id][step], id, content.name_of(good[0 if good[0] != each else 1]).to_lower()])


func test_people_and_choices() -> void:
	for id: String in content.people:
		var them: Dictionary = read("folk").people.get(id, {})
		check(not them.is_empty(), "%s has something to say" % id)
		if them.get("at", "") != "":
			check(Shore.SPOTS[them.at].has(id) or Shore.SPOTS.get(Shore.OUTER.get(them.at, ""), {}).has(id) or them.at == "hill_town", "%s stands somewhere" % id)  # In the town they stand by a house: world/hill.gd, and hill_test.gd walks up to them.
		check(id in FolkModels.ALL, "%s has a face" % id)
	for id: String in content.choices:
		var choice: Dictionary = content.choices[id]
		check(content.places.has(choice.place) and choice.a.id != choice.b.id, "%s is asked somewhere, with two ways to go" % id)
		check(id in Stories.CHOICES or id == "c_lamp", "%s is asked" % id)
		check(words.choices.has(id), "%s has its words where Who's who can read them again" % id)
		if words.choices.has(id):
			check(words.choices[id].options.size() == 2 and words.choices[id].results.size() == 2, "%s has two answers, and what comes of each" % id)


func test_secrets_and_wonders() -> void:
	for id: String in content.secrets:
		check(content.places.has(content.secrets[id].place) or content.secrets[id].place == "home", "%s is somewhere" % id)
		check(words.keepsakes.has(id), "%s has a line on the shelf" % id)
		check(words.secrets.has(id) or id == "s_teapot", "%s is told when it is found" % id)
	var code := all_code()
	for id: String in content.wonders:
		check(("\"%s\"" % id) in code, "%s can happen" % id)
	for id: String in words.keepsakes:
		check(content.secrets.has(id) or ("\"%s\"" % id) in code or ("\"%s\"" % id) in FileAccess.get_file_as_string("res://data/tides.json"), "%s can be found" % id)


func test_small_crabs() -> void:
	var data := read("crabs")
	var rarities: Array = data.rules.weights.keys()
	for kind: Dictionary in data.kinds:
		check(SmallCrabModels.has(kind.id), "a %s has a drawing of its own" % kind.name)
		check(kind.rarity in rarities and data.rarity_names.has(kind.rarity), "a %s is as rare as something" % kind.name)
		check(not kind.where.is_empty() and kind.where.all(func(p: String) -> bool: return content.places.has(p) or CrabBook.FAR.has(p)), "a %s lives somewhere" % kind.name)
		check(kind.look.ends_with(".") and kind.habit.ends_with("."), "a %s has a look and a habit" % kind.name)
	var names: Array = data.more_names.duplicate()
	for kind: Dictionary in data.kinds:
		check(data.called.has(kind.id), "a %s has names to come with" % kind.name)
		names.append_array(data.called.get(kind.id, []))
	for i in names.size():
		check(names.find(names[i]) == i and names[i].length() <= 16, "%s is a name once, and fits" % names[i])


## Every one thing and every two things that can go into the pot make a dish.
func test_dishes() -> void:
	var things: Array = content.plants.keys().filter(func(id: String) -> bool: return Kitchen.is_edible(content, id))
	for id: String in things:
		check(content.plants.has(id) and can_be_grown(id), "%s can be grown for the pot" % id)
		for other: String in things:
			var dish := Kitchen.dish_from([id] if id == other else [id, other])
			check(Kitchen.dishes().has(dish) and dish != "pot_luck", "%s and %s make a dish" % [id, other])
			check(id == other or Kitchen.dish_from([other, id]) == dish, "%s and %s make the same dish either way round" % [id, other])
	for id: String in Materials.SEA:  # What the sea gives goes with itself, with each other, and with what the first garden grows.
		for other: String in Materials.SEA + ["taro", "sea_spinach", "finger_lime", "coconut", "ginger", "coast_rosemary"]:
			if other == "sea_spinach" and id == "mussels" or other == "coast_rosemary" and id != "pot_fish" or other == "coconut" and id == "seaweed":
				continue
			check(Kitchen.dish_from([id, other]) not in ["pot_luck", "sea_pot"], "%s and %s make a dish" % [id, other])
	var names := {}
	for id: String in Kitchen.dishes():
		var about := Kitchen.about(id)
		check(not names.has(about.name), "two dishes are called %s" % about.name)
		names[about.name] = true
		check(about.from.all(func(f: String) -> bool: return f in things or f in Materials.SEA or f == Kitchen.ANY_JAM and about.get("oven", false)), "%s is made of what can be eaten" % id)
		check(about.get("say", "").ends_with("."), "%s has a line for the first taste" % id)
		check(about.get("form", "bowl") in FoodModels.FORMS + ["bowl"], "%s has a shape" % id)
		check(about.has("color") and holds_something(FoodModels.bowl(id)), "%s can be seen" % id)


func test_garments() -> void:
	for id: String in Wardrobe.garments():
		var about := Wardrobe.about(id)
		check(about.slot in Wardrobe.SLOTS, "%s is worn somewhere" % id)
		check(holds_something(ClothesModels.hung(id)), "%s can hang on the line" % id)
		var worn: Mesh = {"head": ClothesModels.hat, "body": ClothesModels.torso, "neck": ClothesModels.neck, "feet": ClothesModels.boot, "side": ClothesModels.side}[about.slot].call(id)
		check(holds_something(worn), "%s can be seen on somebody" % id)
		for m: String in about.get("cost", {}):
			check(m in MATERIALS + ["flower"] or m in Materials.MADE and about.has("after"), "%s is sewn from %s, which there is none of" % [id, m])
		var first: Array = read("clothes").worn_at_first + read("clothes").on_the_line_at_first
		check(about.has("cost") or about.has("knit") or id in first or id == "odd_socks" or Tides.all().values().any(func(t: Dictionary) -> bool: return t.get("garment", "") == id), "%s can be had" % id)
	for id: String in Wardrobe.dyes():
		check(content.plants.has(id) and Color.html_is_valid(Wardrobe.dyes()[id]), "%s gives a colour" % id)


func test_tides() -> void:
	for tide: Dictionary in read("tides").tides:  # The ones that wait for a switch as well.
		var id: String = tide.id
		check(words.tides.has(id), "%s has words" % id)
		check(tide.kind in ["find", "sea", "home"], "%s is met somewhere" % id)
		if tide.kind == "find":
			check(id in TideModels.FINDS + Wares.pieces(), "%s can be seen on the beach" % id)
		if tide.kind == "sea":
			check(preload("res://play/tides.gd").FLOATS.has(id), "%s lasts a while" % id)
		check(TidePage.PICTURES.has(id) or id in TideModels.FINDS + Wares.pieces() or id == "pelican", "%s has a picture" % id)
		check(not tide.has("keepsake") or words.keepsakes.has(tide.keepsake), "what %s leaves has words" % id)
		check(not tide.has("garment") or Wardrobe.garments().has(tide.garment), "what %s leaves can be worn" % id)
	check(read("tides").tides.all(func(t: Dictionary) -> bool: return not t.has("needs_out") or content.objects.has(t.needs_out)), "what a tide waits for can be made")
	check(words.tides.letters.size() == int(read("tides").letters), "there are as many letters as the rules count")


func test_ideas() -> void:
	var code := FileAccess.get_file_as_string("res://core/guide.gd")
	for id: String in words.guide:
		check(id.begins_with("hope_") or content.objects.get(id.trim_prefix("use_"), {}).has("try") or ("\"%s\"" % id) in code or content.creatures.has(id) or id == "show" or (id.trim_suffix("_some") + "\"") in code, "Nipper can come to say \"%s\"" % words.guide[id].goal)
		check(words.guide[id].get("goal", "") != "" or id == "rest", "%s has something to do" % id)
	for id: String in words.guide:
		var lines: Dictionary = words.guide[id]
		for name: String in lines.get("names", {}):
			check(Names.kind_of(content, lines.names[name]) != "", "%s names %s, which is nothing" % [id, lines.names[name]])
			check(["goal", "say", "stuck"].any(func(how: String) -> bool: return Names.spans(lines.get(how, ""), {name: lines.names[name]}).size() == 1), "%s never says \"%s\"" % [id, name])
		check(not content.creatures.has(id) or Names.spans(lines.goal, lines.get("names", {})).any(func(s: Dictionary) -> bool: return s.id == id), "the line about %s says who it is about" % id)
	for kind: String in Names.LYING:
		check(Names.spans(words.nipper.kinds[kind], {Names.LYING[kind]: kind}).size() == 1, "%s is found in \"%s\"" % [kind, words.nipper.kinds[kind]])
	for id: String in words.nipper.chat:
		check(("\"%s\"" % id) in code or content.creatures.has(id), "Nipper can come to mention %s" % id)


## What the card of each plant and animal says. A hint gives nothing away: not the name, nor a word of it.
func test_cards() -> void:
	for id: String in content.plants:
		var hint: String = words.cards.hints.get(id, "")
		check(Sentences.flaw(hint) == "", "%s has a hint for before it is found: \"%s\"" % [id, hint])
		for word: String in content.plants[id].name.to_lower().split(" "):
			check(word in ["tree"] or not hint.to_lower().contains(word), "the hint for %s gives it away: \"%s\"" % [id, hint])
	for id: String in content.creatures:
		check(Sentences.flaw(words.cards.animals.get(id, "")) == "", "%s has a line for its card" % id)
		check(NameCard.SKIN.has(id) and Animal.exists(NameCard.SKIN[id]) or id == "crablets", "%s has a picture for its card" % id)
		for want: Dictionary in content.creatures[id].needs:
			check(want.has("plant") or words.cards.wants.has(want.tag), "there are words for the %s that %s wants" % [want.get("tag"), id])
	var all := Content.new("res://data/content.json", "release")  # With those of places that aren't open yet.
	for id: String in words.cards.hints:
		check(all.plants.has(id), "the hint for %s belongs to nothing" % id)
	for id: String in words.cards.animals:
		check(content.creatures.has(id), "the card of %s belongs to nothing" % id)


# --- The other way round ----------------------------------------------------------------------------------------------


## Words and shapes that belong to nothing any more.
func test_nothing_left_over() -> void:
	var groups := {"plants": Content.new("res://data/content.json", "release").plants, "objects": content.objects, "creatures_home": content.creatures, "choices": content.choices, "secrets": content.secrets, "arrive": Content.new("res://data/content.json", "release").places}
	for group: String in groups:
		for id: String in words[group]:
			check(groups[group].has(id), "the words %s.%s belong to nothing" % [group, id])
	for id: String in words.tides:
		check(read("tides").tides.any(func(t: Dictionary) -> bool: return t.id == id) or id in ["letters", "old_letter", "find", "book", "letters_title", "write_back", "nipper"], "the words tides.%s belong to nothing" % id)
	for id: String in Contact.UNDER.keys() + Contact.POSTS + Hands.MATTER.keys():
		check(content.objects.has(id), "%s has a shadow or a sound and is not a thing" % id)
	for id: String in ShorePlants.HEIGHT.keys() + ShorePlants.LEAF.keys() + Wardrobe.dyes().keys():
		check(content.plants.has(id), "%s is drawn and is not a plant" % id)
	for id: String in FoodModels.FORMS:
		check(Kitchen.dishes().keys().any(func(d: String) -> bool: return Kitchen.about(d).get("form", "bowl") == id), "nothing is served as %s" % id)


## Every line in the words as it is written, with something put in the gaps.
func test_every_line_reads_well() -> void:
	_walk(words, "words")
	for file: String in TALKING + ["food", "crabs", "tides", "clothes", "friends"]:
		_walk(read(file), file)


## What an Android phone says of its Google backup, in place of iCloud: the same gaps in the same order, and no iCloud left.
func test_android_speaks_of_its_own_backup() -> void:
	var here: Dictionary = read("words")
	var there: Dictionary = here.duplicate(true)
	HomeCopies.say_instead(there, here.android)
	var gap := RegEx.create_from_string("%[a-z]")
	var gaps := func(line: String) -> Array: return gap.search_all(line).map(func(hit: RegExMatch) -> String: return hit.get_string())
	var lines := func(words: Dictionary) -> Dictionary:
		var out: Dictionary = words.backup.duplicate()
		out.erase("short")
		out.merge(words.backup.short.duplicate())
		out.home_copies = words.nipper.home_copies
		return out
	var was: Dictionary = lines.call(here)
	var now: Dictionary = lines.call(there)
	check(now.keys().filter(func(key: String) -> bool: return not was.has(key)) == ["keeps"], "one line only an Android phone says: that Google does the saving")
	for key: String in was:
		check(gaps.call(was[key]) == gaps.call(now[key]), "%s has the same gaps on both: %s" % [key, now[key]])
		check("iCloud" not in now[key] and "Apple" not in now[key], "%s doesn't speak of iCloud on an Android phone: %s" % [key, now[key]])
	check(there.nipper.home_copies.contains(there.backup.to_cloud), "and Nipper names the button as it is")


## No line says what could be said of anything: see WORN in tests/sentences.gd. Those in tests/worn_lines.json were here before
## the rule and wait for better words. Nothing is added to that list: a new line gets words of its own.
func test_no_line_is_worn() -> void:
	var known: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/worn_lines.json"))
	var left := {}
	for folder: String in ["res://data", "res://data/home"]:
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".json") and file not in ["not_names.json", "privacy.json"]:
				_worn(JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file))), file.get_basename(), file.get_basename() in TALKING, known, left)
	for line: String in known:
		if not left.has(line):
			print("        no longer in the game, so it can leave tests/worn_lines.json: \"%s\"" % line.left(60))
	check(Sentences.worn("The river is in no hurry.") != "" and Sentences.worn("No hurry, love.", true) == "", "worn phrases are told from what somebody says")


func _worn(what: Variant, where: String, talks: bool, known: Array, left: Dictionary) -> void:
	if what is Dictionary:
		for key: String in what:
			if key != "note" and not key.ends_with("_note"):
				_worn(what[key], where + "." + key, talks, known, left)
	elif what is Array:
		for i in what.size():
			_worn(what[i], "%s[%d]" % [where, i], talks, known, left)
	elif what is String:
		var why := Sentences.worn(what, talks)
		if why != "":
			left[what] = true
			check(what in known, "%s in %s: \"%s\"" % [why, where, what])


## Every file of words, also those with rules of their own above, and the name on the iPhone's home screen.
func test_nobody_reads_the_old_name() -> void:
	check(GameName.text() == "Teacup Tide", "the game is called %s" % GameName.text())
	var files := 0
	for folder: String in ["res://data", "res://data/home"]:
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".json"):
				files += 1
				check(not FileAccess.get_file_as_string(folder.path_join(file)).to_lower().contains("shellbound"), "the old name of the game in %s" % file)
	check(files > 20, "only %d files of words were read" % files)


func _walk(what: Variant, where: String) -> void:
	if what is Dictionary:
		for key: String in what:
			if key not in ["note", "at_least_note", "home_tide_note", "id", "from", "edible", "where", "names", "slot", "form", "color", "bits", "base"] and not key.ends_with("_note"):
				_walk(what[key], where + "." + key)
	elif what is Array:
		for i in what.size():
			_walk(what[i], "%s[%d]" % [where, i])
	elif what is String:
		var text := what as String
		check(not text.contains("—") and not text.contains("–"), "a dash in %s: \"%s\"" % [where, text])
		check(not text.contains("Shellbound"), "the old name of the game in %s" % where)
		check(not text.contains("  "), "two spaces together in %s: \"%s\"" % [where, text])
		check(text.count("{") == text.count("}") and text.count("{") + text.count("%s") <= 5, "a gap left open in %s: \"%s\"" % [where, text])
		var filled := text.replace("{crab}", "Pip").replace("%d", "7").strip_edges()
		for word: String in ["Moss", "Fern", "Reed", "Kelp"]:  # A different one in each gap, or two gaps side by side would be a word twice.
			filled = RegEx.create_from_string("\\{\\w+\\}|%s").sub(filled, word)
		if filled == "":
			return
		var flaw := Sentences.flaw(filled.left(1).to_upper() + filled.substr(1), "", false)
		check(flaw == "", "%s in %s: \"%s\"" % [flaw, where, text])
