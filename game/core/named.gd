class_name Named
extends RefCounted
## The animals with a name: who they are, how far each one's story has come, and who may turn up next. A story goes on as soon
## as what it waits for has been done. It waits as long as anybody likes, nothing in it runs out, and nothing here ever goes down. Who they are and every word of theirs is in data/neighbours.json. What they think of each
## other and of the player is in core/ties.gd. (friends/neighbours.gd is something else: friends who are away.)
## Saved in state.neighbours as {id: {told: {chapter: utc}, days, last_day, choice: {question: answer}, at, said: {line: times},
## did: {thing: [utc]}}}.
## `days` is how many different days were shared, and `at` where they live now if the story has moved them. Whoever has no
## chapter told hasn't been met. Ids are permanent, because saves refer to them. Chapters can be put in anywhere later on.
##
## A chapter is {id, after: wants in the language of core/deeds.gd, nights: since their last chapter, only where its own words
## need the time (a leg that heals, eggs that hatch), with: [others who have to be known, because they are in it], says: [line], choice: {id, ask, options: [{id, label, says, at}]}, at}.
## A line can also be {after, say}: it is said only if that holds. "bo: " in front means Bo says it, "~ " that it happens.
## `at` is where they live from then on, or {who: place} if others move too.
## `aside` is a chapter that nothing after it waits for: it is told whenever it fits, or never.
## `find` is {after, do}: once that holds somebody has spoken of them, and the page "In mind" says to go and see who it is.
## `do` is how the page "In mind" puts what a chapter waits for, if that is something done by hand.
## `tender` is what they say before something sad, so that the player can say "another day". Then it is asked again.
## `scene` is on a chapter that can be seen before it is told, such as somebody lying hurt. What is there stays until it has been
## heard, so nothing sad that somebody else has told that day holds it back.
##
## `lines` is what they say on a day with no news. `before` is what they do when touched before they'll talk: somebody who
## seemed to be part of the scenery, until something the player did changed their mind. `things` is what is said about things
## of theirs, by name.

const OPEN := 3  ## With so many who have something new to tell, nobody else turns up.
const KNOWN := 2  ## Chapters after which somebody has said what they want, and there is room for another face.
const LIGHTER := 3  ## Other things to hear between two sad ones, or else a night.
const NEW := {"told": {}, "days": 0, "last_day": "", "choice": {}, "at": "", "said": {}, "did": {}}

static var _data: Dictionary = _read()


static func _read() -> Dictionary:
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/neighbours.json"))
	for id: String in read.neighbours:
		Story.weave(read.neighbours[id].get("chapters", []), id + ":")
	return read


static func all() -> Dictionary:
	return _data.neighbours


static func about(id: String) -> Dictionary:
	return all().get(id, {})


static func chapters(id: String) -> Array:
	return about(id).get("chapters", [])


static func ensure(sim: Sim) -> void:
	var kept := of(sim)
	for id: String in kept.keys():
		if not kept[id] is Dictionary:
			kept.erase(id)
			continue
		for part: String in NEW:
			if not _alike(kept[id].get(part), NEW[part]):
				kept[id][part] = NEW[part].duplicate() if NEW[part] is Dictionary else NEW[part]
		for chapter: String in kept[id].told:  # It was told, whatever has become of the date.
			if not Mend.is_number(kept[id].told[chapter]):
				kept[id].told[chapter] = 0.0
		for wrong: Array in [["choice", func(v: Variant) -> bool: return v is String], ["said", Mend.is_number], ["did", func(v: Variant) -> bool: return v is Array]]:
			for key: String in kept[id][wrong[0]].keys():
				if not wrong[1].call(kept[id][wrong[0]][key]):
					kept[id][wrong[0]].erase(key)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.get("neighbours") is Dictionary:
		sim.state.neighbours = {}
	return sim.state.neighbours


## When each chapter was told, for a phone whose clock went backwards.
static func dates(sim: Sim) -> Array:
	return of(sim).values().map(func(kept: Dictionary) -> Dictionary: return kept.told)


static func _alike(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) or (a is int or a is float) and (b is int or b is float)


# --- How far it has come ------------------------------------------------------------------------------------------


## How many chapters have been told.
static func step(sim: Sim, id: String) -> int:
	return of(sim).get(id, NEW).told.size()


static func is_told(sim: Sim, id: String, chapter: String) -> bool:
	return of(sim).get(id, NEW).told.has(chapter)


static func is_met(sim: Sim, id: String) -> bool:
	return step(sim, id) > 0


## Whether the player knows who they are: met, or there and speaking in a chapter somebody else has told.
static func is_known(sim: Sim, id: String) -> bool:
	return is_met(sim, id) or all().keys().any(func(other: String) -> bool:
		return chapters(other).any(func(c: Dictionary) -> bool:
			return is_told(sim, other, c.id) and c.get("says", []).any(func(l: Variant) -> bool: return l is String and l.begins_with(id + ": "))))


static func is_over(sim: Sim, id: String) -> bool:
	return chapters(id).all(func(c: Dictionary) -> bool: return c.get("aside", false) or is_told(sim, id, c.id))


## What was chosen, or "" if nobody has been asked yet.
static func chosen(sim: Sim, id: String, question: String) -> String:
	return of(sim).get(id, NEW).choice.get(question, "")


## Where to find them now.
static func place_of(sim: Sim, id: String) -> String:
	var moved: String = of(sim).get(id, NEW).at
	return moved if moved != "" else about(id).get("at", "")


## How many nights have gone by between two times, by the player's own calendar and slept through in the game (core/sleep.gd).
## None if the clock was turned back.
static func nights(sim: Sim, from: float, to: float) -> int:
	return maxi(0, _day(to) - _day(from)) + Sleep.between(sim, from, to)


## The same between a chapter and the last one. For what is told in the evening a night lasts until noon, so that nobody speaks
## of last night while it is still going on.
static func _nights_to(sim: Sim, chapter: Dictionary, from: float, to: float) -> int:
	if {"evening": true} in chapter.get("after", []):
		return maxi(0, TurtleNights.night_of(to) - TurtleNights.night_of(from)) + Sleep.between(sim, from, to)
	return nights(sim, from, to)


static func _day(at: float) -> int:
	return floori((at + GameClock.zone()) / 86400.0)


## The chapter they would tell now, or {} if it isn't time or there are no more.
## One that is `loose` doesn't wait for those in front of it, once they have been met: in the main story some belong to somebody else's.
static func ready(sim: Sim, id: String, now: float) -> Dictionary:
	var waits := false
	for c: Dictionary in chapters(id):
		if is_told(sim, id, c.id) or waits and not (c.get("loose", false) and is_met(sim, id)):
			continue
		if _fits(sim, id, c, now):
			return c
		waits = waits or not c.get("aside", false)
	return {}


static func _fits(sim: Sim, id: String, chapter: Dictionary, now: float) -> bool:
	if is_met(sim, id) and _nights_to(sim, chapter, of(sim)[id].told.values().max(), now) < int(chapter.get("nights", 0)):
		return false
	if chapter.has("tender") and not chapter.get("scene", false) and was_tender(sim, now) or chapter.has("owns_up") and has_owned_up(sim, now):
		return false
	return chapter.get("with", []).all(func(other: String) -> bool: return is_met(sim, other)) and Deeds.met(sim, chapter.get("after", []))


## Whether something sad has been told just now, by anybody. A few other things come between two of them, or a night.
static func was_tender(sim: Sim, now: float) -> bool:
	var sad := _last_of(sim, "tender")
	return sad > 0.0 and nights(sim, sad, now) < 1 and heard_since(sim, sad) < LIGHTER and not (Story.on and _has_helped_since(sim, sad))


## Whether somebody has just owned up to a fib ("owns_up" on a chapter or a moment). Nobody does so straight after somebody else:
## one other thing is heard or done in between, or a night goes by.
static func has_owned_up(sim: Sim, now: float) -> bool:
	var at := _last_of(sim, "owns_up")
	return Story.on and at > 0.0 and nights(sim, at, now) < 1 and heard_since(sim, at) < 1 and not _has_helped_since(sim, at)


static func _last_of(sim: Sim, mark: String) -> float:
	var out := Folk.last_of(sim, mark)
	for id: String in all():
		for c: Dictionary in chapters(id):
			if c.has(mark) and is_told(sim, id, c.id):
				out = maxf(out, float(of(sim)[id].told[c.id]))
	return out


## Whether the player has done something by hand for anybody but whoever told the sad thing. In the main story one such is enough.
static func _has_helped_since(sim: Sim, sad: float) -> bool:
	for id: String in of(sim):
		if not of(sim)[id].told.values().any(func(t: Variant) -> bool: return float(t) == sad):
			for times: Array in of(sim)[id].did.values():
				if times.any(func(t: Variant) -> bool: return float(t) > sad):
					return true
	return false


## How many parts of anybody's story, animals and people, have been told after that time.
static func heard_since(sim: Sim, at: float) -> int:
	var out := 0
	for id: String in of(sim):
		out += of(sim)[id].told.values().filter(func(t: Variant) -> bool: return float(t) > at).size()
	for id: String in Favours.of(sim).told:
		out += int(":" not in id and float(sim.state.favours.told[id]) > at)  # An answer is no part of its own.
	return out


## How much has been heard in all, everybody met included. What once waited for so many days or visits goes by this too, so
## that a long day brings as much as a week of short ones.
static func heard_all(sim: Sim) -> int:
	return heard_since(sim, -1.0) + sim.state.people.size()


## The lines of a chapter that hold for this home, in order.
static func lines(sim: Sim, chapter: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for l: Variant in chapter.get("says", []):
		if l is String:
			out.append(l)
		elif Deeds.met(sim, l.get("after", [])):
			out.append(l.say)
	return out


## Goes on to the next chapter once the one that was ready has been heard. A chapter with a choice needs an answer, and
## without one it stays as it was, to be asked again. `next` is the one that was heard, as it may have got light since it
## began. Returns whether it went on.
static func tell(sim: Sim, id: String, now: float, answer := "", next := ready(sim, id, now)) -> bool:
	if next.is_empty() or is_told(sim, id, next.id):
		return false
	var option := {}
	if next.has("choice"):
		for o: Dictionary in next.choice.options:
			if o.id == answer:
				option = o
		if option.is_empty():
			return false
	var kept := _kept(sim, id)
	if next.has("choice"):
		kept.choice[next.choice.id] = answer
	kept.told[next.id] = now
	for moved: Variant in [next.get("at"), option.get("at")]:
		if moved is String:
			kept.at = moved
		elif moved is Dictionary:
			for who: String in moved:
				_kept(sim, who).at = moved[who]
	share(sim, id, now)
	sim.dirty = true
	return true


static func _kept(sim: Sim, id: String) -> Dictionary:
	if not of(sim).has(id):
		of(sim)[id] = NEW.duplicate(true)
	return of(sim)[id]


## A day spent with them. It counts once a day, however often it is called.
static func share(sim: Sim, id: String, now: float) -> void:
	if not is_met(sim, id):
		return
	var kept: Dictionary = of(sim)[id]
	var today := Crabs.day_of(now)
	if kept.last_day != today:
		kept.last_day = today
		kept.days = int(kept.days) + 1
		sim.dirty = true


## What they say when there is no news: the line heard least often of those that hold, and among those, one about something
## that has happened before one for any day. "" if they have nothing to say. `heard` says that it was said.
## `here` is where they are, for what they say about a plant (core/brought.gd).
static func small_talk(sim: Sim, id: String, here := "") -> String:
	var left_out: Array = TeaParty.data.not_at_table.get(id, []) if here == TeaParty.TABLE else []
	var said: Dictionary = of(sim).get(id, NEW).said
	var best := ""
	var least := INF
	for l: Variant in _lines(sim, id) + Brought.lines(sim, id, here) + TeaParty.hints(sim, id):
		if l is Dictionary and not Deeds.met(sim, l.get("after", [])):
			continue
		var words: String = l if l is String else l.say
		if words in left_out:
			continue
		if SeaFinds.is_new_line(sim, id, words):
			return words
		var worth := 2.0 * int(said.get(_key(words), 0)) + float(l is String or not Deeds.fits_now(l.get("after", [])))
		if worth < least:
			least = worth
			best = words
	return best


## Everything they may say on any day, and about what the sea brought back to them.
static func _lines(sim: Sim, id: String) -> Array:
	var washed := SeaFinds.later(sim, id)
	return about(id).get("lines", []) + ([washed] if washed != "" else [])


## A line that is new after months of others takes its place among them, or it would be said again and again until it had
## caught up with them.
static func heard(sim: Sim, id: String, words: String) -> void:
	if is_met(sim, id):
		var said: Dictionary = of(sim)[id].said
		var others := []
		SeaFinds.heard(sim, id, words)
		for l: Variant in about(id).get("lines", []):
			if l is Dictionary and l.say == words:
				Inklings.heard(sim, l)
		for l: Variant in _lines(sim, id):
			var other: String = l if l is String else l.say
			if other != words and (l is String or Deeds.met(sim, l.get("after", []))):
				others.append(int(said.get(_key(other), 0)))
		said[_key(words)] = maxi(int(said.get(_key(words), 0)), 0 if others.is_empty() else others.min()) + 1
		sim.dirty = true


## A line is known by its words, so that lines can be added anywhere.
static func _key(words: String) -> String:
	return words.md5_text().left(6)


## How somebody is with the player now, so that it is always plain who can be talked to:
##   "news"  has something new to tell, or can be met for the first time
##   "talks" is known, and has a word for any day
##   "not_yet" has a name and a mind of their own, but won't talk to the player yet. Touched, they do what is in `before`.
##   ""      isn't about
static func manner(sim: Sim, id: String, now: float) -> String:
	if is_met(sim, id):
		return "talks" if ready(sim, id, now).is_empty() and Favours.parcel_for(sim, id) == "" else "news"
	var may_come := arriving(sim, now, place_of(sim, id)) == id if about(id).has("turn") and not Story.is_about(sim, id) else not ready(sim, id, now).is_empty()  # Nobody the main story is about now waits for a turn.
	return "news" if may_come else "not_yet" if about(id).has("before") else ""


## Something done by hand for somebody, such as {"did": "hen:egg", "n": 3} waits for. It counts even before they have been met.
static func do(sim: Sim, id: String, thing: String, now: float) -> void:
	_kept(sim, id).did.get_or_add(thing, []).append(now)
	sim.dirty = true


static func did(sim: Sim, id: String, thing: String) -> int:
	return of(sim).get(id, NEW).did.get(thing, []).size()


# --- Who turns up next --------------------------------------------------------------------------------------------


## Those who come one after another, in order. Anybody without a "turn" has a way of their own into the game.
static func in_turn() -> Array:
	var ids := all().keys().filter(func(id: String) -> bool: return about(id).has("turn"))
	ids.sort_custom(func(a: String, b: String) -> bool: return about(a).turn < about(b).turn)
	return ids


## Whoever may be found for the first time now, or "", in one place or anywhere. Each place has its own, so that somebody
## the player hasn't gone to see keeps nobody else away, and once one has been met the rest wait until they have said what they want.
static func arriving(sim: Sim, now: float, place := "") -> String:
	var met := in_turn().filter(func(id: String) -> bool: return is_met(sim, id))
	if met.filter(func(id: String) -> bool: return not ready(sim, id, now).is_empty()).size() >= OPEN:
		return ""
	for id: String in met:
		if step(sim, id) < mini(KNOWN, chapters(id).size()) and not _waits_for_stranger(sim, id):
			return ""
	for id: String in in_turn():
		if not is_met(sim, id) and (place == "" or place_of(sim, id) == place) and not ready(sim, id, now).is_empty():
			return id
	return ""


## Whether what somebody has to say next waits for one who hasn't been met. They can't both wait for each other: a scene may
## bring somebody in before their turn.
static func _waits_for_stranger(sim: Sim, id: String) -> bool:
	for c: Dictionary in chapters(id):
		if not is_told(sim, id, c.id):
			return c.get("after", []).any(func(w: Dictionary) -> bool:
				var who := str(w.get("heard", w.get("chapter", ""))).get_slice(":", 0)
				return all().has(who) and not is_met(sim, who))
	return false


## What somebody the player knows would have to tell once it is dark, or {}.
static func after_dark(sim: Sim, id: String, now: float) -> Dictionary:
	if sim.by_night or not is_met(sim, id):
		return {}
	sim.by_night = true
	var next := ready(sim, id, now)
	sim.by_night = false
	return next


## The chapter that waits for something to be done by hand, once all before it has been told, or {}. `do` is what it is.
static func to_do(sim: Sim, id: String) -> Dictionary:
	for c: Dictionary in chapters(id) if is_met(sim, id) else []:
		if not is_told(sim, id, c.id) and not c.get("aside", false):
			return c if c.has("do") else {}
	return {}


## Those somebody has sent the player to find, in a place where the player has been, and who haven't been met yet.
static func to_find(sim: Sim) -> Array:
	return all().keys().filter(func(id: String) -> bool:
		return about(id).has("find") and not is_met(sim, id) and sim.been_to(place_of(sim, id)) and Deeds.met(sim, about(id).find.after))


## What is wrong with the data, or "". For tests.
static func fault(content: Content) -> String:
	for id: String in all():
		if not about(id).has("name") or ":" in id:
			return id + " has no name, or a colon in the id"
		var said: Array = _words(about(id).get("before", []) + about(id).get("lines", [])) + about(id).get("things", {}).values()
		if about(id).has("find") and Deeds.fault(content, about(id).find.after) != "":
			return "%s: %s" % [id, Deeds.fault(content, about(id).find.after)]
		var asked := []
		var told := []
		for l: Variant in about(id).get("lines", []):
			if l is Dictionary and Deeds.fault(content, l.get("after", [])) != "":
				return "%s: %s" % [id, Deeds.fault(content, l.get("after", []))]
		for c: Dictionary in chapters(id):
			if c.id in told or ":" in c.id:
				return "%s tells '%s' twice, or there is a colon in it" % [id, c.id]
			told.append(c.id)
			var wants: Array = c.get("after", []).duplicate()
			for l: Variant in c.get("says", []):
				if l is Dictionary:
					wants.append_array(l.get("after", []))
			var wrong := Deeds.fault(content, wants)
			if wrong != "":
				return "%s: %s" % [id, wrong]
			for other: String in c.get("with", []):
				if not all().has(other):
					return "%s: there is nobody called '%s'" % [id, other]
			said.append_array(_words(c.get("says", [])) + [c.get("tender", "")])
			if c.has("choice"):
				for o: Dictionary in c.choice.options:
					said.append_array(_words(o.get("says", [])))
				if c.choice.id in asked or c.choice.options.size() != 2:
					return "%s asks '%s' twice, or not between two things" % [id, c.choice.id]
				asked.append(c.choice.id)
		for l: String in said:
			if l.length() > 110:
				return "%s says too much at once: %s" % [id, l]
	return ""


static func _words(lines_of: Array) -> Array:
	return lines_of.map(func(l: Variant) -> String: return l if l is String else l.say)
