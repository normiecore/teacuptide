extends "res://tests/faults.gd"
## Where the player is stands over the quest, always, and large for a moment as they arrive. If the next step is elsewhere the
## line says where. Its arrow opens the list: on the home's side at home, and elsewhere where it was left, with this place first.
##   scripts/test.py where


func note() -> GuideNote:
	return main.hud.note


func settled() -> void:
	main.arrivals.know_all()
	main.nipper._rethink()
	await until(func() -> bool: return not main.walker.is_walking() and not main.hud.is_open() and note().there >= 1.0 and main.hud._goal.modulate.a >= 1.0, "the line is there", 30.0)
	await wait(0.5)


func visited(s: Dictionary) -> void:
	for place: String in ["river_mouth", "washing_cove", "long_sand", "green_pool"]:
		s.places[place] = {"spots": [], "visits": 2, "refills_utc": 0.0}
	s.people["bartle"] = {"talks": 3}
	s.people["olive"] = {"talks": 2}


func case_the_place_is_always_named() -> void:
	await home_at("river_mouth", visited)
	await settled()
	check(note().shown.here == "Home, at River Mouth", "at home it says by which beach: %s" % note().shown.here)
	check(not main.hud.arrived.is_showing(), "nothing large as the game opens")
	await picture("home")
	await down()
	await until(func() -> bool: return main.hud.arrived.is_showing() and main.hud.arrived._clear > 0.9, "the name comes up large", 30.0)
	check(main.hud.arrived.says == "River Mouth", "and it is the beach: %s" % main.hud.arrived.says)
	await picture("arrived")
	await until(func() -> bool: return not main.hud.arrived.is_showing(), "and goes by itself", 30.0)
	await settled()
	check(note().shown.here == "River Mouth", "ashore it is the beach: %s" % note().shown.here)
	await picture("ashore")
	main.walker.go(main.hopes._tiles_of("green_pool"), false)
	await until(func() -> bool: return sim.walked_in == "green_pool" and main.hud.arrived.is_showing(), "further in it comes up again", 90.0)
	check(main.hud.arrived.says == "The Green Pool", "with that name: %s" % main.hud.arrived.says)
	await settled()
	check(note().shown.here == "The Green Pool", "and stays over the line: %s, %s, %s, %s" % [note().shown.here, main.nipper.where_now(), main.hud._goal_about, main.hud._goal_glow])


## A quest that goes on somewhere else says where, once.
func case_the_next_step_says_where() -> void:
	await home_at("washing_cove", visited)
	await settled()
	var row := {"key": "x", "text": "x", "head": "Bartle is out of plates", "next": "Next: take him one", "place": "River Mouth"}
	main.nipper._say_where(row)
	check(row.next == "Next: take him one, at River Mouth", "the step names it: %s" % row.next)
	row = {"key": "x", "text": "x", "head": "Nell has lost a sock", "next": "", "place": "The Green Pool"}
	main.nipper._say_where(row)
	check(row.where == "At the Green Pool", "and without a step it stands alone: %s" % row.where)
	row = {"key": "x", "text": "x", "head": "Something is up at River Mouth", "next": "", "place": "River Mouth"}
	main.nipper._say_where(row)
	check(row.where == "", "never twice")
	row = {"key": "x", "text": "x", "head": "Feed Pocket", "next": "", "place": main.words.mind.home}
	main.nipper._say_where(row)
	check(row.where == "", "and not for what is right here")


func case_the_arrow_opens_the_list() -> void:
	await home_at("river_mouth", visited)
	await settled()
	check(note().shown.list, "there is an arrow")
	main.hud.hush()
	main._tap(Vector2(note().covers().end.x - 14.0, note().middle().y))
	await wait(0.1)
	await wait(0.4)
	check(main.crabs.book is HopePage and main.hopes.page.side == Tasks.HOME, "at home it opens on what there is to do at home: %s %s %s %s" % [main.crabs.book, main.hopes.page, note().covers(), main.nipper.idea])
	await picture("list_home")
	main.crabs.close_book()
	await down()
	await wait(1.0)
	await settled()
	var strip := note().covers()
	main._tap(Vector2(strip.end.x - 14.0, note().middle().y))
	await wait(0.5)
	var page: HopePage = main.hopes.page
	check(main.crabs.book is HopePage and page.side == HopePage.STORY and page._begins() == "river_mouth", "ashore it opens on this place: %s %s" % [page.side, page._begins()])
	await picture("list_ashore")
	for b: Button in page.find_children("*", "Button", true, false):
		if b.get_meta("side", "") == Tasks.HOME:
			b.pressed.emit()
			break
	await wait(0.3)
	main.crabs.close_book()
	await settled()
	main.hopes.open_page()
	await wait(0.5)
	check(main.hopes.page.side == Tasks.HOME, "and after that where it was left")
	main.crabs.close_book()
	HopePage.left_on = HopePage.STORY


## Large words, small words, at the top and at the foot.
func case_it_fits() -> void:
	await home_at("sounding_caves", visited)
	await settled()
	for low: bool in [false, true]:
		for size: float in [Paper.SIZES[0], 1.0, Paper.SIZES[-1]]:
			main.sim.state.merge({"options": {}})
			sim.state.options.merge({"text": size, "quests_low": low}, true)
			main.apply_wishes()
			await wait(0.6)
			await settled()
			var box := note().covers()
			check(box.position.x >= 0.0 and box.end.x <= 390.0 and box.end.y <= 844.0 and not box.intersects(main.hud.cog.get_rect()), "low %s, words %s: %s" % [low, size, box])
			await picture("fits_%s_%s" % ["low" if low else "top", size])
	sim.state.options.merge({"text": 1.0, "quests_low": false}, true)
	main.apply_wishes()


## "Go back to" a place always says what for, also where only the string, the plug or the great shell is left (a tester, 29 December).
func case_going_back_says_why() -> void:
	await home_at("river_mouth", visited)
	sim.mark_seen("made")
	for place: String in ["long_sand", "grass_shoulder", "washing_cove", "river_mouth", "sounding_caves"]:
		sim.state.places[place] = {"spots": [], "visits": 2, "refills_utc": 0.0}
	var whole: Dictionary = sim.state.duplicate(true)
	var tried := 0
	for place: String in Guide.FINDS:
		sim.state.secrets.append_array(["s_teapot", "s_old_shell", "s_steps"])
		sim.state.choices.merge({"c_garden": "a", "c_boat": "a"}, true)
		for seen: String in ["shell_open", "old_house", "told:shell", "hut_open", "hut", "told:hut"]:
			sim.mark_seen(seen)
		sim.state.visit.number = 1
	for place: String in ["long_sand", "grass_shoulder", "washing_cove", "river_mouth", "sounding_caves"]:
		if not Guide.unfinished(sim, place):
			continue
		tried += 1
		var row: Dictionary = main.nipper._row({"id": "see_again", "at": "face", "have": 0, "need": 0, "words": {"place": place}, "to": place})
		print("  %s: %s, %s" % [place, row.head, row.next])
		check(row.next != "" and not row.head.begins_with("Go back"), "%s says what for: %s" % [place, row.head])
	check(tried >= 4, "%d places" % tried)
	sim.state.merge(whole, true)
