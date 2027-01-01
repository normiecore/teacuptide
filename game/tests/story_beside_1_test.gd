extends "res://tests/story_part_1_test.gd"
## Mr Dace's and Fitch's story, played from the rod that has never been wet to two chairs in ink.
##   scripts/test.py story_beside_1      With a folder: a picture of each.

const DACE := "holiday"
const FITCH := "mapmaker"


func on_the_deck(older := {}) -> void:
	var state: Dictionary = StoryPath.at_part(main.content, 2).state.duplicate(true)
	var now: float = main.clock.now()
	state.places = {"long_sand": {"spots": [], "visits": 6, "refills_utc": now + 9000.0}, "grass_shoulder": {"spots": [], "visits": 2, "refills_utc": now + 9000.0}}
	state.crab.merge({"place": "long_sand", "next_place": "grass_shoulder", "state": "resting", "walk_started_utc": null, "arrived_utc": now - 100.0, "leaves_utc": now + 40.0 * 3600.0}, true)
	state.crab.name = "Pebble"
	state.visit.number = 9
	state.last_seen_utc = now - 5.0
	state.deck = {"up": true, "given": Deck.COST.duplicate()}
	state.steps_seen.append("deck_up")
	state.people = {DACE: {"talks": 3, "gifts": 0}, FITCH: {"talks": 3, "gifts": 0}}
	state.merge(older, true)
	await open_home(state)
	main._approach = 0.0
	main.ideas_on = false
	main.light_override = "day"
	for id: String in ["f_deck"]:
		Favours.of(sim).done[id] = now - 9000.0
	for id: String in ["m_wrong_way", "m_fitch_asked", "m_fitch_top"]:
		Favours.tell(sim, id, now - 9000.0)
	await down()
	for i in 10:  # A part that has begun may take the view first.
		if main.scene_view.is_on():
			main.scene_view.skip()
		await wait(0.2)
	await until(func() -> bool: return not main.scene_view.is_on(), "the view is the player's", 10.0)
	await sees()


## The far end, with the two of them drawn as they are now.
func sees(tile := Vector2i(25, 12)) -> void:
	main.shore.show_life(sim)
	main.walker.enter(tile, main.shore.at, main.shore.can_walk)
	main.view.recentre()
	main.hud.hush()
	await wait(2.0)


func he() -> PersonModel:
	return main.shore.people.get(DACE)


## The same from as near as a player can come.
func up_close(name: String, from := Vector2i(26, 13), turn := 0.0) -> void:
	if pictures == "":
		return
	var stood: Vector2i = main.walker.tile
	main.walker.enter(from, main.shore.at, main.shore.can_walk)
	var was: Array = [main.view.zoom, main.view.turn]
	main.view.zoom = main.view.limits()[0]
	main.view.turn = turn
	await wait(1.5)
	await picture(name)
	main.view.zoom = was[0]
	main.view.turn = was[1]
	main.walker.enter(stood, main.shore.at, main.shore.can_walk)
	await wait(0.5)


func own() -> Node:
	return main.story_play.parts["beside_1"]


## The button of this sort, pressed when it comes, for as long as `done` isn't so.
func presses(kind: String, done: Callable, what: String, most := 40.0) -> void:
	for i in int(most / 0.3):
		if done.call():
			return
		if button_spot(kind) != Vector2.INF:
			await wait(0.3)
			if button_spot(kind) != Vector2.INF:
				await tap_at(button_spot(kind))
		await wait(0.3)
	check(done.call(), what)


func takes_on(who: String, id: String) -> void:
	var job := StoryJobs.by_id(id)
	var node: Node3D = main.story_play.node_of(who)
	check(node != null, who + " is here for " + id)
	check(node != null and main.story_play.talk(who, node), who + " has " + id)
	await through(job.get("verb", ""))


func hears(who: String, id: String) -> void:
	main.hud.close()
	await until(func() -> bool: return not main.close.is_on(), "free for " + id, 10.0)
	if Favours.is_told(sim, id):
		return
	check(main.shore.people.has(who), who + " is here for " + id)
	var what := Folk.next(sim, who)
	check(what.get("id", "") == id, "%s has %s to say, not %s" % [who, id, what])
	main.islanders.talk(who)
	for i in 60:
		await wait(0.3)
		if Favours.is_told(sim, id):
			break
		var answers := buttons(main.hud).filter(func(b: Button) -> bool: return b.text in ["There's no ferry here"])
		if not answers.is_empty():
			await press(answers[0].text)
		elif main.hud.has_bubble():
			main.hud._outside.call()
	check(Favours.is_told(sim, id), id + " is told")
	await through()


func case_the_rod_and_the_tape() -> void:
	await on_the_deck()
	check(is_instance_valid(he()) and he().action == "sit", "he sits on his deck")
	check(main.shore.people.has(FITCH), "and the other one is somewhere near")
	await picture("chairs_start")

	# The rod.
	await takes_on(DACE, "chairs_rod")
	await until(func() -> bool: return is_instance_valid(own()._float), "the rod is out", 15.0)
	await until(func() -> bool: return own()._hooked, "somebody bites", 30.0)
	await picture("chairs_rod")
	main.view.turn = 2.0  # Looking the other way, the button is by the player.
	await until(func() -> bool: return button_spot("take") != Vector2.INF, "it can be had from any side", 8.0)
	main.view.turn = 0.0
	for n in 3:
		if n < 2:
			await presses("take", func() -> bool: return is_instance_valid(own()._catch) and StoryJobs.count(sim, "chairs_rod") == n, "drawn in: %d" % n)
		else:
			await presses("take", func() -> bool: return is_instance_valid(own()._catch), "drawn in: %d" % n)
		await wait(1.4)
		await picture("chairs_catch_%d" % n)
		await through()
		await until(func() -> bool: return StoryJobs.count(sim, "chairs_rod") == n + 1, "and that was number %d" % (n + 1), 15.0)
	check(StoryJobs.is_done(sim, "chairs_rod"), "three times")
	await through()

	# The tape.
	await takes_on(FITCH, "chairs_tape_ask")
	await through()
	await sees(Vector2i(20, 11))
	check(is_instance_valid(own()._tape), "the tape is in the player's hand")
	await picture("chairs_tape")
	await up_close("chairs_tape_near", Vector2i(14, 11))
	await does("chairs_tape")
	await wait(1.0)
	await picture("chairs_tape_last")
	await wait(8.0)
	await hears(FITCH, "m_chairs_point")
	await hears(FITCH, "m_chairs_ask")
	await hears(DACE, "m_page_four")


func case_page_four() -> void:
	await on_the_deck()
	var now: float = main.clock.now()
	for id: String in ["m_chairs_point", "m_chairs_ask", "m_page_four"]:
		Favours.tell(sim, id, now)
	for id: String in ["chairs_rod", "chairs_tape_ask", "chairs_tape"]:
		for i in StoryJobs.need(StoryJobs.by_id(id)):
			StoryJobs.do(sim, id, i if StoryJobs.by_id(id).has("spots") else -1, now)
	await sees()

	# Page four.
	await sees(Vector2i(24, 12))
	await picture("chairs_paper")
	await up_close("chairs_paper_near", Vector2i(28, 13))
	var page := StoryJobs.by_id("chairs_page")
	check(StoryJobs.is_open(sim, page), "the paper lies there")
	main.story_play._go_to(page, 0, main.shore)
	await until(func() -> bool: return main.hud.is_open(), "it can be read", 15.0)
	await wait(0.5)
	await picture("chairs_page_four")
	for i in 20:
		if not main.hud.is_open():
			break
		await tap_at(Vector2(195, 760))
		await wait(0.4)
	await until(func() -> bool: return StoryJobs.is_done(sim, "chairs_page"), "and has been", 10.0)
	await hears(DACE, "m_chair")

	# The bottle.
	await takes_on(DACE, "chairs_post")
	await until(func() -> bool: return is_instance_valid(own()._bottle) and own()._bottle.visible, "it flies", 15.0)
	await wait(0.4)
	await picture("chairs_throw")
	await presses("take", func() -> bool: return StoryJobs.is_done(sim, "chairs_post"), "the third time it goes", 60.0)
	await through()

	# The chair.
	await takes_on(DACE, "chairs_turn")
	await until(func() -> bool: return StoryJobs.is_done(sim, "chairs_turn"), "turned", 10.0)
	await wait(1.0)
	await picture("chairs_turned")
	await through()
	check(Favours.is_told(sim, "m_real_holiday"), "and he says so")
	check(absf(angle_difference(he().rotation.y, -0.25)) < 0.1, "he looks at the sea")
	await sees()
	check(absf(angle_difference(he().rotation.y, -0.25)) < 0.1, "and goes on doing so")
	await hears(FITCH, "m_chairs_turned")


func case_two_chairs() -> void:
	await on_the_deck()
	var now: float = main.clock.now()
	for id: String in ["m_chairs_point", "m_chairs_ask", "m_page_four", "m_chair", "m_real_holiday", "m_chairs_turned"]:
		Favours.tell(sim, id, now)
	for id: String in ["chairs_rod", "chairs_tape_ask", "chairs_tape", "chairs_page", "chairs_post", "chairs_turn"]:
		for i in StoryJobs.need(StoryJobs.by_id(id)):
			StoryJobs.do(sim, id, i if StoryJobs.by_id(id).has("spots") else -1, now)
	await sees()

	# The seat.
	sim.state.bag.stored_items = [{"id": "log_stool", "skin": null}, {"id": "rocking_chair", "skin": null}].filter(func(i: Dictionary) -> bool: return Chairs.fits(sim.content, i.id))
	check(not sim.state.bag.stored_items.is_empty(), "a seat to leave")
	var had: int = sim.state.bag.stored_items.size()
	await takes_on(DACE, "chairs_seat")
	await wait(0.6)
	if had > 1:
		await press(Sayings.capital(sim.content.name_of(sim.state.bag.stored_items[0].id)))
	await until(func() -> bool: return button_spot("put") != Vector2.INF, "where to", 10.0)
	await tap_at(button_spot("put"))
	await wait(1.0)
	await picture("chairs_seat_where")
	await presses("keep", func() -> bool: return StoryJobs.is_done(sim, "chairs_seat"), "left there", 10.0)
	check(sim.state.bag.stored_items.size() == had - 1, "it is out of the satchel")
	var first := Chairs.seat_at(sim)
	await through()
	check(not Favours.is_told(sim, "m_chairs_two") and Chairs.seat_at(sim) == first, "nothing moves while somebody looks")
	await sees(Vector2i(12, 10))
	await wait(1.2)
	check(Chairs.seat_at(sim).distance_to(Chairs.BESIDE) < first.distance_to(Chairs.BESIDE), "a hand nearer")
	await sees()
	await picture("chairs_nearer")
	await up_close("chairs_nearer_near")
	await hears(DACE, "m_chairs_two")
	await sees()
	await picture("chairs_taken")
	await up_close("chairs_taken_near")
	check(not main.shore.people.has(FITCH), "and the other is up on the hill")
	check(FITCH in Folk.guests_at(sim, "grass_shoulder"), "where he can be found")
	Favours.tell(sim, "m_chairs_hill", main.clock.now())

	# The pen.
	await sees()
	check(main.shore.people.has(FITCH) and main.shore.people[FITCH].action == "sit", "both of them sit")
	await picture("chairs_two")
	await up_close("chairs_two_near", Vector2i(28, 13))
	await takes_on(FITCH, "chairs_ink")
	await until(func() -> bool: return main.hud._page is InkPage, "the map lies there", 10.0)
	var ink: InkPage = main.hud._page
	await wait(0.5)
	var lines := ink.points()
	for l in lines.size():
		touch(lines[l][0], true)
		for i in range(1, lines[l].size(), 3):
			slide_to(lines[l][i], lines[l][i - 1])
			await process_frame
		slide_to(lines[l][-1], lines[l][-2])
		if l == 3:
			await picture("chairs_ink_half")
		touch(lines[l][-1], false)
	check(not is_instance_valid(ink) or ink.inked == 1.0, "all of it in ink")
	await picture("chairs_ink")
	await until(func() -> bool: return StoryJobs.is_done(sim, "chairs_ink"), "and dry", 8.0)
	await through()
	check(Favours.is_told(sim, "m_chairs_ink"), "that is the end of it")

	# And an evening with them.
	main.light_override = "dusk"
	await sees(Vector2i(25, 11))
	await wait(1.0)
	check(is_instance_valid(own()._lamp), "a lantern on the deck")
	own().tap(Vector2.ZERO)
	await until(func() -> bool: return main.walker.is_seated(), "there is room for a third", 20.0)
	await wait(1.5)
	await picture("chairs_evening")
	await picture("chairs_evening_2")


## Walking off in the middle loses nothing.
func case_left_in_the_middle() -> void:
	await on_the_deck()
	await takes_on(DACE, "chairs_rod")
	await presses("take", func() -> bool: return is_instance_valid(own()._catch), "one")
	await wait(1.5)
	await through()
	await until(func() -> bool: return StoryJobs.count(sim, "chairs_rod") == 1, "counted", 10.0)
	main.walker.go([Vector2i(20, 11)] as Array[Vector2i], false)
	await until(func() -> bool: return not main.story_play._busy, "given up", 10.0)
	await wait(0.3)
	check(StoryJobs.count(sim, "chairs_rod") == 1 and not is_instance_valid(own()._float), "what was caught counts, and the rod is away")


## A home that had all of this behind it.
func case_an_older_home() -> void:
	await on_the_deck()
	for id: String in ["m_chair", "m_real_holiday", "m_chairs_turned", "m_chairs_two"]:
		Favours.tell(sim, id, main.clock.now() - 9000.0)
	check(StoryJobs.is_done(sim, "chairs_rod") and StoryJobs.is_done(sim, "chairs_seat"), "nothing is asked again")
	check(FITCH in Folk.guests_at(sim, "grass_shoulder"), "he waits on the hill")
	await sees()


# Only the ways of playing are taken over from the other test, not what it plays.
func case_the_teapot() -> void: pass
func case_shown_to_the_crab() -> void: pass
func case_after_the_hooks() -> void: pass
