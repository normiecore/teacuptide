extends "res://tests/faults.gd"
## Faults where things that were already there meet what is new in the satchel.
##   scripts/test.py faults_today_play


func a_garden() -> void:
	await quiet_home([["bench", 3, 1]])
	sim.state.bag.seeds = {"sea_daisy": 3, "taro": 2, "banksia": 2}
	main._start_whale()
	main._whale_t = 8.0


## Somebody trying where a bench would stand had the view fly up to a whale from under the finger that was moving it.
func case_whale_while_trying_a_thing_out() -> void:
	await a_garden()
	main.trying.open("bench")
	await wait(5.0)
	check(main._whale_t > 11.0 and main.trying.id == "bench" and main.view.shot == "home", "the view stays with what is being tried out")
	main.trying.close()
	await wait(0.5)
	check(main.view.shot == "whale", "and then there is time to look up")
	main._end_whale()
	main.set_mode(main.Mode.HOME)


## With a finger on a seed in the satchel as a whale came over, the satchel shut and the view flew up. The seed still came
## out with the finger, and was planted somewhere nobody was looking.
func case_whale_with_a_finger_on_the_satchel() -> void:
	await a_garden()
	main.satchel.open("sewing")  # What can be carried would be in the hand by then.
	await wait(1.0)
	var cloth: Cloth = main.hud.cloth
	var at := cloth.middle_of(1)
	touch(at, true)
	check(cloth.held == 1, "a finger is on something in the satchel")
	await wait(4.0)
	check(main._whale_t > 11.0 and cloth.open and main.view.shot == "home", "the satchel stays open under it")
	touch(at, false)
	await wait(0.5)
	check(not cloth.open and main.view.shot == "whale", "and then there is time to look up")
	main._end_whale()
	main.set_mode(main.Mode.HOME)


## Whoever came out of a house whose door is on the edge, into a garden with a plant on every square, stood in the air.
func case_out_of_the_house_into_a_garden_full_of_plants() -> void:
	await quiet_home([["hut", 3, 3]])
	for x in range(-2, 9):
		for y in range(-2, 9):
			if main.open_at_home(Vector2i(x, y)):
				sim.state.home.plants.append({"id": "sea_daisy", "uid": sim.state.home.next_uid, "tile": [x, y], "stage": 1, "from_place": "long_sand",
					"planted_utc": main.clock.now(), "stage_utc": main.clock.now(), "watered_utc": null, "gift_utc": null, "stage_ready_utc": main.clock.now() + 9000.0, "cared_this_stage": false})
				sim.state.home.next_uid += 1
	var door: Vector2i = main.stories.doorstep(sim.state.home.items[0])
	check(not main.open_at_home(door) and sim.terrace_of(door) == "", "the door is on the edge")
	var stands: Vector2i = main.free_tile_near(door)
	check(sim.terrace_of(stands) != "" and main.can_stand_at_home(stands), "they come out onto the garden: %s" % stands)
	sim.state.home.plants.clear()
