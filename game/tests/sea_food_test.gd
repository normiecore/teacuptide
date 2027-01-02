extends "res://tests/faults.gd"
## What the sea gives for the pot: mussels and seaweed off the rocks, and a fish the player picks out of the bucket. Nothing
## in the game asks for a fish, and no rare one, none in the sea room and nobody with a name can be one.
##   scripts/test.py sea_food


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func caught(id: String, cm: float) -> Dictionary:
	return {"id": id, "cm": cm, "place": "long_sand", "light": "day"}


func case_what_comes_out_of_the_pot() -> void:
	await quiet_home()
	var bag: Dictionary = sim.state.bag
	bag.gifts = {"taro": 20}
	var now: float = main.clock.now()
	for id: String in Materials.SEA:
		bag.materials[id] = 9
	check(Kitchen.cook(sim, ["pot_fish"], now) == "fish_in_a_leaf" and Kitchen.bowls(sim, "fish_in_a_leaf") >= 1, "one fish is a dish")
	check(Kitchen.cook(sim, ["taro", "pot_fish"], now) == "fish_cakes" and int(bag.gifts.taro) == 19 and int(bag.materials.pot_fish) == 7, "with taro it is another, and both are used")
	check(Kitchen.cook(sim, ["mussels", "mussels", "seaweed"], now) == "low_tide_soup" and int(bag.materials.mussels) == 7, "two of one and one of the other")
	check(Kitchen.dish_from(["seaweed", "lilly_pilly"]) == "sea_pot" and Kitchen.dish_from(["mussels", "taro", "ginger"]) == "sea_pot", "anything else is a shore pot")
	check(Kitchen.cook(sim, ["pot_fish", "pot_fish", "pot_fish", "pot_fish"], now) == "", "no more than three")
	bag.materials.pot_fish = 0
	check(Kitchen.cook(sim, ["pot_fish"], now) == "", "and none without a fish")
	for dish: String in ["fish_in_a_leaf", "sea_pot"]:
		Kitchen.eaten(sim, now, dish)
		check(is_equal_approx(Kitchen.hours(sim, now), Kitchen.FED / 3600.0), "%s does as much good as any other" % dish)


func case_nobody_is_asked_to_cook_it() -> void:
	await quiet_home()
	sim.mark_seen("cooked")
	sim.state.bag.gifts = {}
	for id: String in Materials.SEA:
		sim.state.bag.materials[id] = 9
	check(Kitchen.untried(sim).is_empty() and Kitchen.larder(sim).is_empty(), "no Try new, no idea, nothing for a teapot or a feeder")
	for i in 200:
		check(not Kitchen.about(Tides._lunch(sim)).from.any(func(f: String) -> bool: return f in Materials.SEA), "no crate has it for lunch")
	for id: String in Fishing.EATEN:
		check(Wildlife.all()[id].often == "common", "%s is an everyday fish" % id)
	check(Kitchen.dishes().values().all(func(d: Dictionary) -> bool: return not ["crab", "prawn", "octopus", "squid", "lobster"].any(func(w: String) -> bool: return w in d.name.to_lower())), "nobody we know is on the menu")


func case_one_out_of_the_bucket() -> void:
	await quiet_home()
	sim.mark_seen("cup")
	Fishing.take_along(sim)
	var all := [caught("sea_mullet", 31.0), caught("sea_mullet", 40.0), caught("luderick", 28.0), caught("frillgoby", 7.0)]
	Fishing.bucket(sim).assign(all)
	sim.state.steps_seen.erase("cooked")
	check(Fishing.for_pot(sim).is_empty(), "nothing of the kind before anybody has cooked")
	sim.mark_seen("cooked")
	check(Fishing.for_pot(sim).map(func(f: Dictionary) -> float: return f.cm) == [40.0, 28.0], "the largest of each everyday kind")
	check(not Fishing.put_by(sim, all[3]), "a goby stays a goby")
	var bucket: Pastime = main.pastimes.named("fish_bucket")
	bucket.start()
	await wait(2.0)
	check(bucket.also().get("say", "") == main.words.fishing.pot, "a quiet button beside Tip them in: %s" % bucket.also())
	await picture("bucket")
	bucket.also().do.call()
	await wait(0.8)
	await picture("which")
	main.hud.close()
	bucket._put_by(all[1])
	await wait(0.5)
	check(int(sim.state.bag.materials.pot_fish) == 1 and Fishing.bucket(sim).size() == 3 and all[1] not in Fishing.bucket(sim), "that one is in the satchel, and the others are where they were")
	await picture("put_by")
	bucket.leave()


func case_at_the_fire() -> void:
	await quiet_home([["fire_ring", 5, 5], ["storehouse", 8, 5]])
	sim.mark_seen("cooked")
	sim.mark_seen("fire_lit")
	sim.state.bag.gifts = {"taro": 2}
	for id: String in Materials.SEA:
		sim.state.bag.materials[id] = 3
		sim.state.bag.material_sources[id] = "long_sand"
	main.home.refresh()
	await wait(1.0)
	await picture("storehouse")
	var fire: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "fire_ring")[0]
	fire.on = true
	main.cooking.start_with("mussels")
	await until(func() -> bool: return main.hud.cloth.open, "the tray opens")
	await wait(0.8)
	check(main.cooking.pot == ["mussels"], "it went into the pot: %s" % [main.cooking.pot])
	var ids: Array = main.hud.cloth.things.map(func(t: Dictionary) -> String: return t.id)
	check(Materials.SEA.all(func(id: String) -> bool: return id in ids) and "taro" in ids, "all of it lies there: %s" % [ids])
	check(DisplayServer.get_name() == "headless" or main.hud.cloth.things.all(func(t: Dictionary) -> bool: return t.kind != "food" or t.picture != null), "with a picture each")
	await picture("fire")


func case_on_the_rocks() -> void:
	for each: Array in [["long_sand", "patch_weed", "seaweed"], ["sounding_caves", "patch_rocks", "mussels"]]:
		await quiet_home([], [], each[0])
		await down()
		check(main.shore.patches.has(each[1]) and main.shore.patches[each[1]].kind == each[2], "%s grows at %s" % [each[2], each[0]])
		var tile: Vector2i = main.shore.spot(each[1])
		main.walker.enter(tile + Vector2i(-1, -1), main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(2.0)
		await picture(each[2])
