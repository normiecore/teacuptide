extends "res://tests/home_base.gd"
## The day the giant crab changes its shell, by touch: the empty shell off Long Sand, the look at the home on it, saying when,
## and everybody carrying (play/new_shell.gd, play/moving_day.gd). The rules are tried in shell_test.
##   scripts/test.py moving_play


func _init() -> void:
	Story.switch(false)  # About what the story replaced. With it: story_part_N_test.gd.


func play() -> void:
	Moving.data = Moving.data.duplicate(true)
	Moving.data.open = true
	rest_at("long_sand")
	await wait(1.0)
	check(main.new_shell.empty == null, "nothing lies there before its time")
	sim.mark_seen(Moving.FOUND)
	await wait(1.0)
	check(main.new_shell.empty != null and main.new_shell.empty.visible, "the empty shell lies off the beach")
	for at: Array in [["table", Vector2i(2, 2)], ["pot", Vector2i(4, 1)], ["shell_lamp", Vector2i(5, 3)], ["stool", Vector2i(1, 1)], ["pot", Vector2i(5, 1)]]:
		put(at[0], at[1])
	plant("sunflower", Vector2i(4, 3))
	plant("sea_daisy", Vector2i(1, 4))
	sim.state.people.nell = {"talks": 1}
	main.home.refresh()
	await looked_at()
	await moved_in()
	await gone_in()
	await cut_short()


func rest_at(place: String) -> void:
	sim.state.crab.place = place
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])


func pick(label: String) -> void:
	for b: Node in main.hud.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == label:
			b.pressed.emit()
			return
	check(false, "there is an answer '%s'" % label)


func looked_at() -> void:
	var w: Dictionary = main.words.new_shell
	var mid: Vector3 = main.new_shell.empty.global_transform * LoneShell.MIDDLE
	check(main.new_shell.tap(mid + Vector3(0, 30, -40), Vector3(0, -30, 40).normalized()), "a touch on it is felt")
	check(not main.new_shell.tap(mid + Vector3(0, 60, 0), Vector3.UP), "and one beside it isn't")
	await wait(0.5)
	check(main.hud.is_open() and main.hud.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text != w.move), "at first it can only be looked at")
	pick(w.look)
	await wait(4.0)
	check(main.new_shell.on() and main.mode == main.Mode.LOOKING and not main.home.visible and not Shell.is_second(sim.state), "the home is seen on it, and hasn't moved")
	check(main.new_shell.home.things.size() == main.home.things.size() and is_equal_approx(main.crab.grown, 3.0), "all of it")
	main.new_shell.tapped()
	await wait(1.0)
	check(not main.new_shell.on() and main.home.visible and main.mode == main.Mode.HOME and main.crab.grown < 3.0, "a touch brings the home back")
	pick(w.not_yet)
	await wait(0.5)
	check(not main.hud.is_open() and not Shell.is_second(sim.state), "not yet is an answer")


func moved_in() -> void:
	var w: Dictionary = main.words.new_shell
	var things := JSON.stringify(sim.state.home.items) + JSON.stringify(sim.state.home.plants)
	main.new_shell.ask()
	await wait(0.4)
	pick(w.move)
	await wait(0.4)
	pick(w.move)
	await wait(3.0)
	var day: MovingDay = main.moving_day
	check(day.on and Shell.is_second(sim.state) and main.home.is_on_its_shell(), "it has moved")
	check(JSON.stringify(sim.state.home.items) + JSON.stringify(sim.state.home.plants) == things, "and everything is where it was")
	check(main.save_file.kept().any(func(f: String) -> bool: return "moved_" in f and not Shell.is_second(SaveFile.decode(FileAccess.get_file_as_string(f)))), "the home from before is put by")
	check(Shell.is_second(SaveFile.new(main.save_file.path).read()), "and the new one is saved")
	var hidden: Array = day._left.keys()
	check(not hidden.is_empty() and hidden.all(func(uid: int) -> bool: return not main.home.things[uid].visible), "nothing has been brought up yet")
	await wait(5.0)
	check(main.mode == main.Mode.HOME, "then they are at home")
	if not day._lies.is_empty():
		var uid: int = day._lies.keys()[0]
		main.view.cut()
		await wait(0.3)
		check(day.tap(main.view.unproject_position(day._lies[uid].global_position + Vector3(0, 0.3, 0))), "a touch on what lies by the ladder")
		uid = day._mine
		await by_then(func() -> bool: return day._took == 1 or not day.on, 40.0)
		check(day._took == 1 and main.home.things[uid].visible, "takes it where it belongs")
	await by_then(func() -> bool: return not day.on, 120.0)
	check(not day.on and sim.state.home.items.all(func(i: Dictionary) -> bool: return House.is_house(i) or not main.home.things.has(int(i.uid)) or House.is_up(Sim.tile_of(i)) or main.home.things[int(i.uid)].visible), "in the end all of it is there")
	check(main.new_shell.empty == null and main.new_shell.left != null, "the old shell lies on the beach")


## Out along the planks and into the old one, where somebody lives by now.
func gone_in() -> void:
	sim.state.shell.old["in"] = ["mapmaker"]
	sim.state.people.mapmaker = {"talks": 1}
	Folk.of(sim).about.long_sand = []
	main.new_shell.anew()
	main.ashore.go_down()
	await by_then(func() -> bool: return main.mode == main.Mode.SHORE and main.new_shell.left != null, 20.0)
	var mid: Vector3 = main.new_shell.left.global_transform * LoneShell.MIDDLE
	check(main.new_shell.tap(mid + Vector3(0, 30, -40), Vector3(0, -30, 40).normalized()), "a touch on the old one is felt")
	var room: Pastime = main.pastimes.named("lodging")
	await by_then(func() -> bool: return room.on and room.somebody("mapmaker") != null, 60.0)
	check(room.on and room.somebody("mapmaker") != null, "they walk out to it and go in, and somebody is in")
	await wait(3.0)
	room._go_and_talk("mapmaker")
	await by_then(main.hud.is_open, 15.0)
	check(main.hud.is_open(), "who has something to say")
	main.hud.close()
	await wait(1.0)
	room.back()
	await by_then(func() -> bool: return not room.on and main.walker.tile == LodgingModels.FROM, 20.0)
	check(not room.on and main.walker.tile == LodgingModels.FROM and main.mode == main.Mode.SHORE, "and out again to the planks")
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await wait(1.0)


## Whatever else they begin, the home is whole for it.
func cut_short() -> void:
	sim.state.shell = Shell.fresh()
	sim.state.home.terraces = Shell.FIRST.keys()
	main.home.refresh()
	main.moving_day.begin()
	await by_then(func() -> bool: return main.moving_day.on and main.mode == main.Mode.HOME, 20.0)
	check(main.moving_day.on, "another time")
	var hidden: Array = main.moving_day._left.keys()
	main.build.open()
	await wait(0.6)
	check(not main.moving_day.on and hidden.all(func(uid: int) -> bool: return main.home.things[uid].visible), "building puts all of it there: %s, %s" % [main.moving_day.on, hidden.filter(func(uid: int) -> bool: return not main.home.things[uid].visible).map(func(uid: int) -> String: return sim.by_uid(uid).id)])
	main.build.close()


func by_then(what: Callable, most: float) -> void:
	var t := 0.0
	while not what.call() and t < most:
		await wait(0.5)
		t += 0.5
