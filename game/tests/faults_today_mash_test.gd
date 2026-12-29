extends "res://tests/faults.gd"
## What random touches on the newest things have found, each cut down to a few touches.


## A quiet home some weeks in, holding only these: things as [id, across, along].
func calm(items := [], gifts := {}) -> void:
	var now := GameClock.time()
	var s := Homes.new_home(sim.content)
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 4.0 * 3600.0, "leaves_utc": now + 20.0 * 3600.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.merge({"created_utc": now - 20.0 * 86400.0, "last_seen_utc": now - 5.0}, true)
	s.visit = {"started_utc": now - 600.0, "number": 20, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = Homes.seen_all(sim.content)
	s.bag.materials = {"driftwood": 10, "stone": 10, "fibre": 10}
	s.bag.gifts = gifts
	s.bag.stored_items = []
	s.home.items = []
	s.home.plants = []
	for i: Array in items:
		s.home.items.append({"id": i[0], "from_place": "long_sand", "skin": null, "uid": int(s.home.next_uid), "tile": [i[1], i[2]], "turn": 0, "placed_utc": now, "placed_at": "long_sand", "memory": null})
		s.home.next_uid = int(s.home.next_uid) + 1
	await open_home(s)


func cloth() -> Cloth:
	return main.hud.cloth


func choose(kind: String, id: String) -> void:
	var at := cloth().things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind and t.id == id)
	check(at >= 0, "%s %s lies on the tray" % [kind, id])
	if at >= 0:
		cloth().slide = clampf((at - 1) * Cloth.each(), 0.0, cloth().widest())
		await tap_at(cloth().middle_of(at))
		await wait(0.2)


func press(what: String) -> void:
	if main.satchel.tucked.has(what):  # On the card behind Details.
		var says: String = main.satchel.tucked[what]
		await press("details")
		await wait(0.8)
		await tap_at(main.hud._sheet.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == says)[0].get_global_rect().get_center())
		await wait(0.2)
		return
	check(cloth()._buttons().has(what), "there is a button for %s" % what)
	if cloth()._buttons().has(what):
		await tap_at(cloth().position + cloth()._buttons()[what].get_center())
		await wait(0.2)


## Two things in the pot, twice as much asked for, and then a third thing: the pot is full and goes on by itself. It was cooked once.
func case_a_full_pot_makes_as_many_as_was_asked() -> void:
	await calm([["fire_ring", 3, 3]], {"banana": 4, "coconut": 4, "ginger": 4})
	main.cooking.touch_fire(sim.state.home.items[0])
	await until(func() -> bool: return sim.is_on(sim.state.home.items[0]) and not main.walker.is_walking(), "the fire is lit")
	main.cooking.touch_fire(sim.state.home.items[0])
	await until(func() -> bool: return cloth().open and cloth().out > 0.9, "the pot can be filled")
	await choose("food", "banana")
	await choose("food", "coconut")
	await press("many")
	check(main.satchel.many == 2, "twice as much is asked for")
	await choose("food", "ginger")
	await until(func() -> bool: return main.cooking.busy(), "it cooks")
	var bowls := 0
	for id: String in sim.state.kitchen.dishes:
		bowls += int(sim.state.kitchen.dishes[id])
	check(int(sim.state.bag.gifts.get("ginger", 0)) == 2, "two of each go in, and %d are left of four" % int(sim.state.bag.gifts.get("ginger", 0)))
	check(bowls == 6, "a pot of three fills three bowls, so two of them fill six, not %d" % bowls)


func open_satchel() -> void:
	await until(func() -> bool: return main.hud.satchel_shown(), "the satchel shows", 20.0)
	await tap_at(main.hud.satchel.get_global_rect().get_center())
	await until(func() -> bool: return cloth().open and cloth().out > 0.9, "it lies open")


## The present goes to the crab by itself. A finger that came down meanwhile took hold of it: whoever went to the satchel for
## the next one had it put back in there, and in the garden it was let fall.
func case_a_touch_while_a_present_is_on_its_way_does_not_take_it() -> void:
	for again in 2:
		await calm([], {"sea_daisy": 2})
		await open_satchel()
		await choose("gift", "sea_daisy")
		var at: Vector2 = cloth().position + cloth()._buttons().act.get_center()
		await tap_at(at)
		check(main.hands.busy(), "it is on its way")
		if again == 1:
			at = main.hud.satchel.get_global_rect().get_center()
		await tap_at(at)
		await wait(3.0)
		check(int(sim.state.bag.gifts.get("sea_daisy", 0)) == 1, "the crab has it, touch %d" % again)
		check(not main.hands.busy(), "the hand is empty")


## While something was cooking, "Cook it" closed the satchel and nothing else happened.
func case_cook_it_says_why_when_the_fire_is_busy() -> void:
	await calm([["fire_ring", 3, 3]], {"banana": 4, "coconut": 4})
	main.cooking.start_with("banana")
	await until(func() -> bool: return cloth().open and not main.cooking.pot.is_empty(), "something is in the pot")
	await until(func() -> bool: return cloth().out > 0.9, "the tray is up")
	await press("act")
	check(main.cooking.busy(), "it cooks")
	main.cooking._left = 60.0
	await open_satchel()
	await choose("gift", "coconut")
	await press("cook")
	check(main.hud.toast_text() == main.words.recipes.busy or cloth().open and main.satchel.mode == "cooking", "it says why not: \"%s\"" % main.hud.toast_text())


## On the way to a table, a finger was down on "Make" in the satchel when they arrived. The things for the table were laid
## out under it, letting go was for a page that wasn't there any more, and the game stopped.
func case_a_tray_that_changes_under_a_finger() -> void:
	for on: String in ["a page", "a button"]:
		await calm([["table", 0, 0]], {"sea_daisy": 2})
		main.walker.enter(main.free_tile_near(Vector2i(5, 5)), main.home.tile_middle, main.open_at_home)
		main._touch_thing(sim.state.home.items[0])
		check(main.walker.is_walking(), "on the way to the table")
		await tap_at(main.hud.satchel.get_global_rect().get_center())
		await until(func() -> bool: return cloth().out > 0.7, "the satchel is open")
		if on == "a button":
			await choose("gift", "sea_daisy")
		check(main.satchel.mode == "" and main.walker.is_walking(), "still on the way")
		var at: Vector2 = cloth().middle_of_page(0) if on == "a page" else cloth().position + cloth()._buttons().act.get_center()
		touch(at, true)
		await until(func() -> bool: return main.satchel.mode == "shelf", "they arrive")
		touch(at, false)
		await wait(0.3)
		check(cloth().open and main.satchel.mode == "shelf", "what the table is for stays open, with a finger on %s" % on)
		check(int(sim.state.bag.gifts.get("sea_daisy", 0)) == 2 and not main.hands.busy(), "and nothing is given")
