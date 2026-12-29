extends "res://tests/alongside_test.gd"
## The river with friends: up in baskets one behind another, down side by side, and over the fall. Ann lives here, Ben and
## Cat are over. Ben is on the beach, and Cat stays in the garden.
##   godot --headless --path game -s res://tests/kayak_together_test.gd


func _initialize() -> void:
	OS.set_environment("PLACE", "river_mouth")
	await set_up(["ann", "ben", "cat"])
	await play([start, down_there, together, apart, rubbish])
	finish("Kayak together test")


func kayak(who: String) -> Pastime:
	return pastime(who, "kayak")


func stand(who: String) -> void:
	var main: Node = phones[who].main
	var spot: Vector2i = kayak(who)._part().spot("rope") + Vector2i(1, 0 if who == "ann" else 1)
	main.walker.enter(spot, main.shore.at, main.shore.can_walk)


func together() -> void:
	light("day", 12.0)
	stand("ann")
	stand("ben")
	for i in 3:
		Named.do(phones.ann.sim, "monty", "rope", 0.0)
	await wait(1.5)
	hush("ann")
	hush("ben")
	kayak("ann").start()
	await until(func() -> bool: return with("ben").who.get("ann", "") == "kayak" and kayak("ben")._friends.get("ann", {}).get("g", 0) == kayak("ben").BASKET, "Ben sees Ann sit in the basket")
	await until(func() -> bool: return phones.ben.main.together.answers.is_up(), "and is offered to come")
	hush("ben")
	kayak("ben").arrive()
	await until(func() -> bool: return kayak("ben").on and kayak("ann")._with(kayak("ann").BASKET), "he sits in one too")
	check(kayak("ann")._which != kayak("ben")._which, "his own")
	await wait(1.0)
	await picture("ann", "k_baskets")
	kayak("ann").next_step().do.call()
	await until(func() -> bool: return kayak("ben").stage == kayak("ben").UP, "Ann goes up, and Ben with her")
	await wait(5.0)
	await picture("ben", "k_up")
	var theirs: Vector3 = phones.ben.main.together.company.people.ann.person.global_position
	check(theirs.y > 8.0, "each sees the other on the rope: %.1f" % theirs.y)
	await until(func() -> bool: return kayak("ben").stage == kayak("ben").LANDING and kayak("ann").stage == kayak("ann").LANDING, "both are up there", 40.0)
	await wait(1.5)
	await picture("ann", "k_landing")
	kayak("ben").next_step().do.call()
	await until(func() -> bool: return kayak("ann").stage == kayak("ann").RUN, "Ben pushes off, and Ann with him")
	await wait(9.0)
	await picture("ann", "k_run")
	var gap := absf(kayak("ann")._friends.ben.boat.s - kayak("ben").boat.s)
	check(gap < 2.5, "Ann sees Ben where he is, near enough: %.1f m" % gap)
	kayak("ben").touched(_drag(120.0))
	await until(func() -> bool: return kayak("ben").stage == kayak("ben").POOL and kayak("ann").stage == kayak("ann").POOL, "and both come over the fall", 150.0)
	await wait(1.0)
	await picture("ben", "k_pool")
	check(int(phones.ann.sim.state.quiet.kayak.runs) == 1 and int(phones.ben.sim.state.quiet.kayak.runs) == 1, "each keeps their own count")
	check(not phones.ben.sim.state.quiet.kayak.has("got"), "and what lies on the river belongs to whoever lives here")


func _drag(by: float) -> InputEvent:
	var e := InputEventScreenDrag.new()
	e.position = Vector2(200 + by, 600)
	return e


func apart() -> void:
	kayak("ben").leave()
	await until(func() -> bool: return not kayak("ann")._friends.has("ben"), "Ann sees Ben get out")
	var ben: Company.Guest = phones.ann.main.together.company.people.ben
	await wait(1.5)
	check(ben.person.grip.is_empty() and absf(ben.person.scale.x - 0.95) < 0.01, "with nothing in his hands")
	check(ben.person.global_position.y < 3.0, "and on the ground")
	kayak("ann").leave()
	await wait(1.0)
	check(not is_instance_valid(kayak("ben")._root), "nothing is left lying about")


func rubbish() -> void:
	kayak("ann").start()
	kayak("ben").start()
	await wait(1.0)
	for bad: Variant in NONSENSE:
		for key: String in ["g", "i", "r", "s", "u", "v", "l", "p", "all"]:
			kayak("ann").heard("ben", {"w": "kayak", "g": 4, "i": 1, key: bad})
			await process_frame
	check(kayak("ann").on, "nonsense from another phone does nothing")
	kayak("ann").leave()
	kayak("ben").leave()
	await wait(0.5)
