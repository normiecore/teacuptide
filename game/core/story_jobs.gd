class_name StoryJobs
extends RefCounted
## What the player does by hand in the main story: digging a way through, holding up a hill with grass, giving half a coconut
## to somebody small. Each is a line in data/story/jobs_N.json, so a part of the story needs no code of its own for them. The rules are
## here, and play/story_play.gd draws them and takes the touches. Off until the story is on (core/story.gd).
##
##   {"id": "grass", "part": 1, "place": "dunes", "after": [...], "spots": [[3, 8], [5, 7]], "takes": {"fibre": 1}, ...}
##
##   part, after      it can be done from the day that part begins, once `after` holds (core/deeds.gd). One that has been begun goes on
##                    One of a side story is in data/story/jobs_beside_N.json and has no part: it goes by `after` alone
##   place            a place, "home", or "any" for one done with somebody wherever they are
##   spots            where, in tiles. Each is done once. `times` is how often a single one is done, 1 unless it says so
##   who              somebody to do it with instead: it begins when they are touched. With neither verb nor spots they only say `ask`
##   verb, does, sound, for   the word on the button, what the player's hands do (PersonModel.action), its sound and how long
##   takes            what it uses up each time: {"fibre": 1}, {"gift:coconut": 1}, {"dish": 1}, {"thing:clay_bowl": 1}.
##                    `or` is something else that will do as well
##   called           what it is packed for at home, as in "the oven", if it is done ashore with what lies there
##   needs            what has to be so before it can be done, and `short` what is said until then
##   shows            what stands on a spot: [before, after], or one for each time on a single spot. look/models/story/story_things.gd draws them, or things_N.gd of its part
##   shut             "before", "after" or "both": when nobody walks there. `covers` has the tiles of each spot, if it isn't just its own
##   runs             something of its own that the player does instead of `does` (a function of its part, play/story/part_N.gd). If it returns false it wasn't done
##   until            what stood there is gone once this holds
##   text, did        the step in the list, and what it says once done. Without `text` it is in no list
##   ask, again, thanks   what `who` says: the first time, after that, and when it is done. For a spot `says` is {"2": [...]} by how many are done
##   marks, did_for, gives, learn   what comes of it: steps seen, [somebody, a thing done for them], as in Favours.hand_over, things to make
##   scene            one that takes the view once it is done (play/scene_view.gd), before `thanks`, and `instead` what is said if it can't be shown
##   anywhere         whoever it is with may be met in any place, and `place` is only where the list says they are
##   or               another answer beside `verb`, {"verb", "thanks", "runs"}, which does it as well. Which it was is kept as `chose`, 0 or 1
##   questions        instead of `question`: one for each time
##   says_at          the same for one spot, whenever it is done: {"0": [...]}
##   ask, thanks and the rest may be versions, as in data/folk.json: [{"after": [...], "say": [...]}, {"say": [...]}]. The first that fits is said
##   early            a ride or a moment. Whoever had it before the part began had this behind them too
##   passed           a home where this holds had it behind it before there was any of this. One whose part was over by then always had
##
## Kept in state.story.jobs: {id: {"n": how many, "spots": [which], "asked": true, "left": true, "at": [x, y]}}. `left` is once the player has gone somewhere
## else since it was done. In the language of deeds, {"job": id} is one that is done and {"left": id} one that was left behind.

static var _data: Dictionary = _read()


## The words for all of them, and the jobs of each part from data/story/jobs_N.json, if it has any.
static func _read() -> Dictionary:
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story_jobs.json"))
	read.jobs = []
	for which: int in Story.LAST + 1:
		var at := "res://data/story/jobs_%d.json" % which
		if FileAccess.file_exists(at):
			read.jobs.append_array(JSON.parse_string(FileAccess.get_file_as_string(at)).jobs)
	for which: int in range(1, Story.BESIDES + 1):
		var at := "res://data/story/jobs_beside_%d.json" % which
		if FileAccess.file_exists(at):
			for job: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(at)).jobs:
				job.beside = which
				read.jobs.append(job)
	return read


## Whose code goes with it: 3 for play/story/part_3.gd, "beside_3" for play/story/beside_3.gd.
static func owner_of(job: Dictionary) -> Variant:
	return "beside_%d" % int(job.beside) if job.has("beside") else int(job.part)


static func all() -> Array:
	return _data.jobs


static func by_id(id: String) -> Dictionary:
	for job: Dictionary in all():
		if job.id == id:
			return job
	return {}


static func words() -> Dictionary:
	return _data.words


## What is kept of one, to read only.
static func of(sim: Sim, id: String) -> Dictionary:
	return Story.of(sim).get("jobs", {}).get(id, {})


static func _kept(sim: Sim, id: String) -> Dictionary:
	var s := Story.of(sim)
	if not s.has("jobs"):
		s.jobs = {}
	if not s.jobs.has(id):
		s.jobs[id] = {"n": 0}
	return s.jobs[id]


static func need(job: Dictionary) -> int:
	return maxi(1, job.spots.size()) if job.get("spots", []).size() > 1 else int(job.get("times", 1))


static func count(sim: Sim, id: String) -> int:
	return need(by_id(id)) if _was_before(sim, by_id(id)) else int(of(sim, id).get("n", 0))


static func is_done(sim: Sim, id: String) -> bool:
	var job := by_id(id)
	return not job.is_empty() and count(sim, id) >= need(job)


static func _was_before(sim: Sim, job: Dictionary) -> bool:
	return job.has("passed") and Deeds.met(sim, job.passed) or job.has("early") and _was_early(sim, job) or job.has("part") and Story.of(sim).get("ended", {}).get(str(int(job.part)), -1.0) == 0.0


static func _was_early(sim: Sim, job: Dictionary) -> bool:
	return Favours.is_told(sim, job.early) and float(Favours.of(sim).told[job.early]) < float(Story.of(sim).get("began", {}).get(str(int(job.part)), 0.0))


## Words that come in more than one version, as in core/folk.gd.
static func fitting(sim: Sim, lines: Array) -> Array:
	if lines.is_empty() or not lines[0] is Dictionary:
		return lines
	for version: Dictionary in lines:
		if Deeds.met(sim, version.get("after", [])):
			return version.say
	return []


## Done, and the player has been somewhere else since.
static func has_left(sim: Sim, id: String) -> bool:
	return is_done(sim, id) and (of(sim, id).get("left", false) or _was_before(sim, by_id(id)))


## Call when the player goes from one place to another.
static func leaves(sim: Sim, place: String) -> void:
	for job: Dictionary in all():
		if (job.place in [place, ANY] or job.get("anywhere", false)) and of(sim, job.id).has("n") and is_done(sim, job.id) and not of(sim, job.id).get("left", false):
			_kept(sim, job.id).left = true
			sim.dirty = true


## Whether it can be taken up now, or goes on.
static func is_open(sim: Sim, job: Dictionary) -> bool:
	return Story.on and Story.has_begun(sim, int(job.get("part", 0))) and not is_done(sim, job.id) and (int(of(sim, job.id).get("n", 0)) > 0 or Deeds.met(sim, job.get("after", [])))


static func open(sim: Sim, place := "") -> Array:
	return all().filter(func(job: Dictionary) -> bool: return (place == "" or job.place in [place, ANY] or job.get("anywhere", false)) and is_open(sim, job)) if Story.on else []


## What somebody would like to do together now, or {}. `place` is where they are, or "home". What they have asked for already, and
## what can't be done yet, is no reason to keep the rest to themselves.
static func with(sim: Sim, who: String, place: String) -> Dictionary:
	var theirs := open(sim, place).filter(func(job: Dictionary) -> bool: return job.get("who", "") == who)
	for job: Dictionary in theirs:
		if not of(sim, job.id).get("asked", false) or is_ready(sim, job) and short(sim, job).is_empty():
			return job
	return {} if theirs.is_empty() else theirs[0]


## Which of its spots are still to be done.
static func left_in(sim: Sim, job: Dictionary) -> Array:
	return range(job.get("spots", []).size()).filter(func(i: int) -> bool: return not _has_spot(sim, job, i))


static func _has_spot(sim: Sim, job: Dictionary, i: int) -> bool:
	return is_done(sim, job.id) or job.spots.size() > 1 and of(sim, job.id).get("spots", []).any(func(k: Variant) -> bool: return int(k) == i)


## What stands on a spot now, or "".
static func shown(sim: Sim, job: Dictionary, i: int) -> String:
	if not Story.on or not job.has("shows") or job.has("until") and Deeds.met(sim, job.until):
		return ""
	var done := is_done(sim, job.id)
	if not done and not is_open(sim, job):
		return ""
	var at := int(_has_spot(sim, job, i)) if job.spots.size() > 1 else mini(count(sim, job.id), need(job))
	return job.shows[mini(at, job.shows.size() - 1)]


static func is_shut(sim: Sim, job: Dictionary, i: int) -> bool:
	var when: String = job.get("shut", "")
	return when != "" and shown(sim, job, i) != "" and (when == "both" or (when == "after") == _has_spot(sim, job, i))


# --- Doing it -----------------------------------------------------------------------------------------------------------


static func is_ready(sim: Sim, job: Dictionary) -> bool:
	return Deeds.met(sim, job.get("needs", []))


## What is still missing for it, as {what it takes: how many more}.
static func short(sim: Sim, job: Dictionary) -> Dictionary:
	var out := {}
	var wants := pays(sim, job)
	for what: String in wants:
		var more := int(wants[what]) - _has(sim, what)
		if more > 0:
			out[what] = more
	return out


## What it takes: `takes`, or `or` once there is enough for that and not for the other.
static func pays(sim: Sim, job: Dictionary) -> Dictionary:
	var has_all := func(wants: Dictionary) -> bool: return wants.keys().all(func(what: String) -> bool: return _has(sim, what) >= int(wants[what]))
	return job["or"] if job.has("or") and not has_all.call(job.get("takes", {})) and has_all.call(job["or"]) else job.get("takes", {})


static func _has(sim: Sim, what: String) -> int:
	var id := what.get_slice(":", 1)
	match what.get_slice(":", 0):
		"gift":
			return int(sim.state.bag.gifts.get(id, 0))
		"thing":
			return sim.stored_count(id)
		"dish":
			return sim.state.kitchen.dishes.values().reduce(func(sum: int, n: Variant) -> int: return sum + int(n), 0)
		"fruit":
			return Kitchen.fruit(sim)
	return Carry.at_hand(sim, what)


static func _take(sim: Sim, what: String, many: int) -> void:
	var id := what.get_slice(":", 1)
	match what.get_slice(":", 0):
		"gift":
			var gifts: Dictionary = sim.state.bag.gifts
			gifts[id] = int(gifts[id]) - many
			if int(gifts[id]) <= 0:
				gifts.erase(id)
		"thing":
			for i in many:
				var at: int = sim.state.bag.stored_items.find_custom(func(t: Dictionary) -> bool: return t.id == id)
				if at >= 0:
					sim.state.bag.stored_items.remove_at(at)
		"dish":
			for i in many:
				Kitchen.take_bowl(sim, sim.state.kitchen.dishes.keys()[0])
		"fruit":
			for i in many:
				_take(sim, "gift:" + sim.state.bag.gifts.keys().filter(func(g: String) -> bool: return Kitchen.is_fruit(sim.content, g))[0], 1)
		_:
			sim.state.bag.materials[what] = int(sim.state.bag.materials[what]) - many


static func ask(sim: Sim, id: String) -> void:
	_kept(sim, id).asked = true
	sim.dirty = true


## Which of two answers was given, where a job has two. The last one, if it is done several times.
static func answer(sim: Sim, id: String, which: int) -> void:
	_kept(sim, id).chose = which
	sim.dirty = true


## Things the player said they would carry themselves, by their uids.
static func take_along(sim: Sim, id: String, uids: Array) -> void:
	_kept(sim, id).mine = uids
	sim.dirty = true


## Something that was made and lies about at home, on this tile.
static func lies_at(sim: Sim, id: String, tile: Vector2i) -> void:
	_kept(sim, id).at = [tile.x, tile.y]
	sim.dirty = true


## Once more, on spot `i` if it has any. Returns {} if it couldn't be, or {n, done, got}: how often now, whether that was the last, and
## what was handed over for it.
static func do(sim: Sim, id: String, i: int, now: float) -> Dictionary:
	var job := by_id(id)
	if not is_open(sim, job) or not is_ready(sim, job) or not short(sim, job).is_empty() or i >= 0 and job.spots.size() > 1 and _has_spot(sim, job, i):
		return {}
	var wants := pays(sim, job)
	for what: String in wants:
		_take(sim, what, int(wants[what]))
	var kept := _kept(sim, id)
	kept.n = int(kept.n) + 1
	if job.get("spots", []).size() > 1:
		kept.get_or_add("spots", []).append(i)
	sim.dirty = true
	var out := {"n": int(kept.n), "spot": i, "done": int(kept.n) >= need(job), "got": {}}
	if out.done:
		for step: String in job.get("marks", []):
			sim.mark_seen(step)
		if job.has("did_for"):
			Named.do(sim, job.did_for[0], job.did_for[1], now)
		for what: String in job.get("learn", []):
			Patterns.learn(sim, what, now)
		if job.has("gives"):
			out.got = Favours.hand_over(sim, job.gives, job.get("who", ""), now)
		sim.happened.emit("job", id)
	return out


# --- In the list --------------------------------------------------------------------------------------------------------


const ANY := "any"
const IDEA := "job_"  ## In front of its id, for the line at the top (core/guide.gd).


## A step of the question at the top, from the job it stands for.
static func as_step(id: String) -> Dictionary:
	var job := by_id(id)
	return {"text": job.text, "did": job.get("did", job.text), "after": job.get("after", []) + job.get("needs", []), "done": [{"job": id}], "idea": IDEA + id, "at": job.place, "who": job.get("who", "")}.merged({"hint": job.hint} if job.has("beside") and job.has("hint") else {})


## Puts what the line at the top and Nipper say of each where all ideas have theirs.
static func give_words(guide: Dictionary) -> void:
	for job: Dictionary in all():
		if job.has("text"):
			var hint: String = job.get("hint", job.text + ".")
			guide[IDEA + job.id] = {"goal": job.text, "from": "", "why": "", "say": hint, "stuck": hint, "plain": job.get("plain", "%s Touch %s." % [hint, _called(job.who) if job.has("who") else "it"]), "go": words().go}


static func _called(who: String) -> String:
	return "the little one" if who == "little_one" else "Nipper" if who == "nipper" else Folk.name_of(who) if Folk.people().has(who) else str(Named.about(who).get("name", ""))


# --- The save -----------------------------------------------------------------------------------------------------------


static func mend(story: Dictionary, said: PackedStringArray) -> void:
	if not story.has("jobs"):
		return
	if not story.jobs is Dictionary:
		said.append("story.jobs")
		story.erase("jobs")
		return
	for id: String in story.jobs.keys():
		var kept: Variant = story.jobs[id]
		if not kept is Dictionary:
			said.append("story.jobs." + id)
			story.jobs.erase(id)
			continue
		if not Mend.is_number(kept.get("n")):
			said.append("story.jobs.%s.n" % id)
			kept.n = 0
		if kept.has("spots") and not (kept.spots is Array and kept.spots.all(Mend.is_number)):
			said.append("story.jobs.%s.spots" % id)
			kept.spots = range(int(kept.n))  # As many as were done. Which ones matters to nobody.
		if kept.has("at") and not (kept.at is Array and kept.at.size() == 2 and kept.at.all(Mend.is_number)):
			said.append("story.jobs.%s.at" % id)
			kept.at = [3, 4]  # By the rug.
		if kept.has("chose") and not Mend.is_number(kept.chose):
			said.append("story.jobs.%s.chose" % id)
			kept.erase("chose")
		if kept.has("mine") and not (kept.mine is Array and kept.mine.all(Mend.is_number)):  # What is to be carried on moving day.
			said.append("story.jobs.%s.mine" % id)
			kept.erase("mine")
		for flag: String in ["asked", "left"]:
			if kept.has(flag) and not kept[flag] is bool:
				said.append("story.jobs.%s.%s" % [id, flag])
				kept.erase(flag)


## What is wrong with the list, or "". Checked by tests.
static func fault(content: Content) -> String:
	var ids := []
	for job: Dictionary in all():
		if job.id in ids:
			return "two are called " + job.id
		ids.append(job.id)
		if job.place not in ["home", ANY] and not content.places.has(job.place):
			return "%s is nowhere: %s" % [job.id, job.place]
		if not job.has("who") and not job.has("spots"):
			return "%s has neither somebody nor somewhere" % job.id
		if job.has("who") and job.who not in ["little_one", "nipper", "crab"] and not Named.all().has(job.who) and not Folk.people().has(job.who):
			return "nobody is called " + job.who
		if job.has("spots") and not job.has("does") and not job.has("runs"):
			return "%s doesn't say what to do" % job.id
		if job.get("shows", []).size() not in [0, 2 if job.get("spots", []).size() > 1 else need(job) + 1]:
			return "%s doesn't show each step" % job.id
		for want: Dictionary in job.get("after", []) + job.get("needs", []) + job.get("passed", []) + job.get("until", []):
			if want.has("job") and by_id(want.job).is_empty():
				return "%s waits for no such job: %s" % [job.id, want.job]
		if job.has("early") and not Folk.moments().has(job.early) and not Folk.rides().has(job.early):
			return "nobody tells " + job.early
		for line: String in _lines(job):
			if line.length() > 130:
				return "too long to read in a bubble: " + line
	return ""


static func _lines(job: Dictionary) -> Array:
	var out: Array = job.get("ask", []) + job.get("again", []) + job.get("thanks", [])
	for by: String in ["says", "says_at"]:
		for at: String in job.get(by, {}):
			out += job[by][at]
	out += job.get("instead", [])
	if job.has("or"):
		out += job["or"].get("thanks", [])
	return out.reduce(func(all: Array, line: Variant) -> Array: return all + (line.say if line is Dictionary else [line]), [])
