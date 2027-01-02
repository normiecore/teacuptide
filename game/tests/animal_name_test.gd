extends "res://tests/hold_ground_test.gd"
## A touch on an animal at home gives its name and nothing else, a touch on the name its page, and a hold what there is to
## say. By touch in the real game. See play/animal_name.gd.


func _init() -> void:
	OS.set_environment("ONLY", OS.get_environment("ONLY") if OS.get_environment("ONLY") != "" else ",".join(["a_touch_gives_the_name", "the_name_opens_the_page", "photograph_opens_the_camera", "held_it_speaks", "things_come_first", "not_while_planting",
			"large_ones_too", "the_camera_says_all", "a_frog_in_a_bowl", "who_lives_here_is_held"]))


## Has one of these come, and stand still on a square.
func visitor(id: String, kind: int, tile := Vector2i(4, 4)) -> Critters.One:
	main.light_override = "day"
	var key := "home %d day" % int(sim.state.visit.number)
	main.wildlife._drawn = {key: [{"id": id, "kind": kind, "spot": "ground", "count": 1}]}
	main.wildlife._shown.erase(main.wildlife.at_home)
	main.wildlife._landing = key
	await until(func() -> bool: return main.wildlife.at_home.ones.any(func(o: Critters.One) -> bool: return o.id == id), "%s comes" % id, 20.0)
	var one: Critters.One = main.wildlife.at_home.ones.filter(func(o: Critters.One) -> bool: return o.id == id)[0]
	one.path.clear()
	one.flight = {}
	one.on_step = {}
	one.tile = tile
	one.wait = 90.0
	one.ease_ = 1.0
	one.noted = true
	one.node.position = main.home.tile_middle(tile)
	main.hud.hush()
	await wait(0.3)
	return one


func said() -> String:
	return main._called.get("name", "") if main._called.get("left", 0.0) > 0.0 else ""


func case_a_touch_gives_the_name() -> void:
	await full()
	var one := await visitor("wagtail", 1)
	var view := [main.view.turn, main.view.tilt, main.view.zoom, main.view.slide, main.view.shot]
	var stood: Vector2i = main.walker.tile
	await tap_at(on_screen(one.middle()))
	await wait(0.3)
	check(said() == "Fantail", "what most people would say, not the group's name: %s" % said())
	check(main.hud.label_rect("Fantail").has_area(), "and it can be seen")
	check("Hold" in main.hud._does.text and main.hud._does.visible, "under it how to hear more, the first time")
	await picture("animal_name")
	check(not main.hud.has_bubble() and main.hud.toast_text() == "" and not main.hud.is_open(), "nothing is there to close")
	check(one.held and Wildlife.has_met(sim, "wagtail"), "it looks up, and is in the book")
	await wait(1.0)
	check([main.view.turn, main.view.tilt, main.view.zoom, main.view.slide, main.view.shot] == view and main.walker.tile == stood and not main.walker.is_walking(), "the view and the player stay")
	await wait(4.0)
	check(said() == "" and not one.held, "the name goes by itself, and the bird goes on with its day")
	await tap_at(on_screen(one.middle()) + Vector2(70, 0))
	check(said() == "", "beside it is not on it")


func case_the_name_opens_the_page() -> void:
	await full()
	var one := await visitor("wagtail", 0)
	await tap_at(on_screen(one.middle()))
	await wait(0.3)
	var label: Rect2 = main.hud.label_rect("Willie wagtail")
	check(main.hud._labels["Willie wagtail"].dotted, "dots say that it can be touched")
	await tap_at(label.get_center())
	if main.postcards.has_method("open_at"):
		await wait(0.8)
		check(kinds() == ["about", "photo"], "About and Photograph come up under it: %s" % [kinds()])
		check(main.arrange.tokens.all(func(t: Dictionary) -> bool: return t.at.y > label.end.y), "and not over the name")
		await picture("animal_choices")
		await wait(1.0)
		check(said() == "Willie wagtail" and one.held, "the name stays as long as they do")
		await tap_at(token("about").at)
	await wait(0.4)
	check(main.hud.is_open() and is_instance_valid(main.wildlife.page), "its page opens")
	var words: Array = main.wildlife.page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check("Willie wagtail" in words and Wildlife.fact("wagtail", 0) in words, "the right one: %s" % [words.slice(0, 6)])
	check(not one.held, "and the bird is let go")
	main.hud.close()
	await wait(0.8)


func case_photograph_opens_the_camera() -> void:
	await full()
	if not main.postcards.has_method("open_at"):
		return
	var one := await visitor("wagtail", 0)
	await tap_at(on_screen(one.middle()))
	await wait(0.3)
	await tap_at(main.hud.label_rect("Willie wagtail").get_center())
	await wait(5.0)
	check(main.arrange._out == 0.0 and said() == "" and not one.held, "left alone they go, and the name with them: %s %s" % [main.arrange._out, said()])
	await tap_at(on_screen(one.middle()))
	await wait(0.3)
	await tap_at(main.hud.label_rect("Willie wagtail").get_center())
	await wait(0.8)
	await tap_at(token("photo").at)
	await wait(1.5)
	check(main.postcards.framing and not one.held, "the camera is open, and the bird goes on with its day")
	check(Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(-60).has_point(on_screen(one.middle())), "turned to it: %s" % on_screen(one.middle()))
	await picture("animal_camera")
	main.postcards.close()
	await wait(1.0)


func case_held_it_speaks() -> void:
	await full()
	var one := await visitor("wagtail", 0)
	await hold(on_screen(one.middle()), 0.8)
	await wait(0.4)
	check(main.hud.has_bubble() or main.hud.toast_text() != "", "held, there is something to say about it")
	check(sim.seen("held_animal"), "that is remembered")
	main.hud.close()
	main.hud.hush()
	await wait(1.0)
	await tap_at(on_screen(one.middle()))
	await wait(0.2)
	check(said() == "Willie wagtail" and not main._called.has("does"), "and the name no longer says so: %s" % [main._called])


## A table stands in front of a bird, and a plant under it.
func case_things_come_first() -> void:
	await full([["table", 3, 3]], [["taro", 6, 2, 3]])
	var one := await visitor("wagtail", 0, Vector2i(5, 5))
	for thing_: Dictionary in [thing("table"), sim.state.home.plants[0]]:
		var at := on_screen(main.home.things[int(thing_.uid)].global_position + Vector3(0, 0.25, 0))
		one.node.global_position = main.home.things[int(thing_.uid)].global_position + Vector3(0, 0.2, 0)
		main.hands.thing_at(at)
		check(not main.wildlife.tap_home(at, main.hands.gap_to_thing - 12.0) and said() == "", "the touch is for the %s" % thing_.id)


func case_not_while_planting() -> void:
	await full()
	var one := await visitor("wagtail", 0)
	main.satchel.open()
	await wait(0.6)
	check(main.wildlife.naming.is_in_the_way(), "not while a tray is out to choose from")
	check(not main.wildlife.tap_home(on_screen(one.middle()), INF) and said() == "", "nobody is touched then")
	main.hud.close()
	await wait(0.8)  # A touch right after that is one too many.
	check(not main.wildlife.naming.is_in_the_way(), "afterwards they are again")


func case_large_ones_too() -> void:
	await full()
	var one := await visitor("kangaroo", 2)
	var stood: Vector3 = main.person.position
	await tap_at(on_screen(one.middle()))
	await wait(1.0)
	check(said() == Wildlife.everyday("kangaroo", 2), "a kangaroo has its name: %s" % said())
	check(main.person.position.distance_to(stood) < 0.05, "and nobody walks off to it")


func case_a_frog_in_a_bowl() -> void:
	await full()
	sim.state.creatures = {"tree_frog": {"step": "settled", "since_utc": main.clock.now(), "home_uid": null}}
	main.home.show_animals()
	var who := "tree_frog"
	main.home.animals[who].visible = true
	main.wildlife.naming.touch_regular(who, main.home.animals[who])
	check(said() == Wildlife.everyday(Regulars.IDS[who], 0), "its kind: %s, %s" % [who, said()])
	main.wildlife.naming.tap_name(said())
	if main.postcards.has_method("open_at"):
		main.arrange._beside.offers[0][1].call()
	check(main.hud.is_open(), "and its page opens too")
	main.hud.close()
	await wait(0.8)


## Somebody who lives here is stroked at a touch, as before. Held there is something to say about its kind, with Feed and Dress.
func case_who_lives_here_is_held() -> void:
	await full()
	await company()
	var one: Critters.One = main.kin.out.ones[0]
	main.kin._errand.clear()
	one.path.clear()
	one.tile = Vector2i(4, 4)
	one.wait = 90.0
	one.asleep = false
	one.node.position = main.home.tile_middle(one.tile)
	await wait(0.2)
	await hold(on_screen(one.middle()), 0.8)
	await wait(0.6)
	check(main.hud.has_bubble(), "it has something to say")
	check("food" in kinds() and "dress" in kinds(), "and Feed and Dress lie beside it: %s" % [kinds()])
	await picture("kin_held")


## Through the camera at home the note has all that it has on a beach (field_journal_test.gd).
func case_the_camera_says_all() -> void:
	await full()
	for each: Array in [["christmas_beetle", 3], ["wagtail", 3], ["kangaroo", 2]]:
		var one := await visitor(each[0], each[1])
		main.postcards.open()
		main.postcards.look_at_them(main.postcards.spotting.of(one.node))
		await wait(0.3)
		var c: CameraPage = main.postcards.camera
		check(c.has_note() and c._name.text == Wildlife.called(each[0], each[1]) and Wildlife.kind_of(each[0], each[1]).latin in c._under.text and c._fact.text == Wildlife.fact(each[0], each[1]) and c._its_page.visible, "%s: %s" % [c._name.text, c._under.text])
		main.postcards.close()
		await wait(0.3)
