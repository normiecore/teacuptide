extends SceneTree
## Checks the rules of home life: clothes, cooking, warmth, the iceberg and what tables hold. Draws nothing. Run with:
## godot --headless --path game -s res://tests/home_test.gd

const H := 3600.0
const DAY := 86400.0
const START := 1_798_000_000.0
var failures := 0
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func opening(seed_value := 5) -> Sim:
	var sim := Sim.new(content, seed_value)
	sim.start_new(START)
	return sim


func reopen(sim: Sim, now: float) -> void:
	sim.resume(SaveFile.decode(SaveFile.encode(sim.state)), now)


func line_of(sim: Sim) -> Dictionary:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "washing_line")[0]


func garment(sim: Sim, id: String) -> Dictionary:
	return Wardrobe.items(sim).filter(func(i: Dictionary) -> bool: return i.id == id).pop_back()


func worn_ids(sim: Sim) -> Array:
	var ids := Wardrobe.worn(sim).values().map(func(i: Dictionary) -> String: return i.id)
	ids.sort()
	return ids


func rich(sim: Sim) -> void:
	sim.state.bag.materials = {"driftwood": 99, "stone": 99, "fibre": 99}
	sim.state.bag.gifts = {"sea_spinach": 9, "taro": 9, "lilly_pilly": 9, "pigface": 9}


func _initialize() -> void:
	for test: String in ["first_clothes", "wear_and_hang", "sun_dried", "line_moves", "sewing", "dyeing", "every_pot", "every_plant", "something_new", "apron", "eating", "kinds_of_meal", "stew_finds", "tables",
			"warm_finds", "iceberg", "clock_backwards", "older_home", "saving"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func test_first_clothes() -> void:
	var sim := opening()
	check(worn_ids(sim) == ["rain_hat", "yellow_coat"], "starts in the rain hat and coat")
	var hung := Wardrobe.on_line(sim, int(line_of(sim).uid))
	check(hung.size() == 2 and hung[1].id == "striped_shirt" and hung[2].id == "scarf", "shirt and scarf on the line")
	check(sim.stored_count("sewing_basket") == 1, "sewing basket in the satchel")
	for id: String in Wardrobe.garments():
		var g := Wardrobe.about(id)
		check(g.slot in Wardrobe.SLOTS, "%s has a slot" % id)
	for id: String in Wardrobe.dyes():
		check(Color.html_is_valid(Wardrobe.dyes()[id]), "%s dye is a colour" % id)
	check(Wardrobe.about("space_suit").slot == "body", "an unknown garment is survivable")


func test_wear_and_hang() -> void:
	var sim := opening()
	var line := int(line_of(sim).uid)
	Wardrobe.wear(sim, int(garment(sim, "striped_shirt").uid), START + 10)
	check("striped_shirt" in worn_ids(sim) and "yellow_coat" not in worn_ids(sim), "shirt replaces coat")
	check(Wardrobe.on_line(sim, line)[1].id == "yellow_coat", "the coat takes the shirt's peg")
	Wardrobe.wear(sim, int(garment(sim, "scarf").uid), START + 20)
	check(Wardrobe.on_line(sim, line).size() == 1, "nothing on the neck before, so the peg is free")
	check(Wardrobe.hang(sim, line, 1, START + 30).is_empty(), "a full peg takes nothing")
	check(Wardrobe.hang(sim, line, 2, START + 30).id == "scarf", "what went on last comes off first")
	check(Wardrobe.hang(sim, line, 0, START + 40).id == "striped_shirt", "then the shirt")
	check(Wardrobe.hang(sim, line, 3, START + 50).id == "rain_hat", "then the hat")
	check(Wardrobe.worn(sim).is_empty(), "nothing left on")
	check(Wardrobe.last_on(sim).is_empty(), "nothing left to hang")
	Wardrobe.wear(sim, int(garment(sim, "rain_hat").uid), START + 60)
	Wardrobe.take_off(sim, int(garment(sim, "rain_hat").uid))
	check(garment(sim, "rain_hat").at == "basket", "taken off into the basket")
	check(Wardrobe.items(sim).size() == 4, "nothing lost or copied")


func test_sun_dried() -> void:
	var sim := opening()
	check(Wardrobe.wear(sim, int(garment(sim, "striped_shirt").uid), START + 60), "the first shirt has been out in the sun")
	check(Wardrobe.is_warm(sim), "sun-dried is warm")
	var line := int(line_of(sim).uid)
	Wardrobe.hang(sim, line, 0, START + 100)
	check(not Wardrobe.wear(sim, int(garment(sim, "striped_shirt").uid), START + 100 + H * 0.5), "half an hour is not enough")
	check(not Wardrobe.is_warm(sim), "so it is not warm")
	Wardrobe.hang(sim, line, 0, START + H)
	check(Wardrobe.wear(sim, int(garment(sim, "striped_shirt").uid), START + H * 2.1), "an hour is")
	reopen(sim, START + H * 9)
	check(not Wardrobe.is_warm(sim), "gone by the next visit")


func test_line_moves() -> void:
	var sim := opening()
	var line := line_of(sim)
	sim.put_away(line)
	check(garment(sim, "scarf").at == "basket", "the washing comes in with the line")
	var tile := Vector2i(3, 0)
	var again := sim.place_stored("washing_line", tile, int(line.get("turn", 0)), START + 60)
	check(not again.is_empty(), "the line goes back up")
	var hung := Wardrobe.on_line(sim, int(again.uid))
	check(hung.size() == 2 and hung[2].id == "scarf", "and the washing goes back on its pegs")


func test_sewing() -> void:
	var sim := opening()
	sim.state.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 2}
	check(Wardrobe.sew(sim, "patchwork_jacket", START).is_empty(), "not enough fibre")
	check(Wardrobe.short_of(sim, "patchwork_jacket") == {"fibre": 4}, "says how much more")
	check(Wardrobe.sew(sim, "rain_hat", START).is_empty(), "the rain hat can't be made")
	check(Wardrobe.sew(sim, "flower_crown", START).is_empty(), "no flowers, no crown")
	rich(sim)
	for id: String in Wardrobe.garments():
		if Wardrobe.about(id).has("cost") and not Wardrobe.about(id).has("after"):
			var made := Wardrobe.sew(sim, id, START)
			check(not made.is_empty() and made.at == "basket", "sew " + id)
			Wardrobe.wear(sim, int(made.uid), START + 1)
			check(id in worn_ids(sim), "wear " + id)
			check(Wardrobe.is_warm(sim) or not Wardrobe.about(id).get("warm", false), "%s is warm" % id)
	check(int(sim.state.bag.gifts.pigface) == 7, "the crown took two flowers")
	check(int(sim.state.bag.materials.fibre) == 99 - 50, "everything cost what it says")


func test_dyeing() -> void:
	var sim := opening()
	rich(sim)
	var shirt := garment(sim, "striped_shirt")
	check(Wardrobe.dye(sim, int(shirt.uid), "pigface") and shirt.dye == "pigface", "pink")
	check(not Wardrobe.dye(sim, int(shirt.uid), "pigface"), "the same again wastes nothing")
	check(int(sim.state.bag.gifts.pigface) == 8, "one flower each")
	check(Wardrobe.dye(sim, int(shirt.uid), "sea_spinach") and shirt.dye == "sea_spinach", "then green instead")
	check(not Wardrobe.dye(sim, int(shirt.uid), "driftwood"), "wood is no dye")
	sim.state.bag.gifts = {}
	check(not Wardrobe.dye(sim, int(shirt.uid), "pigface"), "no flower, no dye")


func test_every_pot() -> void:
	var sim := opening()
	rich(sim)
	var food := ["sea_spinach", "taro", "lilly_pilly"]
	var named := {}
	var mixes := []
	for a: String in food:
		mixes.append([a])
		for b: String in food:
			mixes.append([a, b])
			for c: String in food:
				mixes.append([a, b, c])
	for mix: Array in mixes:
		rich(sim)
		sim.state.kitchen.dishes = {}
		var dish := Kitchen.cook(sim, mix, START)
		check(dish != "" and dish != "pot_luck", "%s makes a named dish" % [mix])
		check(Kitchen.bowls(sim, dish) == mix.size(), "a bowl for each thing in it")
		for id: String in food:
			check(int(sim.state.bag.gifts[id]) == 9 - mix.count(id), "%s used up" % id)
		var back := mix.duplicate()
		back.reverse()
		check(Kitchen.dish_from(back) == dish, "order makes no difference")
		named[dish] = true
	check(named.size() == 7 and sim.state.kitchen.recipes_utc.size() == 7, "all seven known mixes")
	check(Kitchen.dish_from(["taro", "banana", "finger_lime"]) == "pot_luck", "a strange mix is still food")
	check(Kitchen.cook(sim, ["pigface"], START) == "", "pigface stays out")
	check(Kitchen.cook(sim, [], START) == "" and Kitchen.cook(sim, ["taro", "taro", "taro", "taro"], START) == "", "one to three things")
	sim.state.bag.gifts = {"taro": 1}
	check(Kitchen.cook(sim, ["taro", "taro"], START) == "" and sim.state.bag.gifts.taro == 1, "can't cook what isn't there")


## Every plant that can be eaten makes a dish alone and with every other, and all of them can be drawn.
func test_every_plant() -> void:
	var sim := opening()
	var food: Array = content.plants.keys().filter(func(id: String) -> bool: return Kitchen.is_edible(content, id))
	check(food.size() == 10 + Fruits.ALL.size(), "ten plants go in the pot, and every island's own fruit: %s" % [food])
	var named := {}
	for a: String in food:
		for b: String in food:
			sim.state.bag.gifts = {a: 1, b: 2}
			var dish := Kitchen.cook(sim, [a, b] if a != b else [a], START)
			check(dish not in ["", "pot_luck"], "%s and %s make something of their own" % [a, b])
			named[dish] = true
	check(named.size() == 55 + Fruits.ALL.size() + 2, "55 different dishes from one or two plants, one from each fruit and two from fruit with something, got %d" % named.size())
	var names := {}
	for id: String in Kitchen.dishes():
		var d := Kitchen.about(id)
		check(not names.has(d.name), "only one dish is called %s" % d.name)
		names[d.name] = true
		check(d.get("say", "") != "" and Color.html_is_valid(d.color) and Color.html_is_valid(d.bits), "%s has words and colours" % id)
		check(not d.has("form") or d.form in FoodModels.FORMS, "%s can be drawn" % id)
		check(FoodModels.bowl(id).get_aabb().size.x > 0.2, "%s is drawn" % id)


## The pot can always suggest something there is enough for and that has never been made, until there is nothing left.
func test_something_new() -> void:
	var sim := opening()
	check(Kitchen.untried(sim).is_empty(), "nothing to cook, nothing to suggest")
	sim.state.bag.gifts = {"taro": 1, "pigface": 4}
	check(Kitchen.untried(sim) == ["taro"], "only what goes in a pot")
	var named: int = Kitchen.dishes().values().filter(func(d: Dictionary) -> bool: return not d.from.is_empty() and not d.get("oven", false)).size()
	var made := {}
	for i in named:
		sim.state.bag.gifts = {}
		for id: String in content.plants:
			sim.state.bag.gifts[id] = 5
		var mix := Kitchen.untried(sim)
		if mix.is_empty():
			break
		var dish := Kitchen.cook(sim, mix, START + i)
		check(dish != "" and not made.has(dish), "%s is new" % dish)
		made[dish] = true
	check(made.size() == named, "every named dish comes up once, got %d" % made.size())


func test_apron() -> void:
	var sim := opening()
	rich(sim)
	Wardrobe.wear(sim, int(Wardrobe.sew(sim, "apron", START).uid), START)
	Kitchen.cook(sim, ["taro"], START)
	check(Kitchen.bowls(sim, "roast_taro") == 2, "one more bowl for a cook in an apron")
	Wardrobe.wear(sim, int(Wardrobe.sew(sim, "rain_boots", START).uid), START)
	check(Wardrobe.worn(sim).size() == 3 and "apron" in worn_ids(sim), "boots go on as well as everything else")


func test_eating() -> void:
	var sim := opening()
	rich(sim)
	check(not Kitchen.is_fed(sim, START), "not fed to begin with")
	Kitchen.cook(sim, ["taro"], START)
	check(Kitchen.take_bowl(sim, "roast_taro") and not Kitchen.take_bowl(sim, "roast_taro"), "one bowl is one bowl")
	Kitchen.eaten(sim, START)
	check(Kitchen.is_fed(sim, START + H * 3.9) and not Kitchen.is_fed(sim, START + H * 4.1), "fed for four hours")
	check(sim.is_warm(START + H * 0.9) and not sim.is_warm(START + H * 1.1), "a hot dish warms for one")
	# Watering takes a third off, and a quarter without a meal.
	for fed: bool in [true, false]:
		sim.state.kitchen.fed_until_utc = START + H * 4 if fed else null
		sim.state.bag.seeds.lilly_pilly = 1
		var plant := {}
		for x in 6:
			for y in 6:
				if plant.is_empty():
					plant = sim.plant_seed("lilly_pilly", Vector2i(x, y), START)
		var before := float(plant.stage_ready_utc) - START
		sim.care(plant, START)
		var after := float(plant.stage_ready_utc) - START
		check(is_equal_approx(after / before, 2.0 / 3.0 if fed else 0.75), "watering, fed %s: %s" % [fed, after / before])
		sim.state.home.plants.erase(plant)


func test_kinds_of_meal() -> void:
	for id: String in Kitchen.dishes():
		check(Kitchen.dishes()[id].get("good") in Kitchen.GOODS + ["luck"], "%s is good for something" % id)
	var sim := opening()
	check(Kitchen.eaten(sim, START, "ginger_tea") == "drink" and sim.is_warm(START + H * 3.9) and not sim.is_warm(START + H * 4.1), "tea keeps warm for as long as the meal lasts")
	check(Kitchen.eaten(sim, START + H, "berry_cakes") == "sweet" and sim.is_warm(START + H * 3.9), "and cake after it takes nothing away")
	check(Kitchen.does(sim, "drink", START + H * 3.9) and Kitchen.does(sim, "sweet", START + H * 4.9) and not Kitchen.does(sim, "drink", START + H * 4.1), "each has its own time")
	check(Kitchen.eaten(sim, START + H * 2, "fig_cake") == "", "more of the same goes on longer and begins nothing")
	check(Kitchen.care(sim, START + H * 2) == Kitchen.FED_CARE, "cake is still a meal")
	Kitchen.eaten(sim, START + H * 2, "cliff_salad")
	check(Kitchen.care(sim, START + H * 5.9) == 0.5 and Kitchen.care(sim, START + H * 6.1) == 0.25, "greens make watering do more")
	var had := {}
	for i in 60:
		var other := opening()
		other.rng.seed = i
		had[Kitchen.eaten(other, START, "pot_luck")] = true
	check(had.size() == 4 and not had.has(""), "pot luck can be any of them: %s" % [had.keys()])
	var older := opening()
	older.state.kitchen = {"dishes": {}, "recipes_utc": {}, "fed_until_utc": START + H, "hot_until_utc": null}
	check(not Kitchen.does(older, "stew", START) and Kitchen.care(older, START) == Kitchen.FED_CARE, "a meal from before does what it did")


func test_stew_finds() -> void:
	for least: String in ["driftwood", "stone", "fibre"]:
		var sim := opening()
		sim.state.crab.place = "washing_cove"
		sim.state.bag.materials = {"driftwood": 9, "stone": 9, "fibre": 9}
		sim.state.bag.materials[least] = 2
		Kitchen.eaten(sim, START, "shore_stew")
		var usual := sim.pickups("washing_cove", START).size()
		sim.go_ashore(START)
		var found := sim.pickups("washing_cove", START)
		check(found.size() == usual + 1 and found[-1].kind == least, "one more, and it is %s" % least)


func test_tables() -> void:
	var sim := opening()
	rich(sim)
	Kitchen.cook(sim, ["taro", "taro"], START)
	sim.state.bag.keepsakes = ["k_glass_float"]
	var table := {"uid": 900, "id": "table", "tile": [1, 1], "turn": 0}
	sim.state.home.items.append(table)
	check(sim.set_on(table, "dish", "roast_taro") and Kitchen.bowls(sim, "roast_taro") == 1, "a bowl on the table")
	check(not sim.set_on(table, "gift", "pigface"), "it holds one thing")
	check(sim.take_held(table).id == "roast_taro" and Kitchen.bowls(sim, "roast_taro") == 2, "and back")
	check(sim.set_on(table, "keepsake", "k_glass_float") and sim.state.bag.keepsakes.is_empty(), "a keepsake on show")
	check(Berg.has_keepsake(sim, "k_glass_float"), "still theirs")
	sim.put_away(table)
	check(sim.state.bag.keepsakes == ["k_glass_float"], "it comes back with the table")
	check(not sim.state.bag.stored_items.any(func(s: Dictionary) -> bool: return s.has("holds")), "and only once")


func test_warm_finds() -> void:
	for warm: bool in [false, true]:
		for fed: bool in [false, true]:
			var sim := opening()
			sim.state.crab.place = "washing_cove"
			sim.by_night = true
			if warm:
				Wardrobe.wear(sim, int(garment(sim, "scarf").uid), START)
				garment(sim, "scarf").sunny = null
			if fed:
				sim.state.kitchen.fed_until_utc = START + H
			var usual := sim.pickups("washing_cove", START).size()
			sim.go_ashore(START)
			var found := sim.pickups("washing_cove", START).size()
			check(found == usual + int(warm) + int(fed), "warm %s, fed %s: %d then %d" % [warm, fed, usual, found])
			sim.go_ashore(START + 60)
			check(sim.pickups("washing_cove", START + 60).size() == found, "only once each refill")
	var by_day := opening()
	by_day.state.crab.place = "washing_cove"
	Wardrobe.wear(by_day, int(garment(by_day, "scarf").uid), START)
	var before := by_day.pickups("washing_cove", START).size()
	by_day.go_ashore(START)
	check(by_day.pickups("washing_cove", START).size() == before, "the cove is not cold by day")


func test_iceberg() -> void:
	var sim := opening()
	sim.tick(START + 60)
	check(sim.state.berg.place == null, "not on the first day")
	rich(sim)
	Wardrobe.sew(sim, "woolly_hat", START + 100)
	sim.tick(START + 200)
	check(sim.state.berg.place == null, "never in the middle of a visit")
	reopen(sim, START + H * 5)
	check(sim.state.berg.place != null, "here on the first visit after making something warm")
	var b: Dictionary = sim.state.berg
	check(b.place == (sim.state.crab.next_place if sim.is_walking() else sim.state.crab.place), "beside the crab, or where it is going")
	check(Berg.lying(sim, false).size() == 2 and Berg.lying(sim, true).size() == 3, "two finds, three when warm")
	check(Berg.take(sim, 2, false) == "", "the third is out of reach in the cold")
	var fibre := int(sim.state.bag.materials.fibre)
	check(Berg.take(sim, 0, false) == "fibre" and int(sim.state.bag.materials.fibre) == fibre + 3, "a bundle")
	check(Berg.take(sim, 1, false).begins_with("seed:"), "a seed")
	check(Berg.take(sim, 2, true) == "k_glass_float" and "k_glass_float" in sim.state.bag.keepsakes, "a keepsake")
	check(Berg.lying(sim, true).is_empty() and Berg.take(sim, 0, true) == "", "each once")
	var since: float = b.since_utc
	reopen(sim, since + DAY * 1.9)
	check(sim.state.berg.place != null, "stays two days")
	reopen(sim, since + DAY * 2.1)
	check(sim.state.berg.place == null, "then drifts off")
	reopen(sim, since + DAY * 9.5)
	check(sim.state.berg.place == null, "not back yet")
	reopen(sim, since + DAY * 10.1)
	check(sim.state.berg.place != null and Berg.lying(sim, true).size() == 3, "back after ten, with new finds")
	check(sim.state.berg.finds[2] == "k_ice_bell", "a different keepsake")
	# Without anything warm it still comes, on the third day.
	var plain := opening()
	reopen(plain, START + DAY * 2)
	check(plain.state.berg.place == null, "not on day two")
	reopen(plain, START + DAY * 3)
	check(plain.state.berg.place != null, "day three at the latest")
	# It waits for anyone standing on it.
	plain.ashore = true
	plain.tick(START + DAY * 6)
	check(plain.state.berg.place != null, "never leaves with someone on it")
	# Every one of the keepsakes, and what comes after them.
	sim.state.bag.keepsakes = Berg.KEEPSAKES.duplicate()
	Berg.arrive(sim, START + DAY * 60)
	check(sim.state.berg.finds[2] == "driftwood", "materials once all the keepsakes are theirs")


func test_clock_backwards() -> void:
	var sim := opening()
	rich(sim)
	Wardrobe.sew(sim, "woolly_hat", START)
	reopen(sim, START + H * 5)
	var now := START + H * 5
	Kitchen.cook(sim, ["taro"], now)
	Kitchen.eaten(sim, now)
	Wardrobe.wear(sim, int(garment(sim, "striped_shirt").uid), now)
	Wardrobe.hang(sim, int(line_of(sim).uid), 0, now)
	sim.tick(now + 10)
	var back := now - DAY * 3
	reopen(sim, back)
	check(Kitchen.is_fed(sim, back + H * 3.9) and not Kitchen.is_fed(sim, back + H * 4.1), "still four hours")
	check(not Wardrobe.wear(sim, int(garment(sim, "striped_shirt").uid), back + H * 0.5), "drying takes as long")
	check(sim.state.berg.place != null and absf(float(sim.state.berg.until_utc) - back - DAY * 2) < 60, "the iceberg stays its two days")


func test_older_home() -> void:
	var old := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	var plants: int = old.home.plants.size()
	var things: Array = old.home.items.map(func(i: Dictionary) -> String: return i.id)
	var sim := Sim.new(content, 5)
	sim.resume(old, float(old.last_seen_utc) + H * 3)
	check(worn_ids(sim) == ["rain_hat", "yellow_coat"], "looks just as it did")
	check(sim.state.home.plants.size() == plants, "same plants")
	for id: String in things:
		check(sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == id), "still has " + id)
	check(sim.stored_count("sewing_basket") == 1, "with a sewing basket")
	check(garment(sim, "striped_shirt") != null and garment(sim, "scarf") != null, "and two new things to wear")
	check(int(sim.state.save_version) == 1, "the save format stays 1")
	if garment(sim, "scarf").at == "basket":
		sim.state.bag.stored_items.append({"id": "washing_line", "from_place": "long_sand", "skin": null})
		for x in 6:
			for y in 6:
				if garment(sim, "scarf").at == "basket":
					sim.place_stored("washing_line", Vector2i(x, y), 0, sim.state.last_seen_utc)
		check(garment(sim, "scarf").at == "line", "they go up with the first line")
	var count: int = Wardrobe.items(sim).size()
	reopen(sim, float(sim.state.last_seen_utc) + H * 3)
	check(Wardrobe.items(sim).size() == count and sim.stored_count("sewing_basket") == 1, "given once")


func test_saving() -> void:
	var sim := opening()
	rich(sim)
	Wardrobe.sew(sim, "flower_crown", START)
	Wardrobe.sew(sim, "scarf", START)
	Wardrobe.dye(sim, int(garment(sim, "scarf").uid), "pigface")
	Kitchen.cook(sim, ["taro", "sea_spinach"], START)
	Kitchen.eaten(sim, START)
	Berg.arrive(sim, START)
	Berg.take(sim, 1, true)
	line_of(sim).on = false
	var text := SaveFile.encode(sim.state)
	check(SaveFile.encode(SaveFile.decode(text)) == text, "saves and opens the same")
	var again := Sim.new(content, 6)
	again.resume(SaveFile.decode(text), START + 60)
	check(Wardrobe.on_line(again, int(line_of(again).uid)).size() == 2, "washing still up")
	check(Kitchen.is_fed(again, START + H) and Kitchen.bowls(again, "shore_stew") == 2, "food still there")
	check(Berg.lying(again, true) == [0, 2], "the iceberg remembers what was taken")
	check(Wardrobe.items(again).filter(func(i: Dictionary) -> bool: return i.dye == "pigface").size() == 2, "and the scarf is as pink as the crown")
