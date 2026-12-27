extends "res://tests/home_base.gd"
## Somebody small turns up, and is looked after by touch alone: met, given a bowl and a name, then a nest, food and a
## stroke. It comes running the next time, and has a page. Then the same for a frog that settled here by itself.
## godot --headless --path game --fixed-fps 160 -s res://tests/kin_play_test.gd


func play() -> void:
	sim.state.visit.number = 2
	main.nipper._hush = 99.0
	await comes()
	await bowl()
	await nest()
	await kindness()
	await comes_running()
	await its_page()
	await frog()
	await packed()


func one() -> Critters.One:
	return main.kin.out.ones[0] if is_instance_valid(main.kin.out) and not main.kin.out.ones.is_empty() else null


func dot() -> Dictionary:
	return one().own


func touch_it() -> void:
	await until(func() -> bool: return one().path.is_empty() and one().flight.is_empty(), "it stands still for a moment")
	await bring(func() -> Vector2: return on_screen(one().middle()))
	await tap_at(on_screen(one().middle()))


func made(what: String) -> Dictionary:
	return {"rings": Pottery.low(Pottery.lump()) if what == "bowl" else Pottery.lump(), "glaze": "", "bands": []}


func comes() -> void:
	await until(func() -> bool:
		main.nipper._hush = 99.0
		return one() != null, "somebody small turns up")
	check(not dot().met and one().node.visible, "it waits at the edge")
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "kin_meet"), "and Nipper can show where")
	await wait(1.0)
	await picture("waiting")
	await touch_it()
	await until(func() -> bool: return dot().met, "walking up to it is meeting it")
	await wait(1.5)
	await picture("met")


func bowl() -> void:
	sim.state.bag.stored_items.append({"id": "clay_bowl", "from_place": "long_sand", "skin": null, "look": made("bowl")})
	var item := sim.place_stored("clay_bowl", Vector2i(3, 3), 0, main.clock.now())
	main.home.refresh()
	main.kin._shut_off[int(item.uid)] = main.time()  # Somebody stood in its way just then.
	main.nipper._rethink()
	check(main.nipper._all.all(func(i: Dictionary) -> bool: return i.id not in ["kin_bowl", "kin_put", "kin_wheel", "kin_stuff"]), "nobody asks for a bowl that stands there")
	await until(func() -> bool: return one().act == "drink", "it finds the bowl by itself, and soon", 25.0)
	check(item.look.full, "there is water in the first one")
	await wait(1.5)
	await picture("drinks")
	await until(func() -> bool: return dot().name == Kin.own_name(dot()), "and then Nipper says what it is called")
	await wait(0.6)
	await picture("naming")
	check(not main.hud.is_open(), "which nobody is asked for")
	await wait(1.0)


func nest() -> void:
	sim.state.bag.stored_items.append({"id": "clay_nest", "from_place": "long_sand", "skin": null, "look": made("nest")})
	put_nest()
	await until(func() -> bool: return dot().made.has("nest"), "it gets into its nest")
	await until(func() -> bool: return one().spot == "nest" and one().flight.is_empty(), "and is in it")
	await wait(2.0)
	await picture("nest")
	var item := thing("clay_nest")
	check(sim.move_thing(item, Vector2i(1, 4), 0), "there is room to move it")
	main.home.refresh()
	await wait(1.0)
	check(one().spot != "nest" or one().node.position.distance_to(main.home.things[int(item.uid)].position) < 0.6, "it goes where the nest goes")
	await touch_it()
	await until(func() -> bool: return main.arrange.tokens.size() == 2 and main.arrange._out >= 1.0 and main.arrange.tokens[0].at != Vector2.INF, "a touch lets it sleep, and lays out what can be done", 6.0)
	await tap_at(main.arrange.tokens[0].at)
	await until(func() -> bool: return one().spot == "ground", "a stroke and it gets up")


func put_nest() -> void:
	sim.place_stored("clay_nest", Vector2i(1, 2), 0, main.clock.now())
	main.home.refresh()


func kindness() -> void:
	dot().favourite = "taro"
	var had: int = sim.state.bag.gifts.taro
	await wait(4.0)
	check(main.kin.fed("taro", on_screen(one().middle()), on_screen(one().middle())), "what is let go over it is for it")
	check(sim.state.bag.gifts.taro == had - 1 and dot().knows, "it was the favourite")
	await wait(1.5)
	await picture("eats")
	dot().done = false
	await wait(3.0)
	await touch_it()
	await until(func() -> bool: return dot().done, "a touch is a stroke")
	await wait(0.6)
	await picture("stroke")
	var item := thing("clay_bowl")
	item.look.full = false
	main.home.refresh()
	await wait(3.0)
	await tap_thing("clay_bowl", Vector3(0, 0.1, 0))
	await until(func() -> bool: return item.look.full, "a touch fills the bowl")
	await until(func() -> bool: return one().act == "drink", "and it comes to drink")
	await until(func() -> bool: return one().act != "drink", "until it has had enough")


func comes_running() -> void:
	dot().shared = 5
	dot().age = "young"
	main.kin.begin()
	await until(func() -> bool: return one() != null and main.kin._errand.get(int(dot().uid), {}).get("what", "") == "welcome", "it runs up on coming back")
	await until(func() -> bool: return Kin.has_been(dot(), "near"), "all the way")
	check(one().node.position.distance_to(main.person.position) < 2.7, "to the player")
	await wait(1.0)
	await picture("welcome")


func its_page() -> void:
	main.kin.open_page()
	await wait(1.5)
	check(main.crabs.book is KinBook, "the book opens")
	await picture("home_tab")
	main.crabs.book.show_one(int(dot().uid))
	await wait(1.5)
	await picture("page")
	main.crabs.close_book()
	await wait(0.5)


func frog() -> void:
	put("water_bowl", Vector2i(4, 1))
	sim.state.creatures["tree_frog"] = {"step": "settled", "since_utc": main.clock.now() - 90000.0}
	sim.tick(main.clock.now())
	main.home.refresh()
	main.home.show_animals()
	await wait(2.0)
	check(not Kin.settled(sim, "tree_frog").is_empty(), "whoever settled here is known")
	await tap_thing("water_bowl", Vector3(0, 0.1, 0))
	await until(func() -> bool: return main.person.action == "splash", "a touch on the bowl is still for the bowl")
	main.kin.open_page(int(Kin.settled(sim, "tree_frog").uid))
	var had: String = Kin.settled(sim, "tree_frog").name
	await press(Kin.data.page.change_name)
	await until(func() -> bool: return main.hud.is_open(), "a frog that lives here can have another name, on its page")
	var field: LineEdit = main.hud._sheet.find_children("*", "LineEdit", true, false)[0]
	field.text = "Zed"
	field.text_changed.emit(field.text)
	await press("Use this name")
	await until(func() -> bool: return Kin.settled(sim, "tree_frog").name == "Zed", "instead of " + had)
	await wait(1.0)
	await picture("frog")


## A garden with something on every tile. Whoever is boxed in there looks for a way out now and then, not at every moment.
func packed() -> void:
	if main.crabs.book:
		main.crabs.close_book()
		await wait(0.5)
	await until(func() -> bool: return one().spot == "ground" and one().path.is_empty() and one().flight.is_empty(), "it stands still")
	check(main.kin._roomy(one().tile) != one().tile, "nobody is put down on top of somebody")
	var out: Critters = main.kin.out
	var had: Callable = out._open
	var asked := [0]
	out._open = func(_tile: Vector2i) -> bool:
		asked[0] += 1
		return false
	main.kin._look_in = 99.0
	for each in out.ones:
		each.range_ = {each.tile: true}
	for x in range(-20, 20):
		for y in range(-20, 20):
			out.shut[Vector2i(x, y)] = true
	await wait(5.0)
	check(asked[0] > 0 and asked[0] < 2000, "it looked round a few times, asking %d times" % asked[0])
	out._open = had
	out._opens.clear()
	main.kin._look_in = 0.0
	await until(func() -> bool: return not out.shut.has(one().tile), "and it gets out when there is room")
