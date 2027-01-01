extends "res://tests/story_part_5_test.gd"
## Hetty's half of the first side story, from the tray with five buns too many to a loaf in the player's own oven.
##   scripts/test.py story_beside_1_buns      With a folder: a picture of each.


func buns() -> StoryPart:
	return main.story_play.parts["beside_1"].buns


func _was_done(ids: Array) -> void:
	for id: String in ids:
		for i in StoryJobs.need(StoryJobs.by_id(id)):
			StoryJobs._kept(sim, id).n = i + 1


func case_five_to_take_round() -> void:
	await _begin("washing_cove", [{"job": "stove_lit"}], func(s: Dictionary) -> void: s.people.merge({"postie": {"talks": 3}, "ines": {"talks": 3}, "holiday": {"talks": 3}}, true))
	main.light_override = "day"
	await _ashore()
	await picture("buns_cove")
	check(Tasks.open(sim, main.words).any(func(t: Dictionary) -> bool: return t.id == "own_buns"), "it is in the list")
	await _with("buns_take")
	await _with("buns_nell")
	await _spots("buns_step")
	await wait(1.0)
	main.view.turn = -2.2
	await wait(2.0)
	await picture("buns_step")
	main.view.turn = 0.0
	check(not StoryJobs.is_open(sim, StoryJobs.by_id("buns_honey")), "three are still warm")
	_was_done(["buns_dot", "buns_ines", "buns_dace"])
	await until(func() -> bool: return main.hud.toast_text() == "", "said", 15.0)
	await _with("buns_honey")
	check("beehive" in str(sim.state.get("patterns", sim.state)) , "a hive can be made")


func case_it_leans() -> void:
	await _begin("washing_cove", [{"job": "stove_lit"}], func(s: Dictionary) -> void:
		s.home.items.append({"id": "bread_oven", "uid": 9001, "tile": [1, 4], "turn": 0, "placed_utc": 0.0})
		s.home.items.append({"id": "beehive", "uid": 9002, "tile": [4, 1], "turn": 0, "placed_utc": 0.0}))
	main.light_override = "day"
	await wait(1.5)
	Favours.finish(sim, "f_oven", main.clock.now())
	_was_done(["buns_take", "buns_nell", "buns_dot", "buns_ines", "buns_dace", "buns_step", "buns_honey", "buns_told"])
	await until(func() -> bool: return buns().node_of("baker") != null, "she comes up the ladder", 150.0)
	await wait(6.0)
	await picture("buns_oven")
	await _with("buns_loaf")
	check(StoryJobs.is_done(sim, "buns_loaf"), "a loaf")
	await picture("buns_loaf")
	await wait(3.0)
	await _ashore()
	check(buns().node_of("baker") == null, "she has gone home")
	main.light_override = "day"
	await wait(1.0)
	check(not is_instance_valid(buns()._bun), "nothing by the oven by day")
	main.light_override = "dawn"
	await until(func() -> bool: return is_instance_valid(buns()._bun), "one by the oven of a morning", 5.0)
	if pictures != "":
		var to: Vector3 = main.shore.to_local(buns()._bun.global_position)
		for turn: float in [0.0, -2.2]:
			main.walker.enter(Shore.tile_under(to.x + 1.0, to.z + 1.6), main.shore.at, main.shore.can_walk)
			main.view.turn = turn
			await wait(3.0)
			await picture("buns_box_%d" % int(turn * 10))
		main.view.turn = 0.0
	var had := Kitchen.bowls(sim, "ginger_banana_loaf")
	main.story_play.tap(main.view.unproject_position(buns()._bun.global_position))
	await until(func() -> bool: return Kitchen.bowls(sim, "ginger_banana_loaf") > had, "it can be taken", 90.0)
	await wait(1.5)
	check(not is_instance_valid(buns()._bun), "one a morning")
	check("bun" in sim.state.story, "and that is kept")


func case_honey() -> void:
	await _begin("washing_cove", [{"job": "stove_lit"}], func(s: Dictionary) -> void:
		s.home.items.append({"id": "beehive", "uid": 9002, "tile": [4, 1], "turn": 0, "placed_utc": 0.0}))
	_was_done(["buns_take", "buns_nell", "buns_dot", "buns_ines", "buns_dace", "buns_step", "buns_honey", "buns_told"])
	await _ashore()
	main.story_play.talk("baker", main.story_play.node_of("baker"))
	await _through()
	check("hive" in main.hud.toast_text(), "it is said where honey comes from: " + main.hud.toast_text())
	sim.state.kitchen.dishes.honey = 1
	await _with("buns_jar")
	check(Kitchen.bowls(sim, "honey") == 0, "the jar is hers")


# Only the ways of playing are taken over from the other test, not what it plays.
func case_all_of_it_by_its_rules() -> void: pass
func case_nobody_is_in() -> void: pass
func case_the_first_window() -> void: pass
func case_a_letterbox() -> void: pass
func case_bartle_on_the_beach() -> void: pass
func case_socks_and_a_name() -> void: pass
func case_his_shoes() -> void: pass
func case_a_cup_for_the_hook() -> void: pass
func case_a_wet_day() -> void: pass
func case_what_everybody_made() -> void: pass
