extends "res://tests/pastime_kit.gd"
## The listening shell: begun by touching it, gone into, played with, left, and found again.

var it: Pastime


func play() -> void:
	it = pastime("shell")
	if pictures:
		await _pictures()
		return
	_choosing()
	await _went_in()
	await _all()
	await _let_go()


## Never the same twice running, a seldom one first, every one sooner or later, and no long run of everyday ones.
func _choosing() -> void:
	var seen: Array = []
	var dry := 0
	for i in 400:
		var id := ShellRooms.choose(seen)
		if i == 0:
			check(ShellRooms.kind(id) == 1, "the first is a seldom one")
		check(seen.is_empty() or id != seen[-1], "not the same twice running")
		dry = dry + 1 if ShellRooms.kind(id) == 0 else 0
		check(dry <= ShellRooms.DRY, "not too many everyday ones running")
		seen.append(id)
	for id: String in ShellRooms.ALL:
		check(id in seen, "%s comes sooner or later" % id)


## By touching it on the beach, then sliding a thumb.
func _went_in() -> void:
	await stand_on("long_sand")
	check(not it.idea().is_empty(), "Nipper can mention it")
	var touched := on_screen(it._shell.to_global(Vector3(-0.1, 0.85, 0)))
	await until(func() -> bool: return not main.close.who_is_about([main.person]).is_empty(), "somebody is about")
	var somebody: Node3D = main.close.who_is_about([main.person])[0]
	var stands := func() -> void: if is_instance_valid(somebody): somebody.global_position = it._mouth() + Vector3(0.5, 0.3, -2.0)
	process_frame.connect(stands)
	await tap_at(touched)
	await until(func() -> bool: return it.on, "a touch begins it")
	await wait(1.0)
	check(it.stage == it.LISTENING, "it waits to be gone into")
	check(not somebody.visible, "whoever stands between is left out of the picture")
	process_frame.disconnect(stands)
	for i in 14:
		if it.goal == 1.0:
			break
		await stroke([Vector2(200, 620), Vector2(200, 420)], 0.3)
		await wait(0.5)
	await until(func() -> bool: return it.stage == it.THERE, "a thumb slides all the way in")
	check(ShellRooms.kind(it.found) == 1, "a seldom one the first time")
	check(it.kept().seen == [it.found], "which one is kept")
	await wait(20.0)
	check(it.on and it.stage == it.THERE, "nothing runs out while nobody touches it")


## Every room plays, is touched everywhere, and is left cleanly.
func _all() -> void:
	for id: String in ShellRooms.ALL:
		it.show_room(id)
		check(it.room.spots.size() > 0, "%s can be touched" % id)
		await wait(0.4)
		for i in it.room.spots.size():
			await tap_at(on_screen(it.room.to_global(it.room.spot(i))))
			it.room.touch(i)
			await wait(0.2)
		await wait(4.0)
	it.show_room("band")
	await wait(0.2)
	it.room.touch(1)
	check(it.room.plays[1], "one more plays along")
	it.room.touch(1)
	check(not it.room.plays[1], "and rests again")
	it.show_room("train")
	it.room.touch(0)
	await until(func() -> bool: return it.room.waits > 0.0, "the train stops when asked")
	await until(func() -> bool: return it.room.waits <= 0.0, "and goes on")


## Leaving halfway, while it is still dark, with less movement, and by a touch the phone took away.
func _let_go() -> void:
	main.pastimes.leave()
	await wait(1.0)
	check(it.stage == it.LISTENING and not it._inside.visible and it.found == "", "it is put away")
	check(main.view.turn == 0.0 and main.mode == main.Mode.SHORE, "and one is back on the beach")
	await _start()
	it._go(0.2)
	await wait(0.05)
	main.pastimes.leave()
	await wait(1.0)
	check(it.stage == it.LISTENING and not it._inside.visible, "left at once")
	await _start()
	check(it.on, "and begun again")
	var up := InputEventScreenTouch.new()
	up.pressed = true
	it.touched(up)
	var gone := InputEventScreenTouch.new()
	gone.canceled = true
	it.touched(gone)
	check(it.stage == it.LISTENING, "a touch the phone took away does nothing")
	main.view.still = true
	it._go(0.1)
	await wait(1.5)
	check(it.stage == it.THERE, "with less movement it is there at once")
	main.view.still = false
	main.pastimes.leave()
	await wait(1.0)


func _start() -> void:
	main.pastimes.leave()
	await wait(0.5)
	if main.shore == null:
		await stand_on("long_sand")
	main.walker.enter(it.STAND, main.shore.at, main.shore.can_walk)
	it.start()


func _pictures() -> void:
	it.kept().told = true
	light(OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day")
	if wants("place"):
		await stand_on("long_sand")
		await wait(3.0)
		await picture("place_0")
	if wants("in"):
		await _start()
		await wait(3.0)
		await picture("in_0")
		it._go(0.01)
		await wait(1.2)
		for i in 7:
			await picture("in_%d" % (i + 1))
			it._go(0.17)
			await wait(1.4)
	for id: String in ShellRooms.ALL:
		if not wants("rooms") and not id in only:
			continue
		if it.stage != it.THERE:
			await _start()
			it._go(0.1)
			await wait(0.6)
			it.into = 0.995
			it.goal = 1.0
			await until(func() -> bool: return it.stage == it.THERE, "in there")
		it.show_room(id)
		await wait(2.0)
		await picture("%s_0" % id)
		for i in 3:
			it.room.touch(i % it.room.spots.size())
			await wait(1.3)
			await picture("%s_%d" % [id, i + 1])
	if wants("film"):
		await stand_on("long_sand")
		await wait(3.0)
		film("shell")
		await wait(1.0)
		await tap_at(on_screen(it._shell.to_global(Vector3(-0.1, 0.85, 0))))
		await until(func() -> bool: return it.on, "it begins")
		await wait(2.0)
		it.kept().seen = ["moon", "reader"]
		for i in 14:
			if it.stage == it.THERE or it.goal == 1.0:
				break
			await stroke([Vector2(210, 620), Vector2(205, 420)], 0.4)
			if it.found != "" and it.found != OS.get_environment("WHICH"):
				it.show_room(OS.get_environment("WHICH"))
			await wait(0.8)
		await until(func() -> bool: return it.stage == it.THERE, "it arrives")
		await wait(2.5)
		for i in it.room.spots.size():
			await tap_at(on_screen(it.room.to_global(it.room.spot(i))))
			await wait(0.5)
		await wait(5.0)
		for id: String in ["moon", "reader", "train"]:
			main.view.blink()
			await wait(0.2)
			it.show_room(id)
			await wait(2.0)
			await tap_at(on_screen(it.room.to_global(it.room.spot(0))))
			await wait(8.0 if id == "train" else 5.0)
		cut()
