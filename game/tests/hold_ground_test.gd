extends "res://tests/undo_play_test.gd"
## Holding bare ground brings up Plant, Place, Make and Ground, and what is chosen goes there. Feed and Dress lie beside an
## animal that was touched. By touch in the real game. See play/hold_ground.gd and play/arrange.gd, `lay_beside`.


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["the_four_buttons", "plant_on_the_spot", "place_on_the_spot", "make_on_the_spot", "ground_on_the_spot", "sliding_onto_a_button",
				"a_tap_and_a_drag_are_as_before", "not_on_things", "on_laid_grass", "every_ground_is_walked", "feed_and_dress_a_crab", "seeds_in_a_garden_bed", "plant_the_row", "feed_an_animal", "the_nearer_one_gets_it", "fade_into_each_other", "undo_only_while_it_can"]))


func kinds() -> Array:
	return main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind)


func full(items := [], plants := []) -> void:
	var s := garden(items, plants)
	s.steps_seen.append_array(["made", "ground_drawn"].filter(func(k: String) -> bool: return k not in s.steps_seen))
	await open_home(s)
	main.ideas_on = false
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	sim.state.bag.seeds = {"taro": 3, "ginger": 2}
	sim.state.bag.stored_items = [{"id": "log_stool", "from_place": "long_sand", "skin": null}, {"id": "bench", "from_place": "long_sand", "skin": null}]
	main.home.refresh()
	await wait(0.4)


## Holds a finger there for so long and lets go.
func hold(at: Vector2, secs := 0.7) -> void:
	touch(at, true)
	await wait(secs)
	touch(at, false)
	await wait(0.1)


func on_tray(id: String) -> Vector2:
	var cloth: Cloth = main.hud.cloth
	await until(func() -> bool: return cloth.out > 0.97, "the tray is out", 5.0)
	var i := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == id)
	check(i >= 0, "%s lies on it: %s" % [id, cloth.things.map(func(t: Dictionary) -> String: return t.id)])
	if i < 0:
		return Vector2.ZERO
	cloth.slide = clampf((i - 1) * Cloth.each(), 0.0, cloth.widest())
	await wait(0.3)
	return cloth.middle_of(i)


func case_the_four_buttons() -> void:
	await full([], [["taro", 1, 1, 1]])
	var was: Vector2i = main.walker.tile
	var turned: float = main.view.turn
	touch(ground(Vector2i(3, 3)), true)
	await wait(0.32)
	check(main.arrange._out == 0.0, "nothing yet after a third of a second")
	await picture("hold_fills")
	await wait(0.5)
	check(kinds() == ["plant", "put", "craft", "ground"], "four of them: %s" % [kinds()])
	await wait(0.5)
	await picture("hold_buttons")
	touch(ground(Vector2i(3, 3)), false)
	await wait(1.0)
	check(main.arrange._out > 0.9 and main.walker.tile == was and not main.walker.is_walking(), "they stay after the finger has gone, and nobody walks off")
	check(main.arrange.tokens[0].picture != null or DisplayServer.get_name() == "headless", "Plant shows what it would plant")
	check(is_equal_approx(main.view.turn, turned), "the view has not turned")
	check(sim.state.home.plants.size() == 1 and sim.state.home.items.is_empty(), "nothing has happened by itself")
	await tap_at(ground(Vector2i(5, 5)))
	await wait(0.8)
	check(main.arrange._out == 0.0, "a touch elsewhere sends them away")


func case_plant_on_the_spot() -> void:
	await full([], [["taro", 1, 1, 1], ["ginger", 5, 1, 1]])
	await hold(ground(Vector2i(3, 3)))
	await tap_at(await wait_for_token("plant"))
	await wait(1.0)
	check(sim.plant_at(Vector2i(3, 3)).get("id", "") == "ginger", "what was planted last is planted there with two touches: %s" % [sim.plant_at(Vector2i(3, 3))])
	check(main.hud.cloth.open and main.satchel.mode == "" and main.satchel._chosen == "seed:ginger", "the seeds stay out for the next")
	check(main.arrange._out == 0.0, "nothing lies beside what was only just planted")
	await wait(1.0)
	await picture("hold_planted")
	await hold(ground(Vector2i(4, 2)))
	await wait(1.0)
	check(sim.plant_at(Vector2i(4, 2)).get("id", "") == "ginger" and main.hud.cloth.open, "while they are out, holding another square plants the next one there")
	sim.state.bag.seeds = {"kelp_not": 0, "beach_glory": 1}
	main.hud.cloth.open = false
	await wait(1.0)
	await hold(ground(Vector2i(2, 4)))
	await tap_at(await wait_for_token("plant"))
	await until(func() -> bool: return main.hud.cloth.open, "with nothing to go by the seeds come out", 3.0)
	await tap_at(await on_tray("beach_glory"))
	await wait(0.5)
	await tap_at(await on_tray("beach_glory"))
	await wait(1.0)
	check(sim.plant_at(Vector2i(2, 4)).get("id", "") == "beach_glory", "and the one chosen goes there")


## A plant that is held has the rest of its row, while there are seeds and room.
func case_plant_the_row() -> void:
	await full([["bench", 5, 2]], [["taro", 1, 3, 1]])
	sim.state.bag.seeds = {"taro": 3}
	var first: Dictionary = sim.state.home.plants[0]
	check(kinds().is_empty(), "nothing lies beside it by itself")
	var row: Array = main.arrange.row_from(first)
	check(row.size() == 3 and row.all(func(t: Vector2i) -> bool: return t.x == 1 or t.y == 3), "as many as there are seeds, all in line: %s" % [row])
	await hold(await spot(int(first.uid)))
	await wait(0.6)
	check("sow_row" in kinds(), "held, it says Plant the row: %s" % [kinds()])
	await picture("hold_plant")
	await tap_at(await wait_for_token("sow_row"))
	await wait(0.6)
	check(sim.state.home.plants.size() == 4 and int(sim.state.bag.seeds.get("taro", 0)) == 0, "one touch plants it")
	await picture("row_planted")
	await tap_at(await wait_for_token("back"))
	await wait(0.6)
	check(sim.state.home.plants.size() == 1 and int(sim.state.bag.seeds.get("taro", 0)) == 3, "and Undo has the seeds back")
	check("sow_row" not in kinds(), "then it is done: %s" % [kinds()])


func case_seeds_in_a_garden_bed() -> void:
	await full([["garden_bed", 3, 2]], [["ginger", 1, 1, 1]])
	await hold(ground(Vector2i(1, 4)))
	await tap_at(await wait_for_token("plant"))
	await wait(1.0)
	var bed := thing("garden_bed")
	var tile: Vector2i = UnderGlass.beds(sim, bed)[0]
	sim.state.bag.seeds = {"ginger": 3}
	for n in 2:
		await hold(on_screen(main.home.to_global(main.home.thing_middle("ginger", tile, 0, true))), 0.8)
		if n == 0:
			await picture("hold_bed")
		await wait(1.0)
	check(sim.plants_at(tile).size() == 2, "both places of one square are filled: %s" % [sim.plants_at(tile)])


func case_place_on_the_spot() -> void:
	await full([["table", 0, 0]])
	await hold(ground(Vector2i(3, 2)))
	await tap_at(await wait_for_token("put"))
	var at := await on_tray("bench")
	await picture("hold_place")
	check(main.hud.cloth.things.size() == 2, "both lie there")
	await tap_at(at)
	await wait(1.0)
	var bench := thing("bench")
	check(Vector2i(3, 2) in sim.cells("bench", Sim.tile_of(bench), int(bench.turn)), "it stands there")
	check(not main.hud.cloth.open, "and the tray is gone")
	await tap_at(await wait_for_token("back"))
	await wait(1.0)
	check(sim.stored_count("bench") == 1, "Undo has it in the satchel again")


func case_make_on_the_spot() -> void:
	await full()
	await hold(ground(Vector2i(2, 3)))
	await tap_at(await wait_for_token("craft"))
	await until(func() -> bool: return main.hud.cloth.open and main.satchel.mode == "making", "things to make come out", 3.0)
	var id: String = main.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "made" and t.get("short", "") == "" and main.content.layer_of(t.id) not in [Content.LAND, Content.RIM, Content.WALL])[0].id
	await tap_at(await on_tray(id))
	await wait(0.5)
	await picture("hold_make")
	await tap_at(main.hud.cloth.position + main.hud.cloth.act_box().get_center())
	await wait(1.5)
	var made := thing(id)
	check(Vector2i(2, 3) in sim.cells(id, Sim.tile_of(made), int(made.turn)), "%s is made where the finger was: %s" % [id, made.get("tile")])


func case_ground_on_the_spot() -> void:
	await full()
	var had := int(sim.state.bag.materials.stone)
	await hold(ground(Vector2i(4, 3)))
	await tap_at(await wait_for_token("ground"))
	var at := await on_tray("stone")
	await picture("hold_ground")
	check(not main.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.id == "grass"), "what is there already isn't offered")
	await tap_at(at)
	await wait(0.8)
	check(Groundwork.what_is(sim, Vector2i(4, 3)) == "stone" and int(sim.state.bag.materials.stone) == had - 1, "one square is stone, for one stone")
	await picture("hold_ground_done")
	await tap_at(await wait_for_token("back"))
	await wait(0.8)
	check(Groundwork.what_is(sim, Vector2i(4, 3)) == "grass" and int(sim.state.bag.materials.stone) == had, "Undo has grass and the stone back")
	check(not main.build.on, "without Build")


func case_sliding_onto_a_button() -> void:
	await full([], [["taro", 1, 1, 1]])
	var from := ground(Vector2i(3, 3))
	var turned: float = main.view.turn
	touch(from, true)
	await wait(1.4)
	var to: Vector2 = token("plant").at
	for i in 6:
		slide_to(from.lerp(to, (i + 1) / 6.0), from.lerp(to, i / 6.0))
		await process_frame
	await wait(0.2)
	check(is_equal_approx(main.view.turn, turned), "the view stays")
	touch(to, false)
	await wait(1.0)
	check(sim.plant_at(Vector2i(3, 3)).get("id", "") == "taro", "one long touch plants")
	check(main.fingers_down() == 0, "no finger is left behind")


func case_a_tap_and_a_drag_are_as_before() -> void:
	await full()
	await tap_at(ground(Vector2i(2, 2)))
	await until(func() -> bool: return main.walker.tile == Vector2i(2, 2), "a tap walks", 8.0)
	var turned: float = main.view.turn
	var from := ground(Vector2i(4, 4))
	touch(from, true)
	for i in 8:
		slide_to(from + Vector2(12 * (i + 1), 0), from + Vector2(12 * i, 0))
		await process_frame
	await wait(0.8)
	touch(from + Vector2(96, 0), false)
	check(absf(main.view.turn - turned) > 0.2 and main.arrange._out == 0.0, "a drag turns the view and brings nothing up")


func case_not_on_things() -> void:
	await full([["table", 3, 3]], [["taro", 1, 1, 1]])
	touch(on_screen(main.home.things[int(thing("table").uid)].global_position + Vector3(0, 0.3, 0)), true)
	await wait(0.7)
	check(main.hands.busy() and main.arrange._beside.is_empty(), "a thing that is held is lifted, as before")
	main.hands.cancel()
	touch(Vector2(195, 500), false)
	await wait(0.5)
	check(main.holding.bare_at(await spot(int(sim.state.home.plants[0].uid))) == null, "a plant is no bare ground")
	check(main.holding.bare_at(on_screen(main.person.global_position + Vector3(0, 0.6, 0))) == null, "nor is the player")


func case_on_laid_grass() -> void:
	await full([["lawn", 6, 2]])
	var tile := Vector2i(6, 2)
	check(Land.at(sim, tile).get("id") == Land.LAWN, "a square of grass was laid past the edge")
	await hold(ground(tile))
	await wait(0.6)
	check(kinds() == ["plant", "put", "craft", "ground", "stow"], "held, it has what all ground has, and can be put away: %s" % [kinds()])
	check(not main.hands.busy(), "and nothing was lifted")
	await picture("hold_laid_grass")
	await tap_at(await wait_for_token("stow"))
	await wait(1.0)
	check(Land.at(sim, tile).is_empty() and sim.stored_count("boards") == 1 and sim.stored_count(Land.SEED) == 1, "put away, it is boards and seed again: %s" % [sim.state.bag.stored_items])


## The same at a friend's: ground_taps_test.gd.
func case_every_ground_is_walked() -> void:
	await full()
	await wait(14.0)  # Nipper says what he has to say about a new home.
	var kinds_of := [[Land.BOARDS, true], [Land.LAWN, true], [Land.BOARDS, false], [Land.LAWN, false]]
	for surface: String in Groundwork.COST:
		if surface not in ["boards", "grass", "water"]:
			kinds_of.append([Groundwork.id_of(surface), false])
	for id: String in main.content.objects:
		if main.content.layer_of(id) == Content.GROUND and not ObjectModels.is_seat(id) and id != Friends.BLANKET or main.content.layer_of(id) == Content.RIM and not Rims.stands(id):
			kinds_of.append([id, true])
	for id: String in main.content.objects:
		sim.mark_seen("named:" + id)
	for each: Array in kinds_of:
		var tile := Vector2i(6, 2) if main.content.layer_of(each[0]) == Content.LAND else Vector2i(3, 2)
		var laid := {"id": each[0], "uid": int(sim.state.home.next_uid), "tile": [tile.x, tile.y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": main.clock.now() - 9000.0, "placed_at": "long_sand", "memory": null}
		if not each[1]:
			laid.back = {"fibre": 1}
		sim.state.home.next_uid = int(sim.state.home.next_uid) + 1
		sim.state.home.items = [laid]
		Land.forget()
		main.home.refresh()
		main.walker.go([tile - Vector2i(1, 2)] as Array[Vector2i], false)
		await until(func() -> bool: return not main.walker.is_walking(), "they stand still", 5.0)
		await wait(1.5)  # The view comes along.
		main.hud.say("", 0.0)
		main.hud.hush()
		main.nipper._queue.clear()
		var rim: bool = main.content.layer_of(each[0]) == Content.RIM
		await tap_at(on_screen(main.home.things[int(laid.uid)].global_transform * (ObjectModels.touch_points(each[0])[0] as Vector3)) if rim else ground(tile))
		var called := "%s (%s)" % [each[0], "by hand" if each[1] else "drawn"]
		var hopped := false
		for i in 20:
			await process_frame
			hopped = hopped or not (main.home.things[int(laid.uid)] as Node3D).scale.is_equal_approx(Vector3.ONE)
		check(not hopped, "nothing hops: " + called)
		check(main.hud.toast_text() == "" or each[0].begins_with("channel_"), "nothing is said: %s: %s" % [called, main.hud.toast_text()])  # A dry channel says where its water would come from.
		await wait(0.3)
		await until(func() -> bool: return not main.walker.is_walking(), "the walk ends", 5.0)
		check((main.walker.tile - tile).length_squared() <= (1 if rim else 0) and main.walker.tile != tile - Vector2i(1, 2), "they walk there: %s, %s for %s" % [called, main.walker.tile, tile])


## A small quokka, a dragon that has settled and one small crab.
func company() -> void:
	sim.state.kin = {"mine": [], "next_uid": 1, "news": [], "came": true}
	var c := Kin.arrive(sim, main.clock.now())
	c.merge({"met": true, "name": "Pocket", "age": "young", "cared": 8, "shared": 8, "made": {"bowl": {}, "nest": {}}, "want": "", "favourite": "banana"}, true)
	sim.crabs.data.mine = Homes.full(main.content).crabs.mine.filter(func(k: Dictionary) -> bool: return k.out).slice(0, 1)
	main.home.refresh()
	main.home.show_animals()
	main.kin.begin()
	main.crabs._show_home()
	main.light_override = "day"
	await wait(2.0)


func case_feed_an_animal() -> void:
	await full()
	await company()
	sim.state.bag.gifts = {}
	var one: Critters.One = main.kin.out.ones[0]
	main.kin._stroked(one)
	await wait(0.8)
	check(kinds()[0] == "food" and main.arrange.tokens[0].faint, "with nothing it eats Feed is pale: %s" % [kinds()])
	await picture("animal_none")
	await tap_at(token("food").at)
	await wait(0.4)
	check(not main.hud.cloth.open and "Pocket" in main.hud.toast_text(), "and says so: %s" % main.hud.toast_text())
	var eats: String = Kin.likes(one.own)[0]
	sim.state.bag.gifts = {eats: 1, "nothing_it_eats": 0}
	await wait(4.0)
	main.kin._stroked(one)
	await wait(0.8)
	await tap_at(token("food").at)
	await tap_at(await on_tray(eats))
	await until(func() -> bool: return int(sim.state.bag.gifts.get(eats, 0)) == 0, "it is given what was chosen", 14.0)


## Food let go over Pocket, with a small crab right beside him.
func case_the_nearer_one_gets_it() -> void:
	await full()
	await company()
	var one: Critters.One = main.kin.out.ones[0]
	var p: SmallCrabs.Pal = main.crabs.at_home.pals.filter(func(q: SmallCrabs.Pal) -> bool: return not q.c.has("by") and int(q.c.uid) >= 0)[0]
	var eats: String = Kin.likes(one.own)[0]
	var there := on_screen(one.middle())
	p.node.global_position += main.view.global_basis.x * main.view.global_basis.x.dot(one.middle() - p.middle()) + (one.middle() - p.middle()) * 0.7
	var gap := on_screen(p.middle()).distance_to(there)
	check(main.crabs.gap_to(there, there) < INF or gap >= 46.0, "the crab is near enough to be asked: %s" % gap)
	check(main.kin.gap_to(there, there) < main.crabs.gap_to(there, there), "Pocket is nearer")
	sim.state.bag.gifts = {eats: 1}
	var fed := one.own.duplicate(true)
	main.hands._use_small({"how": "gift", "id": eats}, there)
	check(one.own != fed, "and it is Pocket's")


func case_feed_and_dress_a_crab() -> void:
	await full()
	await company()
	sim.mark_seen("sewed")
	sim.state.bag.gifts = {"taro": 2, "pigface": 1}
	var group: SmallCrabs = main.crabs.at_home
	var own := group.pals.filter(func(p: SmallCrabs.Pal) -> bool: return not p.c.has("by") and int(p.c.uid) >= 0)
	check(not own.is_empty(), "a small crab lives here")
	if own.is_empty():
		return
	var p: SmallCrabs.Pal = own[0]
	main.crabs.pet(p)
	await wait(0.8)
	check(main.hud.has_bubble() and kinds() == ["food", "dress"], "it talks, and Feed and Dress lie beside it: %s" % [kinds()])
	await picture("crab_buttons")
	var box: Rect2 = main.hud.bubble_rect()
	for t: Dictionary in main.arrange.tokens:
		check(not box.has_point(t.at), "%s is clear of the bubble" % t.kind)
	await wait(3.0)
	check(main.arrange._out > 0.9, "they stay while it talks")
	await tap_at(token("food").at)
	await wait(0.6)
	check(not main.hud.has_bubble() and main.hud.cloth.open and main.satchel.mode == "food", "Feed lays out what there is")
	var at := await on_tray("taro")
	await picture("crab_food")
	await tap_at(at)
	await until(func() -> bool: return int(sim.state.bag.gifts.get("taro", 0)) == 1, "one touch gives it", 12.0)
	await wait(4.0)
	main.hud.close()
	await wait(3.0)
	main.crabs.pet(p)
	await wait(0.8)
	await tap_at(token("dress").at)
	await wait(0.6)
	check(main.satchel.mode == "dress" and main.dressing.whose.who == CrabPlay.key(p.c), "and Dress its clothes")
	await picture("crab_clothes")
	main.hud.cloth.open = false


func case_fade_into_each_other() -> void:
	await full([["table", 1, 1], ["log_stool", 5, 4]])
	await hold(ground(Vector2i(3, 3)))
	await wait_for_token("ground")
	await wait(0.4)
	main.hands.keep_warm(int(thing("table").uid))
	main.arrange._beside = {}
	await process_frame
	await process_frame
	await process_frame
	check(not main.arrange._leaving.is_empty() and main.arrange._uid == int(thing("table").uid), "the old ones fade while the new ones come")
	await wait(0.5)
	check(main.arrange._leaving.is_empty() and main.arrange._out > 0.9, "and then only those are there")


func case_undo_only_while_it_can() -> void:
	await full([], [["taro", 2, 2, 1]])
	main.hands.dig_up(sim.state.home.plants[0])
	await wait_for_token("back")
	check(main.arrange._says({"kind": "back"}) == "Undo", "there is one word for it")
	var node := sim.place_stored("log_stool", Vector2i(2, 2), 0, main.clock.now())
	check(not node.is_empty(), "something else stands there now")
	main.home.refresh()
	await wait(0.8)
	check(token("back").is_empty(), "so there is no Undo that would only say no")
