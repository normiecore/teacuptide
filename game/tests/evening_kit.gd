extends "res://tests/faults.gd"
## Going into the string, the listening shell, the plug and the chamber, and what must be so outside them afterwards.

const WHERE := {"shell": "long_sand", "string": "grass_shoulder", "plug": "washing_cove", "chamber": "sounding_caves"}


func pastime(id: String) -> Pastime:
	return main.pastimes.named(id)


## Ashore, at the place of one of these.
func ashore_for(id: String, change := Callable()) -> Pastime:
	await quiet_home([], [], WHERE[id])
	if id == "chamber" and "s_marks" not in sim.state.secrets:
		sim.state.secrets.append("s_marks")
	if change.is_valid():
		change.call()
	await go_ashore()
	return pastime(id)


## Somebody who came home with a giant in both arms sees it down the barnacle first. Nobody can go ashore during that.
func go_ashore() -> void:
	if not Fishing.giant(sim).is_empty():
		await until(func() -> bool: return main.pastimes.is_on(), "the giant is taken to the barnacle", 20.0)
		main.pastimes.now.back()
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "going ashore", 60.0)
	await wait(1.0)


func begin(it: Pastime) -> void:
	if it.id == "chamber":
		it.enter(main.shore)
	else:
		it.start()
	await until(func() -> bool: return it.on, "%s begins" % it.id, 30.0)


## As far in as that: 0 just begun, 1 on the way, 2 there.
func go_in(it: Pastime, far: int) -> void:
	await begin(it)
	await wait(1.0)
	if far == 0 or it.id == "chamber":
		return
	for i in 60:
		var from := Vector2(200, 300) if it.id == "string" else Vector2(200, 620)
		await drag(from, from + Vector2(0, 260 if it.id == "string" else -260))
		await wait(0.2)
		if it.stage >= far:
			break
	check(it.stage >= far, "%s gets to stage %d" % [it.id, far])


## Everything outside is as it was, and the player stands on their own feet somewhere.
func check_outside(what: String) -> void:
	check(not main.pastimes.is_on(), what + ": nothing is being done")
	check(main.look._outside and main.weather.visible, what + ": there is a sky")
	check(main.person.is_visible_in_tree(), what + ": the player can be seen")
	check(main.mode in [main.Mode.HOME, main.Mode.SHORE], what + ": in the garden or ashore")
	check(main.person.get_parent() == (main.shore if main.shore else main.home), what + ": where they belong")
	var string: Pastime = pastime("string")
	check(string._cloud.visible and string._line.visible and not (is_instance_valid(string._door) and string._door.visible), what + ": the string hangs from its cloud")
	check(pastime("plug")._rest.visible, what + ": the plug is in its pool")
	for id: String in ["shell", "plug"]:
		var room: Node3D = pastime(id)._inside if id == "shell" else pastime(id)._well
		check(not (is_instance_valid(room) and room.visible), what + ": nobody sees the inside of the " + id)
	check(pastime("chamber")._root == null, what + ": the chamber is put away")
	check(main.pastimes._shown == {} or not main.pastimes.is_on(), what)
