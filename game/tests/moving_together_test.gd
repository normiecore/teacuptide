extends "res://tests/together_test.gd"
## The giant crab changes its shell while friends are there: one in the garden and one down on the beach. They see the new shell,
## stand on its ground and not in it, and nobody is left behind (play/moving_day.gd, friends/mirror.gd). Alone: moving_play_test.gd.
##   scripts/test.py moving_together


func _initialize() -> void:
	await set_up(["ann", "ben", "cat"])
	await play([start, one_is_down, it_moves, both_know, ground_goes_up, painted])
	finish("Moving together test")


func home_for(who: String) -> Dictionary:
	var state := super(who)
	if who == "ann":
		state.crab.place = Moving.PLACE
		state.crab.next_place = "river_mouth"
		state.home.terraces = ["terrace_1", "terrace_2", "terrace_3", "terrace_4"]
		state.steps_seen.append_array([Moving.FOUND, Moving.LOOKED])
	return state


func start() -> void:
	await gather(["ben", "cat"])
	check(Moving.is_there(phones.ann.sim) and phones.ann.main.new_shell.is_out(), "the empty shell lies there")


func one_is_down() -> void:
	phones.cat.main.together.away.go_down()
	await until(func() -> bool: return phones.cat.main.shore != null and company("ann").people.cat.place == Together.BEACH, "Cat goes down to the beach", 40.0)


func it_moves() -> void:
	phones.ann.main.moving_day.begin()
	await until(func() -> bool: return phones.ann.main.moving_day.on, "Ann's crab changes its shell", 20.0)
	await until(func() -> bool: return not phones.ann.main.moving_day.on, "and all of it is carried up", 200.0)


## How high somebody stands, less how high the ground under them is.
func over_ground(who: String) -> float:
	var main: Node = phones[who].main
	var home: Home = main.home if who == "ann" else main.together.away.home
	return main.person.position.y - home.tile_middle(main.walker.tile).y


func both_know() -> void:
	for who: String in ["ben", "cat"]:
		await until(func() -> bool: return Shell.is_second(away(who).sim.state), "%s's phone has the new shell" % who)
		check(away(who).sim.state.home.terraces.size() == phones.ann.sim.state.home.terraces.size(), "and all of its ground, for %s" % who)
	await until(func() -> bool: return is_equal_approx(phones.ben.main.crab.grown, 3.0), "Ben sees the larger crab")
	check(absf(over_ground("ben")) < 0.05, "Ben stands on the ground: %.2f" % over_ground("ben"))
	var ben: PersonModel = company("ann").people.ben.person
	check(ben.position.distance_to(phones.ben.main.person.position) < 0.3, "Ann sees Ben where he is: %s, %s" % [ben.position, phones.ben.main.person.position])
	check(phones.cat.main.shore != null, "Cat is still on the beach")
	check(phones.cat.main.new_shell.left != null and phones.cat.main.new_shell.empty == null, "where the old shell lies")
	phones.cat.main.together.away.go_up()
	await until(func() -> bool: return phones.cat.main.shore == null and phones.cat.main.mode == phones.cat.main.Mode.VISITING, "and comes back up", 40.0)
	await wait(1.0)
	check(absf(over_ground("cat")) < 0.05, "onto the new ground: %.2f" % over_ground("cat"))
	await picture("ben", "new_shell")


func ground_goes_up() -> void:
	var main: Node = phones.ben.main
	var to := Vector2i(1, -2)  # On the second terrace.
	main.walker.go([to] as Array[Vector2i], true)
	await until(func() -> bool: return not main.walker.is_walking() and phones.ann.sim.terrace_of(main.walker.tile) != Shell.FIXED, "Ben goes up a step", 20.0)
	var level: String = phones.ann.sim.terrace_of(main.walker.tile)
	check(Shell.step(phones.ann.sim, level, 1), "Ann raises the ground he stands on, " + level)
	phones.ann.main.home.refresh()
	await until(func() -> bool: return Shell.steps(away("ben").sim.state, level) == 1, "his phone hears of it")
	await wait(1.5)
	check(absf(over_ground("ben")) < 0.05, "and he goes up with it: %.2f" % over_ground("ben"))
	var seen: PersonModel = company("ann").people.ben.person
	check(absf(seen.position.y - phones.ben.main.person.position.y) < 0.1, "where Ann sees him: %s, %s" % [seen.position, phones.ben.main.person.position])
	var ann: Node = phones.ann.main
	level = phones.ann.sim.terrace_of(ann.walker.tile)
	if level != Shell.FIXED:
		Shell.step(phones.ann.sim, level, 1)
		ann.home.refresh()
		await wait(1.5)
		check(absf(over_ground("ann")) < 0.05, "Ann goes up with hers: %.2f" % over_ground("ann"))


func painted() -> void:
	Shell.set_paint(phones.ann.sim, 0, "plum")
	await until(func() -> bool: return Shell.paint(away("ben").sim.state)[0] == "plum", "Ben sees the paint")
