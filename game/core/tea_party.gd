class_name TeaParty
extends RefCounted
## Who may be asked to a table with tea on it, who sits where, what they notice and what they tell over it. Who comes, and
## every word, is in data/tea_guests.json. Nobody asks to be asked, nobody minds when they aren't, and having somebody to
## tea counts for nothing anywhere else.
## Saved in state.tea.told (core/tea.gd): "came:<who>" once somebody has been, "story:<who>" once they have told theirs, and
## "last:<who>" the day they last spoke of it.

const LEFT_TO_TELL := "story:%s"
const TABLE := "table"  ## Where somebody is who has been asked to tea, for Named.small_talk.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tea_guests.json"))


# --- Who may come -------------------------------------------------------------------------------------------------


## Everybody who could come now, as [{kind, id, name}]: "kin" for the animals who live here, whose id is their uid, "named"
## for the animals with a name of their own and "folk" for people.
static func can_come(sim: Sim, now: float) -> Array:
	var out := []
	for c: Dictionary in at_home(sim):
		out.append({"kind": "kin", "id": str(int(c.uid)), "name": Sayings.capital(Kin.called(c))})
	for who: String in data.guests:
		if may_come(sim, who, now):
			out.append({"kind": kind_of(who), "id": who, "name": name_of(sim, who)})
	return out


static func kind_of(who: String) -> String:
	return "folk" if Folk.people().has(who) else "named"


static func name_of(sim: Sim, who: String) -> String:
	return Folk.called(who, sim) if kind_of(who) == "folk" else Named.about(who).get("name", "Somebody")


## Animals who live at home and have been met. Whoever has a name of their own comes as themselves, and not as one of these.
static func at_home(sim: Sim) -> Array:
	return Kin.mine(sim).filter(func(c: Dictionary) -> bool:
		return c.met and not Named.all().has(Kin._who(c)) and not Kin.is_many(c) and (c.from == "settled" and sim.creature_step(c.creature) == "settled" or c.from != "settled" and c.lives == "home"))


static func may_come(sim: Sim, who: String, now: float) -> bool:
	var rule: Variant = data.guests.get(who)
	if rule == null or _is_needed(sim, who, now):
		return false
	if rule is String:
		return Folk.may_visit(sim, who)
	return Deeds.met(sim, rule)


## Whether somebody has news to tell or a way to go just now, and is waited for elsewhere.
static func _is_needed(sim: Sim, who: String, now: float) -> bool:
	if kind_of(who) == "named":
		return not Named.ready(sim, who, now).is_empty()
	return not Folk.is_known(sim, who) or Folk.is_aboard(sim, who) or Folk._is_parted(sim, who) or Folk.has_news(sim, who, Folk.usual_place(sim, who))


## Who would come for a dish by themselves today, or "". They had it at the penguins' cafe, and it was right (core/supper.gd).
static func comes_for(sim: Sim, dish: String, now: float) -> String:
	if dish == "":
		return ""
	for who: String in data.guests:
		if dish in Supper.likes(sim, who) and Tea.of(sim).told.get("supper:" + who, "") != Crabs.day_of(now) and may_come(sim, who, now):
			return who
	return ""


static func came_for(sim: Sim, who: String, now: float) -> void:
	Tea.of(sim).told["supper:" + who] = Crabs.day_of(now)
	sim.dirty = true


# --- Who sits where -----------------------------------------------------------------------------------------------


## The place for somebody at a table with so many places: the one they were asked to, unless there is somebody they would
## rather sit beside, or not at all. `free` are the places left and `there` is {who: place}. -1 is standing by.
static func place_for(sim: Sim, who: String, free: Array, there: Dictionary, across: int, asked := -1) -> int:
	if free.is_empty():
		return -1
	for pair: Array in data.apart:
		var other := _other(pair, who)
		if other != "" and there.has(other):
			var far := free.duplicate()
			far.sort_custom(func(a: int, b: int) -> bool: return _gap(a, there[other], across) > _gap(b, there[other], across))
			return -1 if is_beside(far[0], there[other], across) and who == pair[1] else far[0]
	for pair: Dictionary in data.together:
		var other := _other(pair.who, who)
		if other != "" and there.has(other) and Ties.has_come(sim, "tie", pair.tie):
			for place: int in free:
				if is_beside(place, there[other], across):
					return place
	return asked if asked in free else free[0]


## Who has to get up for somebody who sits down here, or "".
static func gives_way(who: String, place: int, there: Dictionary, across: int) -> String:
	for pair: Array in data.apart:
		if who == pair[0] and int(there.get(pair[1], -1)) >= 0 and is_beside(place, there[pair[1]], across):
			return pair[1]
	return ""


static func _other(pair: Array, who: String) -> String:
	return "" if who not in pair else pair[1] if pair[0] == who else pair[0]


static func is_beside(a: int, b: int, across: int) -> bool:
	return a / across == b / across and absi(a - b) == 1


static func _gap(a: int, b: int, across: int) -> float:
	return -1.0 if b < 0 else Vector2(a % across - b % across, (a / across - b / across) * 1.6).length()


# --- What they notice ---------------------------------------------------------------------------------------------


## The one thing somebody notices in a sitting, or "". `about` has the blend, and whether there is a dish by them or flowers
## on the table.
static func notices(sim: Sim, who: String, about: Dictionary) -> String:
	if favourite(sim, who).any(func(id: String) -> bool: return Tea.has(about.get("blend", ""), id)):
		return "tea"
	for what: String in ["dish", "flowers"]:
		if about.get(what, false):
			return what
	return "" if Tea.of(sim).told.has("came:" + who) else "first"


## What somebody would be glad to find in the cup.
static func favourite(sim: Sim, who: String) -> Array:
	if who.is_valid_int():
		var c := Kin.by_uid(sim, int(who))
		return [] if c.is_empty() else [c.favourite] if c.favourite != "" else Kin.likes(c)
	return data.stories.get(who, {}).get("tea", []) + ([Brought.all()[who].plant] if Brought.of(sim).has(who) else [])


static func has_come(sim: Sim, who: String) -> void:
	if not Tea.of(sim).told.has("came:" + who):
		Tea.of(sim).told["came:" + who] = true
		sim.dirty = true


# --- What they tell -----------------------------------------------------------------------------------------------


static func is_told(sim: Sim, who: String) -> bool:
	return Tea.of(sim).told.has(LEFT_TO_TELL % who)


## What somebody says over this tea now: {who, lines}, or {}. The first time it is their story, and on another day a word
## about it. `there` are those who would hear it: with somebody it is about among them it keeps for another day.
static func tells(sim: Sim, who: String, blend: String, now: float, there := []) -> Dictionary:
	var story: Dictionary = data.stories.get(who, {})
	if story.is_empty() or not story.tea.all(func(id: String) -> bool: return Tea.has(blend, id)) or story.get("not_with", []).any(func(id: String) -> bool: return id in there):
		return {}
	if is_told(sim, who):
		return {"who": who, "lines": [story.again]} if Tea.of(sim).told.get("last:" + who, "") != Crabs.day_of(now) else {}
	return {"who": who, "lines": story.story, "first": true} if Deeds.met(sim, story.after) else {}


static func heard(sim: Sim, who: String, now: float) -> void:
	Tea.of(sim).told[LEFT_TO_TELL % who] = true
	Tea.of(sim).told["last:" + who] = Crabs.day_of(now)
	sim.dirty = true


## An everyday line about it, among the others somebody has, until it has been told.
static func hints(sim: Sim, who: String) -> Array:
	var story: Dictionary = data.stories.get(who, {})
	if story.is_empty() or is_told(sim, who) or not Deeds.met(sim, story.after):
		return []
	return [{"say": story.hint, "after": story.after, "where": ["beach", "home", "aboard"]}]


## What is wrong with the data, or "". For tests.
static func fault(content: Content) -> String:
	for who: String in data.guests:
		if not Folk.people().has(who) and not Named.all().has(who):
			return "there is nobody called " + who
		if data.guests[who] is Array and Deeds.fault(content, data.guests[who]) != "":
			return who + ": " + Deeds.fault(content, data.guests[who])
	for who: String in data.stories:
		var story: Dictionary = data.stories[who]
		if not data.guests.has(who) or not story.tea.all(Tea.can_go_in) or story.tea.size() > Tea.MOST:
			return who + " can't come, or can't have that tea"
		if Deeds.fault(content, story.after) != "":
			return who + ": " + Deeds.fault(content, story.after)
		for other: String in story.get("not_with", []):
			if not data.guests.has(other):
				return "%s keeps quiet before %s, who never comes" % [who, other]
		for line: String in story.story + [story.hint, story.again]:
			if line.length() > 110:
				return "%s says too much at once: %s" % [who, line]
	return ""
