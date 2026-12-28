extends "res://tests/faults.gd"
## Faults once found at the wheel, the loom and the easel, in the kitchen, and among the things in the garden.


## A quiet home some weeks in, holding only these: things as [id, across, along], with a look of their own if they have one,
## and plants as [id, across, along, stage].
func calm(items := [], plants := [], at_once := false) -> void:
	var now: float = main.clock.now()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content)
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.materials = {"driftwood": 10, "stone": 10, "fibre": 10}
	s.bag.gifts = {"ginger": 2, "pigface": 2}
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		if i.size() > 3:
			s.home.items[-1].look = i[3]
		s.home.next_uid = int(s.home.next_uid) + 1
	for p: Array in plants:
		s.home.plants.append({"uid": int(s.home.next_uid), "id": p[0], "tile": [p[1], p[2]], "planted_utc": now, "from_place": "long_sand", "stage": p[3],
			"stage_ready_utc": now + 9000.0 if p[3] < 3 else null, "cared_this_stage": p.size() < 5, "gift_ready_utc": now + 9000.0 if p[3] >= 3 else null})
		s.home.next_uid = int(s.home.next_uid) + 1
	await open_home(s, at_once)
	main.ideas_on = false
	main.nipper.body.visible = false


## A point on the screen where a touch meets this very thing.
func spot(id: String) -> Vector2:
	var uid := int(thing(id).uid)
	var points: Array[Vector3] = ObjectModels.touch_points(id)
	var at := func() -> Vector2: return on_screen(main.home.things[uid].global_transform * points[0])
	await bring(at)
	for r in 10:
		for i in 12:
			var p: Vector2 = at.call() + Vector2.from_angle(i * TAU / 12.0) * r * 7.0
			if in_view(p) and int(main.hands.thing_at(p).get("uid", -1)) == uid:
				return p
	check(false, "the %s can be touched" % id)
	return at.call()


func craft() -> Node:
	return main.furniture.sets.craft


func page() -> Potting:
	return craft().potting


func sit_at_wheel() -> void:
	await tap_at(await spot("potters_wheel"))
	await until(func() -> bool: return page() != null and main.person.action == "sit", "they sit at the wheel")
	await wait(1.5)


# --- Cases ------------------------------------------------------------------------------------------------------------


## With birds in the bath and bees at the hive, "Start again" or opening another home was a script fault every frame from
## then on. The birds and bees had gone with the home they were in, and nothing in a garden moved any more.
func case_birds_and_bees_do_not_outlive_their_home() -> void:
	await calm([["bird_bath", 2, 2], ["beehive", 5, 2], ["scarecrow", 0, 4]], [["pigface", 4, 3, 3], ["pigface", 4, 1, 3]])
	main.light_override = "day"
	await tap_at(await spot("bird_bath"))
	var life: Node = main.furniture.sets.garden.life
	await until(func() -> bool: return life.are_at(thing("bird_bath")) == 3 and life.birds.all(func(b: Dictionary) -> bool: return b.uid < 0 or b.state == "there"), "birds bathe")
	await until(func() -> bool: return life.bees.size() == 1, "bees fly")
	await wait(4.0)
	await calm([["bird_bath", 2, 2]])
	main.light_override = "day"
	await tap_at(await spot("bird_bath"))
	await until(func() -> bool: return life.are_at(thing("bird_bath")) == 3 and life.birds.all(func(b: Dictionary) -> bool: return b.uid < 0 or b.state == "there"), "birds come to the next bath, too")
	await wait(3.0)


## Whoever left the loom and touched it again at once never got the whole garden back: the view on its way out was taken
## for the view to go back to, and it stayed close.
func case_the_view_goes_all_the_way_back_from_the_loom() -> void:
	await calm([["loom", 2, 2]])
	var cloth: Cloth = main.hud.cloth
	await tap_at(await spot("loom"))
	await until(func() -> bool: return cloth.open and cloth.out > 0.95, "the wool is laid out")
	await wait(1.0)
	await tap_at(Vector2(195, 250))
	await wait(0.2)
	check(not cloth.open and (main.view.is_leaving() or main.view.held > 0.0), "the view is still on its way")
	await tap_at(await spot("loom"))
	await until(func() -> bool: return cloth.open and cloth.out > 0.95, "the wool is laid out again")
	await wait(1.0)
	await tap_at(Vector2(195, 250))
	await wait(1.6)
	check(not cloth.open and absf(main.view.zoom - 1.0) < 0.02 and absf(main.view.tilt) < 0.02, "the whole garden is seen again (zoom %.2f)" % main.view.zoom)
	main.view.recentre()


## The clay was only saved when they got up, so a phone that closed the game while it was put away lost the whole pot.
func case_the_clay_is_kept_when_the_phone_is_put_away() -> void:
	await calm([["potters_wheel", 2, 2]])
	await sit_at_wheel()
	var top: Vector2 = page().place.call(0.9 * Pottery.height(page().rings))
	await drag(top + Vector2(30, 0), top + Vector2(30, -80))
	var clay := page().clay()
	check(str(clay) != str(Pottery.tidy({})), "it is not a lump any more")
	main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var kept: Dictionary = main.save_file.read()
	check(str(Pottery.tidy(kept.home.items[0].look.clay)) == str(clay), "the pot is saved as it was")
	main.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	await wait(1.5)
	check(page() != null and str(page().clay()) == str(clay), "and they go on with it")
	await main.get_tree().process_frame
	await tap_at(Vector2(60, 60))
	await wait(1.0)


## A call that came in with a finger on "Keep it" counted as letting go of it: the pot was fired and a stone was gone.
func case_a_finger_taken_away_does_not_keep_the_pot() -> void:
	await calm([["potters_wheel", 2, 2]])
	await sit_at_wheel()
	var at := page().keep_box().get_center()
	touch(at, true)
	await process_frame
	var e := InputEventScreenTouch.new()
	e.index = 5
	e.position = at
	e.canceled = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await wait(0.3)
	check(page() != null and sim.state.bag.stored_items.is_empty() and int(sim.state.bag.materials.stone) == 10, "the pot is still on the wheel")
	if page() != null:
		await tap_at(Vector2(60, 60))
	await wait(1.0)


## Settings opened on the way to the wheel lay over the wheel's page, both on the screen at once. The satchel's cloth did
## the same.
func case_the_wheel_waits_for_what_is_open() -> void:
	for what: String in ["settings", "satchel"]:
		await calm([["potters_wheel", 0, 0]])
		await tap_at(await spot("potters_wheel"))
		check(main.walker.is_walking(), "they are on their way")
		await tap_at((main.hud.cog if what == "settings" else main.hud.satchel).get_global_rect().get_center())
		check(main.hud.is_open() or main.hud.cloth.open, "the %s opens" % what)
		if what == "satchel":
			await until(func() -> bool: return not main.walker.is_walking(), "they get there")
			await wait(1.0)
		else:
			await wait(6.0)  # They stand and wait while Settings are out, and go on afterwards.
		check(page() == null, "nothing comes up over the %s" % what)
		main.hud.close()
		await until(func() -> bool: return not main.walker.is_walking(), "they get there afterwards")
		await wait(1.0)
		if page() == null:
			await sit_at_wheel()
		await tap_at(Vector2(60, 60))
		await wait(1.5)


## Two quick touches on the wheel: the second closed the page before they had sat down. They then sat down after all.
func case_two_quick_touches_on_the_wheel_leave_nobody_sitting() -> void:
	await calm([["potters_wheel", 2, 2]])
	await sit_at_wheel()
	await tap_at(Vector2(60, 60))
	await wait(1.5)
	var at: Vector2 = await spot("potters_wheel")
	await tap_at(at)
	await until(func() -> bool: return page() != null, "the page is there")
	await tap_at(Vector2(60, 60))
	await wait(1.5)
	check(page() == null and main.person.action == "" and main.view.zoom > 0.98, "they stand up again (\"%s\")" % main.person.action)


## A plant that grew while somebody was at the wheel came back into the picture, right in front of the clay.
func case_what_waits_out_of_the_picture_stays_out() -> void:
	await calm([["potters_wheel", 2, 2]], [["banksia", 0, 1, 1], ["banksia", 0, 2, 1], ["taro", 1, 2, 1], ["tree_fern", 0, 3, 1], ["taro", 1, 3, 1]])  # On the side they sit at.
	await sit_at_wheel()
	await wait(1.5)
	var hidden: Array = main.close._way._things.duplicate()
	check(not hidden.is_empty(), "something stands in the way")
	for uid: int in hidden:
		sim.by_uid(uid).stage_ready_utc = main.clock.now()
	await wait(2.5)
	for uid: int in hidden:
		check(int(sim.by_uid(uid).stage) == 2 and not main.home.things[uid].visible, "it has grown, out of sight")
	await tap_at(Vector2(60, 60))
	await wait(1.5)
	check(main.home.things.values().all(func(n: Node3D) -> bool: return n.visible), "and is back afterwards")


## Whoever sat down beside the rain barrel while the water was still landing was turned round on the bench.
func case_nobody_is_turned_round_on_a_bench_by_the_barrel() -> void:
	await calm([["rain_barrel", 2, 2], ["bench", 3, 0]], [["taro", 1, 3, 1, "dry"], ["taro", 0, 3, 1, "dry"], ["taro", 1, 4, 1, "dry"], ["taro", 0, 4, 1, "dry"], ["taro", 2, 4, 1, "dry"], ["taro", 0, 2, 1, "dry"]])
	await tap_at(await spot("bench"))
	await until(func() -> bool: return main.person.action == "sit", "they sit")
	await wait(0.6)
	var facing: float = main.person.rotation.y
	await tap_at(await spot("rain_barrel"))
	await until(func() -> bool: return main.person.action == "splash", "they dip")
	await tap_at(await spot("bench"))
	await until(func() -> bool: return main.person.action == "sit", "they sit down again", 3.0)
	await wait(1.5)
	check(sim.state.home.plants.all(func(p: Dictionary) -> bool: return p.cared_this_stage), "all is watered")
	check(absf(wrapf(main.person.rotation.y - facing, -PI, PI)) < 0.05, "they face the way the bench does (%.2f, not %.2f)" % [main.person.rotation.y, facing])


## A dish begun while the tea was being poured was taken out of their hands by the cup, and they ate on from nothing.
func case_tea_waits_for_whoever_is_eating() -> void:
	await calm([["tea_tray", 2, 2]])
	sim.state.kitchen.dishes = {"pot_luck": 1}
	await tap_at(await spot("tea_tray"))
	var cloth: Cloth = main.hud.cloth
	await until(func() -> bool: return cloth.open and cloth.out > 0.95, "the leaves are laid out")
	await tap_at(cloth.middle_of(0))
	await tap_act()
	var tea: Node = main.furniture.sets.kitchen
	check(not tea._tea.is_empty(), "it is poured")
	await until(func() -> bool: return main.hud.satchel_shown(), "the cloth is away")
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await until(func() -> bool: return cloth.out > 0.65, "the satchel opens")
	await tap_at(cloth.middle_of(cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == "dish")))
	await tap_act()
	check(main.cooking._bites > 0.0 and not tea._sipping, "they eat before the tea is poured")
	while main.cooking._bites > 0.1:
		check(not tea._sipping, "the bowl stays in their hands")
		if tea._sipping:
			break
		await process_frame
	await until(func() -> bool: return tea._sipping, "then comes the tea", 5.0)
	await until(func() -> bool: return tea._tea.is_empty(), "and it is drunk")
	check(main.person.eating == 0.0, "they have done eating")


## The tea went along into the next home: whoever woke there on the first morning had a cup in their hand.
func case_tea_stays_in_the_home_it_was_made_in() -> void:
	await calm([["tea_tray", 2, 2]])
	main.furniture.sets.kitchen.pour(thing("tea_tray"), "ginger")
	await until(func() -> bool: return main.furniture.sets.kitchen._sipping, "they drink")
	main.swap_home(0.0, true)
	sim = main.sim
	await until(func() -> bool: return main.mode == main.Mode.WAKING, "a new home opens")
	await wait(0.3)
	check(main.furniture.sets.kitchen._tea.is_empty() and not main.person.sipping, "nobody has tea there")
	await wait(3.0)
	check(sim.state.kitchen.hot_until_utc == null, "or is warm from it")


## Smoke from the player's own oven hung still in the air over a friend's garden.
func case_the_smoke_stays_at_home() -> void:
	await calm([["bread_oven", 2, 2]])
	sim.switch(thing("bread_oven"))
	main.home.refresh()
	var kitchen: Node = main.furniture.sets.kitchen
	await until(func() -> bool: return kitchen._smoke.any(func(p: Node3D) -> bool: return p.visible), "it smokes")
	main.set_mode(main.Mode.MOVING)
	main.together.away.open(sim.state.duplicate(true))
	main.set_mode(main.Mode.VISITING)
	await wait(1.5)
	check(not kitchen._smoke.any(func(p: Node3D) -> bool: return p.is_visible_in_tree()), "there is none at the friend's")
	main.together.away.close()
	main.set_mode(main.Mode.HOME)
	await wait(1.5)
	check(kitchen._smoke.any(func(p: Node3D) -> bool: return p.is_visible_in_tree()), "it smokes again at home")


## The flower a trellis already grows, let go over it, was gone from the finger without a word or a sign of where it went.
func case_the_same_flower_again_is_answered() -> void:
	await calm([["trellis", 2, 2, {"flower": "pigface"}]])
	main.hud.hush()
	check(await pick_from_cloth("gift", "pigface"), "the flower is in the hand")
	await wait(1.0)  # The view turns to the crab first.
	var trellis: Node3D = main.home.things[int(thing("trellis").uid)]
	var at: Vector2 = on_screen(trellis.global_transform * Vector3(0, 0.6, 0)) + Vector2(0, Hands.ABOVE * 0.6)
	check(main.hands.thing_at(at - Vector2(0, Hands.ABOVE * 0.6)).get("id") == "trellis", "the trellis is under it")
	await carry(main.hands.finger, at)
	touch(at, false)
	await wait(0.3)
	check(int(sim.state.bag.gifts.pigface) == 2, "the flower is kept")
	check(main.hud.toast_text() != "", "and something is said")


## A whale that came over while they were at the loom put the wool away, and once it had gone the view stayed so close to
## the loom that there was no garden to be seen.
func case_the_view_goes_back_after_a_whale_at_the_loom() -> void:
	await calm([["loom", 2, 2]])
	await tap_at(await spot("loom"))
	await until(func() -> bool: return main.hud.cloth.open, "the wool is laid out")
	await wait(1.0)
	main._start_whale()
	main._whale_t = 10.5
	await until(func() -> bool: return main.view.shot == "whale", "they look up")
	await wait(1.0)
	main._whale_t = 26.5
	await until(func() -> bool: return main.view.shot == "home", "it has gone by")
	await wait(1.5)
	check(absf(main.view.zoom - 1.0) < 0.02 and main.view.slide.length() < 0.05, "the whole garden is seen again (zoom %.2f, slide %s)" % [main.view.zoom, main.view.slide])
	main._end_whale()
	main.view.recentre()


## Back after some hours to a game left at the loom, what had grown was shown from so near that it filled the screen.
func case_what_grew_is_not_shown_from_too_near() -> void:
	await calm([["loom", 2, 2]], [["taro", 4, 4, 1]])
	await tap_at(await spot("loom"))
	await until(func() -> bool: return main.hud.cloth.open, "the wool is laid out")
	await wait(1.0)
	await put_away(8.0)
	await until(func() -> bool: return main.view.shot == "close", "what has grown is shown")
	await wait(1.2)
	check(main.view.shot == "close" and main.view.zoom > 0.98 and main.view.slide.length() < 0.05, "from as far as ever (zoom %.2f, slide %s)" % [main.view.zoom, main.view.slide])
	await until(func() -> bool: return main._close_for <= 0.0, "that is over")
	main.view.recentre()


## The first time a dish or a dyed coat was laid out for the pantry or the scarecrow, a picture of the fire, or of the coat
## before it was dyed, lay in its place until the cloth was closed. Pictures are only painted with a real display.
func case_dishes_for_the_pantry_have_their_own_pictures() -> void:
	await calm([["pantry", 2, 2], ["scarecrow", 4, 2]])
	sim.state.kitchen.dishes = {"pot_luck": 1, "honey": 2}
	sim.state.wardrobe.items.append({"uid": int(sim.state.wardrobe.next_uid), "id": "scarf", "dye": "taro", "at": "basket", "line_uid": null, "peg": null, "hung_utc": null, "worn_utc": null})
	sim.state.wardrobe.next_uid = int(sim.state.wardrobe.next_uid) + 1
	var cloth: Cloth = main.hud.cloth
	for id: String in ["pantry", "scarecrow"]:
		await tap_at(await spot(id))
		await until(func() -> bool: return cloth.open and cloth.out > 0.95, "the cloth is laid out for the %s" % id)
		await wait(1.5)
		check(not cloth.things.is_empty(), "there is something to choose")
		for each: Dictionary in cloth.things:
			var key: String = "dish:" + each.id if id == "pantry" else "wear:scarf:taro"
			check(each.picture == main.hud.thumbs.get(key), "%s has its own picture" % each.name)
		await tap_at(Vector2(195, 250))
		await wait(1.0)


## With the phone's clock set back some days, as after a long flight or a flat battery, everything else that was waited for
## went on as before, but flowers on the drying rack were wet until the old date came round again.
func case_flowers_dry_in_a_day_whatever_the_clock_does() -> void:
	await calm([["drying_rack", 2, 2]])
	check(Holds.put(sim, thing("drying_rack"), "gift", "ginger", main.clock.now()) == 0, "it hangs there")
	main.clock.skipped -= 5.0 * 86400.0
	await until(func() -> bool: return absf(sim.state.last_seen_utc - main.clock.now()) < 5.0, "the clock goes back")
	check(not Holds.is_dry(Holds.on(thing("drying_rack"))[0], main.clock.now()), "it is not dry yet")
	await put_away(25.0)
	await wait(1.0)
	check(Holds.is_dry(Holds.on(thing("drying_rack"))[0], main.clock.now()), "a day later it is")
	main.clock.skipped = 0.0
	await calm()
