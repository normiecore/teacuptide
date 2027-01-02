extends "res://tests/evening_kit.gd"
## Music round the fire in the Middle: that every touch is in time, what goes round by itself, who comes, and what is kept.
##   godot --headless --path game -s res://tests/campfire_test.gd [-- FOLDER]


## Only what is kept is drawn. Everything here goes by the clock of the game, so nothing waits for a frame to be seen.
func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true
	await super(what)
	RenderingServer.render_loop_enabled = false


func fire() -> Pastime:
	return pastime("campfire")


func case_in_time() -> void:
	check(FireBand.slot_for(12.0) == 12 and FireBand.slot_for(12.3) == 12 and FireBand.slot_for(12.5) == 13, "a touch sounds now, or on the next slot")
	var played := [[32, 2, 0], [36, 3, 0], [38, 4, 0], [40, 0, 1]]
	var round_ := FireBand.round_of(played)
	check(round_.long == FireBand.BAR, "one bar goes round as one")
	check(FireBand.again(round_, 44, false).is_empty(), "not while the finger may come back")
	var heard := []
	for slot in range(50, 50 + FireBand.BAR):
		for n: Array in FireBand.again(round_, slot, false):
			heard.append([posmod(slot, 16), n[0], n[1]])
	check(heard.size() == 4 and [0, 2, 0] in heard and [8, 0, 1] in heard, "each note once, where it was: %s" % [heard])
	check(FireBand.again(round_, 48 + 16 * 40, false).is_empty() and not FireBand.again(round_, 48 + 16 * 40, true).is_empty(), "it stops after a while, but not for somebody who writes")
	check(FireBand.round_of(played.slice(0, 2)).is_empty(), "two notes don't go round")
	check(FireBand.round_of([[0, 1, 0], [20, 1, 0], [30, 1, 0]]).long == 32, "a longer one goes round as two bars")
	var tune := FireBand.tune_of(played)
	check(tune == [2, -1, 3, 4, -1, -1, -1, -1], "a tune is its notes, without the drum: %s" % [tune])
	check(FireBand.tune_of([[0, 0, 1], [1, 1, 1], [2, 0, 1]]).is_empty(), "a drum makes none")
	# Another phone's time.
	var shift: Variant = FireBand.shift_for(null, 5003, 20.4)
	check(posmod(shift, 4) == 0 and 5003 + shift > 20.4 and 5003 + shift < 26.0, "a friend's note comes soon, and where it was in the beat: %s" % shift)
	check(FireBand.shift_for(shift, 5007, 24.5) == shift, "and the next by the same")
	check(FireBand.shift_for(shift, 5007, 40.0) > shift, "a late one moves it by whole beats")
	for bad: Variant in [null, -1, 1e30, NAN, "x", [], {}, true, 99]:
		check(FireBand.heard({"n": bad, "b": 0, "t": 1}).is_empty() and FireBand.heard({"n": 0, "b": bad, "t": 1}).is_empty(), "%s is no note" % [bad])
	check(not FireBand.heard({"n": 1, "b": 1, "t": 1.0}).is_empty(), "a note is")


func case_who_comes() -> void:
	await quiet_home([], [], "long_sand")
	var now: float = main.clock.now()
	check(FireBand.company(sim, now) == ["tree_frog"], "with nobody met, only the frog: %s" % [FireBand.company(sim, now)])
	for a: Dictionary in FireBand.data.animals:
		check(Animal.exists(a.id), "there is a %s" % a.id)
		Wildlife.of(sim).met_utc[a.id] = now
		for slot in 16:
			for bar in 4:
				var does := FireBand.plays(a.id, bar, slot, [0, 1, 2, 3, 4, 5, 6, 7])
				check(does.is_empty() or main.sound.has(does.sound), "%s has that voice: %s" % [a.id, does])
	var all := FireBand.company(sim, now)
	check(all.size() == 5 and all[-1] == "lyrebird" and all[0] == "tree_frog", "five at most, and the lyrebird last: %s" % [all])
	for who: String in FireBand.data.islanders:
		sim.state.people[who] = {"talks": 2}
	check(FireBand.islander(sim, now) in FireBand.data.islanders, "somebody has time")
	# What is kept.
	check(FireBand.keep(sim, [2, -1, 3, 4, -1, -1, -1, -1], now), "a home without a tune hums this one")
	check(not FireBand.keep(sim, [5, -1, 3, 4, -1, -1, -1, -1], now), "one that has a tune keeps its own")
	check(HomeTune.notes(sim)[0] == 2 and FireBand.tunes(sim).size() == 2, "and has both")
	for i in 60:
		FireBand.keep(sim, [i % 8, i / 8, 3, 4, 1, 1, 1, 1], now)
	check(FireBand.tunes(sim).size() == FireBand.MOST_TUNES, "only so many")
	for bad: Variant in [null, 3, "x", {}, [3, null, {"notes": "x"}, {"notes": [1, 2, 3], "utc": "x"}]]:
		sim.state.quiet.campfire = {"tunes": bad, "had": bad}
		Mend.home(sim.state, sim.content, now)
		check(FireBand.tunes(sim).is_empty(), "%s is no list of tunes" % [bad])
		FireBand.take_out(sim, now)
		check(FireBand.keep(sim, [1, 2, 3, -1, -1, -1, -1, -1], now) or FireBand.tunes(sim).size() == 1, "and one can be kept after it")


func case_another_tune() -> void:
	await quiet_home([], [], "long_sand")
	var mine := [0, 1, 2, 3, -1, -1, -1, -1]
	var page := TunePage.new(mine.duplicate(), main.words.tune, Vector2.ZERO)
	root.add_child(page)
	page.size = Vector2(390, 844)
	check(page._at(page.button_box(2).get_center()) == "clear", "three buttons without any")
	page.others = [[2, 3, 4, 5, 4, 3, 2, 1], [7, 6, 5, 4, 3, 2, 1, 0]]
	page.put_by.connect(func(was: Array) -> void: FireBand.remember(sim, was, 1.0))
	for i in 3:
		check(page.button_box(i).end.x < page.button_box(i + 1).position.x and page.button_box(i + 1).end.x <= 390.0 - Tray.PAD + 0.5, "the four lie beside each other")
	check(page._at(page.button_box(3).get_center()) == "other", "and a fourth with some")
	page.press("other")
	check(page.notes == page.others[0] and FireBand.is_kept(sim, mine), "the first of them, and the player's own is put by")
	page.press("other")
	page.press("other")
	check(page.notes == mine, "round to their own again")
	page.press("undo")
	check(page.notes == page.others[1], "and each can be undone")
	page.queue_free()


func to_the_fire() -> void:
	await go_ashore()
	main.ashore.walk_on("middle")
	await until(func() -> bool: return sim.walked_in == "middle" and not main.walker.is_walking(), "they walk in to the Middle", 60.0)
	var part: Shore = fire()._part()
	check(part != null, "the Middle is there")
	if part == null:
		return
	main.walker.enter(part.spot("seat") + Vector2i(1, 2), main.shore.at, main.shore.can_walk)
	await wait(1.5)


func case_an_evening_alone() -> void:
	await quiet_home([], [], "long_sand")
	for a: Dictionary in FireBand.data.animals:
		Wildlife.of(sim).met_utc[a.id] = main.clock.now()
	for who: String in FireBand.data.islanders:
		sim.state.people[who] = {"talks": 2}
	main.light_override = "day"
	RenderingServer.render_loop_enabled = false
	await to_the_fire()
	if fire()._part() == null:
		return
	check(not main.shore.can_walk(Vector2i(7, 8) + fire()._part()._origin), "nobody walks through the fire")
	await picture("day")
	fire().go_to()
	await until(func() -> bool: return fire().on, "they sit down", 30.0)
	check(main.light_now() == "night", "and it is evening")
	await wait(3.5)
	await picture("marimba")
	for i in 9:
		fire()._strike([2, 3, 4, 3, 1, 2, 3, 2, 0][i])
		await wait(0.34)
	await wait(0.3)
	await picture("played")
	check(fire()._played.size() == 9, "nine notes")
	await until(func() -> bool: return fire().bars >= 9, "it goes round by itself", 60.0)
	check(fire()._animals.size() == 5, "five animals came: %d" % fire()._animals.size())
	await until(func() -> bool: return fire()._somebody.get("sits", false), "somebody sits down too", 30.0)
	await wait(3.0)
	await picture("company")
	RenderingServer.render_loop_enabled = true
	await wait(0.3)
	print("draws %d, triangles %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	check(fire().next_step().get("say", "") == fire().words.take, "what is in the coals is done")
	fire().next_step().do.call()
	check(sim.state.kitchen.recipes_utc.has("coal_parcels"), "and a recipe with it")
	check(Outings.times(sim, "campfire") == 1, "it counts as having been")
	await wait(0.8)
	check(fire().next_step().get("say", "") == fire().words.keep, "the tune can be kept: %s" % [fire().next_step()])
	fire().next_step().do.call()
	check(FireBand.tunes(sim).size() == 1, "it is")
	for which in ["drum", "harp"]:
		fire().also().do.call()
		await wait(1.0)
		for i in 4:
			fire()._strike(i % FireBand.NOTES[fire().plays])
			await wait(0.2)
		await picture(which)
	fire().back()
	await wait(1.0)
	check(main.mode == main.Mode.SHORE and main.person.visible and main.light_now() == "day", "up again, by day")
	await until(func() -> bool: return not is_instance_valid(fire()._root), "and the fire goes out", 20.0)
	await picture("after")
