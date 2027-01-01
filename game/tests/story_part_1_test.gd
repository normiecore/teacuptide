extends "res://tests/faults.gd"
## The first part of the main story, The teapot, played from the sand in the old fence to the rope up the hill, in one sitting.
##   scripts/test.py story_part_1      With a folder: a picture of each.

const StoryPath := preload("res://tests/story_path.gd")


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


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


func area(place: String) -> Shore:
	return main.shore.parts().filter(func(s: Shore) -> bool: return s.place == place)[0]


func goes_to(place: String, tile: Vector2i) -> void:
	main.walker.enter(tile + area(place)._origin, main.shore.at, main.shore.can_walk)
	await wait(0.6)


## Every spot of a job, on foot, with the button pressed where there is one.
func does(id: String) -> void:
	var job := StoryJobs.by_id(id)
	check(StoryJobs.is_open(sim, job), id + " can be done")
	for round in 8:
		if StoryJobs.is_done(sim, id):
			break
		var left := StoryJobs.left_in(sim, job)
		if left.is_empty():
			break
		var n := StoryJobs.count(sim, id)
		main.story_play._go_to(job, left[0], area(job.place))
		for i in 50:
			await wait(0.4)
			if StoryJobs.count(sim, id) > n:
				break
			var kind: String = job.get("button", "")
			if kind != "" and button_spot(kind) != Vector2.INF:
				await wait(0.4)
				if button_spot(kind) != Vector2.INF:
					await tap_at(button_spot(kind))
		check(StoryJobs.count(sim, id) == n + 1, "%s, spot %s: %s" % [id, job.spots[left[0]], main.hud.toast_text()])
		if StoryJobs.count(sim, id) == n:
			return
	await wait(0.8)


## Whatever is being said is touched on, and this answer given when it comes.
func through(answer := "") -> void:
	for i in 60:
		await wait(0.35)
		if answer != "" and button(answer) != null:
			await press(answer)
			return
		if main.hud.has_bubble():
			main.hud._outside.call()
		elif i > 4 and answer == "" and not main.close.is_on():
			return
	check(answer == "", "nobody offered: " + answer)


func asks(who: String, id: String) -> void:
	var job := StoryJobs.by_id(id)
	var node: Node3D = main.story_play.node_of(who)
	check(node != null, who + " is here")
	check(main.story_play.waits(who), who + " waits with " + id)
	if node == null:
		return
	check(main.story_play.talk(who, node), who + " has something for the story")
	await through(job.get("verb", ""))
	await until(func() -> bool: return StoryJobs.is_done(sim, id), id + " is done", 15.0)
	await through()


## A chapter of somebody's own, as it is told up close.
func tells(who: String, chapter: String) -> void:
	main.whereabouts.begin()
	await wait(1.0)
	var spots: NeighbourSpots = null
	for s: NeighbourSpots in main.whereabouts.spots.values():
		if s.has(who):
			spots = s
	check(spots != null, who + " is out")
	check(Named.ready(sim, who, main.clock.now()).get("id", "") == chapter, "%s has %s to tell, not %s" % [who, chapter, Named.ready(sim, who, main.clock.now()).get("id", "nothing")])
	if spots == null:
		return
	check(main.neighbours.talk(who, spots.ones[who].node), who + " can be talked to")
	for i in 80:
		if Named.is_told(sim, who, chapter) and not main.hud.is_open() and not main.close.is_on() and not main.scene_view.is_on():
			break
		await wait(0.35)
		if main.scene_view.is_on():  # Her words lead into one that takes the view.
			main.scene_view.skip()
		var first := buttons(main.hud).filter(func(b: Button) -> bool: return b.text in ["Yes", "All right", "Go on", "It can have two homes"])
		if not first.is_empty():
			await press(first[0].text)
		elif main.hud.has_bubble():
			await tap_at(Vector2(195, 780))
	check(Named.is_told(sim, who, chapter), "%s:%s has been told" % [who, chapter])
	await until(func() -> bool: return not main.close.is_on(), "the view is back", 20.0)


func case_the_teapot() -> void:
	await begins()
	check(Story.part(sim) == 1, "part 1 has begun")
	await goes_to("long_sand", Vector2i(7, 2))
	check(main.story_play.node_of("little_one") != null, "the smallest one sits by the fence")
	check(not area("dunes").can_walk(Vector2i(7, 15) + area("dunes")._origin), "sand fills the gap")
	await picture("teapot_gap")
	await does("gap_dig")
	await wait(1.0)
	await picture("teapot_gap_again")
	await does("gap_wall")
	await does("gap_clear")
	check(area("dunes").can_walk(Vector2i(7, 15) + area("dunes")._origin), "there is a way through")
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
	check(main.story_play.shows_crab(), "its face was touched, with the teapot there")
	await through("Show it")
	await until(func() -> bool: return main.crab.give > 0.9, "it puts a claw up", 20.0)
	await picture("teapot_claw_comes")
	await wait(2.0)
	await picture("teapot_claw")
	await until(func() -> bool: return StoryJobs.is_done(sim, "teapot_shown"), "it has seen it", 20.0)
	await through()
	check(not main.story_play.shows_crab(), "that is once")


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


## On a screen only the moments of a picture are drawn. It needs --fixed-fps.
func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true
	await super(what)
	RenderingServer.render_loop_enabled = false
