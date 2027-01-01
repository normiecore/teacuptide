extends "res://tests/home_base.gd"
## Moving onto the shell that was raised at the bay, by touch: asking for it there, the crab towing it, and moving in at Long Sand
## (play/towing.gd, play/bank_shells.gd, play/new_shell.gd). The rules are tried in raising_test, and the carrying in moving_play_test.
##   scripts/test.py towing

const N := 6


func _init() -> void:
	Story.switch(false)  # About what the story replaced. With it: story_part_N_test.gd.


func play() -> void:
	CrabWalk._depart(sim, main.clock.now() - 90000.0)
	sim.state.crab.next_place = Bay.PLACE
	CrabWalk._arrive(sim, main.clock.now() - 1000.0)
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	sim.state.bag.seeds.sea_daisy = 5
	put("table", Vector2i(2, 2))
	main.home.refresh()
	for x in 3:
		Raising.plant(sim, N, Vector2i(x * 2, 1), "seed", "sea_daisy", main.clock.now() - 9000000.0)
	main.ashore.go_down()
	await by_then(func() -> bool: return main.mode == main.Mode.SHORE and main.bank_shells.all_there() and main.ashore.is_dressed(), 40.0)
	main.bank_shells.ask(N)
	check(not answers().has(main.words.bay.tow), "nothing is taken anywhere before its day")
	main.hud.close()
	sim.mark_seen(Moving.DAY)
	await by_then(func() -> bool: return Raising.size(sim) == Raising.BY_THEN and not main.bank_shells.on(), 60.0)
	check(Raising.size(sim) == Raising.BY_THEN, "it grows until it is as large as it has to be: %d" % Raising.size(sim))
	await wait(0.5)
	main.bank_shells.ask(N)
	check(answers().has(main.words.bay.tow), "then it can be taken along")
	pick(main.words.bay.tow)
	check(not Raising.is_towed(sim) and main.bank_shells.shells.has(N), "it stays on its bank until the crab sets off")
	await by_then(func() -> bool: return answers().has(main.words.steps.set_off), 60.0)
	pick(main.words.steps.set_off)
	await by_then(func() -> bool: return sim.is_walking(), 20.0)
	await wait(0.5)
	check(Raising.is_towed(sim) and main.towing.shell != null and not main.bank_shells.shells.has(N), "the crab has it in tow")
	check(not sim.turn_back(main.clock.now()), "and doesn't turn round with it")
	sim.state.crab.walk_started_utc = main.clock.now() - CrabWalk.walk_seconds(sim) * 0.5
	await wait(3.0)
	var gap: float = main.towing.shell.global_position.distance_to(main.crab.global_position)
	check(gap > 20.0 and gap < 40.0, "it comes along behind: %.1f m" % gap)
	for i in range(12, 101):  # It is never where the crab is, nor does it leap.
		var crab: Array = Bay.crab_pose(Bay.PLACE, i / 100.0)
		var before: Array = Bay.crab_pose(Bay.PLACE, (i - 1) / 100.0)
		var at := Towing.where(N, i / 100.0, crab[0], crab[1], Raising.BY_THEN).origin
		var off := Vector2(at.x - crab[0].x, at.z - crab[0].z).length()
		if off < 24.0 or at.distance_to(Towing.where(N, (i - 1) / 100.0, before[0], before[1], Raising.BY_THEN).origin) > 12.0:
			check(false, "at %d of 100 it is %.1f m from the crab" % [i, off])
	sim.state.crab.walk_started_utc = main.clock.now() - CrabWalk.walk_seconds(sim) * 1.01
	await by_then(func() -> bool: return not main.crab_is_moving() and main.new_shell.is_out(), 60.0)
	check(main.towing.shell == null and main.new_shell.is_out() and sim.seen(NewShell.TOWED), "and lies off Long Sand: %s" % [[sim.state.crab.place, sim.state.crab.next_place, sim.is_walking(), main.towing.shell, main.new_shell.empty, main.view.global_position, sim.walk_progress(main.clock.now())]])
	check(main.new_shell.empty.home.things.size() == 3, "with what was planted on it")
	main.hud.close()
	main.new_shell.ask()
	pick(main.words.new_shell.look)
	await by_then(main.new_shell.on, 10.0)
	check(main.new_shell.on() and main.new_shell.sim.state.home.plants.size() >= 3, "the home is seen on it")
	await wait(1.0)
	main.new_shell.tapped()
	await wait(1.0)
	pick(main.words.new_shell.move)
	await wait(0.5)
	pick(main.words.new_shell.move)
	await by_then(func() -> bool: return Shell.nth(sim.state) == N, 20.0)
	check(Shell.nth(sim.state) == N and sim.seen(Moving.MOVED) and sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "table"), "and then it is home")
	await wait(1.0)
	check(main.crab_pose()[0].distance_to(main.crab.position) < 6.0 and not main.new_shell.is_out(), "with nothing left off the beach but the old one")
	await _again(sim)


## Another is raised later, and the one that they leave is at the bay at once, without the game being opened again.
func _again(sim: Sim) -> void:
	const NEXT := 3
	main.moving_day.finish()
	check(Raising.plant(sim, NEXT, Vector2i(1, 2), "seed", "sea_daisy", main.clock.now()) and Raising.tow(sim), "another can be taken later")
	await by_then(func() -> bool: return main.new_shell.is_out(), 30.0)
	check(main.new_shell.before_moving() == main.words.new_shell.sure_again, "the one from the bay can be lived on again")
	sim.state.shell.nth = 2
	check(main.new_shell.before_moving() == main.words.new_shell.sure_last, "and of the older one they hear first that it can't")
	sim.state.shell.nth = N
	main.moving_day.begin()
	await by_then(func() -> bool: return Shell.nth(sim.state) == NEXT and main.moving_day.on, 30.0)
	check(main.moving_day._lies.is_empty() and main.moving_day._again, "the second moving day is the short one")
	main.moving_day.finish()
	check(main.bank_shells.shells.is_empty(), "what lies at the bay is put down afresh")
	sim.state.crab.merge({"place": "bay", "next_place": "long_sand", "state": "resting"}, true)
	var at: Array = main.crab_pose()
	main.crab.jump_to(at[0], at[1])
	await by_then(func() -> bool: return main.bank_shells.all_there(), 40.0)
	var there: Dictionary = main.bank_shells.shells
	check(there.has(N) and not there.has(NEXT), "the one they left lies on its bank: %s" % [there.keys()])
	check(there.has(N) and there[N].home.things.size() == Raising.plants(sim, N).size() and not Raising.plants(sim, N).is_empty(), "with its plants")


func answers() -> Array:
	return main.hud.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree()).map(func(b: Button) -> String: return b.text)


func pick(label: String) -> void:
	for b: Node in main.hud.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == label:
			b.pressed.emit()
			return
	check(false, "there is an answer '%s' among %s" % [label, answers()])


func by_then(what: Callable, most: float) -> void:
	var t := 0.0
	while not what.call() and t < most:
		await wait(0.5)
		t += 0.5
