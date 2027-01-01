extends "res://tests/story_beside.gd"
## The second side story, about a stage by the pool, played by itself from the day it's gone to the evening it opens, and after.
##   scripts/test.py story_beside_2b      With a folder: a picture of each.

const DOWN := ["button:met", "button:wants", "button:reasons", "button:fall", "button:splint", "button:sits", "monty:met", "monty:wants", "button:up", "monty:stage_down", "nettle:met", "sid:met"]
const UP := DOWN + ["monty:crooked"]
const TOLD := UP + ["button:asks", "monty:told"]
const BECAUSE := TOLD + ["monty:because", "sid:rude"]
const SEATED := ["n2_island", "n2_seats", "n2_walk", "n2_clap"]


func _pool(heard: Array, done := [], more := Callable()) -> void:
	await _at("river_mouth", heard, done, func() -> void:
		sim.state.people.olive = {"talks": 3}
		if more.is_valid():
			more.call())
	main.walker.go(main.hopes._tiles_of("green_pool"), false, Callable())
	await until(func() -> bool: return sim.here() == "green_pool", "walking in to the pool", 60.0)
	await wait(1.0)
	main.hud.hush()


func _spot(id: String) -> void:
	var job := StoryJobs.by_id(id)
	check(StoryJobs.is_open(sim, job), id + " can be done now")
	for part: Shore in main.shore.parts():
		if part.place == job.place:
			main.story_play._go_to(job, StoryJobs.left_in(sim, job)[0], part)


func case_something_flat() -> void:
	await _pool(DOWN)
	check(PoolStage.state(sim) == "down", "the stage is gone")
	check(_steps("own_stage") == ["There's nothing left to build a stage with"], "it is in the list: %s" % [_steps("own_stage")])
	await picture("n2_gone")
	await _talk("monty", "He meant the island")
	await _finished("n2_island")
	await _through()
	check(main.pastimes.named("stage")._things().filter(func(t: Dictionary) -> bool: return t.what == "plank").is_empty(), "nothing lies there yet")
	await _talk("olive", "Take it")
	await _finished("n2_rail")
	await _through()
	check(main.pastimes.named("stage")._things().filter(func(t: Dictionary) -> bool: return t.what == "plank").size() == 1, "the towel rail does")
	for job: String in ["n2_oar", "n2_fence"]:
		_has_done(job, main.clock.now())
	PoolStage.dress(main.ashore.shores.river_mouth, sim)
	main.walker.enter(Vector2i(5, -2), main.ashore.shores.river_mouth.at, main.ashore.shores.river_mouth.can_walk)
	await wait(1.0)
	await picture("n2_flat")
	for i in 3:
		main.pastimes.named("stage")._pick_up(i)
		await until(func() -> bool: return not main.pastimes.named("stage")._busy, "branch %d is up" % i, 8.0)
	check(_did("monty:plank") == 3, "all three are up")
	await picture("n2_leans")
	await _talk("monty")
	check(Named.is_told(sim, "monty", "crooked"), "and it leans")
	check(_steps("own_stage") == ["Nobody can sit on a stick"], "then the seats: %s" % [_steps("own_stage")])


func case_four_seats() -> void:
	await _pool(UP, [], func() -> void: sim.state.bag.materials.planks = 4)
	main.scenes.stop()
	for i in 4:
		_spot("n2_seats")
		if i == 0:
			await touch_button("build")
		await until(func() -> bool: return StoryJobs.count(sim, "n2_seats") == i + 1, "seat %d" % (i + 1), 15.0)
		await wait(0.5)
	check(_did("monty:seats") == 1 and int(sim.state.bag.materials.get("planks", 0)) == 0, "four planks went into four seats")
	await wait(1.5)
	await picture("n2_seats")


func case_a_big_one() -> void:
	await _pool(UP, ["n2_island", "n2_seats"])
	await _talk("button", "Go on")
	await _through("Give Monty time")
	await _through()
	check(Named.is_told(sim, "button", "asks"), "he has asked")
	await _talk("button", "Go with him")
	await _finished("n2_walk", 60.0)
	await wait(1.0)
	await picture("n2_walked")
	check(_did("button:walked_up") == 1 and sim.here() == "green_pool", "both are at the stage")
	await _through()
	await _talk("monty", "Go on")
	await _through()
	check(Named.is_told(sim, "monty", "told"), "he tells about her")
	await _talk("monty", "Clap")
	await _finished("n2_clap")
	await _through()
	await _talk("monty")
	check(Named.is_told(sim, "monty", "because"), "and it wasn't because of him")
	check(_steps("own_stage").is_empty() or _steps("own_stage") == ["There's a feather where the leaf was"], "it rests until Sid is known: %s" % [_steps("own_stage")])


func case_the_wrong_sort() -> void:
	await _pool(BECAUSE, SEATED)
	check(PoolStage.seat(sim) == "feather", "a feather lies there")
	await picture("n2_feather")
	await _talk("button")
	await _finished("n2_feather")
	Named._kept(sim, "sid").told.leaf = main.clock.now()
	await _leaves()


func case_after_the_ninth_door() -> void:
	await _pool(BECAUSE + ["doris:met", "doris:hers"], SEATED)
	check(PoolStage.seat(sim) == "white_feather", "this one is white")
	await _talk("button")
	await _finished("n2_feather_wet")
	await _leaves()


func _leaves() -> void:
	await _through()
	await _talk("button", "Hold some up")
	for leaf: String in ["A fern", "A fig leaf", "Some tea tree"]:
		await until(func() -> bool: return button(leaf) != null, leaf + " can be held up", 12.0)
		await press(leaf)
		if leaf != "Some tea tree":
			await _through()
	await _finished("n2_leaves")
	await _through()
	check(PoolStage.seat(sim) == "wrong_leaf", "the third one lies there")
	await _talk("button")
	check(Named.is_told(sim, "button", "leaf"), "and it stays")


func case_opening_night() -> void:
	await _pool(BECAUSE + ["sid:leaf", "button:leaf"], SEATED + ["n2_feather", "n2_leaves"], func() -> void:
		sim.state.bag.stored_items.append({"id": "bouquet", "uid": 9911, "look": {}}))
	await _talk("monty", "Show him")
	await _finished("n2_flowers")
	check(sim.stored_count("bouquet") == 0, "he has the flowers in mind")
	await _through()
	await _talk("monty", "Music")
	await _through()
	check(Named.is_told(sim, "monty", "opening"), "it's tonight")
	await until(func() -> bool: return main.light_now() == "dusk", "and it's evening", 8.0)
	for i in 3:
		_spot("n2_lamps")
		await until(func() -> bool: return StoryJobs.count(sim, "n2_lamps") == i + 1, "lamp %d" % (i + 1), 12.0)
		await wait(0.3)
	await wait(1.0)
	await picture("n2_lamps")
	_spot("n2_sit")
	await _finished("n2_sit")
	await _watched()
	await until(func() -> bool: return button("Throw the flowers") != null, "the flowers can be thrown at once", 40.0)
	await press("Throw the flowers")
	await _finished("n2_throw")
	check(Named.ready(sim, "monty", main.clock.now()).get("id", "") != "after", "what he thought of it comes the next time")


func case_afterwards() -> void:
	await _pool(BECAUSE + ["sid:leaf", "button:leaf", "monty:opening", "doris:met", "doris:hers"], SEATED + ["n2_feather", "n2_leaves", "n2_flowers", "n2_lamps", "n2_sit", "n2_throw"], func() -> void:
		Named._kept(sim, "monty").choice.show = "play"
		sim.state.story.jobs.n2_sit.left = true)
	await _talk("monty")
	check(Named.is_told(sim, "monty", "after"), "they came")
	await _through()
	await _talk("button")
	check(Named.is_told(sim, "button", "front_row"), "and he sat in her seat")
	for told: String in ["rope", "rope_over"]:
		Named._kept(sim, "monty").told[told] = main.clock.now()
	Named._kept(sim, "sid").told.stops = main.clock.now()
	Named._kept(sim, "monty").told.not_yet = main.clock.now()
	await _talk("monty", "Hang them up")
	await _finished("n2_lids")
	await wait(1.0)
	await picture("n2_lids")


## Whoever had all of it before is asked for none of it.
func case_an_older_home() -> void:
	await _pool(BECAUSE.filter(func(c: String) -> bool: return c != "monty:because") + ["sid:leaf", "button:leaf", "monty:opening", "monty:after"])
	check(StoryJobs.open(sim).filter(func(j: Dictionary) -> bool: return j.id.begins_with("n2_")).is_empty(), "nothing is open: %s" % [StoryJobs.open(sim).map(func(j: Dictionary) -> String: return j.id)])
	check(_steps("own_stage").is_empty(), "and nothing is in the list: %s" % [_steps("own_stage")])
	check(Named.ready(sim, "monty", main.clock.now()).get("id", "") != "because", "and it isn't told after the evening")
