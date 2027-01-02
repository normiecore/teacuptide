extends "res://tests/evening_kit.gd"
## The walk along the coast path: the signpost, what there is to stop at, the log that takes two, and coming out at River Mouth.
##   godot --headless --path game -s res://tests/coast_path_test.gd


func hike() -> Pastime:
	return pastime("coast_path")


func case_the_rules() -> void:
	await quiet_home([], [], "long_sand")
	CoastPath.read(main.island)
	check(CoastPath.long() > 120.0 and CoastPath.long() < 170.0, "it is as long as it was: %.0f" % CoastPath.long())
	var steepest := 0.0
	for i in int(CoastPath.long()):
		steepest = maxf(steepest, absf(CoastPath.at(i + 1.0).y - CoastPath.at(i).y))
		for u in [-0.6, 0.6]:
			var p := CoastPath.at(i, u)
			check(absf(p.y - CoastPath.ground(p)) < 0.5, "the path lies on the ground at %d m: %.2f" % [i, p.y - CoastPath.ground(p)])
	check(steepest < 0.75, "nobody has to climb: %.2f" % steepest)
	var now: float = main.clock.now()
	for light: String in ["dawn", "day", "dusk", "night"]:
		for day in 9:
			var who := CoastWalk.who_is_out(sim, light, now + day * 86400.0)
			check(who.size() >= 2, "somebody is out at %s" % light)
			check(who.any(func(w: Dictionary) -> bool: return w.id == "bandicoot"), "the bandicoot is met on the first walk")
			check(who.all(func(w: Dictionary) -> bool: return Animal.exists(w.id)), "all of them can be drawn: %s" % [who])
	check(CoastWalk.take_seeds(sim) and not CoastWalk.take_seeds(sim), "there are seeds for whoever has none")
	for i in 20:
		CoastWalk.walked(sim, now + i, ["Ann"], ["echidna"], [])
	check(CoastWalk.walks(sim).size() == CoastWalk.MOST and CoastWalk.walks(sim)[-1].utc == now + 19, "the newest walks are kept")
	for bad: Variant in [null, 3, "x", [], {"walks": 4, "log": "x"}, {"walks": [3, {}, {"utc": "x"}]}]:
		sim.state.quiet.coast_path = bad
		Mend.home(sim.state, sim.content, now)
		check(CoastWalk.walks(sim).is_empty() and not CoastWalk.is_log_gone(sim), "%s is no walk" % [bad])
		CoastWalk.walked(sim, now, [], [], [])
		check(CoastWalk.walks(sim).size() == 1, "and one can be kept after %s" % [bad])
	sim.state.quiet.erase("coast_path")
	sim.state.bag.seeds.erase("fan_flower")


func case_all_the_way() -> void:
	await quiet_home([], [], "long_sand")
	await go_ashore()
	check(main.shore.can_walk(main.shore.spot("coast")), "there is somewhere to stand at the signpost")
	var it := hike()
	it.go_to()
	check(not main.walker.is_walking() and main.hud.toast_text() != "", "the signpost says what has to come first")
	sim.state.places.river_mouth = sim.state.places.long_sand.duplicate(true)
	it.go_to()
	await until(func() -> bool: return it.on, "they set out from the signpost", 60.0)
	check(it.stop == "start", "nothing begins before they say so")
	await wait(2.0)
	check(it.s == 0.0, "however long they wait")
	it.next_step().do.call()
	await wait(3.0)
	check(it.s > 1.0, "they walk by themselves: %.1f" % it.s)
	check(main.person.global_position.distance_to(CoastPath.at(it.s)) < 1.5, "along the path")
	it.s = 20.0
	await wait(1.0)
	var one: Dictionary = it._animals[0]
	it._meet(one)
	check(it.stop == "a0", "they stop for an animal")
	await wait(5.0)
	check(Wildlife.has_met(sim, one.id), "and have met it")
	await until(func() -> bool: return it.stop == "", "nobody has to send them on", 40.0)
	it.s = 39.0
	await wait(0.5)
	check(it.next_step().get("say", "") == it.words.seat, "the stone is offered as they come to it")
	it.next_step().do.call()
	await until(func() -> bool: return main.person.action == "sit", "they sit down", 15.0)
	await wait(60.0)
	check(it.stop == "seat", "for as long as they like")
	it.next_step().do.call()
	it.s = 78.0
	await until(func() -> bool: return it.stop == "log", "the log stops them", 15.0)
	it._go_on()
	check(it.stop == "log", "there is no way round it")
	it.next_step().do.call()
	await until(func() -> bool: return it._gone >= 1.0, "somebody comes and helps", 40.0)
	check(CoastWalk.is_log_gone(sim), "that is kept")
	it.next_step().do.call()
	it._stop_here("garden")
	await wait(4.0)
	it.next_step().do.call()
	check(int(sim.state.bag.seeds.get("fan_flower", 0)) == CoastWalk.SEEDS, "they take seeds of the flower that grows only here")
	it.next_step().do.call()
	check(it.stop == "", "and go on")
	it.s = CoastPath.long() - 3.0
	await until(func() -> bool: return it.stop == "end", "they come to the end", 15.0)
	await until(func() -> bool: return not it.on and main.mode == main.Mode.SHORE, "and out on the beach", 40.0)
	check(sim.state.crab.place == "river_mouth", "the crab has walked along: %s" % sim.state.crab.place)
	check(main.shore.place == "river_mouth" and main.shore.can_walk(main.walker.tile), "they stand at River Mouth: %s" % main.walker.tile)
	check(CoastWalk.walks(sim).size() == 1 and CoastWalk.walks(sim)[0].saw == [one.id], "there is a page of it")
	check(Outings.times(sim, "coast_path") == 1, "and it counts as an outing")
	await wait(0.5)
	check_outside("after the walk")
	main.satchel.open()
	main.satchel.open_shelf("outings")
	await wait(0.5)
	check(main.crabs.book is OutingPage, "the page is among the books")
	main.crabs.close_book()


func case_turning_back() -> void:
	await quiet_home([], [], "long_sand")
	await go_ashore()
	var it := hike()
	it.start()
	await until(func() -> bool: return it.on, "they set out")
	it._set_off()
	for at: float in [5.0, 50.0, 80.5, 130.0]:
		it.s = at
		await wait(0.7)
	it.back()
	await wait(2.0)
	check(main.mode == main.Mode.SHORE and main.shore.place == "long_sand", "they are back at the signpost")
	check(sim.state.crab.place == "long_sand", "and so is the crab")
	check(CoastWalk.walks(sim).is_empty(), "with no page of it")
	check_outside("after turning back")
