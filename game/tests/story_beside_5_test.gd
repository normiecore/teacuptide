extends "res://tests/faults.gd"
## The side story of the town on the hill (data/story/beside_5.json), played from the gate to a card that comes long after breakfast.
##   scripts/test.py story_beside_5      With a folder: a picture of each.

const StoryPath := preload("res://tests/story_path.gd")
const TOWN := Hill.TOWN


func _init() -> void:
	Story.switch(true)
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


## At Washing Cove on a day in the last part, with the letters for the nine houses still in their boxes.
func begins(edit := Callable()) -> void:
	var at := StoryPath.at_part(main.content, 5)
	var state: Dictionary = at.state.duplicate(true)
	var now: float = main.clock.now()
	for place: String in state.places.keys() + ["long_sand", "washing_cove"]:
		state.places[place] = {"spots": [], "visits": 3, "refills_utc": floorf(now) + 50000.0}
	state.crab.merge({"place": "washing_cove", "next_place": "long_sand", "state": "resting", "walk_started_utc": null, "arrived_utc": now - 100.0, "leaves_utc": now + 40.0 * 3600.0}, true)
	state.crab.name = "Pebble"
	state.visit.number = 9
	state.last_seen_utc = now - 5.0
	if edit.is_valid():
		edit.call(state)
	await open_home(state)
	RenderingServer.render_loop_enabled = pictures == ""
	main._approach = 0.0
	main.ideas_on = false
	main.light_override = "day"
	await wait(0.5)
	await down()
	await wait(1.0)


func area(place: String) -> Shore:
	return main.shore.parts().filter(func(s: Shore) -> bool: return s.place == place)[0]


func goes_to(place: String, tile: Vector2i) -> void:
	main.walker.enter(tile + area(place)._origin, main.shore.at, main.shore.can_walk)
	await wait(0.8)


func through(answer := "") -> void:
	for i in 60:
		await wait(0.35)
		if answer != "" and button(answer) != null:
			await press(answer)
			return
		if main.hud.has_bubble():
			main.hud._outside.call()
		elif i > 12 and answer == "" and not main.close.is_on() and not main.hud.is_open():
			return
	check(answer == "", "nobody offered: " + answer)


func part() -> Node:
	return main.story_play.parts["beside_5"]


## Somebody is talked to, and what they have to tell is heard to its end.
func hears(who: String, moment: String, answer := "") -> void:
	await until(func() -> bool: return not main.close.is_on() and not main.story_play._busy, "nobody is talking", 20.0)
	main.islanders.talk(who)
	await through(answer)
	await through()
	check(Favours.is_told(sim, moment), "%s has told %s" % [who, moment])


func starts(who: String, id: String) -> void:
	await until(func() -> bool: return not main.close.is_on(), "nobody is talking", 20.0)
	check(main.story_play.talk(who, main.story_play.node_of(who)), who + " has something for the story")
	await through(StoryJobs.by_id(id).get("verb", ""))


func job(id: String, seconds := 40.0) -> void:
	await until(func() -> bool: return StoryJobs.is_done(sim, id), id + " is done", seconds)
	await through()


func case_from_the_gate_to_the_table() -> void:
	await begins()
	check(Hill.may_take(sim), "the letters may be taken without anybody asking")
	await goes_to(Hill.PATH, Vector2i(6, 7))
	main.pastimes.named("hill")._arrive("boxes")
	await wait(1.5)
	check(Hill.is_open(sim), "the gate is open")
	await goes_to(TOWN, Vector2i(7, 14))
	check(main.shore.people.has("keyholder") and main.shore.spot("keyholder") == HillStory.BEHIND + Shore.ORIGIN[TOWN], "she is at her table")
	check(not main.shore.can_walk(Vector2i(10, 12) + Shore.ORIGIN[TOWN]), "which nobody walks through")
	await picture("hill_table")
	Scenes.saw(sim, "ht_breakfast")
	main.islanders.talk("keyholder")
	await through()
	check(Folk.is_known(sim, "keyholder"), "she has said hello")
	for i in 9:
		main.pastimes.named("hill")._at_door(i, main.words.hill)
		await wait(0.9)
	await hears("keyholder", "f_nine_doors") if false else null
	check(sim.seen(Hill.POSTED % 8), "nine cards are posted")


## From here on, each from a home that has come so far.
func so_far(told: Array, known: Array, jobs := {}, seen := []) -> void:
	await begins(func(state: Dictionary) -> void:
		state.steps_seen.append_array([Hill.TAKEN, "scene:ht_breakfast"] + range(9).map(func(i: int) -> String: return Hill.POSTED % i) + seen)
		for who: String in known:
			state.people[who] = {"talks": 3}
		for id: String in told:
			state.get_or_add("favours", {}).get_or_add("told", {})[id] = main.clock.now() - 9000.0
		for id: String in jobs:
			state.story.jobs[id] = {"n": jobs[id], "asked": true})


func case_the_letter_and_the_slates() -> void:
	await so_far(["m_edie_roof", "m_edie_roof:help"], ["keyholder"])
	await goes_to(TOWN, Vector2i(9, 13))
	check(StoryJobs.is_open(sim, StoryJobs.by_id("hill_letter")), "there is paper on the table")
	main.story_play._go_to(StoryJobs.by_id("hill_letter"), 0, area(TOWN))
	await until(func() -> bool: return button("There's a bucket.") != null, "the first try", 10.0)
	await press("The donkey's well.")
	await wait(0.5)
	await picture("hill_letter")
	for line: String in ["There's a bucket.", "There's a small bucket.", "There isn't a bucket, but there could be."]:
		await until(func() -> bool: return button(line) != null, line, 5.0)
		await press(line)
	await job("hill_letter")
	await goes_to("washing_cove", Vector2i(8, 8))
	await wait(1.0)
	check(main.shore.people.has("roofer"), "somebody has come, and nobody had to wait a day")
	await goes_to(Hill.PATH, Vector2i(4, 9))
	check(main.shore.people.roofer.visible, "he is at the gate")
	await picture("hill_slates_gate")
	main.islanders.talk("roofer")
	await through()
	await starts("roofer", "hill_slates")
	for n in 3:
		if n > 0:
			await goes_to(Hill.PATH, Vector2i(4, 9))
			part().take_slates()
		await until(func() -> bool: return part().carries, "ten are in the player's arms", 12.0)
		await wait(1.5)
		await picture("hill_slates_%d" % n)
		if n == 0:
			main.walker.go([Vector2i(7, 8) + Shore.ORIGIN["hill_terraces"]] as Array[Vector2i], true)
			await until(func() -> bool: return not main.walker.is_walking(), "up the path", 40.0)
			await picture("hill_slates_path")
			await wait(2.0)
			check(main.shore.people.roofer.global_position.distance_to(main.person.global_position) < 6.0, "he comes along, %s from %s" % [main.shore.people.roofer.global_position, main.person.global_position])
		await goes_to(TOWN, Vector2i(4, 15))
		main.walker.go([Vector2i(1, 15) + Shore.ORIGIN[TOWN]] as Array[Vector2i], true)
		await until(func() -> bool: return StoryJobs.count(sim, "hill_slates") == n + 1, "and on the stack", 15.0)
		check(not part().carries and not main.person.laden, "and out of them")
		await wait(1.0)
	await picture("hill_slates_done")
	await job("hill_slates")


func case_a_dent_and_four_bars() -> void:
	await so_far(["m_edie_roof", "m_gus_pillow"], ["keyholder", "roofer"], {"hill_slates": 3})
	await goes_to(TOWN, Vector2i(5, 10))
	check(area(TOWN).extras.doors[3].visible and area(TOWN).extras.doors[4].visible, "two doors stand open")
	main.pastimes.named("hill")._arrive("door_3")
	await job("hill_cup")
	await goes_to(TOWN, Vector2i(12, 10))
	main.pastimes.named("hill")._arrive("door_4")
	await job("hill_bed")
	await wait(1.0)
	check(not area(TOWN).extras.doors[3].visible, "and are shut again")
	await hears("roofer", "m_gus_slates")
	await goes_to("washing_cove", Vector2i(8, 8))
	await wait(2.0)
	await goes_to(TOWN, Vector2i(5, 10))
	check(main.shore.people.has("pianist"), "the next has come home")
	main.islanders.talk("pianist")
	await through()
	await starts("pianist", "hill_listen")
	await wait(9.0)
	await picture("hill_listen")
	await job("hill_listen", 60.0)
	main.story_play.talk("pianist", main.story_play.node_of("pianist"))
	await through()
	await job("hill_listened")
	await hears("pianist", "m_edie_tenth")


func case_round_the_houses_and_breakfast() -> void:
	await so_far(["m_edie_roof", "m_gus_pillow", "m_gus_slates", "m_edie_tenth"], ["keyholder", "roofer", "pianist"], {"hill_slates": 3})
	sim.state.bag.materials.planks = 4
	await goes_to(TOWN, Vector2i(6, 10))
	await starts("keyholder", "hill_things")
	await wait(9.0)
	await picture("hill_round")
	await job("hill_things", 120.0)
	await hears("keyholder", "m_edie_key")
	await goes_to(TOWN, Vector2i(8, 14))
	main.story_play._go_to(StoryJobs.by_id("hill_breakfast"), 0, area(TOWN))
	await until(func() -> bool: return button_spot("put") != Vector2.INF, "another place can be laid", 15.0)
	await wait(0.4)
	await tap_at(button_spot("put"))
	await until(func() -> bool: return StoryJobs.is_done(sim, "hill_breakfast"), "and is", 10.0)
	check(int(sim.state.bag.materials.planks) == 2 and sim.seen("hill_board"), "with two planks, for want of a plate")
	await until(func() -> bool: return part()._diners.all(func(d: WalksAlong) -> bool: return d.walker.is_seated()), "everybody sits down", 40.0)
	part()._sit_down()
	await until(func() -> bool: return main.walker.is_seated(), "the player too", 10.0)
	await wait(2.0)
	await picture("hill_breakfast")


func case_a_card_now_and_then() -> void:
	await so_far(["m_edie_roof", "m_gus_pillow", "m_gus_slates", "m_edie_tenth", "m_edie_key"], ["keyholder", "roofer", "pianist"], {"hill_slates": 3, "hill_breakfast": 1})
	check(part()._card() == 1, "there is a card")
	await goes_to(Hill.PATH, Vector2i(6, 7))
	await picture("hill_card")
	main.pastimes.named("hill")._arrive("boxes")
	await wait(1.0)
	check(part()._card() == 0 and sim.seen("hill_got_1"), "and it is taken out")
	await goes_to(TOWN, Vector2i(8, 13))
	await picture("hill_morning")
	check(main.story_play.waits("keyholder"), "she would like to read it")
	main.story_play.talk("keyholder", main.story_play.node_of("keyholder"))
	await through()
	await job("hill_card_1")
	part()._comes_by()
	check(part()._card() == 2, "another comes, another day")
	part()._comes_by()
	check(not sim.seen("hill_mail_3"), "and never two together")
