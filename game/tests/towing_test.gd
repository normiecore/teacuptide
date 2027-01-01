extends "res://tests/home_base.gd"
## Moving onto the shell that was raised at the bay, by touch: asking for it there, the crab towing it, and moving in at Long Sand
## (play/towing.gd, play/bank_shells.gd, play/new_shell.gd). The rules are tried in raising_test, and the carrying in moving_play_test.
##   scripts/test.py towing

const N := 6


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
		var at := Towing.where(N, i / 100.0, crab[0], crab[1]).origin
		var off := Vector2(at.x - crab[0].x, at.z - crab[0].z).length()
		if off < 24.0 or at.distance_to(Towing.where(N, (i - 1) / 100.0, before[0], before[1]).origin) > 12.0:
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
