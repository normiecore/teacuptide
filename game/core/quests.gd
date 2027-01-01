class_name Quests
extends RefCounted
## An idea that is a small puzzle: its line names what is the matter, and never the touch that puts it right. One is any idea in
## "guide" in data/words.json with "plain" in it:
##   goal   the line at the top, whose trouble it is
##   from   who said so, or where
##   why    why anybody would go, or "" where the line says it all
##   say    what Nipper says about it first
##   stuck  a hint. It stands in the list from the start, and Nipper says it to whoever has been stuck for some minutes
##   kept   true where that hint would give away what there is to find out: it is there for whoever asks, and not before
##   open   true where nothing is to be found out, only something to have or do: then "plain" stands there from the start
##   plain  exactly what to touch
##   go     only where the way there gives nothing away: what the button that walks there says from the start
## Chores, the first minutes and how to do things have no "plain", and are said outright. Which part of a story an idea is
## comes from data/tasks.json (Tasks.story_of). It is read about in the list (ui/hope_page.gd), and how far somebody has been helped is in Nipper.
##
## The other kind is somebody's need that takes some making: a favour with "need", "why" and "steps" in data/favours.json. It
## stands in the same list, with every step under it, because what to do is no secret there. The steps come from steps(). One
## that only has to be carried to somebody has no steps of its own.
##
## What the player picked to make, and more room for it, are steps under one heading of their own (home).

enum Help { NONE, HINT, SHOWN, TOLD }  ## Nothing yet, the hint, Nipper stands by it, and exactly how.

const SAME := {"pool_home": "pool", "pool_again": "olive", "dunes_home": "dunes", "beds_back": "beds", "burrows_home": "burrows", "lump_home": "lump", "berg": "ice", "line_late": "line_new"}  ## The same thing to find out, from somewhere else.


static func about(words: Dictionary, id: String) -> Dictionary:
	var said: Dictionary = words.guide.get(id, {})
	return said if said.has("plain") else {}


static func is_one(words: Dictionary, id: String) -> bool:
	return not about(words, id).is_empty()


## What the help given is kept under, wherever they are when they ask.
static func same(id: String) -> String:
	return SAME.get(id, id)


## How much of the help stands in the list before anybody has asked for any.
static func from_the_start(words: Dictionary, id: String) -> int:
	var said := about(words, id)
	return Help.NONE if said.is_empty() or said.get("kept", false) else Help.TOLD if said.get("open", false) else Help.HINT


## The favour with steps that an idea is about, or "".
static func need_of(sim: Sim, idea: Dictionary) -> String:
	var id: String = idea.favour if idea.has("favour") else Hopes.id_of(sim.state.hope) if idea.get("id", "") in ["hope_favour", "hope_tell"] else ""
	return id if Favours.all().has(id) else ""


## Something the sea brought into the old boat, with nobody's name on it. Whose it is, is a puzzle of its own.
static func is_lost(favour: String) -> bool:
	return Favours.is_lost(favour) and not Favours.is_washed(favour)


## That puzzle as an idea of Nipper's, whether or not it is kept at the top.
static func lost(sim: Sim, favour: String) -> Dictionary:
	var f: Dictionary = Favours.all()[favour]
	return {"id": "hope_lost", "at": "player", "uid": -1, "have": 0, "need": 0, "names": {},
		"words": {"thing": f.carry.left(1).to_lower() + f.carry.substr(1), "find": f.find, "who": Folk.called(f.to, sim)}}


## Who would be glad of something large the player could build, and why: {line, why, who} from "made_for" in data/tasks.json.
## Without anybody who needs it just now it has at most a "why", and is for the home.
static func made_for(sim: Sim, thing: String) -> Dictionary:
	var it: Dictionary = Tasks._file.made_for.get(thing, {})
	if it.has("line") and not (Deeds.met(sim, it.after) and _is_known(sim, it.who)):
		return {"why": it.home} if it.has("home") else {}
	return it


static func _is_known(sim: Sim, who: String) -> bool:
	if who == Tasks.NIPPER:
		return true
	var one := who.get_slice(":", 1)
	return Folk.is_known(sim, one) if who.begins_with("folk:") else Named.is_met(sim, one)


## Whether there is a page to read about this idea.
static func has_page(sim: Sim, words: Dictionary, idea: Dictionary) -> bool:
	return is_one(words, idea.get("id", "")) or need_of(sim, idea) != ""


## What a favour takes, in order: {words, for, done, have, need, card, optional, at}. `need` is 0 where there is nothing to count,
## `card` is the id of the thing it is about, or "", and `at` where it is done: a place, or at home. Read from what the home has done, so nothing about them is saved.
static func steps(sim: Sim, favour: String) -> Array:
	var over := Favours.done(sim).has(favour)
	return Favours.all().get(favour, {}).get("steps", []).map(func(s: Dictionary) -> Dictionary:
		var want: Dictionary = s.done[0] if s.done.size() == 1 else {}
		var need := Deeds.need(want) if not want.is_empty() else 0
		var optional: bool = s.get("optional", false) or s.get("one_of", false)
		var left: Array = want.been.filter(func(p: String) -> bool: return not sim.been_to(p)) if want.get("been") is Array else []
		var at: String = left[0] if not left.is_empty() else s.get("at", Tasks.ABOUT if want.has("letters") else Tasks.HOME)
		var good: String = s.get("for", "") if left.is_empty() else "Not yet: %s" % ", ".join(left.map(func(p: String) -> String: return sim.content.name_of(p)))
		return {"words": s.words, "for": good, "at": at, "done": Deeds.met(sim, s.done) or over and not optional, "have": Deeds.count(sim, want) if need > 1 else 0,
			"need": need if need > 1 else 0, "card": s.get("card", ""), "optional": optional, "one_of": s.get("one_of", false)})


# --- What the player picked for the home ------------------------------------------------------------------------------


const HOME := "home_quest"  ## The id of the heading they stand under.
const MAKING := ["craft", "site", "knit", "terrace", "crust", "new_shell", "ledge", "crab_corner"]
const MAKING_OF := ["stage_", "link_", "cross_", "fruit_"]  ## What the ids of the others begin with.


static func is_for_home(task: Dictionary) -> bool:
	return task.place == Tasks.HOME and not task.done and not task.get("need", false) and (task.id in MAKING or MAKING_OF.any(func(p: String) -> bool: return task.id.begins_with(p)))


## One task out of all of those, each of them a step with what it is still short of, or {} if there are none. `of` in a step is
## the task it was.
static func home(words: Dictionary, open: Array) -> Dictionary:
	var steps := []
	for task: Dictionary in open:
		if is_for_home(task):
			var card: String = task.pin.trim_prefix("craft:") if task.pin.begins_with("craft:") else ""
			steps.append({"text": task.title, "for": short_of(task), "done": false, "idea": "", "have": 0, "need": 0, "card": card, "of": task})
	if steps.is_empty():
		return {}
	return {"id": HOME, "place": Tasks.HOME, "kind": "make", "title": words.mind.home_quest, "note": "", "steps": steps, "when": 0.0, "pin": "", "done": false}


## What a task still wants, in a few words that say of what: "Driftwood 1 of 3, stone 0 of 2".
static func short_of(task: Dictionary) -> String:
	var good: String = made_for_words(task)
	var counted: Array = task.steps.filter(func(s: Dictionary) -> bool: return not s.done and int(s.need) > 0)
	if counted.is_empty():
		var next := Tasks.next_step(task)
		return good if good != "" else next.text if not next.is_empty() and next.text != task.title else ""
	var out := PackedStringArray()
	for s: Dictionary in counted.slice(0, 3):
		out.append("%s %d of %d" % [s.text if out.is_empty() else s.text.left(1).to_lower() + s.text.substr(1), s.have, s.need])
	return ("%s %s" % [good, ", ".join(out)]).strip_edges()


## What something large that is for nobody but the home is good for, or "".
static func made_for_words(task: Dictionary) -> String:
	var it: Dictionary = Tasks._file.made_for.get(task.pin.trim_prefix("build:"), {}) if task.id == "site" else {}
	return "" if it.has("line") else it.get("why", "")


# --- Whose it is ------------------------------------------------------------------------------------------------------


## The same in words, for whoever doesn't know the face, or "" where the title says it already.
static func from_whom(sim: Sim, task: Dictionary) -> String:
	var who := face(sim, task)
	if who == Tasks.NIPPER:
		return "Nipper"
	if who.get_slice(":", 0) not in ["folk", "named"]:
		return ""
	var called := Folk.called(who.get_slice(":", 1), sim)
	return "" if called in task.title else called


## Whose face stands beside a task, as in ui/faces.gd, or "" for its sign. Nobody's is shown before they have been met.
static func face(sim: Sim, task: Dictionary) -> String:
	var id: String = task.id
	if id == HOME and task.steps.size() == 1 and task.steps[0].card != "":
		return "thing:" + task.steps[0].card
	if Favours.all().has(id):
		return "" if is_lost(id) and not task.done else "folk:" + str(Favours.all()[id].who)
	if task.get("who", "") != "":
		return task.who if _is_known(sim, task.who) else ""
	if id.begins_with("news_") or id.begins_with("do_"):
		return "named:" + id.get_slice("_", 1)
	if id.begins_with("kin_") or id.begins_with("young_"):
		var uid := id.get_slice("_", 1).to_int()
		return "kin:%d" % uid if Kin.by_uid(sim, uid).get("met", false) or Kin.by_uid(sim, uid).get("from", "") == "born" else ""
	if id.begins_with("animal_"):
		var animal := id.trim_prefix("animal_")
		return "skin:" + str(NameCard.SKIN.get(animal, animal)) if Guide.met(sim, animal) else ""
	for kind: String in ["craft:", "build:", "stage:"]:
		if task.pin.begins_with(kind):
			return "thing:" + task.pin.trim_prefix(kind)
	return ""
