class_name GivenCards
extends RefCounted
## Pictures and cards that friends give each other in the game: the rules. friends/card_post.gd carries them.
##
## No picture is ever sent. What goes is the line it can be drawn from again (play/drawn_again.gd) and the design of the card
## (core/card_design.gd), and the friend's phone draws both. That lies locked for the friend in a record of its own,
## "card-" and a long key, which is written once and never changed. Which record it is, and what its text comes to, goes
## locked into my note at their door, with the word that shows who wrote it, as a line on the radio does (core/radio_lines.gd).
## So only friends whose radio is on can be given one.
##
## Saved with each friend, in state.friends.away.pals:
##   cards   what I gave them that they haven't taken yet: {n, at_utc, r, x}, where `r` is the record and `x` the locked text
##   carded  the last of theirs that I have taken

const V := 1
const MOST := 3  ## For one friend at a time,
const MOST_OUT := 20  ## and for all of them.
const LARGEST := 60000  ## Letters of one, unpacked,
const PACKED := 40000  ## and packed and locked.
const PLACE := 24  ## Letters in the name of a place, as Friends._is_id has it.
const WORN := ["head", "neck", "body", "feet"]
const FAR := 100000.0  ## Nothing in the world is further away than this.


static func record(key: String) -> String:
	return "card-" + key


static func waiting(pal: Dictionary) -> Array:
	return pal.get("cards", [])


static func all_out(sim: Sim) -> int:
	return Visits.pals(sim).reduce(func(n: int, p: Dictionary) -> int: return n + waiting(p).size(), 0)


## Why this one can't go to anybody in the game: "drawn", "undrawable", "words", or "" when it can.
static func why_not(p: Dictionary) -> String:
	if p.get("by", "") != "":
		return "undrawable"
	var design := CardDesign.tidy(p.get("card"))
	if design.items.any(func(i: Dictionary) -> bool: return i.k == "line") if not design.is_empty() else false:
		return "drawn"
	if line_of(p) == "" or not design.is_empty() and design.then:
		return "undrawable"
	return "words" if not design.is_empty() and not design.items.all(func(i: Dictionary) -> bool: return i.k != "words" or FitName.can_be_said(FitName.tidy_line(i.text))) else ""


static func line_of(p: Dictionary) -> String:
	return p.get("of_again", "") if p.get("card") is Dictionary else p.get("again", "")


## Whether there is room for one more by their door: "", "radio", "full" or "full_all".
static func can_give(sim: Sim, pal: Dictionary) -> String:
	if not RadioLines.can_write(pal):
		return "radio"
	if waiting(pal).size() >= MOST:
		return "full"
	return "full_all" if all_out(sim) >= MOST_OUT else ""


# --- What goes --------------------------------------------------------------------------------------------------------


## All of it as text, packed, or "" if it can't go. `me` is how the player looks, for a sticker of themselves.
static func packed(p: Dictionary, content: Content, now: float, me: Dictionary) -> String:
	var line := clean_line(line_of(p), content, now)
	if why_not(p) != "" or line == "":
		return ""
	var it := {"v": V, "again": line}
	var design := clean_design(p.get("card"), content)
	if not design.is_empty():
		for item: Dictionary in design.items:
			if item.k == "sticker" and item.id == "me":
				item.id = sticker_of(me)
		it.card = design
	var bytes := JSON.stringify(it).to_utf8_buffer()
	var out := "%d:%s" % [bytes.size(), Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_GZIP))]
	return out if bytes.size() <= LARGEST and out.length() <= PACKED / 2 else ""


## The player as a sticker on somebody else's phone.
static func sticker_of(me: Dictionary) -> String:
	return "me:" + JSON.stringify({"looks": HeadModels.tidy(me.get("looks")), "on": _worn(me.get("on"), WORN)}, "", true)


## {again, card}, where `card` is {} for a plain picture. {} for what can't be used, and {newer} for what only a newer game can.
static func unpacked(text: String, content: Content, now: float) -> Dictionary:
	var size := text.get_slice(":", 0).to_int()
	var rest := text.get_slice(":", 1)
	if size <= 0 or size > LARGEST or text.length() > PACKED or rest.length() % 4 != 0:
		return {}
	var bytes := Marshalls.base64_to_raw(rest)
	if bytes.size() < 20 or bytes.decode_u32(bytes.size() - 4) != size:  # A packed text ends with how long it was.
		return {}
	var json := JSON.new()
	if json.parse(bytes.decompress(size, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()) != OK or not json.data is Dictionary or not Friends.is_shallow(json.data):
		return {}
	if Friends.whole(json.data.get("v")) > V:
		return {"newer": true}
	var line := clean_line(json.data.again if json.data.get("again") is String else "", content, now)
	return {"again": line, "card": clean_design(json.data.get("card"), content)} if line != "" else {}


## A design as it may come from somebody else: nothing a finger drew, no words that can't be said, and no more than this game knows.
static func clean_design(from: Variant, content: Content) -> Dictionary:
	var was := CardDesign.tidy(from)
	if was.is_empty():
		return {}
	var out := {"v": CardDesign.V, "paper": was.paper, "then": false, "items": []}
	for item: Dictionary in was.items:
		var one := {"k": item.k, "at": item.get("at"), "turn": item.get("turn"), "size": item.get("size")}
		match item.k:
			"words":
				one.merge({"text": FitName.tidy_line(item.text), "hand": item.hand, "ink": item.ink})
				if not FitName.can_be_said(one.text):
					continue
			"sticker":
				one.id = _sticker(item.id, content)
				if one.id == "":
					continue
			"shape":
				one.merge({"id": item.id, "ink": item.ink})
			_:
				continue
		out.items.append(one)
	return out


static func _sticker(id: String, _content: Content) -> String:
	if id.begins_with("me:"):
		var json := JSON.new()
		return sticker_of(json.data) if id.length() < 2000 and json.parse(id.trim_prefix("me:")) == OK and json.data is Dictionary else ""
	return id if id.length() <= 60 and id != "" else ""


# --- The line, made safe ------------------------------------------------------------------------------------------------


## The line of a picture with only what a friend may see and this game can draw, put together afresh piece by piece, both
## when it goes and when it comes. Nothing anybody typed gets through, paintings and pictures in frames neither. "" if it is
## of no use.
static func clean_line(text: String, content: Content, now: float) -> String:
	var json := JSON.new()
	if text == "" or text.length() > DrawnAgain.LONGEST or json.parse(text) != OK or not Friends.is_shallow(json.data):
		return ""
	var it := DrawnAgain.read(text)
	if it.is_empty() or not _near(it.eye) or Quaternion(it.eye[3], it.eye[4], it.eye[5], it.eye[6]).length() < 0.1:
		return ""
	var out := {"eye": it.eye, "hour": clampf(float(it.hour), 0.0, 23.99), "sun": wrapf(float(it.sun), -PI, PI), "cast": [], "friends": []}
	if it.has("at"):
		if not Friends._is_id(it.at):
			return ""
		out.at = it.at
	if it.get("near") is String and it.near != "" and Friends._is_id(it.near):
		out.near = it.near
	var glass := Glass.written(Glass.read(it.get("glass")))
	if not glass.is_empty():
		out.glass = glass
	for one: Dictionary in it.cast:
		if _near(one.at):
			out.cast.append(_one(one))
	out.cast = out.cast.filter(func(one: Dictionary) -> bool: return not one.is_empty())
	if it.has("me") and _near(it.me.at):
		out.me = _person(it.me)
	out.friends = it.friends.filter(func(f: Dictionary) -> bool: return _near(f.at)).map(_person)
	if it.has("nip") and _near(it.nip):
		out.nip = it.nip
	if it.has("room"):
		out.room = [clampi(int(it.room[0]), 0, Rooms.STYLES.size() - 1), clampi(int(it.room[1]), 0, Rooms.STYLES.size() - 1)]
		if it.has("over"):
			out.over = it.over.map(func(n: Variant) -> int: return clampi(int(n), -1000, 1000))
	if it.has("crab") and _near(it.crab):
		out.crab = it.crab
		out.about = it.about.filter(func(id: String) -> bool: return content.creatures.has(id))
		if Friends._are_runs(it.scarf) and not it.scarf.is_empty():
			out.scarf = it.scarf
		if it.has("on"):
			out.on = it.on.map(func(n: Variant) -> int: return clampi(int(n), -1000, 1000))
	if out.has("crab") or out.has("room"):
		var shell := Shell.tidy(it.get("shell"))
		if it.get("shell") is Dictionary:
			out.shell = Shell.for_picture({"shell": shell})
		_home(out, it, content, now)
	var line := Album.written(out)
	return line if line.length() <= DrawnAgain.LONGEST and not DrawnAgain.read(line).is_empty() else ""


static func _near(numbers: Array) -> bool:
	return numbers.all(func(n: Variant) -> bool: return Mend.is_number(n) and absf(n) < FAR)


static func _act(from: Variant) -> String:
	return from if Friends._is_id(from) else ""


static func _worn(from: Variant, slots: Array) -> Dictionary:
	var out := Friends.tidy_worn(from, slots)
	var back: Variant = Friends._group(Friends._group(from).get("back")).get("id")
	if back is String and back in Carry.PACKS and slots == WORN:
		out.back = {"id": back, "dye": ""}
	return out


static func _person(from: Dictionary) -> Dictionary:
	return {"at": from.at, "act": _act(from.act), "looks": HeadModels.tidy(from.get("looks")), "on": _worn(from.get("on"), WORN), "rosy": Friends.yes(from.get("rosy"))}


## An animal or a small crab.
static func _one(from: Dictionary) -> Dictionary:
	if not Friends._is_id(from.id):
		return {}
	var out := {"id": from.id, "at": from.at, "act": _act(from.act), "for": clampf(float(from["for"]), 0.0, 9.0), "n": clampi(int(from.n), 0, 99)}
	if from.has("crab"):
		out.merge({"crab": from.crab if from.crab is String and from.crab in ["little", "grown", "grand"] else "little", "shell": "ridged" if Friends._is(from.get("shell"), "ridged") else "smooth", "snug": Friends.yes(from.get("snug"))})
		var keeps := Friends._list(from.get("keeps")).filter(func(k: Variant) -> bool: return k in Crabs.KEEPSAKES).slice(0, 4)
		if not keeps.is_empty():
			out.keeps = keeps
	else:
		out.merge({"big": clampf(Friends.number(from.get("big"), 1.0), 0.2, 4.0), "young": clampf(Friends.number(from.get("young")), 0.0, 1.0)})
		if Friends._is_id(from.get("load")):
			out.load = from.load
	var on := _worn(from.get("on"), WORN.slice(0, 3))
	if not on.is_empty():
		out.on = on
	return out


## What stands and grows in it, and what hangs there.
static func _home(out: Dictionary, it: Dictionary, content: Content, now: float) -> void:
	var land := Array((it.land as String).split(",", false)).filter(func(l: String) -> bool: return Content.TERRACE_RECTS.has(l) or Content.ROOM_RECTS.has(l))
	if out.has("room"):
		land = land.filter(func(l: String) -> bool: return Content.ROOM_RECTS.has(l)).slice(0, 1)
	out.land = ",".join(land)
	var room: Rect2i = Content.ROOM_RECTS[land[0]] if out.has("room") and not land.is_empty() else Rect2i()
	var judge := Sim.new(content, 1)
	var had := {}
	out.things = []
	for t: Array in it.things:
		var thing := Friends.tidy_thing(Friends.thing_for(DrawnAgain.thing_of(t, content, now)), content, room)
		if thing.is_empty() or thing.id == "unknown" or had.has(thing.uid):
			continue
		had[thing.uid] = true
		thing.erase("from")
		out.things.append(DrawnAgain._thing(thing, judge, now))
	var clothes := []
	for g: Dictionary in it.clothes:
		clothes.append(DrawnAgain._in_time(g, now))
	out.clothes = Friends._tidy_clothes(clothes).filter(func(g: Dictionary) -> bool: return had.has(int(g.line_uid))).map(func(g: Dictionary) -> Dictionary: return DrawnAgain._special(g, now, ["worn_utc", "uid"]))


# --- In my note ---------------------------------------------------------------------------------------------------------


static func _proof(word: String, n: int, at: int, r: String, h: String) -> String:
	return ("card %s %d %d %s %s" % [word, n, at, r, h]).sha256_text()


## What is locked for them. `text` is what lies in the record, locked.
static func to_lock(pal: Dictionary, n: int, r: String, text: String, now: float) -> String:
	var h := text.sha256_text()
	return JSON.stringify({"r": r, "h": h, "n": n, "at": int(now), "p": _proof(pal.air.w, n, int(now), r, h)})


static func give(sim: Sim, pal: Dictionary, n: int, r: String, locked: String, now: float) -> bool:
	if locked == "" or can_give(sim, pal) != "":
		return false
	pal.get_or_add("cards", []).append({"n": n, "at_utc": now, "r": r, "x": locked})
	pal.sent = -1
	sim.dirty = true
	return true


static func take_back(sim: Sim, pal: Dictionary, n: int) -> void:
	_drop(sim, pal, func(c: Dictionary) -> bool: return int(c.n) != n)


## The record goes with it.
static func _drop(sim: Sim, pal: Dictionary, stays: Callable) -> void:
	var gone := waiting(pal).filter(func(c: Dictionary) -> bool: return not stays.call(c))
	if gone.is_empty():
		return
	pal.cards = waiting(pal).filter(stays)
	if pal.cards.is_empty():
		pal.erase("cards")
	Visits.forget(sim, gone.map(func(c: Dictionary) -> String: return c.r))
	pal.sent = -1
	sim.dirty = true


## Their gate says which they have.
static func take_read(sim: Sim, pal: Dictionary, gate: Dictionary) -> void:
	var place: Dictionary = gate.read.get(str(int(pal.slot)), {})
	if place.get("to") == Visits._mark(Visits.of(sim).code, pal.code) and place.has("c"):
		_drop(sim, pal, func(c: Dictionary) -> bool: return int(c.n) > int(place.c))


static func end_old(sim: Sim, now: float) -> void:
	for pal: Dictionary in Visits.pals(sim):
		_drop(sim, pal, func(c: Dictionary) -> bool: return now - float(c.at_utc) < RadioLines.LASTS)


static func for_note(pal: Dictionary) -> Dictionary:
	return {"cards": waiting(pal).map(func(c: Dictionary) -> Dictionary: return {"n": int(c.n), "x": c.x})} if pal.has("cards") else {}


# --- What was given to me -------------------------------------------------------------------------------------------------


## {pal, cards: [{n, x}]}, the first given first and still locked, or {} if it isn't from a friend I hear.
static func in_note(sim: Sim, text: String) -> Dictionary:
	var pal: Dictionary = RadioLines.in_note(sim, text).get("pal", {})
	if pal.is_empty() or not RadioLines.hears(sim, pal):
		return {}
	var out := []
	for c: Variant in Friends._list(JSON.parse_string(text).get("cards")).slice(0, MOST):
		if c is Dictionary and c.get("x") is String and c.x.length() <= RadioLines.LOCKED and Visits._whole(c.get("n")) > int(pal.get("carded", 0)) and Visits._whole(c.n) <= Visits.LATEST:
			out.append({"n": Visits._whole(c.n), "x": c.x})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.n < b.n)
	return {"pal": pal, "cards": out}


## {r, h}: where it lies and what its text comes to. {} if it isn't by them or is too old.
static func opened(sim: Sim, pal: Dictionary, n: int, plain: String, now: float) -> Dictionary:
	var json := JSON.new()
	if json.parse(plain) != OK or not json.data is Dictionary or not json.data.get("r") is String or not json.data.get("h") is String:
		return {}
	var at := Visits._whole(json.data.get("at"))
	var r: String = json.data.r
	var key := r.trim_prefix("card-")
	if key == r or Visits.read_code(key, Visits.KEY_LONG) != key or Visits._whole(json.data.get("n")) != n or now - at >= RadioLines.LASTS:
		return {}
	return {"r": r, "h": json.data.h} if is_same(json.data.get("p"), _proof(RadioLines.word_for(sim, pal), n, at, r, json.data.h)) else {}


static func taken(sim: Sim, pal: Dictionary, n: int) -> void:
	if n > int(pal.get("carded", 0)):
		pal.carded = n
		sim.dirty = true
