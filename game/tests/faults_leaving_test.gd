extends "res://tests/evening_kit.gd"
## Faults in the rooms ashore and the door lamp when the player leaves in some other way than by the door: the phone put
## away, the game closed, or a step back.


## A story seen to its end was only counted by the door. With the phone put away or closed inside, Nell's never began.
func case_a_story_counts_however_they_leave() -> void:
	Story.switch(false)  # With it a room is told about in its own part.
	var ends := {"hut": ["told:hut", "long_sand"], "boathouse": ["told:boathouse", "river_mouth"], "bath": ["told:bath", "river_mouth"], "house": ["told:shell", "grass_shoulder"], "chamber": ["told:below", "sounding_caves"]}
	var all_seen := func(id: String) -> void: Calm.part(sim, id).merge({"told": 3, "seen": true} if id == "boathouse" else {"told": 3}, true)
	for id: String in ends:
		await quiet_home([], [], ends[id][1])
		sim.state.steps_seen.erase(ends[id][0])
		await go_ashore()
		var it := pastime(id)
		it.start()
		await wait(0.5)
		all_seen.call(id)
		check(not sim.seen(ends[id][0]), id + ": not while they are still inside")
		await put_away(1.0)
		await wait(1.0)
		check(not it.on and sim.seen(ends[id][0]), id + ": it counts when the phone is put away in there")
	await quiet_home()
	for id: String in ends:  # A home that was left like that by an earlier build.
		sim.state.steps_seen.erase(ends[id][0])
		all_seen.call(id)
	await close_and_open()
	for id: String in ends:
		check(sim.seen(ends[id][0]), id + ": and it is made good when the home opens")
	check(not pastime("chamber")._answered(), "the crab can still be heard down there")


## Back from the steamed-up wall, a touch on it said the tiles were plain, and the wiping couldn't go on.
func case_a_steamed_wall_can_be_gone_back_to() -> void:
	Story.switch(false)  # With it a room is told about in its own part.
	await quiet_home([], [], "river_mouth")
	Calm.part(sim, "bath").erase("told")
	await go_ashore()
	var it := pastime("bath")
	await begin(it)
	await wait(1.0)
	it._turn_tap()
	await until(func() -> bool: return it._wiping and not it._busy, "the tiles steam up", 20.0)
	it.back()
	await wait(3.0)
	check(it.on and not it._wiping, "one step back")
	main.hud.hush()
	await tap_at(on_screen(it._root.global_transform * BathModels.WALL))
	await wait(1.0)
	check(it._wiping and it._told() == 0, "a touch on the wall goes on with it")
	check(main.hud.toast_text() not in [it.words.dry] + it.words.pictures, "and nothing is told before it is wiped")
	it.leave()


## The lamp from the old shell goes out while they are ashore. If the game was closed there, it never lit itself again.
func case_the_door_lamp_welcomes_them_after_a_break() -> void:
	for how: String in ["put away", "closed"]:
		await quiet_home([["door_lamp", 3, 4]], [], "grass_shoulder")
		Calm.part(sim, "house").lamp = true
		check(sim.is_on(thing("door_lamp")), "it is lit")
		await go_ashore()
		check(not sim.is_on(thing("door_lamp")), "it is out while they are ashore")
		if how == "closed":
			await close_and_open()
		else:
			await put_away(1.0)
		await wait(1.0)
		while main.hud.is_open():
			main.hud.close()
			await wait(0.5)
		await wait(3.0)
		check(sim.is_on(thing("door_lamp")), how + " ashore: it lights itself once they are home")
	sim.switch(thing("door_lamp"))
	await close_and_open()
	await wait(4.0)
	check(not sim.is_on(thing("door_lamp")), "put out by hand at home, it stays out")
