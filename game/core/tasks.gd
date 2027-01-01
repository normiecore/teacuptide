class_name Tasks
extends RefCounted
## Everything somebody has asked for, or Nipper has brought up, that is still there to do, and what has been done: the page
## "In mind" (ui/hope_page.gd). It is worked out from what the save already holds, so nothing has to be written down when it
## is said, and a home from before this page has all of it from the start.
##
## Each is {id, place, kind, title, note, steps, done, when, pin}. `place` is where it belongs: a place, "home", "about" for whoever
## keeps to no one place, or "far" for somewhere nobody has been. `kind` is one of core/idea_kinds.gd. `pin` is what core/hopes.gd can keep at the top of the screen, or "".
## `who` is whose it is, if it is anybody's (core/quests.gd, face).
## Each step is {text, done, have, need, idea}, and sometimes `for`, what it is good for, `card`, the thing it is about, `optional`,
## and `at`, where it is done if that isn't where the task belongs (leads_to). There, `idea` is the one of Nipper's that shows the way. In data/tasks.json "text"
## is what there is to find out, and "did" what it turned out to be, for once it is done.
## Only what a player has heard of is here. What comes after is not hinted at, and nothing is counted but what is being gathered.
##
## Something new to do: give it steps in data/tasks.json if it belongs to a place, or add a function to `all`.

const NIPPER := "nipper:nipper"  ## Who a task of a place comes from in the main story when nobody else asked. He is the one who says it (play/arrivals.gd).
const HOME := "home"
const FAR := "far"
const ABOUT := "about"  ## With somebody who is on one beach today and another tomorrow.
const HEARD := "mind:"  ## In front of a task's id, in the steps that have been seen: it has been on the page.

const FOUND := "found:"  ## The same for one that the player came upon alone, before anybody could tell them of it.

const RESTS := "rest"  ## The idea of a step that nobody can do anything about: it comes by itself.

const LUMP := "lump"  ## The id of the one about whatever the sea has brought (core/sea_finds.gd). There is one at a time.

const GROWN_BY := 60.0 * 86400.0  ## Seconds after which all that is planted now is grown.

const Norris := preload("res://world/neighbours/norris.gd")

static var _file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tasks.json"))
static var _data: Array = _file.tasks


## All of them, for `words` as in words.json.
static func all(sim: Sim, words: Dictionary) -> Array:
	var out := []
	var room := Rooms.step_out(sim)  # The garden is meant, also while the player reads it in a room.
	var story := Story.task(sim)  # First, wherever it leads.
	if not story.is_empty():
		out.append(story)
	out.append_array(Story.finished(sim))
	_newcomers(sim, words, out)
	_kin(sim, out)
	_young(sim, out)
	_animals(sim, words, out)
	_named(sim, words, out)
	_on_ice(sim, words, out)
	_places(sim, out)
	_sock(sim, words, out)
	_favours(sim, words, out)
	_home(sim, words, out)
	_links(sim, words, out)
	_crosses(sim, words, out)
	_beds(sim, words, out)
	_fields(sim, words, out)
	_fruits(sim, words, out)
	_lump(sim, words, out)
	_bay(sim, words, out)
	_unseen(sim, words, out)
	Rooms.step_in(sim, room)
	return out


## Whether there is anything in `all`. Nearly always the four in a line are, and then nothing else is worked out.
static func has_any(sim: Sim, words: Dictionary) -> bool:
	var out := []
	var room := Rooms.step_out(sim)
	_newcomers(sim, words, out)
	Rooms.step_in(sim, room)
	return not out.is_empty() or not all(sim, words).is_empty()


static func open(sim: Sim, words: Dictionary) -> Array:
	return all(sim, words).filter(func(t: Dictionary) -> bool: return not t.done)


static func finished(sim: Sim, words: Dictionary) -> Array:
	return all(sim, words).filter(func(t: Dictionary) -> bool: return t.done)


## The first step that is still to do, or {}.
static func next_step(task: Dictionary) -> Dictionary:
	for step: Dictionary in task.steps:
		if not step.done and not step.get("optional", false):
			return step
	return {}


## Whether there is nothing to do about it just now, though it isn't over: everything asked for today is done, or what is left
## comes by itself. On the page it lies with what is finished until there is something to do again.
static func rests(task: Dictionary) -> bool:
	if task.done or task.steps.is_empty():
		return false
	var next := next_step(task)
	return next.is_empty() or next.idea == RESTS or task.get("rests", false)


## Where the next step is done, and whose it is: {place, home, who}. `place` is "" for something at home, or if nobody knows
## where, and `who` is as in Quests.face. For the line at the top, the list, and whoever draws a map.
## Several steps of the story can stand open in different places: with `idea` it is about the one the line shows.
static func leads_to(sim: Sim, task: Dictionary, idea := "") -> Dictionary:
	var open: Array = task.steps.filter(func(s: Dictionary) -> bool: return not s.done and s.idea == idea) if idea != "" else []
	var at: String = (next_step(task) if open.is_empty() else open[0]).get("at", task.get("to", task.place))
	return {"place": at if sim.content.places.has(at) else "", "home": at == HOME, "who": Quests.face(sim, task)}


## Those that have not been on the page yet.
static func is_new(sim: Sim, task: Dictionary) -> bool:
	return not sim.seen(HEARD + task.id)


## Whether the page has ever been read. The first time all of it is new, so nothing is marked.
static func has_been_read(sim: Sim) -> bool:
	return sim.state.steps_seen.any(func(s: String) -> bool: return s.begins_with(HEARD))


static func shown(sim: Sim, tasks: Array) -> void:
	for task: Dictionary in tasks:
		sim.mark_seen(HEARD + task.id)


## A quest that somebody begins, with "starts" in data/folk.json, is on the list once they have said so, or once the player has
## come upon the thing alone. A home that had it before it was anybody's keeps it.
static func has_begun(sim: Sim, id: String) -> bool:
	return Folk.gave(sim, id) != "" or [FOUND, HEARD, "got:"].any(func(how: String) -> bool: return sim.seen(how + id))


static func found(sim: Sim, id: String) -> void:
	sim.mark_seen(FOUND + id)


## `who` it is from and what they said of it, for a quest that somebody begins. `why` is for whoever came upon it alone.
static func _given(sim: Sim, id: String, said: Dictionary) -> Dictionary:
	var who := Folk.gave(sim, id)
	return {"note": said.why if who == "" else said.told, "who": "" if who == "" else "folk:" + who}


static func _add(out: Array, id: String, place: String, kind: String, title: String, steps: Array, more := {}) -> void:
	var task := {"id": id, "place": place, "kind": kind, "title": title, "note": "", "steps": steps, "when": 0.0, "pin": "",
		"done": steps.all(func(s: Dictionary) -> bool: return s.done)}
	task.merge(more, true)
	out.append(task)


static func _step(text: String, done: bool, idea := "", have := 0, need := 0) -> Dictionary:
	return {"text": text, "done": done, "idea": idea, "have": have, "need": need}


# --- Those who live here and have a name ------------------------------------------------------------------------------


## The four in a line: Pim goes first, and then the others.
static func _newcomers(sim: Sim, words: Dictionary, out: Array) -> void:
	if not Residents.are_here(sim):
		return
	var met := Residents.LINE.size() - Residents.unmet(sim).size()
	var said: Dictionary = words.mind.line
	var steps := [_step(said.first, met > 0, "line_late" if Residents.first_words(sim) == "late" else "line_new")]
	if met > 0:
		steps.append(_step(said.rest, met == Residents.LINE.size(), "line_rest", met, Residents.LINE.size()))
	_add(out, "line", HOME, "meet", said.title, steps, {"when": Residents.met_utc(sim)})


# --- Animals that would come and live here ----------------------------------------------------------------------------


## Met, or already on Nipper's mind because something they like happens to be here.
static func _heard_of(sim: Sim, id: String) -> bool:
	return Guide.met(sim, id) or id in ["tree_frog", "hawk_moths"] and int(Guide.creature_parts(sim, id)[0]) > 0


static func _animals(sim: Sim, words: Dictionary, out: Array) -> void:
	for id: String in Guide.MET_AT:
		if not sim.content.creatures.has(id):
			continue
		var at := sim.creature_step(id)
		if at == "" and not _heard_of(sim, id):
			continue
		var steps := []
		for want: Dictionary in Names.wants(sim, id):
			var text: String = words.cards.wants[want.tag] if want.tag != "" else sim.content.name_of(want.id)
			if at != "":  # It lives here or is on its way, and comes whatever has been moved since.
				want.have = want.need
			steps.append(_step(text, want.have >= want.need, id, want.have, want.need).merged({"card": want.id}))
		if steps.all(func(s: Dictionary) -> bool: return s.done):
			steps.append(_step(words.mind.comes, at == "settled", RESTS))
		var place: String = Guide.MET_AT[id]
		_add(out, "animal_" + id, place if sim.been_to(place) else HOME, "animal", words.guide[id].goal, steps, {"note": "%s %s" % [words.guide[id].get("why", "") if sim.been_to(place) else words.mind.heard_of.get(id, ""), words.mind.animal],
			"when": float(sim.state.creatures.get(id, {}).get("since_utc", 0.0)), "pin": "animal:" + id if at == "" and not sim.needs_met(id) else ""})


## Somebody small to look after, from the day it turns up until it is grown. What comes next is only there once it is wanted.
static func _kin(sim: Sim, out: Array) -> void:
	var said: Dictionary = Kin.data.tasks
	for c: Dictionary in Kin.mine(sim):
		if c.from == "settled":
			continue
		var wish := Kin.wish(sim, c)
		var called := Kin.called(c)
		var steps := [_step(said.meet, c.met, "kin_meet")]
		if c.from == "born":
			steps = [_step(said.hatched, true, "")]
			if said.has(wish) and wish in ["water", "food", "stroke"]:
				steps.append(_step(said[Kin.line(said, wish, c)], false, "kin_" + wish))
		elif c.met:
			var has_wheel: bool = c.made.has("bowl") or Kin.stands(sim, "bowl") or sim.stored_count(Kin.HOUSE.bowl) > 0 or not Rooms.house_with(sim, Kin.HOUSE.bowl).is_empty() or Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == Kin.WHEEL)
			var parts := Kin.wheel_parts(sim)
			steps.append(_step(said.wheel, has_wheel, "kin_wheel" if sim.can_make(Kin.WHEEL) or sim.stored_count(Kin.WHEEL) > 0 else "kin_stuff", parts[1] if has_wheel else parts[0], parts[1]))
			for what: String in ["bowl", "nest"]:
				var there: bool = c.made.has(what)
				if there or wish == what:
					if what == "nest" or has_wheel:
						var packed: bool = sim.stored_count(Kin.HOUSE[what]) > 0
						var high := not packed and not Kin.upstairs(sim, Kin.HOUSE[what]).is_empty()
						var out_there := not there and Kin.stands(sim, what)
						var house := {} if packed or high or out_there else Rooms.house_with(sim, Kin.HOUSE[what])
						steps.append(_step(said[what], there or out_there or packed or high or not house.is_empty(), _at_wheel(sim, "kin_" + what)))
						if out_there:
							steps.append(_step(said["put_" + what], true, ""))
							steps.append(_step(said["find_" + what], false, ""))
						elif not there and (packed or high or not house.is_empty()):
							steps.append(_step(said["put_" + what], false, "kin_down" if high else Guide.leads_to(house, "kin_inside", "kin_put")))
			if said.has(wish) and wish in ["water", "food", "stroke"]:
				steps.append(_step(said[wish], false, "kin_" + wish))
		var grown: Array = c.moments.filter(func(m: Dictionary) -> bool: return m.what == "grown")
		_add(out, "kin_%d" % int(c.uid), HOME, "animal", _kin_need(sim, c, wish).format({"name": called}) if c.met else said.title, steps,
			{"note": (said.bowl_why if wish == "bowl" and _has_water(sim) else "" if wish in ["bowl", "nest"] else said.note) if c.met else "", "done": c.age == "grown", "when": float(grown[-1].t) if not grown.is_empty() else 0.0})


## What somebody small could do with just now, and once it has both, only that it is being looked after.
static func _kin_need(sim: Sim, c: Dictionary, wish: String) -> String:
	var said: Dictionary = Kin.data.tasks
	if c.from == "born" or c.age == "grown":
		return said.raise
	if wish == "bowl":
		return said.bowl_need if _has_water(sim) else said.bowl_need_dry
	return said.nest_need if wish == "nest" else said.raise


static func _has_water(sim: Sim) -> bool:
	return sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "water_bowl")


## The idea for something to shape on the wheel, wherever that is.
static func _at_wheel(sim: Sim, idea: String) -> String:
	return idea if Kin._at_home(sim, Kin.WHEEL) else Guide.leads_to(Rooms.house_with(sim, Kin.WHEEL), "kin_wheel_in", idea)


## A nest for somebody who has been here a while, and then what is in it. That waits while its nest is put away.
static func _young(sim: Sim, out: Array) -> void:
	var said: Dictionary = Kin.data.tasks
	var e := Young.egg(sim)
	var by := Young.parent(sim) if e.is_empty() else Kin.by_uid(sim, int(e.parent))
	if by.is_empty():
		return
	var free := Young.has_nest(sim)  # Or it was packed away with an egg in it, which waits for it.
	var packed := sim.stored_count(Kin.HOUSE.nest) > 0
	var house := {} if e.is_empty() or packed else Rooms.house_with(sim, Kin.HOUSE.nest)
	var steps := [_step(said.nest_more, free or packed or not house.is_empty(), _at_wheel(sim, "young_nest")),
		_step(said.nest_free if free or e.is_empty() else said.nest_back, free, "young_put" if e.is_empty() else Guide.leads_to(house, "kin_inside", "young_back"))]
	if not steps[0].done and sim.stored_count(Kin.WHEEL) > 0 and not Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == Kin.WHEEL):
		steps.push_front(_step(said.wheel_back, false, "young_wheel"))
	if not e.is_empty():
		steps.append(_step((said[Kin.line(said, "egg", by)] as String).format({"name": Kin.called(by)}), int(e.days) > 0 or e.done))
		steps.append(_step(said.warm, false, "young_warm", int(e.days) + int(e.done), Young.HATCHES))
	_add(out, "young_%d_%d" % [int(by.uid), Young.of(sim, by).size()], HOME, "animal", said.young_need.format({"name": Kin.called(by)}) if e.is_empty() else said.warm_need, steps, {"note": said.family_note, "rests": not e.is_empty() and free and e.done})  # It has had today's warm hand.


# --- Animals with a name ----------------------------------------------------------------------------------------------


## Where to look for somebody just now: where they have gone ahead to tell or do the next thing, or else where they live.
static func where_now(sim: Sim, id: String) -> String:
	for chapter: Dictionary in [Named.ready(sim, id, float(sim.state.last_seen_utc)), Named.to_do(sim, id)]:
		if chapter.get("at") is String:
			return chapter.at
	return Norris.place_now(sim) if id == "norris" else Named.place_of(sim, id)


## Whoever has something to tell, and where they are, and what somebody is waiting for. Only those who have been met.
static func _named(sim: Sim, words: Dictionary, out: Array) -> void:
	var now := float(sim.state.last_seen_utc)
	var said: Dictionary = words.mind.named
	for id: String in Named.all():
		var place := Named.place_of(sim, id)
		if not Named.is_met(sim, id) or place != HOME and not sim.content.places.has(place):
			continue
		var called := {"who": Named.about(id).name}
		var waits := Named.to_do(sim, id)
		for want: Dictionary in waits.get("after", []):
			if want.has("did"):
				var have := mini(Deeds.count(sim, want), Deeds.need(want))
				if have < Deeds.need(want) and not Story.has_taken(sim, "do_%s_%s" % [id, waits.id]):
					var need := _need_of("do_%s_%s" % [id, waits.id], said.with.format(called))
					_add(out, "do_%s_%s" % [id, waits.id], waits.get("at", place), "meet", need[0], [_step(waits.do, false, "", have, Deeds.need(want))], {"note": need[1]})
		place = where_now(sim, id)
		var next := Named.ready(sim, id, now)
		var by_day := not next.is_empty()
		if not by_day:
			next = Named.after_dark(sim, id, now)
		if not next.is_empty():
			var there: Variant = next.get("at")  # They have gone ahead to where they will tell it.
			_add(out, "news_" + id, there if there is String else place, "meet", _file.news.get("%s:%s" % [id, next.id], said.news.format(called)) if by_day else said.news.format(called), [_step(said.see.format(called), false)], {"note": "" if by_day else said.dark.format(called)})
	for id: String in Named.to_find(sim):  # Somebody one of the others has spoken of. No name yet, because nobody has said it.
		if Story.has_taken(sim, "find_" + id):
			continue
		_add(out, "find_" + id, Named.place_of(sim, id), "meet", _need_of("find_" + id, Named.about(id).find.do)[0], [_step(Named.about(id).find.do, false)])


## Whose trouble a task for somebody with a name is, and why, from "needs" in data/tasks.json: [line, why].
static func _need_of(id: String, otherwise: String) -> Array:
	return _file.needs.get(id, [otherwise, ""])


## What can only be told out on the iceberg, which comes and goes: with the way to have it come in, unless it is there.
static func _on_ice(sim: Sim, words: Dictionary, out: Array) -> void:
	var now := float(sim.state.last_seen_utc)
	var said: Dictionary = words.mind.named
	var at: Variant = sim.state.get("berg", {}).get("place")
	var steps := [] if at != null else [_step(said.flag, Berg.calls(sim))]
	var place: String = at if at != null else Berg.STOP
	for id: String in Named.all():
		var called := {"who": Named.about(id).name}
		if Named.is_met(sim, id) and Berg.has_word(sim, id, now):
			_add(out, "do_%s_ice" % id, place, "meet", _need_of("do_%s_ice" % id, said.with.format(called))[0], steps + [_step(Named.to_do(sim, id).get("do", said.see.format(called)), false)])
		elif Named.place_of(sim, id) == Berg.ICE and Named.is_known(sim, id) and not Named.ready(sim, id, now).is_empty():
			_add(out, "news_" + id, place, "meet", _file.news.get("%s:%s" % [id, Named.ready(sim, id, now).id], said.news.format(called)), steps + [_step(said.see.format(called), false)])


# --- What goes on at each place ---------------------------------------------------------------------------------------


static func _met(sim: Sim, wants: Array) -> bool:
	return wants.all(func(w: Dictionary) -> bool:
		if w.has("twice"):
			return int(sim.state.places.get(w.twice, {}).get("visits", 0)) > 1
		if w.has("any") and w.any is Array:
			return w.any.any(func(one: Dictionary) -> bool: return _met(sim, [one]))
		return Deeds.holds(sim, w))


static func place_ids() -> Array:
	return _data.map(func(t: Dictionary) -> String: return t.id)


## What nobody suggests just now, because the story has taken over the task it belongs to and hasn't come to it yet.
static func left_to_story(sim: Sim) -> Array:
	var out := []
	for about: Dictionary in _data:
		if Story.has_taken(sim, about.id):
			out.append_array(about.steps.map(func(s: Dictionary) -> String: return s.idea))
	if out.is_empty():
		return out
	var open: Array = Story.task(sim).get("steps", []).filter(func(s: Dictionary) -> bool: return not s.done)
	for about: Dictionary in Story.beside():
		if Deeds.met(sim, about.after):
			open = open + Story.steps(about).filter(func(s: Dictionary) -> bool: return Deeds.met(sim, s.get("after", [])) and not _met(sim, _wants(s)))
	var ids := open.map(func(s: Dictionary) -> String: return s.get("idea", ""))
	return out.filter(func(id: String) -> bool: return id != "" and id not in ids)


static func _places(sim: Sim, out: Array) -> void:
	for about: Dictionary in _data + Story.beside():
		if not _met(sim, about.after) or Story.has_taken(sim, about.id):
			continue
		var steps := []
		var title: String = about.get("early", about.title)
		var whole := true
		for s: Dictionary in Story.steps(about):
			var done := _met(sim, _wants(s)) or Story.on and s.done is Dictionary and sim.seen(Story.SAW + str(s.done.get("seen", "")).trim_prefix("told:"))  # Looked round in early. Its story is the question at the top, later.
			if not done and not _met(sim, s.get("after", [])):
				whole = false
				continue
			steps.append(_step(s.get("did", s.text) if done else s.text, done, s.idea).merged({"at": _where(sim, s, about)} if s.has("at") else {}).merged({"for": s.or_hint.say if s.has("or_hint") and Deeds.met(sim, s.or_hint.after) else s.hint} if s.has("hint") and not done else {}).merged({"who": s.who} if s.get("who", "") != "" else {}))
			if s.get("names_it", false):  # From here on it can be called what it turned out to be.
				title = about.title
		if steps.is_empty() or not whole and steps.all(func(s: Dictionary) -> bool: return s.done):
			continue  # Nothing to do about it just now, and more to come that nobody has heard of.
		_add(out, about.id, about.place, about.kind, title, steps, {"when": _when(sim, _wants(Story.steps(about)[-1])), "who": about.get("who", NIPPER if Story.on and _data.has(about) else "")})


## Where an idea stands in its story: {n, of, did}, with what has been found out so far in words. A story is every task in
## data/tasks.json with the same "story", in that order, or one task by itself. {} for an idea that is in none.
static func story_of(sim: Sim, idea: String) -> Dictionary:
	idea = Quests.SAME.get(idea, idea)
	for about: Dictionary in _data:
		if not about.steps.any(func(s: Dictionary) -> bool: return s.idea == idea):
			continue
		var steps := []
		for each: Dictionary in _data:
			if each.id == about.id or about.has("story") and each.get("story", "") == about.story:
				steps.append_array(each.steps)
		var at := steps.find_custom(func(s: Dictionary) -> bool: return s.idea == idea and not _met(sim, _wants(s)))
		if at < 0:
			return {}
		return {"n": at + 1, "of": steps.size(), "did": steps.filter(func(s: Dictionary) -> bool: return _met(sim, _wants(s))).map(func(s: Dictionary) -> String: return s.get("did", s.text))}
	return {}


## Where a step is done. One with somebody who gets about is wherever they are now, and in a side story nobody is told the name
## of a place they haven't been to.
static func _where(sim: Sim, step: Dictionary, about: Dictionary) -> String:
	var at: String = step.at
	if at == StoryJobs.ANY:
		at = Folk.look_for(sim, step.who)
		if at == "":
			at = HOME if Folk.people().has(step.who) and (Folk.is_aboard(sim, step.who) or Folk.caller(sim) == step.who) else ABOUT
	return Story._known(sim, at) if about in Story.beside() and at != ABOUT else at


## What settles a step: one want, or a list that must all hold.
static func _wants(step: Dictionary) -> Array:
	return step.done if step.done is Array else [step.done]


static func _when(sim: Sim, wants: Array) -> float:
	return 0.0 if wants.any(func(w: Dictionary) -> bool: return w.has("seen")) else Deeds.when(sim, wants)


## The odd sock at Washing Cove: taken, hung up at home, and looked at again another day.
static func _sock(sim: Sim, words: Dictionary, out: Array) -> void:
	var sock: String = Tales.of(sim).sock
	if sock == "" and not _met(sim, [{"twice": "washing_cove"}]):
		return
	var said: Dictionary = words.mind.sock
	var steps := [_step(said.take, sock != "", "socks")]
	if sock != "":
		var house := Rooms.house_with(sim, "washing_line")
		var up: bool = sock == "pair" or not house.is_empty() or not Tales.line_of(sim).is_empty() or Sizes.stored(sim, "washing_line") == ""
		if not up:
			steps.append(_step(said.line, false, "sock_line"))
		steps.append(_step(said.hang, sock != "held", Guide.leads_to(house, "sock_inside", "sock")))
		if sock != "held":
			steps.append(_step(said.look, sock == "pair", Guide.leads_to(house, "sock_inside", "pair") if Tales.socks_at_home(sim) > 1 or sock == "pair" else RESTS))
	_add(out, "sock", "washing_cove" if sock == "" else HOME, "find", said.title, steps, {"done": sock == "pair", "when": _when(sim, [{"secret": "s_sock"}]), "who": "folk:nell"})


# --- What people have asked for ---------------------------------------------------------------------------------------


static func _favours(sim: Sim, words: Dictionary, out: Array) -> void:
	var f := Favours.of(sim)
	for id: String in f.asked.keys() + f.done.keys().filter(func(d: String) -> bool: return not f.asked.has(d)):
		if not Favours.all().has(id) or Story.has_taken(sim, id):
			continue
		var about: Dictionary = Favours.all()[id]
		var done: bool = f.done.has(id)
		var from := Folk.called(about.who, sim)
		var steps := []
		if about.has("to"):
			steps.append(_step(words.mind.washed if Favours.is_washed(id) else words.mind.found if Favours.is_lost(id) else words.mind.took.format({"who": from}), true))
			steps.append(_step(words.mind.give.format({"who": Folk.called(about.to, sim)}), done, "hope_lost" if Quests.is_lost(id) and not done else "hope_favour"))
		elif about.has("steps"):
			for s: Dictionary in Quests.steps(sim, id):
				if not s.optional or s.done or not done:
					steps.append(_step(s.words, s.done, "hope_favour", s.have, s.need).merged({"for": s["for"], "card": s.card, "optional": s.optional, "one_of": s.one_of, "at": s.at}))
			steps.append(_step(words.mind.tell.format({"who": from}), done, "hope_favour"))
		else:
			var want: Dictionary = about.want[0] if about.want.size() == 1 else {}
			var need := Deeds.need(want) if not want.is_empty() else 0
			steps.append(_step(about.line, done or Favours.is_met(sim, id), "hope_favour", need if done else (Deeds.count(sim, want) if need > 0 else 0), need if need > 1 else 0))
			steps.append(_step(words.mind.tell.format({"who": from}), done, "hope_favour"))
		var whom: String = about.get("to", about.who)
		var place := Folk.look_for(sim, whom)
		if place == "":
			place = HOME if Folk.is_aboard(sim, whom) or Folk.caller(sim) == whom or whom == "bartle" else ABOUT
		steps[-1]["for"] = words.mind.home if place == HOME else words.mind.somewhere if place == ABOUT else words.mind.stands.format({"place": sim.content.place_in(place)})
		var title := Favours.line_of(id)
		if Quests.is_lost(id) and not done:  # Whose it is, is for the player to work out, so nor is it said where they are.
			place = ABOUT
			title = words.guide.hope_lost.goal.format(Quests.lost(sim, id).words)
		_add(out, id, place, "meet", title, steps, {"note": words.mind.lost.format({"who": from}) if Favours.is_lost(id) else about.get("why", ""), "done": done,
			"when": float(f.done.get(id, 0.0)), "pin": "" if done else "favour:" + id})


# --- At home ----------------------------------------------------------------------------------------------------------


## A thing made of other things, with each of them as a step: how many there are, and under a part what it is made at.
static func _craft(sim: Sim, words: Dictionary, out: Array, id: String) -> void:
	var steps := []
	var cost := Either.price(sim, id)
	for m: String in cost:
		var there := mini(int(sim.state.bag.materials.get(m, 0)), int(cost[m]))
		steps.append(_step(words.cards.stuff[m], there >= int(cost[m]), "", there, int(cost[m])))
	var parts := Layered.wants(sim.content, id)
	var have := Layered.have(sim, id)
	for key: String in parts:
		var enough: bool = have[key] >= parts[key]
		steps.append(_step(Sayings.capital(Layered.named(key, parts[key])) if enough else words.home.part_where.get(key.trim_prefix(Layered.MARK), Sayings.capital(Layered.named(key, parts[key]))), enough, "", mini(have[key], parts[key]), parts[key]))
	steps.append(_step(words.mind.craft_it, false, "hope_make" if sim.can_make(id) else ""))
	_add(out, "craft", HOME, "make", words.guide.hope_craft.goal.format({"thing": sim.content.name_of(id).to_lower()}), steps, {"pin": "craft:" + id})


static func _home(sim: Sim, words: Dictionary, out: Array) -> void:
	var room := Guide.more_room(sim)
	if sim.seen("made") and not room.is_empty() and not Growths.on():  # Then the question at the top leads there.
		_add(out, "terrace", HOME, "go", words.guide[room.id].goal, [_step(words.mind.beaches, false, room.id, int(room.have), int(room.need)) if int(room.need) > 0 else _step(words.mind.crab_walks, false)],
			{"note": words.mind[room.id].format({"where": room.where})})
	if sim.seen("made") and OldCrust.is_loose(sim, OldCrust.next(sim)):
		_add(out, "crust", HOME, "try", words.guide.crust.goal, [_step(words.mind.crust, false, "crust")], {"note": words.mind.under.format({"where": sim.content.terraces[OldCrust.next(sim)].where})})
	elif Ledge.is_budding(sim.state):
		_add(out, "new_shell", HOME, "try", words.guide.new_shell.goal, [_step(words.mind.side, false, "new_shell")], {"note": words.mind.buds})
	if Guide.wants_corner(sim):
		_add(out, "crab_corner", HOME, "make", words.guide.crab_corner.goal, [_step(words.mind.put_nook, false, "crab_corner")])
	var ledge := Ledge.at(sim.state)
	if ledge != "" and sim.state.ledge.seen:
		var takes := Ledge.price(sim)
		var laid := []
		for m: String in takes:
			var given := mini(int(sim.state.ledge.given.get(m, 0)), int(takes[m]))
			laid.append(_step(words.cards.stuff[m], given >= int(takes[m]), "", given, int(takes[m])))
		if Growths.on():
			laid.append(_step(words.growth.rake, false))
		_add(out, "ledge", HOME, "make", words.ledge.goal, laid, {"note": words.growth.note if Growths.on() else words.ledge.note.format({"where": sim.content.terraces[ledge].where, "crab": sim.state.crab.name if sim.state.crab.name != "" else "The giant crab"})})
	var wish := Fleece.wish(sim)
	if not wish.is_empty():
		var thing := str(Wardrobe.about(wish.what).name)
		_add(out, "knit", HOME, "make", words.guide.hope_knit.goal.format({"thing": thing.to_lower()}), [_step(words.mind.knit_rows.format(wish), wish.have >= wish.need, "", wish.have, wish.need), _step(words.mind.knit_it, false)],
			{"note": words.mind.knit, "pin": "knit:" + wish.what})
	if Hopes.kind_of(sim.state.hope) == "craft":
		_craft(sim, words, out, Hopes.id_of(sim.state.hope))
	var site := Sites.standing(sim)
	if not site.is_empty():
		var id := Sites.of(site.id)
		var cost: Dictionary = sim.content.objects[id].cost
		var steps := []
		for m: String in cost:
			var given := mini(int(site.get("given", {}).get(m, 0)), int(cost[m]))
			steps.append(_step(sim.content.name_of(m) if Stages.is_part(m) else words.cards.stuff[m], given >= int(cost[m]), "hope_build", given, int(cost[m])))
		_add(out, "site", HOME, "make", words.guide.hope_build.goal.format({"thing": sim.content.name_of(id).to_lower()}), steps, {"note": words.mind.site, "pin": "build:" + id})
		var need := Quests.made_for(sim, id)
		if need.has("line"):
			out[-1].merge({"need": true, "title": need.line, "who": need.who}, true)
		if not need.is_empty():
			out[-1].note = "%s %s" % [need.why, words.mind.site]
	for item: Dictionary in Rooms.items(sim):
		if sim.content.objects.get(item.id, {}).get("big", false) and not Sites.is_site(item.id):
			var line: String = words.guide.hope_build.goal.format({"thing": sim.content.name_of(item.id).to_lower()})
			if not out.any(func(t: Dictionary) -> bool: return t.id == "built_" + item.id):
				_add(out, "built_" + item.id, HOME, "make", line, [_step(line, true)], {"when": float(item.get("placed_utc", 0.0))})
	var begun := {}
	for item: Dictionary in Rooms.items(sim):
		if Stages.has(sim.content, item.id) and Stages.is_open(sim, item) and not begun.has(item.id):
			begun[item.id] = true
			var stage := Stages.next(sim.content, item)
			var steps := []
			for m: String in stage.cost:
				var given := mini(Stages.given(item, m), int(stage.cost[m]))
				steps.append(_step(sim.content.name_of(m) if Stages.is_part(m) else words.cards.stuff[m], given >= int(stage.cost[m]), "hope_stage", given, int(stage.cost[m])))
			_add(out, "stage_%s_%d" % [item.id, Stages.built(item) + 1], HOME, "make", words.stages.title.format({"thing": sim.content.name_of(item.id), "stage": stage.name.to_lower()}), steps,
				{"note": "%s %s" % [stage.about, words.stages.note], "pin": "stage:" + item.id})
	for c: Dictionary in sim.crabs.out():
		if sim.crabs.wants_shell(c) and int(c.for_uid) < 0:
			var has: bool = (sim.state.bag.stored_items + Rooms.items(sim)).any(func(i: Dictionary) -> bool: return i.id in Crabs.SHELLS)
			_add(out, "big_shell", HOME, "crab", words.mind.shell.title.format({"thing": sim.crabs.name_of(c)}),
				[_step(words.mind.shell.find, has, ""), _step(words.mind.shell.put, false, "big_shell")])
			break


## Two things that do each other good, once the player has seen it. What isn't there is on the card of the plant and isn't asked for.
static func _links(sim: Sim, words: Dictionary, out: Array) -> void:
	for link: String in ["bees", "pond", "moths", "shade"]:
		if Links.has(sim, link) and sim.seen("link:" + link):
			var said: Dictionary = words.mind.links[link]
			_add(out, "link_" + link, HOME, "grow", said.title, [_step(said.step, true)], {"when": float(Links.of(sim).found.get(link, 0.0)), "note": said.after})


## Once one new colour has been made: the next that could be, from two that have both flowered here.
static func _crosses(sim: Sim, words: Dictionary, out: Array) -> void:
	var made := Crosses.ALL.keys().filter(func(id: String) -> bool: return Deeds.holds(sim, {"grown": id}))
	if made.is_empty():
		return
	for id: String in Crosses.ALL:
		if id in made:
			var line: String = words.mind.crosses.made % sim.content.name_of(id).to_lower()
			_add(out, "cross_" + id, HOME, "grow", line, [_step(line, true)], {"when": Deeds.when(sim, [{"grown": id}])})
	var next := Crosses.next(sim)
	if next == "":
		return
	_add(out, "cross_" + next, HOME, "grow", words.mind.crosses.title, [_step(words.cards.hints[next], false)])


## The first field, until a whole row of it is planted, and the creek in the circle.
static func _fields(sim: Sim, words: Dictionary, out: Array) -> void:
	var said: Dictionary = words.mind.fields
	if Unfold.knows(sim, "field") and has_begun(sim, "field") or Fields.has_plough(sim):
		var sown := sim.seen("sown_row")
		_add(out, "field", "long_sand", "grow", said.title, [_step(said.mend, Fields.has_plough(sim), "field"), _step(said.plough, Fields.rows(sim, "long_sand") > 0, "field"), _step(said.sow, sown, "field")], _given(sim, "field", said))
	if Unfold.knows(sim, "rack") and has_begun(sim, "rack") or Rack.is_up(sim):
		var it: Dictionary = words.mind.rack
		var steps := [_step(it.up, Rack.is_up(sim), "rack")]
		if not Rack.minder(sim).is_empty() or not Rack.offers(sim).is_empty():
			steps.append(_step(it.crab, not Rack.minder(sim).is_empty()))
		if Rack.is_wide(sim) or Rack.may_widen(sim):
			steps.append(_step(it.wide, Rack.is_wide(sim)))
		_add(out, "rack", Rack.PLACE, "make", it.title, steps, _given(sim, "rack", it))
	if Unfold.knows(sim, "creek") or Fields.has_creek(sim):
		_add(out, "creek", "dunes", "try", said.creek, [_step(said.gate, Fields.has_creek(sim) or sim.seen("creek_in"), "creek")])


## The home's own fruit, until it stands somewhere.
static func _fruits(sim: Sim, words: Dictionary, out: Array) -> void:
	for id: String in Fruits.own(sim):
		if not Fruits.is_planted(sim, id) and int(sim.state.bag.seeds.get(id, 0)) < 1:  # Given away. Another turns up on a later visit.
			continue
		var line: String = words.fruits.plant.format({"tree": sim.content.name_of(id).to_lower()})
		_add(out, "fruit_" + id, HOME, "grow", line, [_step(line, Fruits.is_planted(sim, id))])


## The lump from the sea: fetched, rubbed clean, mended. Each step shows once the one before is done. After the first few it is
## only here, and isn't asked for.
static func _lump(sim: Sim, words: Dictionary, out: Array) -> void:
	var said: Dictionary = words.mind.lump
	var it := SeaFinds.lump(sim)
	if not it.is_empty():
		var bag := not SeaFinds.is_ashore(sim)
		var clean := SeaFinds.is_clean(it)
		var bench := "" if not bag else _at_bench(sim, "lump_mend" if clean else "lump_clean")
		var steps := [_step(said.fetch, bag, "lump")]
		if bag:
			steps.append(_step(said.clean, clean, bench))
		if clean:
			steps.append(_step(said.mend.format({"thing": str(SeaFinds.all()[it.id].name).to_lower()}), false, bench))
		_add(out, LUMP, HOME if bag or sim.is_walking() else str(sim.state.crab.place), "find", said.title if not bag else Sayings.capital(said.broken.format({"thing": str(SeaFinds.all()[it.id].name).to_lower()})) if clean else said.under, steps, {"note": said.whole if clean else ""})


static func _at_bench(sim: Sim, idea: String) -> String:
	return idea if sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == SeaFinds.BENCH) else Guide.leads_to(Rooms.house_with(sim, SeaFinds.BENCH), "lump_inside", "lump_bench")


## The dunes, one step at a time.
static func _beds(sim: Sim, words: Dictionary, out: Array) -> void:
	var place := "dunes"
	if not sim.content.places.has(place) or not sim.been_to(place):
		return
	var said: Dictionary = words.mind.beds
	var at := Revive.step(sim, place)
	var steps := []
	for i in at:
		steps.append(_step(said.steps[i], true))
	var later := Revive.wants(sim, place, float(sim.state.last_seen_utc) + GROWN_BY)
	var now := Revive.wants(sim, place, float(sim.state.last_seen_utc))
	for i in now.size():
		var w: Dictionary = now[i]
		steps.append(_step(said[w.what], w.have >= w.need, "beds", w.have if w.need > 1 else 0, w.need if w.need > 1 else 0).merged({"growing": int(later[i].have) - int(w.have)}))
	var growing := not later.is_empty() and later.all(func(w: Dictionary) -> bool: return w.have >= w.need)  # What is planted there is enough, and only has to come up.
	_add(out, "dunes", place, "grow", said.title, steps, {"note": said.why, "rests": growing, "when": Deeds.when(sim, [{"revived": "dunes:3"}]) if at >= Revive.LAST else 0.0})


## Places along the coast nobody has set foot in, once the crab can be asked to go there.
## Out past Long Sand, where the crab keeps looking. It comes from Nettle, for whoever has had that talk with her.
static func _bay(sim: Sim, words: Dictionary, out: Array) -> void:
	if not Bay.is_open(sim):
		return
	var said: Dictionary = words.bay.quest
	var been := sim.been_to(Bay.PLACE)
	var steps := [_step(said.did_go if been else said.go, been)]
	if been:
		steps.append(_step(said.did_see if sim.seen(Bay.LOOKED) else said.see, sim.seen(Bay.LOOKED)))
	_add(out, "bay", Bay.PLACE, "go", said.title.format({"crab": sim.state.crab.name if sim.state.crab.name != "" else "The giant crab"}), steps,
		{"note": said.nettle if Deeds.met(sim, Bay.AFTER) else said.why, "who": "named:nettle" if Deeds.met(sim, Bay.AFTER) else ""})


static func _unseen(sim: Sim, words: Dictionary, out: Array) -> void:
	if not sim.seen("nudged"):
		return
	for place: String in sim.can_go():
		if not sim.been_to(place) and place != Bay.PLACE:
			var line: String = words.mind.see.format({"place": sim.content.place_in(place)})
			_add(out, "see_" + place, FAR, "go", line, [_step(line, false, "see")], {"to": place})


# --- For whoever shows them -------------------------------------------------------------------------------------------


## Where the crab stops for this: a landing, or "" for something at home.
static func landing(content: Content, task: Dictionary) -> String:
	var place: String = task.get("to", task.place)
	if not content.places.has(place):
		return ""
	return content.landing_of(place)
