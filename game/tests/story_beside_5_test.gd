extends "res://tests/story_kit.gd"
## The side story of the town on the hill (data/story/beside_5.json), played from the gate to a card that comes long after breakfast.
##   scripts/test.py story_beside_5      With a folder: a picture of each.

const TOWN := Hill.TOWN


func part() -> Node:
	return main.story_play.parts["beside_5"]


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
	await until(func() -> bool: return main.scene_view.is_on(), "she is seen first", 10.0)
	main.scene_view.skip()
	await until(func() -> bool: return not main.scene_view.is_on(), "and that is over", 10.0)
	await through()
	main.islanders.talk("keyholder")
	await through()
	check(Folk.is_known(sim, "keyholder"), "she has said hello")
	for i in 9:
		main.pastimes.named("hill")._at_door(i, main.words.hill)
		await wait(0.9)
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
		await goes_to(TOWN, Vector2i(7, 14))
		main.walker.go([Vector2i(4, 15) + Shore.ORIGIN[TOWN]] as Array[Vector2i], true)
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
	await job("hill_things", 240.0)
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


# --- Dot ----------------------------------------------------------------------------------------------------------------


const HOME := ["r_hetty", "r_dot", "r_low", "r_high", "r_maud"]


func dot_at(told: Array, jobs := {}, age := 9000.0) -> void:
	await so_far(HOME + told, ["baker", "postie", "choir_low", "choir_high", "gardener", "boat_child"], {"dot_asks": 1, "letterbox": 1}.merged(jobs))
	for id: String in told:
		sim.state.favours.told[id] = main.clock.now() - age
	await goes_to("washing_cove", Vector2i(8, 9))
	Folk.of(sim).about["washing_cove"] = ["baker", "postie", "choir_low", "choir_high", "gardener", "boat_child"]
	Passers.life(main.shore, sim)


func case_a_day_off() -> void:
	await dot_at(["m_dot_card"])
	sim.state.people.olive = {"talks": 3}
	await hears("postie", "m_dot_doors")
	await hears("postie", "m_dot_off", "Sit on the wall")
	await until(func() -> bool: return main.shore.people.postie.action == "sit", "she sits on the wall", 30.0)
	await picture("dot_wall")
	await starts("baker", "dot_bag")
	await job("dot_bag")
	var round_job := StoryJobs.by_id("dot_round")
	for door in 4:
		main.story_play._go_to(round_job, door, main.shore)
		if door < 3:
			await until(func() -> bool: return main.hud.is_open(), "the letters are out at door %d" % door, 25.0)
			if door == 0:
				await wait(0.5)
				await picture("dot_letters")
				await press(DotsRound.FRONTS[3])
				await wait(0.5)
				check(main.hud.is_open() and StoryJobs.count(sim, "dot_round") == 0, "the wrong one comes back")
			await press(DotsRound.FRONTS[door])
		await until(func() -> bool: return StoryJobs.count(sim, "dot_round") == door + 1, "posted", 25.0)
		await wait(3.0)
	await job("dot_round")
	await goes_to("washing_cove", Vector2i(9, 4))
	main.story_play.talk("postie", main.story_play.node_of("postie"))
	await through()
	await job("dot_evening")
	await until(func() -> bool: return sim.seen(DotsRound.TOWEL), "a towel", 40.0)
	await wait(1.5)
	await picture("dot_towel")
	check(not main.story_play.waits("postie"), "and that's the day")


func case_feet_in_the_sea() -> void:
	await dot_at(["m_dot_card", "m_dot_doors", "m_dot_off", "m_dot_off:feet"], {"dot_bag": 1, "dot_round": 4}, 60.0)
	check(main.shore.people.postie.position.z > 4.5, "she is in the sea")
	await goes_to("washing_cove", Vector2i(4, 11))
	await picture("dot_feet")
	main.story_play.talk("postie", main.story_play.node_of("postie"))
	await through()
	await job("dot_evening")


func case_one_left() -> void:
	await dot_at(["m_dot_card", "m_dot_doors", "m_dot_off", "m_dot_off:wall"], {"dot_bag": 1, "dot_round": 4, "dot_evening": 1}, 200000.0)
	check(main.shore.spot("postie") == Passers.HOME.postie[0], "she is at work again")
	await hears("postie", "m_dot_same")
	sim.state.favours.told["m_dot_same"] = main.clock.now() - 100000.0  # Another night.
	Folk.of(sim).today = {}
	await hears("postie", "m_dot_reply")
	await hears("postie", "m_dot_last")
	await wait(1.0)
	await until(func() -> bool: return main.shore.spot("postie") == CoveStory.AT.door[0], "she goes to her door", 40.0)
	main.story_play._go_to(StoryJobs.by_id("dot_last"), 0, main.shore)
	await wait(3.0)
	await picture("dot_door")
	await job("dot_last")
	check(not main.shore.people.postie.visible, "and she's in")


# --- Tam ----------------------------------------------------------------------------------------------------------------


const TAM_KNOWS := ["baker", "postie", "choir_low", "choir_high", "gardener", "boat_child", "tam", "mapmaker", "olive"]


func tam_at(told: Array, place := "washing_cove", jobs := {}, seen := []) -> void:
	await so_far(HOME + ["m_fitch_tube", "m_fitch_asked", "m_somebody"] + told, TAM_KNOWS, {"dot_asks": 1, "letterbox": 1, "maud_pot": 1, "stove": 1, "stove_lit": 1, "oven_warm": 1}.merged(jobs), seen)
	await goes_to("washing_cove", Vector2i(8, 9))
	Passers.life(main.shore, sim)
	await wait(0.3)


func case_three_goes() -> void:
	await tam_at(["m_tam_well", "m_tam_thing", "m_tam_told"])
	check(main.shore.people.has("tam"), "Tam is in the village for it")
	for id: String in ["buns_take", "buns_nell", "buns_dot", "buns_ines", "buns_dace", "buns_step", "buns_honey"]:  # Hetty's own round is behind her.
		StoryJobs.ask(sim, id)
		StoryJobs.do(sim, id, -1, main.clock.now())
	await starts("baker", "tam_bread")
	await until(func() -> bool: return main.close.is_at_work(), "up close", 20.0)
	await wait(2.5)
	await picture("tam_bread")
	await wait(3.3)
	await picture("tam_dough")
	await job("tam_bread")
	for id: String in ["maud_tree", "maud_cutting", "maud_boots"]:  # Heard already, and it keeps nothing else back.
		StoryJobs.ask(sim, id)
	StoryJobs.do(sim, "maud_tree", -1, main.clock.now())
	await starts("gardener", "tam_pots")
	await until(func() -> bool: return main.close.is_at_work(), "pots up close", 20.0)
	await wait(2.4)
	await picture("tam_pots")
	await job("tam_pots")
	StoryJobs.do(sim, "tam_towels", -1, main.clock.now())
	StoryJobs.ask(sim, "tam_hill")
	StoryJobs.do(sim, "tam_hill", -1, main.clock.now())
	await hears("tam", "m_tam_tries")


func case_a_hat() -> void:
	await begins(func(state: Dictionary) -> void:
		state.crab.place = "river_mouth"
		for who: String in TAM_KNOWS:
			state.people[who] = {"talks": 3}
		for id: String in ["r_hetty", "r_maud", "m_tam_well", "m_tam_thing", "m_tam_told"]:
			state.get_or_add("favours", {}).get_or_add("told", {})[id] = 5.0)
	await goes_to("green_pool", Vector2i(10, 13))
	main.shore.show_life(sim)
	check(main.shore.people.has("tam") and main.shore.people.tam.position.distance_to(main.shore.people.olive.position) < 1.8, "Tam is by the pool")
	await starts("olive", "tam_towels")
	await until(func() -> bool: return main.close.is_at_work(), "towels up close", 20.0)
	await wait(2.4)
	await picture("tam_towels")
	await until(func() -> bool: return not main.close.is_at_work(), "done", 20.0)
	await wait(1.2)
	await picture("tam_hat")
	await job("tam_towels")
	await wait(1.0)
	await picture("tam_hat_on")


func case_a_quarter() -> void:
	await tam_at(["m_tam_well", "m_tam_thing", "m_tam_told", "m_tam_tries", "m_fitch_glasses", "m_fitch_yes"], "washing_cove", {"tam_hill": 1, "tam_bread": 1, "tam_pots": 1, "tam_towels": 1})
	Folk.of(sim).about["washing_cove"].append("tam")
	Passers.life(main.shore, sim)
	main.islanders.talk("tam")
	await until(func() -> bool: return main.close.is_on() or main.hud.has_bubble(), "Tam asks first", 5.0)
	await through("Go on")
	await through("Here's all right")
	await through()
	check(Favours.is_told(sim, "m_tam_quarter"), "it has been said")


func case_somewhere_to_not_know() -> void:
	await tam_at(["m_tam_well", "m_tam_thing", "m_tam_told", "m_tam_tries", "m_fitch_glasses", "m_tam_quarter", "m_fitch_blank"], "washing_cove", {"tam_hill": 1, "tam_pin": 1, "tam_bread": 1, "tam_pots": 1, "tam_towels": 1})
	check(main.shore.people.has("tam") and main.shore.spot("tam") == CoveStory.BAKERY[0], "outside the bakery")
	await hears("tam", "m_tam_know")
	main.story_play.talk("tam", main.story_play.node_of("tam"))
	await until(func() -> bool:
		if main.hud.has_bubble():
			main.hud._outside.call()
		return button(TamsGoes.PLACES[1]) != null, "three places", 15.0)
	await picture("tam_where")
	await press(TamsGoes.PLACES[1])
	await job("tam_place")
	check(CoveStory.helps(sim) == 1, "Maud's it is")


func case_up_the_hill() -> void:
	await tam_at(["m_tam_well", "m_tam_thing", "m_tam_told"])
	await starts("tam", "tam_hill")
	await wait(6.0)
	await picture("tam_lamp")
	await job("tam_hill")


func case_shown_round() -> void:
	await tam_at(["m_tam_well", "m_tam_thing", "m_tam_told", "m_tam_tries"], "washing_cove", {"tam_hill": 1})
	sim.state.favours.told.erase("m_tam_thing")
	Folk.of(sim).about["washing_cove"].append("tam")
	Passers.life(main.shore, sim)
	await starts("tam", "tam_round")
	for to: Vector2i in [Vector2i(3, 9), Vector2i(11, 9), Vector2i(5, 10)]:
		main.walker.go([to] as Array[Vector2i], false)
		await wait(4.0)
	await job("tam_round")


func case_the_way_to_the_jetty() -> void:
	await begins(func(state: Dictionary) -> void:
		state.crab.merge({"place": "long_sand", "next_place": "washing_cove"}, true)
		for who: String in TAM_KNOWS:
			state.people[who] = {"talks": 3}
		for id: String in ["r_hetty", "r_maud", "m_fitch_tube", "m_fitch_asked", "m_tam_told", "m_tam_tries", "m_fitch_glasses", "m_tam_quarter"]:
			state.get_or_add("favours", {}).get_or_add("told", {})[id] = 5.0
		for who: String in (state.get("neighbours", {}) as Dictionary):
			state.neighbours[who].get("told", {}).erase("front_row"))
	sim.state.favours.told.erase("m_fitch_way")
	Folk.of(sim).about["long_sand"] = ["mapmaker"]
	await goes_to("long_sand", Vector2i(9, 12))
	main.shore.show_life(sim)
	check(main.shore.people.has("boat_child"), "Wren has come with him")
	check(main.story_play.talk("mapmaker", main.story_play.node_of("mapmaker")), "Fitch is asked the way")
	await wait(3.0)
	await picture("fitch_way")
	await through()
	await job("fitch_way_b")
	await hears("mapmaker", "m_fitch_blank")


func case_second_key() -> void:
	await tam_at(["m_tam_well", "m_tam_thing", "m_tam_told", "m_tam_tries", "m_fitch_glasses", "m_tam_quarter", "m_fitch_blank", "m_tam_know"], "washing_cove", {"tam_hill": 1, "tam_pin": 1, "tam_bread": 1, "tam_pots": 1, "tam_towels": 1, "tam_place": 1}, ["story:tam_at_0"])
	check(main.shore.people.has("tam") and main.shore.spot("tam") == CoveStory.HELPS[0][1], "Tam is at Hetty's")
