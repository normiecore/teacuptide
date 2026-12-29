extends "res://tests/build_play_test.gd"
## Books, Settings, names and the Build tray for somebody who has never seen them: there is always a way out, a stray touch
## neither ends nor starts anything, and every tray says what to do with it.


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["putting_back_and_undoing_have_one_word", "nothing_lies_over_the_open_list", "sewing_asks_first", "every_page_has_its_way_out_on_the_screen", "back_goes_to_the_same_place_in_the_list", "a_name_can_be_kept", "reading_back_up_closes_nothing",
			"one_book_after_another_keeps_the_world_at_rest", "build_says_what_to_do", "build_is_pulled_down_like_the_others"]))


func with_a_crab() -> int:
	sim.crabs.data.waiting["long_sand"] = {"kind": "pebble", "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
	sim.crabs.bring_home("long_sand", main.clock.now())
	var c: Dictionary = sim.crabs.mine()[0]
	c.name = "Button"
	return int(c.uid)


func on_the_screen(text: String) -> bool:
	var b := button(text)
	return b != null and b.is_visible_in_tree() and b.get_global_rect().position.y >= 0.0 and b.get_global_rect().end.y <= root.get_visible_rect().size.y


func case_every_page_has_its_way_out_on_the_screen() -> void:
	await open_home(begun())
	var uid := with_a_crab()
	main.crabs.open_book()
	var book: CrabBook = main.crabs.book
	book.show_crab(uid)
	await wait(0.6)
	check(on_the_screen("Back"), "a small crab's page can be left")
	var b := button("Change its name")
	check(b != null and b.get_theme_stylebox("normal") is StyleBoxFlat, "and what can be done there looks like something to touch")
	await press("Back")
	await wait(0.4)
	check(on_the_screen("Close"), "back at the first page")


func case_back_goes_to_the_same_place_in_the_list() -> void:
	var home := begun()
	await open_home(home)
	with_a_crab()
	var one: Dictionary = sim.crabs.mine()[0]
	for i in 60:
		var c := one.duplicate(true)
		c.uid = 1000 + i
		c.out = false
		c.name = "Crab %d" % i
		sim.crabs.data.mine.append(c)
	main.crabs.open_book("mine")
	await wait(0.6)
	var book: CrabBook = main.crabs.book
	book._slides.scroll_vertical = 900
	await wait(0.3)
	check(book._slides.scroll_vertical == 900, "the list is long")
	book.show_crab(1020)
	await wait(0.4)
	check(book._slides.scroll_vertical == 0, "a crab's page begins at its top")
	await press("Back")
	await wait(0.4)
	check(book._slides.scroll_vertical == 900, "Back leads to where the list was left (%d)" % book._slides.scroll_vertical)
	await press("Close")
	check(not main.hud.is_open(), "and Close to the garden")


func case_a_name_can_be_kept() -> void:
	await open_home(begun())
	var uid := with_a_crab()
	main.crabs.open_book()
	main.crabs.book.show_crab(uid)
	main.crabs.book._name_it(uid)
	await wait(0.8)
	await press("Keep Button")
	await wait(0.5)
	check(sim.crabs.by_uid(uid).name == "Button" and is_instance_valid(main.crabs.book) and main.crabs.book.visible, "the name is kept, and the page is back")
	main.crabs.close_book()
	await wait(0.4)
	var called: String = sim.state.crab.name
	main.ask_name(func() -> void: pass)
	await wait(0.8)
	await press("Keep " + called)
	await wait(0.5)
	check(sim.state.crab.name == called and not main.hud.is_open(), "and so can the large crab's")


func case_reading_back_up_closes_nothing() -> void:
	await open_home(begun())
	main.open_settings(true)
	await wait(0.8)
	await press("Credits")
	await wait(0.6)
	check(is_instance_valid(main.hud._reading), "the credits are open")
	await drag(Vector2(195, 640), Vector2(195, 760))
	await wait(0.4)
	check(is_instance_valid(main.hud._reading) and main.hud.is_open(), "pulling the words down closes nothing")
	await press("Back")
	await wait(0.5)
	check(button("Credits") != null, "Back goes to where they were opened from")


func case_one_book_after_another_keeps_the_world_at_rest() -> void:
	await open_home(begun())
	with_a_crab()
	main.crabs.open_book()
	await wait(0.3)
	main.crabs.close_book()
	main.crabs.open_book()
	await wait(0.3)
	check(main.look.covered, "the world under the second book rests")
	main.crabs.close_book()
	await wait(0.3)
	check(not main.look.covered, "and is drawn again once it is shut")


func case_build_says_what_to_do() -> void:
	await open_home(begun())
	await open_tray()
	var how: Dictionary = main.words.hints.build_how
	var boards: String = how.Boards.format({"squares": main.build.squares_left()})  # They are chosen first.
	check(main.hud.toast_text() == boards, "it says how ground is drawn: " + main.hud.toast_text())
	check(not main.tides._is_quiet(), "no sight takes the view meanwhile")
	main.hud.hush()
	await wait(0.6)
	await tap_at(Vector2(200, 130))
	await wait(0.2)
	check(main.hud.toast_text() == boards, "a touch beside the garden says it again: " + main.hud.toast_text())
	main.build.show_tab(3)
	await wait(0.2)
	check(main.hud.toast_text() == main.words.hints.house_no_wall, "with no house, doors need walls first")
	main.build.show_tab(0)
	await choose("sand")
	await draw([Vector2i(5, 3), Vector2i(6, 3)])
	await lift_finger(Vector2i(6, 3))
	main.hud.hush()
	await wait(0.6)
	main.build.show_tab(1)
	main.build.show_tab(0)
	await wait(0.4)
	check(main.hud.toast_text() != how.Ground, "whoever has drawn some isn't told again")
	await draw([Vector2i(5, 3)])
	await lift_finger(Vector2i(5, 3))
	check(main.hud.toast_text() == how.Ground, "a touch that changes nothing is answered: " + main.hud.toast_text())


func case_build_is_pulled_down_like_the_others() -> void:
	await open_home(begun())
	await open_tray()
	var top: Vector2 = main.build._box().position + Vector2(195, 8)
	await drag(top, top + Vector2(0, 90))
	await wait(0.8)
	check(not main.build.on, "the tray goes with the finger")
	await open_tray()
	check(main.build.on, "and opens again")


## A walk's button lay on the open list, Nipper talked underneath it, and a touch there went to both.
func case_nothing_lies_over_the_open_list() -> void:
	await open_home(begun())
	await wait(1.0)
	main.hud.say("Something worth hearing.", 3.0, "Nipper")
	await wait(0.6)
	main.hopes.open_page()
	await until(func() -> bool: return main.hud._said.modulate.a <= 0.0, "his words step aside for the list", 2.0)
	check(not main.crab_button._clear(), "and so does the button of the walk")
	await wait(3.0)
	main.crabs.close_book()
	await until(func() -> bool: return main.hud._said.modulate.a > 0.9, "the words come back to be read", 2.0)


## In the sewing basket a touch used up the grass at once, where the satchel only told about a thing.
func case_sewing_asks_first() -> void:
	await open_home(begun())
	sim.state.bag.materials.fibre = 2
	main.satchel.open("sewing")
	await until(func() -> bool: return main.hud.cloth.out > 0.95, "the basket is laid out", 4.0)
	var cloth: Cloth = main.hud.cloth
	var of := func(id: String) -> int: return cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == "sew" and t.id == id)
	main.satchel._choose(cloth.things[of.call("woolly_hat")], of.call("woolly_hat"))
	check(cloth.act.get("short", false), "one that wants more says so on its button")
	main.satchel._choose(cloth.things[of.call("straw_hat")], of.call("straw_hat"))
	check(int(sim.state.bag.materials.fibre) == 2 and cloth.act.get("says") == main.words.satchel.sew, "a touch uses nothing up")
	main.satchel._do()
	await until(func() -> bool: return int(sim.state.bag.materials.fibre) == 0, "the button sews it", 4.0)


## Put back meant the satchel to some and the old spot to others, and beside Put away it was a riddle. Now it is Undo everywhere.
func case_putting_back_and_undoing_have_one_word() -> void:
	await open_home(begun())
	var uid: int = sim.state.home.items[0].uid
	main.arrange._uid = uid
	check(main.arrange._says({"kind": "back"}) == "Undo", "what was moved is undone")
	main.arrange._new = {"uid": uid, "how": "stored", "fresh": false, "skin": null}
	check(main.arrange._says({"kind": "back"}) == "Undo", "what is new says the same")
