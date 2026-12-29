class_name RadioLines
extends RefCounted
## Lines that friends leave for each other with the radio while the other isn't playing: the rules. friends/radio.gd uses
## them, and friends/radio_pages.gd shows them.
##
## They wait in the note that a friend keeps at the other's door (core/visits.gd), beside what they did there and not in it,
## so that an older game passes over them and nothing is lost. `air` in a note says "you may write to me". It is a word that
## only the two of us know, locked for them. Whoever writes to me puts that word into what they lock for me, so I can tell
## that it was them and not another friend who has my key as well.
## Nothing that was written is saved where it can be read: my own home keeps the locked text until it was read, and the
## reader's keeps nothing.
##
## Saved in state.friends: `airs`, true once the player has turned the radio on.
## Saved with each friend, in state.friends.away.pals:
##   lines   what I have left for them: {n, at_utc, x}, where `x` is the locked text
##   air     the word they gave me: {x, w}, `x` as it stood in their note and `w` unlocked
##   air_out  the word I gave them, locked: {key, text}
##   mute    I don't want to read them
##   heard   the last line of theirs that I have read
##   aired_utc, rung_line  when I last rang their phone for the radio, and the last line it was rung for

const MOST := 5  ## For one friend at a time.
const LASTS := 14.0 * 86400.0
const RING_EVERY := 600.0  ## A call and the lines after it are one thing to be told of.
const LOCKED := 1200  ## Letters of a locked line, at most.


static func is_on(sim: Sim) -> bool:
	return is_same(sim.state.friends.get("airs"), true) and is_same(sim.state.friends.get("writes"), true) and Chat.has_agreed(sim)


## Whether this friend may write to me and call me.
static func hears(sim: Sim, pal: Dictionary) -> bool:
	return is_on(sim) and not pal.has("wait") and not is_same(pal.get("mute"), true)


## Whether they have said that I may write to them.
static func can_write(pal: Dictionary) -> bool:
	return not pal.has("wait") and pal.get("air", {}).get("w", "") != "" and pal.has("shut")


static func can_leave(pal: Dictionary) -> bool:
	return can_write(pal) and pal.get("lines", []).size() < MOST


# --- The word between two friends -------------------------------------------------------------------------------------


## The one I give this friend. It can be worked out again from my half of the lock, which never leaves my phones.
static func word_for(sim: Sim, pal: Dictionary) -> String:
	return "air {open} {code}".format({"open": Visits.of(sim).lock.get("open", ""), "code": pal.code}).sha256_text().left(32)


static func _key(sim: Sim, pal: Dictionary) -> String:
	return Visits._seal(word_for(sim, pal) + str(pal.get("shut", "")))


## Friends for whom it still has to be locked.
static func without_word(sim: Sim) -> Array:
	return Visits.friends(sim).filter(func(p: Dictionary) -> bool: return hears(sim, p) and p.has("shut") and p.get("air_out", {}).get("key") != _key(sim, p))


static func give_word(sim: Sim, pal: Dictionary, text: String) -> void:
	pal.air_out = {"key": _key(sim, pal), "text": text}
	pal.sent = -1
	sim.dirty = true


## Those who may not write to me any more hear it from my next note.
static func take_words_back(sim: Sim) -> void:
	for pal: Dictionary in Visits.pals(sim):
		if pal.has("air_out") and not hears(sim, pal):
			pal.erase("air_out")
			pal.sent = -1
			sim.dirty = true


# --- What I leave -----------------------------------------------------------------------------------------------------


static func _proof(word: String, n: int, at: int, text: String) -> String:
	return ("%s %d %d %s" % [word, n, at, text]).sha256_text()


## What is locked for them. `n` is the number the line will have.
static func to_lock(pal: Dictionary, n: int, text: String, now: float) -> String:
	return JSON.stringify({"t": text, "n": n, "at": int(now), "p": _proof(pal.air.w, n, int(now), text)})


## False if there is no room, or if they have taken their word back meanwhile.
static func leave(sim: Sim, pal: Dictionary, n: int, locked: String, now: float) -> bool:
	if locked == "" or not can_leave(pal):
		return false
	pal.get_or_add("lines", []).append({"n": n, "at_utc": now, "x": locked})
	pal.sent = -1
	sim.dirty = true
	return true


static func take_back(sim: Sim, pal: Dictionary, n: int) -> void:
	_drop(sim, pal, func(l: Dictionary) -> bool: return int(l.n) != n)


static func _drop(sim: Sim, pal: Dictionary, stays: Callable) -> void:
	var left: Array = pal.get("lines", []).filter(stays)
	if left.size() == pal.get("lines", []).size():
		return
	if left.is_empty():
		pal.erase("lines")
	else:
		pal.lines = left
	pal.sent = -1  # So that they go from iCloud as well.
	sim.dirty = true


## Their gate says how far they have read.
static func take_read(sim: Sim, pal: Dictionary, gate: Dictionary) -> void:
	var place: Dictionary = gate.read.get(str(int(pal.slot)), {})
	if place.get("to") == Visits._mark(Visits.of(sim).code, pal.code) and place.has("l"):
		_drop(sim, pal, func(l: Dictionary) -> bool: return int(l.n) > int(place.l))


static func end_old(sim: Sim, now: float) -> void:
	for pal: Dictionary in Visits.pals(sim):
		_drop(sim, pal, func(l: Dictionary) -> bool: return now - float(l.at_utc) < LASTS)


## What goes into my note at their door.
static func for_note(pal: Dictionary) -> Dictionary:
	var out := {}
	if pal.has("air_out"):
		out.air = pal.air_out.text
	if pal.has("lines"):
		out.lines = pal.lines.map(func(l: Dictionary) -> Dictionary: return {"n": int(l.n), "x": l.x})
	return out


# --- What was left for me ---------------------------------------------------------------------------------------------


## {pal, air, lines: [{n, x}]}, still locked, or {} if it isn't from a friend.
static func in_note(sim: Sim, text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or not json.data.get("from") is String:
		return {}
	var pal := Visits.find_pal(sim, json.data.from)
	if pal.is_empty() or pal.has("wait") or not json.data.get("shut") is String or pal.get("shut", "") != json.data.shut:
		return {}
	var lines := []
	for l: Variant in Friends._list(json.data.get("lines")).slice(0, MOST):
		if l is Dictionary and l.get("x") is String and l.x.length() <= LOCKED and Visits._whole(l.get("n")) > int(pal.get("heard", 0)) and Visits._whole(l.n) <= Visits.LATEST:
			lines.append({"n": Visits._whole(l.n), "x": l.x})
	return {"pal": pal, "air": json.data.air if json.data.get("air") is String and json.data.air.length() <= LOCKED else "", "lines": lines}


static func needs_air(pal: Dictionary, air: String) -> bool:
	return air != "" and pal.get("air", {}).get("x") != Visits._seal(air)


static func take_air(sim: Sim, pal: Dictionary, air: String, word: String) -> void:
	if word.length() == 32 and word.is_valid_hex_number():
		pal.air = {"x": Visits._seal(air), "w": word}
		sim.dirty = true


static func lose_air(sim: Sim, pal: Dictionary) -> void:
	if pal.erase("air"):
		sim.dirty = true


## A line of theirs once it is unlocked: {n, at, text}, or {} if it isn't by them, is too old or can't be said.
static func opened(sim: Sim, pal: Dictionary, n: int, plain: String, now: float) -> Dictionary:
	var json := JSON.new()
	if json.parse(plain) != OK or not json.data is Dictionary or not json.data.get("t") is String:
		return {}
	var at := Visits._whole(json.data.get("at"))
	var text := FitName.tidy_line(json.data.t)
	if Visits._whole(json.data.get("n")) != n or not is_same(json.data.get("p"), _proof(word_for(sim, pal), n, at, json.data.t)):
		return {}
	return {"n": n, "at": at, "text": text} if now - at < LASTS and FitName.can_be_said(text) else {}


static func read_to(sim: Sim, pal: Dictionary, n: int) -> void:
	if n > int(pal.get("heard", 0)):
		pal.heard = n
		sim.dirty = true


# --- Calls ------------------------------------------------------------------------------------------------------------


## Shows, at the gate of a friend I call, that it is a call and from me, without saying my code. `n` is their number used once.
static func call_mark(secret: String, code: String, n: String) -> String:
	return " ".join(["radio", secret, code, n]).sha256_text().left(32)


## Which friend is calling, or {}.
static func caller(sim: Sim, secret: String, mark: String, n: String) -> Dictionary:
	for pal: Dictionary in Visits.friends(sim):
		if call_mark(secret, pal.code, n) == mark:
			return pal
	return {}
