extends "res://tests/faults.gd"
## Faults once found in resting and in the small quiet things to do, when something comes in between.


func pastime(id: String) -> Pastime:
	return main.pastimes.named(id)


## Down on the beach, and beside the smooth sand with the stick in hand.
func at_the_sand() -> void:
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "going ashore", 40.0)
	await wait(1.0)
	var sand := pastime("sand")
	var at := func() -> Vector2: return on_sand(Vector2(1.76, 2.3))
	await bring(at)
	await tap_at(at.call())
	await until(func() -> bool: return main.pastimes.now == sand, "sitting down at the sand", 40.0)
	await wait(4.0)


## Sits down on the ground here and waits until nothing moves but the view.
func rest_here() -> void:
	main.uses.sit_here(0.0)
	await until(func() -> bool: return main.quiet.resting(), "somebody rests", 120.0)


## Where on the screen a point of the drawing is.
func on_sand(p: Vector2) -> Vector2:
	var sand := pastime("sand")
	return on_screen(sand._sheets[sand._place].global_transform * sand._on_sand(p, 0.0))


# --- Cases ------------------------------------------------------------------------------------------------------------


## A call that came while a finger was on the sea let the wave up, and the whole drawing was gone.
func case_a_call_does_not_wash_the_drawing_away() -> void:
	await quiet_home()
	await at_the_sand()
	await drag(on_sand(Vector2(0.6, 1.0)), on_sand(Vector2(1.6, 1.6)))
	await wait(1.5)
	var sand := pastime("sand")
	check(sand.kept().lines.size() == 1, "a line is drawn")
	var sea := on_sand(Vector2(1.0, 2.85))
	touch(sea, true)
	await wait(0.2)
	check(sand._hold == "sea", "the finger is on the sea")
	take_fingers_away()
	await wait(5.0)
	check(sand.kept().lines.size() == 1, "and the drawing is still there")


## A call that came while a finger was on a thread between two stars took the thread away for good.
func case_a_call_does_not_unpick_the_stars() -> void:
	await quiet_home()
	main.light_override = "night"
	await wait(1.0)
	var stars := pastime("stars")
	stars.start()
	await wait(3.0)
	stars._look()
	var a := -1
	var b := -1
	for i in stars.dirs.size():
		for j in stars.dirs.size():
			var p: Vector2 = stars._seen[i]
			var q: Vector2 = stars._seen[j]
			if a < 0 and p != Vector2.INF and q != Vector2.INF and Rect2(60, 150, 270, 400).has_point(p) and Rect2(60, 150, 270, 400).has_point(q) and p.distance_to(q) > 110.0 and stars._star_at((p + q) * 0.5, 26.0) < 0:
				a = i
				b = j
	check(a >= 0, "two stars far enough apart")
	stars._join(a, b)
	await wait(1.0)
	stars._look()
	touch((stars._seen[a] + stars._seen[b]) * 0.5, true)
	await wait(0.1)
	check(not stars._on_thread.is_empty(), "the finger is on the thread")
	take_fingers_away()
	await wait(1.0)
	check(stars.lines.size() == 1, "and it is still there")


## A call that came while a finger was beside the cup tipped out whoever was in it.
func case_a_call_does_not_tip_the_cup() -> void:
	await quiet_home()
	var cup := pastime("cup")
	cup.kept().merge({"at": "stone", "scene": "shrimps", "told": true}, true)
	cup.begin()
	cup.start()
	await wait(4.0)
	check(cup.stage == cup.OPEN, "somebody is in the cup")
	touch(Vector2(30, 200), true)
	await wait(0.1)
	take_fingers_away()
	await wait(1.0)
	check(cup.stage == cup.OPEN, "and stays there")


## A home opened, or begun again, just after the first scarf was made had its crab looked at for a scarf it didn't have.
func case_a_scarf_is_not_tried_on_in_another_home() -> void:
	await quiet_home([["knitting_basket", 3, 3]])
	var knits := pastime("knitting")
	main.pastimes.use(thing("knitting_basket"))
	await until(func() -> bool: return main.pastimes.now == knits, "knitting", 30.0)
	await wait(1.0)
	touch(Vector2(60, 200), true)
	await until(func() -> bool: return knits.rows() >= 1, "a row is knitted", 60.0)
	touch(Vector2(60, 200), false)
	await quiet_home([["knitting_basket", 3, 3]])
	for i in 8:
		await wait(0.5)
		check(main.pastimes.now != knits, "nothing is tried on")
	check(not knits.kept().get("shown", false), "and the first scarf here will still be the first")


## A finger that was holding a thing while somebody sat down to mend lifted it out of a picture it was no longer in.
func case_a_thing_held_while_something_begins_stays_put() -> void:
	await quiet_home([["mending_tray", 3, 3], ["workbench", 1, 3]])
	main.pastimes.use(thing("mending_tray"))
	await until(func() -> bool: return main.person.position.distance_to(main.home.things[int(thing("workbench").uid)].position) < 2.0, "nearly there", 30.0)
	var at := on_screen(main.home.things[int(thing("workbench").uid)].global_position + Vector3(0, 0.25, 0))  # On it. Half a metre up is the middle of the bare square behind.
	touch(at, true)
	check(main.hands._press >= 0 and not main.pastimes.is_on(), "a finger is on the bench before anything begins")
	await wait(1.0)
	check(main.pastimes.is_on(), "then it begins")
	check(not (main.hands.busy() and main.pastimes.is_on()), "nothing is in the hand")
	touch(at, false)
	await wait(1.0)


## While the view rested on a plant or an animal that then grew or went, every frame was a script fault.
func case_what_is_looked_at_grows() -> void:
	await quiet_home([], [["taro", 4, 3, 1], ["taro", 1, 1, 1]])
	await rest_here()
	await wait(4.0)
	var view := {}
	for i in 40:
		view = main.quiet.views._thing()
		if not view.is_empty():
			break
	check(not view.is_empty(), "a plant to look at")
	main.quiet._show(view, true)
	await wait(1.0)
	for p: Dictionary in sim.state.home.plants:
		p.stage_ready_utc = main.clock.now()
	await until(func() -> bool: return int(sim.state.home.plants[0].stage) == 2, "it grows", 10.0)
	await wait(3.0)


## What was drawn at one beach was still in the sand there when another home was opened whose crab was out walking.
func case_a_drawing_does_not_stay_for_another_home() -> void:
	await quiet_home()
	await at_the_sand()
	await drag(on_sand(Vector2(0.6, 1.0)), on_sand(Vector2(1.6, 1.6)))
	await wait(1.5)
	var s := Homes.new_home(sim.content)
	var now := GameClock.time()
	s.crab.merge({"name": "Biscuit", "arrived_utc": now - 40.0 * 3600.0, "leaves_utc": now - 60.0, "walk_started_utc": now - 60.0, "rest_until_utc": now - 3600.0, "walks": 9}, true)
	s.steps_seen = Homes.seen_all(sim.content)
	s.last_seen_utc = now - 5.0
	await open_home(s)
	check(sim.is_walking(), "the crab is out walking")
	await wait(3.0)
	check(pastime("sand")._paints["long_sand"].get_shader_parameter("drawn") == 0.0, "the sand is smooth")


## Every one of them, left with a finger down by a day away, by another home and by starting again: nothing goes on.
func case_left_in_the_middle() -> void:
	for how in ["day", "home", "again"]:
		for which: String in ["cup", "mending", "stars", "knitting", "sand", "stones"]:
			await quiet_home([["mending_tray", 3, 3], ["knitting_basket", 1, 3], ["workbench", 2, 5]])
			var it := pastime(which)
			match which:
				"cup": it.start()
				"stars":
					main.light_override = "night"
					it.start()
				"mending": main.pastimes.use(thing("mending_tray"))
				"knitting": main.pastimes.use(thing("knitting_basket"))
				"sand": await at_the_sand()
				"stones":
					main.ashore.go_down()
					await until(func() -> bool: return main.mode == main.Mode.SHORE, "going ashore", 40.0)
					await wait(1.0)
					var heap: Vector3 = it.heap_at("long_sand")
					it.tap_ashore(on_screen(heap), Vector3.ZERO, Vector3.ZERO)
			await until(func() -> bool: return main.pastimes.now == it, which + " begins", 40.0)
			await wait(2.0)
			touch(Vector2(195, 500), true)
			await wait(0.3)
			slide_to(Vector2(200, 300), Vector2(195, 500))
			await wait(0.5)
			match how:
				"day":
					await put_away(30.0)
					main._tick_in = 0.0
					await wait(5.0)
				"home": await quiet_home()
				"again":
					main.start_again()
					sim = main.sim
			await wait(3.0)
			check(not main.pastimes.is_on() and main.hud.satchel != null and not main.hands.busy() and not main.travel.busy, "%s after %s: over" % [which, how])
			for line in odd() + ear.all():
				failures.append("%s after %s: %s" % [which, how, line])


## When a new visit began while somebody rested, the people on the shell never moved on or came to tea, and no cup turned up.
func case_a_new_visit_while_resting() -> void:
	for place in ["ground", "front", "shore", "crab"]:
		await quiet_home([["mending_tray", 3, 3], ["knitting_basket", 1, 3], ["fire_ring", 2, 4]], [["taro", 5, 5, 1]])
		match place:
			"front": main.travel.go()
			"shore":
				main.ashore.go_down()
				await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore", 40.0)
			"crab": main.set_mode(main.Mode.LOOKING)
			"ground":
				sim.switch(thing("fire_ring"))
				main.uses.sit_here(0.0)
		await until(func() -> bool: return main.quiet.resting(), place + ": somebody rests", 120.0)
		sim.state.visit.started_utc = main.clock.now() - 3.0 * 3600.0
		var visit := int(sim.state.visit.number)
		await until(func() -> bool: return int(sim.state.visit.number) > visit, place + ": a new visit", 300.0)
		await wait(5.0)
		check(main.quiet.resting(), place + ": still resting")
		check(int(Folk.of(sim).visit) == int(sim.state.visit.number), place + ": and for the people on the shell, too")
		await tap_at(Vector2(195, 600))
		await wait(1.0)
		for line in odd() + ear.all():
			failures.append("%s: %s" % [place, line])


## A call that came while a finger was on the end of the scarf took it off the crab, and one while a stone was held threw it.
func case_a_call_changes_nothing_by_itself() -> void:
	await quiet_home([["knitting_basket", 3, 3]])
	var knits := pastime("knitting")
	knits.kept().merge({"runs": [["ginger", 12]], "told": true, "shown": true}, true)
	knits.sit_down(thing("knitting_basket"))
	await until(func() -> bool: return main.pastimes.now == knits, "knitting", 30.0)
	await wait(4.0)
	touch(on_screen(knits._work.global_transform * KnittingModels.END_AT), true)
	await process_frame
	check(knits._began_on == "end", "the finger is on the end of the scarf")
	take_fingers_away()
	await wait(0.5)
	check(knits.worn(), "the crab still wears it")
	main.pastimes.leave()
	await quiet_home()
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "going ashore", 40.0)
	await wait(1.0)
	var stones := pastime("stones")
	stones.tap_ashore(on_screen(stones.heap_at("long_sand")), Vector3.ZERO, Vector3.ZERO)
	await until(func() -> bool: return main.pastimes.now == stones, "at the stones", 40.0)
	await wait(3.0)
	touch(Vector2(195, 500), true)
	await wait(0.4)
	take_fingers_away()
	await wait(1.0)
	check(stones._flying.is_empty() and stones._doing == "ready", "the stone is still in the hand")


## A star that was under the thumb when the morning came still shone as if it were held the next night, and every night after.
func case_a_star_is_let_go_in_the_morning() -> void:
	await quiet_home()
	main.light_override = "night"
	await wait(1.0)
	var stars := pastime("stars")
	stars.start()
	await wait(3.0)
	stars._look()
	for i in stars.dirs.size():
		if stars._seen[i] != Vector2.INF and Rect2(100, 200, 190, 300).has_point(stars._seen[i]):
			touch(stars._seen[i], true)
			break
	await wait(0.2)
	var held: int = stars._from
	check(held >= 0, "a star is held")
	main.light_override = "day"
	await wait(2.0)
	slide_to(Vector2(200, 300), Vector2(180, 300))
	await wait(0.5)
	touch(Vector2(200, 300), false)
	main.light_override = "night"
	await wait(5.0)
	check(stars._lit[held] < 0.1, "it shines like the others again, not %.1f" % stars._lit[held])


## Settings could not be reached from any of the small quiet things, though the touch for it was let through.
func case_settings_can_be_reached_from_a_small_quiet_thing() -> void:
	await quiet_home()
	main.light_override = "night"
	await wait(1.0)
	var stars := pastime("stars")
	stars.start()
	await wait(3.0)
	var cog: Control = main.hud.cog
	check(is_equal_approx(cog.self_modulate.a, Hud.COG_FAINT) and main.hud.cog_has(cog.get_global_rect().get_center()), "the cog is faintly there: %.2f" % cog.self_modulate.a)
	check(main.hud.satchel.modulate.a < 0.05 and not main.hud.note.visible, "and nothing else is")
	await tap_at(cog.get_global_rect().get_center())
	await wait(1.0)
	check(main.hud._sheet is SettingsFold and cog.self_modulate.a > 0.95, "one touch folds Settings out, and the cog is clear")
	await press("Sound: on")
	check(main.pastimes.now == stars and main.hud._sheet is SettingsFold, "a switch leaves the stars where they are")
	await tap_at(cog.get_global_rect().get_center())
	await wait(1.5)
	check(not main.hud.is_open() and main.pastimes.now == stars and cog.self_modulate.a < 0.5, "folded away, they are looking at the stars again")
	await tap_at(cog.get_global_rect().get_center())
	await wait(0.5)
	await press("More")
	await press("How you look")
	await wait(1.0)
	check(main.pastimes.now == null, "they get up to be looked at")
