class_name Story
extends RefCounted
## The spine of the main story: a first hour and then five parts, in order, each about two people, with one question that stands
## at the top of the list. Every place is open all the time. The parts only say what the story is about now, and a room found
## early is told about in its own part. What ends each part and how it begins is in data/story/part_N.json, and what goes for all of
## them in data/story.json.
##
## Where a home is, is worked out from what the save already holds (core/deeds.gd), so a home from before this lands in the
## right part. Only what can't be worked out is kept, in state.story: {"began": {part: utc}, "ended": {part: utc}}, with 0.0
## for a part that was over before this home had any of it. {"story": 2} in the language of deeds holds from the day part 2 begins.
##
## All of it is off until it is whole: shellbound/chapter_one in project.godot. Off, nothing here changes anything.

const NEW := "story:new"  ## Among the steps of a home that began with the story on.
const SAW := "saw:"  ## In front of a room, in the steps that have been seen: looked round in, and not told about yet.
const LAST := 5
const BREATH := 60.0  ## Seconds between the end of one part and the next: for what was just said, and for the crab to grow in.
const BESIDES := 6  ## Side stories, each in a file of its own beside the main path.

static var _first := []
static var on: bool = ProjectSettings.get_setting("shellbound/chapter_one", false)
static var _data: Dictionary = _read()


## The frame, and each part from a file of its own: data/story/part_N.json has {"part": {...}, "waits": {...}}.
static func _read() -> Dictionary:
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	read.parts = []
	read.waits = {}
	for which: int in LAST + 1:
		var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/part_%d.json" % which))
		for i: int in own.part.steps.size() if which > 0 else 0:  # A talk has no idea of its own, and the line at the top needs one.
			if not own.part.steps[i].has("job") and not own.part.steps[i].has("idea"):
				own.part.steps[i].idea = "%s%d_%d" % [STEP, which, i]
		read.parts.append(own.part)
		read.waits.merge(own.get("waits", {}))
	read.tasks = []
	read.people = {}
	for which: int in range(1, BESIDES + 1):
		var at := "res://data/story/beside_%d.json" % which
		if FileAccess.file_exists(at):
			var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(at))
			read.tasks.append_array(own.get("tasks", []))
			read.waits.merge(own.get("waits", {}))
			read.people.merge(own.get("people", {}))
	return read


static func parts() -> Array:
	return _data.parts


static func about(part: int) -> Dictionary:
	return parts()[part] if part >= 0 and part < parts().size() else {}


static func of(sim: Sim) -> Dictionary:
	return sim.state.get("story", {})


static func ensure(sim: Sim) -> void:
	if not on or sim.state.get("story") is Dictionary:
		return
	sim.state.story = {"began": {}, "ended": {}}
	for part: int in parts().size():  # What was over before is over, without a day and without a word.
		if not is_met(sim, part):
			break
		sim.state.story.began[str(part)] = 0.0
		sim.state.story.ended[str(part)] = 0.0
	ShoreLetters.of(sim)


## Whether all that ends a part has been done. Once Nell has had the cup everything before the last part is over, whatever was left out.
static func is_met(sim: Sim, part: int) -> bool:
	return part < LAST and Deeds.met(sim, _data.over) or Deeds.met(sim, ends(sim, part))


static func ends(sim: Sim, part: int) -> Array:
	return about(part).get("from_new", about(part).ends) if sim.seen(NEW) else about(part).ends


static func has_begun(sim: Sim, part: int) -> bool:
	return on and of(sim).get("began", {}).has(str(part))


static func has_ended(sim: Sim, part: int) -> bool:
	return on and of(sim).get("ended", {}).has(str(part))


## The newest part that has begun: 0 for the first hour.
static func part(sim: Sim) -> int:
	var at := 0
	while has_begun(sim, at + 1):
		at += 1
	return at


## Whether the story is about this one now.
static func is_about(sim: Sim, who: String) -> bool:
	return on and who in about(part(sim)).get("people", []) and not has_ended(sim, part(sim))


static func is_over(sim: Sim) -> bool:
	return has_ended(sim, LAST)


## Between two parts: one is over, and the next comes in a moment.
static func is_resting(sim: Sim) -> bool:
	return on and has_ended(sim, part(sim)) and not is_over(sim)


## Call about once a second, before Patterns.step, or something else always has its turn first. Returns the part that has just
## begun, or -1.
static func step(sim: Sim, now: float) -> int:
	if not on:
		return -1
	ensure(sim)
	if not has_begun(sim, 0):
		return begin(sim, 0, now)
	_step_beside(sim, now)
	var at := part(sim)
	if not has_ended(sim, at):
		if not is_met(sim, at):
			return -1
		of(sim).ended[str(at)] = now
		sim.dirty = true
		sim.happened.emit("story_ended", str(at))
	if at < LAST and _may_go_on(sim, at, now):
		return begin(sim, at + 1, now)
	return -1


static func begin(sim: Sim, which: int, now: float) -> int:
	of(sim).began[str(which)] = now
	_opens(sim, about(which), now)
	if which > 0:
		Unfold.came(sim, now)
	sim.dirty = true
	sim.happened.emit("story", str(which))
	return which


## What the story needs can be made at once, whatever its turn.
static func _opens(sim: Sim, it: Dictionary, now: float) -> void:
	for id: String in it.get("opens", []):
		if Unfold.PARTS.has(id):
			Unfold.met_alone(sim, id, now)
		else:
			Patterns.learn(sim, id, now)


static func _may_go_on(sim: Sim, at: int, now: float) -> bool:
	var since := now - float(of(sim).ended[str(at)])
	return at == 0 or since < 0.0 or since >= BREATH


# --- The five rooms -----------------------------------------------------------------------------------------------------


## The part a room is told in, by its step ("told:hut"), or -1 for what is no such room.
static func part_of(step_told: String) -> int:
	return parts().find_custom(func(p: Dictionary) -> bool: return p.get("room", "") == step_told)


## Somebody goes in. Whoever goes on by themselves while the story rests has begun the next part.
static func goes_in(sim: Sim, room: String, now: float) -> void:
	if is_resting(sim) and about(part(sim) + 1).get("seen", "") == room:
		begin(sim, part(sim) + 1, now)


## Whether what a room remembers may be told now. If not, the room has been looked at, and waits.
static func may_tell(sim: Sim, step_told: String) -> bool:
	var its := part_of(step_told)
	return not on or its < 0 or has_begun(sim, its)


static func saw(sim: Sim, step_told: String) -> void:
	sim.mark_seen(SAW + step_told.trim_prefix("told:"))


## Whether there is nothing to go in for just now: told, or looked at before its part has come.
static func has_looked(sim: Sim, step_told: String) -> bool:
	return sim.seen(step_told) or not may_tell(sim, step_told) and sim.seen(SAW + step_told.trim_prefix("told:"))


## Whether the red door and the cup may come now.
static func is_time_for_the_cup(sim: Sim) -> bool:
	return has_begun(sim, LAST) and Deeds.met(sim, _data.cup)


# --- What waits for what ------------------------------------------------------------------------------------------------


## Puts what the main path waits for in the place of what somebody's chapters, or the people's moments, rides and favours and the
## small scenes, say in their own file. The main path waits only for its own people, and never for a number of days. `whose` is
## "button:" for chapters. Any field can be given another value this way, and null takes it away.
static func weave(entries: Array, whose := "") -> void:
	_be_first()
	if on:
		for entry: Dictionary in entries:
			_weave(entry, _data.waits.get(whose + str(entry.id), {}))


## The same for when people can first be met: "people" in a side story's file, or "who:bartle" among what a part waits for.
static func weave_people(people: Dictionary) -> void:
	_be_first()
	if on:
		for who: String in people:
			_weave(people[who], _data.people.get(who, {}))
			_weave(people[who], _data.waits.get("who:" + who, {}))


## Godot may read Named, Folk, Favours or Scenes while it is still busy with this script. Then nothing above has been set yet, and
## without this a game that was simply started had none of the story's changes to them (plain_start_test.gd).
static func _be_first() -> void:
	if _data.is_empty():
		on = ProjectSettings.get_setting("shellbound/chapter_one", false)
		_data = _read()


static func _weave(entry: Dictionary, over: Dictionary) -> void:
	entry.merge(over, true)
	for field: String in over:
		if over[field] == null:
			entry.erase(field)


## Whether somebody has another beginning in the story. Whoever has been met by the older one goes on being met.
static func begins_anew(who: String) -> bool:
	return on and _data.people.has(who)


## For tests: the game with the story, or as it is without.
static func switch(to: bool) -> void:
	on = to
	Named._data = Named._read()
	Folk._data = Folk._read()
	Favours._data = Favours._read()
	Scenes.data = Scenes._read()


# --- Beside the main path -----------------------------------------------------------------------------------------------


## The side stories: tasks as in data/tasks.json, from data/story/beside_N.json. They go by what has happened and not by which
## part is open, several at a time, and nothing on the main path waits for them. What they have besides:
##   takes        favours and other tasks that are a step in this one, and have no row of their own while it is in the list
##   opens        what can be made from the day the task, or a single step, is heard of
##   {"job": id}  a step done by hand (core/story_jobs.gd), which says for itself what it is and when
##   hint         stands under a step from the start; "or_hint": {"after", "say"} takes its place once that is so
## A step's `done` may be a list.
static func beside() -> Array:
	return _data.tasks if on else []


## The moments of people (data/folk.json) that a step of a side story waits for or ends with.
static func first_said() -> Array:
	if not on:
		return []
	if _first.is_empty():
		for it: Dictionary in _data.tasks:
			for step_: Dictionary in it.steps:
				for want: Dictionary in step_.get("after", []) + (step_.get("done", []) if step_.get("done", []) is Array else [step_.done]):
					var said: Variant = want.get("heard", want.get("told", ""))
					for id: String in said if said is Array else [said]:
						if Folk.moments().has(id) and id not in _first:
							_first.append(id)
	return _first


static func _step_beside(sim: Sim, now: float) -> void:
	for it: Dictionary in beside():
		if not Deeds.met(sim, it.after):
			continue
		_opens_once(sim, str(it.id), it, now)
		for i: int in it.steps.size():
			if it.steps[i].has("opens") and not of(sim).began.has("%s:%d" % [it.id, i]) and Deeds.met(sim, it.steps[i].get("after", [])):
				_opens_once(sim, "%s:%d" % [it.id, i], it.steps[i], now)


static func _opens_once(sim: Sim, key: String, it: Dictionary, now: float) -> void:
	if it.has("opens") and not of(sim).began.has(key):
		of(sim).began[key] = now
		_opens(sim, it, now)
		sim.dirty = true


## The scene that goes with a moment or a ride, as they stand in data/folk.json, or "". It may be one of several: the first that fits.
static func film(sim: Sim, entry: Dictionary) -> String:
	var which: Variant = entry.get("film", "")
	for version: Dictionary in which if which is Array else []:
		if Deeds.met(sim, version.get("after", [])):
			return version.id
	return which if which is String else ""


# --- In the list --------------------------------------------------------------------------------------------------------


## The one question at the top, with what there is to do about it, as a task (core/tasks.gd). {} while the story rests.
static func task(sim: Sim) -> Dictionary:
	if not on or is_over(sim) or is_resting(sim) or not Deeds.met(sim, about(part(sim)).get("asks", [])):
		return {}
	return _as_task(sim, part(sim), false)


## The parts that are over, for the list of what is finished. Each keeps what came of it, so the story can be told again from there.
static func finished(sim: Sim) -> Array:
	return range(part(sim) + 1).filter(func(which: int) -> bool: return has_ended(sim, which)).map(func(which: int) -> Dictionary: return _as_task(sim, which, true)) if on else []


const STEP := "step_"  ## In front of the part and the number of a step that is a talk, for the line at the top: "step_3_4".


## The steps of a part. One that is a job done by hand ({"job": id}) says for itself what it is and when.
static func steps(it: Dictionary) -> Array:
	return it.steps.map(func(s: Dictionary) -> Dictionary: return StoryJobs.as_step(s.job).merged(s, true) if s.has("job") else s)


## Whether an idea is a step of the main path, or something done by hand in the story.
static func leads(idea: String) -> bool:
	return idea.begins_with(STEP) or idea.begins_with(StoryJobs.IDEA)


## The step of a main part that goes by this idea, or {}.
static func step_of(idea: String) -> Dictionary:
	if not idea.begins_with(STEP):
		return {}
	var of_part := about(int(idea.get_slice("_", 1)))
	var which := int(idea.get_slice("_", 2))
	return of_part.steps[which] if of_part.has("steps") and which < of_part.steps.size() else {}


## Puts what the line at the top and Nipper say of those where all ideas have theirs.
static func give_words(guide: Dictionary) -> void:
	for part: Dictionary in parts():
		for s: Dictionary in part.get("steps", []):
			if s.get("idea", "").begins_with(STEP):
				var hint: String = s.get("hint", s.text + ".")
				guide[s.idea] = {"goal": s.text, "from": "", "why": "", "say": hint, "stuck": hint, "plain": s.get("plain", _how(s)), "go": StoryJobs.words().go}


static func _how(step: Dictionary) -> String:
	var who := with_whom(step)
	return StoryJobs.words().look if who == "" else StoryJobs.words().with.format({"who": StoryJobs._called(who)})


## Exactly what to do about a step now, for whoever asks in the list or asks Nipper on the spot: its own "plain", or worked
## out from what ends it and how far that has come. `named` gives a place its name. A lift takes three things in three places,
## and this says the one that is next. Nobody is sent to a place they haven't been told of.
static func how(sim: Sim, step: Dictionary, named: Callable) -> String:
	if step.is_empty() or step.has("plain"):
		return step.get("plain", "")
	for deed: Dictionary in step.get("done", []):  # Not one of several ways to end it: then the lift is only how it is passed by.
		var ride: Variant = deed.get("told", "")
		if ride is String and Folk.rides().has(ride) and not Favours.is_told(sim, ride):
			return _how_to_bring(sim, ride, named)
	var who := with_whom(step)
	var said := StoryJobs.words()
	var at: String = step.get("at", "")
	if who == "":
		return said.look
	if at == Tasks.HOME:
		return said.with_home.format({"who": StoryJobs._called(who)})
	if at != "" and sim.been_to(at) and at != sim.state.crab.place:  # Whoever is there needn't be told where.
		return said.with_at.format({"who": StoryJobs._called(who), "place": named.call(at)})
	return said.with.format({"who": StoryJobs._called(who)})


static func _how_to_bring(sim: Sim, id: String, named: Callable) -> String:
	var ride: Dictionary = Folk.rides()[id]
	var said := StoryJobs.words()
	var names := {"who": StoryJobs._called(ride.who)}
	if not Folk.is_aboard(sim, ride.who):
		if Folk.seats(sim).size() >= Folk.SEATS:
			return said.lift_full.format(names)
		var at := Folk.usual_place(sim, ride.who)
		return (said.lift_at if at != "" and sim.been_to(at) and at != sim.state.crab.place else said.lift).format(names.merged({"place": named.call(at) if at != "" else ""}))
	for deed: Dictionary in ride.get("until", []) if Favours.is_told(sim, ride.get("stays", "")) else []:
		if deed.has("job") and not Deeds.met(sim, [deed]):  # Something keeps them up there, and it has its own words.
			var job := StoryJobs.by_id(deed.job)
			if job.has("plain"):
				return job.plain
	var to: String = ride.get("to", "")
	return (said.lift_to if to != "" and sim.been_to(to) else said.lift_on).format(names.merged({"place": named.call(to) if to != "" else ""}))


## Whoever a step is done with, by its "with" or by who has to have said something.
static func with_whom(step: Dictionary) -> String:
	if step.has("with"):
		return step["with"]
	for deed: Dictionary in step.get("done", []):
		for one: Dictionary in deed.get("any", [deed]):
			var said: Variant = one.get("heard", one.get("chapter", one.get("told", "")))
			if said is String and said != "":
				return said.get_slice(":", 0) if ":" in said else Folk.moments().get(said, {}).get("who", "")
	return ""


## What a part asks now. "early" has other questions that stand there first, each until something holds.
static func question(sim: Sim, which: int) -> String:
	for first: Dictionary in about(which).get("early", []):
		if not Deeds.met(sim, first.until):
			return first.question
	return about(which).question


static func _as_task(sim: Sim, which: int, over: bool) -> Dictionary:
	var it := about(which)
	var steps := []
	for s: Dictionary in steps(it):
		var done := Deeds.met(sim, s.done)
		if done or not over and Deeds.met(sim, s.get("after", [])):
			steps.append({"text": s.get("did", s.text) if done else s.text, "done": done, "idea": s.get("idea", ""), "have": 0, "need": 0, "at": _known(sim, s.at), "to": s.at, "with": with_whom(s)}.merged({"for": s.hint} if s.has("hint") and not done else {}))
	return {"id": "story_%d" % which, "place": _known(sim, it.place), "kind": "find", "title": it.question if over else question(sim, which), "note": it.get("when_over", "") if over else "", "steps": steps, "when": float(of(sim).ended.get(str(which), 0.0)),
		"pin": "", "done": over, "question": true, "who": it.get("who", "")}


## Nobody is told the name of a place they haven't been to.
static func _known(sim: Sim, place: String) -> String:
	return place if place == Tasks.HOME or sim.been_to(place) else Tasks.FAR


## Whether a task of a place is left to the story now: its question leads there itself. A part's own "takes" holds while it is played.
static func has_taken(sim: Sim, id: String) -> bool:
	return on and (id in _data.takes and not is_over(sim) or id in about(part(sim)).get("takes", []) or beside().any(func(it: Dictionary) -> bool: return id in it.get("takes", []) and Deeds.met(sim, it.after)))


# --- The story so far -------------------------------------------------------------------------------------------------------


## What has happened, part by part from the first: [{question, pages: [{says, shows, scene}], people: [{id, kind, name, stands}]}].
## Only what has been seen and who has been met. A part with nothing in it yet isn't there.
static func so_far(sim: Sim) -> Array:
	var out := []
	for which: int in part(sim) + 1 if on else 0:
		var it := about(which)
		var pages: Array = it.get("pages", []).filter(func(p: Dictionary) -> bool: return Deeds.met(sim, p.when))
		if not it.has("pages"):
			pages = steps(it).filter(func(s: Dictionary) -> bool: return Deeds.met(sim, s.done)).map(func(s: Dictionary) -> Dictionary: return {"says": s.get("did", s.text) + "."})
		var people: Array = it.get("people", []).filter(func(who: String) -> bool: return Folk.is_known(sim, who) if Folk.people().has(who) else Named.is_met(sim, who)).map(func(who: String) -> Dictionary: return _how_it_is(sim, it, who)).filter(func(one: Dictionary) -> bool: return one.stands != "")
		if not pages.is_empty() or not people.is_empty():
			out.append({"question": question(sim, which), "pages": pages, "people": people})
	return out


static func _how_it_is(sim: Sim, it: Dictionary, who: String) -> Dictionary:
	var stands := ""
	for each: Array in it.get("stands", {}).get(who, []):
		if Deeds.met(sim, each[0]):
			stands = each[1]
	var is_folk := Folk.people().has(who)
	return {"id": who, "kind": "folk" if is_folk else "named", "name": Folk.name_of(who, sim) if is_folk else str(Named.about(who).name), "stands": stands}


# --- The save -----------------------------------------------------------------------------------------------------------


static func shift(sim: Sim, by: float) -> void:
	for kept: Variant in of(sim).values():
		if kept is Dictionary:
			for which: String in kept:
				if Mend.is_number(kept[which]) and float(kept[which]) > 0.0:
					kept[which] = float(kept[which]) + by


## A part with a broken day still began. Numbers nobody knows stay: they come from a newer build.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if not state.story is Dictionary:
		said.append("story")
		state.erase("story")
		return
	for key: String in ["began", "ended"]:
		if not state.story.get(key) is Dictionary:
			said.append("story." + key)
			state.story[key] = {}
		for which: String in state.story[key]:
			if not Mend.is_number(state.story[key][which]):
				said.append("story.%s.%s" % [key, which])
				state.story[key][which] = 0.0
	if state.story.has("bun") and not state.story.bun is String:
		said.append("story.bun")
		state.story.erase("bun")
	StoryJobs.mend(state.story, said)
	Chairs.mend(state.story, said)
	ShoreLetters.mend(state.story, said)
