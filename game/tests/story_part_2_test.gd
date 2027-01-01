extends "res://tests/story_by_hand.gd"
## The second part of the main story, The bath, played from Nell's towel to the side that the neighbours lift.
##   scripts/test.py story_part_2      With a folder: a picture of each.

const JOBS := ["towel", "eleventh", "bartle_cases", "list_held", "towels_off", "towels_in", "towels_back", "since", "one_further", "list_round", "list_far", "list_edge", "big_case", "home_for_supper",
	"carry", "try_stick", "try_comb", "sling", "bed_made", "bed_down", "supper_olive", "supper_button", "olive_to_bed", "copper", "wash",
	"towels_wet", "mended", "washed", "towels_home", "hook", "asked", "round_1", "round_2", "round_3", "for_button", "spare_room", "four_posts"]
const MARKS := {"towel": ["story:towel"], "list_held": ["story:towels_stop"], "towels_off": ["story:towels_up"], "towels_in": ["pool_low", "bath"], "home_for_supper": ["story:one_further"], "wash": ["told:bath"]}
const AT_HOME := [["storehouse", 4, 0], ["workbench", 3, 2], ["sewing_basket", 1, 3], ["washing_line", 3, 3], ["fire_ring", 5, 2]]


## A home in part 2 that has done everything up to this job, at the river or on the crab.
func begins(upto: String, ashore := true) -> void:
	var state: Dictionary = StoryPath.at_part(main.content, 2).state.duplicate(true)
	var now: float = main.clock.now()
	state.places = {"long_sand": {"spots": [], "visits": 1, "refills_utc": now + 9000.0}, "river_mouth": {"spots": [], "visits": 1, "refills_utc": now + 9000.0}, "green_pool": {"spots": [], "visits": 1, "refills_utc": now + 9000.0}}
	state.steps_seen.append_array(["shore", "story:nell_seen", "made", "planted"])
	state.secrets.append("s_steps")
	state.crab.merge({"place": "river_mouth", "next_place": "washing_cove", "state": "resting", "walk_started_utc": null, "arrived_utc": now - 100.0, "leaves_utc": now + 40.0 * 3600.0}, true)
	state.crab.walks = 6
	state.crab.name = "Pebble"
	state.visit.number = 4
	state.last_seen_utc = now - 5.0
	for who: String in ["olive", "bartle", "nell"]:
		state.people.get_or_add(who, {"talks": 5})
	state.bag.materials.merge({"driftwood": 30, "stone": 12, "fibre": 30}, true)
	state.home.items.assign(state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "tarp_shelter"))
	for each: Array in AT_HOME:
		state.home.items.append({"uid": 7000 + int(each[1]) * 10 + int(each[2]), "id": each[0], "tile": [each[1], each[2]], "turn": 0, "placed_at": "long_sand", "from_place": "long_sand", "placed_utc": now - 900.0, "skin": null})
	for id: String in JOBS:
		if id == upto:
			break
		state.story.get_or_add("jobs", {})[id] = {"n": StoryJobs.need(StoryJobs.by_id(id)), "asked": true, "left": true}
		state.steps_seen.append_array(MARKS.get(id, []))
	await open_home(state)
	RenderingServer.render_loop_enabled = pictures == ""
	main._approach = 0.0
	main.ideas_on = false
	main.light_override = "day"
	for who: String in ["walter", "button", "monty"]:
		if not Named.is_met(sim, who):
			Named.tell(sim, who, now)
	await wait(0.5)
	if not ashore:
		main._woken = true
		main.set_mode(main.Mode.HOME)
		await wait(2.5)
		main.hud.close()
		return
	await down()
	sim.state.pack.merge({"driftwood": 30, "stone": 12, "fibre": 30}, true)
	main.whereabouts.begin()
	await wait(1.0)


func knows(who: String, upto: String) -> void:
	for i in 6:
		if Named.is_told(sim, who, upto):
			break
		var next := Named.ready(sim, who, main.clock.now())
		if next.is_empty():
			break
		Named.tell(sim, who, main.clock.now(), "", next)
	check(Named.is_told(sim, who, upto), "%s has told %s" % [who, upto])


## Something at home is touched, and this chosen.
func makes(id: String) -> void:
	var job := StoryJobs.by_id(id)
	check(StoryJobs.is_open(sim, job), id + " can be done")
	var at: int = sim.state.home.items.find_custom(func(i: Dictionary) -> bool: return Sizes.kind(i.id) == job.by)
	check(not StoryJobs.at_thing(sim, job.by).is_empty() and not main.hud.is_open(), "%s: %s, %s" % [id, StoryJobs.short(sim, job), main.hud.is_open()])
	check(at >= 0, "%s stands at home: %s" % [job.by, sim.state.home.items.map(func(i: Dictionary) -> String: return "%s %s" % [i.id, i.tile])])
	main._touch_thing(sim.state.home.items[at])
	await wait(0.4)
	await press(job.verb)
	await until(func() -> bool: return StoryJobs.is_done(sim, id), id + " is done", 20.0)
	await wait(1.0)


func picks(who: String, id: String, answer: String) -> void:
	var node: Node3D = main.story_play.node_of(who)
	check(node != null and main.story_play.talk(who, node), who + " asks about " + id)
	await through(answer)
	await until(func() -> bool: return StoryJobs.is_done(sim, id), id + " is done", 15.0)
	await through()


func case_one_further() -> void:
	await begins("towel")
	await goes_to("green_pool", Vector2i(10, 12))
	await picture("bath_pool")
	await asks("olive", "towel")
	knows("button", "wants")
	main.whereabouts.begin()
	await wait(0.5)
	await asks("button", "list_held")
	check(main.story_play.stops("frogs"), "she won't have her towels wet")
	await wait(1.0)
	await picture("bath_not_with_them")
	await wait(5.0)
	await asks("olive", "towels_off")
	PoolHome.dress(main.shore, sim)
	check(not PoolHome.has_towels(sim), "the rail is empty")
	await picture("bath_rail")
	await picks("button", "one_further", "On your head")
	await wait(1.0)
	check(PoolDays.is_out(sim) and main.story_play.parts[2].node_of("button") != null, "he comes along")
	await goes_to("river_mouth", Vector2i(5, 12))
	await picture("bath_on_head")
	await does("list_round")
	await does("list_far")
	await picture("bath_far")
	await does("list_edge")
	await picture("bath_edge")
	await asks("bartle", "big_case")
	await goes_to("green_pool", Vector2i(10, 12))
	await asks("olive", "home_for_supper")
	main.whereabouts.begin()
	await wait(1.5)
	check(main.story_play.parts[2].node_of("button") == null, "and is put down")
	await picture("bath_in_the_fig")
	await tells("button", "fall")
	await wait(1.0)
	await picture("bath_fallen")
	await asks("olive", "carry")
	await wait(1.0)
	PoolHome.dress(main.shore, sim)
	main.whereabouts.begin()
	await wait(1.0)
	await picture("bath_on_towels")
	await asks("button", "try_stick")
	check(main.pastimes.named("nurse")._needs() == "", "nothing straight has been found yet")
	await asks("olive", "try_comb")
	PoolHome.dress(main.shore, sim)
	check(main.pastimes.named("nurse")._needs() == "splint", "now there is a teaspoon")
	await picture("bath_spoon")


func case_by_his_bed() -> void:
	await begins("sling")
	knows("button", "wants")
	knows("button", "fall")
	Named.do(sim, "button", "splint", main.clock.now())
	knows("button", "splint")
	for id: String in ["sling", "bed_made"]:
		sim.state.story.jobs[id] = {"n": 1}
	PoolHome.dress(main.shore, sim)
	main.whereabouts.begin()
	await goes_to("green_pool", Vector2i(11, 13))
	await asks("button", "bed_down")
	PoolHome.dress(main.shore, sim)
	await wait(0.5)
	await picture("bath_low_bed")
	sim.state.kitchen.dishes.broth = 2
	await asks("olive", "supper_olive")
	await asks("button", "supper_button")
	check(int(sim.state.kitchen.dishes.get("broth", 0)) == 0, "two suppers")
	check(main.pastimes.named("nurse")._needs() == "", "Olive sits there")
	await asks("olive", "olive_to_bed")
	check(main.pastimes.named("nurse")._needs() == "sit", "and then there is room beside him")
	Named.do(sim, "button", "sat", main.clock.now())
	await tells("button", "sits")
	await picture("bath_copper_cold")
	await does("copper")
	await picture("bath_copper")
	check(main.pastimes.named("bath")._is_cold(), "nobody has been carried in yet")
	await asks("button", "wash")
	check(not main.pastimes.named("bath")._is_cold(), "the big bath is hot")


func case_at_home() -> void:
	await begins("towels_in", false)
	await picture("bath_home")
	await makes("towels_in")
	await picture("bath_on_shelf")
	for id: String in JOBS.slice(6, JOBS.find("sling")):
		sim.state.story.jobs[id] = {"n": StoryJobs.need(StoryJobs.by_id(id))}
	for step: String in ["pool_low", "bath", "story:one_further"]:
		sim.mark_seen(step)
	Named.do(sim, "button", "splint", main.clock.now())
	for chapter: String in ["wants", "fall", "splint"]:
		knows("button", chapter)
	await makes("sling")
	await makes("bed_made")
	sim.mark_seen("told:bath")
	sim.state.story.jobs.towels_wet = {"n": 1}
	await makes("mended")
	await makes("washed")
	await picture("bath_washed")


func case_once_round() -> void:
	await begins("towels_wet")
	var now: float = main.clock.now()
	for chapter: String in ["wants", "fall"]:
		knows("button", chapter)
	Named.do(sim, "button", "splint", now)
	knows("button", "splint")
	Named.do(sim, "button", "sat", now)
	knows("button", "sits")
	for id: String in ["m_low", "m_bath"]:
		Favours.of(sim).told[id] = now
	await goes_to("green_pool", Vector2i(12, 13))
	await asks("olive", "towels_wet")
	PoolHome.dress(main.shore, sim)
	check(not PoolHome.has_towels(sim), "off the rail again")
	sim.state.story.jobs.mended = {"n": 1}
	sim.state.story.jobs.washed = {"n": 1}
	await asks("olive", "towels_home")
	check(Folk.next(sim, "olive").get("id", "") == "m_olive_fold", "she stands there with two corners: %s" % Folk.next(sim, "olive"))
	Favours.of(sim).told.m_olive_fold = now
	Favours.of(sim).told.m_olive_eleventh = now
	await wait(0.8)
	await does("hook")
	await picture("bath_hook")
	Favours.of(sim).told.m_olive_bag = now
	await asks("olive", "asked")
	await until(func() -> bool: return Folk.is_aboard(sim, "olive"), "she comes along", 10.0)
	await wait(1.0)
	check(not StoryJobs.is_open(sim, StoryJobs.by_id("round_1")), "not here, where she lives")


func case_round_the_island() -> void:
	await begins("round_1", false)
	Folk.board(sim, "r_olive")
	sim.state.crab.place = "long_sand"
	sim.state.crab.walks = 7
	main.islanders.refresh()
	await wait(2.0)
	check(main.story_play.node_of("olive") != null, "she sits on the crab")
	await asks("olive", "round_1")
	await wait(1.0)
	check(main.story_play._at_hand("olive").is_empty(), "one beach, one question")
	await picture("bath_aboard")
	sim.state.crab.place = "grass_shoulder"
	await wait(1.5)
	await asks("olive", "round_2")
	sim.state.crab.place = "washing_cove"
	await wait(1.5)
	await asks("olive", "round_3")
	sim.state.crab.place = "river_mouth"
	check(not Folk.has_landed(sim, Folk.seat_of(sim, "olive")), "not before she has something for Button")
	sim.state.crab.place = "washing_cove"
	await picks("olive", "for_button", "Something blue")
	check(not Folk.has_landed(sim, Folk.seat_of(sim, "olive")), "she gets off where she got on")
	sim.state.crab.place = "river_mouth"
	check(Folk.has_landed(sim, Folk.seat_of(sim, "olive")), "and there she does")


func case_a_spare_room() -> void:
	await begins("spare_room")
	var now: float = main.clock.now()
	Favours.of(sim).told.r_olive = now
	for id: String in ["m_low", "m_bath", "m_olive_fold", "m_olive_eleventh", "m_olive_bag", "m_olive_hands", "m_olive_back"]:
		Favours.of(sim).told[id] = now
	Named.do(sim, "button", "splint", now)
	Named.do(sim, "button", "sat", now)
	for chapter: String in ["wants", "fall", "splint", "sits"]:
		knows("button", chapter)
	await goes_to("green_pool", Vector2i(10, 12))
	await tells("button", "up")
	await asks("olive", "spare_room")
	sim.state.story.jobs.four_posts = {"n": 1}
	await wait(0.8)
	await asks("monty", "lifts_monty")
	await asks("walter", "lifts_walter")
	check(not sim.seen("story:lifted"), "one isn't enough")
	sim.mark_seen("story:lifts_marram")
	sim.mark_seen("story:lifts_nettle")
	check(Story.part(sim) == 2 and not Story.has_ended(sim, 2), "and it isn't over")
	var open: Array = Rooms.garden(sim).terraces
	for id: String in OldCrust.FIRST + ([Grown.GROUND[0]] as Array[String]):
		if id not in open:
			open.append(id)
	check(Growths.is_ready(sim, Growths.SIDE) and not Growths.has_come(sim, Growths.SIDE), "three have said yes, so the side may come, before the part is over")
	check(Growths.is_side_due(sim), "and it is next")
	Ledge.bud(sim, now)
	check(not sim.seen("story:lifted"), "nobody has chosen where yet")
	open.append(Ledge.sides(sim)[0])
	check(Growths.has_come(sim, Growths.SIDE), "the side is there")


## The lamp is taller than the player, and a finger goes to the part that turns. Most things in these tests are done without one.
func case_lamp_by_finger() -> void:
	await begins("list_round")
	await goes_to("river_mouth", Vector2i(6, 13))
	var job := StoryJobs.by_id("list_round")
	check(StoryJobs.is_open(sim, job), "the lamp is waited for")
	var foot: Vector3 = main.shore.to_global(main.story_play._at(area("river_mouth"), job.spots[0]))
	main.view.turn = 0.0
	await wait(1.0)
	for by: Vector3 in [Vector3(0, 0.3, 0), Vector3(0.04, 1.5, 0), Vector3(0, 2.6, 0), Vector3(0.75, 2.3, 0)]:
		check(main.story_play.gap(main.view.unproject_position(foot + by)) < 14.0, "it answers %s over its foot" % by)
	check(main.story_play.gap(main.view.unproject_position(foot + Vector3(0.4, 2.4, 0)) + Vector2(-160, 0)) == INF, "and not beside it")
	await picture("lamp")
	await tap_at(main.view.unproject_position(foot + Vector3(0.75, 2.3, 0)))
	await until(func() -> bool: return StoryJobs.is_done(sim, "list_round"), "the top of it was touched and turned", 12.0)
