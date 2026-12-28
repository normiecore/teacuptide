extends "res://tests/faults.gd"
## Faults once found in the guide at the top left, in Settings that fold out from the cog, and on pages and sheets.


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


func note() -> GuideNote:
	return main.hud.note


## The line at the top left is there to be touched.
func guide() -> void:
	await until(func() -> bool: return note().there >= 1.0 and main.hud._goal.modulate.a >= 1.0, "the guide shows", 60.0)


## The arrow at the end of it.
func on_more() -> Vector2:
	return note()._more_at()


func cloth() -> void:
	await guide()
	await tap_at(on_more())
	await until(func() -> bool: return note().open and note().out >= 1.0, "the cloth of ideas unrolls", 5.0)
	await wait(1.0)


func on_cog() -> Vector2:
	return main.hud.cog.get_global_rect().get_center()


func settings() -> void:
	await until(func() -> bool: return main.hud.cog_has(on_cog()), "the cog shows", 10.0)
	await tap_at(on_cog())
	await until(func() -> bool: return main.hud._sheet is SettingsFold, "Settings fold out", 5.0)
	await wait(1.0)


## Where a finger on the screen meets this thing in the garden, below the cloth of ideas.
func spot(uid: int) -> Vector2:
	var at := func() -> Vector2: return on_screen(main.home.things[uid].global_position + Vector3(0, 0.15, 0))
	await bring(at)
	for r in 10:
		for i in 12:
			var p: Vector2 = at.call() + Vector2.from_angle(i * TAU / 12.0) * r * 7.0
			if in_view(p) and int(main.hands.thing_at(p).get("uid", -1)) == uid:
				return p
	check(false, "the %s can be touched" % sim.by_uid(uid).id)
	return at.call()


## Two quick taps in one place, a tenth of a second apart for the player.
func twice(at: Vector2) -> void:
	await tap_at(at)
	await wait(0.1)
	await tap_at(at)
	await wait(0.6)


# --- The guide --------------------------------------------------------------------------------------------------------


## With the cloth of ideas out, a finger held on the garden beside it lifted whatever was under it.
func case_nothing_is_lifted_beside_the_open_cloth() -> void:
	await calm([["bench", 3, 3]])
	var at: Vector2 = await spot(int(sim.state.home.items[0].uid))
	await cloth()
	check(note().at(at) == "", "the bench is beside the cloth, at %s" % at)
	touch(at, true)
	await wait(0.6)
	check(not main.hands.busy(), "the bench stays where it is")
	touch(at, false)
	await wait(0.6)


## A finger drawn along the cloth of ideas turned the garden behind it.
func case_a_finger_drawn_over_the_cloth_turns_nothing() -> void:
	await calm()
	await cloth()
	var turn: float = main.view.turn
	var from: Vector2 = note()._boxes[0].get_center() - Vector2(80, 0)
	await drag(from, from + Vector2(150, 10))
	await wait(0.5)
	check(is_equal_approx(main.view.turn, turn), "the view stays: %.2f" % main.view.turn)
	check(note().open, "and so does the cloth")


## Two quick touches on the arrow of the line unrolled the cloth and took the first idea on it at once.
func case_two_quick_touches_on_the_arrow_only_unroll_it() -> void:
	await calm()
	await guide()
	await twice(on_more())
	check(note().open, "the cloth is out")


## Two quick touches on the foot of the cloth tucked it away and then sent the player to what was behind it.
func case_two_quick_touches_on_the_cloth_do_nothing_behind_it() -> void:
	await calm()
	await cloth()
	main.hud.hush()
	var at: Vector2 = note()._tidy.get_center()
	var errand: int = main.walker.errand
	await twice(at)
	check(note().tucked, "it is tucked away")
	check(main.mode == main.Mode.HOME and main.walker.errand == errand and main.hud.toast_text() == "", "and nothing happens behind it: %s" % main.hud.toast_text())


## A call while a finger was on the sign left it pressed in.
func case_a_finger_taken_away_leaves_no_sign_pressed() -> void:
	await calm()
	await guide()
	touch(note().middle(), true)
	await wait(0.2)
	check(note().held == "button", "it is pressed in")
	await put_away()
	await wait(0.3)
	check(note().held == "", "and comes out again")


# --- Settings ---------------------------------------------------------------------------------------------------------


## The touch that folded Settings away also took hold of whatever was behind.
func case_the_touch_that_folds_settings_away_lifts_nothing() -> void:
	await calm([["bench", 3, 3]])
	var uid := int(sim.state.home.items[0].uid)
	await spot(uid)
	var at := func() -> Vector2: return on_screen(main.home.things[uid].global_position + Vector3(0, 0.15, 0))
	for i in 6:  # High on the screen, clear of Settings.
		if at.call().y > 330.0 and at.call().y < 420.0:
			break
		var by := Vector2(0, clampf(380.0 - at.call().y, -120.0, 120.0))
		await two_fingers(Vector2(150, 400), Vector2(240, 400), Vector2(150, 400) + by, Vector2(240, 400) + by)
		await wait(1.0)
	var down: Vector2 = at.call()
	check(int(main.hands.thing_at(down).get("uid", -1)) == uid, "a touch at %s meets the bench" % down)
	await settings()
	check(not main.hud._sheet.get_global_rect().grow(16).has_point(down), "%s is beside Settings, %s" % [down, main.hud._sheet.get_global_rect()])
	touch(down, true)
	await wait(0.6)
	check(not main.hud.is_open(), "Settings are away")
	check(not main.hands.busy(), "nothing is in the hand")
	touch(down, false)
	await wait(0.6)


## The satchel is out of sight while Settings are out, but a touch where it had been folded them away and opened it.
func case_the_touch_that_folds_settings_away_does_not_open_the_satchel() -> void:
	await calm()
	await settings()
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await wait(0.6)
	check(not main.hud.cloth.open, "the satchel is under Settings, and stays shut")
	main.hud.close()
	await wait(1.0)
	await settings()
	await tap_at(Vector2(195, 200))
	await wait(0.6)
	check(not main.hud.is_open() and not main.hud.cloth.open, "a touch above only puts Settings away")
	await wait(0.6)
	await settings()
	await drag(Vector2(195, main.hud._dish_top + 10.0), Vector2(195, main.hud._dish_top + 120.0))
	await wait(0.6)
	check(not main.hud.is_open(), "and so does a pull downwards")
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await wait(0.6)
	check(main.hud.cloth.open, "and the next touch opens it")


## Two quick touches on the cog folded Settings out and away again, so that nothing seemed to happen.
func case_two_quick_touches_on_the_cog_leave_settings_out() -> void:
	await calm()
	await until(func() -> bool: return main.hud.cog_has(on_cog()), "the cog shows", 10.0)
	await twice(on_cog())
	check(main.hud._sheet is SettingsFold, "Settings are out")
	await tap_at(on_cog())
	await wait(0.6)
	check(not main.hud.is_open(), "and one more touch folds them away")


## Sends the player to lie down in the hammock, some way off. There they are asked when to get up.
func on_the_way() -> void:
	await calm([["hammock", 0, 0]])
	var at: Vector2 = await spot(int(sim.state.home.items[0].uid))
	await tap_at(at)
	await wait(0.05)
	check(main.walker.is_walking(), "somebody is on the way to the hammock")


## Whoever was on the way to the hammock and opened Settings had them taken away for a question on getting there.
func case_nothing_begins_on_top_of_settings() -> void:
	await on_the_way()
	await settings()
	await wait(8.0)
	check(main.hud._sheet is SettingsFold and button("In the morning") == null, "Settings are still there")
	await tap_at(on_cog())
	await until(func() -> bool: return button("In the morning") != null, "then comes the hammock", 10.0)
	await press("Now")


## The same with a name half typed.
func case_nothing_begins_on_top_of_a_name() -> void:
	await on_the_way()
	await settings()
	await press("More")
	await press("Rename the crab")
	await wait(8.0)
	check(button("Keep " + sim.state.crab.name) != null, "the names are still there")
	await press("Keep " + sim.state.crab.name)
	await until(func() -> bool: return button("In the morning") != null, "then comes the hammock", 10.0)
	await press("Now")


## And with the credits open, which went away in the middle of a line.
func case_nothing_begins_on_top_of_the_credits() -> void:
	await on_the_way()
	await settings()
	await press("More")
	await press("Credits")
	await wait(8.0)
	check(is_instance_valid(main.hud._reading), "the credits are still there")
	await press("Back")
	check(not main.look.covered and main.hud._sheet is SettingsFold, "Back leads to Settings")
	await tap_at(on_cog())
	await until(func() -> bool: return button("In the morning") != null, "then comes the hammock", 10.0)
	await press("Now")


## Coming back after hours with the credits open, the game went on as if they still covered the world.
func case_the_world_is_there_again_when_the_credits_go_by_themselves() -> void:
	await calm()
	await settings()
	await press("More")
	await press("Credits")
	check(main.look.covered, "the credits cover the world")
	await put_away(5.0)
	await until(func() -> bool: return not is_instance_valid(main.hud._reading), "a new visit begins", 5.0)
	await wait(0.5)
	check(not main.look.covered, "the world is not covered any more")
	check(main.look.stage.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "and is drawn")


## With the largest words, two quick touches on what is now "Start a new home" also answered the question that came up under the finger,
## and the home was gone.
func case_two_quick_touches_do_not_start_again() -> void:
	for size: float in Paper.SIZES:
		await calm()
		sim.state.options = {"text": size}
		main.apply_wishes()
		await settings()
		var home: int = main.homes
		await press("More")
		await press("Homes")
		await twice(button("Start a new home").get_global_rect().get_center())
		check(main.homes == home and button("Back") != null and button("Backups") == null, "the question waits at size %s" % size)
		if main.homes != home:
			await until(func() -> bool: return main.mode == main.Mode.WAKING, "a new home opens")
	await press("Back")
	check(button("Backups") != null, "and Back is the list of homes")
	main.hud.close()
	sim.state.options = {"text": 1.0}
	main.apply_wishes()


## A dresser with no cup on it yet opened with a fault in the picture of its shelf.
func case_an_empty_dresser_opens() -> void:
	await calm([["tea_dresser", 3, 3]])
	await tap_at(await spot(int(sim.state.home.items[0].uid)))
	await wait(1.0)
	await press("Close")
	check(not main.hud.is_open(), "and closes")


## A minute with a page open counted as a minute without a touch, so on closing it the player sat down and the words went.
func case_closing_a_page_is_a_touch() -> void:
	for what: String in ["a page", "Settings"]:
		await calm()
		await wait(2.0)
		if what == "a page":
			main.crabs.open_book()
		else:
			await settings()
		await wait(60.0)
		if what == "a page":
			await press("Close")
		else:
			await tap_at(on_cog())
		await wait(3.0)
		check(main.travel.untouched < 10.0 and not main.quiet.resting() and not main.walker.is_seated(), "nobody nods off as %s closes" % what)


## Two quick touches on the right of "Close" shut the page and opened the satchel, which had come back under the finger.
func case_two_quick_touches_on_close_do_not_open_the_satchel() -> void:
	await calm()
	main.crabs.open_book()
	await wait(1.0)
	var bag: Vector2 = main.hud.satchel.get_global_rect().get_center()
	var at := Vector2(bag.x, button("Close").get_global_rect().get_center().y)
	await twice(at)
	check(not main.hud.is_open() and not main.hud.cloth.open, "the page is closed, and nothing else opened")


## After hours away the cloth of ideas was still out, with those of the evening before.
func case_the_cloth_is_rolled_up_after_hours_away() -> void:
	await calm()
	await cloth()
	await put_away(9.0)
	await wait(2.0)
	check(not note().open, "a new visit begins without it")


## Two quick touches on the satchel opened it and ate whatever dish lay under the finger.
func case_two_quick_touches_on_the_satchel_eat_nothing() -> void:
	await calm()
	main.ideas_on = false  # Then the satchel begins at the beginning.
	sim.state.options = {"text": 1.45, "ideas": false}
	main.apply_wishes()
	for id: String in Kitchen.dishes().keys().slice(0, 3):
		sim.state.kitchen.dishes[id] = 2
	var before := str(sim.state.kitchen.dishes)
	var at: Vector2 = main.hud.satchel.get_global_rect().get_center()
	await twice(at)
	# The second touch may have chosen that dish, and the row then slides to show all of it. Only the button eats it.
	check(main.hud.cloth.open and (main.hud.cloth.act.get("says", "") == main.words.satchel.eat or main.hud.cloth.things[main.hud.cloth.at_point(at)].kind == "dish"), "it is open, with a dish under the finger")
	await wait(8.0)
	check(str(sim.state.kitchen.dishes) == before, "nothing is eaten")
	sim.state.options = {"text": 1.0}
	main.apply_wishes()
