extends "res://tests/faults.gd"
## Nothing that was begun goes on in a home, a place or a moment it does not belong to.
##   scripts/test.py faults_awaits


## A small garden with nothing in it but these things, as [id, tile], where every hint has been seen and the crab stays all day.
func garden(things: Array) -> Dictionary:
	var made := Sim.new(sim.content, 7)
	var now := GameClock.time()
	made.start_new(now - 3.0 * 86400.0)
	var s := made.state
	s.crab.name = "Biscuit"
	s.steps_seen = Homes.seen_all(sim.content)
	s.visit = {"started_utc": now, "number": 9, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.home.items = []
	s.home.plants = []
	for t: Array in things:
		s.bag.stored_items.append({"id": t[0], "from_place": "long_sand", "skin": null})
		if made.place_stored(t[0], t[1], 0, now - 86400.0).is_empty():
			check(false, "no room for " + t[0])
	s.crab.merge({"arrived_utc": now - 14400.0, "leaves_utc": now + 72000.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.last_seen_utc = now
	return s


func at(id: String) -> Vector2:
	return on_screen(main.home.things[int(thing(id).uid)].global_position + Vector3(0, 0.3, 0))


## Coming back after hours away used to forget that someone was indoors without letting them out, so nobody was there to be seen.
func case_away_while_indoors() -> void:
	for ends: String in ["a day away", "starting again"]:
		await open_home(garden([["hut", Vector2i(0, 1)]]))
		main.stories.go_in(thing("hut"))
		await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "going into the hut")
		await wait(1.0)
		if ends == "a day away":
			await put_away(24.0)
		else:
			main.start_again()
		await wait(1.0)
		check(not main.rooms.on() and main.person.visible and main.home.visible, "after %s the person is there to be seen" % ends)


## A trip cut short used to go on moving the crab, which then stood far off at the shore with the player at home on its back.
func case_away_on_the_way_ashore() -> void:
	for gone: float in [1.0, 2.2]:
		await open_home(garden([]))
		main.ashore.go_down()
		await wait(gone)
		await put_away(24.0)
		await wait(4.0)
		check(main.mode == main.Mode.HOME and main.ashore.near == 0.0 and main.ashore._down == 0.0 and main.crab.offer == 0.0,
				"put away %s s into the trip, the crab is where it rests: near %s, claw %s %s" % [gone, main.ashore.near, main.ashore._down, main.crab.offer])


## Through a door just as the giant crab held out its claw to lift them up, it was left holding it out for the whole visit.
func case_through_a_door_as_it_holds_out_its_claw() -> void:
	await open_home(garden([["hut", Vector2i(0, 1)]]))
	sim.state.bond = {"days": 12, "last": -1, "sum": Bond._sum(sim), "left_utc": GameClock.time()}
	main.bond.scratched()
	await wait(0.9)
	main.set_mode(main.Mode.MOVING)  # The page turns for a door.
	await wait(0.6)
	check(main.crab.offer > 0.9, "the claw is out: %s" % main.crab.offer)
	main.set_mode(main.Mode.HOME)
	await wait(1.5)
	check(main.crab.offer == 0.0 and not main.hud.is_open(), "it is down again: %s" % main.crab.offer)


## Going back down the moment you were up, or up the moment you were down, had the last trip pulling the crab the other way.
func case_down_again_at_once() -> void:
	await open_home(garden([]))
	for i in 2:
		main.ashore.go_down()
		var last := 0.0
		while main.mode == main.Mode.MOVING:
			await process_frame
			check(main.ashore.near > last - 0.05 or i == 0, "on the way in the crab never goes back: %s after %s" % [main.ashore.near, last])
			last = main.ashore.near
			if failures.size() > 3:
				return
		main.ashore.go_up()
		await until(func() -> bool: return main.ashore.riding, "stepping onto the claw", 30.0)
		check(main.ashore.near > 0.99, "it is close in to be climbed: %s" % main.ashore.near)
		await until(func() -> bool: return main.mode == main.Mode.HOME, "coming up", 30.0)


## The crab went on making up its mind after the player had gone, and could walk off with a home that had only just begun.
func case_leaving_while_it_makes_up_its_mind() -> void:
	for into: float in [1.0, 3.2, 4.3]:
		await open_home(garden([]))
		main.travel.go()
		await until(func() -> bool: return main.travel.seated, "sitting between its eyes")
		sim.state.steps_seen.erase("nudged")  # The first time it is shown somewhere, it always goes.
		main.travel._show(main.travel.ring()[0])
		await wait(into)
		main.start_again()
		await wait(4.0)
		check(main.person.action == "lie" and main.mode == main.Mode.WAKING, "%s s in, a new home begins with someone asleep: \"%s\"" % [into, main.person.action])
		check(not sim.is_walking(), "%s s in, and with the crab at rest" % into)


## The view went on closing in on a small crab at the beach after the player had been brought home, and stayed there.
func case_away_while_looking_closely() -> void:
	await open_home(garden([]))
	await go_ashore()
	main.crabs._meet()
	await wait(0.4)
	await put_away(24.0)
	await wait(3.0)
	check(main.view.zoom == 1.0 and main.view.slide == Vector3.ZERO, "the view is back in the middle: zoom %s, slide %s" % [main.view.zoom, main.view.slide])


## Touched in the moment it was falling, a thing never landed: it stayed pale and in the air, and was never put together.
func case_touched_as_it_falls() -> void:
	for id: String in ["bench", "pigface"]:
		await open_home(garden([]))
		sim.state.bag.materials = {"driftwood": 9, "stone": 9, "fibre": 9}
		sim.state.bag.seeds = {"pigface": 2}
		if not await pick_from_cloth("made" if id == "bench" else "seed", id):
			return
		await carry(main.hands.finger, Vector2(180, 470))
		touch(Vector2(180, 470), false)
		await process_frame
		await tap_at(at(id))
		await wait(0.5)
		var uid := int(thing(id).uid)
		check(main.chores.has(uid), "the %s is put together, or planted, once it is down" % id)
		await until(func() -> bool: return not main.chores.has(uid), "the %s is finished" % id)
		await wait(1.0)
		check(main.home.falling.is_empty() and main.home.things[uid].position.is_equal_approx(main.home.rest_of(thing(id)).origin), "the %s stands where it was put" % id)


## A whale going over used to close whatever was being read, such as the only telling of what had just been found.
func case_whale_while_reading() -> void:
	await open_home(garden([]))
	main._start_whale()
	await wait(9.0)
	main.stories._told("s_doorway")
	await wait(4.0)
	check(main._whale_t > 11.0 and main.hud.is_open(), "what was found is still there to be read")
	await end_talk("the story of the doorstep")
	check(main.view.shot == "whale", "and then there is time to look up")


## The same with the Build tray out: the view flew up from under a finger that was drawing.
func case_whale_while_building() -> void:
	await open_home(garden([]))
	main.build.open()
	check(main.build.on, "the tray is out")
	main._start_whale()
	await wait(13.0)
	check(main._whale_t > 11.0 and main.build.on and main.view.shot != "whale", "the view stays with what is being built")
	main.build.close()
	await wait(0.3)
	check(main.view.shot == "whale", "and then there is time to look up")
	main._end_whale()
	main.set_mode(main.Mode.HOME)


## The same, over the page of a small crab being given a name, closed the names and left that page open but out of sight. The
## satchel and Settings were gone until the game was started again.
func case_whale_while_naming_a_small_crab() -> void:
	var home := movers()
	for c: Dictionary in home.crabs.mine:
		c.merge({"ready_utc": null, "for_uid": -1}, true)
	await open_home(home)
	main._start_whale()
	await wait(9.0)
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(1)
	await press("Change its name")
	await wait(4.0)
	check(main._whale_t > 11.0 and button("You choose") != null, "the names are still there")
	await press("You choose")
	await press("Back")
	await press("Close")
	await wait(0.5)
	check(sim.crabs.by_uid(1).name != "" and not main.hud.is_open(), "it has a name, and the book closes")


## The garden with two small crabs in it who are about to move house, all in one line.
func movers() -> Dictionary:
	var now := GameClock.time()
	var made := Sim.new(sim.content, 7)
	made.resume(garden([["shell_ridged", Vector2i(3, 3)]]), now)
	for i in 2:
		made.crabs.data.mine.append({"uid": 1 + i, "kind": made.crabs.kinds.keys()[i], "glaze": 0, "name": "", "met_utc": now - 500000.0, "met_at": "long_sand",
			"age": ["grown", "little"][i], "shell": "", "shared": 90, "last_day": "", "extra_day": "", "out": true, "ready_utc": now - 5.0, "for_uid": int(made.state.home.items[0].uid)})
		made.crabs._stamp(made.crabs.data.mine[i])
	made.crabs.data.next_uid = 3
	made.crabs.data.nook_given = true
	return made.state


func have_moved() -> bool:
	return sim.crabs.data.mine.map(func(c: Dictionary) -> String: return c.age) == ["grand", "grown"] and main.crabs.at_home \
			and main.crabs.at_home.pals.all(func(p: SmallCrabs.Pal) -> bool: return not p.held and not p.whole.bare and p.whole.visible)


## Lifting the shell they were lining up for froze the picture, or left them and the view standing there for good.
func case_lifting_the_shell_they_line_up_for() -> void:
	for early: bool in [true, false]:
		await open_home(movers())
		if early:  # The finger is on it already when they begin.
			main.crabs._calm = 5.0
			main.crabs._tick = 0.1
		else:
			await until(func() -> bool: return main.crabs.busy(), "the line forms")
			await wait(0.2)
		touch(at("shell_ridged"), true)
		await wait(0.5)
		check(main.crabs.busy() and not main.hands.busy(), "the shell stays where it is while they line up")
		await carry(at("shell_ridged"), Vector2(200, 400))
		touch(Vector2(200, 400), false)
		await until(func() -> bool: return not main.crabs.busy(), "everyone has moved", 30.0)
		check(have_moved(), "each is in its new shell")


## One that sat on another's shell as they lined up was put back up there all the while, and let go in the middle of it.
func case_up_on_a_shell_as_they_move_house() -> void:
	await open_home(movers())
	var pals: Array = main.crabs.at_home.pals
	main.crabs.at_home.climb_on(pals[1], pals[0], 20.0)
	await wait(0.2)
	main.crabs.move_house(int(thing("shell_ridged").uid))
	await wait(1.2)
	check(main.crabs.busy() and pals[1].rides == null and pals[1].hop.is_empty() and pals[1].held, "it gets down and stands in line")
	await until(func() -> bool: return not main.crabs.busy(), "everyone has moved", 30.0)
	check(have_moved(), "each is in its new shell")


## Going ashore while they were moving house left them standing in a line at home, some without a shell, for as long as the game was open.
func case_ashore_while_they_move_house() -> void:
	for into: float in [0.8, 2.6]:
		await open_home(movers())
		await until(func() -> bool: return main.crabs.busy(), "the line forms")
		await wait(into)
		main.ashore.go_down()
		await until(func() -> bool: return main.mode == main.Mode.SHORE, "going ashore", 30.0)
		main.ashore.go_up()
		await until(func() -> bool: return main.mode == main.Mode.HOME, "coming home", 30.0)
		await until(have_moved, "%s s in, all have moved and go about as before" % into, 40.0)


## Sitting down straight after picking something left the person standing on the seat.
func case_sitting_down_after_picking() -> void:
	await open_home(garden([["bench", Vector2i(3, 3)]]))
	var plant := sim._add_plant("pigface", Vector2i(3, 5), "long_sand", GameClock.time() - 90000.0)
	plant.stage = int(sim.content.rules.growth_stages)
	plant.stage_ready_utc = null
	plant.gift_ready_utc = GameClock.time() - 10.0
	main.home.refresh()
	main.walker.enter(Vector2i(3, 4), main.home.tile_middle, main.open_at_home)
	await wait(0.3)
	main.chores.tend(plant, "pick")
	await wait(0.1)
	await tap_at(at("bench"))
	await wait(2.0)
	check(int(sim.state.bag.gifts.get("pigface", 0)) > 0, "it is picked")
	check(main.walker._seated and main.person.action == "sit", "they are sitting: %s \"%s\"" % [main.walker._seated, main.person.action])


## A whale, another crab far out and Nipper's words about them went on into a home that had only just begun.
func case_nothing_follows_into_a_new_home() -> void:
	await open_home(garden([]))
	main._start_whale()
	for id: String in ["other_shell", "answering_lights", "cave_song"]:
		main.stories.sight(id)
	await wait(6.0)
	main.start_again()
	await wait(0.5)
	check(not main._whale.visible and not main.stories.is_showing() and main.stories.sea_glow == Vector3.ZERO, "nothing is going over or by")
	await wait(12.0)
	check(main.nipper._queue.is_empty() and main.hud.toast_text() == "", "and nobody speaks of it: %s \"%s\"" % [main.nipper._queue, main.hud.toast_text()])


## If anything was open two seconds after an old home was, Nipper gave up on coming to live in it.
func case_nipper_comes_when_there_is_time() -> void:
	var before := garden([])
	before.steps_seen.erase("nipper")
	await open_home(before)
	main.open_settings()
	await wait(4.0)
	check(not sim.seen("nipper") and main.hud.is_open(), "he waits while Settings is open")
	main.hud.close()
	await until(func() -> bool: return sim.seen("nipper") and main.nipper.body.visible, "he comes once it is closed")
	await end_talk("what he has to say")


## A second peg touched straight after the first was forgotten, and the first was done instead.
func case_one_peg_after_another() -> void:
	await open_home(garden([["washing_line", Vector2i(2, 3)]]))
	var line := thing("washing_line")
	sim.state.wardrobe.items = Wardrobe.items(sim).filter(func(i: Dictionary) -> bool: return i.at == "worn")  # Or it asks which.
	var peg := func(i: int) -> Vector2: return on_screen(main.home.things[int(line.uid)].global_transform * (ObjectModels.peg(i) - Vector3(0, 0.32, 0)))
	main.walker.enter(Vector2i(3, 4), main.home.tile_middle, main.open_at_home)
	await wait(0.3)
	main.uses.touch(line, peg.call(0))
	await wait(0.2)
	main.uses.touch(line, peg.call(1))
	await wait(2.0)
	check(Wardrobe.on_line(sim, int(line.uid)).keys() == [1], "it hangs from the peg touched last: %s" % [Wardrobe.on_line(sim, int(line.uid)).keys()])


## Ringing the right stone twice slid the slab further than it goes.
func case_ringing_the_right_stone_twice() -> void:
	var there := garden([])
	there.crab.place = "sounding_caves"
	there.crab.next_place = sim.content.neighbours("sounding_caves")[0]
	await open_home(there)
	await go_ashore()
	check(main.shore.extras.slab.position.is_equal_approx(Headland.slab_at(main.shore, false)), "the slab is shut")
	main.stories.go_to(Headland.HUM)
	await until(func() -> bool: return main.person.action == "pat", "ringing the stone")
	await wait(0.6)
	main.stories.go_to(Headland.HUM)
	await wait(4.0)
	check("s_marks" in sim.state.secrets and main.shore.extras.slab.position.is_equal_approx(Headland.slab_at(main.shore, true)), "the slab stands open: %s" % main.shore.extras.slab.position)
	await end_talk("the story of the marks")


## On a beach with somebody waiting in a shell, crouched down to it, so many seconds in.
func meeting(into: float) -> void:
	await open_home(garden([]))
	await go_ashore()
	main.crabs._meet()
	await wait(into)


## Two touches before the next picture was drawn both counted, on a sheet that had already been answered.
func case_two_touches_on_one_answer() -> void:
	await meeting(0.0)
	await until(func() -> bool: return main.hud.is_open(), "it comes out")
	await wait(0.4)
	var on := button("Bring it home").get_global_rect().get_center()
	for i in 2:
		touch(on, true)
		touch(on, false)
	await wait(1.0)
	check(sim.crabs.mine().size() == 1 and not main.crabs.busy(), "it comes home once")


## Turning for home while a small crab was coming out left its question open at home, where bringing it home did nothing.
func case_turning_for_home_while_one_comes_out() -> void:
	await meeting(0.5)
	main.hud.labels_on = true
	await wait(0.5)
	await tap_at(main.hud.way_home.get_global_rect().get_center())
	await until(func() -> bool: return main.hud.is_open(), "it comes out")
	check(main.mode == main.Mode.SHORE, "they are still on the beach")
	await press("Bring it home")
	main.hud.labels_on = false
	check(sim.crabs.mine().size() == 1, "it can be brought home")


## What the hands were doing in the last home was finished in the new one, which then began with a find of its own and its plant watered.
func case_nothing_is_finished_in_a_new_home() -> void:
	for what: String in ["watering", "picking", "digging", "eating", "cooking"]:
		await open_home(garden([["fire_ring", Vector2i(1, 1)]]))
		var plant := sim._add_plant("pigface", Vector2i(3, 2), "long_sand", GameClock.time())
		main.home.refresh()
		sim.state.bag.gifts = {"ginger": 3, "taro": 3}
		match what:
			"watering": main._water(plant)
			"picking":
				plant.merge({"stage": int(sim.content.rules.growth_stages), "stage_ready_utc": null, "gift_ready_utc": GameClock.time() - 9.0}, true)
				main._pick(plant)
			"digging": main.stories._brush()
			"eating":
				sim.state.kitchen.dishes[Kitchen.dishes().keys()[0]] = 1
				main.cooking._tuck_in(Kitchen.dishes().keys()[0])
			"cooking":
				main.cooking._fire = int(thing("fire_ring").uid)
				main.cooking.pot.assign(["ginger", "taro"])
				main.cooking.start()
		await wait(0.2)
		main.start_again()
		await wait(4.2)
		var s := sim.state
		check(s.steps_seen.all(func(step: String) -> bool: return step in [Story.NEW, "story:opening"]) and s.secrets.is_empty() and s.bag.gifts.is_empty() and not main.cooking.busy() and not Kitchen.is_fed(sim, main.clock.now()),
				"after %s, the new home is new: %s %s %s" % [what, s.steps_seen, s.secrets, s.bag.gifts])
		check(not main.hud.is_open() and main.hud.toast_text() in ["", main.words.hints.wake], "after %s, it begins without a word: %s" % [what, main.hud.toast_text()])


## A new home opened on wherever the view of the last one had been turned and slid to, with nobody in the picture.
func case_a_new_home_is_seen_from_its_own_side() -> void:
	await open_home(garden([]))
	await two_fingers(Vector2(150, 300), Vector2(230, 300), Vector2(150, 600), Vector2(230, 600))
	await drag(Vector2(60, 400), Vector2(340, 400))
	check(main.view.slide.length() > 2.0, "the view can be slid away")
	main.start_again()
	await wait(1.0)
	check(main.view.slide == Vector3.ZERO and main.view.turn == 0.0 and main.view.zoom == 1.0, "the view is on whoever is asleep there: %s %s" % [main.view.slide, main.view.turn])


## With something else putting itself together, whoever was on the way to a seat sat down on it while it was in the hand, and stayed in the air.
func case_lifting_the_seat_they_are_walking_to() -> void:
	await open_home(garden([["bench", Vector2i(0, 1)], ["table", Vector2i(5, 5)]]))
	main.walker.enter(Vector2i(4, 4), main.home.tile_middle, main.open_at_home)
	main.chores.build(thing("table"))
	await wait(1.2)
	main.uses.touch(thing("bench"), at("bench"))
	await wait(0.4)
	var from := at("bench")
	touch(from, true)
	await until(func() -> bool: return main.hands.busy(), "lifting the bench")
	check(main.chores.busy(), "while the table is still being put together")
	await carry(from, from + Vector2(90, 0))
	await wait(3.0)
	touch(from + Vector2(90, 0), false)
	await wait(1.0)
	check(not main.walker._seated and main.person.position.y == main.home.tile_middle(main.walker.tile).y, "they stand on the ground: %s" % main.person.position)


## "Back to the crab" was a name pinned to the giant crab. As the view turned it slid down the side of the screen, and touches
## meant for the sand under it sent the player home.
func case_the_way_home_keeps_its_place() -> void:
	await open_home(garden([]))
	await go_ashore()
	main.hud.labels_on = true
	await wait(0.5)
	var way: WayHome = main.hud.way_home
	check(way.visible and not way.covers().intersects(main.hud.cog.get_global_rect()), "it is there, clear of Settings")
	var first := way.covers()
	for i in 8:
		main.view.spin(Vector2(90, 0))
		await wait(0.4)
		check(way.covers() == first, "it is where it was after turn %d: %s and %s" % [i + 1, way.covers(), first])
		for y: float in [330.0, 420.0, 510.0]:
			for x: float in [24.0, 366.0]:
				check(not way.has(Vector2(x, y)) and main.hud.label_at(Vector2(x, y)) == "", "nothing lies at %s to be touched by mistake" % Vector2(x, y))
	for over: Vector2 in [Vector2(first.position.x - 12.0, first.get_center().y), Vector2(first.get_center().x, first.end.y + 12.0)]:
		check(not way.has(over), "a touch beside it at %s is not on it" % over)
	main.view.recentre()
	await wait(1.0)
	await tap_at(first.get_center())
	await until(func() -> bool: return main.mode == main.Mode.HOME, "it leads home", 60.0)
	await wait(0.5)
	check(not way.visible, "and is gone up there")
	main.hud.labels_on = false


## Names were switched on to know what things are, and the crab's and "Go ashore" then lay across every view of the sea.
func case_names_leave_the_view_from_home_alone() -> void:
	await open_home(Homes.full(sim.content))
	main.hud.labels_on = true
	for i in 12:
		main.view.spin(Vector2(70, 0))
		await wait(0.5)
		for text: String in ["Go ashore", main.crab_name()]:
			check(not main.hud.label_rect(text).has_area(), "\"%s\" is not across the view after turn %d" % [text, i + 1])
		check(main.hud.label_rect("Satchel").has_area() and main.hud.label_rect("Build").has_area(), "the two buttons still have their names")
	main.hud.labels_on = false


## Until they have been down once, "Go ashore" shows the way. It may lie over the garden, where a touch is for the garden.
func case_names_over_the_garden_lead_nowhere() -> void:
	var s := Homes.full(sim.content)
	s.steps_seen.erase("shore")
	await open_home(s)
	main.hud.labels_on = true
	var over := 0
	for i in 12:
		main.view.spin(Vector2(70, 0))
		await wait(0.5)
		var on: Vector2 = main.hud.label_rect("Go ashore").get_center()
		if not main.hud.label_rect("Go ashore").has_area() or main.home.tile_under(main.view.project_ray_origin(on), main.view.project_ray_normal(on)) == null:
			continue
		if main.hands.thing_at(on).get("id", "") in ["hut", "cottage"]:
			continue  # That leads in through its door, as it should.
		over += 1
		await tap_at(on)
		await wait(0.3)
		check(main.mode == main.Mode.HOME and not main.travel.busy, "a touch on the garden through \"Go ashore\" stays at home")
	check(over > 0, "a name did lie over the garden")
	main.hud.labels_on = false
