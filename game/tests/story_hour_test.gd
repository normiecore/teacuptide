extends "res://tests/faults.gd"
## The first hour with the story switched on: past somebody who waves, a cup that doesn't fit, and a very small animal that is given
## something to drink from, a bed, and a corner of a blanket.
##   scripts/test.py story_hour      With a folder: a picture of each.


func _init() -> void:
	Story.switch(true)
	knows_them = false
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func case_the_list_is_sound() -> void:
	check(StoryJobs.fault(main.content) == "", "every job can be done: " + StoryJobs.fault(main.content))


func case_somebody_waves() -> void:
	await open_home()
	check(sim.state.crab.place == "washing_cove" and sim.seen(Story.NEW), "it begins beside the village")
	await until(func() -> bool: return main.scene_view.is_on(), "how it all began is shown before anybody wakes up", 10.0)
	check(main.scene_view.now.get("id") == "button", "and that is the small one in the pool")
	main.scene_view.skip()
	await until(func() -> bool: return not main.scene_view.is_on(), "which can be skipped", 10.0)
	check(main.mode == main.Mode.WAKING, "and then it is time to wake up")
	sim.state.crab.name = "Pebble"
	main._woken = true
	main._watered = true
	main.set_mode(main.Mode.HOME)
	main.story_play.parts[0].set_off()
	check(sim.is_walking() and sim.bound_for() == "long_sand", "and sets off for Long Sand once it has a name")
	check(main._approach == 0.0 and main.crab.global_position.distance_to(Island.crab_pose("washing_cove", "long_sand", 0.0)[0]) < 3.0, "from beside the village, where it is seen")
	main.nipper._rethink()
	check(main.nipper._all[0].id == "look", "first comes how to look round, not %s" % main.nipper._all[0].id)
	for what: String in ["water", "turned"]:
		sim.mark_seen(what)
	sim.state.crab.walk_started_utc -= 0.05 * CrabWalk.walk_seconds(sim)  # Walks go by the real clock.
	await until(func() -> bool: return sim.seen("story:waved"), "she calls", 20.0)
	check(main.scene_view.now.get("id") == "somebody_waves", "in a scene: %s" % main.scene_view.now.get("id"))
	main.scene_view.skip()
	await until(func() -> bool: return not main.scene_view.is_on(), "that can be skipped too", 10.0)
	await wait(0.3)
	check(main.arrange._away.get("kind") == "wave", "then there is a button to wave back with: %s" % [main.arrange._away.get("kind")])
	main.story_play.parts[0]._she_calls(false)  # Where the scene can't be shown, she calls out.
	await wait(2.2)
	await picture("hour_wave")
	check("Teacup" in main.hud.toast_text(), "by the name she has for it: " + main.hud.toast_text())
	await until(func() -> bool: return "Nell" in main.hud.toast_text() and "washing" in main.hud.toast_text(), "Nipper says who that is", 20.0)
	await picture("hour_who")
	main.nipper._rethink()
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "cup"), "the cup is among the next things to try")
	var cup: Pastime = main.pastimes.named("cup")
	cup.go_to()
	await wait(4.0)
	cup.goal = 1.0
	await wait(4.5)
	check(main.story_play.parts[0].holds_cup() and cup.low < 0.15, "the cup waits while the crab has a try")
	await picture("hour_cup")
	await until(func() -> bool: return sim.seen("story:cup_tried"), "it doesn't fit", 15.0)
	await until(func() -> bool: return "every cup" in main.hud.toast_text(), "and never has", 15.0)
	cup.goal = 1.0
	await until(func() -> bool: return cup.low > 0.9, "then it goes down as always", 15.0)
	cup.leave()
	await wait(1.0)


func case_ask_nipper() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.steps_seen = ["nipper", "met_crab", "water", "made", "planted", "shore", "turned", "packed", "unpacked", "went", "story:new", "story:waved", "story:cup_tried"]
		s.neighbours = {}
		s.story = {"began": {"0": 5.0}, "ended": {}})
	check(Story.part(sim) == 0 and not Story.has_ended(sim, 0), "a new home is in the first hour")
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "job_why_teacup"), "there is a question to ask")
	check(main.story_play.waits("nipper"), "and he has three dots")
	main.nipper.ask()
	await _through()
	check(StoryJobs.is_done(sim, "why_teacup") and not main.story_play.waits("nipper"), "he says so once")
	check(Story.task(sim).steps.any(func(s: Dictionary) -> bool: return s.done and "never known" in s.text), "and it is in the list: %s" % [Story.task(sim).steps])


func case_pocket() -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 1
		s.kin = {"mine": [], "next_uid": 1, "news": []}
		s.neighbours = {}
		s.steps_seen = ["nipper", "met_crab", "water", "made", "planted", "shore", "turned", "packed", "unpacked", "went", "story:new", "story:waved", "story:cup_tried"]
		s.story = {"began": {"0": 5.0}, "ended": {}}
		s.bag.gifts = {}
		s.bag.materials.fibre = 0)
	check(Story.part(sim) == 0, "still the first hour")
	await until(func() -> bool: return not main.kin.out.ones.is_empty(), "somebody very small is there, in the first visit", 120.0)
	var pocket: Node3D = main.kin.out.ones[0].node
	await wait(1.0)
	main.point_view_at(pocket) if main.has_method("point_view_at") else main.turn_towards(pocket.global_position, 0.3)
	main.kin._meet(main.kin.out.ones[0])
	await until(func() -> bool: return main.kin.out.ones[0].own.name == "Pocket", "it is called Pocket", 40.0)
	await wait(6.0)
	await picture("hour_pocket")
	check(pocket.holds_out == 1.0, "one paw is out")
	check(main.story_play.waits("little_one"), "and it wants something")
	main.story_play.talk("little_one", pocket)
	check(main.story_play.introduces.is_on(), "it is shown first, with its name")
	await wait(5.6)
	await picture("hour_met_pocket")
	await until(func() -> bool: return not main.story_play.introduces.is_on(), "and then it asks", 10.0)
	await _through()
	check(StoryJobs.of(sim, "pocket_drink").get("asked", false) and not StoryJobs.is_done(sim, "pocket_drink"), "there is nothing for it to drink from")
	check("coconut" in main.hud.toast_text(), "it is said what would do: " + main.hud.toast_text())
	check(StoryJobs.missing_at(sim, StoryJobs.IDEA + "pocket_drink") == "long_sand", "the list leads to where coconuts are")
	sim.state.bag.gifts.coconut = 2
	check(StoryJobs.missing_at(sim, StoryJobs.IDEA + "pocket_drink") == "", "and not once there is one")
	main.story_play.talk("little_one", pocket)
	await _through("Open it")
	await until(func() -> bool: return StoryJobs.is_done(sim, "pocket_drink"), "half a coconut does", 10.0)
	check(sim.state.bag.gifts.coconut == 1, "one is used")
	await _through()
	sim.state.bag.materials.fibre = 6
	main.story_play.talk("little_one", pocket)
	await _through("Make it")
	await until(func() -> bool: return StoryJobs.is_done(sim, "pocket_bed"), "a bed is made", 10.0)
	await _through()
	check(main.story_play.bed().x > -99 and sim.state.bag.materials.fibre == 2, "it lies in the garden")
	await wait(1.0)
	main.story_play.talk("little_one", pocket)
	await _through("Give it a corner")
	await until(func() -> bool: return StoryJobs.is_done(sim, "pocket_corner"), "it has something to hold", 10.0)
	await picture("hour_thanks")
	await _through()
	await wait(3.0)
	check(main.kin.out.ones[0].asleep, "and it sleeps")
	await picture("hour_asleep")
	check(not Story.task(sim).is_empty(), "the question is in the list")


## Whatever is being said is touched on, and this answer given when it comes.
func _through(answer := "") -> void:
	for i in 40:
		await wait(0.35)
		if answer != "" and button(answer) != null:
			await press(answer)
			return
		if main.hud.has_bubble():
			main.hud._outside.call()
		elif i > 3 and answer == "":
			return
	check(answer == "", "nobody offered: " + answer)
