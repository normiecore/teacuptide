extends "res://tests/faults.gd"
## Pim, Bo, Dilly and Tuck stand where the player puts them, and Nipper lives at home once the first hour is over.
##   scripts/test.py company_kept


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


## Some weeks in, with the four at home, all of them met, and the first hour over or not.
func with_the_four(hour_over := true) -> void:
	await quiet_home([], [["pigface", 1, 3, 3]], "long_sand")
	var now: float = main.clock.now()
	sim.state.creatures[Residents.CRABLETS] = {"step": "settled", "since_utc": now - 90000.0, "home_uid": null}
	for id: String in Residents.LINE:
		sim.state.neighbours[id] = Named.NEW.duplicate(true)
		sim.state.neighbours[id].told.met = now - 80000.0
	sim.state.story = {"began": {"0": 0.0}, "ended": {"0": 0.0} if hour_over else {}}
	if hour_over:
		sim.mark_seen("story:waved")
		sim.state.secrets.append("s_teapot")
	main.home.refresh()
	await close_and_open()
	await until(func() -> bool: return main.home.crablets() != null and not main.home.crablets().is_marching(), "the four stand still", 40.0)
	main.hud.hush()


func pim() -> Vector2:
	return on_screen(main.home.crablets().one("pim").global_position + Vector3(0, 0.2, 0))


func case_the_four_stand_where_they_are_put() -> void:
	await with_the_four()
	var line: Crablets = main.home.crablets()
	var was := line.middle
	await bring(pim, Vector2(195, 430))
	var from := pim()
	touch(from, true)
	await wait(1.0)
	check(line.held and main.hands.busy(), "resting a finger on one lifts all four")
	var to := Vector2i(4, 5) if was != Vector2i(4, 5) else Vector2i(3, 5)
	var at: Vector2 = on_screen(main.home.to_global(main.home.tile_middle(to))) + Vector2(0, Hands.ABOVE * 0.8)
	await carry(from, at)
	await picture("in_the_hand")
	touch(at, false)
	await wait(1.2)
	var stands: Variant = Residents.stands(sim)
	check(not line.held and stands != null and stands != was and line.middle == stands, "they stand where they were let go: %s, was %s, wanted %s" % [stands, was, to])
	check(line.position.distance_to(main.home.tile_middle(line.middle)) < 0.05, "on the ground there")
	await picture("put_down")
	line._next = 0.0
	await wait(2.0)
	check(not line.is_marching() and line.middle == stands, "and march nowhere by themselves")
	line.settle(was)
	line._next = 0.0
	await until(func() -> bool: return line.middle == stands and not line.is_marching(), "led away by a scene, they go back", 40.0)
	await close_and_open()
	check(main.home.crablets().middle == stands, "and are there the next time: %s" % main.home.crablets().middle)


func case_a_short_touch_still_talks_and_a_lost_finger_changes_nothing() -> void:
	await with_the_four()
	var line: Crablets = main.home.crablets()
	var was := line.middle
	await bring(pim, Vector2(195, 430))
	touch(pim(), true)
	await wait(1.0)
	check(line.held, "lifted")
	await take_fingers_away()
	await wait(1.0)
	check(not line.held and line.middle == was and Residents.stands(sim) == null, "a call puts them back")
	await tap_at(pim())
	await until(func() -> bool: return main.close.is_on(), "a touch talks", 20.0)


## A tile that makes no sense is dropped, and the rest of the home stays.
func case_a_damaged_place_is_mended() -> void:
	await with_the_four()
	for bad: Variant in ["here", [1], [null, 2], {"x": 1}]:
		var state: Dictionary = sim.state.duplicate(true)
		state.creatures.crablets.stands = bad
		Mend.home(state, main.content, main.clock.now())
		check(state.creatures.has("crablets") and not state.creatures.crablets.has("stands"), "%s is dropped" % [bad])


func case_nipper_walks_along_in_the_first_hour() -> void:
	await with_the_four(false)
	check(not main.nipper.stays_home(), "the first hour is not over")
	await down()
	await wait(3.0)
	check(main.nipper.is_here() and main.nipper.body.get_parent() == main.shore, "he comes along to the beach")


func case_nipper_stays_home_after_it() -> void:
	await with_the_four()
	var nipper: Nipper = main.nipper
	await wait(1.0)
	check(nipper.stays_home() and is_equal_approx(nipper.body.scale.x, Nipper.SMALLER) or nipper.body.scale.x < 1.0, "he is smaller: %s" % nipper.body.scale.x)
	var stood := nipper._tile
	main.walker.go([Vector2i(1, 1) if stood != Vector2i(1, 1) else Vector2i(5, 1)] as Array[Vector2i], false, func() -> void: pass)
	await wait(4.0)
	check(Vector2(nipper._tile - main.walker.tile).length() > 2.0 or nipper._tile == stood or nipper.life.is_away(), "he doesn't trot after the player")
	await picture("home")
	await down()
	await wait(3.0)
	check(not nipper.is_here() and nipper.body.get_parent() == main.home and nipper.tiles().is_empty(), "on a beach he isn't there")
	check(not nipper.idea.is_empty() and main.hud.goal_text() != "" or main.arrivals.holds(nipper.idea, nipper.key_now()), "the line at the top goes on without him: %s" % [nipper.idea.get("id")])
	nipper.later_here("Just passing the time.")
	check(not nipper.has_something_to_say(), "and nobody chats")
	# The story has a line for him.
	main.story_play.say_all(["nipper: That's you. I'd know it anywhere."])
	await until(func() -> bool: return nipper.is_here() and main.hud.toast_text() != "", "he comes for the story", 20.0)
	await wait(0.8)
	await picture("for_the_story")
	check(nipper.body.get_parent() == main.shore, "and stands there to say it")
	await until(func() -> bool: return not nipper.is_here(), "and goes again", 60.0)
	# Somebody is stuck.
	nipper._told = 1
	nipper._queue.clear()
	nipper._own.clear()
	nipper._looked_in = 0
	nipper._still = Nipper.PUZZLED[0] + 1.0
	await until(func() -> bool:
		main.travel.untouched = 5.0
		return nipper.is_here(), "he comes to somebody who is stuck", 40.0)
	nipper._still = 0.0
	await until(func() -> bool: return not nipper.is_here(), "and goes once they get on", 60.0)
	main.ashore.go_up()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "home again", 60.0)
	await wait(1.0)
	check(nipper.is_here() and nipper.body.get_parent() == main.home and nipper._on_foot(), "where he is")
	var was := nipper._time
	nipper.ask()
	await wait(0.4)
	check(main.hud.toast_text() != "" or main.close.is_on() or main.hud.is_open(), "touched, he speaks: %s" % (nipper._time - was))
