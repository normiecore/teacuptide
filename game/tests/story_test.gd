extends SceneTree
## The spine of the main story (core/story.gd): where homes land, what begins and ends a part, that the main path alone never
## leaves anybody with nothing to do, and that with the switch off nothing of it is there.
##   scripts/test.py story_test

const DAY := 86400.0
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
	_main_path_alone()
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
			check(s.get("idea", "") == "" or _words().guide.has(s.idea), "there is an idea called %s" % s.get("idea", ""))
		for id: String in p.get("opens", []):
			check(Unfold.PARTS.has(id) or content.objects.has(id) or Wardrobe.garments().has(id), "%s can be made" % id)
	var known := Folk.moments().keys() + Folk.rides().keys() + Deeds._chapters()
	for id: String in Story._data.waits:
		check(id in known, "somebody tells %s" % id)
		wants.append(Story._data.waits[id].get("after", []))
	for w: Array in wants:
		check(Deeds.fault(content, w) == "", Deeds.fault(content, w))
		check(not w.any(func(one: Dictionary) -> bool: return one.has("days") or one.has("visits")), "the main path waits for no date: %s" % [w])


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


const ENDS := [["s_teapot"], ["told:hut", "nettle:hand"], ["told:bath", "button:up", "m_olive_eleventh"], ["told:below", "walter:voice"], ["told:shell", "doris:hers"]]


func _does(sim: Sim, upto: int) -> void:
	for p in upto:
		for id: String in ENDS[p]:
			if id == "s_teapot":
				sim.state.secrets.append(id)
			elif id.begins_with("told:"):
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
	check(Story.is_over(cup) and Story.part(cup) == Story.LAST and Story.task(cup).is_empty(), "the teacup back: all five are over, with no question left")
	check(cup.state.story.ended.values().all(func(t: float) -> bool: return t == 0.0), "and none of them with a date of today")


## Lets the story go on, as if everything there was to hear had been.
func _on_to_next(sim: Sim, now: float) -> int:
	_hear(sim, now)
	Story.step(sim, now)
	return Story.part(sim)


func _hear(sim: Sim, now: float) -> void:
	for i in Story.BREATH:
		Favours.of(sim).told["test_%d_%d" % [int(now), i]] = now + 1.0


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


func _breath() -> void:
	var now := GameClock.time()
	var sim := _comes_back(func(s: Sim) -> void: _does(s, 1))
	_tell(sim, ["walter:met", "walter:bath", "pearl:met"])
	_does(sim, 2)
	Story.step(sim, now)
	check(Story.is_resting(sim), "Walter has more to tell, so the next part waits")
	_hear(sim, now)
	check(Story.step(sim, now) == 2, "and comes once eight more parts have been heard")
	check(Deeds.met(sim, [{"story": 2}]) and not Deeds.met(sim, [{"story": 3}]), "{story: 2} holds from that day")


# --- Only the main path -------------------------------------------------------------------------------------------------


## Somebody who talks to nobody but the two people of a part, and does what they ask. There is always something to do.
func _main_path_alone() -> void:
	var sim := _sim()
	var now := GameClock.time()
	sim.state.choices.merge({"c_lamp": "light", "c_boat": "leave"})
	var idle := 0
	for turn in 400:
		now += 120.0
		for happens: String in ["story:waved", "story:pocket"]:
			sim.mark_seen(happens)
		sim.state.last_seen_utc = now
		Story.step(sim, now)
		if Story.is_over(sim):
			break
		if _does_something(sim, now):
			idle = 0
			continue
		idle += 1
		if idle > 3:  # The longest anybody's own words need: a leg that heals.
			break
		now += DAY  # A night, which sleeping brings.
	check(Story.is_over(sim), "the main path alone gets to the end. It stands still in part %d%s, short of %s" % [Story.part(sim), " resting" if Story.is_resting(sim) else "",
		Story.ends(sim, Story.part(sim)).filter(func(w: Dictionary) -> bool: return not Deeds.holds(sim, w))])


func _does_something(sim: Sim, now: float) -> bool:
	if Story.is_resting(sim):  # Whoever is known has more to tell, or the next part would have begun.
		for who: String in Named.all():
			var next := Named.ready(sim, who, now) if Named.is_met(sim, who) else {}
			if not next.is_empty():
				return Named.tell(sim, who, now, next.choice.options[0].id if next.has("choice") else "", next)
		for who: String in Folk.people():
			if Folk.is_known(sim, who) and Folk.has_news(sim, who, Folk.usual_place(sim, who)):
				Favours.of(sim).told["test_%s_%d" % [who, int(now)]] = now
				return true
		return false
	var it := Story.about(Story.part(sim))
	check(not Story.task(sim).is_empty() and not Tasks.next_step(Story.task(sim)).is_empty(), "part %d says what there is to do" % Story.part(sim))
	for job: Dictionary in StoryJobs.open(sim):
		sim.state.bag.materials.fibre = 40
		sim.state.bag.gifts.coconut = 4
		if StoryJobs.is_ready(sim, job) and not StoryJobs.do(sim, job.id, (StoryJobs.left_in(sim, job) + [-1])[0], now).is_empty():
			return true
	if "s_teapot" not in sim.state.secrets and Story.part(sim) == 1:
		sim.state.secrets.append("s_teapot")
		return true
	if it.has("room") and not sim.seen(it.room):
		sim.mark_seen(it.room)
		return true
	for who: String in it.get("people", []):
		if Named.all().has(who):
			var next := Named.ready(sim, who, now)
			if not next.is_empty():
				Named.tell(sim, who, now, next.choice.options[0].id if next.has("choice") else "", next)
				return true
			for want: Dictionary in Named.chapters(who).filter(func(c: Dictionary) -> bool: return not Named.is_told(sim, who, c.id) and not c.get("aside", false)).slice(0, 1).map(func(c: Dictionary) -> Array: return c.get("after", [])).reduce(func(a: Array, b: Array) -> Array: return a + b, []):
				if want.has("been") and not Deeds.holds(sim, want):
					sim.state.places[want.been] = {"spots": [], "visits": 1, "refills_utc": 0.0}
					return true
				if want.has("did") and not Deeds.holds(sim, want):
					var kept: Dictionary = Named.of(sim).get_or_add(want.did.get_slice(":", 0), Named.NEW.duplicate(true))
					kept.did.get_or_add(want.did.get_slice(":", 1), []).append(now)
					return true
		else:
			if int(sim.state.people.get(who, {}).get("talks", 0)) < 5:
				sim.state.people[who] = {"talks": 5}
				return true
			for id: String in Folk.moments().keys() + Folk.rides().keys():
				var m: Dictionary = Folk.moments().get(id, Folk.rides().get(id, {}))
				if m.who == who and not Favours.is_told(sim, id) and (id in Story._data.waits or id == "r_bartle") and Deeds.met(sim, m.get("after", [])):
					Favours.of(sim).told[id] = now
					return true
	if Cove.is_waiting(sim):
		for step: String in ["cupboard_open", "cup_found", "told:cup"]:
			sim.mark_seen(step)
		return true
	return false


# --- The save -----------------------------------------------------------------------------------------------------------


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
