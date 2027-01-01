extends "res://tests/story_by_hand.gd"
## The first part of the main story, The teapot, played from the sand in the old fence to the rope up the hill, in one sitting.
##   scripts/test.py story_part_1      With a folder: a picture of each.


## A home whose first hour is over but for the way through to the dunes, on Long Sand.
func begins(ashore := true) -> void:
	var state: Dictionary = StoryPath.at_part(main.content, 1).state.duplicate(true)
	var now: float = main.clock.now()
	for id: String in state.story.jobs.keys():
		if id.begins_with("gap_"):
			state.story.jobs.erase(id)
	state.places = {"long_sand": {"spots": [], "visits": 1, "refills_utc": 0.0}}
	state.steps_seen.append_array(["shore", "story:nell_seen"])
	state.crab.merge({"place": "long_sand", "next_place": "washing_cove", "state": "resting", "walk_started_utc": null, "arrived_utc": now - 100.0, "leaves_utc": now + 40.0 * 3600.0}, true)
	state.crab.walks = 2
	state.crab.name = "Pebble"
	state.visit.number = 2
	state.last_seen_utc = now - 5.0
	state.bag.materials.merge({"driftwood": 30, "stone": 12, "fibre": 30}, true)
	await open_home(state)
	RenderingServer.render_loop_enabled = pictures == ""  # Opening needs it, and after that only the pictures do.
	main._approach = 0.0  # It has long walked in.
	main.ideas_on = false
	main.light_override = "day"
	await wait(0.5)
	if not ashore:
		main._woken = true
		main.set_mode(main.Mode.HOME)
		await wait(2.5)
		main.hud.close()
		return
	await down()
	sim.state.pack.merge({"driftwood": 30, "stone": 12, "fibre": 30}, true)
	await wait(1.0)


func case_the_teapot() -> void:
	await begins()
	check(Story.part(sim) == 1, "part 1 has begun")
	await goes_to("long_sand", Vector2i(7, 2))
	check(main.story_play.node_of("little_one") != null, "the smallest one sits by the fence")
	check(not area("dunes").can_walk(Vector2i(7, 15) + area("dunes")._origin), "sand fills the gap")
	for x: int in [0, 1, 2, 13, 14, 15]:
		check(not area("dunes").can_walk(Vector2i(x, 15) + area("dunes")._origin), "and nobody gets round it at %d" % x)
	await picture("teapot_gap")
	await does("gap_dig")
	await wait(1.0)
	await picture("teapot_gap_again")
	await does("gap_wall")
	await does("gap_clear")
	check(area("dunes").can_walk(Vector2i(7, 15) + area("dunes")._origin), "there is a way through")
	check(area("dunes").can_walk(Vector2i(1, 15) + area("dunes")._origin), "and the sand at its ends is gone")
	await picture("teapot_gap_open")
	await goes_to("dunes", Vector2i(7, 10))
	await picture("teapot_dunes")
	await does("pebbles")
	await does("grass")
	await picture("teapot_grass")
	await wait(3.0)
	await tells("marram", "met")
	await tells("nettle", "met")
	await asks("marram", "marram_hungry")
	await picture("teapot_marks")
	await does("supper_fire")
	await does("supper_table")
	await picture("teapot_table")
	sim.state.bag.gifts.coconut = 5
	await asks("marram", "supper")
	check(sim.state.bag.gifts.coconut == 2, "three of them are used")
	await picture("teapot_supper")
	main.story_play.talk("nettle", main.story_play.node_of("nettle"))
	await through("Go down")
	await wait(0.5)
	await picture("teapot_slide")
	await until(func() -> bool: return StoryJobs.is_done(sim, "slide"), "down on one's face", 15.0)
	await through()
	check(is_zero_approx(main.person.rotation.x), "and up again")
	# The hut, and what is in it.
	sim.mark_seen("told:hut")
	sim.state.secrets.append("s_teapot")
	sim.sim_changed() if sim.has_method("sim_changed") else null
	await goes_to("long_sand", Vector2i(7, 7))
	Named.do(sim, "marram", "saw", main.clock.now())
	main.whereabouts.begin()
	await wait(1.0)
	check(Quokkas.is_at_the_hut(sim), "Marram has come to look for them")
	await picture("teapot_marram_at_hut")
	await tells("marram", "ears")


const Quokkas := preload("res://world/neighbours/quokkas.gd")


## Out of the hut, with all of its pictures seen, and into what it remembers. Then the beach is there again.
func case_out_of_the_hut() -> void:
	await begins()
	var hut: RoomPastime = main.pastimes.named("hut")
	hut.enter(main.shore)
	await until(func() -> bool: return hut.on, "in the hut", 15.0)
	await wait(1.0)
	hut.kept().told = 3
	sim.state.secrets.append("s_teapot")
	hut.back()
	await until(func() -> bool: return main.scene_view.is_on(), "out of it, what it remembers is shown", 15.0)
	check(main.scene_view.now.get("id") == "teapot", "the teapot: %s" % main.scene_view.now.get("id"))
	await wait(2.0)
	main.scene_view.skip()
	await until(func() -> bool: return not main.scene_view.is_on(), "and it can be skipped", 10.0)
	await wait(1.0)
	check(main.view.shot == main.ashore.shot() and main.mode == main.Mode.SHORE, "the view is the beach's again: %s" % main.view.shot)
	check(main.view.global_position.distance_to(main.person.global_position) < 40.0, "and it looks at whoever came out")


func case_shown_to_the_crab() -> void:
	await begins(false)
	sim.state.secrets.append("s_teapot")
	sim.mark_seen("told:hut")
	main.view.set("turn", 0.4)
	check(main.story_play.would_show("s_teapot") and not main.story_play.would_show("s_hook"), "the teapot can be carried to its face, and nothing else")
	check(main.story_play.shows_crab(), "its face was touched, with the teapot there")
	await through("Show it")
	await until(func() -> bool: return main.crab.give > 0.9, "it puts a claw up", 20.0)
	await picture("teapot_claw_comes")
	await wait(2.0)
	await picture("teapot_claw")
	await until(func() -> bool: return StoryJobs.is_done(sim, "teapot_shown"), "it has seen it", 20.0)
	await through()
	check(not main.story_play.shows_crab(), "that is once")


func case_the_teapot_is_found() -> void:
	await begins()
	await goes_to("long_sand", Vector2i(7, 7))
	main.ashore._found("s_teapot", area("long_sand"))
	await wait(0.6)
	check("s_teapot" in sim.state.secrets and main.person._bowl != null, "it is held up to be seen")
	await picture("teapot_found")
	for i in 6:  # One line after another.
		if main.hud.is_open():
			main.hud._outside.call()
		await wait(0.5)
	check(main.person._bowl == null or main.person._bowl.is_queued_for_deletion(), "and put away")
	# What is done at home says so, from down here.
	var way: Dictionary = main.hopes._way_there("home", {})
	check(way.says == main.words.mind.from_home, "no made-up place: " + str(way))


func case_after_the_hooks() -> void:
	await begins()
	var now: float = main.clock.now()
	for id: String in ["gap_dig", "gap_wall", "gap_clear", "pebbles", "grass", "marram_hungry", "supper_fire", "supper_table", "supper", "supper_over", "slide", "teapot_shown", "hooks"]:
		sim.state.story.jobs[id] = {"n": StoryJobs.need(StoryJobs.by_id(id)), "left": true, "spots": range(StoryJobs.need(StoryJobs.by_id(id)))}
	sim.mark_seen("told:hut")
	sim.state.secrets.append("s_teapot")
	Named.do(sim, "marram", "way", now)
	Named.do(sim, "marram", "saw", now)
	for each: Array in [["marram", "met"], ["nettle", "met"], ["marram", "ears"], ["nettle", "joke"]]:
		for i in 4:
			if Named.is_told(sim, each[0], each[1]):
				break
			Named.tell(sim, each[0], now)
	await goes_to("dunes", Vector2i(8, 9))
	await wait(2.0)
	await tells("marram", "short")
	await asks("marram", "bowl_shown")
	check(Named.ready(sim, "nettle", now).get("id", "") == "hand", "then Nettle isn't joking: %s" % Named.ready(sim, "nettle", now).get("id", ""))
	await tells("nettle", "hand")
	await picture("teapot_posts")
	await does("rope_posts")
	await asks("nettle", "rope_up")
	await goes_to("dunes", Vector2i(9, 7))
	await picture("teapot_rope")
	await tells("nettle", "told_mum")
