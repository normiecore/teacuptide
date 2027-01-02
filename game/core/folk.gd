class_name Folk
extends RefCounted
## The people of the island: who is about, where, and what they say next. Whoever is met says what is new first, and never
## repeats a line while there is one they haven't said. Nobody waits for an answer, and nobody has to be looked for.
## Who they are and every word of theirs is in data/folk.json. What they ask for is in core/favours.gd. What a line waits
## for is in the language of core/deeds.gd.
## Saved in state.folk as {said: {line: times}, about: {place: [who]}, last: {who: visit}, today: {who or line: n}, visit,
## aboard: [{id, who, walks, visit}], rode: {ride: visit}, news: [line]}. `aboard` is who is sitting on the crab for a while,
## and `news` is what Nipper has yet to pass on. `caller` is who has dropped in for tea: {who, visit}.

const LINES := 2  ## Everyday lines one person has in one visit. After that they have things to get on with, and the rest keeps.
const NOBODY := 3  ## One beach in this many has nobody extra on it.
const SEATS := 2
const TOWN := "hill_town"  ## Where people live who never come down to the shore. Everybody at home there is out and about at once.
const TEA := 4  ## Visits between one person dropping in and the next, at the least.

static var _data: Dictionary = _read()
static var _rides := {}
static var _moments := {}


static func _read() -> Dictionary:
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/folk.json"))
	Story.weave(read.moments)
	Story.weave(read.rides)
	Story.weave_people(read.people)
	_moments = {}
	_rides = {}
	return read


static func people() -> Dictionary:
	return _data.people


static func moments() -> Dictionary:
	if _moments.is_empty():
		for m: Dictionary in _data.moments:
			_moments[m.id] = m
	return _moments


static func rides() -> Dictionary:
	if _rides.is_empty():
		for r: Dictionary in _data.rides:
			_rides[r.id] = r
	return _rides


static func about(who: String) -> Dictionary:
	return people().get(who, Named.all().get(who, {"name": "Somebody"}))  # An animal with a name can be brought something too.


## What is written over their words. One of them can end up with another name for good.
static func name_of(who: String, sim: Sim = null) -> String:
	if sim and about(who).has("called") and Deeds.met(sim, about(who).called.after):
		return about(who).called.name
	return about(who).name


## The same in the middle of a sentence: "Mr Dace", and not "Mr Dace, on holiday".
static func called(who: String, sim: Sim = null) -> String:
	return name_of(who, sim).get_slice(",", 0)


static func ensure(sim: Sim) -> void:
	of(sim)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("folk"):
		sim.state.folk = {}
	var f: Dictionary = sim.state.folk
	if f.size() < 9:
		f.merge({"said": {}, "about": {}, "last": {}, "today": {}, "visit": 0, "aboard": [], "rode": {}, "news": [], "caller": {}})
	return f


## The giant crab has come to another beach. Whoever is there has something to say, as at the start of a visit, so that a long
## day is no poorer than several short ones.
static func landed(sim: Sim) -> void:
	of(sim).about = {}
	of(sim).today = {}


## Once at the start of a visit. Everybody may have moved on, and has something to say again.
static func new_visit(sim: Sim, now: float) -> void:
	var f := of(sim)
	f.visit = int(sim.state.visit.number)
	f.about = {}
	f.today = {}
	for seat: Dictionary in seats(sim):
		if not has_landed(sim, seat):
			seat.erase("landed")
		elif not seat.has("landed"):
			seat.landed = f.visit
		elif not rides()[seat.id].get("waits", false):  # They had a whole visit to be seen off in, so they have seen themselves off.
			f.news.append(rides()[seat.id].left)
			f.today["off " + seat.who] = 1  # And are still to be seen going down the ladder, play/islanders.gd.
			get_off(sim, seat, now)
	for id: String in rides():  # Those who come by themselves.
		if rides()[id].get("comes", false) and _may_ride(sim, id):
			board(sim, id)
	_drop_in(sim)
	sim.dirty = true


# --- Dropping in for tea ------------------------------------------------------------------------------------------------


## Whoever lives in Washing Cove may walk over and sit at the table for a while. They stay until the player next comes back.
static func _drop_in(sim: Sim) -> void:
	var f := of(sim)
	var last: int = int(f.caller.get("visit", 0))
	if last > 0 and int(f.visit) - last < TEA or not sim.is_walking() and sim.state.crab.place == "washing_cove":  # They could be seen at home.
		return
	if not sim.state.home.items.any(func(i: Dictionary) -> bool: return "table" in sim.content.objects.get(i.id, {}).get("tags", [])):
		return
	var can: Array = people().keys().filter(func(who: String) -> bool:
		return may_visit(sim, who) and _data.lines.get(who, []).any(func(l: Variant) -> bool: return l is Dictionary and l.get("where", "") is String and l.get("where", "") == "home"))
	if can.is_empty() or hash([sim.state.save_id, "tea", f.visit]) % 3 == 0:  # So that it isn't like clockwork.
		return
	can.sort_custom(func(a: String, b: String) -> bool: return int(f.last.get(a, 0)) < int(f.last.get(b, 0)))
	f.caller = {"who": can[0], "visit": int(f.visit)}


## Whether somebody lives near enough to walk over, and is free to.
static func may_visit(sim: Sim, who: String) -> bool:
	return not (who == "nell" and Cove.is_needed(sim)) and (is_home(sim, who) or who == "nell" and Favours.is_told(sim, "m_packed")) and is_known(sim, who) and not is_aboard(sim, who)


## Who is having tea at home now, or "".
static func caller(sim: Sim) -> String:
	var c: Dictionary = of(sim).caller
	if c.get("who", "") == "nell" and Cove.is_needed(sim):  # She has something to do at home.
		return ""
	return c.who if int(c.get("visit", -1)) == int(of(sim).visit) and not is_aboard(sim, c.who) else ""


# --- Who is where -------------------------------------------------------------------------------------------------------


static func is_known(sim: Sim, who: String) -> bool:
	return int(sim.state.people.get(who, {}).get("talks", 0)) > 0


static func is_home(sim: Sim, who: String) -> bool:
	return about(who).has("home") and Favours.is_told(sim, about(who).home)


## Where to look for somebody who keeps to one place, or "". Whoever has come for tea is at home.
static func usual_place(sim: Sim, who: String) -> String:
	if who == "nell":
		return Cove.nell_place(sim)
	if who == "bartle" and FerryHouse.meets(sim):
		return "river_mouth"
	if is_aboard(sim, who) or caller(sim) == who:
		return ""
	if is_up(sim, who):
		return TOWN
	return "washing_cove" if is_home(sim, who) else about(who).get("at", "")


## The same for whoever brings somebody something. Bartle keeps to his beach, but some days he sits up on the shell.
static func look_for(sim: Sim, who: String) -> String:
	if Named.all().has(who):
		return Tasks.where_now(sim, who)
	if Lenses.keeps(sim, who) and not is_aboard(sim, who) and caller(sim) != who:
		return Lenses.PLACE
	return "" if who == "bartle" and Shore.bartle_is_visiting(sim) else usual_place(sim, who)


static func is_aboard(sim: Sim, who: String) -> bool:
	return seats(sim).any(func(seat: Dictionary) -> bool: return seat.who == who)


## Whether somebody from below has gone up to the town for the day: until they have told what they found there, and then until
## the player has been somewhere else.
static func is_up(sim: Sim, who: String) -> bool:
	if not sim.content.places.has(TOWN) or not about(who).has("goes_up"):
		return false
	if of(sim).about.has(TOWN):
		return who in of(sim).about[TOWN]
	var why: String = about(who).goes_up
	return not Favours.is_told(sim, why) and Deeds.met(sim, moments()[why].after) and not is_aboard(sim, who) and who != caller(sim)


## The way up to the town has just been opened. Whoever lives there is at home. Those from below, who may be on the beach
## behind the player at this moment, only go up another day.
static func town_opens(sim: Sim) -> void:
	of(sim).about[TOWN] = people().keys().filter(func(who: String) -> bool: return _is_in_town(sim, who))
	sim.dirty = true


## Whether somebody has come home to the town up the hill.
static func _is_in_town(sim: Sim, who: String) -> bool:
	return about(who).get("at", "") == TOWN and may_come(sim, who)


## Whether somebody is about on the island yet.
static func may_come(sim: Sim, who: String) -> bool:
	return Deeds.met(sim, about(who).get("after", [])) or Story.begins_anew(who) and is_known(sim, who)


## Who else is on this beach. It is settled the first time anyone looks, and stays so for the visit.
static func guests_at(sim: Sim, place: String) -> Array:
	var f := of(sim)
	if place == TOWN and not f.about.has(place):
		f.about[place] = people().keys().filter(func(who: String) -> bool: return _is_in_town(sim, who) or is_up(sim, who))
		sim.dirty = true
	if not f.about.has(place):
		if place == "washing_cove" and sim.content.places.has(TOWN):  # Whoever is up there today isn't down here.
			guests_at(sim, TOWN)
		var elsewhere: Array = f.about.values().reduce(func(all: Array, some: Array) -> Array: return all + some, [])
		var cove := place == "washing_cove"
		var can: Array = people().keys().filter(func(who: String) -> bool:
			var a := about(who)
			return who not in elsewhere and (place == Lenses.PLACE or not Lenses.keeps(sim, who)) and who != caller(sim) and not _is_parted(sim, who) and (is_home(sim, who) and not is_up(sim, who) if cove else place in a.get("roams", []) and may_come(sim, who)))
		can.sort_custom(func(a: String, b: String) -> bool:
			var worth := [_worth(sim, a, place), _worth(sim, b, place)]
			return worth[0] > worth[1] if worth[0] != worth[1] else int(f.last.get(a, 0)) < int(f.last.get(b, 0)))
		if not cove and not can.is_empty() and not has_news(sim, can[0], place) and Scenes.brings(sim, place, can).is_empty() and hash([sim.state.save_id, place, f.visit]) % NOBODY == 0:
			can = []
		var sure: int = can.filter(func(who: String) -> bool: return _worth(sim, who, place) > 1).size()  # As well as the usual two, so that nobody's news waits for it.
		var here := Scenes.brings(sim, place, can)
		if here.is_empty() or cove:
			here += can.filter(func(who: String) -> bool: return who not in here).slice(0, 2 + sure if cove else 1)
		if place == Lenses.PLACE and Lenses.FROM in can and Lenses.keeps(sim, Lenses.FROM) and Lenses.FROM not in here:  # Whoever else is there, he waits.
			here.append(Lenses.FROM)
		for who: String in here.duplicate():  # And whoever is in what they are about to tell.
			for other: String in _others_in(_moment_for(sim, who, _around("beach", place, who))):
				if other in can and other not in here:
					here.append(other)
		f.about[place] = here
		if place == FarSand.BESIDE:
			f.about[FarSand.PLACE] = here.filter(func(who: String) -> bool: return _goes_far(sim, who))
		sim.dirty = true
	var sure_of := Chairs.here(sim, place)  # As it is now, not as it was settled.
	var all: Array = f.about[place].filter(func(who: String) -> bool: return who not in sure_of and not Chairs.is_elsewhere(sim, who, place)) + sure_of
	return CoveStory.also(sim, place, all.filter(func(who: String) -> bool: return not is_aboard(sim, who) and who != caller(sim) and not _is_parted(sim, who)))


## Whether somebody on Long Sand is at the far end of it today. Settled with the rest, so they stay put for the visit.
static func is_far(sim: Sim, who: String) -> bool:
	if Chairs.is_on(sim) and who in [Chairs.SITS, Chairs.DRAWS]:
		return sim.state.crab.place == FarSand.BESIDE and (who == Chairs.SITS or Chairs.sits_too(sim))
	return sim.state.crab.place == FarSand.BESIDE and who in of(sim).about.get(FarSand.PLACE, []) and who in of(sim).about.get(FarSand.BESIDE, [])


## Only somebody who is known and has nothing new to say, so that nobody has to be looked for out there. Mr Dace is always on
## his deck, once he has one.
static func _goes_far(sim: Sim, who: String) -> bool:
	if who == "holiday" and Deck.is_up(sim):
		return true
	if not is_known(sim, who) or has_news(sim, who, FarSand.BESIDE):
		return false
	match who:
		"choir_low":  # When the flat is dry.
			return not FarSand.is_under(FarSand.HUMS, Wildlife.tide(float(sim.state.last_seen_utc)))
		"holiday":
			return hash([sim.state.save_id, "far", int(of(sim).visit)]) % 2 == 0
	return false


## Who comes first on a beach. In Washing Cove that is whoever got off the crab there this visit, then whoever the player has
## something to tell, because both are looked for there.
static func _worth(sim: Sim, who: String, place: String) -> int:
	if place == "washing_cove":
		var ride: String = about(who).get("home", "")
		if ride != "" and rides()[ride].who == who and int(of(sim).rode.get(ride, -1)) == int(of(sim).visit):
			return 3
		if Favours.ready_from(sim, who) != "" or Favours.parcel_for(sim, who) != "":
			return 2
	if _moment_for(sim, who, _around("beach", place, who)).has("starts"):  # Nobody else can begin that quest.
		return 2
	if Story.on and (not StoryJobs.with(sim, who, place).is_empty() or _ride_for(sim, who) in Story.about(Story.part(sim)).get("rides", [])):  # The story is about them now.
		return 2
	return int(has_news(sim, who, place))


## Whether whoever they are looking for is sitting on the crab just now. The two of them meet once both have got off.
static func _is_parted(sim: Sim, who: String) -> bool:
	return rides().values().any(func(r: Dictionary) -> bool: return r.who == who and r.has("apart") and is_aboard(sim, r.apart))


## Whether somebody has more to say than the time of day.
static func has_news(sim: Sim, who: String, place: String) -> bool:
	return not is_known(sim, who) or has_lenses(sim, who) and Lenses.open_list(sim) == "" and _lists_offered(sim) <= Lenses.owned(sim).size() - 1 or Favours.next_from(sim, who) != "" or Favours.ready_from(sim, who) != "" or Favours.parcel_for(sim, who) != "" \
			or not _moment_for(sim, who, _around("beach", place, who)).is_empty() or _ride_for(sim, who) != ""


## Who begins a quest, as {id, who} of the moment in which they do, or {} for one that nobody has to begin.
static func starter(quest: String) -> Dictionary:
	for id: String in moments():
		if moments()[id].get("starts", "") == quest:
			return moments()[id]
	return {}


## Who the player has it from, or "".
static func gave(sim: Sim, quest: String) -> String:
	var m := starter(quest)
	return m.who if not m.is_empty() and Favours.is_told(sim, m.id) else ""


# --- What they say next -------------------------------------------------------------------------------------------------


## The next thing somebody has to say, as {kind, id, say}, with `asks` for a question. `where` is "beach", "aboard", or "home"
## for somebody who has dropped in. Nothing is settled until heard() is called with it.
static func next(sim: Sim, who: String, where := "beach") -> Dictionary:
	var a := about(who)
	if not is_known(sim, who):
		return _saying(sim, "first", who, Locals.back(sim, who) + a.first)
	var parcel := Favours.parcel_for(sim, who)
	if parcel != "":
		return _saying(sim, "parcel", parcel, Favours.all()[parcel].take)
	var ready := Favours.ready_from(sim, who)
	if ready != "":
		return _saying(sim, "thanks", ready, Favours.all()[ready].thanks)
	var around := _around(where, TOWN if who in of(sim).about.get(TOWN, []) else sim.state.crab.place, who)
	if where == "beach" and is_far(sim, who):
		around.append("far")
	if where == "aboard":
		var seat := seat_of(sim, who)
		if not seat.is_empty() and has_landed(sim, seat):
			var ride: Dictionary = rides()[seat.id]
			if ride.has("stays") and not Favours.is_told(sim, ride.stays):
				return _saying(sim, "moment", ride.stays, moments()[ride.stays].say)
			if Deeds.met(sim, ride.get("until", [])):
				return _saying(sim, "off", seat.id, ride.off)
	var moment := _moment_for(sim, who, around)
	if not moment.is_empty():
		var out := _saying(sim, "moment", moment.id, moment.say)
		if moment.has("asks"):
			out.asks = moment.asks
		if moment.has("tender"):
			out.tender = moment.tender
		return out
	if where == "beach":
		if a.has("choice") and not sim.state.choices.has(a.choice.id) and not _said_today(sim, "choice " + who):
			return _saying(sim, "choice", "choice " + who, a.choice.say).merged({"asks": a.choice})
		var ride := _ride_for(sim, who)
		if ride != "":
			return _saying(sim, "ride", ride, rides()[ride].ask).merged({"asks": rides()[ride]})
		if has_lenses(sim, who) and not _said_today(sim, "lenses"):
			return _lenses(sim)
		var favour := Favours.next_from(sim, who)
		if favour != "":
			var f: Dictionary = Favours.all()[favour]
			if Favours.is_met(sim, favour):  # Done before anybody asked.
				return _saying(sim, "thanks", favour, f.get("already", f.thanks))
			return _saying(sim, "ask", favour, f.ask)
		for id: String in Favours.open_ids(sim):
			if Favours.all()[id].who == who and not Lenses.is_list(id) and not _said_today(sim, "again " + id):
				return _saying(sim, "again", "again " + id, [Favours.all()[id].again])
	var today := int(of(sim).today.get(who, 0))
	if today < LINES:
		var line := _line_for(sim, who, around)
		if not line.is_empty():
			return _saying(sim, "line", _name(who, line), line.say).merged({"level": _level(sim, who, around, line)})
	var enough: Array = a.get("enough_aboard", a.enough) if where == "aboard" else a.enough
	return _saying(sim, "enough", "", [enough[(int(of(sim).visit) + today) % enough.size()]])


## Whether this person still has a lens for the player (core/lenses.gd).
static func has_lenses(sim: Sim, who: String) -> bool:
	return who == Lenses.FROM and Lenses.lists().any(func(id: String) -> bool: return not Favours.of(sim).done.has(id))


## On how many visits he has asked. Once for each lens is news, and any more isn't.
static func _lists_offered(sim: Sim) -> int:
	return int(of(sim).said.get("lenses", 0))


## He asks which list it is to be. Once one is open he asks how that is going, and it can be changed for another.
static func _lenses(sim: Sim) -> Dictionary:
	var said: Dictionary = _data.lenses
	var now := Lenses.open_list(sim)
	if now != "":
		return _saying(sim, "list", "lenses", [Favours.all()[now].again]).merged({"asks": said})
	return _saying(sim, "lenses", "lenses", said.say if _lists_offered(sim) == 0 else said.more).merged({"asks": said})


## The player has picked a list. Returns what he says to that, and what was handed over if its four had been photographed before.
static func picks(sim: Sim, id: String, now: float) -> Dictionary:
	Lenses.pick(sim, id, now)
	var f: Dictionary = Favours.all()[id]
	return {"say": f.already, "got": Favours.finish(sim, id, now)} if Favours.is_met(sim, id) else {"say": f.ask, "got": {}}


## An everyday line for somebody who sits at the player's table, or [] if they have none left for today.
static func table_talk(sim: Sim, who: String) -> Array:
	var line := _line_for(sim, who, ["home"])
	if line.is_empty() or int(of(sim).today.get(who, 0)) >= LINES:
		return []
	var what := _saying(sim, "line", _name(who, line), line.say).merged({"level": _level(sim, who, ["home"], line)})
	heard(sim, who, what, float(sim.state.last_seen_utc))
	return what.say


## Some words come in more than one version, of which the first that fits is said.
static func _saying(sim: Sim, kind: String, id: String, say: Variant) -> Dictionary:
	if say is Array and not say.is_empty() and say[0] is Dictionary:
		for version: Dictionary in say:
			if Deeds.met(sim, version.get("after", [])):
				say = version.say
				break
	return {"kind": kind, "id": id, "say": [say] if say is String else say}


## The player would rather hear it another day. It is asked again on another visit.
static func put_off(sim: Sim, moment: String) -> void:
	_say(sim, moment)


## When one of the people last told something with this mark, or 0. "tender" is something sad. Named.was_tender asks.
static func last_of(sim: Sim, mark: String) -> float:
	var out := 0.0
	for id: String in moments():
		if moments()[id].has(mark) and Favours.is_told(sim, id):
			out = maxf(out, float(Favours.of(sim).told[id]))
	return out


## It has been said to the end. Settles whatever comes of it, and returns what was handed over, as Favours.hand_over does.
## What was asked is settled by its answer.
static func heard(sim: Sim, who: String, what: Dictionary, now: float) -> Dictionary:
	var f := of(sim)
	sim.talk(who)
	f.last[who] = int(sim.state.visit.number)
	f.today[who] = int(f.today.get(who, 0)) + int(what.kind == "line")
	match what.kind:
		"parcel", "thanks":
			return Favours.finish(sim, what.id, now)
		"off":
			return get_off(sim, seat_of(sim, who), now)
		"ask":
			Favours.ask(sim, what.id, now)
		"moment":
			f.today["moment " + who] = int(f.today.get("moment " + who, 0)) + int(not moments()[what.id].has("starts"))
			if what.has("asks"):
				_say(sim, what.id)
			else:
				Favours.tell(sim, what.id, now)
				for seat: Dictionary in seats(sim):
					if rides()[seat.id].get("stays", "") == what.id and not rides()[seat.id].has("until"):  # Not this time, but the next.
						seat.walks = int(sim.state.crab.walks)
						seat.erase("landed")
				return Favours.hand_over(sim, moments()[what.id].get("gives", {}), who, now)
		"line", "choice", "again", "ride", "lenses", "list":
			f.said[what.id] = maxi(int(f.said.get(what.id, 0)), int(what.get("level", 0)))
			_say(sim, what.id)
			if what.kind == "line" and what.has("say"):
				SeaFinds.heard(sim, who, what.say[0])
				for line: Variant in _data.lines.get(who, []):
					if line is Dictionary and _name(who, line) == what.id:
						Inklings.heard(sim, line)
	return {}


## An answer to what was asked in a moment. What the person says to it is in the option.
static func answer(sim: Sim, moment: String, option: Dictionary, now: float) -> Dictionary:
	Favours.tell(sim, moment, now)
	Favours.tell(sim, "%s:%s" % [moment, option.id], now)
	return Favours.hand_over(sim, moments()[moment].get("gives", {}), moments()[moment].who, now)


## `where` is one place or a list of them.
static func _is_here(sim: Sim, what: Dictionary, around: Array) -> bool:
	if what.has("with") and not sim.content.places.has(what.with):  # About a place that players can't go to yet.
		return false
	if what.get("at", sim.state.crab.place) != sim.state.crab.place:
		return false
	var where: Variant = what.get("where", "beach")
	return around.any(func(a: String) -> bool: return a in where if where is Array else a == where)


static func _around(where: String, place: String, who := "") -> Array:
	if where == "beach" and place == TOWN:
		return ["beach" if about(who).get("at", "") == TOWN else "town"]
	return ["beach", "cove"] if where == "beach" and place == "washing_cove" else [where]


## How many moments somebody tells in one visit. Whoever comes by about once a week hears two, or the story would take a year.
static func _at_once(sim: Sim) -> int:
	var days := (float(sim.state.last_seen_utc) - float(sim.state.created_utc)) / 86400.0
	return 2 if days >= 4.0 * int(sim.state.visit.number) else 1


## The first moment of the story that is due from somebody here and has not been told, one or two a visit. A question put off comes again next time.
static func _moment_for(sim: Sim, who: String, around: Array) -> Dictionary:
	for id: String in Story.first_said() + moments().keys():  # What a step of a side story waits for goes before their other news.
		var m: Dictionary = moments()[id]
		if m.who == who and _is_here(sim, m, around) and not Favours.is_told(sim, id) and not _said_today(sim, id) and (m.get("soon", false) or m.has("starts") or int(of(sim).today.get("moment " + who, 0)) < _at_once(sim)) \
				and Deeds.met(sim, m.get("after", [])) and not (m.has("tender") and Named.was_tender(sim, float(sim.state.last_seen_utc))) \
				and not (m.has("owns_up") and Named.has_owned_up(sim, float(sim.state.last_seen_utc))) \
				and _others_in(m).all(func(other: String) -> bool: return _is_in_town(sim, other) if about(who).get("at", "") == TOWN else _is_in_cove(sim, other)):
			return m
	return {}


## Who else has words in a moment, and so has to be there for it.
static func _others_in(m: Dictionary) -> Array:
	return people().keys().filter(func(who: String) -> bool: return not m.is_empty() and who != m.who and '"%s: ' % who in str(m.say))


## Whether somebody who lives in Washing Cove is there this visit or, before that is settled, would come along.
static func _is_in_cove(sim: Sim, who: String) -> bool:
	if who == "nell":
		return Cove.nell_place(sim) == "washing_cove"
	var settled: Dictionary = of(sim).about
	if settled.has("washing_cove"):
		return who in guests_at(sim, "washing_cove")
	return is_home(sim, who) and not is_up(sim, who) and not is_aboard(sim, who) and who != caller(sim) and not _is_parted(sim, who) \
			and not settled.values().any(func(some: Array) -> bool: return who in some)


static func _say(sim: Sim, id: String) -> void:
	var f := of(sim)
	f.said[id] = int(f.said.get(id, 0)) + 1
	f.today[id] = 1
	sim.dirty = true


static func _said_today(sim: Sim, id: String) -> bool:
	return of(sim).today.has(id)


## A line is known by its words, so that lines can be added anywhere without anybody repeating themselves.
static func _name(who: String, line: Dictionary) -> String:
	return "%s %s" % [who, str(line.say).md5_text().left(6)]


## The line heard least often. Among those, what fits this moment comes before what could be said any day.
static func _line_for(sim: Sim, who: String, around: Array) -> Dictionary:
	var said: Dictionary = of(sim).said
	var best := {}
	var least := INF
	for line: Variant in _lines(sim, who) + TeaParty.hints(sim, who):
		if not line is Dictionary:
			line = {"say": line}
		var id := _name(who, line)
		if not _is_here(sim, line, around) or _said_today(sim, id) or not Deeds.met(sim, line.get("after", [])):
			continue
		var worth := 2.0 * int(said.get(id, 0)) + float(not Deeds.fits_now(line.get("after", [])))
		if str(line.get("where", "")) == "far":  # They can only be said on some days.
			worth -= 1.5
		if line.say is String and SeaFinds.is_new_line(sim, who, line.say):
			worth -= 1000.0
		if worth < least:
			least = worth
			best = line
	return best


## Everything they may say on any day, and about what the sea brought back to them.
static func _lines(sim: Sim, who: String) -> Array:
	var washed := SeaFinds.later(sim, who)
	return _data.lines.get(who, []) + ([washed] if washed != "" else [])


## How often the others that could be said now have been. A line that is new after months of them starts from there, or it
## would be said on every visit until it had caught up.
static func _level(sim: Sim, who: String, around: Array, but: Dictionary) -> int:
	var said: Dictionary = of(sim).said
	var least := -1
	for line: Variant in _lines(sim, who) + TeaParty.hints(sim, who):
		if not line is Dictionary:
			line = {"say": line}
		if str(line.say) == str(but.say) or not _is_here(sim, line, around) or not Deeds.met(sim, line.get("after", [])):
			continue
		var times := int(said.get(_name(who, line), 0))
		least = times if least < 0 else mini(least, times)
	return maxi(least, 0)


# --- Coming along for a walk --------------------------------------------------------------------------------------------


static func _may_ride(sim: Sim, id: String) -> bool:
	var f := of(sim)
	var ride: Dictionary = rides()[id]
	if f.aboard.size() >= SEATS or is_aboard(sim, ride.who) or not Deeds.met(sim, ride.get("after", [])):
		return false
	if ride.has("apart") and is_aboard(sim, ride.apart):  # Two who are looking for each other, and would sit side by side.
		return false
	if Favours.is_told(sim, id):
		return ride.has("every") and int(f.visit) - int(f.rode.get(id, 0)) >= int(ride.every)
	return true


## A lift the story's part is about now. Whoever said "Another day" and touches them again has most likely changed their mind,
## and the list would otherwise stand still until the crab had been somewhere else.
static func _is_waited_for(sim: Sim, id: String) -> bool:
	return Story.on and not Favours.is_told(sim, id) and id in Story.about(Story.part(sim)).get("rides", [])


## A walk this person would like to come along for, or "". It is asked once a visit, and one the story waits for at every touch.
static func _ride_for(sim: Sim, who: String) -> String:
	for id: String in rides():
		if rides()[id].who == who and not Lenses.keeps(sim, who) and not rides()[id].get("comes", false) and (not _said_today(sim, id) or _is_waited_for(sim, id)) and _may_ride(sim, id):
			return id
	return ""


## Who is sitting on the crab. Somebody from a newer build, whom this one doesn't know, stays in the save and out of the way.
static func seats(sim: Sim) -> Array:
	return of(sim).aboard.filter(func(seat: Dictionary) -> bool: return rides().has(seat.id))


static func seat_of(sim: Sim, who: String) -> Dictionary:
	for seat: Dictionary in seats(sim):
		if seat.who == who:
			return seat
	return {}


## They go up and sit down. It costs nothing, and they stay for as long as the crab takes to get there.
static func board(sim: Sim, id: String) -> void:
	for place: String in of(sim).about:
		of(sim).about[place].erase(rides()[id].who)
	of(sim).aboard.append({"id": id, "who": rides()[id].who, "walks": int(sim.state.crab.walks), "visit": int(of(sim).visit)})
	sim.dirty = true
	sim.happened.emit("aboard", rides()[id].who)


## Whether the crab has stopped where they get off: somewhere in particular, or anywhere else.
static func has_landed(sim: Sim, seat: Dictionary) -> bool:
	var to: String = rides()[seat.id].get("to", "")
	return not sim.is_walking() and int(sim.state.crab.walks) > int(seat.walks) and to in ["", sim.state.crab.place] and Deeds.met(sim, rides()[seat.id].get("lands", []))


## The crab leans a little towards wherever somebody on its back is hoping to go.
static func wish_for(sim: Sim, place: String) -> float:
	return 3.0 if seats(sim).any(func(seat: Dictionary) -> bool: return rides()[seat.id].get("to", "") == place) else 0.0


static func get_off(sim: Sim, seat: Dictionary, now: float) -> Dictionary:
	if seat.is_empty():
		return {}
	var f := of(sim)
	var first := not Favours.is_told(sim, seat.id)
	f.aboard.erase(seat)
	f.rode[seat.id] = int(f.visit)
	f.about.erase("washing_cove")  # Whoever has just come home is there to be seen.
	Favours.tell(sim, seat.id, now)
	return Favours.hand_over(sim, rides()[seat.id].get("gives", {}) if first else {}, seat.who, now)


## How many windows in Washing Cove have somebody behind them again.
static func windows(sim: Sim) -> Array:
	return people().keys().filter(func(who: String) -> bool: return about(who).has("window") and is_home(sim, who) and not _is_still_dark(sim, who)).map(func(who: String) -> int: return int(about(who).window))


## Whether somebody is home and hasn't got their light to burn yet. In the story there is something to put right first.
static func _is_still_dark(sim: Sim, who: String) -> bool:
	return Story.on and about(who).has("lights") and not StoryJobs.is_done(sim, about(who).lights)


## What there is to pass on, once.
static func take_news(sim: Sim) -> Array:
	var out: Array = of(sim).news.duplicate()
	if not out.is_empty():
		of(sim).news = []
		sim.dirty = true
	return out
