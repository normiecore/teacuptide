extends "res://tests/home_base.gd"
## Makes tea, hangs up flowers, fills the pantry, washes and bakes, by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_kitchen_test.gd


func play() -> void:
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["tea", "drying", "pantry", "counter", "plates", "oven", "saved"]:
		sim.state.home.items = []
		main.home.refresh()
		await call(part)


func kitchen() -> Node:
	return main.furniture.sets.kitchen


func cup() -> bool:
	return main.person._bowl != null


func tea() -> void:
	sim.state.kitchen.hot_until_utc = null
	put("tea_tray", Vector2i(2, 2))
	await tap_thing("tea_tray", Vector3(-0.12, 0.42, 0))
	var greens := int(sim.state.bag.gifts.sea_spinach)
	await picture("tea_cloth")
	await tap_on_cloth("tea", "sea_spinach")
	check(int(sim.state.bag.gifts.sea_spinach) == greens and not cup(), "nothing is used up before it is poured")
	await tap_act()
	await until(cup, "there is a cup in the hand")
	await picture("tea")
	check(int(sim.state.bag.gifts.sea_spinach) == greens - 1, "one leaf went in")
	await until(func() -> bool: return not cup(), "and it is drunk")
	check(Kitchen.is_hot(sim, main.clock.now()) and not Kitchen.is_fed(sim, main.clock.now()), "tea warms, but it isn't dinner")
	check(sim.seen("used:tea_tray"), "Nipper need not mention it again")
	sim.state.bag.gifts = {}
	await tap_thing("tea_tray", Vector3(-0.12, 0.42, 0))
	await until(cup, "with nothing picked there is hot water")
	check(main.hud.toast_text().begins_with("Just hot water"), "which it says")
	sim.put_away(thing("tea_tray"))
	main.home.refresh()
	await until(func() -> bool: return not cup(), "the cup is finished though the tray has gone")
	# From where they sit.
	put("tea_tray", Vector2i(2, 2))
	put("log_stool", Vector2i(3, 2))
	await tap_thing("log_stool", Vector3(0, 0.3, 0))
	await until(func() -> bool: return main.person.action == "sit", "sitting beside it")
	await tap_thing("tea_tray", Vector3(-0.12, 0.42, 0))
	await until(cup, "tea reaches a seat")
	check(main.person.action == "sit", "without getting up")
	await picture("tea_sitting")
	await until(func() -> bool: return not cup(), "and it is drunk there")
	sim.state.bag.gifts = {"pigface": 3, "taro": 4, "sea_spinach": 3, "lilly_pilly": 3, "beach_glory": 3, "coast_rosemary": 3, "ginger": 2, "moonflower": 2, "coconut": 2, "sea_daisy": 2}


func drying() -> void:
	put("drying_rack", Vector2i(2, 2))
	await tap_thing("drying_rack", Vector3(0, 0.4, 0))
	for id: String in ["pigface", "coast_rosemary", "ginger", "moonflower"]:
		await tap_on_cloth("gift", id)
	await until(func() -> bool: return Holds.count(thing("drying_rack")) == 4, "four bunches hang there")
	await until(func() -> bool: return not main.hud.cloth.open, "and the cloth goes away by itself")
	var fresh: String = main.home._shown[int(thing("drying_rack").uid)]
	await wait(1.0)
	await picture("drying_fresh")
	for each: Dictionary in thing("drying_rack").look.on:
		each.t -= 90000.0
	main.home.refresh()
	check(main.home._shown[int(thing("drying_rack").uid)] != fresh, "a day later they look dried")
	await wait(1.0)
	await picture("drying_dry")
	var had := int(sim.state.bag.gifts.pigface)
	await tap_thing("drying_rack", Vector3(-0.285, 0.96, 0.02))
	await touch_button("take")
	await until(func() -> bool: return Holds.count(thing("drying_rack")) == 3, "one can be taken down")
	check(int(sim.state.bag.gifts.pigface) == had + 1, "it is back in the satchel")
	check(kitchen().given(thing("drying_rack"), "gift", "coconut") and Holds.count(thing("drying_rack")) == 3, "a coconut has no stem")
	check(kitchen().given(thing("drying_rack"), "gift", "sea_daisy") and Holds.count(thing("drying_rack")) == 4, "a daisy let go over it hangs up")
	var all: int = sim.state.bag.gifts.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)
	sim.put_away(thing("drying_rack"))
	main.home.refresh()
	check(sim.state.bag.gifts.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0) == all + 4, "putting it away gives them all back")
	check(not sim.state.bag.stored_items[-1].has("look"), "and it is a rack like any other")


func pantry() -> void:
	sim.state.kitchen.dishes = {"roast_taro": 1, "berry_buns": 2, "ginger_tea": 1, "taro_loaf": 1, "birthday_cake": 1, "coconut_slice": 1}
	put("pantry", Vector2i(2, 2))
	await tap_thing("pantry", Vector3(0, 0.75, 0.1))
	for id: String in ["birthday_cake", "roast_taro", "berry_buns", "ginger_tea", "taro_loaf", "coconut_slice"]:
		await tap_on_cloth("dish", id)
	await until(func() -> bool: return Holds.count(thing("pantry")) == 6, "six dishes on the shelves")
	await wait(1.0)
	await picture("pantry")
	await tap_thing("pantry", Vector3(0.205, 0.72, 0.02))
	await touch_button("eat")
	await until(func() -> bool: return main.person.eating > 0.0 or main.person.sipping, "one can be eaten from there", 30.0)
	check(Holds.count(thing("pantry")) == 5, "and it has left the shelf")
	await until(func() -> bool: return main.person.eating == 0.0, "eaten")
	await tap_thing("pantry", Vector3(0.205, 0.72, 0.02))
	await tap_on_cloth("back")
	check(Holds.count(thing("pantry")) == 0 and Kitchen.bowls(sim, "birthday_cake") == 1, "all of them can be taken back")
	await until(func() -> bool: return main.hud.cloth.out < 0.05, "the cloth rolls away")


func counter() -> void:
	sim.state.kitchen.dishes = {"roast_taro": 1}
	put("kitchen_counter", Vector2i(2, 2))
	await tap_thing("kitchen_counter", Vector3(-0.55, 0.85, 0))
	await until(func() -> bool: return main.person.action == "splash", "the sink washes hands")
	await until(func() -> bool: return main.person.action == "", "for a moment")
	await tap_thing("kitchen_counter", Vector3(0.55, 0.85, 0.05))
	await tap_on_cloth("dish", "roast_taro")
	await tap_on_cloth("gift", "beach_glory")
	await until(func() -> bool: return Holds.count(thing("kitchen_counter")) == 2, "a dish and a flower on the counter")
	await wait(1.0)
	await picture("counter")
	await tap_thing("kitchen_counter", Vector3(0.10, 0.92, 0.06))
	await touch_button("eat")
	await until(func() -> bool: return main.person.eating > 0.0, "the dish is eaten from there", 30.0)
	await until(func() -> bool: return main.person.eating == 0.0, "eaten")


## Plates come later. Until then the rack only knows what isn't one.
func plates() -> void:
	put("plate_rack", Vector2i(2, 2))
	sim.state.bag.keepsakes = ["s_teapot"]
	await tap_thing("plate_rack", Vector3(0, 0.85, 0))
	await until(func() -> bool: return "plates" in main.hud.toast_text(), "it says what it is waiting for")
	check(kitchen().given(thing("plate_rack"), "keepsake", "s_teapot") and Shelf.shows(thing("plate_rack")).is_empty(), "a teapot is not a plate")
	sim.state.bag.keepsakes = ["plate:a", "plate:b"]
	check(kitchen().given(thing("plate_rack"), "keepsake", "plate:a") and Shelf.shows(thing("plate_rack")).size() == 1, "a plate is")
	sim.put_away(thing("plate_rack"))
	check("plate:a" in sim.state.bag.keepsakes, "and comes back")
	main.home.refresh()


func oven() -> void:
	sim.state.kitchen.recipes_utc = {}
	sim.state.kitchen.dishes = {}
	put("bread_oven", Vector2i(2, 2))
	check(not sim.is_on(thing("bread_oven")), "an oven starts cold")
	await tap_thing("bread_oven", Vector3(-0.42, 0.95, 0.2))
	await until(func() -> bool: return sim.is_on(thing("bread_oven")), "a touch lights it")
	await until(func() -> bool: return main.furniture.sets.kitchen._smoke.size() == 3, "and the chimney smokes")
	await picture("oven")
	await tap_thing("bread_oven", Vector3(-0.42, 0.95, 0.2))
	await tap_on_cloth("food", "taro")
	await picture("oven_cloth")
	await tap_on_cloth("cook")
	await until(func() -> bool: return Kitchen.bowls(sim, "taro_loaf") == 1, "taro comes out as a loaf")
	check(sim.seen("used:bread_oven"), "and Nipper need not suggest baking again")
	await wait(0.5)
	await picture("oven_loaf")
	await wait(3.0)
	check(Kitchen.dish_from(["taro"]) == "roast_taro", "and as roast taro from a fire")
	check(Kitchen.dish_from(["banana", "ginger"], true) == "ginger_banana_loaf", "what an oven has no way of its own with comes out as from a pot")
	sim.put_away(thing("bread_oven"))
	main.home.refresh()
	await wait(1.5)
	check(not main.furniture.sets.kitchen._smoke[0].visible, "no smoke without an oven")


func saved() -> void:
	sim.state.kitchen.dishes = {"roast_taro": 1}
	var rack := put("drying_rack", Vector2i(1, 2))
	var shelf := put("pantry", Vector2i(3, 2))
	Holds.put(sim, rack, "gift", "pigface", main.clock.now(), 2)
	Holds.put(sim, shelf, "dish", "roast_taro", main.clock.now(), 5)
	var again := SaveFile.decode(SaveFile.encode(sim.state))
	for item: Dictionary in again.home.items:
		check(Holds.count(item) == 1 and Holds.on(item)[2 if item.id == "drying_rack" else 5] != null, "%s is saved as it was" % item.id)
