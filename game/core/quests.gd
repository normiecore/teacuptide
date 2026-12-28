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
