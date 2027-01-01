class_name SaveFile
extends RefCounted
## Reads and writes the home, and never loses one. Times are numbers in memory and UTC text on disk, as in the design's
## save example.
##
## The home is at `path`. A new save goes to `.new`, is read back, and only then takes its place, and the one it replaces
## becomes `.last`. So whenever the game is ended, one of the three is whole.
## `<name>_kept/` holds older ones, each a whole home: as it was left on each of the last days it was played, as it was
## before each of the last new builds first saved over it and before the crab changed its shell, and any that could not be read. A new save never goes over
## something that can't be read. A phone can have several homes, which take turns at `path`, so each of those files says in its
## name which home it is of, and each home has as many of them as if it were the only one. `<name>_open.txt` says whose turn it
## is, for when the home itself can't be read.
##
## Writing takes longer the older a home is, so while the game goes on it is done beside it, by write_beside(). Everything
## else here first waits for that to be over, so no two ever happen at once.

const CAN_READ := 11  ## The newest save_version this build can open. When to raise it is at version_of().
const DAYS := 7
const BUILDS := 3
const UNREAD := 10
const MENDED := 3
const OLD := 6.0 * 3600.0  ## A home brought back from longer ago than this is worth a word to the player.

enum Went { WELL, BACK, UNREAD, NEWER }  ## BACK: an older copy was opened. UNREAD and NEWER: none could be.

var path: String
var build := ""  ## Goes into the save, so that a home can be kept as it was before a new build.
var went := Went.WELL  ## How the last read() went.
var another := false  ## The home that was open could not be read, and the last read() gave another one that is on this phone.
var _task := -1  ## The writing that is being done beside the game.
var _news := []  ## Whether that went well, until somebody asks.
var _turn := ""  ## What this game has written in _turn_file(). An older build may have gone to another home without changing it.
var _homes := {}  ## Kept file to its home, for those whose names don't say.
var deleted := {}  ## Homes the player has deleted: how far each had been played then. None of them opens in place of another.
var _passed_over := false  ## The file at `path` was there and could not be read, so the home being played is not the one in it.
var _here := {}  ## What is known of the file at `path`: whose it is, when it was last played and which build saved it. Empty if nothing is.


func _init(at := "user://home.json") -> void:
	path = at


func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".last")


## The home, or nothing. Nothing is changed by reading, so it can be tried again.
func read() -> Dictionary:
	_wait()
	went = Went.WELL
	another = false
	_here = {}
	_passed_over = false
	var newer := false
	var there := false
	var other := {}  # Another home, which opens only if nothing is left of the one that was open.
	var wanted := ""
	for file: String in [path, path + ".new", path + ".last"]:
		if not FileAccess.file_exists(file):
			continue
		var text := FileAccess.get_file_as_string(file)
		_passed_over = _passed_over or file == path  # Until it turns out to open.
		if file == path and is_newer(text):  # Whole, and only waiting for its own build. An older copy must not open in its place without a word.
			went = Went.NEWER
			return {}
		var state := decode(text)
		if not state.is_empty():
			if file == path:
				_here = _about(state)
				_passed_over = false
			if file.ends_with(".last") and there and not _is_of(state, wanted):
				other = {} if _is_deleted(state) else state
				break
			return state
		if file == path:
			wanted = _whose_turn(text)
		if not file.ends_with(".new"):  # Only half written, if it can't be read. That is no home lost.
			there = true
			newer = newer or is_newer(text)
	if not there:
		return {}
	for file in kept():
		var state := decode(FileAccess.get_file_as_string(file))
		if not state.is_empty() and not _is_deleted(state):
			if _is_of(state, wanted):
				went = Went.BACK
				return state
			if other.is_empty():
				other = state
	if not other.is_empty():
		went = Went.BACK
		another = true
		return other
	went = Went.NEWER if newer else Went.UNREAD
	return {}


func _is_deleted(state: Dictionary) -> bool:
	var home := str(state.get("save_id", "")).validate_filename()
	return deleted.has(home) and float(state.get("last_seen_utc", 0.0)) - float(state.get("test_skip_seconds", 0.0)) < float(deleted[home]) + 1.0


static func _is_of(state: Dictionary, home: String) -> bool:
	return home == "" or str(state.get("save_id", "")) == home


## Which home the file at `path` held, though it can't be read: by what is left of it, or by what was written down beside it.
## Nothing if neither says.
func _whose_turn(text: String) -> String:
	var found := RegEx.create_from_string("\\n \"save_id\": \"([^\"]+)\"").search(text)
	return found.get_string(1) if found else FileAccess.get_file_as_string(_turn_file()).strip_edges() if FileAccess.file_exists(_turn_file()) else ""


func _turn_file() -> String:
	return path.get_basename() + "_open.txt"


## The same as write(), without holding up the game. news() says how it went.
func write_beside(state: Dictionary) -> void:
	_wait()
	var copy := state.duplicate(true)
	_task = WorkerThreadPool.add_task(func() -> void: _news = [write(copy)])


func is_writing() -> bool:
	return _task != -1 and not WorkerThreadPool.is_task_completed(_task)


## Whether the last write_beside() went well: [true] or [false], once, when it is over. Until then and after that, nothing.
func news() -> Array:
	if is_writing():
		return []
	_wait()
	var out := _news
	_news = []
	return out


func _wait() -> void:
	if _task != -1 and OS.get_thread_caller_id() == OS.get_main_thread_id():
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## Whether it is safely on the phone. If not, the home that was there before still is.
func write(state: Dictionary) -> bool:
	_wait()
	_news.clear()
	var was_by: String = str(state.get("saved_by", ""))
	if build != "":
		state.saved_by = build
	stamp(state)
	var text := encode(state)
	if not _is_home(JSON.parse_string(text)):
		push_error("This home would not open again, so the last good one stays.")
		return false
	var fresh := path + ".new"
	if not put_down(text, fresh) and not (_make_room() and put_down(text, fresh)):
		return false
	if FileAccess.file_exists(path):
		if _here.is_empty():
			_here = _about(decode(FileAccess.get_file_as_string(path)))
		if not _here.is_empty() and not _passed_over:  # It may open now, and has been played by nobody since.
			_keep_older(state)
			DirAccess.rename_absolute(path, path + ".last")
		elif not _set_aside(path):
			return false
		_passed_over = false
	if DirAccess.rename_absolute(fresh, path) != OK:
		_here = {}
		return false
	var whose: String = _here.get("home", "")
	_here = _about(state)
	if _turn != _here.home and put_down(_here.home, _turn_file()):
		_turn = _here.home
	if whose != _here.home and was_by not in ["", build]:  # Another home was opened, and this build has never saved that one.
		_put_by("before_" + build.validate_filename(), "before_", BUILDS, _here.home)
	return true


## Whether all of it is there. What is on a full phone may be only the first part, or nothing.
static func put_down(text: String, at: String) -> bool:
	var file := FileAccess.open(at, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return FileAccess.get_file_as_string(at) == text


## On a full phone, today matters more than the oldest of the kept days. The last two of the home that is open always stay, and
## those of the others for as long as there is anything else: how each of them was left is with the homes that were put by.
func _make_room() -> bool:
	var seen := {}
	var spare := []
	var last := []
	for file in kept():
		if file.get_file().begins_with("day_"):
			var home := _home_in(file)
			seen[home] = int(seen.get(home, 0)) + 1
			if seen[home] > 2:
				spare.append(file)
			elif home != _here.get("home", home):
				last.append(file)
	if spare.is_empty():
		spare = last
	return not spare.is_empty() and DirAccess.remove_absolute(spare.back()) == OK


## The home on the phone had something wrong in it and has been mended. As it was, it stays with the older ones.
func keep_as_it_was() -> void:
	_wait()
	_put_by("mended_%d" % GameClock.time(), "mended_", MENDED, _whole_here())


## The home as it stood on the old shell, whole, for as long as this phone has it. Call it once that home is written, and before
## the crab moves.
func keep_before_moving() -> void:
	_wait()
	_put_by("moved_%d" % GameClock.time(), "moved_", 1, _whole_here())


## Older homes and any that could not be read, the newest first.
func kept() -> Array[String]:
	_wait()
	var out: Array[String] = []
	for name in DirAccess.get_files_at(_folder()) if DirAccess.dir_exists_absolute(_folder()) else PackedStringArray():
		if name.ends_with(".json"):
			out.append(_folder() + "/" + name)
	# What is dated later than now was kept while the phone's clock was ahead. It counts as the oldest, or every new day
	# would be thrown away in favour of it.
	var now := Time.get_unix_time_from_system() + 3600.0
	var when := func(file: String) -> Array:
		var at := FileAccess.get_modified_time(file)
		return [int(at <= now), at, file]
	out.sort_custom(func(a: String, b: String) -> bool: return when.call(a) > when.call(b))
	return out


## A home that was deleted is gone for good, with every day of it that was kept. `home` is as it stands in names of files.
func forget_home(home: String) -> void:
	for file in kept():
		if home != "" and _home_in(file) == home:
			DirAccess.remove_absolute(file)
	for file: String in [path + ".last", path + ".new"]:
		if home != "" and FileAccess.file_exists(file) and str(decode(FileAccess.get_file_as_string(file)).get("save_id", "")).validate_filename() == home:
			DirAccess.remove_absolute(file)


func erase() -> void:
	_wait()
	_here = {}
	_turn = ""
	_passed_over = false
	for file: String in [path, path + ".last", path + ".new", _turn_file()]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _folder() -> String:
	return path.get_basename() + "_kept"


static func _about(state: Dictionary) -> Dictionary:
	return {} if state.is_empty() else {"home": str(state.get("save_id", "")), "at": state.get("last_seen_utc", 0.0), "by": state.get("saved_by", "")}


## Whose home the file at `path` is, looked up if need be.
func _whole_here() -> String:
	if _here.is_empty():
		_here = _about(decode(FileAccess.get_file_as_string(path)))
	return _here.get("home", "")


## Before the first save of a new day or by a new build, the home that is still on the phone is put by.
func _keep_older(state: Dictionary) -> void:
	var day := Crabs.day_of(_here.at)
	if day != Crabs.day_of(state.get("last_seen_utc", 0.0)):
		_put_by("day_" + day, "day_", DAYS, _here.home)
	if build != "" and _here.by != build:
		_put_by("before_" + build.validate_filename(), "before_", BUILDS, _here.home)


## `home` is the one at `path`. What builds from before there was a home in the name put by stays as it is, and counts for its home.
func _put_by(name: String, kind: String, most: int, home: String) -> void:
	var to := "%s/%s%s.json" % [_folder(), name, "@" + home.validate_filename() if home != "" else ""]
	DirAccess.make_dir_recursive_absolute(_folder())
	if DirAccess.copy_absolute(path, to + ".part") != OK or FileAccess.get_file_as_string(to + ".part") != FileAccess.get_file_as_string(path):
		DirAccess.remove_absolute(to + ".part")  # A full phone, which has more need of the room.
	elif DirAccess.rename_absolute(to + ".part", to) == OK:
		_thin_out(kind, most, home.validate_filename())


## The home a kept file is of, as it stands in names. An older build didn't write it there, so then the file is read, once.
func _home_in(file: String) -> String:
	if "@" in file.get_file():
		return file.get_file().get_slice("@", 1).trim_suffix(".json")
	if not _homes.has(file):
		_homes[file] = str(decode(FileAccess.get_file_as_string(file)).get("save_id", "")).validate_filename()
	return _homes[file]


## Out of the way of the next save, but still there for a later build to make sense of.
func _set_aside(file: String) -> bool:
	DirAccess.make_dir_recursive_absolute(_folder())
	var at := int(GameClock.time())
	while FileAccess.file_exists("%s/unread_%d.json" % [_folder(), at]):
		at += 1
	if DirAccess.rename_absolute(file, "%s/unread_%d.json" % [_folder(), at]) != OK:
		return false
	_thin_out("unread_", UNREAD)  # Nobody can tell whose they are.
	return true


func _thin_out(kind: String, most: int, home: Variant = null) -> void:
	for file in kept().filter(func(f: String) -> bool: return f.get_file().begins_with(kind) and (home == null or _home_in(f) == home)).slice(most):
		DirAccess.remove_absolute(file)


## The oldest build that can open this home without spoiling it, as a save_version. Builds that can't read it leave it alone
## and ask for the update, on the phone and in iCloud. A new id or a new part of the save needs nothing here, because every
## build carries along what it doesn't know. What needs a new number is anything an older build's core/mend.gd would move,
## change or take away: a new place to stand, or a new value where it knows them all. Raise CAN_READ with it, once for each
## build that goes to testers.
##   2  the floor above, and what House.SINCE says
##   3  edging indoors, and what is tall or still being built in a room (House.stands_since)
##   4  what hangs on a wall (Hanging.since, which says 6 for the newest), and more squares of garden than Land.PLAIN
##   5  a plant that stands in water (Cuttings.IN_WATER), or one of the player's own ashore (Wild.is_own)
##   6  a room upstairs in a cottage (Loft.since), or walls of glazed brick (House.SINCE)
##   7  anything on the ground of a grown crab (Grown.is_lived_on)
##   8  a thing of the player's own ashore (Outdoors), or a teapot in the middle of a dining table (Tea.since)
##   9  a plant in a garden bed, where two stand on a tile (GardenBed)
##   10 a home on the larger shell (Shell)
##   11 ground that slopes (Slope), a home on one of the shells in data/shells.json, a shell in the colour of a flower (Shell.is_dyed), or the giant
##      crab at the bay or on its way there (Bay)
static func version_of(state: Dictionary) -> int:
	var out := 1
	var squares := 0
	for item: Variant in state.home.get("items", []):
		if item is Dictionary and House.is_house(item):
			out = maxi(out, House.version_of(item))
		squares += int(item is Dictionary and item.get("id") is String and item.id in [Land.BOARDS, Land.LAWN])
	if Grown.is_lived_on(state.home):
		out = maxi(out, 7)
	if squares > Land.PLAIN:
		out = maxi(out, 4)
	if state.home.get("plants", []).any(func(p: Variant) -> bool: return p is Dictionary and p.get("id") is String and p.id in Cuttings.IN_WATER) or _has_ashore(state, "own"):
		out = maxi(out, 5)
	if _has_ashore(state, "thing"):
		out = 8
	if state.home.get("plants", []).any(func(p: Variant) -> bool: return p is Dictionary and p.has("spot")):
		out = 9
	if Shell.is_second(state):
		out = 10
	if Slope.any(state) or Shell.is_newer(state) or Shell.is_dyed(state) or Bay.holds(state):
		out = 11
	return maxi(maxi(out, House.stands_since(state)), maxi(maxi(Hanging.since(state), Loft.since(state)), Tea.since(state)))


## Whether any spot ashore has this of the player's, core/wild.gd.
static func _has_ashore(state: Dictionary, what: String) -> bool:
	var wild: Variant = state.get("wild")
	return wild is Dictionary and wild.values().any(func(here: Variant) -> bool:
		return here is Dictionary and here.values().any(func(it: Variant) -> bool: return it is Dictionary and it.has(what)))


static func stamp(state: Dictionary) -> void:
	if state.get("save_version") in range(1, CAN_READ + 1) and state.get("home") is Dictionary:
		state.save_version = version_of(state)


static func _is_home(read: Variant) -> bool:
	return read is Dictionary and read.get("save_version") is float and read.save_version >= 1.0 and read.save_version <= CAN_READ \
			and read.get("home") is Dictionary and read.get("crab") is Dictionary


## A home saved by a later build than this one, which must be left for that build.
static func is_newer(text: String) -> bool:
	var json := JSON.new()
	return json.parse(text) == OK and json.data is Dictionary and json.data.get("save_version") is float and json.data.save_version > CAN_READ


static func encode(state: Dictionary) -> String:
	return JSON.stringify(_times(state, "", true), " ")


static func decode(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not _is_home(json.data):
		return {}
	return _times(json.data, "", false)


## Whole numbers and times as the rules want them, for a piece of a home that came from elsewhere as plain JSON.
static func tidy(part: Dictionary) -> Dictionary:
	return _times(part, "", false)


static func _is_time(key: String) -> bool:
	return key.ends_with("_utc") or key == "t"


static func _times(value: Variant, key: String, to_text: bool) -> Variant:
	if value is Dictionary:
		# last_visit_utc and wonders are maps that hold one time per ID.
		var all_times := _is_time(key) or key == "wonders"
		var out := {}
		for k: String in value:
			out[k] = _times(value[k], "_utc" if all_times else k, to_text)
		return out
	if value is Array:
		return value.map(func(v: Variant) -> Variant: return _times(v, "", to_text))
	if _is_time(key):
		if to_text and (value is float or value is int):
			return Time.get_datetime_string_from_unix_time(int(value)) + "Z"
		if not to_text and value is String:
			return float(Time.get_unix_time_from_datetime_string(value.trim_suffix("Z")))
	elif not to_text and value is float and value == floorf(value):
		return int(value)
	return value
