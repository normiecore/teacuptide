class_name HomeCopies
extends RefCounted
## The rules for copies of a home: what one holds, when to ask about one from another phone, and which old ones may go.
## Knows nothing of Apple or of the screen.
##
## Every phone writes under its own name and never over another's. The name changes when a different home is opened on
## that phone, so one name is one unbroken line of play, and going back to Monday's copy cannot replace Thursday's.
## `came_from` lists the names a home was carried on from.

const STARTS := "home_"
const DAYS := 7  ## The last copy of each of this many days is kept.
const ROOM := 700000  ## Of the 1 MB Apple gives the whole game.
const CAN_READ := SaveFile.CAN_READ
const LARGEST := 32000000  ## Letters in a home, unpacked. These are the player's own, so it is only a guard against nonsense.
const TOP := 40  ## Names remembered in came_from.

var writer := ""
var came_from := []
var came_at := {}  ## For those names, how far each had been played where this home was carried on from it.
var known := {}  ## Writer to the time of its newest copy that has been dealt with.
var left := []  ## Writers whose home the player chose not to open. Not asked about again; still in Settings.
var waiting := {}  ## Writer to time: newer than the home here, and the player has not answered yet. It may still need the update, or be on its way.
var fresh := false  ## This home was begun with none on the phone, so an older one elsewhere may be the real one.
var all := {}  ## Key to copy, for everything found in iCloud.


static func new_name() -> String:
	return Crypto.new().generate_random_bytes(5).hex_encode()


## When a home was last played, by the real clock. The test menu's skipped hours don't count.
static func played_at(state: Dictionary) -> int:
	return int(state.get("last_seen_utc", 0.0)) - int(state.get("test_skip_seconds", 0.0))


# --- One copy -----------------------------------------------------------------------------------------------------


func wrap(state: Dictionary, on: String) -> Dictionary:
	SaveFile.stamp(state)
	return {"writer": writer, "came_from": came_from.duplicate(), "came_at": came_at.duplicate(), "at": played_at(state), "on": on,
		"home": str(state.get("save_id", "")), "crab": str(state.crab.get("name", "")), "begun": int(state.get("created_utc", 0.0)),
		"things": state.home.items.size() + state.home.plants.size(), "save_version": int(state.save_version),
		"save": Party.pack(state)}


## Anything not whole is nothing.
static func read(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var copy: Dictionary = json.data
	for part: String in ["writer", "on", "crab", "save"]:
		if not copy.get(part) is String:
			return {}
	if copy.writer == "" or not copy.get("came_from") is Array:
		return {}
	for part: String in ["at", "things", "save_version"]:
		if not copy.get(part) is float:
			return {}
		copy[part] = int(copy[part])
	return copy


static func open(copy: Dictionary) -> Dictionary:
	return Party.unpack(copy.save, LARGEST) if can_open(copy) else {}


static func can_open(copy: Dictionary) -> bool:
	return int(copy.save_version) <= CAN_READ


static func key_of(copy: Dictionary) -> String:
	return "%s%s_%s" % [STARTS, copy.writer, Time.get_date_string_from_unix_time(copy.at).replace("-", "")]


# --- All of them --------------------------------------------------------------------------------------------------


func found(texts: Dictionary) -> void:
	all.clear()
	for key: String in texts:
		var copy := read(str(texts[key]))
		if key.begins_with(STARTS) and not copy.is_empty():
			copy.size = str(texts[key]).length()
			all[key] = copy


func newest() -> Dictionary:
	var out := {}
	for copy: Dictionary in all.values():
		if not out.has(copy.writer) or copy.at > out[copy.writer].at:
			out[copy.writer] = copy
	return out


## The one copy worth asking about, or nothing. `since` is when the home on this phone was last played before now.
func to_ask(since: int) -> Dictionary:
	var best := {}
	var last := newest()
	for w: String in last:
		var copy: Dictionary = last[w]
		if w == writer or w in left or copy.at <= int(known.get(w, 0)) or not can_open(copy):
			continue
		if (fresh or waiting.has(w) or copy.at > since) and (best.is_empty() or copy.at > best.at):
			best = copy
	return best


## A home that only a newer build can open is remembered until this phone has that build.
func wait_for_update(since: int) -> bool:
	var more := false
	var last := newest()
	for w: String in last:
		var copy: Dictionary = last[w]
		if w == writer or w in left or can_open(copy) or copy.at <= int(known.get(w, 0)) or not (fresh or copy.at > since):
			continue
		if waiting.get(w) != copy.at:
			waiting[w] = copy.at
			more = true
	return more


## What the player couldn't have been asked about yet stays in `waiting`.
func _all_known() -> void:
	var last := newest()
	for w: String in last:
		if can_open(last[w]):
			known[w] = last[w].at
			waiting.erase(w)


## This copy can't be opened by anyone, so there is nothing to ask.
func is_broken(copy: Dictionary) -> void:
	if copy.writer != writer and can_open(copy):
		known[copy.writer] = maxi(copy.at, int(known.get(copy.writer, 0)))
		waiting.erase(copy.writer)


## The player opens this copy. What is written from now on goes under a new name.
func opened(copy: Dictionary) -> void:
	_all_known()
	came_from = _remembered(copy.came_from + [copy.writer])
	came_at = copy.came_at.duplicate() if copy.get("came_at") is Dictionary else {}
	came_at[copy.writer] = copy.at
	for w: String in came_at.keys():
		if w not in came_from:
			came_at.erase(w)
	left.erase(copy.writer)
	writer = new_name()
	fresh = false


## The newest TOP of these names. One that still has a copy in iCloud outstays one that has none, or nothing would say any more
## that this home holds all there is in that copy, and it would lie there for good.
func _remembered(names: Array) -> Array:
	var out := names.duplicate()
	var there := newest()
	while out.size() > TOP:
		var gone := out.filter(func(w: String) -> bool: return not there.has(w))
		out.erase(out[0] if gone.is_empty() else gone[0])
	return out


## The player stays with the home that is here.
func stayed(copy: Dictionary) -> void:
	for w: String in (newest().keys() if fresh else [copy.writer]):
		if w != writer and w not in left:
			left.append(w)
	_all_known()
	fresh = false


## A new home was begun on purpose.
func began_again() -> void:
	var last := newest()
	for w: String in last:
		known[w] = last[w].at
	waiting.clear()
	came_from = []
	came_at = {}
	writer = new_name()
	fresh = false


## The name in the notes is another home's: the game was ended between the notes and the home, or an older home had to be
## opened. Under that name this one would take the place of the other's copies.
func not_ours() -> void:
	known.erase(writer)
	came_from = []
	came_at = {}
	writer = new_name()


## Whether `later` is the same home played on from where `copy` ends, so that nothing is only in `copy`. Going by the time
## is not enough: somebody may have gone back to an earlier day, and a clock may have been wrong.
static func goes_on(later: Dictionary, copy: Dictionary) -> bool:
	if later.get("home", later.writer) != copy.get("home", copy.writer):
		return false
	if later.writer == copy.writer:
		return later.at > copy.at
	var from: Variant = later.came_at.get(copy.writer) if later.get("came_at") is Dictionary else null
	return copy.writer in later.came_from and (not Mend.is_number(from) or from >= copy.at)


## This phone was set up from another one's backup, name and all. The other may still be in use under that name.
func moved_phone() -> void:
	came_from = _remembered(came_from + [writer])
	writer = new_name()


## Whether iCloud holds something under this phone's name that this phone doesn't remember putting there, because the home
## and the notes here are from an earlier day. `last_kept` stands in for notes from before that was written down.
func is_behind(last_kept: int) -> bool:
	var last := newest()
	return last.has(writer) and last[writer].at > int(known.get(writer, last_kept))


## The home on this phone is older than its own copies may be. It goes on under a new name, so that it can't replace them,
## and they are asked about like any other.
func fell_behind() -> void:
	known.erase(writer)
	moved_phone()


## Whether iCloud doesn't show the copy this phone remembers putting there. It may still be on its way.
func is_missing() -> bool:
	return known.has(writer) and not newest().has(writer)


## The home goes on under a new name, so that nothing is replaced unseen. If what arrives under the old one turns out to be
## newer than this phone remembers, the player is asked about it, however late it is.
func went_missing() -> void:
	for w: String in came_from:
		if w not in _remembered(came_from + [writer]):
			known.erase(w)
			waiting.erase(w)
	waiting[writer] = known[writer]
	moved_phone()


# --- What may go --------------------------------------------------------------------------------------------------


## Keys to remove so that `copy` can be kept: this home's days before the last seven, and earlier copies from the same
## day. The newest under each name stays, unless it is older than those days, or there is no room and a later copy of the
## same home holds all of it: each time somebody goes between two homes the one they come to gets a new name, and by the
## twentieth time there would be no room left. Null if there is still no room for it.
func to_remove(copy: Dictionary, size: int) -> Variant:
	var out := []
	var key := key_of(copy)
	var ours := all.keys().filter(func(k: String) -> bool: return k != key and (all[k].writer == writer or all[k].writer in came_from))
	ours.sort_custom(_newer)
	var last := newest()
	var days := {_day(copy): true}
	for k: String in ours:
		var day := _day(all[k])
		if days.has(day):
			if last[all[k].writer] != all[k]:
				out.append(k)
		elif days.size() >= DAYS:
			out.append(k)
		else:
			days[day] = true
	var total := size
	for k: String in all:
		if k != key and k not in out:
			total += all[k].size
	if total <= ROOM:
		return out
	var stay := all.keys().filter(func(k: String) -> bool: return k != key and k not in out)
	var held := {}  # Key to whether what holds it is from the same day, so that no day is lost with it.
	for k: String in stay:
		for later: Dictionary in stay.map(func(other: String) -> Dictionary: return all[other]) + [copy]:
			if goes_on(later, all[k]):
				held[k] = held.get(k, false) or _day(later) == _day(all[k])
	var spare := stay.filter(func(k: String) -> bool: return last[all[k].writer] != all[k] or held.has(k))
	spare.sort_custom(func(a: String, b: String) -> bool: return _newer(a, b) if held.get(a, false) == held.get(b, false) else not held.get(a, false))
	while total > ROOM and not spare.is_empty():
		out.append(spare.pop_back())
		total -= all[out[-1]].size
	return out if total <= ROOM else null


func _newer(a: String, b: String) -> bool:
	return all[a].at > all[b].at


static func _day(copy: Dictionary) -> String:
	return Time.get_date_string_from_unix_time(copy.at)


# --- Kept on this phone -------------------------------------------------------------------------------------------


func to_notes() -> Dictionary:
	return {"writer": writer, "came_from": came_from, "came_at": came_at, "known": known, "left": left, "waiting": waiting, "fresh": fresh}


func from_notes(notes: Dictionary) -> void:
	writer = notes.get("writer", "")
	came_from = notes.get("came_from", [])
	came_at = notes.get("came_at", {})
	known = notes.get("known", {})
	left = notes.get("left", [])
	waiting = notes.get("waiting", {})
	fresh = notes.get("fresh", false)
	if writer == "":
		writer = new_name()


## An Android phone has a Google backup where an iPhone has iCloud. Its lines lie under "android" in words.json and take the
## place of those with the same name.
static func say_instead(words: Dictionary, other: Dictionary) -> void:
	for key: String in other:
		if other[key] is Dictionary:
			say_instead(words[key], other[key])
		else:
			words[key] = other[key]
