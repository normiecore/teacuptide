class_name DayRecord
extends RefCounted
## A small note for each day a home was played, holding only what changed that day, so that one day somebody can look back
## at how home grew. It is a file of its own beside the home, user://days/HOME.json, named by the home's save_id, and is
## never part of the home: nothing here goes into a copy in iCloud or Google, a home saved to Files, or what friends and
## our server get. The folder is kept out of the phone's own backup where the system has a way (keep_out). Somebody who
## changes phones starts again.
##
## {v, home, start, at, days: [{day, changed: {what: by how many}}]}. `start` is what there was when the newest day began
## and `at` what there is now: {"thing:ID", "plant:ID": how many, "dishes", "places", "patterns": how many are known}.
## A day on which nothing changed has no note, and nothing says how long it was between two notes. The oldest go first
## once there are more than DAYS or the file passes BYTES. The record of a home that isn't open waits as it is, and it
## goes when the home is deleted for good (forget_home).

const FOLDER := "user://days"
const DAYS := 400
const BYTES := 120000
const COUNTED := {"dishes": ["kitchen", "recipes_utc"], "patterns": ["patterns_utc"]}  ## Lists that only grow, by where they are kept.

var folder := FOLDER
var keep_out := Callable()  ## Called with the folder, as the phone knows it, when it is first made.
var _home := ""
var _record := {}
var _written := ""


static func summary(state: Dictionary) -> Dictionary:
	var out := {}
	var parts: Array = [state.get("home", {})]
	var rooms: Variant = state.get("rooms", {})
	if rooms is Dictionary:
		parts.append_array(rooms.values())
	for part: Variant in parts:
		if not part is Dictionary:
			continue
		for each: Array in [["thing:", part.get("items", [])], ["plant:", part.get("plants", [])]]:
			if not each[1] is Array:
				continue
			for one: Variant in each[1]:
				if one is Dictionary and one.get("id") is String:
					out[each[0] + one.id] = int(out.get(each[0] + one.id, 0)) + 1
	for what: String in COUNTED:
		var kept: Variant = state
		for step: String in COUNTED[what]:
			kept = kept.get(step) if kept is Dictionary else null
		if kept is Dictionary or kept is Array:
			out[what] = kept.size()
	var places: Variant = state.get("places", {})
	if places is Dictionary:
		out.places = places.values().filter(func(p: Variant) -> bool: return p is Dictionary and Mend.is_number(p.get("visits")) and int(p.visits) > 0).size()
	return out


static func changed(from: Dictionary, to: Dictionary) -> Dictionary:
	var out := {}
	for what: String in to:
		if int(to[what]) != int(from.get(what, 0)):
			out[what] = int(to[what]) - int(from.get(what, 0))
	for what: String in from:
		if not to.has(what) and int(from[what]) != 0:
			out[what] = -int(from[what])
	return out


func file_of(home: String) -> String:
	return "%s/%s.json" % [folder, home]


## Called when the home is saved. Returns whether anything was written.
func note(state: Dictionary, now: float) -> bool:
	var home := str(state.get("save_id", "")).validate_filename()
	if home == "":
		return false
	if home != _home:
		_open(home)
	var there := summary(state)
	var day := Crabs.day_of(now)
	if _record.is_empty():
		_record = {"v": 1, "home": home, "start": there, "at": there, "days": []}
	var days: Array = _record.days
	if days.is_empty() or days[-1].day != day:
		if _record.get("day", day) != day:  # What there was at the end of the last day played is where this one begins.
			_record.start = _record.at
		var new := changed(_record.start, there)
		if not new.is_empty():
			days.append({"day": day, "changed": new})
	else:
		var new := changed(_record.start, there)
		if new.is_empty():
			days.pop_back()
		else:
			days[-1].changed = new
	_record.day = day
	_record.at = there
	while days.size() > DAYS:
		days.pop_front()
	var text := JSON.stringify(_record)
	while text.length() > BYTES and days.size() > 1:
		for i in mini(10, days.size() - 1):
			days.pop_front()
		text = JSON.stringify(_record)
	if text == _written:
		return false
	return _write(home, text)


func _write(home: String, text: String) -> bool:
	if not DirAccess.dir_exists_absolute(folder):
		DirAccess.make_dir_recursive_absolute(folder)
		if keep_out.is_valid():
			keep_out.call(ProjectSettings.globalize_path(folder))
	var to := file_of(home)
	var file := FileAccess.open(to + ".part", FileAccess.WRITE)
	if file == null:
		return false
	var ok := file.store_string(text)
	file.close()
	if not ok or FileAccess.get_file_as_string(to + ".part") != text or DirAccess.rename_absolute(to + ".part", to) != OK:
		DirAccess.remove_absolute(to + ".part")  # A full phone. The home matters more, and the next save tries again.
		return false
	_written = text
	return true


func _open(home: String) -> void:
	_home = home
	_record = {}
	_written = ""
	var to := file_of(home)
	if not FileAccess.file_exists(to):
		return
	var text := FileAccess.get_file_as_string(to)
	var read: Variant = _read(text)
	if _is_whole(read, home):
		_record = read
		_written = text
	else:  # Out of the way, for a later build to make sense of. Only the newest of these is kept.
		DirAccess.rename_absolute(to, to.trim_suffix(".json") + ".unread")


## What a file holds, with its counts as whole numbers again, or null.
static func _read(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK or not _is_whole(json.data, str(json.data.get("home", "")) if json.data is Dictionary else ""):
		return null
	var whole := func(d: Dictionary) -> void:
		for what: String in d:
			d[what] = int(d[what])
	whole.call(json.data.start)
	whole.call(json.data.at)
	for day: Dictionary in json.data.days:
		whole.call(day.changed)
	return json.data


static func _is_whole(read: Variant, home: String) -> bool:
	if not read is Dictionary or read.get("home") != home or not read.get("start") is Dictionary or not read.get("at") is Dictionary or not read.get("days") is Array:
		return false
	var counts := func(d: Dictionary) -> bool: return d.keys().all(func(k: Variant) -> bool: return k is String) and d.values().all(Mend.is_number)
	return counts.call(read.start) and counts.call(read.at) and (not read.has("day") or read.day is String) \
			and read.days.all(func(d: Variant) -> bool: return d is Dictionary and d.get("day") is String and d.get("changed") is Dictionary and counts.call(d.changed))


## The notes of a home, oldest first, for whoever shows them one day.
func days_of(home: String) -> Array:
	if home != _home:
		var read: Variant = _read(FileAccess.get_file_as_string(file_of(home))) if FileAccess.file_exists(file_of(home)) else null
		return read.days if _is_whole(read, home) else []
	return _record.get("days", [])


## A home that was deleted is gone for good, and this with it. `home` is as it stands in names of files.
func forget_home(home: String) -> void:
	if home == "":
		return
	for end: String in [".json", ".json.part", ".unread"]:
		if FileAccess.file_exists(file_of(home).trim_suffix(".json") + end):
			DirAccess.remove_absolute(file_of(home).trim_suffix(".json") + end)
	if home == _home:
		_home = ""
		_record = {}
		_written = ""
