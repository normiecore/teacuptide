extends "res://tests/alongside_test.gd"
## Two friends on one bench with a view, and a cup in a hand that the other sees.
##   godot --headless --path game -s res://tests/benches_together_test.gd


func _initialize() -> void:
	OS.set_environment("PLACE", "sounding_caves")
	await set_up(["ann", "ben", "cat"])
	await play([start, down_there, side_by_side, a_cup_each, no_third, up_again])
	finish("Benches together test")


func benches(who: String) -> Pastime:
	return pastime(who, "benches")


func _one() -> Dictionary:
	return benches("ann").data.benches.filter(func(b: Dictionary) -> bool: return b.place == "sounding_caves")[0]


func _seen(eyes: String, friend: String) -> Company.Guest:
	return phones[eyes].main.together.company.people[friend]


func side_by_side() -> void:
	for who: String in ["ann", "ben"]:
		hush(who)
		benches(who).sit_on(_one())
		await until(func() -> bool: return benches(who).on and benches(who).sits(), who + " sits down", 40.0)
		await wait(1.5)
	check(benches("ann").lane != benches("ben").lane, "each has a side")
	for pair: Array in [["ann", "ben"], ["ben", "ann"]]:
		await until(func() -> bool: return _seen(pair[0], pair[1]).person.position.distance_to(phones[pair[1]].main.person.position) < 0.15, "%s sees %s beside them" % pair)
	await wait(1.0)
	await picture("ann", "bench_for_two")


func a_cup_each() -> void:
	Kitchen.give_bowl(phones.ben.sim, Cafe.drinks()[0])
	phones.ben.main.cooking.eat(phones.ben.main.cooking.to_drink())
	await until(func() -> bool: return _seen("ann", "ben").person.sipping and _seen("ann", "ben").person._bowl != null, "Ann sees the cup in Ben's hand")
	check(phones.ben.main.person.action == "sit", "he still sits")
	await wait(1.0)
	await picture("ann", "bench_and_cup")


func no_third() -> void:
	away("cat").go_down()
	await until(func() -> bool: return phones.cat.main.shore != null and phones.cat.main.mode == phones.cat.main.Mode.VISITING, "Cat comes down too", 40.0)
	await wait(1.0)
	hush("cat")
	benches("cat").sit_on(_one())
	await until(func() -> bool: return phones.cat.main.hud.toast_text() == phones.cat.main.words.what_next.benches.full, "a third is told that it is full", 40.0)
	check(not benches("cat").on, "and stays on their feet")


func up_again() -> void:
	for who: String in ["ben", "ann"]:
		phones[who].main.pastimes.leave()
	await until(func() -> bool: return not _seen("ann", "ben").person.sipping, "the cup is gone when he gets up")
	await wait(1.0)
	check(phones.ben.main.walker.tile != phones.ann.main.walker.tile, "each on a tile of their own")
	hush("cat")
	benches("cat").sit_on(_one())
	await until(func() -> bool: return benches("cat").on, "and now Cat can sit", 40.0)
	phones.cat.main.pastimes.leave()
