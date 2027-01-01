class_name Retold
extends RefCounted
## Everything somebody has told the player, in the order it was told, to read again: their first words, each chapter or moment
## of their story with the answer it was given, what they asked for and what they said to it. It is worked out from the dates
## the save already holds, so a home from before this page has all of it and nothing is written down for it.
## Each is {at, says: [line], question, answer, reply: [line]}. `at` is 0 where the home never wrote down the day.
##
## Only what was said is here. A line that was said only if something had happened by then is weighed by the dates, and left
## out where they can't tell. What people say on any day isn't here, because nobody wrote down when.

const LAST := 1e15  ## In the place of a date, for what must have come after all the others.


static func of(sim: Sim, one: Dictionary, words: Dictionary) -> Array:
	var out := _chapters(sim, one.id) if one.kind == "named" else _moments(sim, one.id, words)
	for i in out.size():
		out[i].turn = i
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var by: Array = [a.get("sort", a.at), b.get("sort", b.at)]
		return by[0] < by[1] or by[0] == by[1] and a.turn < b.turn)
	return out.filter(func(t: Dictionary) -> bool: return not t.says.is_empty())


## All the lines of one of them, the reply too.
static func lines(told: Dictionary) -> Array:
	return told.says + told.reply


static func _talk(at: float, says: Array, more := {}) -> Dictionary:
	return {"at": at, "says": says, "question": "", "answer": "", "reply": []}.merged(more, true)


# --- Animals with a name ----------------------------------------------------------------------------------------------


static func _chapters(sim: Sim, id: String) -> Array:
	var out := []
	var kept: Dictionary = Named.of(sim).get(id, Named.NEW)
	for c: Dictionary in Named.chapters(id):
		if not kept.told.has(c.id) or not c.get("recall", true):
			continue
		var at := float(kept.told[c.id])
		var says := _said_then(sim, c.get(_first_words(sim, at), c.says) if c.has("new") else c.says, at)
		var more := {}
		for o: Dictionary in c.get("choice", {}).get("options", []):
			if o.id == kept.choice.get(c.choice.id, ""):
				more = {"question": c.choice.ask, "answer": o.label, "reply": _said_then(sim, o.get("says", []), at)}
		out.append(_talk(at, says, more))
	for f: String in Favours.all():
		if Favours.is_washed(f) and Favours.all()[f].to == id and Favours.done(sim).has(f):
			out.append(_talk(float(Favours.done(sim)[f]), Favours.all()[f].take))
	return out


## The lines there were at that time. Some are only said after something else.
static func _said_then(sim: Sim, all: Array, at: float) -> Array:
	var says := []
	for l: Variant in all:
		if l is String:
			says.append(l)
		elif _held(sim, l.get("after", []), at) == 1:
			says.append(l.say)
	return says


## As Residents.first_words was when the first of the four said hello: on the day the home began, days after they came, or neither.
static func _first_words(sim: Sim, at: float) -> String:
	if Named.nights(sim, float(sim.state.creatures.get(Residents.CRABLETS, {}).get("since_utc", at)), at) > 0:
		return "late"
	return "new" if Named.nights(sim, float(sim.state.created_utc), at) == 0 else "here"


# --- The people -------------------------------------------------------------------------------------------------------


static func _moments(sim: Sim, who: String, words: Dictionary) -> Array:
	var about := Folk.about(who)
	var out := [_talk(0.0, about.get("first", []))]
	var f := Favours.of(sim)
	var choice: Dictionary = about.get("choice", {})
	if not choice.is_empty() and Folk.of(sim).said.has("choice " + who):
		var said: Dictionary = words.choices[choice.id]
		var picked: int = ["a", "b"].find_custom(func(which: String) -> bool:
			return sim.content.choices.get(choice.id, {}).get(which, {}).get("id", "") == sim.state.choices.get(choice.id))
		out.append(_talk(float(Deeds._dates(sim, "choice").get(choice.id, 0.0)), choice.say, {"question": said.ask, "answer": said.options[picked]} if picked >= 0 else {}))
	if who == "nell" and sim.seen("told:cup"):
		out.append(_the_cup(sim, words.jetty))
	for id: String in Folk.rides():
		var ride: Dictionary = Folk.rides()[id]
		if ride.who == who and f.told.has(id) and ride.has("ask"):  # Nobody knows whether they were seen off, so that isn't here.
			out.append(_talk(float(f.told[id]), _version(sim, ride.ask, float(f.told[id])), {"question": ride.question, "answer": words.known.room, "reply": _version(sim, ride.yes, float(f.told[id]))}))
	for id: String in Folk.moments():
		var m: Dictionary = Folk.moments()[id]
		if m.who != who or not f.told.has(id) or not m.get("recall", true):
			continue
		var more := {}
		for o: Dictionary in m.get("asks", {}).get("options", []):
			if f.told.has("%s:%s" % [id, o.id]):
				more = {"question": m.asks.question, "answer": o.label, "reply": o.reply}
		out.append(_talk(float(f.told[id]), _version(sim, m.say, float(f.told[id])), more))
	for id: String in Favours.all():
		var a: Dictionary = Favours.all()[id]
		if not f.asked.has(id):
			continue
		var asked := float(f.asked[id])
		var done := float(f.done.get(id, 0.0))
		var at_once: bool = f.done.has(id) and asked == done and not a.has("to")  # Done before anybody asked, so nobody did.
		if a.who == who and not at_once and not Favours.is_lost(id):
			out.append(_talk(asked, _version(sim, a.ask, asked)))
		if f.done.has(id) and a.get("to", a.who) == who:
			out.append(_talk(done, _version(sim, a.take if a.has("to") else a.get("already", a.thanks) if at_once else a.thanks, done)))
	return out


## The end of the ferry story has no date. It came before whatever waited for it.
static func _the_cup(sim: Sim, words: Dictionary) -> Dictionary:
	var before := LAST
	var tells := Folk.moments().values().map(func(m: Dictionary) -> Array: return [m, Favours.of(sim).told.get(m.id, LAST)])
	for id: String in Named.all():
		tells.append_array(Named.chapters(id).map(func(c: Dictionary) -> Array: return [c, Named.of(sim).get(id, Named.NEW).told.get(c.id, LAST)]))
	for t: Array in tells:
		if t[0].get("after", []).any(func(w: Dictionary) -> bool: return str(w.get("seen", "")) == "told:cup"):
			before = minf(before, float(t[1]) - 1.0)
	var waved: Array = words.waved
	if Favours.is_told(sim, "r_bartle"):  # Before or after this, and so one of two ways to begin.
		waved = waved.filter(func(l: String) -> bool: return l in words.waved_home)
	return _talk(0.0, words.gives + words.hello + waved, {"sort": before})


## What was said of words that come in more than one version. Where the dates can't tell, only the lines that all of those have.
static func _version(sim: Sim, say: Variant, at: float) -> Array:
	if say is String:
		return [say]
	if say.is_empty() or not say[0] is Dictionary:
		return say
	var may := []
	for v: Dictionary in say:
		var held := _held(sim, v.get("after", []), at)
		if held != 0:
			may.append(v.say if v.say is Array else [v.say])
		if held == 1:
			break
	if may.is_empty():
		return []
	return may[0].filter(func(l: String) -> bool: return may.all(func(other: Array) -> bool: return l in other))


# --- What was so by then ----------------------------------------------------------------------------------------------


## Whether wants in the language of core/deeds.gd held at a time gone by: 1 if they did, 0 if not, and -1 if there is no telling.
static func _held(sim: Sim, wants: Array, at: float) -> int:
	return wants.reduce(func(so_far: int, w: Dictionary) -> int:
		var one := _held_one(sim, w, at)
		return 0 if so_far == 0 or one == 0 else mini(so_far, one), 1)


static func _held_one(sim: Sim, want: Dictionary, at: float) -> int:
	if want.has("any") and want.any is Array:
		var each: Array = want.any.map(func(w: Dictionary) -> int: return _held_one(sim, w, at))
		return 1 if 1 in each else -1 if -1 in each else 0
	if want.has("not"):
		return [1, 0, -1][_held(sim, want.not, at)]
	var kind := Deeds.kind_of(want)
	var which: Variant = want.get(kind)
	if kind == "chose":
		var who: String = which.get_slice(":", 0)
		var answer := Named.chosen(sim, who, which.get_slice(":", 1))
		if answer == "":
			return 0
		for c: Dictionary in Named.chapters(who):
			if c.get("choice", {}).get("id", "") == which.get_slice(":", 1):
				return int(answer == want.get("is", answer)) if _by(Named.of(sim)[who].told.get(c.id, 0.0), at) == 1 else _by(Named.of(sim)[who].told.get(c.id, 0.0), at)
		return -1
	if kind not in ["told", "chapter", "heard", "cup", "favour"] or want.has("n"):
		return -1
	var dates := Deeds._dates(sim, kind) if kind != "heard" else Deeds._dates(sim, "told").merged(Deeds._dates(sim, "chapter"))
	var out := 1
	for id: String in which if which is Array else [which]:
		var one := 0 if not dates.has(id) else _by(dates[id], at)
		out = 0 if out == 0 or one == 0 else mini(out, one)
	return out


## Whether something with this date had happened by then.
static func _by(when: float, at: float) -> int:
	return -1 if when <= 0.0 or at <= 0.0 else int(when <= at)
