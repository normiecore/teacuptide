extends "res://tests/alongside_test.gd"
## Friends on the coast path side by side. Ann lives here, Ben and Cat are over and on the beach with her.
##   godot --headless --path game -s res://tests/coast_path_together_test.gd


func _initialize() -> void:
	OS.set_environment("PLACE", "long_sand")
	await set_up(["ann", "ben", "cat"])
	await play([start, down_there, sets_out, stops, the_log, rubbish, one_turns_back, the_end])
	finish("Coast path together test")


func hike(who: String) -> Pastime:
	return pastime(who, "coast_path")


func person_of(eyes: String, friend: String) -> Node3D:
	return phones[eyes].main.together.company.people[friend].person


func sets_out() -> void:
	light("day", 12.0)
	for who in ["ann", "ben", "cat"]:
		hush(who)
	phones.ann.sim.state.places.river_mouth = phones.ann.sim.state.places.long_sand.duplicate(true)
	hike("ann").go_to()
	await until(func() -> bool: return hike("ann").on, "Ann is at the signpost", 60.0)
	await until(func() -> bool: return with("ben").who.get("ann", "") == "coast_path", "Ben knows where she is")
	check(hike("ann").stop == "start", "and she waits there")
	hush("ben")
	hike("ben").go_to()
	await until(func() -> bool: return hike("ben").on and hike("ann")._friends.has("ben"), "he comes too", 60.0)
	await wait(2.0)
	check(hike("ann")._lane != hike("ben")._lane, "each has a side of the path")
	check(person_of("ann", "ben").is_visible_in_tree() and person_of("ben", "ann").is_visible_in_tree(), "they see each other")
	await picture("ann", "h_start")
	hike("ben").next_step().do.call()
	await until(func() -> bool: return hike("ann").stop == "" and hike("ben").stop == "", "when one sets off, both do")
	await wait(8.0)
	check(absf(hike("ann").s - hike("ben").s) < 0.6, "side by side: %.1f and %.1f m" % [hike("ann").s, hike("ben").s])
	for eyes: String in ["ann", "ben"]:
		var other: String = "ben" if eyes == "ann" else "ann"
		var gap: float = person_of(eyes, other).global_position.distance_to(phones[eyes].main.person.global_position)
		check(gap > 0.5 and gap < 2.0, "and not in one another: %.2f m" % gap)
		check(phones[eyes].main.view.is_position_in_frustum(person_of(eyes, other).face()), "%s has the other in view" % eyes)
	await picture("ann", "h_walk")
	await picture("ben", "h_walk")


func stops() -> void:
	var one: Dictionary = hike("ann")._animals[0]
	hike("ann").s = one.at - 1.0
	hike("ann")._mine_for = 2.0
	hike("ann")._tell()
	await wait(1.0)
	hike("ann")._meet(one)
	await until(func() -> bool: return hike("ben").stop == hike("ann").stop and hike("ben").stop == "a0", "one stops for an animal, and the other with them")
	check(hike("ben")._animals[0].id == one.id, "it is the same one on both phones")
	await wait(4.0)
	await picture("ann", "h_animal")
	hike("ben").next_step().do.call()
	await until(func() -> bool: return hike("ann").stop == "", "either can walk on")
	hike("ann")._stop_here("seat")
	await until(func() -> bool: return hike("ben").stop == "seat", "they stop at the stone")
	await until(func() -> bool: return phones.ann.main.person.action == "sit" and person_of("ann", "ben").action == "sit", "and both sit on it", 15.0)
	await wait(3.0)
	await picture("ann", "h_seat")
	await picture("ben", "h_seat")
	hike("ann").next_step().do.call()
	await wait(1.0)


func the_log() -> void:
	hike("ann")._mine_for = 3.0
	hike("ann").s = hike("ann").AT.log - 3.0
	hike("ann")._tell()
	await until(func() -> bool: return hike("ann").stop == "log" and hike("ben").stop == "log", "the log stops both", 15.0)
	hike("ann").next_step().do.call()
	await until(func() -> bool: return hike("ben")._friends.ann.h, "Ben sees her push")
	await wait(1.0)
	check(phones.ben.main.person.is_visible_in_tree() and person_of("ben", "ann").is_visible_in_tree(), "both are to be seen this far from the beach")
	check(hike("ann")._gone == 0.0, "one alone can't move it")
	await picture("ben", "h_push")
	hike("ben").next_step().do.call()
	await until(func() -> bool: return hike("ann")._gone >= 1.0 and hike("ben")._gone >= 1.0, "together they roll it away", 15.0)
	check(not is_instance_valid(hike("ann")._helper) and not is_instance_valid(hike("ben")._helper), "without help")
	check(CoastWalk.is_log_gone(phones.ann.sim) and CoastWalk.is_log_gone(phones.ben.sim), "each keeps that")
	hike("ann")._stop_here("garden")
	await until(func() -> bool: return hike("ben").stop == "garden", "into the garden")
	await wait(3.0)
	hike("ann").next_step().do.call()
	hike("ben").next_step().do.call()
	check(hike("ann").stop == "garden", "nobody is taken away by the other's seeds")
	for who: String in ["ann", "ben"]:
		check(int(phones[who].sim.state.bag.seeds.get("fan_flower", 0)) == CoastWalk.SEEDS, "%s has seeds" % who)
	await picture("ann", "h_garden")
	hike("ann").next_step().do.call()
	await wait(1.0)


func rubbish() -> void:
	for bad: Variant in NONSENSE:
		for key: String in ["s", "p", "o", "r", "n", "l", "h", "rolled"]:
			hike("ann").heard("ben", {"w": "coast_path", "s": 90.0, "p": "", "o": 1.0, "r": 1, "n": 1, "l": true, "h": false, key: bad})
			hike("ben").heard("ann", {"w": "coast_path", "s": 90.0, "p": "", "o": 1.0, "r": 1, "n": 0, "l": true, "h": false, key: bad})
			await process_frame
	check(hike("ann").on and hike("ben").on, "nonsense from another phone does nothing")
	await wait(3.0)
	check(absf(hike("ann").s - hike("ben").s) < 2.0, "they still agree: %.1f and %.1f" % [hike("ann").s, hike("ben").s])


## Cat comes late, when they are half way, and Ben turns back.
func one_turns_back() -> void:
	hike("ann")._stop_here("top")  # Where they look out to sea for as long as it takes.
	away("cat").go_down()
	await until(func() -> bool: return phones.cat.main.shore != null and phones.cat.main.mode == phones.cat.main.Mode.VISITING, "Cat goes down to the beach", 40.0)
	hush("cat")
	hike("cat").go_to()
	await until(func() -> bool: return hike("cat").on, "and after them", 60.0)
	await until(func() -> bool: return absf(hike("cat").s - hike("ann").s) < 2.0 and hike("cat").stop == hike("ann").stop, "and is with them at once", 15.0)
	await wait(1.0)
	check([0, 1, 2].all(func(l: int) -> bool: return [hike("ann")._lane, hike("ben")._lane, hike("cat")._lane].has(l)), "three side by side")
	await picture("ann", "h_three")
	hike("ann").next_step().do.call()
	await wait(1.0)
	hike("ben").leave()
	await until(func() -> bool: return not hike("ann")._friends.has("ben"), "Ann sees Ben go")
	await wait(1.0)
	check(phones.ben.main.shore != null and phones.ben.main.shore.place == "long_sand", "he is back on the beach")
	check(hike("ann").on and hike("cat").on, "the others walk on")


func the_end() -> void:
	hike("ann").stop = ""
	hike("ann")._mine_for = 3.0
	hike("ann").s = CoastPath.long() - 4.0
	hike("ann")._tell()
	await until(func() -> bool: return hike("ann").stop == "end", "they come to the end", 20.0)
	await until(func() -> bool: return not hike("ann").on and not hike("cat").on, "and off the path", 60.0)
	await until(func() -> bool: return phones.ann.main.shore != null and phones.ann.main.shore.place == "river_mouth", "Ann is at River Mouth", 30.0)
	await wait(6.0)
	for who: String in ["cat", "ben"]:
		print(who, " mode ", phones[who].main.mode, " shore ", phones[who].main.shore.place if phones[who].main.shore else "-", " away ", phones[who].main.together.away.on())
	check(CoastWalk.walks(phones.ann.sim).size() == 1, "she has a page of it")
	check(CoastWalk.walks(phones.ann.sim)[0].with.size() == 2, "with both who were there: %s" % [CoastWalk.walks(phones.ann.sim)[0].with])
	check(CoastWalk.walks(phones.cat.sim).size() == 1, "and so has Cat")
