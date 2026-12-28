extends "res://tests/faults.gd"
## The satchel's page when fingers do what nobody planned: heights, kinds, a second finger, and changes under a finger.


## A quiet home some weeks in, holding only these: things as [id, across, along].
func calm(items := []) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content)
	s.wardrobe.items = s.wardrobe.items.filter(func(g: Dictionary) -> bool: return g.at == "worn")
	s.bag.materials = {"driftwood": 10, "stone": 10, "fibre": 10}
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	await open_home(s)


func cloth() -> Cloth:
	return main.hud.cloth


func satchel() -> void:
	await until(func() -> bool: return main.hud.satchel_shown(), "the satchel shows", 20.0)
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await until(func() -> bool: return cloth().open and cloth().out > 0.95, "it opens", 5.0)


func full() -> void:
	await calm()
	var bag: Dictionary = sim.state.bag
	bag.gifts = {}
	bag.seeds = {}
	for id: String in sim.content.plants.keys().slice(0, 14):
		bag.seeds[id] = 2
	for id: String in sim.content.plants.keys().slice(0, 9):
		bag.gifts[id] = 1
	for id: String in ["lantern", "rug", "bench"]:
		bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	sim.state.kitchen.dishes = {"berry_jam": 1}
	main.satchel._counted = Recent.count(sim)
	sim.state.recent = []


func puller() -> Vector2:
	return cloth().position + cloth().puller().get_center()


## How many whole rows are in sight, as a number that is whole when none is cut.
func in_sight() -> float:
	return (cloth().height() - cloth().load_high() - cloth()._head() - 8.0) / cloth().cell().y


func whole(what: String) -> void:
	await wait(1.0)
	check(cloth().pull._finger < 0.0, "%s: no finger holds the tray any more" % what)
	if cloth().spread:
		check(absf(in_sight() - roundf(in_sight())) < 0.02, "%s: no row is cut in half: %.2f" % [what, in_sight()])


func top() -> Vector2:
	return cloth().position + Vector2(195, 40)


func page(id: String) -> Vector2:
	return cloth().middle_of_page(cloth().pages.find_custom(func(p: Dictionary) -> bool: return p.id == id))


## As many things to place as this, all different.
func some_things(count: int) -> void:
	for id: String in sim.content.objects.keys().slice(0, count):
		sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})


## With a few things in it the satchel is pulled to two rows. Another page has more to show, and keeps to two whole rows.
func case_today_more_things_keep_the_rows() -> void:
	for more: int in [0, 6]:
		await calm()
		sim.state.bag.seeds = {"pigface": 1, "banana": 2}
		sim.state.bag.gifts = {"pigface": 1, "taro": 1}
		some_things(more)
		await satchel()
		cloth().begin(2)
		await whole("with %d things" % cloth().things.size())
		check(cloth().spread and roundi(in_sight()) == 2, "two rows are in sight, of %d things" % cloth().most)
		main.satchel._tell({"kind": "make"})
		some_things(40)
		main.satchel._tell({"kind": "back"})
		await whole("with %d things" % cloth().things.size())
		check(roundi(in_sight()) == 2, "it doesn't go up by itself: %.2f" % in_sight())
		main.satchel._roll_up()
		await wait(0.5)


## A second finger comes down while the first pulls the tray, and both go.
func case_today_a_second_finger_while_it_is_pulled() -> void:
	await full()
	await satchel()
	var from := top()
	touch(from, true)
	for i in 6:
		slide_to(from - Vector2(0, 20.0 * (i + 1)), from - Vector2(0, 20.0 * i))
		await process_frame
	touch(cloth().position + Vector2(300, 200), true, 1)
	await process_frame
	touch(cloth().position + Vector2(300, 200), false, 1)
	await process_frame
	touch(from - Vector2(0, 120), false)
	await whole("after a second finger")


## A thing has come loose under one finger, and another slides the rows.
func case_today_a_second_finger_while_a_thing_is_loose() -> void:
	await full()
	for kind: String in Array(Materials.PLAIN) + Array(Materials.FOUND) + Array(Materials.DRIED) + Array(Materials.MADE):
		sim.state.bag.materials[kind] = 5
	await satchel()
	main.satchel.show_shelf("material")
	cloth().begin(2)  # What goes to a place at home is in the hand at once: undo_play_test, held in the tray.
	await wait(0.5)
	var at := cloth().middle_of(0)
	touch(at, true)
	await wait(0.6)
	check(cloth().lifted, "it is loose")
	var other := cloth().middle_of(1)
	touch(other, true, 1)
	for i in 6:
		slide_to(other - Vector2(0, 12.0 * (i + 1)), other - Vector2(0, 12.0 * i), 1)
		await process_frame
	check(not main.hands.busy() and cloth().open and cloth().down > 20.0, "it slides the rows, and takes nothing out: %d" % cloth().down)
	touch(other - Vector2(0, 72), false, 1)
	touch(at, false)
	await wait(1.0)


## Pulled quickly, held still, and let go: it stays there.
func case_today_held_still_before_letting_go() -> void:
	await full()
	await satchel()
	var from := top()
	var pull := cloth().pull
	var far := pull.tall(2) + cloth().cell().y * 0.45 - cloth().height() + cloth().load_high()  # A little nearer to two rows than to three.
	touch(from, true)
	for i in 8:
		OS.delay_msec(20)  # How fast a finger goes is measured by the real clock.
		await process_frame
		slide_to(from - Vector2(0, far / 8.0 * (i + 1)), from - Vector2(0, far / 8.0 * i))
	check(main.satchel._flick < -200.0, "it goes fast: %d" % main.satchel._flick)
	await wait(0.7)
	touch(from - Vector2(0, far), false)
	await whole("held still")
	check(roundi(in_sight()) == 2, "it goes to the nearest height, and doesn't fly on: %.2f" % in_sight())


## What is said about a thing can be read, however high the tray and however large the words.
func case_today_words_stay_on_the_screen() -> void:
	await full()
	main.hud.notch = Vector2(59, 34)
	var was: float = Paper.text
	for size: float in Paper.SIZES:
		Paper.text = size
		main.hud.resize_words()
		await satchel()
		cloth().pull_up(true)
		await wait(0.8)
		for i in cloth().things.size():
			main.satchel._choose(cloth().things[i], i)
			await process_frame
			await process_frame
			var said: Label = main.hud._said
			check(said.position.y >= 40.0, "%s at %.2f begins at %d (tray %d, over %d): %s" % [cloth().things[i].id, size, said.position.y, cloth().position.y, cloth().over(), said.text])
		main.satchel._roll_up()
		await wait(0.6)
	Paper.text = was
	main.hud.notch = Vector2.ZERO
	main.hud.resize_words()


## Somebody walks to the sewing basket, and looks into the satchel on the way. The basket opens under a finger that rests on
## something, and there are fewer things in it.
func case_today_another_tray_opens_under_a_finger() -> void:
	await calm()
	await satchel()
	some_things(40)
	main.satchel.fill()
	cloth().begin(4)
	await wait(0.3)
	var on := 17
	touch(cloth().middle_of(on), true)
	await process_frame
	check(main.satchel._pull == on, "a finger is on a thing")
	main.satchel.open("hang")
	check(cloth().things.size() <= on, "there are fewer: %d" % cloth().things.size())
	await wait(0.4)
	touch(Vector2(195, 780), false)
	await wait(0.4)
	check(cloth().open and main.satchel.mode == "hang" and not main.satchel._touching, "letting go does nothing there")
	touch(cloth().middle_of(0), true)
	main.satchel.open("cooking")
	slide_to(cloth().middle_of(0) + Vector2(4, 3), cloth().middle_of(0))
	touch(cloth().middle_of(0), false)
	await wait(0.4)
	check(cloth().open and main.cooking.pot.is_empty(), "and nothing goes into the pot by itself: %s" % [main.cooking.pot])
	main.satchel._roll_up()
	await wait(0.5)


## The hand that shows how clothes are pulled out of the basket is for one row. In many rows that would slide them.
func case_today_no_hand_shows_a_pull_in_the_rows() -> void:
	await open_home(Homes.full(main.content))
	main.satchel.open("sewing")
	await until(func() -> bool: return cloth().out > 0.97, "the basket is laid out", 5.0)
	var shown := false
	for pal: SmallCrabs.Pal in main.crabs.at_home.pals:
		pal.dressed = false
	for i in cloth().things.size():
		cloth().slide = clampf((i - 1) * Cloth.each(), 0.0, cloth().widest())
		shown = shown or main.hints._pull_up().get("id", "") == "dress"
	check(shown, "in one row a hand shows it")
	cloth().pull_up(true)
	await wait(1.0)
	check(cloth().spread, "it is pulled up")
	for i in cloth().things.size():
		cloth().show_thing(i)
		check(main.hints._pull_up().is_empty(), "no hand: %s" % main.hints._pull_up())
	main.satchel._roll_up()
	await wait(0.5)


## Anything at all, by one finger or two, on every page and at every size of words. It never ends with a row cut in half,
## a thing out of reach or a tray that can't be closed.
func case_today_fingers_that_do_anything() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7
	for size: float in Paper.SIZES:
		await full()
		some_things(20)
		Paper.text = size
		main.hud.resize_words()
		await satchel()
		for round_ in 18:
			if not cloth().open:
				if main.hands.busy():
					main._lose_fingers()
				await until(func() -> bool: return not main.hands.busy(), "the hand is free", 10.0)
				if main.trying.id != "":
					main.trying.close()
				main.hud.close()
				main.satchel.open(["", "", "making", "sewing", "cooking"][dice.randi() % 5])
				await wait(0.5)
			var at := []
			for finger in 2:
				at.append(Vector2(dice.randf_range(5, 385), clampf(cloth().position.y + dice.randf_range(-60, cloth().size.y), 0, 840)))
			var two := dice.randf() < 0.3
			touch(at[0], true, 0)
			if dice.randf() < 0.3:
				await wait(0.5)
			for i in dice.randi() % 12:
				for finger in (2 if two else 1):
					if finger == 1 and i == 3:
						touch(at[1], true, 1)
					if finger == 0 or i >= 3:
						var by := Vector2(dice.randf_range(-30, 30), dice.randf_range(-40, 40)) if dice.randf() < 0.4 else Vector2(0, -25 if round_ % 2 == 0 else 25)
						slide_to(at[finger] + by, at[finger], finger)
						at[finger] += by
				await process_frame
			if two:
				touch(at[1], false, 1)
			touch(at[0], false, 0)
			await wait(0.1)
			if cloth().open and not main.hands.busy():
				await whole("round %d at %.2f, %s" % [round_, size, main.satchel.mode])
				check(not cloth().lifted and not cloth().touched and cloth().held < 0 and not main.satchel._touching, "nothing is held any more: %s" % [[round_, main.satchel.mode, cloth().lifted, cloth().touched, cloth().held, main.satchel._touching, two]])
				var last := cloth().down / cloth().cell().y
				check(not cloth().spread or cloth().down >= cloth().widest_down() - 1.0 or absf(last - roundf(last)) < 0.03 or cloth().glide != 0.0, "the rows rest whole: %.2f" % last)
		touch(at_nothing(), false, 0)
		main.hud.close()
		main._lose_fingers()
		await wait(0.5)
	Paper.text = Paper.SIZES[1]
	main.hud.resize_words()


func at_nothing() -> Vector2:
	return Vector2(195, 5)
