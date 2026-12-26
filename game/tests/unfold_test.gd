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
	quit(mini(failed, 1))
