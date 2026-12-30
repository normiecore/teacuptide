extends "res://tests/gaps_test.gd"
## Faults found where picking, putting back and tending the rest meet.
##   scripts/test.py faults_today_core


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1 or OS.get_environment("ONLY") == "":  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["the_rest_asked_for_before_the_first_is_picked", "each_goes_back_by_itself", "another_home_has_nothing_to_put_back"]))


func picked_now() -> int:
	return int(sim.state.bag.gifts.get("taro", 0))


## "The rest" can be touched while the player is still on the way to the first. Then Put back came up beside that one all the
## same, in the middle of picking the others that had been asked for.
func case_the_rest_asked_for_before_the_first_is_picked() -> void:
	await open_home(ripe([Vector2i(1, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(3, 4)]))
	var plant: Dictionary = sim.state.home.plants[1]
	await hold_at(await spot(int(plant.uid)))
	await touch_button("pick")
	var at := await wait_for_token("rest")
	check(sim.has_gift(plant, main.clock.now()), "the first is still to be picked")
	await tap_at(at)
	var offered := [false]
	await until(func() -> bool:
		offered[0] = offered[0] or not token("back").is_empty()
		return picked_now() >= 4, "all are picked", 60.0)
	await wait(1.0)
	check(not offered[0] and token("back").is_empty(), "nothing offers to put back what was asked for")


## Two touched one after the other: only the last can go back, and the first stays picked.
func case_each_goes_back_by_itself() -> void:
	await open_home(ripe([Vector2i(1, 2), Vector2i(4, 2)]))
	var plants: Array = sim.state.home.plants.duplicate()
	for plant: Dictionary in plants:
		await hold_at(await spot(int(plant.uid)))
		await touch_button("pick")
	await until(func() -> bool: return picked_now() == 2, "both are picked", 15.0)
	await tap_at(await wait_for_token("back"))
	await wait(1.0)
	check(picked_now() == 1 and not sim.has_gift(plants[0], main.clock.now()) and sim.has_gift(plants[1], main.clock.now()), "one went back")


func case_another_home_has_nothing_to_put_back() -> void:
	await open_home(ripe([Vector2i(3, 2)]))
	await hold_at(await spot(int(sim.state.home.plants[0].uid)))
	await touch_button("pick")
	await until(func() -> bool: return main.person.action == "pick", "it is being picked")
	await open_home(ripe([Vector2i(3, 2)]))
	await wait(1.0)
	check(picked_now() == 0 and token("back").is_empty(), "what was under way stays with the home it was in")
