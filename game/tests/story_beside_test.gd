extends SceneTree
## The side stories (data/story/beside_N.json): that what is written there can be done, and what the story's frame does for them:
## when people can first be met, favours and small scenes that wait for something else, tasks with hints, and who owns up after whom.
##   scripts/test.py story_beside_test

var content := Content.new()
var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
var bad := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAILED: " + what)


func _init() -> void:
	var was := Story.on
	content.give_words(words)
	Story.switch(false)
	check(Story.beside().is_empty(), "switched off, no side story is in the list")
	Story.switch(true)
	StoryJobs.give_words(words.guide)
	_what_is_written()
	_the_frame()
	Story.switch(was)
	print("story_beside_test: %s" % ("all well" if bad == 0 else "%d wrong" % bad))
	quit(1 if bad else 0)


func _sim() -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(GameClock.time())
	return sim


func _what_is_written() -> void:
	check(StoryJobs.fault(content) == "", StoryJobs.fault(content))
	var known := Folk.moments().keys() + Folk.rides().keys() + Deeds._chapters() + Favours.all().keys() + Scenes.all().map(func(s: Dictionary) -> String: return s.id)
	var ids := Tasks._data.map(func(t: Dictionary) -> String: return t.id)
	for which: int in range(1, Story.BESIDES + 1):
		var at := "res://data/story/beside_%d.json" % which
		if not FileAccess.file_exists(at):
			continue
		var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(at))
		for id: String in own.get("waits", {}):
			check(id in known, "side story %d: there is something called %s to wait" % [which, id])
			check(own.waits[id] == null or not own.waits[id].has("who"), "%s stays whose it is" % id)
			_can_hold(own.waits[id].get("after", []) if own.waits[id].get("after") != null else [], id)
		for who: String in own.get("people", {}):
			check(Folk.people().has(who), "%s is somebody" % who)
			_can_hold(own.people[who].after, who)
		for t: Dictionary in own.get("tasks", []):
			check(t.id not in ids, "only one task is called %s" % t.id)
			ids.append(t.id)
			check(t.place == Tasks.HOME or content.places.has(t.place), "%s is at a place" % t.id)
			check(t.kind in SignModels.KINDS, "%s has a sign" % t.id)
			_can_hold(t.after, t.id)
			for id: String in t.get("takes", []):
				check(Favours.all().has(id) or Tasks._data.any(func(o: Dictionary) -> bool: return o.id == id), "%s can be taken in by %s" % [id, t.id])
			for s: Dictionary in Story.steps(t):
				_can_hold(Tasks._wants(s), "%s: %s" % [t.id, s.text])
				_can_hold(s.get("after", []), "%s: %s" % [t.id, s.text])
				check(s.at in [Tasks.HOME, Tasks.ABOUT, StoryJobs.ANY] or content.places.has(s.at), "%s is somewhere" % s.text)
				check(s.at != StoryJobs.ANY or s.get("who", "") != "", "%s is with somebody" % s.text)
				check(s.idea == "" or words.guide.has(s.idea), "%s has an idea that shows the way" % s.text)
				check(s.get("hint", "") != "", "%s has a hint" % s.text)
				for id: String in s.get("opens", []):
					_can_be_made(id)
			for id: String in t.get("opens", []):
				_can_be_made(id)


func _can_be_made(id: String) -> void:
	check(Unfold.PARTS.has(id) or content.objects.has(id) or Wardrobe.garments().has(id), "%s can be made" % id)


func _can_hold(wants: Array, whose: String) -> void:
	var fault := Deeds.fault(content, wants)
	check(fault == "", "%s: %s" % [whose, fault])


# --- The frame, with a story made up for it -------------------------------------------------------------------------------


func _the_frame() -> void:
	var kept: Dictionary = Story._data.duplicate(true)
	Story._data.tasks.append({"id": "test_deck", "who": "folk:holiday", "place": "long_sand", "kind": "find", "title": "Dry", "after": [{"been": "long_sand"}], "takes": ["f_deck"], "opens": ["beehive"], "steps": [
		{"text": "One", "done": [{"seen": "test_a"}, {"seen": "test_b"}], "idea": "", "at": "long_sand", "hint": "Two things"},
		{"text": "Two", "done": {"seen": "test_c"}, "after": [{"seen": "test_a"}], "opens": ["bread_oven"], "idea": "", "at": "washing_cove", "hint": ""}]})
	Story._data.waits.merge({"f_deck": {"after": [{"seen": "test_asks"}], "want": [{"seen": "test_wants"}]}, "m_plough": {"tender": "Well.", "passing": null, "owns_up": true}, "ls_chair": {"after": [{"seen": "test_scene"}]}}, true)
	Story._data.people.mapmaker = {"after": [{"seen": "test_met"}]}
	Folk._data = Folk._read()
	Favours._data = Favours._read()
	Scenes.data = Scenes._read()
	var now := GameClock.time()
	var sim := _sim()
	sim.state.places.get_or_add("long_sand", {"spots": [], "visits": 0, "refills_utc": 0.0}).visits = 1
	sim.mark_seen("test_asks")
	check(Favours.all().f_deck.after == [{"seen": "test_asks"}] and not Favours.is_met(sim, "f_deck"), "a favour waits for something else, and wants something else")
	check(Scenes.by_id("ls_chair").after == [{"seen": "test_scene"}], "so does a small scene")
	check(Folk.moments().m_plough.tender == "Well." and not Folk.moments().m_plough.has("passing"), "a moment takes any field, and null takes one away")
	check(not Folk.may_come(sim, "mapmaker"), "somebody isn't there before their beginning")
	sim.state.people.mapmaker = {"talks": 1}
	check(Folk.may_come(sim, "mapmaker"), "but whoever was met by the older one goes on being there")
	check(not Folk.may_come(sim, "postie"), "and nobody else does")
	Story.step(sim, now)  # The first hour begins.
	Story.step(sim, now)
	check(Patterns.knows(sim, "beehive") and not Patterns.knows(sim, "bread_oven"), "what a task opens can be made from the day it is heard of")
	Favours.ask(sim, "f_deck", now)
	var it := _task(sim)
	check(it.steps.size() == 1 and it.steps[0]["for"] == "Two things", "only the step that has been heard of is there, with its hint")
	check(not Tasks.all(sim, words).any(func(t: Dictionary) -> bool: return t.id == "f_deck"), "the favour it takes in has no row of its own")
	sim.mark_seen("test_a")
	Story.step(sim, now)
	it = _task(sim)
	check(not it.steps[0].done and it.steps.size() == 2 and it.steps[1].at == Tasks.FAR, "one of two isn't enough, and no place is named that nobody has been to")
	check(Patterns.knows(sim, "bread_oven"), "and a step opens what it needs")
	sim.mark_seen("test_b")
	check(_task(sim).steps[0].done, "both are")
	_owning_up(sim, now)
	Story._data = kept
	Story.switch(true)


func _task(sim: Sim) -> Dictionary:
	return Tasks.all(sim, words).filter(func(t: Dictionary) -> bool: return t.id == "test_deck")[0]


func _owning_up(sim: Sim, now: float) -> void:
	sim.state.last_seen_utc = now + 2.0
	check(not Named.has_owned_up(sim, now), "nobody has owned up to anything")
	Favours.tell(sim, "m_plough", now)
	check(Named.has_owned_up(sim, now + 1.0), "somebody has just now")
	Named.do(sim, "holiday", "test", now + 1.0)
	check(not Named.has_owned_up(sim, now + 2.0), "something done by hand lies between")
	Named.of(sim).erase("holiday")
	Favours.tell(sim, "m_rack", now + 1.0)
	check(not Named.has_owned_up(sim, now + 2.0), "so does anything else heard")
