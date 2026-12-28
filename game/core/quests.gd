class_name Quests
extends RefCounted
## An idea that is a small puzzle: its line names what is the matter, and never the touch that puts it right. One is any idea in
## "guide" in data/words.json with "plain" in it:
##   goal   the line at the top, whose trouble it is
##   from   who said so, or where
##   why    why anybody would go
##   say    what Nipper says about it first
##   stuck  a hint, for whoever asks or has been stuck for some minutes
##   plain  exactly what to touch
##   go     only where the way there gives nothing away: what the button that walks there says from the start
## Chores, the first minutes and how to do things have no "plain", and are said outright. Which part of a story an idea is
## comes from data/tasks.json (Tasks.story_of). Its page is ui/quest_page.gd, and how far somebody has been helped is in Nipper.
##
## The other kind is somebody's need that takes some making: a favour with "need", "why" and "steps" in data/favours.json. It has
## the same page, with every step on it, because what to do is no secret there. Whatever lists such steps gets them from steps().

enum Help { NONE, HINT, SHOWN, TOLD }  ## Nothing yet, the hint, Nipper stands by it, and exactly how.

const SAME := {"pool_home": "pool", "pool_again": "olive"}  ## The same thing to find out, from somewhere else.


static func about(words: Dictionary, id: String) -> Dictionary:
	var said: Dictionary = words.guide.get(id, {})
	return said if said.has("plain") else {}


static func is_one(words: Dictionary, id: String) -> bool:
	return not about(words, id).is_empty()


## What the help given is kept under, wherever they are when they ask.
static func same(id: String) -> String:
	return SAME.get(id, id)


## The favour with steps that an idea is about, or "".
static func need_of(sim: Sim, idea: Dictionary) -> String:
	var id: String = idea.favour if idea.has("favour") else Hopes.id_of(sim.state.hope) if idea.get("id", "") in ["hope_favour", "hope_tell"] else ""
	return id if has_steps(id) else ""


static func has_steps(favour: String) -> bool:
	return Favours.all().get(favour, {}).has("steps")


## Whether there is a page to read about this idea.
static func has_page(sim: Sim, words: Dictionary, idea: Dictionary) -> bool:
	return is_one(words, idea.get("id", "")) or need_of(sim, idea) != ""


## What a favour takes, in order: {words, for, done, have, need, card, optional}. `need` is 0 where there is nothing to count, and
## `card` is the id of the thing it is about, or "". Read from what the home has done, so nothing about them is saved.
static func steps(sim: Sim, favour: String) -> Array:
	var over := Favours.done(sim).has(favour)
	return Favours.all().get(favour, {}).get("steps", []).map(func(s: Dictionary) -> Dictionary:
		var want: Dictionary = s.done[0] if s.done.size() == 1 else {}
		var need := Deeds.need(want) if not want.is_empty() else 0
		var optional: bool = s.get("optional", false)
		return {"words": s.words, "for": s.get("for", ""), "done": Deeds.met(sim, s.done) or over and not optional, "have": Deeds.count(sim, want) if need > 1 else 0,
			"need": need if need > 1 else 0, "card": s.get("card", ""), "optional": optional})
