extends SceneTree
## Lines that are said once in a home and well apart (core/inklings.gd). Run with:
## godot --headless --path game -s res://tests/inklings_test.gd

const DAY := 86400.0
const START := 1_798_000_000.0
var failures := 0
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	for test: String in ["well_apart", "said_by_an_animal", "said_by_a_person", "written"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func opening(heard: int) -> Sim:
	var sim := Sim.new(content, 5)
	sim.start_new(START)
	hear(sim, heard)
	return sim


## So many parts of anybody's story more, whoever they are.
func hear(sim: Sim, more: int) -> void:
	for id: String in Named.all():
		for c: Dictionary in Named.chapters(id):
			if more > 0 and not Named.is_told(sim, id, c.id):
				Named._kept(sim, id).told[c.id] = START
				more -= 1


func test_well_apart() -> void:
	var sim := opening(Inklings.FIRST - 1)
	check(not Inklings.may(sim, "a"), "none on the first day")
	hear(sim, 1)
	check(Inklings.may(sim, "a") and Inklings.may(sim, "b") and not Inklings.may(sim, "c", 1), "then any but the one that comes after another")
	Inklings.heard(sim, {"after": [{"inkling": "a"}], "say": "Hm."})
	check(not Inklings.may(sim, "a") and not Inklings.may(sim, "b"), "none right after one")
	hear(sim, Inklings.APART - 1)
	check(not Inklings.may(sim, "b"), "nor a little later")
	hear(sim, 1)
	check(Inklings.may(sim, "b") and Inklings.may(sim, "c", 1), "and then the next")
	check(not Inklings.may(sim, "a"), "never the same twice")
	var again := Sim.new(content, 5)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), START + DAY)
	check(not Inklings.may(again, "a") and Inklings.may(again, "b"), "a save keeps it")


func test_said_by_an_animal() -> void:
	var sim := opening(1000)  # Everybody has been met.
	var line := Named.small_talk(sim, "norris")
	check(line == _first(Named.about("norris").lines), "it comes before what is said any day")
	Named.heard(sim, "norris", line)
	check(sim.state.steps_seen.any(func(s: String) -> bool: return s.begins_with(Inklings.MARK + "leaves:")), "and is noted")
	check(Named.small_talk(sim, "norris") != line, "and isn't said again")


func test_said_by_a_person() -> void:
	var sim := opening(60)
	var line := Folk._line_for(sim, "ines", ["beach", "sounding_caves"])
	check(line.say == _first(Folk._data.lines.ines), "a person has one too")
	Folk.heard(sim, "ines", {"kind": "line", "id": Folk._name("ines", line), "say": [line.say]}, START)
	check(not Inklings.may(sim, "whose") and not Inklings.may(sim, "tide"), "and it holds up everybody else's")


## Each has an id of its own, and none waits for more others than there are.
func test_written() -> void:
	var ids := []
	var most := 0
	var lists: Array = Named.all().keys().map(func(id: String) -> Array: return Named.about(id).get("lines", [])) + Folk._data.lines.values()
	for lines: Array in lists:
		for line: Variant in lines:
			for want: Dictionary in line.get("after", []) if line is Dictionary else []:
				if want.has("inkling"):
					check(want.inkling not in ids and ":" not in want.inkling, "%s is there once" % want.inkling)
					ids.append(want.inkling)
					most = maxi(most, int(want.get("others", 0)))
	check(ids.size() >= 6 and most < ids.size(), "%s" % [ids])


func _first(lines: Array) -> String:
	return lines.filter(func(l: Variant) -> bool: return l is Dictionary and l.get("after", []).any(func(w: Dictionary) -> bool: return w.has("inkling")))[0].say
