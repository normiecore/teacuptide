class_name Along
extends RefCounted
## Friends belong to the player and not to a home, so they come along when the player goes from one home of theirs to another:
## here, when a new home is begun or another is opened on this phone. The home being left knows most, and hands it on.
##
## What goes along is in `GOES`, the whole of state.friends.away but the tracks in the garden, and the swaps friends may still
## ask about. What stays is what belongs to the place: who has been there, its guest book, what was built and given.
##
## Saved in state.friends.along as {id, past}:
##   id    which list of friends this is: the save_id of the home where it began. Homes with the same one share their friends.
##   past  how far each home with this list had been played when it was last left: {save_id: seconds}. So a home that was
##         played further since, on an iPad perhaps, can be told from one that has only been waiting here.
##
## The list in a home that isn't open counts for nothing, and is never used beside the one that is.

const PART := "along"
const GOES := ["name", "called", "shown", "writes", "agreed", "airs", "pushes", "served", "hidden", "unread"]
const MOST_PAST := 40
const SLACK := 5  ## Things done within one second are numbered one after the other, so a number can be a little ahead of the clock.


## Which list of friends a home has.
static func id_of(state: Dictionary) -> String:
	var id: Variant = _part(state).get("id")
	return id if id is String and id != "" else str(state.get("save_id", ""))


## Whether two homes have the same friends, however long ago one of them was left.
static func is_shared(a: Dictionary, b: Dictionary) -> bool:
	var code: Variant = _away(a).get("code", "")
	return id_of(a) == id_of(b) or code is String and code != "" and is_same(_away(b).get("code"), code)


## Whether this home has ever been one of several. Then a note that doesn't say which home it is about may mean another.
static func is_one_of_many(state: Dictionary) -> bool:
	return not _group(_part(state).get("past")).is_empty()


## A short mark of a home, for friends' phones: what they water there is a plant of that home and of no other.
static func mark_of(state: Dictionary) -> String:
	return ("home " + str(state.get("save_id", ""))).sha256_text().left(8)


## Nobody has been asked here and nobody has come, so another list can take its place.
static func is_bare(state: Dictionary) -> bool:
	var away := _away(state)
	return ["pals", "knocks", "back"].all(func(k: String) -> bool: return _list(away.get(k)).is_empty()) \
			and not _list(away.get("invites")).any(func(i: Variant) -> bool: return i is Dictionary and not i.has("over"))


## Hands on what is the player's from the home they leave to the one they go to. `to` may have come from a file or from another
## phone, and has been mended. `later` is another home with the friends of `to`, left after it, if `from` has other friends.
static func hand_on(from: Dictionary, to: Dictionary, content: Content, later := {}) -> void:
	if from.is_empty() or to.is_empty() or from.get("save_id") == to.get("save_id") or not PlayerId.is_one(from, to):
		return
	if not to.get("friends") is Dictionary:
		to.friends = {"name": "", "visits": 0, "hosted": 0}
	var shared := is_shared(from, to)
	_say_the_same(from.friends, to.friends, shared)
	if shared or is_bare(to) and not is_bare(from):
		_take(from, to, content)
	elif not later.is_empty() and is_shared(later, to) and later.get("save_id") != to.get("save_id"):
		_take(later, to, content)


## What the player is called and what they have said yes or no to. With the same friends the home being left knows it all, so
## what isn't there was taken back. Otherwise what it doesn't know stays as it was.
static func _say_the_same(from: Dictionary, to: Dictionary, shared: bool) -> void:
	for key: String in GOES:
		if from.has(key) and not (key in ["name", "called"] and str(from[key]) == ""):
			to[key] = from[key].duplicate(true) if from[key] is Array else from[key]
		elif shared and key not in ["name", "called"]:
			to.erase(key)


static func _take(from: Dictionary, to: Dictionary, content: Content) -> void:
	var sim := Sim.new(content, 1)
	sim.state = to
	var old := Visits.of(sim)
	var old_records := Visits.records(sim)
	var shared := is_shared(from, to)
	var fork := _fork(from, to)
	var is_newer := shared and played(to) > fork + 1  # Played on somewhere else since it was left here.
	var id := id_of(from)
	to.friends.away = _away(from).duplicate(true)
	var new := Visits.of(sim)
	new.prints = []
	Visits.shift(sim, _skipped(to) - _skipped(from))
	var done: Array = _list(_group(from.get("swaps")).get("done")).duplicate(true)
	if is_newer:
		_add_what_is_new(new, old, fork + SLACK)
	for each: Variant in _list(_group(to.get("swaps")).get("done")):
		if each is Dictionary and (not shared or is_newer and _number(each.get("t_utc")) > fork) and not done.any(func(d: Variant) -> bool: return d is Dictionary and d.get("id") == each.get("id")):
			done.append(each)
	to.swaps = _group(to.get("swaps")).merged({"done": done}, true)
	if not to.swaps.has("waiting"):
		to.swaps.waiting = []
	new.prints = old.prints
	_same_people(sim, old, new)
	if is_newer or not shared:  # Its code and its notes, which nobody would take away any more.
		var mine := Visits.records(sim)
		Visits.forget(sim, (old_records if not shared else old.gone).filter(func(r: String) -> bool: return r not in mine))
	var past := _seen(to)
	var left := _seen(from)
	for home: String in left:
		past[home] = maxi(int(past.get(home, 0)), left[home])
	past.erase(str(to.get("save_id", "")))
	while past.size() > MOST_PAST:
		past.erase(past.keys().reduce(func(a: String, b: String) -> String: return a if past[a] <= past[b] else b))
	to.friends[PART] = {"id": id, "past": past}


## When a home was last played, by the real clock. The test menu's skipped hours don't count.
static func played(state: Dictionary) -> int:
	return int(_number(state.get("last_seen_utc"))) - int(_skipped(state))


static func _skipped(state: Dictionary) -> float:
	return _number(state.get("test_skip_seconds"))


## How far each home is known to have been played: those it came by, and itself.
static func _seen(state: Dictionary) -> Dictionary:
	var out := {}
	var past := _group(_part(state).get("past"))
	for home: String in past:
		out[home] = int(_number(past[home]))
	out[str(state.get("save_id", ""))] = played(state)
	return out


## The last moment that both of them know of. What is older than that is in both, or was settled since.
static func _fork(a: Dictionary, b: Dictionary) -> int:
	var one := _seen(a)
	var other := _seen(b)
	var out := 0
	for home: String in one:
		if other.has(home):
			out = maxi(out, mini(one[home], other[home]))
	return out if out > 0 else maxi(played(a), played(b))  # Nothing says, and something old said again would be there twice.


## The home that is opened was played on another phone after `since`. Who was met there and what was left there is kept too.
## Which notes were read is told by the gate, as it is for any two phones with the same friends.
static func _add_what_is_new(new: Dictionary, old: Dictionary, since: int) -> void:
	for what: String in old.given_up:
		var who := _find(new.pals, what.get_slice(">", 1)) if ">" in what else {}
		if what not in new.given_up and (who.is_empty() or float(who.since_utc) <= since):
			new.given_up.append(what)
	new.given_up = new.given_up.slice(-Visits.MOST_GIVEN_UP)
	for code: String in old.paired:
		if code not in new.paired:
			new.paired.append(code)
	for pal: Dictionary in old.pals:
		var known := _find(new.pals, pal.code)
		if known.is_empty():
			if pal.has("wait") or pal.code in new.let_go or new.pals.size() >= Visits.PLACES:
				continue
			var too := pal.duplicate(true)
			too.uid = int(new.next_uid)
			new.next_uid = too.uid + 1
			new.pals.append(too)
			new.knocks = new.knocks.filter(func(k: Dictionary) -> bool: return k.code != pal.code)
			continue
		for part: String in ["acts", "lines", "cards"]:
			var more: Array = _list(pal.get(part)).filter(func(a: Dictionary) -> bool: return int(a.n) > since and not _list(known.get(part)).any(func(b: Dictionary) -> bool: return int(b.n) == int(a.n)))
			if not more.is_empty():
				known[part] = _list(known.get(part)) + more.duplicate(true)
				known[part].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.n) < int(b.n))
		for part: String in ["n", "tried", "heard", "carded"]:
			if pal.has(part):
				known[part] = maxi(int(known.get(part, 0)), int(pal[part]))
		if int(known.slot) < 0:
			known.slot = pal.slot
	for slot: String in old.door:
		if not new.door.has(slot):
			new.door[slot] = old.door[slot].duplicate()
		elif new.door[slot].code == old.door[slot].code:
			for part: String in ["n", "g"]:
				if old.door[slot].has(part):
					new.door[slot][part] = maxi(int(new.door[slot].get(part, 0)), int(old.door[slot][part]))
	for b: Dictionary in old.back:
		if int(b.n) > since and not new.back.any(func(c: Dictionary) -> bool: return c.home == b.home and int(c.n) == int(b.n)):
			new.back.append(b.duplicate(true))


## Friends have a number in each list. What this home keeps by number goes on meaning the same person, or nobody.
static func _same_people(sim: Sim, old: Dictionary, new: Dictionary) -> void:
	var number := {}
	for pal: Dictionary in old.pals:
		var now := _find(new.pals, pal.code)
		if not now.is_empty():
			number[int(pal.uid)] = int(now.uid)
	for item: Variant in _list(_group(sim.state.get("home")).get("items")) + _in_rooms(sim.state):
		if item is Dictionary and item.get("id") == Friends.PARCEL and item.has("pal"):
			item.pal = number.get(int(_number(item.pal)), 0)
	new.prints = new.prints.filter(func(p: Dictionary) -> bool: return number.has(int(p.from)))
	for p: Dictionary in new.prints:
		p.from = number[int(p.from)]
	var waiting := _group(_group(sim.state.get("crabs")).get("waiting"))
	var moved := {}
	for key: String in waiting.keys():
		if key.begins_with(Visits.BEACH):
			var uid := key.trim_prefix(Visits.BEACH).to_int()
			if number.has(uid):
				moved[Visits.BEACH + str(number[uid])] = waiting[key]
			waiting.erase(key)
	waiting.merge(moved)


## The number here of somebody who has another number in another home, or 0 for somebody who isn't known.
static func same_pal(there: Dictionary, here: Dictionary, uid: int) -> int:
	for pal: Variant in _list(_away(there).get("pals")):
		if pal is Dictionary and int(_number(pal.get("uid"))) == uid:
			var now := _find(_list(_away(here).get("pals")), str(pal.get("code")))
			return 0 if now.is_empty() else int(now.uid)
	return 0


static func mend(friends: Dictionary, said: PackedStringArray) -> void:
	if not friends.has(PART):
		return
	var along: Variant = friends[PART]
	if not along is Dictionary or not along.get("id") is String or not along.get("past") is Dictionary:
		said.append("friends.along")
		friends[PART] = {"id": along.id if along is Dictionary and along.get("id") is String else "", "past": along.past if along is Dictionary and along.get("past") is Dictionary else {}}
	for home: Variant in friends[PART].past.keys():
		if not home is String or not Mend.is_number(friends[PART].past[home]):
			said.append("friends.along.past")
			friends[PART].past.erase(home)


static func _find(pals: Array, code: String) -> Dictionary:
	for pal: Dictionary in pals:
		if pal.code == code:
			return pal
	return {}


static func _in_rooms(state: Dictionary) -> Array:
	var out := []
	for room: Variant in _group(state.get("rooms")).values():
		out.append_array(_list(_group(room).get("items")))
	return out


static func _part(state: Dictionary) -> Dictionary:
	return _group(_group(state.get("friends")).get(PART))


static func _away(state: Dictionary) -> Dictionary:
	return _group(_group(state.get("friends")).get("away"))


static func _group(from: Variant) -> Dictionary:
	return from if from is Dictionary else {}


static func _list(from: Variant) -> Array:
	return from if from is Array else []


static func _number(from: Variant) -> float:
	return float(from) if Mend.is_number(from) else 0.0
