extends "res://tests/story_kit.gd"
## The side stories of Agnes, Maud and Wren (data/story/beside_4.json).
##   scripts/test.py story_beside_4      With a folder: a picture of each.


const SAND := "long_sand"


## Whoever is out on the beaches today is brought to where the player is.
func brings(who: String) -> void:
	Folk.of(sim).about["washing_cove"] = [who]
	main.shore.show_life(sim)
	await wait(1.0)
	check(main.shore.people.has(who), who + " is here")


func case_a_cutting_and_three_boots() -> void:
	await begins()
	check(Folk.may_come(sim, "gardener"), "she is about from the third part on")
	await brings("gardener")
	main.islanders.talk("gardener")
	await through()
	check(Folk.is_known(sim, "gardener"), "she has said hello")
	var it: Array = Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "own_cutting")
	check(it.size() == 1 and Patterns.knows(sim, "glasshouse") and Patterns.knows(sim, "large_glasshouse"), "what she needs is in the list, and can be made")
	check(main.story_play.talk("gardener", main.shore.people.gardener), "she has a cutting")
	await through()
	check(not StoryJobs.is_done(sim, "maud_cutting"), "and nowhere with glass to put it")
	sim.state.home.items.append({"id": "glasshouse", "uid": 91000, "tile": [3, 3], "turn": 0})
	check(main.story_play.waits("gardener"), "once there is, she waits with it")
	main.story_play.talk("gardener", main.shore.people.gardener)
	await through()
	await job("maud_cutting")
	check(int(sim.state.bag.seeds.get("white_boronia", 0)) >= 1, "it is handed over")
	sim.state.home.items.pop_back()
	Favours.finish(sim, "f_boots", main.clock.now())
	await starts("gardener", "maud_boots")
	await job("maud_boots")
	check(sim.stored_count("flower_boots") == 1, "three boots to take home")


## On Long Sand in the evening, with these chapters told already, each {"agnes:met": days ago}, and these jobs done.
func at_dusk(told: Array, jobs := [], choice := "", which := 5) -> void:
	await begins(func(state: Dictionary) -> void:
		state.crab.merge({"place": SAND, "next_place": "washing_cove"}, true)
		for id: String in told:
			var who := id.get_slice(":", 0)
			var hers: Dictionary = state.get_or_add("neighbours", {}).get_or_add(who, Named.NEW.duplicate(true))
			hers.told[id.get_slice(":", 1)] = main.clock.now() - 20.0 * 86400.0
		if choice != "":
			state.neighbours.doris.choice.agnes = choice
		for id: String in jobs:
			state.story.jobs[id] = {"n": StoryJobs.need(StoryJobs.by_id(id)), "asked": true}, which)
	main.light_override = "dusk"
	main._rested = "dusk"
	main._set_dark()
	await goes_to(SAND, Vector2i(9, 12))
	await wait(2.5)


const DORIS := ["doris:met", "doris:wants", "doris:hers"]


func tell(who: String, chapter: String, answer := "") -> void:
	await until(func() -> bool: return not main.close.is_on() and not main.story_play._busy, "nobody is talking", 20.0)
	check(main.neighbours.talk(who, main.story_play.node_of(who)), who + " can be talked to")
	await through(answer)
	await through()
	check(Named.is_told(sim, who, chapter), "%s has told %s" % [who, chapter])


func spots(id: String) -> void:
	for i in StoryJobs.by_id(id).spots.size():
		main.story_play._go_to(StoryJobs.by_id(id), i, area(SAND))
		var n := StoryJobs.count(sim, id)
		await until(func() -> bool: return StoryJobs.count(sim, id) > n, "%s %d" % [id, i], 30.0)
		await wait(0.4)


func case_sitting_with_her() -> void:
	await at_dusk(DORIS + ["agnes:met"])
	check(main.story_play.node_of("agnes") != null, "she comes up, because there is something to do")
	await picture("agnes_rock")
	check(Named.ready(sim, "agnes", main.clock.now()).is_empty(), "and has nothing to tell yet")
	await starts("agnes", "agnes_sat")
	await wait(3.5)
	await picture("agnes_sat")
	await job("agnes_sat")
	check(Named.ready(sim, "agnes", main.clock.now()).get("id", "") == "nest", "now she has")


func case_to_her_face() -> void:
	await at_dusk(DORIS + ["agnes:met", "agnes:nest", "doris:sorry"], ["agnes_sat"], "face")
	check(main.whereabouts.where_is("doris") == SAND, "she is on her way over")
	check(Named.ready(sim, "agnes", main.clock.now()).is_empty(), "and nothing has been said")
	await picture("doris_spade")
	await starts("doris", "doris_face")
	await job("doris_face")
	await until(func() -> bool: return main.story_play.node_of("doris").position.distance_to(main.story_play.node_of("agnes").position) < 2.6, "they are side by side", 30.0)
	await wait(1.5)
	await picture("doris_by_her")
	await tell("agnes", "enough")
	check(StoryJobs.is_open(sim, StoryJobs.by_id("agnes_line")), "there is a line in the sand")
	await wait(1.0)
	await picture("sand_line")
	await spots("agnes_line")
	await wait(8.0)
	await spots("agnes_sticks")
	check(StoryJobs.is_done(sim, "agnes_sticks"), "six sticks")


func case_the_good_rock() -> void:
	await at_dusk(DORIS + ["agnes:met", "agnes:nest", "doris:sorry"], ["agnes_sat"], "leave")
	check(main.whereabouts.where_is("doris") == SAND, "she has got as far as the top of the beach")
	await picture("doris_rock")
	await starts("doris", "doris_leave")
	await job("doris_leave")
	await tell("agnes", "enough")


const SO_FAR := DORIS + ["agnes:met", "agnes:nest", "doris:sorry", "agnes:enough", "sid:rude", "sid:row", "sid:stops"]
const DONE := ["agnes_sat", "doris_face", "agnes_line", "agnes_sticks"]


func case_the_ring_and_the_way_down() -> void:
	await at_dusk(SO_FAR, DONE, "face")
	await tell("agnes", "eggs")
	for i in 3:
		main.story_play._go_to(StoryJobs.by_id("agnes_ring"), 0, area(SAND))
		await until(func() -> bool: return StoryJobs.count(sim, "agnes_ring") > i, "sticks %d" % i, 30.0)
		await wait(0.5)
	await wait(6.0)
	await picture("agnes_ring")
	check(StoryJobs.is_open(sim, StoryJobs.by_id("sid_asked")), "and there is somebody to tell")
	await spots("agnes_path")
	await picture("way_down")
	check(Tides.fits(sim, "hatchlings") == false, "nobody finds them before their night")


func case_the_night() -> void:
	await at_dusk(SO_FAR + ["agnes:eggs"], DONE + ["agnes_ring"], "face")
	check(StrandNight.is_on(sim), "it is tonight")
	await tell("agnes", "night", "Go on")
	await until(func() -> bool: return not main.scene_view.is_on(), "it is over", 90.0)
	await wait(1.5)
	check(main.shore.extras.night.stage == 3, "and they are in the sea")
	check(StoryJobs.shown(sim, StoryJobs.by_id("agnes_ring"), 0) != "", "the ring stands until she goes")


func case_eleven_boats() -> void:
	await begins(func(state: Dictionary) -> void:
		state.people.boat_child = {"talks": 3}
		state.get_or_add("favours", {}).get_or_add("told", {})["r_maud"] = 5.0)
	await goes_to("washing_cove", Vector2i(6, 10))
	Folk.of(sim).about["washing_cove"] = ["boat_child", "gardener"]
	Passers.life(main.shore, sim)
	var boats: Elevenths = main.story_play.parts["beside_4"]._boats
	await wait(0.5)
	check(boats._boats.size() == 10, "ten in a row")
	await starts("boat_child", "boat_asks")
	await job("boat_asks")
	main.story_play._go_to(StoryJobs.by_id("boat_fold"), 0, main.shore)
	for n in 4:
		await until(func() -> bool: return is_instance_valid(boats._waits), "fold %d" % n, 15.0)
		await wait(1.5)
		await picture("boat_fold_%d" % n)
		await tap_at(main.view.unproject_position(boats._paper.global_position))
		await until(func() -> bool: return boats._folds == n + 1, "folded %d" % n, 4.0)
	await job("boat_fold")
	await wait(3.0)
	check(boats._boats.size() == 11, "eleven in a row")
	await starts("boat_child", "boat_name")
	await until(func() -> bool: return button(Elevenths.NAMES[1]) != null, "three names", 8.0)
	await press(Elevenths.NAMES[1])
	await job("boat_name")
	check(int(StoryJobs.of(sim, "boat_name").chose) == 1, "and it is kept")
	await starts("boat_child", "boat_send")
	await wait(14.0)
	await picture("boats_half")
	await until(func() -> bool: return is_instance_valid(boats._waits), "the last one waits", 40.0)
	await picture("boats_yours")
	boats.tap()
	await wait(4.5)
	await picture("boats_all")
	await job("boat_send")
	check(sim.by_dusk or sim.by_night, "it is evening")
	check(Favours.open_ids(sim).has("f_boats"), "and Wren would like to hear")
	main.ashore.walk_home()
	await until(func() -> bool: return main.shore == null and main.mode == main.Mode.HOME, "home", 40.0)
	await until(func() -> bool: return Tides.waiting(sim) == "paper_boats" or Deeds.met(sim, [{"tide": "paper_boats"}]), "they come past the same evening", 30.0)
	await picture("boats_past")


func case_sid_wherever() -> void:
	await begins(func(state: Dictionary) -> void:
		state.crab.place = "river_mouth"
		state.people.postie = {"talks": 3}
		var his: Dictionary = state.neighbours.get_or_add("sid", Named.NEW.duplicate(true))
		for id: String in ["met", "shrug", "stops", "back", "brother"]:
			his.told[id] = main.clock.now() - 20.0 * 86400.0)
	check(StoryJobs.with(sim, "postie", "long_sand").get("id") == "dot_sid", "Dot has had it nine years")
	StoryJobs.do(sim, "dot_sid", -1, main.clock.now())
	for id: String in ["sid_carry", "sid_towel"]:
		sim.state.story.jobs[id] = {"n": 1, "asked": true}
	main.whereabouts.begin()
	await wait(0.5)
	await until(func() -> bool: return main.shore.people.has("postie"), "Dot has come along", 10.0)
	await picture("sid_dot")
	check(main.story_play.talk("sid", main.story_play.node_of("sid")), "Sid is shown the envelope")
	await until(func() -> bool: return main.close.is_on() or main.hud.has_bubble(), "they talk", 6.0)
	await wait(1.5)
	await picture("sid_letter")
	await through()
	await job("sid_letter")
