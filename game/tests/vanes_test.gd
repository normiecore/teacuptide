extends "res://tests/pastime_kit.gd"
## The old shell on Grass Shoulder, played with a thumb: three weathervanes to turn, the front door, who knocks at it, and
## the lamp to take home.

var vanes: Pastime
var hill: Shore


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func play() -> void:
	vanes = pastime("vanes")
	light("dusk" if wants("dusk") and not only.is_empty() else "day")
	sim.state.secrets.append("s_old_shell")
	if wants("home"):
		await at_home()
	sim.state.choices.c_garden = "wild"
	await stand_on("grass_shoulder")
	hill = main.shore
	hill.show_life(sim)
	await wait(1.0)
	main.hud.hush()
	if wants("vanes"):
		await the_vanes()
	if wants("inside"):
		await inside()
	if wants("rest"):
		await the_rest()


func the_vanes() -> void:
	main.walker.enter(Vector2i(8, 10), hill.at, hill.can_walk)
	main.view.reframe("vanes")
	await wait(3.0)
	await picture("before")
	for i in [1, 0, 2]:
		main.view.reframe("vanes")
		await wait(3.5)
		await tap_at(on_screen(hill.to_global(vanes.top(i) + Vector3(0, 0.2, 0))))
		await until(func() -> bool: return vanes.on, "a touch on vane %d goes to it" % (i + 1), 20.0)
		await wait(2.0)
		await picture("vane_%d" % (i + 1))
		var tries := 0
		while not vanes.is_right(i) and tries < 40:
			tries += 1
			await stroke([Vector2(110, 430), Vector2(270, 436)], 0.5)
			await wait(1.2)
		check(vanes.is_right(i), "vane %d agrees" % (i + 1))
		print("vane %d took %d strokes" % [i + 1, tries])
		await wait(1.0)
		await picture("right_%d" % (i + 1))
		await until(func() -> bool: return not vanes.on, "and lets them go", 10.0)
		await wait(1.0)
	for k in 6:
		await wait(0.8)
		await picture("gust_%d" % k)
	await until(func() -> bool: return vanes.is_open() and not vanes._busy, "the door shows", 20.0)
	await wait(1.0)
	await picture("open")
	check(sim.seen("shell_open"), "and is kept")


## A touch on something in the room, from where the view is now.
func touch_in(at: Vector3) -> void:
	await tap_at(on_screen(pastime("house")._root.global_transform * at))


func inside() -> void:
	var house := pastime("house")
	if not vanes.is_open():
		vanes.kept().merge({"right": [true, true, true], "open": true}, true)
		sim.mark_seen("shell_open")
		vanes.begin()
	main.walker.enter(Vector2i(8, 9), hill.at, hill.can_walk)
	main.hud.close()
	await wait(3.0)
	await tap_at(on_screen(hill.to_global(VaneModels.DOOR + Vector3(0, 0.55, 0))))
	await until(func() -> bool: return house.on, "a touch on the door goes in", 20.0)
	await wait(2.5)
	await picture("room")
	await touch_in(OldHouseModels.NAIL + Vector3(0, -0.35, 0))
	await wait(3.0)
	check(not main.hud.is_open(), "the lamp isn't offered yet")
	for i in 3:
		await until(func() -> bool: return house._waits, "somebody knocks", 30.0)
		await wait(0.4)
		if i == 0:
			await picture("knock")
			await wait(1.5)
		if i == 1:  # A thumb does as well as a touch.
			await stroke([on_screen(house._root.global_transform * (OldHouseModels.DOOR + Vector3(0.6, 0, 0))), on_screen(house._root.global_transform * (OldHouseModels.DOOR + Vector3(-0.7, 0, 0)))], 0.8)
		else:
			await touch_in(OldHouseModels.DOOR)
		await until(func() -> bool: return house.told() == i + 1, "evening %d is seen" % (i + 1), 15.0)
		await wait(3.6)
		await picture("evening_%d" % (i + 1))
		await touch_in(OldHouseModels.DOOR)
		await wait(1.0)
		await picture("waves_%d" % (i + 1))
		await wait(2.0)
		if i == 2:
			await wait(6.0)
		await tap_at(on_screen(house._root.global_transform * Vector3(0.3, 0, 1.4)))
		await until(func() -> bool: return house._ajar == 0.0, "and the door shuts", 25.0)
		await wait(2.0)
		if i == 0:
			check(house._lit == 1.0, "the lamp has lit itself")
			await picture("lit")
	await touch_in(OldHouseModels.NAIL + Vector3(0, -0.35, 0))
	await until(func() -> bool: return main.hud.is_open(), "now the lamp comes off its nail", 12.0)
	await wait(0.5)
	await picture("asks")
	house._take()
	await wait(3.0)
	await picture("taken")
	check(sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == "door_lamp"), "and is in the satchel")
	house.back()
	await until(func() -> bool: return not house.on, "the way out", 10.0)
	await wait(1.5)
	await picture("back_out")
	check(sim.seen("told:shell"), "and it is all told")
	check(main.shore == hill and main.walker.tile == Vector2i(8, 8), "in front of the door")


func the_rest() -> void:
	var doors := pastime("doors")
	main.walker.enter(Vector2i(6, 7), hill.at, hill.can_walk)
	main.hud.close()
	main.view.reframe(main.ashore.shot())
	await wait(4.0)
	await picture("beside")
	await tap_at(on_screen(hill.to_global(doors._homes[2].origin)))
	await until(func() -> bool: return doors.on, "a touch goes to look", 15.0)
	await wait(2.0)
	await picture("close")
	for i in 5:
		await tap_at(on_screen(hill.to_global(doors._homes[i].origin)))
		await wait(1.0)
	await wait(0.8)
	await picture("in")
	check(doors._stays.all(func(s: float) -> bool: return s > 0.0), "all of them come")
	doors.back()
	await wait(1.0)
	check(not doors.on and main.person.visible, "and it can be left")


## The lamp goes out when they go, and lights itself when they are back.
func at_home() -> void:
	var house := pastime("house")
	house.kept().lamp = true
	var lamp := put("door_lamp", main.free_tile_near(Vector2i(3, 4)))
	await wait(2.0)
	check(sim.is_on(lamp), "it is lit when it is put down")
	main.uses.touch(lamp, Vector2.ZERO)
	await until(func() -> bool: return not sim.is_on(lamp), "a touch puts it out", 6.0)
	main.uses.touch(lamp, Vector2.ZERO)
	await until(func() -> bool: return sim.is_on(lamp), "and lights it", 6.0)
	await picture("lamp_home")
	await stand_on("grass_shoulder")
	await wait(1.0)
	check(not sim.is_on(lamp), "it is out while they are ashore")
	main.ashore.go_up()
	await quickly(func() -> bool: return main.mode == main.Mode.HOME, "going up again")
	main.hud.close()
	await until(func() -> bool: return sim.is_on(lamp), "and has lit itself when they are home", 20.0)
	await wait(1.0)
	await picture("lamp_welcome")
	house.kept().lamp = false
