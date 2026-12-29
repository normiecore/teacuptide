extends "res://tests/build_play_test.gd"
## Anything at home can be put away: by the button beside it, by hand, and houses with Build. Nothing in or on it is lost,
## and Undo puts it back as it was, contents and all. Pictures with a folder after --.

const Goes := preload("res://tests/faults_rooms_test.gd")


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["a_button_puts_it_away_and_undo_brings_it_back", "a_cottage_goes_with_all_that_is_in_it", "a_house_in_the_satchel_can_be_emptied", "a_plant_and_a_full_shelf_come_back_as_they_were",
			"coming_out_the_house_can_be_put_away", "build_puts_a_cottage_away", "a_whole_drawn_house_comes_down_at_once", "a_layout_kept_with_a_house_in_it", "a_layout_kept_with_an_upper_floor", "a_cottage_with_edging_in_it", "a_drawn_house_with_everything_new", "undo_after_the_satchel_was_used", "every_thing_there_is_can_go", "full_homes_lose_nothing", "every_size_of_words_leaves_room"]))


func picture(called: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], called])


func same(a: Variant, b: Variant) -> bool:
	return JSON.stringify(whole(a), "", true) == JSON.stringify(whole(b), "", true)


## Times are saved in whole seconds.
func whole(what: Variant) -> Variant:
	if what is Dictionary:
		var out := {}
		for key: Variant in what:
			out[key] = floorf(what[key]) if str(key).ends_with("_utc") and what[key] is float else whole(what[key])
		return out
	return what.map(whole) if what is Array else what


func by_uid_order(list: Array) -> Array:
	var out := list.duplicate(true)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.uid) < int(b.uid))
	return out


func put(id: String, tile: Vector2i) -> void:
	sim.state.home.items.append({"uid": sim._uid(), "id": id, "tile": [tile.x, tile.y], "turn": 0, "placed_utc": main.clock.now(), "from_place": "long_sand", "placed_at": "long_sand", "memory": null, "skin": null})


func find(id: String) -> Dictionary:
	for t: Dictionary in sim.state.home.items:
		if t.id == id:
			return t
	return {}


## Lifted and let go just where it is, so that what can be done with it lies beside it.
func ask(item: Dictionary) -> void:
	main.hands.keep_warm(int(item.uid))
	await until(func() -> bool: return main.arrange._uid == int(item.uid), "it is the %s that they lie beside" % item.id, 6.0)
	await wait_for_token("stow")


## A cottage with a furnished room.
func with_cottage(extra := [], plants := [], turn := 0) -> Dictionary:
	var s := begun([["cottage", 0, 2, turn]] + extra, plants)
	s.home.items = s.home.items.filter(func(t: Dictionary) -> bool: return t.id != "lantern")
	var at: Vector2i = Content.rect_of("room_cottage").position
	var room := {"items": [], "plants": [], "terraces": ["room_cottage"], "next_uid": 1, "style": 2}
	for i: Array in [["table", at.x + 1, at.y + 1], ["pot", at.x + 3, at.y + 1], ["bed_roll", at.x, at.y + 4]]:
		room.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": GameClock.time(), "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	room.items[0].holds = {"kind": "keepsake", "id": "k_key"}
	room.plants.append({"uid": int(s.home.next_uid), "id": "taro", "tile": [at.x + 3, at.y + 1], "planted_utc": GameClock.time(), "from_place": "long_sand", "stage": 2, "stage_ready_utc": null, "cared_this_stage": true, "gift_ready_utc": null})
	s.home.next_uid = int(s.home.next_uid) + 1
	s.rooms = {"1": room}
	for t: Dictionary in s.home.items:
		if t.id == "cottage":
			t.room = 1
	return s


func case_a_button_puts_it_away_and_undo_brings_it_back() -> void:
	await open_home(garden([["bench", 2, 2, 1], ["table", 4, 4]]))
	var bench := find("bench").duplicate(true)
	await ask(find("bench"))
	await picture("button")
	await tap_at(token("stow").at)
	await wait(0.4)
	check(find("bench").is_empty() and sim.stored_count("bench") == 1, "the bench is in the satchel")
	check(main.hud.toast_text().contains("bench"), "and it says so: %s" % main.hud.toast_text())
	var undo := await wait_for_token("back")
	check(main.arrange._says(token("back")) == "Undo", "with Undo where it stood")
	await picture("undo")
	await tap_at(undo)
	await wait(0.6)
	check(same(find("bench"), bench) and sim.stored_count("bench") == 0, "which brings back the very same: %s, %s" % [find("bench"), bench])
	await ask(find("bench"))
	await tap_at(token("stow").at)
	await wait(12.0)
	check(token("back").is_empty(), "Undo goes by itself")
	check(not main.arrange._layer.visible, "and leaves nothing")


func case_a_cottage_goes_with_all_that_is_in_it() -> void:
	await open_home(with_cottage())
	var room: Dictionary = sim.state.rooms["1"].duplicate(true)
	var all := Goes.owned(sim.state)
	var cottage := find("cottage").duplicate(true)
	await ask(find("cottage"))
	await picture("cottage")
	await tap_at(token("stow").at)
	await wait(0.4)
	check(find("cottage").is_empty() and sim.stored_count("cottage") == 1, "the cottage is in the satchel")
	check(same(sim.state.rooms["1"], room), "and all in it is as it was")
	check(Goes.gone(all, Goes.owned(sim.state)).is_empty(), "nothing is lost")
	await tap_at(await wait_for_token("back"))
	await wait(0.6)
	check(same(find("cottage"), cottage) and same(sim.state.rooms["1"], room), "Undo puts it back with its room")
	await ask(find("cottage"))
	await tap_at(token("stow").at)
	await wait(0.4)
	await close_and_open(30.0)
	check(sim.stored_count("cottage") == 1 and Rooms.holds_any(sim, sim.next_stored("cottage")), "it keeps its things when the game is opened again")


func case_a_house_in_the_satchel_can_be_emptied() -> void:
	await open_home(with_cottage())
	var all := Goes.owned(sim.state)
	sim.put_away(find("cottage"))
	main.home.refresh()
	main.satchel.open("", "cottage")
	await wait(1.0)
	var cloth: Cloth = main.hud.cloth
	var i := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "cottage" and t.kind == "stored")
	if i < 0:
		main.satchel.only = "stored"
		main.satchel.fill()
		i = cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "cottage" and t.kind == "stored")
	check(i >= 0, "the cottage lies in the satchel")
	main.satchel._choose(cloth.things[i], i)
	await wait(0.4)
	check(cloth.more.get("see") == "Empty it", "it can be emptied: %s" % cloth.more)
	await picture("empty_it")
	await tap_at(cloth.position + cloth.more_box("see").get_center())
	await wait(0.5)
	check(sim.stored_count("table") == 1 and sim.stored_count("pot") == 1 and sim.stored_count("bed_roll") == 1 and sim.state.bag.potted.size() == 1, "all of it is in the satchel")
	check("k_key" in sim.state.bag.keepsakes, "and what lay on the table")
	check(Goes.gone(all, Goes.owned(sim.state)).filter(func(l: String) -> bool: return not l.begins_with("keepsake")).is_empty(), "nothing is lost: %s" % [Goes.gone(all, Goes.owned(sim.state))])
	check(cloth.more.get("see") != "Empty it", "once")
	check(sim.stored_count("cottage") == 1 and not Rooms.is_inside(sim), "the cottage is still there")


func case_a_plant_and_a_full_shelf_come_back_as_they_were() -> void:
	var s := garden([["pot", 2, 2], ["keepsake_shelf", 4, 2]], [["taro", 2, 2, 2]])
	s.bag.keepsakes = ["k_key", "k_button"]
	await open_home(s)
	Shelf.put(sim, find("keepsake_shelf"), "k_key")
	Shelf.put(sim, find("keepsake_shelf"), "k_button")
	main.home.refresh()
	for id: String in ["pot", "keepsake_shelf"]:
		var was := by_uid_order(sim.state.home.items + sim.state.home.plants)
		var all := Goes.owned(sim.state)
		await ask(find(id))
		await tap_at(token("stow").at)
		await wait(0.4)
		check(find(id).is_empty() and Goes.gone(all, Goes.owned(sim.state)).is_empty(), "the %s goes and nothing is lost" % id)
		await tap_at(await wait_for_token("back"))
		await wait(0.6)
		check(find(id).get("shows", []) == was.filter(func(t: Dictionary) -> bool: return t.id == id)[0].get("shows", []), "what the %s showed is back" % id)
		check(sim.state.home.items.size() == 2 and sim.state.home.plants.size() == 1 and sim.state.bag.potted.is_empty(), "and all else")


func case_coming_out_the_house_can_be_put_away() -> void:
	await open_home(with_cottage())
	main.stories.go_in(find("cottage"))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "through the door", 15.0)
	var table: Dictionary = sim.state.home.items.filter(func(t: Dictionary) -> bool: return t.id == "table")[0]
	await ask(table)  # And in a room.
	await tap_at(token("stow").at)
	await wait(0.4)
	check(find("table").is_empty(), "things in a room go too")
	await tap_at(await wait_for_token("back"))
	await wait(0.5)
	check(find("table").get("holds", {}).get("id") == "k_key", "and come back with what lay on them")
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "out again")
	await wait(0.6)
	await ask(find("cottage"))
	await tap_at(token("stow").at)
	await wait(0.4)
	check(find("cottage").is_empty(), "and then the house")


func case_build_puts_a_cottage_away() -> void:
	await open_home(with_cottage())
	var room: Dictionary = sim.state.rooms["1"].duplicate(true)
	await open_tray()
	await open_tab(1)
	await choose(House.REMOVE)
	check(not House.WHOLE in main.build.choices(), "with no drawn house there is no button for one")
	await tap_at(await spot(int(find("cottage").uid)))
	await wait(0.5)
	check(find("cottage").is_empty() and sim.stored_count("cottage") == 1, "Remove puts it away")
	await tap_at(main.build._undo_box().get_center())
	await wait(0.6)
	check(int(find("cottage").get("room", 0)) == 1 and same(sim.state.rooms["1"], room), "and Undo brings it back")


func case_a_whole_drawn_house_comes_down_at_once() -> void:
	await furnished([["table", 3, 3]])
	Kin.of(sim).came = true
	for tile: Vector2i in HALL.slice(0, 4):
		Groundwork.change(sim, "wall_lime+tile", House.up(tile), main.clock.now())
	House.settle(sim)
	var free: Array = HALL.slice(0, 4).filter(func(t: Vector2i) -> bool: return not House.is_stair(sim, House.up(t)))
	put("pot", House.up(free[0]))
	sim.state.home.plants.append({"uid": sim._uid(), "id": "taro", "tile": [House.up(free[0]).x, free[0].y], "planted_utc": main.clock.now(), "from_place": "long_sand", "stage": 1, "stage_ready_utc": null, "cared_this_stage": true, "gift_ready_utc": null})
	put("table", House.up(free[1]))
	main.home.refresh()
	main.walker.enter(House.up(free[2]), main.home.tile_middle, main.open_at_home)
	await wait(0.6)
	var things := by_uid_order(sim.state.home.items)
	var plants := by_uid_order(sim.state.home.plants)
	var stuff: Dictionary = sim.state.bag.materials.duplicate()
	var all := Goes.owned(sim.state)
	await open_tray()
	await open_tab(1)
	if main.build.high:
		main.build.set_high(false)
	await choose(House.REMOVE)
	await choose(House.WHOLE)
	await picture("whole_house")
	await tap_at(ground(HALL[4]))
	await wait(0.8)
	check(House.map(sim).is_empty(), "all of it is down")
	check(int(sim.state.bag.materials.driftwood) > int(stuff.driftwood), "and what it was made of is back")
	check(find("table").tile == [3, 3], "what stood below stays")
	check(sim.stored_count("table") == 1 and sim.stored_count("pot") == 1 and sim.state.bag.potted.size() == 1, "what stood upstairs is in the satchel")
	check(sim.terrace_of(main.walker.tile) != "" and not House.is_up(main.walker.tile), "nobody hangs in the air: %s" % main.walker.tile)
	await picture("house_down")
	await tap_at(main.build._undo_box().get_center())
	await wait(0.8)
	check(House.map(sim).size() == HALL.size() + 4, "one Undo brings all of it back: %d" % House.map(sim).size())
	check(by_uid_order(sim.state.home.items).map(func(t: Dictionary) -> Array: return [int(t.uid), t.id, Sim.tile_of(t)]) == things.map(func(t: Dictionary) -> Array: return [int(t.uid), t.id, Sim.tile_of(t)]), "every thing where it was")
	check(by_uid_order(sim.state.home.plants).map(func(t: Dictionary) -> Array: return [int(t.uid), Sim.tile_of(t)]) == plants.map(func(t: Dictionary) -> Array: return [int(t.uid), Sim.tile_of(t)]), "and every plant")
	check(sim.state.bag.materials == stuff and Goes.gone(all, Goes.owned(sim.state)).is_empty(), "and nothing is lost or doubled: %s" % [Goes.gone(all, Goes.owned(sim.state))])


## A layout is kept while a house stands, the house is put away, and then the layout is gone back to.
func case_a_layout_kept_with_a_house_in_it() -> void:
	await open_home(with_cottage([["bench", 5, 5]]))
	Rooms.enter(sim, 1)
	Layouts.keep(sim, 1.0)
	Rooms.leave(sim)
	Layouts.keep(sim, 1.0)
	var room: Dictionary = sim.state.rooms["1"].duplicate(true)
	var layouts: Dictionary = sim.state.layouts.duplicate(true)
	var tile: Array = find("cottage").tile.duplicate()
	var all := Goes.owned(sim.state)
	main.arrange.put_away([find("cottage")])
	await wait(0.4)
	Rooms.sweep(sim)
	check(find("cottage").is_empty() and sim.state.layouts == layouts, "the cottage goes, and what was kept of it and its room doesn't")
	var plan := Layouts.plan(sim, Layouts.all(sim)[0])
	check(not plan.is_empty() and plan.missing.is_empty(), "the garden's layout still works: %s" % plan)
	Layouts.carry_out(sim, plan, main.clock.now())
	main.home.refresh()
	check(find("cottage").get("tile") == tile and same(sim.state.rooms["1"], room), "and brings the cottage out with its room")
	check(Goes.gone(all, Goes.owned(sim.state)).is_empty(), "with nothing lost")
	main.arrange.put_away([find("cottage")])
	await wait(0.4)
	Rooms.empty(sim, sim.next_stored("cottage"), main.clock.now())
	plan = Layouts.plan(sim, Layouts.all(sim)[0])
	check(not plan.is_empty(), "nor does it mind a cottage that was emptied")
	Layouts.carry_out(sim, plan, main.clock.now())
	main.home.refresh()
	check(Goes.gone(all, Goes.owned(sim.state)).is_empty(), "with nothing lost then either")


## The same with a house of two floors: what stood upstairs in the layout has no floor to go back to.
func case_a_layout_kept_with_an_upper_floor() -> void:
	await furnished([["table", 3, 3]])
	Kin.of(sim).came = true
	for tile: Vector2i in HALL.slice(0, 4):
		Groundwork.change(sim, "wall_lime+tile", House.up(tile), main.clock.now())
	House.settle(sim)
	var free: Array = HALL.slice(0, 4).filter(func(t: Vector2i) -> bool: return not House.is_stair(sim, House.up(t)))
	put("pot", House.up(free[0]))
	Layouts.keep(sim, 1.0)
	main.build.take_down(HALL[4])
	await wait(0.6)
	check(House.map(sim).is_empty() and sim.stored_count("pot") == 1, "the house is down and the pot in the satchel")
	var stuff: Dictionary = sim.state.bag.materials.duplicate()
	var now_all := Goes.owned(sim.state)
	var plan := Layouts.plan(sim, Layouts.all(sim)[0])
	if not plan.is_empty():
		Layouts.carry_out(sim, plan, main.clock.now())
		main.home.refresh()
	main.home.refresh()
	check(sim.state.home.items.all(func(t: Dictionary) -> bool: return not House.is_up(Sim.tile_of(t))), "nothing is put where no floor is")
	check(Goes.gone(now_all, Goes.owned(sim.state)).is_empty() and sim.state.bag.materials == stuff, "and nothing is lost: %s" % plan)
	check(sim.stored_count("pot") == 1 and find("pot").is_empty(), "the pot waits in the satchel")


## Edging and tall things can stand in a cottage. It goes with them, waits with them, and comes back with them.
func case_a_cottage_with_edging_in_it() -> void:
	await open_home(with_cottage())
	var at: Vector2i = Content.rect_of("room_cottage").position
	Rooms.enter(sim, 1)
	for one: Array in [["log_edging", at + Vector2i(2, 2)], ["flag", at + Vector2i(3, 3)]]:
		sim.state.bag.stored_items.append({"id": one[0], "from_place": "long_sand", "skin": null})
		check(not sim.place_stored(one[0], one[1], 0, main.clock.now()).is_empty(), "%s stands inside" % one[0])
	Rooms.leave(sim)
	put("table", main.stories.doorstep(find("cottage")))
	main.home.refresh()
	var room: Dictionary = sim.state.rooms["1"].duplicate(true)
	var cottage := find("cottage").duplicate(true)
	var all := Goes.owned(sim.state)
	main.arrange.put_away([find("cottage")])
	await wait(0.4)
	check(find("cottage").is_empty() and not find("table").is_empty(), "it goes, and what stood at its door stays")
	main.save()
	check(int(main.save_file.read().save_version) == 3, "older builds leave the home alone while it lies in the satchel")
	await close_and_open(30.0)
	check(same(sim.state.rooms["1"], room), "nothing in it has changed when the game is opened again")
	var it := sim.place_stored("cottage", Sim.tile_of(cottage), int(cottage.turn), main.clock.now())
	main.home.refresh()
	check(int(it.get("room", 0)) == 1 and same(sim.state.rooms["1"], room), "it is put out with its own room")
	all.tea_dresser = 1  # The dresser for the cups comes by itself when a home is opened again.
	check(Goes.gone(all, Goes.owned(sim.state)).is_empty(), "and nothing is lost: %s" % [Goes.gone(all, Goes.owned(sim.state))])
	main.arrange.put_away([find("cottage")])
	await wait(0.4)
	Rooms.empty(sim, sim.next_stored("cottage"), main.clock.now())
	check(sim.stored_count("log_edging") == 1 and sim.stored_count("flag") == 1, "emptied, the edging and the flag are in the satchel")
	check(Goes.gone(all, Goes.owned(sim.state)).is_empty(), "and nothing is lost then: %s" % [Goes.gone(all, Goes.owned(sim.state))])
	main.save()
	check(int(main.save_file.read().save_version) == 1, "and any build can open the home")


## A drawn house with edging on both floors, something tall, and something large still being built.
func case_a_drawn_house_with_everything_new() -> void:
	await furnished()
	sim.state.home.items = sim.state.home.items.filter(func(t: Dictionary) -> bool: return Groundwork.is_drawn(t))
	Kin.of(sim).came = true
	for tile: Vector2i in HALL:
		Groundwork.change(sim, "wall_lime+tile", House.up(tile), main.clock.now())
	House.settle(sim)
	for id: String in ["lighthouse", "site_bread_oven"]:
		var spot := HALL.filter(func(t: Vector2i) -> bool: return sim.can_place(id, t, 0) and sim.cells(id, t, 0).all(func(c: Vector2i) -> bool: return not House.at(sim, c).is_empty()))
		if spot.is_empty():
			print("no room downstairs for ", id)
		else:
			put(id, spot[0])
	var edges := 0
	for high: bool in [false, true]:
		for t: Vector2i in HALL:
			var tile: Vector2i = House.up(t) if high else t
			for turn in 4:
				if edges < (4 if high else 2) and Rims.fits(sim, tile, turn):
					put("log_edging", tile)
					sim.state.home.items[-1].turn = turn
					edges += 1
	var site := {}
	for t: Vector2i in HALL:
		if site.is_empty() and sim.can_place("site_bread_oven", House.up(t), 0):
			put("site_bread_oven", House.up(t))
			site = sim.state.home.items[-1]
	main.home.refresh()
	check(edges == 4, "edging lies on both floors")
	await picture("everything_new")
	if not site.is_empty():
		var before := House.map(sim).size()
		main.build.take_down(HALL[0])
		check(House.map(sim).size() == before and main.hud.toast_text() == main.words.hints.house_site, "it says what to put away first: %s" % main.hud.toast_text())
		main.arrange.put_away([site])
		await wait(0.4)
	else:
		check(false, "a site finds room upstairs")
	var stood := Layouts.places(sim)
	var low: Array = sim.state.home.items.filter(func(t: Dictionary) -> bool: return not Groundwork.is_drawn(t) and not House.is_up(Sim.tile_of(t))).map(func(t: Dictionary) -> int: return int(t.uid))
	var squares := House.map(sim).size()
	var all := Goes.owned(sim.state)
	main.build.take_down(HALL[0])
	await wait(0.6)
	check(House.map(sim).is_empty(), "all of the house goes")
	check(low.all(func(uid: int) -> bool: return not sim.by_uid(uid).is_empty()) and sim.state.home.items.all(func(t: Dictionary) -> bool: return not House.is_up(Sim.tile_of(t))), "what was below stays, edging too, and nothing is left above")
	check(sim.stored_count("log_edging") == 2, "the edging from upstairs is in the satchel")
	main.build.go_back()
	await wait(0.6)
	check(House.map(sim).size() == squares and Layouts.places(sim) == stood, "one Undo brings all of it back")
	check(Goes.gone(all, Goes.owned(sim.state)).is_empty(), "and nothing is lost: %s" % [Goes.gone(all, Goes.owned(sim.state))])


## Undo is not offered once it could no longer be true to its word, or says that it can't.
func case_undo_after_the_satchel_was_used() -> void:
	await open_home(garden([["bench", 2, 2]]))
	await ask(find("bench"))
	await tap_at(token("stow").at)
	await wait(0.4)
	sim.place_stored("bench", Vector2i(4, 4), 0, main.clock.now())
	main.home.refresh()
	await tap_at(await wait_for_token("back"))
	await wait(0.4)
	check(sim.state.home.items.filter(func(t: Dictionary) -> bool: return t.id == "bench").size() == 1 and sim.stored_count("bench") == 0, "there is one bench and no more")
	check(main.hud.toast_text() == main.words.hints.undo_not, "and it says that it can't: %s" % main.hud.toast_text())


## Every object in the game, one after another: away and back, with nothing lost.
func case_every_thing_there_is_can_go() -> void:
	await open_home(garden())
	var kept_out := []
	for id: String in sim.content.objects:
		sim.state.home.items = []
		sim.state.bag.stored_items = [{"id": id, "from_place": "long_sand", "skin": null}]
		Land.forget()
		House.forget()
		var it := {}
		for tile in sim.tiles_of("terrace_1"):
			if sim.can_place(id, tile, 0):
				it = sim.place_stored(id, tile, 0, main.clock.now())
				break
		if it.is_empty():
			continue  # Ground, which Build takes up.
		if not main.arrange.can_stow(it):
			kept_out.append(id)
			continue
		main.home.refresh()
		main.arrange.put_away([it])
		if Sites.is_site(id):
			check(sim.state.home.items.is_empty(), "%s is taken down" % id)
			continue
		check(sim.state.home.items.is_empty() and sim.stored_count(id) == 1, "%s goes into the satchel" % id)
		main.arrange._bring_out()
		check(sim.state.home.items.size() == 1 and sim.stored_count(id) == 0, "%s comes back" % id)
	print("only opened, taken or lifted by hand: ", kept_out)
	check(kept_out.all(func(id: String) -> bool: return id in [Friends.PARCEL, Bond.SHELL] or sim.content.layer_of(id) == Content.LAND), "nothing else is kept out: %s" % [kept_out])
	sim.state.home.items = []
	main.home.refresh()


## Homes with everything in them, by the rules: each thing goes and comes back, and houses are emptied.
func case_full_homes_lose_nothing() -> void:
	for round in 4:
		var rules := Sim.new(sim.content, 5 + round)
		var now: float = GameClock.time()
		rules.resume(Homes.full(sim.content, 21 + round), now)
		for thing: Dictionary in rules.state.home.items.duplicate():
			if Groundwork.is_drawn(thing) or not main.arrange.can_stow(thing) or Sites.is_site(thing.id) or rules.by_uid(int(thing.uid)).is_empty():
				continue
			var all := Goes.owned(rules.state)
			var stood := Layouts.places(rules)
			var step := Layouts.carry_out(rules, {"stow": [thing]}, now)
			check(Goes.gone(all, Goes.owned(rules.state)).is_empty(), "%s: %s" % [thing.id, Goes.gone(all, Goes.owned(rules.state))])
			if Layouts.undo(rules, step, now):
				check(Goes.gone(all, Goes.owned(rules.state)).is_empty() and Layouts.places(rules) == stood, "%s comes back" % thing.id)
			else:
				check(false, "%s can't come back" % thing.id)
		for house: Dictionary in rules.state.home.items.filter(func(t: Dictionary) -> bool: return Rooms.LEVELS.has(t.id)):
			Layouts.carry_out(rules, {"stow": [house]}, now)
		for house: Dictionary in rules.state.bag.stored_items.filter(func(t: Dictionary) -> bool: return Rooms.LEVELS.has(t.id)):
			var all := Goes.owned(rules.state)
			Rooms.empty(rules, house, now)
			check(Goes.gone(all, Goes.owned(rules.state)).is_empty(), "emptying: %s" % [Goes.gone(all, Goes.owned(rules.state))])
			check(not Rooms.holds_any(rules, house) and not Rooms.is_inside(rules), "it is empty")
		for tile: Vector2i in House.map(rules).keys():
			if not House.map(rules).has(tile):
				continue
			var all := Goes.owned(rules.state)
			var tiles := House.whole(rules, tile)
			var above := House.upstairs(rules, tiles)
			Layouts.carry_out(rules, {"stow": above}, now)
			for t in tiles:
				House.take_down(rules, House.at(rules, t))
			check(tiles.all(func(t: Vector2i) -> bool: return House.at(rules, t).is_empty()), "a house comes down")
			check(Goes.gone(all, Goes.owned(rules.state)).all(func(l: String) -> bool: return l.begins_with("house") or l.get_slice(":", 0) in Materials.PLAIN or l.get_slice(":", 0) in Materials.FOUND), "only squares went and materials came: %s" % [Goes.gone(all, Goes.owned(rules.state))])
		var kept := SaveFile.decode(SaveFile.encode(Rooms.whole(rules)))
		var had := Goes.owned(rules.state)
		Mend.home(kept, rules.content, now)
		check(Goes.gone(had, Goes.owned(kept)).is_empty(), "nothing goes when it is opened again: %s" % [Goes.gone(had, Goes.owned(kept))])
	House.forget()
	Land.forget()


func case_every_size_of_words_leaves_room() -> void:
	var was := Paper.text
	for size: float in [Paper.SIZES[0], Paper.SIZES[-1]]:
		var called := "small" if size == Paper.SIZES[0] else "large"
		await furnished([["table", 0, 5]])
		Paper.text = size  # A home that opens goes by the settings.
		main.hud.resize_words()
		await ask(find("table"))
		var r: float = main.arrange.radius()
		for t: Dictionary in main.arrange.tokens:
			check(r >= 22.0 and Rect2(0, 0, 390, 844).encloses(Rect2(t.at - Vector2(r, r), Vector2(r, r) * 2.0)), "%s is on the screen, and large enough" % t.kind)
		await picture(called + "_words")
		await open_tray()
		await open_tab(1)
		await choose(House.REMOVE)
		await wait(0.4)
		await picture(called + "_remove")
		main.hud.say(main.words.hints.ground_most.room, 6.0)
		await wait(0.4)
		await picture(called + "_full")
		await choose(House.WHOLE)
		await wait(0.4)
		check(main.build.what == House.WHOLE, "All of it can be touched")
		await picture(called + "_whole")
		await open_home(with_cottage())
		main.arrange.put_away([find("cottage")])
		Paper.text = size
		main.satchel.only = "stored"
		main.satchel.open("", "cottage")
		await wait(1.0)
		var cloth: Cloth = main.hud.cloth
		var i := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "cottage" and t.kind == "stored")
		main.satchel._choose(cloth.things[i], i)
		await wait(0.4)
		check(cloth.more_box("see").size.y >= 34.0 or main.satchel.tucked.has("see"), "Empty it is large enough: %s" % cloth.more_box("see"))
		await picture(called + "_empty_it")
	Paper.text = was
	main.hud.resize_words()
