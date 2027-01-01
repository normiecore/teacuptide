extends "res://tests/faults_animals_test.gd"
## Whoever speaks at home can be seen, wherever in the garden they have their place: in a box under the wall of a terrace, with
## flowers and trees all round, by day and by night, and with the player on any side of them.
## A penguin in his box used to be gone from the picture: the box stood in the way and was left out of it, and he with it.
##   scripts/test.py who_speaks

const AT := [[Vector2i(3, 2), 0], [Vector2i(0, 0), 0], [Vector2i(5, 0), 1], [Vector2i(0, 5), 3], [Vector2i(2, -4), 0], [Vector2i(5, 3), 2], [Vector2i(-2, -7), 1]]


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", "in_a_box,on_a_post,something_in_between")


func full_garden(things: Array, creature: String) -> void:
	var taken := {}
	for each: Array in things:
		taken[Vector2i(each[1], each[2])] = true
	var plants := []
	for x in range(-2, 7):
		for y in range(-10, 6):
			var t := Vector2i(x, y)
			var near := things.any(func(each: Array) -> bool: return maxi(absi(x - each[1]), absi(y - each[2])) == 1)
			if near and (x + 2 * y) % 3 != 0 and not taken.has(t):
				plants.append([["moonflower", "banksia", "sea_daisy", "ginger"][posmod(x * 3 + y, 4)], x, y])
	await garden(things, plants, func(s: Dictionary) -> void:
		s.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
		s.creatures[creature] = {"step": "settled", "since_utc": 0.0, "home_uid": null})
	main.home.show_animals()
	main.nipper._queue.clear()
	await wait(1.0)
	main.hud.hush()


## What can be seen of them from where the view is: 0 to 1.
func seen(node: Node3D) -> float:
	if not node.is_visible_in_tree():
		return 0.0
	var room := CloseUp.room_of(node)
	var near: Array = main.close._clear._shapes_near(room.get_center(), [node, node.get_parent()])
	var eye: Vector3 = main.view.global_position
	var across := Vector3(eye.z - room.get_center().z, 0, room.get_center().x - eye.x).normalized()
	var can := 0
	var all := 0
	for x: float in [-0.25, 0.0, 0.25]:
		for y: float in [0.4, 0.6, 0.8]:
			all += 1
			var at := Vector3(room.get_center().x, room.position.y + room.size.y * y, room.get_center().z) + across * x * maxf(room.size.x, room.size.z)
			if not main.close._clear._is_shut(eye, at, near) and not main.home.is_under_ground(eye, at) and main.view.is_position_in_frustum(at):
				can += 1
	return float(can) / all


func talk_from_all_sides(called: String, creature: String) -> void:
	for light: String in ["day", "night"]:
		main.light_override = light
		await wait(1.5)
		for side in 3:
			var outer: Node3D = main.home.animals[creature]
			if not outer.visible:
				continue
			var from := outer.position + Vector3(sin(side * TAU / 3.0), 0, cos(side * TAU / 3.0)) * 2.0
			main.walker.enter(main.free_tile_near(Vector2i(roundi(from.x + 2.8), roundi(from.z + 5.5 - Home.FRONT))), main.home.tile_middle, main.open_at_home)
			main.view.turn = wrapf(side * TAU / 3.0, -PI, PI)
			main.view.cut()
			await wait(0.5)
			main.close.talk(outer.get_child(0), called, ["I knew a rock once that was better company than some."])
			await wait(2.5)
			check(main.close.has_view(), "the view comes in")
			var part := seen(outer.get_child(0))
			check(part >= 0.6, "%s can be seen, %s, from side %d: %.2f, left out %s, there %s" % [called, light, side, part, main.close._things_out.map(func(uid: int) -> String: return sim.by_uid(uid).id), outer.visible])
			if part < 0.6 or side == 0:
				await picture("%s_%s_%d" % [called, light, side])
			main.hud.close()
			await wait(1.6)
			check(main.home.things.values().all(func(n: Node3D) -> bool: return n.visible), "and everything is back")


func case_in_a_box() -> void:
	for at: Array in AT:
		await full_garden([["burrow_box", at[0].x, at[0].y, at[1]]], "penguin")
		sim.state.home.items[0].turn = at[1]
		main.home.refresh()
		await wait(0.3)
		await talk_from_all_sides("Norris at %s" % at[0], "penguin")


func case_on_a_post() -> void:
	for at: Array in AT:
		await full_garden([["perch_post", at[0].x, at[0].y]], "gull")
		await talk_from_all_sides("Sid at %s" % at[0], "gull")


## Whoever sits on something that is left out for another's sake isn't left in the air.
func case_something_in_between() -> void:
	await full_garden([["burrow_box", 2, 2], ["perch_post", 4, 2]], "penguin")
	sim.state.creatures["gull"] = {"step": "settled", "since_utc": 0.0, "home_uid": null}
	main.home.show_animals()
	await wait(1.0)
	var post := int(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "perch_post")[0].uid)
	main.home.show_thing(post, false)
	await wait(0.3)
	check(not main.home.animals.gull.visible, "the gull goes with its post")
	main.home.show_thing(post, true)
	await wait(0.3)
	check(main.home.animals.gull.visible, "and comes back with it")
