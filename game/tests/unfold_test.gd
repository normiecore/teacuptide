extends SceneTree
## That what is new comes one at a time, the lowest turn first, and that nothing slow holds up the rest.

const T0 := 1_798_000_000.0

var failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	var content := Content.new()
	var sim := Sim.new(content, 5)
	sim.start_new(T0)
	content.objects.rug.merge({"after": [{"been": "long_sand"}], "turn": 30})
	content.objects.table.merge({"after": [{"been": "long_sand"}], "turn": 20})
	content.objects.bench.merge({"after": [{"been": "long_sand"}]})
	sim.state.places.get_or_add("long_sand", {}).merge({"visits": 1}, true)
	var now := T0 + 10.0
	var first: Array = Patterns.step(sim, now)
	check("table" in first and "rug" not in first, "the lower turn comes first, alone")
	check("bench" in first, "what has no turn doesn't wait")
	check("rug" not in Patterns.step(sim, now + 60.0), "the next one gives it time")
	check(not Patterns.knows(sim, "rug"), "and can't be made yet")
	for n in 2:
		sim._event("grown", ["pigface", "taro"][n], now)
	sim.state.crab.walks += 1
	Patterns.step(sim, now + 200.0)
	check(not Unfold.knows(sim, "field"), "a landing alone isn't enough")
	Patterns.step(sim, now + 301.0)
	check(Unfold.knows(sim, "field") and not Patterns.knows(sim, "rug"), "a part of the game takes its turn among the things")
	check("rug" not in Patterns.step(sim, now + 700.0), "without a walk it takes longer")
	check("rug" in Patterns.step(sim, now + 301.0 + Unfold.STAYED), "but it comes")
	check(not Unfold.knows(sim, "creek"), "what nothing has led to doesn't come")
	Unfold.met_alone(sim, "creek", now)
	check(Unfold.knows(sim, "creek"), "somebody who found it needn't be told")
	var bricks: Array = content.objects.keys().filter(func(id: String) -> bool: return {"seen": "made:bricks"} in content.objects[id].get("after", []) and Unfold.turn_of(sim, id) == 0)
	check(bricks == ["brick_path"], "the first bricks bring paving at once, and the rest one at a time: %s" % [bricks])
	check(Unfold.turn_of(sim, "loom") > 0 and not content.objects.loom.has("day"), "the loom comes with the first rug and not after weeks, because cloth is woven on it")
	check(Firing.step_of("tiles").opens <= 30, "tiles come early, because larger things are made of them")
	check(Firing.LADDER.map(func(s: Dictionary) -> int: return s.opens) == [8, 20, 30, 40, 70, 110, 170, 240, 330, 440, 600], "what a potter learns lies in order")
	_long_away(content)
	quit(mini(failed, 1))


## Somebody who comes once a week gets what comes with the days in weeks, and not in most of a year.
func _long_away(content: Content) -> void:
	var sim := Sim.new(content, 6)
	sim.start_new(T0)
	sim.state.patterns_days = {"n": 4, "began_utc": T0, "left": 0}
	Patterns.step(sim, T0 + 86400.0)
	check(int(sim.state.patterns_days.n) == 5, "the next day counts for one")
	sim.state.patterns_days.left = 0
	var had: int = sim.state.patterns_utc.size()
	Patterns.step(sim, T0 + 8 * 86400.0)
	check(int(sim.state.patterns_days.n) == 5 + Patterns.THREE, "a day after a week away counts for three")
	check(int(sim.state.patterns_days.left) + sim.state.patterns_utc.size() - had >= Patterns.THREE, "and up to three things may come")
