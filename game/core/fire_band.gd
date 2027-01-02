class_name FireBand
extends RefCounted
## Music round the fire, as far as it can be reckoned without a screen: when a touch sounds, how what was played goes round by
## itself while its player writes, how a friend's notes fit into this phone's own time, which animals come and what they play,
## and the tunes that were kept. What it looks and sounds like is in play/pastimes/campfire.gd, its words in data/campfire.json.
##
## Time is counted in slots, four to a beat and BAR to a bar. Every phone counts its own. A friend's note comes with the slot it
## had over there, and is heard here some whole beats later, so it always falls where it was meant to in the beat. Nobody needs
## the same clock, and a slow line never makes anybody play badly. All three instruments have the same few notes (HomeTune.SCALE),
## which go together in any order, so there is no wrong one.
## Kept in Calm.part(sim, "campfire"): `tunes`, a list of {notes, utc, with}, the newest last. `had`, {dish: how often}.

const SLOT := 60.0 / 88.0 / 4.0  ## Seconds.
const BEAT := 4
const BAR := 16
const AT_ONCE := 0.35  ## A touch this soon after a slot sounds now. Any later, it waits for the next, which is a tenth of a second at most.
const RESTS := 10  ## Slots without a finger until what was played goes round by itself,
const ROUNDS := 8  ## and so many times it does, unless its player is writing.
const LEAST := 3  ## Fewer notes than this don't go round, and make no tune.
const INSTRUMENTS := ["marimba", "drum", "harp"]
const MARIMBA := 0
const DRUM := 1
const HARP := 2
const NOTES := [8, 2, 7]  ## How many each of them has.
const MOST_TUNES := 24
const MOST_SLOTS := 10000000
const COMES_AT := [1, 3, 5, 7, 9]  ## After so many bars with somebody playing, one animal more is there.
const BAKED_AT := 8  ## And after so many what lies in the coals is done.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campfire.json"))


## The slot a touch at this moment sounds in.
static func slot_for(time: float) -> int:
	return floori(time) if time - floorf(time) <= AT_ONCE else ceili(time)


# --- What one player has played -----------------------------------------------------------------------------------------


## `played` is [slot, note, instrument], in order. What goes round is the last bar of it, or the last two if it was longer than one.
static func round_of(played: Array) -> Dictionary:
	if played.is_empty():
		return {}
	var last: int = played[-1][0]
	var long := BAR if played.all(func(n: Array) -> bool: return n[0] > last - BAR) else BAR * 2
	var out := played.filter(func(n: Array) -> bool: return n[0] > last - long)
	return {"notes": out, "long": long, "last": last} if out.size() >= LEAST else {}


## What goes round in this slot, and how loud: 0 once it has gone round often enough.
static func again(round_: Dictionary, slot: int, writing: bool) -> Array:
	if round_.is_empty() or slot < int(round_.last) + RESTS:
		return []
	var times := (slot - int(round_.last)) / float(round_.long)
	var loud := 0.6 if writing else 0.6 * clampf(ROUNDS - times, 0.0, 1.0)
	if loud <= 0.02:
		return []
	return round_.notes.filter(func(n: Array) -> bool: return posmod(slot - int(n[0]), round_.long) == 0).map(func(n: Array) -> Array: return [n[1], n[2], loud])


## Eight steps for the marimba at home out of what was played last: the newest bar with a tune in it. Empty when there is none.
static func tune_of(played: Array) -> Array:
	var notes := played.filter(func(n: Array) -> bool: return n[2] != DRUM)
	if notes.size() < LEAST:
		return []
	var bar := floori(float(notes[-1][0]) / BAR)
	for from: int in [bar * BAR, (bar - 1) * BAR, int(notes[-1][0]) - BAR + 1]:
		var out := []
		out.resize(HomeTune.STEPS)
		out.fill(HomeTune.QUIET)
		for n: Array in notes:
			var step := floori((n[0] - from) / 2.0)
			if step >= 0 and step < HomeTune.STEPS and out[step] == HomeTune.QUIET:
				out[step] = n[1]
		if HomeTune.count(out) >= LEAST:
			return out
	return []


# --- A friend's time ------------------------------------------------------------------------------------------------------


## How many slots to add to a friend's so that they fall in this phone's time. `shift` is what it was so far, or null. It is
## always whole beats, and only changes when their notes come too late to be played, or much too early.
static func shift_for(shift: Variant, theirs: int, time: float) -> int:
	if shift is int and theirs + shift >= time - 0.25 and theirs + shift <= time + BAR:
		return shift
	return ceili((time + 1.0 - theirs) / BEAT) * BEAT


## A note as another phone says it, or nothing. Anything may come.
static func heard(with: Dictionary) -> Dictionary:
	var n := Friends.whole(with.get("n"), -1)
	var b := Friends.whole(with.get("b"), -1)
	var s := Friends.whole(with.get("t"), -1)
	if n < 0 or n >= NOTES.size() or b < 0 or b >= NOTES[n] or s < 0 or s > MOST_SLOTS:
		return {}
	return {"n": n, "b": b, "t": s, "l": Friends.yes(with.get("l"))}


# --- Who comes ------------------------------------------------------------------------------------------------------------


## The animals that come tonight, in the order they come. The frogs live there. The others are ones the player has met.
static func company(sim: Sim, now: float) -> Array:
	var out := [data.animals[0].id]
	var met: Array = data.animals.slice(1).filter(func(a: Dictionary) -> bool: return Wildlife.has_met(sim, a.id)).map(func(a: Dictionary) -> String: return a.id)
	var last := met.has("lyrebird")  # It listens first.
	met.erase("lyrebird")
	var turn := floori(now / 86400.0)
	for i in mini(met.size(), COMES_AT.size() - 1 - int(last)):
		out.append(met[posmod(turn + i, met.size())])
	if last:
		out.append("lyrebird")
	return out


static func animal(id: String) -> Dictionary:
	for a: Dictionary in data.animals:
		if a.id == id:
			return a
	return {}


static func is_list_of_them(what: Variant) -> bool:
	return what is Array and what.size() <= COMES_AT.size() and what.all(func(id: Variant) -> bool: return id is String and not animal(id).is_empty())


## What one of them does in this slot of this bar: {sound, pitch, loud}, or nothing. `last` is the tune of the bar before, as
## eight steps, for the one that gives it back.
static func plays(id: String, bar: int, slot: int, last: Array) -> Dictionary:
	var it := animal(id)
	if it.get("copies", false):
		if bar % 2 == 1 or slot % 2 == 1 or last.size() != HomeTune.STEPS or last[slot / 2] == HomeTune.QUIET:
			return {}
		var said := HomeTune.hum("pipe", last[slot / 2], 1)
		return {"sound": said[0], "pitch": said[1], "loud": 0.5}
	for p: Dictionary in it.get("plays", []):
		if int(p.at) != slot or bar % int(p.get("every", 1)) != int(p.get("on", 0)):
			continue
		if p.has("hums"):
			var said := HomeTune.hum(it.throat, int(p.hums), 2)
			return {"sound": said[0], "pitch": said[1], "loud": p.loud}
		return {"sound": p.sound, "pitch": p.get("pitch", 1.0), "loud": p.loud}
	return {}


## Somebody from the island who sits down with a player who is alone, or "". Never one who is to be seen elsewhere just now.
static func islander(sim: Sim, now: float) -> String:
	var could: Array = data.islanders.keys().filter(func(who: String) -> bool:
		return Folk.is_known(sim, who) and not Folk.is_aboard(sim, who) and Folk.caller(sim) != who and Folk.usual_place(sim, who) not in ["middle", "dunes", "long_sand"])
	return "" if could.is_empty() else could[posmod(floori(now / 10800.0), could.size())]


# --- What is taken home -----------------------------------------------------------------------------------------------------


static func _kept(sim: Sim) -> Dictionary:
	return Calm.part(sim, "campfire")


static func tunes(sim: Sim) -> Array:
	var kept: Variant = _kept(sim).get("tunes")
	return kept if kept is Array else []


static func is_kept(sim: Sim, notes: Array) -> bool:
	return tunes(sim).any(func(t: Dictionary) -> bool: return HomeTune.tidy(t.notes) == notes)


## Puts a tune with the others. Returns whether it is now what is hummed at home, which it is where there was none. A tune somebody
## has picked out at home is never changed by this: the marimba offers the others (ui/tune_page.gd).
static func keep(sim: Sim, notes: Array, now: float, with: Array = []) -> bool:
	notes = HomeTune.tidy(notes)
	if HomeTune.count(notes) < LEAST or not remember(sim, notes, now, with) or HomeTune.has(sim):
		return false
	HomeTune.keep(sim, notes)
	return true


## Puts one with the others, unless it is there. The oldest goes when there are too many, but never the one hummed at home.
static func remember(sim: Sim, notes: Array, now: float, with: Array = []) -> bool:
	if is_kept(sim, notes):
		return false
	var all := tunes(sim)
	all.append({"notes": notes, "utc": now, "with": with.slice(0, 3)})
	while all.size() > MOST_TUNES:
		all.remove_at(int(HomeTune.tidy(all[0].notes) == HomeTune.notes(sim)))
	_kept(sim).tunes = all
	sim.dirty = true
	return true


## What was in the coals has been taken out. Returns whether that is a new recipe.
static func take_out(sim: Sim, now: float) -> bool:
	var dish: String = data.bakes
	var k := _kept(sim)
	if not k.get("had") is Dictionary:
		k.had = {}
	var n: Variant = k.had.get(dish)
	k.had[dish] = mini(maxi(int(n), 0) + 1 if Friends.is_number(n) else 1, 9999)
	Kitchen.eaten(sim, now, dish)
	sim.dirty = true
	if sim.state.kitchen.recipes_utc.has(dish):
		return false
	sim.state.kitchen.recipes_utc[dish] = now
	return true


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var quiet: Variant = state.get("quiet")
	var k: Variant = quiet.get("campfire") if quiet is Dictionary else null
	if not k is Dictionary or not k.has("tunes"):
		return
	var was: Variant = k.tunes
	var good: Array = was.filter(func(t: Variant) -> bool: return t is Dictionary and t.get("notes") is Array and HomeTune.count(HomeTune.tidy(t.notes)) > 0 and Mend.is_number(t.get("utc"))) if was is Array else []
	if not was is Array or good.size() != was.size():
		said.append("quiet.campfire.tunes")
		k.tunes = good
