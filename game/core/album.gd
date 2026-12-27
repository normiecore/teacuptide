class_name Album
extends RefCounted
## Pictures of somebody doing something funny, kept on the page of whoever is in them. There is no book of them: small crabs
## have their pages in the crab book and animals in theirs. What counts as a moment is in data/album.json, and who is in
## the middle of one is found by play/album.gd.
##
## Saved in state.album as {"next": the next uid, "cards": [...]}, the oldest first. A card is
##   {uid, t, what, who, words, place, again}
## `who` are keys as in Kin.key and CrabPlay.key, or "wild:ID" for a kind that doesn't live here. `again` is a recipe, one line of text
## from which the picture can be drawn once more on another phone (ui/album_view.gd). The picture itself is a file beside
## the home and stays on the phone that took it: iCloud has room for the recipe, not for the picture.

const MOST := 120  ## Then the oldest of what was caught most often goes.
const SHAPES := 3  ## So many different moments before a page shows what is still to come.
const LONGEST := 3000  ## Letters in a recipe. More than any has, and a guard against nonsense.
const WORDS := 60

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/album.json"))


static func ensure(sim: Sim) -> void:
	if not sim.state.get("album") is Dictionary:
		sim.state.album = {}
	sim.state.album.merge({"next": 1, "cards": []})


## Broken cards go. A moment nobody knows stays: it comes from a newer build.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.album
	if it.has("cards") and not it.cards is Array:
		said.append("album.cards")
		it.cards = []
	var top := 0
	Mend._only(it.get_or_add("cards", []), "album.cards", said, func(c: Variant) -> bool:
		return c is Dictionary and Mend.is_number(c.get("uid")) and Mend.is_number(c.get("t")) and c.get("what") is String and c.get("words") is String and c.get("place") is String \
				and c.get("again") is String and c.get("who") is Array and not c.who.is_empty() and c.who.all(func(w: Variant) -> bool: return w is String))
	for c: Dictionary in it.cards:
		top = maxi(top, int(c.uid))
	if not Mend.is_number(it.get("next")) or int(it.next) <= top:
		if it.has("next"):
			said.append("album.next")
		it.next = top + 1


static func cards(sim: Sim) -> Array:
	return sim.state.get("album", {}).get("cards", [])


static func by_uid(sim: Sim, uid: int) -> Dictionary:
	for c: Dictionary in cards(sim):
		if int(c.uid) == uid:
			return c
	return {}


## Those on somebody's page, the newest first.
static func of(sim: Sim, who: String) -> Array:
	var out := cards(sim).filter(func(c: Dictionary) -> bool: return who in c.who)
	out.reverse()
	return out


## Which moment a card counts as. Two animals of a kind that lives wild are the same one.
static func _moment(what: String, who: String) -> String:
	return "%s %s" % [who, what]


## How many different moments there are in it. The same one twice counts once.
static func count(sim: Sim) -> int:
	var seen := {}
	for c: Dictionary in cards(sim):
		seen[_moment(c.what, c.who[0])] = true
	return seen.size()


static func has(sim: Sim, who: String, what: String) -> bool:
	return cards(sim).any(func(c: Dictionary) -> bool: return c.what == what and who in c.who)


static func add(sim: Sim, what: String, who: Array, words: String, place: String, again: String, now: float) -> Dictionary:
	ensure(sim)
	var it: Dictionary = sim.state.album
	var card := {"uid": int(it.next), "t": now, "what": what, "who": who.duplicate(), "words": words.left(WORDS), "place": place, "again": again if again.length() <= LONGEST else ""}
	it.next = card.uid + 1
	it.cards.append(card)
	while it.cards.size() > MOST:
		it.cards.erase(_spare(_loose(sim)))
	sim.dirty = true
	return card


## All but those that hang in a frame, which are never let go by themselves. The newest comes last, as in the whole list.
static func _loose(sim: Sim) -> Array:
	var hung := {}
	for item: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:
		if item.get("look") is Dictionary and Mend.is_number(item.look.get("card")):
			hung[int(item.look.card)] = true
	var out := cards(sim).filter(func(c: Dictionary) -> bool: return not hung.has(int(c.uid)))
	return out if out.size() > 1 else cards(sim)


## The oldest of the moment there are most pictures of. One that was caught only once goes last, and the newest never does.
static func _spare(all: Array) -> Dictionary:
	var many := {}
	for c: Dictionary in all:
		var key := _moment(c.what, c.who[0])
		many[key] = many.get(key, 0) + 1
	var out: Dictionary = all[0]
	for c: Dictionary in all.slice(0, -1):
		if many[_moment(c.what, c.who[0])] > many[_moment(out.what, out.who[0])]:
			out = c
	return out


static func remove(sim: Sim, card: Dictionary) -> void:
	cards(sim).erase(card)
	sim.dirty = true


## It goes back to where it was among the others.
static func put_back(sim: Sim, card: Dictionary) -> void:
	var all := cards(sim)
	if not by_uid(sim, int(card.uid)).is_empty():
		return
	var at := all.find_custom(func(c: Dictionary) -> bool: return int(c.uid) > int(card.uid))
	all.insert(at if at >= 0 else all.size(), card)
	sim.dirty = true


# --- What there is to catch ---------------------------------------------------------------------------------------


## The words on the card. `id` is the kind of crab or animal. They take turns.
static func words_for(sim: Sim, what: String, id: String) -> String:
	if what == "habit":
		return data.habits.get(id, "")
	var lines: Array = data.moments[what].words
	return lines[cards(sim).filter(func(c: Dictionary) -> bool: return c.what == what).size() % lines.size()]


## What somebody could still be caught at, or "". One at a time, and never before the player has found out what this is.
## `can` are the moments of the sort of animal it is, in the order they are hinted at.
static func next(sim: Sim, who: String, can: Array) -> String:
	if count(sim) < SHAPES:
		return ""
	for what: String in can:
		if data.moments.has(what) and not has(sim, who, what):
			return what
	return ""


static func hint(what: String) -> String:
	return data.moments[what].hint


# --- The recipe ---------------------------------------------------------------------------------------------------


## As short as it can be read back: numbers to the centimetre, and no spaces.
static func written(recipe: Dictionary) -> String:
	return JSON.stringify(_short(recipe), "", false)


static func _short(v: Variant) -> Variant:
	if v is float:
		return snappedf(v, 0.001)
	if v is Vector3:
		return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]
	if v is Array:
		return v.map(_short)
	if v is Dictionary:
		var out := {}
		for key: Variant in v:
			out[key] = _short(v[key])
		return out
	return v


## A recipe as it was written, or {} for one that can't be used. It may have come from another build, or be damaged.
static func read(line: String) -> Dictionary:
	var json := JSON.new()
	if line == "" or json.parse(line) != OK or not json.data is Dictionary:
		return {}
	var r: Dictionary = json.data
	if not _numbers(r.get("eye"), 10) or not Mend.is_number(r.get("hour")) or not r.get("cast") is Array:
		return {}
	r.cast = r.cast.filter(func(one: Variant) -> bool:
		return one is Dictionary and one.get("id") is String and _numbers(one.get("at"), 4) and one.get("act") is String and Mend.is_number(one.get("for")) and Mend.is_number(one.get("n")))
	if r.has("me") and not (r.me is Dictionary and _numbers(r.me.get("at"), 4) and r.me.get("act") is String):
		r.erase("me")
	if r.has("room") and not _numbers(r.room, 2):
		r.erase("room")
	for key: String in ["near", "land"]:
		if not r.get(key) is String:
			r[key] = ""
	return r


static func _numbers(v: Variant, n: int) -> bool:
	return v is Array and v.size() == n and v.all(Mend.is_number)
