extends SceneTree
## The giant crab's growths (core/growths.gd): each comes with the end of its part and never before, costs nothing, comes one at
## a time, and no home that was there before ever has less ground, or is given the same twice.
##   scripts/test.py growths_test

var content := Content.new()
var now := GameClock.time()
var bad := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAILED: " + what)


func _init() -> void:
	var was := Story.on
	Story.switch(false)
	_off()
	Story.switch(true)
	_in_order()
	_who_never_moves()
	_half_laid()
	_late_in_its_part()
	_moving()
	_every_way_round()
	_old_homes()
	Story.switch(was)
	print("growths_test: %s" % ("all well" if bad == 0 else "%d wrong" % bad))
	quit(1 if bad else 0)


func fresh() -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(now)
	return sim


func over(sim: Sim, upto: int) -> void:
	for n in upto + 1:
		sim.state.story.began[str(n)] = now
		sim.state.story.ended[str(n)] = now


func lands(sim: Sim) -> Array:
	return Rooms.garden(sim).terraces


## The next side, grown and raked over.
func side(sim: Sim, which := 0) -> String:
	if not Ledge.bud(sim, now):
		return ""
	var id: String = Ledge.sides(sim)[posmod(which, Ledge.sides(sim).size())]
	check(Ledge.choose(sim, id, now - Ledge.GROWS) and Ledge.price(sim).is_empty() and Ledge.can_give(sim), "%s asks for nothing" % id)
	Ledge.give(sim, now)
	check(id in lands(sim) and Ledge.at(sim.state) == "", "%s is garden" % id)
	return id


func _off() -> void:
	var sim := fresh()
	check(Growths.newest(sim, now) == "" and not Growths.is_side_due(sim) and Growths.waits_for(sim) == -1, "switched off, there are no growths")
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	sim.state.ledge.merge({"id": "terrace_4", "since_utc": now - 100.0}, true)
	check(not Ledge.can_give(sim) and not Ledge.price(sim).is_empty(), "and a ledge asks for wood and stone")


func _in_order() -> void:
	var sim := fresh()
	for place: String in ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove"]:
		sim.state.places[place] = {"spots": [], "visits": 1, "refills_utc": 0.0}
	sim.state.story.ended.clear()
	check(not OldCrust.is_loose(sim, "terrace_2") and Growths.waits_for(sim) == Growths.CRUST, "beaches loosen nothing")
	over(sim, 0)
	check(Growths.loose(sim) == "terrace_2" and not Growths.is_side_due(sim), "the first hour does")
	check(OldCrust.clear(sim, "terrace_2", now) and lands(sim) == ["terrace_1", "terrace_2", "terrace_3"] and Growths.has_come(sim, Growths.CRUST), "one touch takes both off: %s" % [lands(sim)])
	check(Growths.newest(sim, now) == "terrace_3" and Growths.newest(sim, now + Growths.FRESH + 1.0) == "", "and for a day it is news")
	for n: int in Growths.BY_SIDE:
		check(Growths.waits_for(sim) == n and not Ledge.bud(sim, now), "nothing before part %d is over" % n)
		sim.state.crab.walks += 5
		Ledge.step(sim, now, true)
		check(not Ledge.is_budding(sim.state), "and nothing by itself while nobody looks")
		over(sim, n)
		check(Growths.is_side_due(sim) and Growths.of_side(sim) == n and not Growths.has_come(sim, n), "then growth %d is there to be had" % n)
		Ledge.step(sim, now, true)
		check(not Ledge.is_budding(sim.state), "but it waits for somebody to see it")
		check(side(sim) != "" and Growths.has_come(sim, n) and not Ledge.bud(sim, now), "one, and no second")
	check(Growths.waits_for(sim) == Growths.TOP, "the rest waits for the end")


func _who_never_moves() -> void:
	var sim := fresh()
	over(sim, 5)
	OldCrust.clear(sim, OldCrust.next(sim), now)
	var n := 0
	while side(sim, n * 3) != "":
		n += 1
	check(n == 5 and lands(sim).size() == 8, "with all of it over there are as many sides as ever: %d" % n)
	check(Growths.waits_for(sim) == -1, "and nothing more is promised")


func _half_laid() -> void:
	var sim := fresh()
	over(sim, 1)
	lands(sim).append_array(["terrace_2", "terrace_3"])
	sim.state.bag.materials = {"driftwood": 1}
	sim.state.ledge.merge({"id": "terrace_5", "since_utc": now - 100.0, "given": {"driftwood": 5, "stone": 2}, "seen": true}, true)
	Ledge.ensure(sim)
	check(int(sim.state.bag.materials.driftwood) == 6 and int(sim.state.bag.materials.stone) == 2 and Ledge.at(sim.state) == "terrace_5", "what was laid comes back: %s" % [sim.state.bag.materials])
	Ledge.give(sim, now)
	check("terrace_5" in lands(sim) and Growths.has_come(sim, Growths.LEDGE) and not Growths.is_side_due(sim), "and it counts as the first")


## A part may need its growth before it can end.
func _late_in_its_part() -> void:
	var sim := fresh()
	over(sim, 2)
	sim.state.story.began["3"] = now
	lands(sim).append_array(["terrace_2", "terrace_3", "terrace_5", "terrace_4"])
	check(not Growths.is_side_due(sim) and Growths.ground_of(sim, Growths.SIDE) == "terrace_4" and Growths.ground_of(sim, Growths.SLOPE) == "", "two sides, and the third isn't there")
	Story.about(3).grows = [{"seen": "made"}]
	check(not Growths.is_ready(sim, 3), "not before the moment it says")
	sim.mark_seen("made")
	check(Growths.is_side_due(sim) and not Story.has_ended(sim, 3), "then it comes while its part goes on")
	var id := side(sim)
	var on: Vector2i = Content.rect_of(id).position
	check(Growths.ground_of(sim, Growths.SLOPE) == id and Growths.lies_on(sim, on, Growths.SLOPE) and not Growths.lies_on(sim, Vector2i(2, 2), Growths.SLOPE), "and its squares can be told")
	over(sim, 3)
	check(not Growths.is_side_due(sim), "once")
	Story.about(3).erase("grows")
	sim.state.created_utc = Time.get_unix_time_from_datetime_string("2027-02-01T00:00:00")
	sim.state.story.began["4"] = now
	Story.about(4).grows = [{"seen": "restless"}]
	check(not Growths.is_ready(sim, Growths.SHELL), "the larger shell waits for its moment too")
	sim.mark_seen("restless")
	check(Growths.is_ready(sim, Growths.SHELL) and not Moving.look_out(sim), "and even then the older one doesn't turn up by itself: one is raised at the bay")
	sim.mark_seen(Moving.FOUND)  # Somebody who had found it before there was a story still can move into it.
	check(Moving.move(sim, now) and Growths.SUMMIT not in lands(sim) and not Story.has_ended(sim, 4), "and comes before the part that it ends")
	over(sim, 4)
	sim.state.story.began["5"] = now
	Story.about(5).grows = [{"seen": "sign"}]
	check(Growths.loose(sim) == "", "and so does the top")
	sim.mark_seen("sign")
	check(OldCrust.clear(sim, Growths.SUMMIT, now), "which cracks before the last part is over")
	Story.about(4).erase("grows")
	Story.about(5).erase("grows")


func _moving() -> void:
	var sim := fresh()
	sim.state.created_utc = Time.get_unix_time_from_datetime_string("2027-02-01T00:00:00")
	over(sim, 3)
	check(not Growths.is_ready(sim, Growths.SHELL), "no shell before the fourth part is over")
	over(sim, 4)
	check(Growths.is_ready(sim, Growths.SHELL) and not Moving.look_out(sim), "then one that was raised may come, and the older one doesn't by itself")
	sim.mark_seen(Moving.FOUND)
	check(Moving.is_there(sim), "but it waits for whoever had found it")
	check(Growths.SUMMIT not in lands(Moving.preview(sim)), "the look at it shows the top as it will be")
	check(Moving.move(sim, now) and lands(sim).size() == 9 and Growths.SUMMIT not in lands(sim), "all but the top: %s" % [lands(sim)])
	check(OldCrust.next(sim) == Growths.SUMMIT and Growths.loose(sim) == "" and Growths.waits_for(sim) == Growths.TOP and Growths.has_come(sim, Growths.SLOPE), "that waits")
	check(not OldCrust.clear(sim, Growths.SUMMIT, now), "and holds")
	over(sim, 5)
	check(Growths.loose(sim) == Growths.SUMMIT and OldCrust.clear(sim, Growths.SUMMIT, now) and lands(sim).size() == 10, "until the last part is over")
	check(OldCrust.next(sim) == "" and Growths.waits_for(sim) == -1 and not Growths.is_side_due(sim), "and that is all")
	var late := fresh()
	over(late, 5)
	late.mark_seen(Moving.FOUND)
	Moving.move(late, now)
	check(Growths.SUMMIT in lands(late), "whoever moves after the end has it at once")


## Whatever a home has, and wherever its story is: never stuck with a growth it can't have, never less ground.
func _every_way_round() -> void:
	for have in 6:
		for upto in range(-1, 6):
			var sim := fresh()
			sim.state.story = {"began": {}, "ended": {}}
			over(sim, upto)
			lands(sim).append_array(["terrace_2", "terrace_3"] + Grown.GROUND.slice(0, have))
			var gets := 0
			while side(sim, gets) != "":
				gets += 1
			var may := 5 if upto == 5 else clampi(upto, 0, 3)
			check(gets == maxi(0, may - have), "%d sides and part %d over: %d more, not %d" % [have, upto, maxi(0, may - have), gets])
			check((Growths.waits_for(sim) == -1) == (lands(sim).size() == 8), "and it says so if there is more to come")
			check(Guide.says_of_room(sim, {"growth": {"first": "{crab} {question}", "later": "{crab}"}}).strip_edges() != "", "in words")


func _old_homes() -> void:
	for file: String in DirAccess.get_files_at("res://tests/homes"):
		if not file.ends_with(".json"):
			continue
		var state := SaveFile.decode(FileAccess.get_file_as_string("res://tests/homes/" + file))
		if state.is_empty():
			continue
		var was: Array = state.home.terraces.duplicate()
		var sim := Sim.new(content, 7)
		sim.resume(state, now)
		for i in 300:
			sim.tick(now + i)
		check(was.all(func(id: String) -> bool: return id in lands(sim)), "%s keeps its ground: %s, now %s" % [file, was, lands(sim)])
		over(sim, 5)
		var before := lands(sim).size()
		OldCrust.clear(sim, OldCrust.next(sim), now)
		if Ledge.at(sim.state) != "":  # One was half laid: it asks for nothing more.
			check(Ledge.can_give(sim), "%s: what was begun can be finished" % file)
			Ledge.give(sim, now)
		var n := 0
		while side(sim, n) != "":
			n += 1
		check(lands(sim).size() == (10 if Shell.is_second(sim.state) else 8) and lands(sim).size() >= before, "%s ends with all there is: %s" % [file, lands(sim)])
		var seen := {}
		for id: String in lands(sim):
			check(not seen.has(id), "%s has %s once" % [file, id])
			seen[id] = true
