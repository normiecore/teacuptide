extends "res://tests/faults.gd"
## Jam at the fire: any three fruit, with sea glass for the jars or a clay jar of the player's own, which comes back.
## And rope out of a coconut, at the rope walk.


## With a folder in PICTURES it takes pictures on the way.
func _initialize() -> void:
	pictures = OS.get_environment("PICTURES")
	await super()


func with(fruit: Dictionary, glass := 0, jars := []) -> void:
	sim.state.bag.gifts = fruit
	sim.state.bag.materials.glass = glass
	sim.state.bag.stored_items = jars
	sim.state.kitchen.dishes = {}


func jar(glaze := "white") -> Dictionary:
	return {"id": "clay_jar", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("jar"), "glaze": glaze})}


func dish_of(what: Array) -> String:
	return Kitchen.jam_from(what)


func case_which_jam_it_is() -> void:
	await quiet_home()
	var all: Array = main.content.plants.keys().filter(func(id: String) -> bool: return Kitchen.is_fruit(main.content, id))
	print("fruit for jam: ", all)
	for id: String in ["mango", "fig", "lychee", "starfruit", "papaya", "banana", "lilly_pilly", "finger_lime", "pandanus", "coconut"]:
		check(id in all, "%s can be jam" % id)
	for id: String in all:
		check(dish_of([id, id, id]).begins_with("jam_"), "%s makes one of them" % id)
	check(not Kitchen.is_fruit(main.content, "taro"), "taro is no fruit")
	check(dish_of(["mango", "fig", "fig"]) == "jam_red" and dish_of(["mango", "fig", "coconut"]) == "jam_gold" and dish_of(["coconut", "mango", "fig"]) == "jam_white", "most of it decides, or what went in first")
	check(dish_of(["taro"]) == "", "nothing comes of what is no fruit")


func case_jam_in_glass() -> void:
	await quiet_home()
	var more := Wardrobe.more_bowls(sim)
	with({"fig": 2, "mango": 1}, 2)
	check(Kitchen.make_jam(sim, ["fig", "fig"], 5.0) == "" and Kitchen.make_jam(sim, ["fig", "fig", "fig"], 5.0) == "" and int(sim.state.bag.gifts.fig) == 2, "not of two, nor of what isn't there")
	check(Kitchen.make_jam(sim, ["fig", "mango", "fig"], 5.0) == "jam_red", "two figs and a mango are red")
	check(Kitchen.bowls(sim, "jam_red") == 2 + more and int(sim.state.bag.materials.glass) == 1 and Kitchen.fruit(sim) == 0, "for three fruit and one sea glass there are two jars")
	check(sim.state.kitchen.recipes_utc.has("jam_red") and not sim.state.kitchen.has("jars"), "it is written down")
	with({"fig": 3}, 0)
	check(Kitchen.kept_in(sim) == "" and Kitchen.make_jam(sim, ["fig", "fig", "fig"], 5.0) == "" and int(sim.state.bag.gifts.fig) == 3, "with nothing to keep it in, nothing is used up")


func case_jam_in_their_own_jar() -> void:
	await quiet_home()
	with({"coconut": 3}, 1, [jar()])
	var mine: Dictionary = sim.state.bag.stored_items[0].duplicate(true)
	check(Kitchen.make_jam(sim, ["coconut", "coconut", "coconut"], 5.0) == "jam_white", "it goes in their own jar")
	check(sim.state.bag.stored_items.is_empty() and int(sim.state.bag.materials.glass) == 1, "and leaves the sea glass alone")
	var home: Dictionary = JSON.parse_string(SaveFile.encode(sim.state))
	var said := Array(Mend.home(home, sim.content, main.clock.now()))
	check(home.kitchen.get("jars", []).size() == 1 and not said.any(func(line: String) -> bool: return "jars" in line), "it is saved with the jar in it")
	home.kitchen.jars[0].erase("left")
	Mend.home(home, sim.content, main.clock.now())
	check(home.kitchen.jars[0].item.id == "clay_jar", "a jar in a broken note isn't lost")
	while Kitchen.bowls(sim, "jam_white") > 1:
		Kitchen.take_bowl(sim, "jam_white")
	check(sim.state.bag.stored_items.is_empty(), "the jar is out while there is jam in it")
	Kitchen.take_bowl(sim, "jam_white")
	check(sim.state.bag.stored_items == [mine] and not sim.state.kitchen.has("jars"), "and comes back as it was")


func things(kind: String) -> Array:
	return main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == kind)


func pull(kind: String, id := "") -> void:
	for i: int in main.hud.cloth.things.size():
		var t: Dictionary = main.hud.cloth.things[i]
		if t.kind == kind and (id == "" or t.id == id):
			main.satchel._choose(t, i)
			await wait(0.3)
			return
	check(false, "there is %s %s to touch" % [kind, id])


func case_jam_at_the_fire() -> void:
	await quiet_home([["fire_ring", 2, 3]])
	var fire := thing("fire_ring")
	fire.on = true
	main.home.refresh()
	sim.mark_seen("cooked")
	sim.mark_seen("ate")
	with({"taro": 2, "mango": 2, "fig": 2}, 0)
	sim.state.places.long_sand.erase("glass")
	main.cooking.touch_fire(fire)
	await until(func() -> bool: return main.hud.cloth.open, "the fire opens")
	with({"taro": 2, "mango": 1, "fig": 1}, 1)
	main.satchel.fill()
	check(things("jam").is_empty(), "two fruit are no reason to speak of jam")
	with({"taro": 2, "mango": 2, "fig": 2}, 1)
	main.satchel.fill()
	await wait(0.8)
	check(things("jam").size() == 1 and things("jam")[0].under == "3 fruit, 1 sea glass" and not things("jam")[0].has("short"), "jam lies there with its price")
	await picture("1_offered")
	await pull("jam")
	check(main.cooking.jam and things("food").map(func(t: Dictionary) -> String: return t.id).all(func(id: String) -> bool: return id in ["mango", "fig"]) and things("food").size() == 2, "now only fruit lies there")
	await wait(0.6)
	await picture("2_choose")
	await pull("food", "mango")
	check(main.hud.cloth.act.get("says", "") == "Jam: 2 more fruit", "it counts: %s" % [main.hud.cloth.act])
	await wait(0.4)
	await picture("3_one_in")
	await pull("empty")
	check(main.cooking.jam and main.cooking.pot.is_empty(), "what is in can be taken back")
	await pull("empty")
	check(not main.cooking.jam and things("food").size() == 3, "and it can be something else after all")
	await pull("jam")
	for id: String in ["fig", "mango", "fig"]:
		await pull("food", id)
	check(main.cooking.busy() and not main.cooking.jam, "the third one starts it")
	await until(func() -> bool: return not main.cooking.busy(), "it is done", 20.0)
	check(Kitchen.bowls(sim, "jam_red") >= 2, "there is jam")
	await wait(0.6)
	await picture("4_served")
	sim.state.bag.gifts = {"taro": 1}
	main.satchel.open()
	await wait(1.0)
	await picture("5_in_the_satchel")
	main.hud.close()
	await wait(0.5)
	with({"fig": 3}, 0, [jar("sky")])
	main.cooking.touch_fire(fire)
	await until(func() -> bool: return main.hud.cloth.open, "the fire opens again")
	check(things("jam").size() == 1 and things("jam")[0].under == "3 fruit, your jar", "their own jar will do")
	with({"fig": 3}, 0)
	main.satchel.fill()
	check(things("jam").is_empty() or things("jam")[0].get("from", "") == "glass", "with neither it says what is missing")
	main.hud.close()
	sim.state.kitchen.dishes = {"jam_red": 1, "jam_gold": 1, "jam_green": 1, "jam_white": 1}
	for dish: String in ["jam_red", "jam_gold", "jam_green", "jam_white"]:
		check(main.cooking.made_from(dish) != "", "%s has a recipe" % dish)
		sim.state.kitchen.recipes_utc[dish] = main.clock.now()
	main.cooking.open_page()
	await wait(0.8)
	main.crabs.book.show_one("jam_gold")
	await wait(0.8)
	await picture("6_recipe")
	main.crabs.close_book()


func case_a_jar_on_the_table() -> void:
	await quiet_home([["dining_table", 2, 3]])
	sim.state.kitchen.dishes = {"jam_red": 1, "jam_gold": 1, "jam_green": 1, "jam_white": 1}
	var table := thing("dining_table")
	for dish: String in ["jam_red", "jam_gold", "jam_green", "jam_white"]:
		main.furniture.sets.dining.put(table, "dish", dish)
	check(Holds.count(table) == mini(4, Holds.ROOM.dining_table), "jars stand on a table")
	await wait(1.0)
	await picture("7_table")


func case_rope_from_a_coconut() -> void:
	await quiet_home([["rope_walk", 2, 3]])
	var walk := thing("rope_walk")
	var now: float = main.clock.now()
	var bag: Dictionary = sim.state.bag
	bag.gifts = {}
	bag.materials.merge({"fibre": 8, "rope": 0}, true)
	check(not Refine.has(sim, "coconut"), "with no coconut there is no talk of one")
	bag.gifts = {"coconut": 3}
	main.furniture.sets.yard.touch(walk, Vector2.ZERO)
	await until(func() -> bool: return page() != null, "a touch opens it")
	await wait(0.8)
	await picture("8_rope_grass")
	check(page().swap_box().size.x >= 40.0, "there is a button for coconuts")
	await tap_at(page().swap_box().get_center())
	await wait(0.6)
	check(page().of == "coconut", "now it is about coconuts")
	await picture("9_rope_coconut")
	page().times = 2
	await tap_at(page().button_box().get_center())
	check(int(bag.gifts.get("coconut", 0)) == 1 and int(bag.materials.fibre) == 8, "two coconuts go in and no grass")
	check(walk.look.get("of", "") == "coconut" and int(walk.look.n) == 2, "it knows what it holds")
	Refine.take_back(sim, walk)
	check(int(bag.gifts.coconut) == 3, "and gives them back")
	Refine.fill(sim, walk, 1, now, "coconut")
	sim.state.crab.walks = int(sim.state.crab.walks) + 9
	await wait(1.0)
	main.furniture.sets.yard.touch(walk, Vector2.ZERO)
	await until(func() -> bool: return int(bag.materials.get("rope", 0)) == 1, "one coconut is one rope")
	Refine.fill(sim, walk, 1, now)
	check(not walk.look.has("of") and int(bag.materials.fibre) < 8, "grass still works as before")


func page() -> Node:
	return main.furniture.sets.yard.page


func case_jam_goes_into_what_is_baked() -> void:
	await quiet_home()
	var s: Sim = sim
	s.state.kitchen.dishes = {"jam_red": 2, "jam_gold": 1}
	s.state.bag.gifts = {"taro": 1}
	check(Kitchen.held(s, Kitchen.ANY_JAM) == 3 and "jam_red" in Kitchen.larder(s, true) and "jam_red" not in Kitchen.larder(s), "an oven takes jam and a pot doesn't")
	check(Kitchen.cook(s, ["jam_red"], 5.0) == "", "it is never boiled again")
	check(Kitchen.cook(s, Kitchen.things_for(s, Kitchen.about("jam_buns").from), 5.0, true) == "jam_buns", "jam and taro are buns")
	check(Kitchen.bowls(s, "jam_red") == 1 and Kitchen.bowls(s, "jam_buns") >= 2 and not s.state.bag.gifts.has("taro"), "made of the jam there was most of: %s" % s.state.kitchen.dishes)
	check(Kitchen.dish_from(["jam_red", "jam_gold"], true) == "jam_tarts", "two jams are tarts")
