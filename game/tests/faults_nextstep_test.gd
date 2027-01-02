extends "res://tests/faults.gd"
## In the satchel, where things are made, and on every other tray there is always something to touch that says what comes next.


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


## The finger rests before it lets go, so that nothing is thrown. Godot times a throw by the real clock, and on a slow computer
## the same drag was one.
func drag(from: Vector2, to: Vector2) -> void:
	touch(from, true)
	for i in 6:
		await process_frame
		slide_to(from.lerp(to, (i + 1) / 6.0), from.lerp(to, i / 6.0))
	await wait(0.2)
	touch(to, false)
	await process_frame


func choose(kind: String, id: String) -> void:
	var at := cloth().things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind and t.id == id)
	check(at >= 0, "%s %s lies in it" % [kind, id])
	if at < 0:
		return
	cloth().slide = clampf((at - 1) * Cloth.each(), 0.0, cloth().widest())
	await tap_at(cloth().middle_of(at))
	await wait(0.2)


func says() -> String:
	return cloth().act.get("says", "")


func things(id: String) -> int:
	return sim.state.home.items.filter(func(t: Dictionary) -> bool: return t.id == id).size()


## Nothing said that a thing has to be pulled up.
func case_the_satchel_can_be_used_by_touch_alone() -> void:
	await calm()
	sim.state.bag.seeds = {"pigface": 2}
	sim.state.bag.stored_items = [{"id": "lantern", "from_place": "long_sand", "skin": null}]
	sim.state.kitchen.dishes = {"berry_jam": 1}
	sim.state.bag.gifts = {"pigface": 1}
	await satchel()
	check(says() == "", "nothing is chosen yet")
	await choose("seed", "pigface")
	check(says() == "Plant", "a seed can be planted: " + says())
	await tap_act()
	await until(func() -> bool: return sim.state.home.plants.size() == 1, "it is in the ground", 5.0)
	await until(func() -> bool: return cloth().open and cloth().out > 0.95 and not main.hands.busy(), "the hand is free, and the tray is there for the next one", 5.0)
	await wait(2.0)
	await choose("stored", "lantern")
	check(says() == "Put it out", "a thing can be put out: " + says())
	await wait(1.0)
	await choose("stored", "lantern")  # Touching it again is as good as the button.
	await until(func() -> bool: return things("lantern") == 1, "it stands in the garden", 5.0)
	var at := Sim.tile_of(sim.state.home.items[0])
	check(at != main.walker.tile, "not on the player")
	await wait(2.0)
	await satchel()
	await choose("gift", "pigface")
	check(says() == "Give to Biscuit", "a flower can be given: " + says())
	await tap_act()
	await until(func() -> bool: return int(sim.state.bag.gifts.get("pigface", 0)) == 0, "it is given", 6.0)
	await wait(5.0)
	await satchel()
	await choose("dish", "berry_jam")
	check(not sim.state.kitchen.dishes.is_empty(), "touching food only says what it is")
	check(says() == "Eat", "and it can be eaten: " + says())
	await tap_act()
	await until(func() -> bool: return sim.state.kitchen.dishes.is_empty(), "then it is", 30.0)
	await until(func() -> bool: return main.cooking._bites <= 0.0, "all of it", 20.0)


func case_what_cannot_be_made_says_what_it_needs() -> void:
	await calm()
	sim.state.bag.materials = {"driftwood": 3, "stone": 0, "fibre": 0}
	main.satchel.open("making", "hammock")
	await wait(1.0)
	check(says() == "Needs 4 grass" or says().begins_with("Needs "), "the button says what is missing: " + says())
	await tap_act()
	await wait(0.6)
	var card := on_panel()
	check(not cloth().open and main.words.cards.stuff.fibre in card and "this takes" in card, "and a touch on it opens the card of what is missing, with where that is: " + card)
	for b: Button in main.hud._sheet.find_children("*", "Button", true, false) if main.hud._sheet else []:
		if b.text == "Back":
			b.pressed.emit()
	await wait(0.6)
	check(cloth().open and main.satchel._chosen == "made:hammock", "Back is to the hammock: " + main.satchel._chosen)
	await choose("made", "bench")
	check(says() == "Make", "there is enough for a bench: " + says())
	await tap_act()
	await until(func() -> bool: return things("bench") == 1, "it is made", 5.0)


## What has just been made is what the satchel is opened for.
func case_what_came_last_is_chosen_already() -> void:
	await calm()
	sim.state.bag.seeds = {"taro": 1}
	await satchel()
	await tap_at(Vector2(195, 250))
	await wait(1.0)
	sim.state.kitchen.dishes = {"berry_jam": 2}
	await satchel()
	check(says() == "Eat", "the jam is chosen: " + says())
	await tap_at(Vector2(195, 250))
	await wait(1.0)
	await satchel()
	check(says() == "", "but only once: " + says())
	await tap_at(Vector2(195, 250))


## A find has to go somewhere, and it says so.
func case_a_find_goes_on_a_table() -> void:
	await calm()
	sim.state.bag.keepsakes = ["k_key"]
	await satchel()
	await choose("keepsake", "k_key")
	await tap_act()
	check(cloth().open and "table" in main.hud.toast_text(), "it wants a table: " + main.hud.toast_text())
	await tap_at(Vector2(195, 250))
	await calm([["table", 3, 3]])
	sim.state.bag.keepsakes = ["k_key"]
	await satchel()
	await choose("keepsake", "k_key")
	await tap_act()
	await until(func() -> bool: return main.shelf.is_on(), "the table is looked at", 15.0)
	await until(func() -> bool: return not main.shelf.is_on() or cloth().out > 0.95, "with the find under it", 5.0)
	await tap_at(Vector2(195, 60))
	await wait(2.0)


## A touch beside the pot used to cook whatever was in it.
func case_nothing_cooks_by_mistake() -> void:
	await calm([["fire_ring", 2, 2]])
	sim.state.bag.gifts = {"taro": 2}
	sim.state.home.items[0].on = true
	main.cooking._fire = int(sim.state.home.items[0].uid)
	main.satchel.open("cooking")
	await wait(1.0)
	await choose("food", "taro")
	check(says() == "Cook it" or says() == "Cook roast taro", "it can be cooked: " + says())
	await tap_at(Vector2(30, 160))
	await wait(0.5)
	check(not cloth().open and not main.cooking.busy() and int(sim.state.bag.gifts.taro) == 2, "a touch beside it puts everything back")


func more_button(what: String) -> void:
	check(cloth().more.has(what), "there is a small button for it: %s" % what)
	await tap_at(cloth().position + cloth().more_box(what).get_center())
	await wait(0.3)


## Asked for: craft or cook a few of the same thing in one go.
func case_several_are_made_or_cooked_at_once() -> void:
	await calm([["fire_ring", 3, 3]])
	sim.state.bag.materials = {"driftwood": 30, "stone": 30, "fibre": 30}
	sim.mark_seen("made")
	main.satchel.open("making", "bench")
	await wait(0.8)
	var cost: int = int(sim.content.objects.bench.cost.driftwood)
	await more_button("many")
	await more_button("many")
	check(says() == "Make 3", "the button says how many: " + says())
	await tap_act()
	await wait(1.5)
	check(things("bench") == 1 and sim.stored_count("bench") == 2, "one stands there and two wait in the satchel")
	check(int(sim.state.bag.materials.driftwood) == 30 - 3 * cost, "and all three are paid for")
	sim.state.bag.gifts = {"taro": 4}
	main.satchel.open("cooking")
	await wait(0.8)
	main.cooking.pot.assign(["taro"])
	main.satchel.fill()
	await more_button("many")
	await more_button("many")
	await tap_act()
	await wait(0.5)
	check(int(sim.state.bag.gifts.get("taro", 0)) == 1, "three were cooked in one go: %s" % [sim.state.bag.gifts])
	check(sim.state.kitchen.dishes.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0) >= 3, "and there are bowls for each")


## Asked for: see furniture at home before spending materials.
func case_a_thing_is_seen_at_home_before_it_is_paid_for() -> void:
	await calm()
	sim.mark_seen("made")
	sim.state.bag.materials = {"driftwood": 0, "stone": 0, "fibre": 0}
	main.satchel.open("making", "bench")
	await wait(0.8)
	await more_button("see")
	await wait(0.8)
	check(main.trying.id == "bench" and things("bench") == 0 and main.trying._out >= 0.99, "it stands there to be looked at")
	await tap_at(main.trying._make_box().get_center())
	check(main.trying.id == "bench" and "still needs" in main.hud.toast_text(), "short of wood, it says so: " + main.hud.toast_text())
	var spot: Vector2i = main.trying._job.fits.filter(func(t: Vector2i) -> bool: return t != main.trying.tile and Vector2(t - main.trying.tile).length() < 2.5 and Rect2(20, 120, 350, 400).has_point(on_screen(main.home.to_global(main.home.tile_middle(t)))))[0]
	await tap_at(on_screen(main.home.to_global(main.home.tile_middle(spot))))
	check(main.home.thing_middle("bench", main.trying.tile, main.trying.turn, false).distance_to(main.home.tile_middle(spot)) < 1.2, "it goes where the garden is touched")
	await tap_at(main.trying._turn_box().get_center())
	check(main.trying.turn == 1, "and turns")
	sim.state.bag.materials = {"driftwood": 30, "stone": 30, "fibre": 30}
	var where: Vector2i = main.trying.tile
	await tap_at(main.trying._make_box().get_center())
	await wait(1.0)
	check(main.trying.id == "" and things("bench") == 1 and Sim.tile_of(thing("bench")) == where and int(thing("bench").turn) == 1, "then it is made on that very spot")
	check(int(sim.state.bag.materials.driftwood) < 30 and not main.hud.building, "and paid for")
	main.satchel.open("making", "bench")
	await wait(0.8)
	await more_button("see")
	await wait(0.8)
	var had := JSON.stringify(sim.state.bag.materials)
	await tap_at(main.trying._closer())
	await wait(0.5)
	check(main.trying.id == "" and things("bench") == 1 and JSON.stringify(sim.state.bag.materials) == had, "closed, it costs nothing")


## Asked for: the most used things at the front.
func case_what_is_used_most_lies_at_the_front() -> void:
	await calm()
	sim.state.bag.seeds = {}
	for id: String in sim.content.plants.keys().slice(0, 9):
		sim.state.bag.seeds[id] = 2
	sim.state.kitchen.dishes = {"berry_jam": 1}
	var last: String = sim.state.bag.seeds.keys()[-2]
	await satchel()
	check(cloth().things[0].id != last, "at first it lies wherever it does")
	main.satchel._roll_up()
	await wait(0.6)
	for i in 2:
		Handy.used(sim, "seed", last)
	await satchel()
	check(cloth().things[0].kind == "seed" and cloth().things[0].id == last, "used twice, it lies first: %s" % [cloth().things.map(func(t: Dictionary) -> String: return t.id)])
	for i in 45:
		Handy.used(sim, "dish", "berry_jam")
	check(sim.state.handy.size() == 1, "and what is no longer used is forgotten: %s" % [sim.state.handy])


# --- The satchel in rows: the kinds of things along its top, pulling it up and down, and what came last ---------------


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


func kinds() -> Array:
	return cloth().chips.all.map(func(c: Dictionary) -> String: return c.id)


func shelf(id: String) -> void:
	cloth().chips.on = id
	cloth().show_chip()
	await tap_at(cloth().middle_of_chip(id))
	await wait(0.3)


## The tray without the bar under it that says how full the satchel is.
func rows_high() -> float:
	return cloth().height() - cloth().load_high()


func puller() -> Vector2:
	return cloth().position + cloth().puller().get_center()


## Only what there is something of has a place along the top, and a satchel with little in it has none.
func case_kinds_lie_along_the_top_of_a_full_satchel() -> void:
	await calm()
	sim.state.bag.seeds = {"pigface": 1}
	sim.state.bag.gifts = {"pigface": 1}
	await satchel()
	check(kinds().is_empty() and cloth().piles.size() == 3, "with little in it, wood and stone are counted as before: %s" % [kinds()])
	await full()
	await satchel()
	check(kinds() == ["all", "material", "dish", "plants", "gift", "stored"], "each kind there is has a place: %s" % [kinds()])
	await shelf("stored")
	check(cloth().things.size() == 3 and cloth().things.all(func(t: Dictionary) -> bool: return t.kind == "stored"), "only what can be placed is left: %s" % [cloth().things.map(func(t: Dictionary) -> String: return t.kind + ":" + t.id)])
	await choose("stored", "lantern")
	check(says() == "Put it out", "and it can be put out from there: " + says())
	await shelf("all")
	check(cloth().things.size() > 25, "All is all of it again")
	await shelf("material")
	await choose("material", "driftwood")
	check(says() == "Make something" and main.hud.toast_text() != "", "wood says what it is for, and leads to what can be made: " + says())
	await tap_act()
	check(main.satchel.mode == "making", "which is one touch away")


## Pulled up it lies in rows that slide, and everything can be reached and used there.
func case_pulled_up_it_lies_in_rows() -> void:
	await full()
	await satchel()
	var low := rows_high()
	check(low + cloth().foot < 844.0 * 0.37, "it opens low, with the garden in view: %d" % low)
	await tap_at(puller())
	await wait(0.8)
	check(cloth().spread and rows_high() > low * 1.8 and cloth().position.y > 844.0 * 0.25, "a touch on the button pulls it up, with some of the world left: %s" % cloth().position.y)
	check(cloth().middle_of(5).y > cloth().middle_of(0).y and is_equal_approx(cloth().middle_of(5).x, cloth().middle_of(0).x), "five beside each other, and more under them")
	for i in cloth().things.size():
		if cloth().middle_of(i).y < 820.0:
			check(cloth().at_point(cloth().middle_of(i)) == i, "%d is under the finger" % i)
	await drag(Vector2(195, 700), Vector2(195, 400))
	await until(func() -> bool: return cloth().glide == 0.0, "it stops sliding")
	check(cloth().down > 100.0 and cloth().open and not main.hands.busy(), "the rows slide, and nothing is taken out by it: %d" % cloth().down)
	await drag(Vector2(195, cloth().middle_of(0).y + cloth().down + 20.0), Vector2(195, 760))  # From the first row on show.
	check(cloth().spread and cloth().open, "sliding back doesn't close it")
	await shelf("plants")
	check(cloth().down == 0.0 and cloth().spread, "another kind starts at its beginning")
	var id: String = cloth().things[7].id
	await tap_at(cloth().middle_of(7))
	await wait(0.3)
	check(says() == "Plant" and cloth().chosen == 7, "touching one chooses it: " + says())
	await tap_act()
	await until(func() -> bool: return sim.state.home.plants.size() == 1, "it is in the ground", 5.0)
	await wait(0.5)
	check(cloth().open and not cloth().spread and sim.state.home.plants[0].id == id, "the tray is low, with the garden in view, for the next one")
	main.hud.cloth.open = false
	await wait(1.0)
	await satchel()
	check(cloth().spread, "it opens as high as it was left")


## Everything there is to build with has a name, how much there is, what it is for and where there is more, however little else
## somebody has.
func case_each_material_says_what_it_is() -> void:
	await calm()
	for m: String in Materials.ALL:
		sim.state.bag.materials[m] = 7
	await satchel()
	check(kinds().slice(0, 2) == ["all", "material"], "materials come first: %s" % [kinds()])
	await shelf("material")
	check(cloth().things.map(func(t: Dictionary) -> String: return t.id) == Materials.ALL, "all of them lie there: %s" % [cloth().things.map(func(t: Dictionary) -> String: return t.id)])
	for m: String in Materials.ALL:
		await choose("material", m)
		var thing: Dictionary = cloth().things[cloth().chosen]
		var said: String = main.hud.toast_text()
		check(thing.under == "7" and thing.name.length() > 3, "%s has a name and a number: %s, %s" % [m, thing.name, thing.under])
		var where: String = main.where_from(m)
		if Materials.SPECIAL.has(m):  # There is only ever one, so nothing sends anybody out for more once it is found.
			check(said.begins_with(main.words.home.stuff[m]) and where == "", "%s says what it is for, and no more: %s" % [m, said])
			continue
		check(said.begins_with(main.words.home.stuff[m]) and where.length() > 12 and main.hud.fits(said, 2), "%s says what it is for, in two lines: %s" % [m, said])
		if where not in said:  # All of it or nothing, and then it is on the card.
			check(said == main.words.home.stuff[m] and cloth().more.has("details") and where in Names.card(sim, main.words, m, main.where_from).lines, "%s says where it is found on its card: %s" % [m, said])


## It stays at whatever height it is pulled to, and the rows slide in what there is.
func case_it_stays_where_a_finger_leaves_it() -> void:
	await full()
	await satchel()
	var low := rows_high()
	var top := cloth().position + Vector2(195, 40)
	await drag(top, top - Vector2(0, 120))
	await wait(0.8)
	var high := rows_high()
	var in_sight := (high - cloth()._head() - 8.0) / cloth().cell().y
	check(cloth().spread and absf(high - low - 120.0) < cloth().cell().y * 0.5 + 2.0, "pulled up, it stays near where it was left: %d and %d" % [low, high])
	check(absf(in_sight - roundf(in_sight)) < 0.02 and high < cloth().pull.full() - 20.0, "with whole rows in sight, and not all it could show: %.2f" % in_sight)
	await drag(Vector2(195, 790), Vector2(195, 600))
	await until(func() -> bool: return cloth().glide == 0.0, "it stops sliding")
	await wait(0.8)
	var slid := cloth().down / cloth().cell().y
	check(absf(slid - roundf(slid)) < 0.02, "no row is cut in half when it comes to rest: %.2f" % slid)
	check(cloth().down > 80.0 and absf(rows_high() - high) < 1.0, "the rows slide, and it stays as high: %d, %d and %d" % [cloth().down, rows_high(), high])
	cloth().down = cloth().widest_down()
	var last := cloth().middle_of(cloth().things.size() - 1).y
	check(last < 820.0 and last > cloth().position.y + 100.0, "the last of them can be reached: %d" % last)
	main.satchel._roll_up()
	await wait(0.6)
	await satchel()
	check(absf(rows_high() - high) < 2.0, "it opens as high as it was left")
	main.satchel._roll_up()
	await wait(0.6)
	main.satchel.open("cooking")
	await wait(0.8)
	check(not cloth().spread, "but not over the fire")
	main.satchel._roll_up()
	await wait(0.6)
	await satchel()
	await drag(Vector2(195, 640), Vector2(195, 800))
	await wait(0.8)
	check(cloth().open and rows_high() < high - 60.0, "rows at their beginning take it down with them: %d" % rows_high())
	main.satchel.open()
	cloth().begin(3)
	await wait(0.2)
	top = cloth().position + Vector2(195, 40)
	await drag(top, top + Vector2(0, 260))
	await wait(0.8)
	check(cloth().open and not cloth().spread, "pulled down it is one row again")
	top = cloth().position + Vector2(195, 40)
	await drag(top, top + Vector2(0, 160))
	await wait(0.5)
	check(not cloth().open, "and once more, it closes")
	await satchel()
	await tap_at(puller())
	await wait(0.8)
	check(cloth().pull.rise > 0.95, "the button takes it all the way up")
	await tap_at(Vector2(150, 150))
	await wait(0.5)
	check(not cloth().open, "a touch on the world closes it from there too")


## In the rows, a finger that rests on a thing gets it loose and can carry it home.
func case_a_thing_can_be_pulled_out_of_the_rows() -> void:
	await full()
	await satchel()
	await tap_at(puller())
	await wait(0.8)
	await shelf("stored")
	var at := cloth().middle_of(cloth().things.find_custom(func(t: Dictionary) -> bool: return t.id == "lantern"))
	touch(at, true)
	await wait(0.6)
	check(main.satchel.menu.is_on(), "what can be done with it is there")
	for i in 6:
		slide_to(at - Vector2(0, 12.0 * (i + 1)), at - Vector2(0, 12.0 * i))
		await process_frame
	check(main.hands.busy() and not cloth().open, "it is in the hand, and the tray is out of the way")
	touch(at - Vector2(0, 72), false)
	await wait(1.0)


## A touch brings up all that can be done with a thing.
func case_a_thing_offers_what_can_be_done_with_it() -> void:
	await calm([["fire_ring", 1, 1], ["table", 4, 4]])
	sim.state.bag.gifts = {"taro": 2}
	sim.state.kitchen.dishes = {"berry_jam": 1}
	await satchel()
	await choose("gift", "taro")
	check(says().begins_with("Give") and cloth().more.size() == 1 and cloth().more.has("details") and cloth().rows() == 1, "it can be given, in one row of buttons: %s %s" % [says(), cloth().more])
	check(main.satchel.tucked.has("cook") and main.satchel.tucked.has("table"), "cooking it and setting it on the table lie behind Details: %s" % main.satchel.tucked)
	var boxes: Array = cloth()._buttons().values()
	for i in boxes.size():
		check(Rect2(0, -300, 390, 300).encloses(boxes[i]) and boxes[i].size.y >= 44.0, "a button is on the screen: %s" % boxes[i])
		for j in i:
			check(not boxes[i].intersects(boxes[j]), "no button lies over another")
	await tap_at(cloth().position + cloth().more_box("details").get_center())
	await wait(0.8)
	await press(main.words.satchel.cook)
	await until(func() -> bool: return cloth().open and main.satchel.mode == "cooking", "they go to the fire", 20.0)
	check(main.cooking.pot == ["taro"], "and it is in the pot: %s" % [main.cooking.pot])
	main.satchel._roll_up()
	await wait(0.6)
	await satchel()
	await choose("dish", "berry_jam")
	check(says() == "Eat" and cloth().more.has("table"), "a dish is eaten or set out")
	await tap_at(cloth().position + cloth().more_box("table").get_center())
	await until(func() -> bool: return Kitchen.bowls(sim, "berry_jam") == 0, "it is set on the table", 20.0)
	var table: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "table")[0]
	check(Shelf.at(table, 0).get("id", "") == "berry_jam", "it stands there: %s" % [Shelf.at(table, 0)])


## What came in or went out last is together in one place, also the next day.
func case_what_came_last_is_together() -> void:
	await full()
	await satchel()
	check(not kinds().has("recent"), "nothing has come in yet")
	main.satchel._roll_up()
	await wait(0.6)
	sim.state.bag.gifts["banana"] = int(sim.state.bag.gifts.get("banana", 0)) + 2
	Recent.note(sim, "stored", "rug")
	Recent.note(sim, "seed", "pigface")
	await satchel()
	check(kinds()[1] == "recent", "three things came or went: %s" % [kinds()])
	await shelf("recent")
	check(cloth().things.map(func(t: Dictionary) -> String: return t.id) == ["banana", "pigface", "rug"], "the last of them first: %s" % [cloth().things.map(func(t: Dictionary) -> String: return t.id)])
	var again := SaveFile.decode(SaveFile.encode(sim.state))
	check(again.recent == sim.state.recent, "and it is saved")


## Cooking, sewing and filling a shelf have the same row of kinds as the satchel.
func case_a_job_has_the_same_kinds_along_its_top() -> void:
	await full()
	for id: String in Kitchen.dishes().keys().slice(0, 8):
		sim.state.kitchen.recipes_utc[id] = main.clock.now()
	main.satchel.open("cooking")
	await until(func() -> bool: return cloth().out > 0.95, "it is laid out", 5.0)
	check("gift" in kinds() and "recipe" in kinds(), "what was picked, and recipes: %s" % [kinds()])
	await shelf("recipe")
	check(cloth().things.all(func(t: Dictionary) -> bool: return t.kind in ["recipe", "new", "out"]), "only recipes, and the way to put the fire out")
	await shelf("gift")
	var at := cloth().things.find_custom(func(t: Dictionary) -> bool: return t.kind == "food")
	await tap_at(cloth().middle_of(at))
	await wait(0.3)
	check(main.cooking.pot.size() == 1, "and picking one puts it in the pot")
	main.satchel._roll_up()
	await wait(0.6)
	main.satchel.open("sewing")
	await until(func() -> bool: return cloth().out > 0.95, "the basket is laid out", 5.0)
	check("sew" in kinds() and "dye" in kinds(), "what to sew, and dyes: %s" % [kinds()])
	await shelf("dye")
	check(cloth().things.all(func(t: Dictionary) -> bool: return Shelves.of(t.kind) in ["", "dye"]), "only dyes")
