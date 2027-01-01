extends "res://tests/story_beside.gd"
## Cyril and Mabel's tune, in the real game: three notes learnt on pegs in the sand, played on the ringing stones, and carried back. Then the
## knot in the scarf. Each case starts just before what it plays.
##   scripts/test.py story_beside_2      With a folder: a picture of each.

const HIS := [0, 2, 1]  ## Which peg or stone.
const HERS := [1, 2, 0]


func _tune() -> StoryPart:
	return main.story_play.parts.beside_2


func _has(what: String) -> void:
	Named.do(sim, "choir", what, main.clock.now() - 90000.0)


func _only(who: String) -> Callable:
	return func() -> void:
		Folk.of(sim).about[sim.state.crab.place] = [who]
		Passers.life(main.ashore.land(), sim)


func _rings(order: Array, on := "pegs") -> void:
	for i: int in order:
		if on == "pegs":
			main.walker.stop()
			var peg: Node3D = _tune()._pegs.get_child(i)
			main.person.global_position = peg.global_position + Vector3(0.6, 0, 0.6)
			var at: Vector2 = main.view.unproject_position(peg.global_position + Vector3(0, 0.3, 0))
			check(_tune().gap(at) < 20.0, "peg %d can be touched" % i)
			_tune()._strike(i)
		else:
			main.stories._ring_stone("stone_%d" % (i + 1), main.shore)
		await wait(0.5)


func case_his_half() -> void:
	await _at("river_mouth", [], [], _only("choir_low"), 2)
	await _stand(Vector2i(3, 12))
	check(_steps("own_tune") == ["Somebody is humming half a tune"], "it is in the list: %s" % [_steps("own_tune")])
	check(_tune()._pegs == null, "no pegs before he has hummed")
	await _talk("choir_low")
	await _finished("choir_hum")
	await until(func() -> bool: return is_instance_valid(_tune()._pegs), "three pegs stand beside him")
	await wait(2.5)
	await picture("n2_pegs")
	await _rings([0, 1, 2])
	check(_did("choir:low") == 0, "any three aren't it")
	await until(func() -> bool: return "Low, high, middle" in main.hud.toast_text(), "and it says how it goes")
	await _rings(HIS)
	await until(func() -> bool: return _did("choir:low") == 1, "that is it", 5.0)
	check(_steps("own_tune").has("Mabel has the high half"), "and now hers: %s" % [_steps("own_tune")])


func case_her_half() -> void:
	await _at(CAVES, [], ["choir_hum"], func() -> void:
		_has("low")
		_only("choir_high").call(), 2)
	sim.state.secrets.erase("s_marks")
	await _stand(Vector2i(8, 12))
	await _talk("choir_high")
	await _rings(HIS, "stones")
	await until(func() -> bool: return _did("choir:high") == 1, "she knows it at once", 5.0)
	check("s_marks" not in sim.state.secrets, "the cave keeps its own answer for another time")
	await until(func() -> bool: return main.hud.has_bubble(), "she says so", 8.0)
	await _through()
	await until(func() -> bool: return main.hud.has_bubble(), "she hums the top, and says what to do with it", 12.0)
	await _through()
	await until(func() -> bool: return not _tune()._busy, "that is all", 5.0)
	main.stories._ring_stone("stone_2", main.shore)
	await wait(3.0)
	check("s_marks" in sim.state.secrets, "then it answers again")


func case_both_halves() -> void:
	await _at("river_mouth", [], ["choir_hum"], func() -> void:
		_has("low")
		_has("high")
		_only("choir_low").call(), 2)
	await _stand(Vector2i(3, 12))
	await until(func() -> bool: return is_instance_valid(_tune()._pegs), "the pegs are still there")
	await _rings(HERS)
	await until(func() -> bool: return _did("choir:both") == 1, "he comes in underneath", 5.0)
	await until(func() -> bool: return main.hud.has_bubble(), "and says where they'd stand", 12.0)
	await _through()
	await wait(1.0)
	check(not is_instance_valid(_tune()._pegs), "the pegs are gone")
	check(_steps("own_tune").is_empty(), "nothing more until somebody takes them: %s" % [_steps("own_tune")])


func case_on_a_marimba() -> void:
	await _at("home", [], ["choir_hum"], Callable(), 2)
	for bar: int in [0, 3, 2]:
		main.story_play.rang(HomeTune.SCALE[bar], "marimba")
		await wait(0.4)
	await until(func() -> bool: return _did("choir:low") == 1, "the same tune at home", 5.0)


func case_the_knot() -> void:
	await _at("washing_cove", ["r_low", "r_high"], [], func() -> void:
		sim.state.people.choir_high = {"talks": 3}
		Folk.of(sim).about.washing_cove = ["choir_low", "choir_high"]
		Passers.life(main.ashore.land(), sim), 5)
	check(Folk.next(sim, "choir_low", "cove").get("id", "") != "m_scarf", "the scarf isn't whole yet")
	await _talk("choir_high", "Knit a row")
	await _through("Knit a row")
	await _finished("choir_scarf")
	await _through()
	check(_did("choir:scarf") == 1, "it counts")


func case_an_older_home() -> void:
	await _at("washing_cove", ["r_low", "r_high", "m_scarf"], [], Callable(), 5)
	for job: String in ["choir_hum", "choir_missed", "choir_stones", "choir_pegs", "choir_scarf"]:
		check(not StoryJobs.is_open(sim, StoryJobs.by_id(job)), job + " is behind them")
	check(_tune()._is_over() and _steps("own_tune") == ["The choir is a voice short"], "and only the third voice is missing: %s" % [_steps("own_tune")])
