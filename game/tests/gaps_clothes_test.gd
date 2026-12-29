extends "res://tests/faults_animals_test.gd"
## Clothes, where a refusal once misled or a touch did nothing: sewing for somebody on a beach, a colour that is there already,
## something for a scarecrow, and what is said to somebody whom only one kind of thing fits.
##   scripts/test.py gaps_clothes


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1 or OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["sewing_ashore", "a_colour_it_has_already", "a_flower_from_the_satchel", "onto_the_scarecrow", "what_fits_whom", "what_is_short_says_where", "saved_is_not_sent", "a_crown_leaves_the_last"]))


func says() -> String:
	return main.hud._said.text


func set_up() -> void:
	await garden([["sewing_basket", 3, 3], ["washing_line", 1, 1], ["scarecrow", 5, 3]])
	sim.state.wardrobe = {"items": [], "next_uid": 1}
	sim.crabs.data.waiting["long_sand"] = {"kind": "pebble", "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
	sim.crabs.bring_home("long_sand", main.clock.now())
	sim.state.bag.materials.fibre = 9
	sim.state.bag.gifts.pigface = 9
	main.crabs._show_home()
	await wait(1.0)


func who() -> String:
	return "crab:%d" % int(sim.state.crabs.mine[0].uid)


## Lets something go so that it is over this point of the screen.
func let_go_over(how: String, id: String, at: Vector2) -> void:
	main.hud._said.text = ""
	main.hands.finger = at + Vector2(0, Hands.ABOVE * 0.6)
	main.hands.take_out(how, id)
	main.hands.finger = at + Vector2(0, Hands.ABOVE * 0.6)
	main.hands.let_go()
	await process_frame


func case_sewing_ashore() -> void:
	await set_up()
	sim.state.pack = {"fibre": 9}  # What stays at home can't be used down there.
	await go_ashore()
	main.dressing.dress_up(who())
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "what would fit is laid out")
	var at: int = main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == "sew" and t.id == "straw_hat")
	await tap_at(main.hud.cloth.middle_of(at))
	await wait(0.6)
	check(main.hud.cloth.act.get("says") == main.words.satchel.sew, "it can be sewn on the beach too")
	await tap_act()
	await wait(0.6)
	check(Wardrobe.on(sim, who()).get("head", {}).get("id") == "straw_hat", "and is on them")


func case_a_colour_it_has_already() -> void:
	await set_up()
	var hat := Wardrobe.find(sim, "straw_hat", 0.0)
	var shirt := Wardrobe.find(sim, "striped_shirt", 0.0)
	Wardrobe.wear(sim, int(shirt.uid), 0.0)
	var pal: SmallCrabs.Pal = main.dressing._pal_of(who())
	main.person.position = main.home.tile_middle(Vector2i(0, 5))
	await let_go_over("dye", "pigface", on_screen(pal.middle()))
	check("nothing on" in says(), "somebody with nothing on: " + says())
	Wardrobe.lend_to(sim, int(hat.uid), who())
	await let_go_over("dye", "pigface", on_screen(pal.middle()))
	check(hat.dye == "pigface", "their hat takes the colour")
	main.person.global_position = pal.node.global_position + Vector3(0.1, 0, 0)
	await let_go_over("dye", "pigface", on_screen(pal.middle()))
	check(shirt.dye == null and says() == Wardrobe.words().same_colour, "the same again doesn't go on to the player's shirt: " + says())
	check(int(sim.state.bag.gifts.pigface) == 8, "and isn't used up")


func case_a_flower_from_the_satchel() -> void:
	await set_up()
	var shirt := Wardrobe.find(sim, "striped_shirt", 0.0)
	Wardrobe.wear(sim, int(shirt.uid), 0.0)
	await let_go_over("gift", "pigface", on_screen(main.person.global_transform * Vector3(0, 0.62, 0)))
	check(says() == Wardrobe.words().dye_there and int(sim.state.bag.gifts.pigface) == 9, "it says where clothes are dyed: " + says())


func case_onto_the_scarecrow() -> void:
	await set_up()
	var crow := thing("scarecrow")
	var at := func() -> Vector2: return on_screen(main.home.things[int(crow.uid)].global_transform * Vector3(0, 1.2, 0))
	await bring(at)
	main.walker.stop()
	main.person.position = main.home.tile_middle(Vector2i(0, 5))
	var hat := Wardrobe.find(sim, "straw_hat", 0.0)
	main.dressing.drop_garment(int(hat.uid), at.call(), at.call())
	check(hat.at == "scarecrow" and int(hat.line_uid) == int(crow.uid), "a hat goes on it")
	var boots := Wardrobe.find(sim, "rain_boots", 0.0)
	main.dressing.drop_garment(int(boots.uid), at.call(), at.call())
	check(boots.at == "basket", "boots don't: it has no feet")
	Wardrobe.lend_to(sim, int(hat.uid), who())
	main.dressing.drop_garment(int(hat.uid), at.call(), at.call())
	check(hat.at == "scarecrow" and not hat.has("who"), "and it can come from somebody who has it on")


func case_what_fits_whom() -> void:
	await set_up()
	var said := func(whom: String) -> String:
		main.dressing.give(main.dressing._known(whom), Wardrobe.find(sim, "dungarees", 0.0))
		return says()
	var crab: String = said.call(who())
	check("a hat, or something for the neck" in crab, crab)
	var doris: String = said.call("named:doris")
	check("something for the neck" in doris and "a hat" not in doris, doris)
	var walter: String = said.call("named:walter")
	check("a hat" in walter and "neck" not in walter, walter)
	check("{" not in crab + doris + walter, "every word is filled in")


func case_what_is_short_says_where() -> void:
	await set_up()
	sim.state.bag.materials.fibre = 0
	main.satchel.open("sewing")
	var short: Dictionary = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.id == "straw_hat")[0]
	main.satchel._say_short(short)
	check(says().length() > "That still needs 2 grass.".length() + 5, "where there is more: " + says())
	sim.state.bag.gifts.clear()
	main.satchel.fill()
	var crown: Array = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.id == "flower_crown")
	main.satchel._say_short(crown[0])
	check("2 more flowers" in says(), says())


func case_saved_is_not_sent() -> void:
	await set_up()
	main.postcards.show_card(main.pictures.keep(Image.create_empty(8, 10, false, Image.FORMAT_RGB8), {}), Callable())
	await main.postcards._do("keep")
	main.postcards._do("send")
	main.postcards._on_apple({"e": "shared", "done": true, "to": "com.apple.UIKit.activity.SaveToCameraRoll"})
	check(main.postcards.page.hint() == main.words.postcards.in_photos, "in the photos")
	main.postcards._on_apple({"e": "shared", "done": true, "to": "com.apple.UIKit.activity.Message"})
	check(main.postcards.page.hint() == main.words.postcards.sent, "sent")
	main.postcards.close()


func case_a_crown_leaves_the_last() -> void:
	await set_up()
	sim.state.bag.gifts = {"midnight_glory": 1, "sea_daisy": 3}
	Wardrobe.sew(sim, "flower_crown", 0.0)
	check(int(sim.state.bag.gifts.get("midnight_glory", 0)) == 1, "the only one of its kind is left while there are more of another")
	sim.state.bag.gifts = {"midnight_glory": 1, "sea_daisy": 1}
	check(not Wardrobe.sew(sim, "flower_crown", 0.0).is_empty(), "and used if there is nothing else")
