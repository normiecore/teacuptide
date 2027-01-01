extends "res://tests/pastime_kit.gd"
## Monty's rope line between the Green Pool and the Middle (core/ways.gd): shut, pulled over, and ridden both ways.
## godot --headless --path game -s res://tests/rope_test.gd


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func part_of(place: String) -> Shore:
	return main.shore.parts().filter(func(s: Shore) -> bool: return s.place == place)[0]


func play() -> void:
	light("day")
	await stand_on("river_mouth")
	var pool := part_of("green_pool")
	var spot := pool.spot("rope")
	var ways: Pastime = pastime("ways")
	var kayak: Pastime = pastime("kayak")  # It has this end of the rope: kayak_test.gd.
	main.walker.enter(spot + Vector2i(1, 0), main.shore.at, main.shore.can_walk)
	await until(func() -> bool: return sim.here() == "green_pool", "at the Green Pool")
	await wait(1.0)
	check(main.shore.can_walk(spot), "there is somewhere to stand at the post")
	for n in Ways.PULLS:
		Named.do(sim, "monty", "rope", main.clock.now())
	check(not Ways.can_go(sim, "rope"), "before its time it goes no further than the river")
	kayak.start()
	check(kayak.also().is_empty(), "and nothing says that it does")
	Ways.early = ["rope"]
	check(Ways.can_go(sim, "rope"), "then it does")
	await picture("here")
	sim.state.places.middle = {"visits": 1, "last_utc": main.clock.now(), "spots": [], "refills_utc": 0.0}  # Been there through the hill.
	main.hud.hush()
	kayak.also().do.call()
	await until(func() -> bool: return sim.here() == "middle" and main.mode == main.Mode.SHORE, "over the hill", 60.0)
	check("through_rope" in sim.state.steps_seen, "the ride is remembered")
	check(main.hud.toast_text() != Named.about("doris").things.through.trim_prefix("~ "), "and nobody is told that they came through the hill")
	await wait(1.5)
	check(sim.state.crab.place == "long_sand", "and the crab has walked round")
	check(main.shore.can_walk(main.walker.tile), "on ground that can be stood on")
	await picture("middle")
	ways._arrive("rope")
	await until(func() -> bool: return sim.here() == "green_pool" and main.mode == main.Mode.SHORE, "and back", 60.0)
	await wait(0.5)
	check(sim.state.crab.place == "river_mouth", "to where they came from")
	Ways.early = []
