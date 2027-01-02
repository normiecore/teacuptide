extends SceneTree
## The spine of the main story (core/story.gd): where homes land, what begins and ends a part, that the main path alone never
## leaves anybody with nothing to do, and that with the switch off nothing of it is there.
##   scripts/test.py story_test

const DAY := 86400.0
const StoryPath := preload("res://tests/story_path.gd")
const ROOMS := ["hut", "bath", "below", "shell", "boathouse"]

var content := Content.new()
var bad := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAILED: " + what)


func _init() -> void:
	var was := Story.on
	_off()
	Story.switch(true)
	_data_is_sound()
	_where_homes_land()
	_early_rooms()
	_breath()
	_early_questions()
	_main_path_alone()
	_the_short_way()
	_old_homes()
	_broken()
	Story.switch(was)
	print("story_test: %s" % ("all well" if bad == 0 else "%d wrong" % bad))
	quit(1 if bad else 0)


func _sim(days := 0.0) -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(GameClock.time() - days * DAY)
	return sim


func _off() -> void:
	Story.switch(false)
	var sim := _sim()
	Story.step(sim, GameClock.time())
	check(not sim.state.has("story") and Story.task(sim).is_empty(), "switched off, nothing is saved and nothing is in the list")
	check(not Deeds.met(sim, [{"story": 1}]), "and nothing waits that should not")
	check(Story.may_tell(sim, "told:hut") and not Story.has_looked(sim, "told:hut"), "a room is told as it always was")
	check(Named.chapters("button").filter(func(c: Dictionary) -> bool: return c.id == "fall")[0].after.size() == 2, "and everybody waits for what they waited for")


func _data_is_sound() -> void:
	check(Story.parts().size() == Story.LAST + 1, "a first hour and five parts")
	var wants := [Story._data.over, Story._data.cup]
	for p: Dictionary in Story.parts():
		wants.append_array([p.ends, p.get("from_new", []), p.get("asks", [])])
		for s: Dictionary in Story.steps(p):
			wants.append_array([s.done, s.get("after", [])])
			check(content.places.has(s.at) or s.at == Tasks.HOME, "%s is a place" % s.at)
			check(s.get("idea", "") == "" or _words().guide.has(s.idea) or s.idea.begins_with(Story.STEP), "there is an idea called %s" % s.get("idea", ""))
		for id: String in p.get("opens", []):
			check(Unfold.PARTS.has(id) or content.objects.has(id) or Wardrobe.garments().has(id), "%s can be made" % id)
	var known: Array = Folk.moments().keys() + Folk.rides().keys() + Favours.all().keys() + Deeds._chapters() + Folk.people().keys().map(func(who: String) -> String: return "who:" + who) + Scenes.all().map(func(s: Dictionary) -> String: return s.id)
	for id: String in Story._data.waits:
		check(id in known, "somebody tells %s" % id)
		wants.append(Story._data.waits[id].get("after", []))
	_every_step_says_how()
	for w: Array in wants:
		check(Deeds.fault(content, w) == "", Deeds.fault(content, w))
		check(not w.any(func(one: Dictionary) -> bool: return one.has("days") or one.has("visits")), "the main path waits for no date: %s" % [w])


## Whoever is stuck on a step and asks is told what to do, and never its name again. A step that waits for a lift says more as
## the lift goes on, and one that nobody can be touched for has words of its own.
func _every_step_says_how() -> void:
	var sim := _sim()
	for p: Dictionary in Story.parts():
		for s: Dictionary in p.get("steps", []):
			if s.has("job") or not s.get("idea", "").begins_with(Story.STEP):
				continue
			var how := Story.how(sim, s, content.name_of)
			check(how != "" and how != s.text and how != s.text + ".", "“%s” says what to do: %s" % [s.text, how])
			check("{" not in how, "with every name in it: %s" % how)
			var by: String = Story.with_whom(s)
			var told: Variant = s.done[0].get("told", "") if s.done.size() == 1 else ""
			if told is String and Folk.moments().get(told, {}).get("where", "") is String and Folk.moments().get(told, {}).get("where", "") == "never":
				check(s.has("plain"), "“%s” ends with something nobody says when touched (%s, %s), so it needs its own “plain”" % [s.text, told, by])
	for id: String in Folk.rides():
		var ride: Dictionary = Folk.rides()[id]
		var fresh := _sim()
		check("There's room" in Story._how_to_bring(fresh, id, content.name_of), "%s: who to touch, and the answer" % id)
		for i in Folk.SEATS:
			fresh.state.folk.aboard.append({"id": "nobody_%d" % i, "who": "nobody_%d" % i, "walks": 0, "visit": 0})
		Folk.of(fresh).aboard = Folk.rides().keys().filter(func(other: String) -> bool: return other != id and Folk.rides()[other].who != ride.who).slice(0, Folk.SEATS).map(func(other: String) -> Dictionary: return {"id": other, "who": Folk.rides()[other].who, "walks": 0, "visit": 0})
		check("seats" in Story._how_to_bring(fresh, id, content.name_of), "%s: that the crab is full" % id)
		Folk.of(fresh).aboard = [{"id": id, "who": ride.who, "walks": 0, "visit": 0}]
		check("up on the crab" in Story._how_to_bring(fresh, id, content.name_of), "%s: and where they are once aboard" % id)


func _words() -> Dictionary:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
	StoryJobs.give_words(words.guide)
	return words


# --- Homes from before ------------------------------------------------------------------------------------------------


## As a home from before the story comes back: with all it has done, and no state.story.
func _comes_back(edit: Callable) -> Sim:
	var sim := _sim(20.0)
	edit.call(sim)
	sim.state.erase("story")
	sim.state.steps_seen.erase(Story.NEW)
	Story.ensure(sim)
	Story.step(sim, GameClock.time())
	return sim


func _tell(sim: Sim, heard: Array) -> void:
	for id: String in heard:
		if ":" in id:
			var kept: Dictionary = Named.of(sim).get_or_add(id.get_slice(":", 0), Named.NEW.duplicate(true))
			kept.told[id.get_slice(":", 1)] = sim.state.created_utc + 5.0
		else:
			Favours.of(sim).told[id] = sim.state.created_utc + 5.0


const ENDS := [["s_teapot"], ["told:hut", "nettle:hand"], ["told:bath", "button:up", "m_olive_eleventh"], ["told:below", "walter:voice"], ["told:shell", "doris:hers", "shell_moved"]]


func _does(sim: Sim, upto: int) -> void:
	for p in upto:
		for id: String in ENDS[p]:
			if id == "s_teapot":
				sim.state.secrets.append(id)
			elif id.begins_with("told:") or id == "shell_moved":
				sim.mark_seen(id)
			else:
				_tell(sim, [id])


func _where_homes_land() -> void:
	check(Story.part(_comes_back(func(_s: Sim) -> void: pass)) == 0, "only the first garden: the start, as new")
	for upto in range(1, 6):
		var sim := _comes_back(func(s: Sim) -> void: _does(s, upto))
		check(Story.has_ended(sim, upto - 1) and not Story.has_ended(sim, upto), "what was over before part %d is over" % upto)
		var at := _on_to_next(sim, GameClock.time())
		check(at == upto, "and it lands in part %d: %d" % [upto, at])
	var out_of_order := _comes_back(func(s: Sim) -> void:
		_does(s, 1)
		for room: String in ROOMS:
			s.mark_seen("told:" + room))
	check(_on_to_next(out_of_order, GameClock.time()) == 1, "every room seen and nobody heard is still the first part")
	var cup := _comes_back(func(s: Sim) -> void: s.mark_seen("told:cup"))
	check(not Story.is_over(cup) and _on_to_next(cup, GameClock.time()) == Story.LAST and not Story.task(cup).is_empty(), "the teacup back: the last part is there to be finished")
	check(cup.state.story.ended.size() == Story.LAST and cup.state.story.ended.values().all(func(t: float) -> bool: return t == 0.0), "and none of them with a date of today")


## Lets the story go on, a minute later.
func _on_to_next(sim: Sim, now: float) -> int:
	Story.step(sim, now)
	Story.step(sim, now + Story.BREATH + 1.0)
	return Story.part(sim)


# --- Rooms --------------------------------------------------------------------------------------------------------------


func _early_rooms() -> void:
	var now := GameClock.time()
	var sim := _comes_back(func(s: Sim) -> void: _does(s, 1))
	check(Story.part(sim) == 1, "in the first part")
	check(Story.may_tell(sim, "told:hut") and not Story.may_tell(sim, "told:bath"), "only its own room tells")
	check(not Story.has_looked(sim, "told:bath"), "nobody has looked in the bath house")
	Story.saw(sim, "told:bath")
	check(Story.has_looked(sim, "told:bath") and not sim.seen("told:bath"), "looked at early, it isn't told")
	var words := _words()
	sim.state.places.green_pool = {"spots": [], "visits": 1, "refills_utc": 0.0}
	check(Tasks.all(sim, words)[0].id == "story_1", "the question comes first in the list")
	check(Tasks.finished(sim, words).any(func(t: Dictionary) -> bool: return t.id == "story_0" and not t.steps.is_empty()), "and the first hour, which is over, can be read again")
	Story.of(sim).ended["1"] = now
	check(Story.is_resting(sim) and Story.task(sim).is_empty(), "between two parts there is no question")
	Story.goes_in(sim, "old_house", now)
	check(Story.part(sim) == 1, "another part's room begins nothing")
	Story.goes_in(sim, "bath", now)
	check(Story.part(sim) == 2, "going in where the next part is begins it")
	check(Story.may_tell(sim, "told:bath") and not Story.has_looked(sim, "told:bath"), "and now there is something to go in for again")


## A question that stands there first, and something done by hand that lies between two sad things.
func _early_questions() -> void:
	var sim := StoryPath.at_part(content, 3)
	var was: Dictionary = Story.parts()[3]
	Story.parts()[3] = was.merged({"question": "Second?", "early": [{"question": "First?", "until": [{"heard": "pearl:met"}]}]}, true)
	sim.state.neighbours.erase("pearl")
	check(Story.task(sim).title == "First?", "the early question: %s" % [Story.task(sim).get("title")])
	_tell(sim, ["pearl:met"])
	check(Story.task(sim).title == "Second?", "then the question of the part")
	Story.parts()[3] = was
	var now := float(sim.state.last_seen_utc) + 9 * 86400.0
	Named._kept(sim, "walter").told["june"] = now
	check(Named.was_tender(sim, now + 60.0), "nobody else tells something sad straight after")
	Named.do(sim, "walter", "back", now + 70.0)
	check(Named.was_tender(sim, now + 80.0), "nor after looking after whoever told it")
	Named.do(sim, "button", "swum", now + 90.0)
	check(not Named.was_tender(sim, now + 100.0), "but one thing done by hand for somebody else is enough")


func _breath() -> void:
	var now := GameClock.time()
	var sim := _comes_back(func(s: Sim) -> void: _does(s, 1))
	_tell(sim, ["walter:met", "walter:bath", "pearl:met"])
	_does(sim, 2)
	Story.step(sim, now)
	check(Story.is_resting(sim), "a part is over, and there is a moment's rest")
	check(Story.step(sim, now + 20.0) == -1 and Story.step(sim, now + Story.BREATH) == 2, "the next comes by itself, whoever else has more to tell")
	check(Deeds.met(sim, [{"story": 2}]) and not Deeds.met(sim, [{"story": 3}]), "{story: 2} holds from that day")


# --- Only the main path -------------------------------------------------------------------------------------------------


## Somebody who talks to nobody but the two people of a part, and does what they ask. There is always something to do.
func _main_path_alone() -> void:
	var sim := _sim()
	StoryPath.go(sim, Story.LAST + 1, func(_now: float) -> void:
		check(not Story.task(sim).is_empty() and not Tasks.next_step(Story.task(sim)).is_empty(), "part %d says what there is to do" % Story.part(sim)))
	check(Story.is_over(sim), "the main path alone gets to the end. It stands still in part %d%s, short of %s" % [Story.part(sim), " resting" if Story.is_resting(sim) else "",
		Story.ends(sim, Story.part(sim)).filter(func(w: Dictionary) -> bool: return not Deeds.holds(sim, w))])


# --- The save -----------------------------------------------------------------------------------------------------------


## Jobs are looked up by name and by who they are with, and what has no step now is left out first. It comes to the same as
## going through the whole list, all along the main path.
func _the_short_way() -> void:
	for job: Dictionary in StoryJobs.all():
		check(is_same(StoryJobs.by_id(job.id), StoryJobs.all()[StoryJobs.all().find_custom(func(j: Dictionary) -> bool: return j.id == job.id)]), "%s is found by its name" % job.id)
	check(StoryJobs.by_id("nothing_like_it").is_empty(), "what there isn't is not found")
	var sim := _sim(30.0)
	var found := [0, 0]
	StoryPath.go(sim, Story.LAST + 1, func(_now: float) -> void:
		for place: String in ["home"] + content.places.keys():
			var open := StoryJobs.all().filter(func(j: Dictionary) -> bool: return (j.place in [place, StoryJobs.ANY] or j.get("anywhere", false)) and StoryJobs.is_open(sim, j))
			check(StoryJobs.open(sim, place) == open, "what is open at %s" % place)
			for who: String in StoryJobs._whose:
				var theirs := open.filter(func(j: Dictionary) -> bool: return j.get("who", "") == who)
				var one := StoryJobs.with(sim, who, place)
				found[0] += int(not one.is_empty())
				check(one.is_empty() == theirs.is_empty() and (one.is_empty() or one in theirs), "what there is to do with %s at %s" % [who, place])
			var steps: Array = Story.about(Story.part(sim)).steps.filter(func(s: Dictionary) -> bool: return s.has("job")).map(func(s: Dictionary) -> String: return s.job)
			for it: Dictionary in Story.beside():
				if Deeds.met(sim, it.after):
					steps.append_array(it.steps.filter(func(s: Dictionary) -> bool: return s.has("job")).map(func(s: Dictionary) -> String: return s.job))
			var ideas := []
			Guide._by_hand(sim, place, ideas)
			found[1] += ideas.size()
			check(ideas.map(func(i: Dictionary) -> String: return i.id) == open.filter(func(j: Dictionary) -> bool: return j.id in steps and StoryJobs.is_ready(sim, j)).map(func(j: Dictionary) -> String: return StoryJobs.IDEA + j.id), "what Nipper has in mind at %s" % place))
	check(found[0] > 0 and found[1] > 0, "there was something to compare: %s" % [found])


func _old_homes() -> void:
	for file: String in DirAccess.get_files_at("res://tests/homes"):
		if not file.ends_with(".json"):
			continue
		var now := GameClock.time()
		var sim := Sim.new(content, 7)
		var state := SaveFile.decode(FileAccess.get_file_as_string("res://tests/homes/" + file))
		if state.is_empty():
			continue
		sim.resume(state, now)
		var at := Story.part(sim)
		for i in 180:
			sim.tick(now + i)
		check(sim.state.story is Dictionary and Story.part(sim) >= at, "%s opens and goes on" % file)
		var again := SaveFile.decode(SaveFile.encode(sim.state))
		var said := Mend.home(again, content, now)
		check(not Array(said).any(func(what: String) -> bool: return what.begins_with("story")), "%s is saved whole: %s" % [file, said])


func _broken() -> void:
	var now := GameClock.time()
	for wrong: Variant in [null, 4, [], {"began": 1}, {"began": {"0": "x", "1": 5.0, "9": 7.0}, "ended": {"0": null}}]:
		var sim := _comes_back(func(s: Sim) -> void: _does(s, 1))
		sim.state.story = wrong.duplicate(true) if wrong is Dictionary else wrong
		Mend.home(sim.state, content, now)
		sim.resume(sim.state, now)
		check(sim.state.story is Dictionary and sim.state.story.began is Dictionary and sim.state.story.ended is Dictionary, "%s is mended" % [wrong])
		if wrong is Dictionary and wrong.size() == 2:
			check(Story.part(sim) >= 1 and float(sim.state.story.began["9"]) == 7.0, "what was begun stays, and what a newer build wrote: %s" % sim.state.story)
	var sim := _comes_back(func(s: Sim) -> void: _does(s, 2))
	_on_to_next(sim, now)
	var day := float(sim.state.story.began["2"])
	Story.shift(sim, -50.0)
	check(float(sim.state.story.began["2"]) == day - 50.0 and float(sim.state.story.began["0"]) == 0.0, "a clock that goes back takes the days along, and no day stays none")
