extends SceneTree
## The shell that is raised at the bay (core/raising.gd): choosing by planting, growing, and that nothing on it is lost. Draws nothing.
##   scripts/test.py raising

var failures := 0
var now := GameClock.time()


func _initialize() -> void:
	var sim := Sim.new(Content.new(), 7)
	sim.start_new(now)
	sim.state.bag.seeds = {"pigface": 90}
	var here := Vector2i(1, 2)
	check(Raising.mine(sim) == 0 and Raising.size(sim) == 1 and not Raising.grow(sim, 5), "nobody raises one at first, and none grows")
	check(not Raising.plant(sim, 3, Vector2i(40, 40), "seed", "pigface", now) and not Raising.plant(sim, 99, here, "seed", "pigface", now), "only its gardens can be planted")
	check(Raising.mine(sim) == 0 and sim.state.bag.seeds.pigface == 90, "and trying chooses nothing and costs nothing")
	check(Raising.plant(sim, 3, here, "seed", "pigface", now) and Raising.mine(sim) == 3 and sim.state.bag.seeds.pigface == 89, "the first plant makes it theirs")
	check(not Raising.plant(sim, 3, here, "seed", "pigface", now), "one on each square")
	var half := Raising._half(sim, "pigface")
	check(Raising.water(sim, 3, here, now) and not Raising.water(sim, 3, here, now), "it can be watered once")
	check(Raising.stage(sim, Raising.plant_on(sim, 3, here), now + half * 0.76) == 1, "and comes up sooner for it")
	# It grows one size at a time, up to what the story allows.
	check(Raising.grow(sim, 3) and Raising.size(sim) == 2 and Raising.grow(sim, 3) and not Raising.grow(sim, 3) and Raising.size(sim) == 3, "one size each time, as far as the story is")
	check(Raising.has_ground(sim, 3, here) and not Raising.plant_on(sim, 3, here).is_empty(), "what stood there still stands there")
	# Another one instead.
	check(Raising.plant(sim, 5, here, "seed", "pigface", now) and Raising.mine(sim) == 5 and Raising.size(sim) == 3, "planting on another chooses that one, as large as the first was")
	check(not Raising.plant_on(sim, 3, here).is_empty(), "and the first keeps its plants")
	# Dug up and put back, it is as old as it was.
	var later := now + half * 2.5
	check(Raising.dig_up(sim, 3, here, later) and sim.state.bag.potted[-1].stage == 2 and Raising.plant_on(sim, 3, here).is_empty(), "it can be dug up")
	check(Raising.plant(sim, 3, here, "potted", "pigface", later) and Raising.stage(sim, Raising.plant_on(sim, 3, here), later) == 2, "and is as grown where it goes next")
	# Away for a month, with the clock moved back, and through a file.
	sim.state.bay.later = "something from a newer build"
	sim.state.bay.at["77"] = {"1_1": {"id": "moon_tree", "t": now}}
	var said := Mend.home(sim.state, sim.content, now)
	check(said.is_empty() and sim.state.bay.has("later") and sim.state.bay.at.has("77"), "what a newer build left is kept: %s" % said)
	var again := Sim.new(Content.new(), 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), now + 30.0 * 86400.0)
	check(Raising.mine(again) == 3 and Raising.size(again) == 3 and Raising.stage(again, Raising.plant_on(again, 5, here), now + 30.0 * 86400.0) == 2, "a month away costs nothing")
	var old := Raising.stage(again, Raising.plant_on(again, 5, here), now)
	again.resume(again.state, now)
	check(Raising.stage(again, Raising.plant_on(again, 5, here), now) >= old, "and a clock set back takes nothing away")
	# There is an end to it, and it says so by refusing, never by dropping one.
	var put := 0
	for id: String in Shell.high_at(4, 3):
		for y in Content.rect_of(id).size.y:
			for x in Content.rect_of(id).size.x:
				put += int(Raising.plant(sim, 4, Content.rect_of(id).position + Vector2i(x, y), "seed", "pigface", now))
	check(put == Raising.MOST and Raising.is_full(sim, 4) and sim.state.bag.seeds.pigface == 88 - put, "%d on one shell" % put)
	quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print(("ok      " if ok else "FAILED: ") + what)
