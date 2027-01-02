class_name HomeBin
extends Node
## Recently deleted: homes the player has deleted, kept on this phone for 30 days. The page is in backup/delete_pages.gd.
##
## A deleted home lies in a folder of its own, `<save>_deleted/<when>_<until>_<home>/`. `home.json` is the home as it was left,
## wrapped as in backup/home_copies.gd, and it is there or it isn't: once it is, the home is deleted. So the game can be
## closed at any moment. `more_N.json` are others of it that were only in iCloud. The home's other days and its pictures stay
## where they are and are only left out of every list, so bringing it back takes one move.
## `until` is how far that home had been played on any phone when it was deleted. A copy played further is there again.
## `given.json` says which presents were taken over by the home that is open, and `due.txt` the day on which the time was first
## seen to be up. It goes only on another day after that, as a phone's clock can be wrong for a while.

const KEEPS := 30 * 86400
const EVERY := 5.0
const LATER := 120.0  ## Until presents that had no room are tried again.

var game: Node
var _next := EVERY


func _init(main: Node) -> void:
	game = main


func _folder() -> String:
	return game.save_file.path.get_basename() + "_deleted"


## Each deleted home once, the last first: {home, at, until, folders}. `home` is as it stands in names of files.
func all() -> Array:
	var out := {}
	for name in DirAccess.get_directories_at(_folder()) if DirAccess.dir_exists_absolute(_folder()) else PackedStringArray():
		var parts := name.split("_", true, 2)
		if parts.size() < 3 or not FileAccess.file_exists("%s/%s/home.json" % [_folder(), name]):
			continue
		var one: Dictionary = out.get_or_add(parts[2], {"home": parts[2], "at": 0, "until": 0, "folders": []})
		one.at = maxi(one.at, parts[0].to_int())
		one.until = maxi(one.until, parts[1].to_int())
		one.folders.append("%s/%s" % [_folder(), name])
	var list := out.values()
	for one: Dictionary in list:
		one.folders.sort()
		one.folders.reverse()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at)
	return list


## Home to how far it had been played, for whoever lists homes.
func untils() -> Dictionary:
	var out := {}
	for one: Dictionary in all():
		out[one.home] = one.until
	return out


static func name_of(copy: Dictionary) -> String:
	return str(copy.home if copy.get("home") else copy.get("writer", "")).validate_filename()


static func hides(until: Dictionary, copy: Dictionary) -> bool:
	return until.has(name_of(copy)) and int(copy.at) <= until[name_of(copy)]


## As it was left, or {}.
func copy_of(one: Dictionary) -> Dictionary:
	return HomeCopies.read(FileAccess.get_file_as_string(one.folders[0] + "/home.json"))


func days_left(one: Dictionary) -> int:
	return clampi(ceili((one.at + KEEPS - GameClock.time()) / 86400.0), 1, 30)


# --- In and out ---------------------------------------------------------------------------------------------------


## Puts a home in, which must not be the one that is open. `days` is every copy of it there is, the one that opens first, and
## `file` in one says where it lies on this phone. False if there is no room, and then nothing has changed.
func put_in(days: Array, from_cloud: Array) -> bool:
	var at := int(GameClock.time())
	var until: int = days.reduce(func(most: int, c: Dictionary) -> int: return maxi(most, int(c.at)), at)
	var folder := "%s/%d_%d_%s" % [_folder(), at, until, name_of(days[0])]
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	var n := 0
	for copy: Dictionary in from_cloud:  # These are about to go from iCloud, so what is in no other has to be here first.
		if copy != days[0] and not days.any(func(c: Dictionary) -> bool: return c != copy and (HomeCopies.goes_on(c, copy) or c.writer == copy.writer and c.at == copy.at and c.has("file"))):
			n += 1
			if not _put_down(copy, "%s/more_%d.json" % [folder, n]):
				_empty(folder)
				return false
	# A rename needs no room, so a home can be deleted on a phone that is full.
	var there := str(days[0].get("file", ""))
	if there != "" and DirAccess.rename_absolute(there, folder + "/home.json") == OK or there == "" and _put_down(days[0], folder + "/home.json"):
		_next = 0.0
		return true
	_empty(folder)
	return false


static func _put_down(copy: Dictionary, to: String) -> bool:
	var plain := copy.duplicate()
	plain.erase("file")
	plain.erase("size")
	if not SaveFile.put_down(JSON.stringify(plain), to + ".part"):
		DirAccess.remove_absolute(to + ".part")
		return false
	return DirAccess.rename_absolute(to + ".part", to) == OK


## Back among the homes, with all its days. False if there was no room, and then it is still in here.
func bring_back(one: Dictionary) -> bool:
	for folder: String in one.folders:
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".json") or file == "given.json" or file == "home.json":
				continue
			var copy := HomeCopies.read(FileAccess.get_file_as_string(folder + "/" + file))
			if not copy.is_empty() and DirAccess.rename_absolute(folder + "/" + file, game.backup.spare_file(copy)) != OK:
				return false
	for i in range(one.folders.size() - 1, -1, -1):  # The latest last, as the others count for nothing without it.
		var folder: String = one.folders[i]
		var copy := HomeCopies.read(FileAccess.get_file_as_string(folder + "/home.json"))
		var given: Array = _given(folder).uids
		if not given.is_empty() and not _without(copy, given, folder + "/home.json"):
			return false
		if not copy.is_empty():
			DirAccess.make_dir_recursive_absolute(game.backup.spare_file(copy).get_base_dir())
			if DirAccess.rename_absolute(folder + "/home.json", game.backup.spare_file(copy)) != OK:
				return false
		_empty(folder)
	return true


## Presents that came along to another home aren't here as well.
func _without(copy: Dictionary, given: Array, file: String) -> bool:
	var state := HomeCopies.open(copy)
	if state.is_empty():
		return true
	state.home.items = state.home.items.filter(func(i: Dictionary) -> bool: return i.get("id") != Friends.PARCEL or int(i.get("uid", -1)) not in given)
	copy.save = Party.pack(state)
	return _put_down(copy, file)


## For good, with everything of it that is on this phone. If it was played on since, on another phone, only what was in here goes.
func remove(one: Dictionary) -> void:
	if not _is_played_on(one):
		game.backup.faces.remove(one.home)
		game.album.forget_home(one.home)
		game.save_file.forget_home(one.home)
		game.days.forget_home(one.home)
		for copy: Dictionary in game.backup.spares():
			if name_of(copy) == one.home and int(copy.at) <= one.until:
				DirAccess.remove_absolute(copy.file)
	for i in range(one.folders.size() - 1, -1, -1):
		_empty(one.folders[i])


func _is_played_on(one: Dictionary) -> bool:
	return str(game.sim.state.get("save_id", "")).validate_filename() == one.home or game.backup.homes().any(func(c: Dictionary) -> bool: return name_of(c) == one.home)


## The home itself goes last. While it is there this can be begun again.
func _empty(folder: String) -> void:
	var files := Array(DirAccess.get_files_at(folder))
	files.erase("home.json")
	for file: String in files + ["home.json"]:
		if FileAccess.file_exists(folder + "/" + file):
			DirAccess.remove_absolute(folder + "/" + file)
	DirAccess.remove_absolute(folder)


# --- When their time is up ----------------------------------------------------------------------------------------------


## The game was opened. What has been here for 30 days is noted the first time, and goes when it is still so on another day.
func opened() -> void:
	var now := int(GameClock.time())
	var today := Time.get_date_string_from_unix_time(now)
	for one: Dictionary in all():
		var note: String = one.folders[0] + "/due.txt"
		if now - one.at <= KEEPS:
			if FileAccess.file_exists(note):  # The clock was ahead that day.
				DirAccess.remove_absolute(note)
			continue
		var first := FileAccess.get_file_as_string(note) if FileAccess.file_exists(note) else ""
		if first == "" or first > today:
			SaveFile.put_down(today, note)
		elif first < today:
			remove(one)
	for name in DirAccess.get_directories_at(_folder()) if DirAccess.dir_exists_absolute(_folder()) else PackedStringArray():
		if not FileAccess.file_exists("%s/%s/home.json" % [_folder(), name]):  # It was never put in, or the last of it was on its way out.
			_empty("%s/%s" % [_folder(), name])


# --- Presents nobody unpacked -------------------------------------------------------------------------------------------


func _process(dt: float) -> void:
	_next -= dt
	if _next > 0.0:
		return
	_next = EVERY
	if game.mode != game.Mode.HOME or game.sim.state.is_empty() or not game.sim.seen("water") or game.shore != null or game.rooms.on() or game.together.away.on() or game.keeper.holding:
		return
	for one: Dictionary in all():
		if _given(one.folders[0]).get("all") != true and not bring_presents(one):
			_next = LATER


## They are the player's, so they come to the home that is open, as far as there is room for them. They are noted only once that
## home is safe: if the game is closed in between, a present is in both, and that is better than in neither. False if some are
## still to come.
func bring_presents(one: Dictionary) -> bool:
	if one.home == str(game.sim.state.get("save_id", "")).validate_filename():
		return true
	var state := HomeCopies.open(copy_of(one))
	var given: Array = _given(one.folders[0]).uids
	var came := []
	var is_all := true
	var sim: Sim = game.sim
	for item: Variant in Friends._list(Friends._group(state.get("home")).get("items")):
		if not item is Dictionary or item.get("id") != Friends.PARCEL or not item.get("gift") is Dictionary or int(Friends.number(item.get("uid"), -1)) in given:
			continue
		var there := Friends.leave_parcel(sim, item.gift, Vector2i(2, 4), str(item.get("from", "")), game.clock.now())
		if there.is_empty():
			is_all = false
			break
		came.append(there)
		if item.has("pal"):
			there.pal = Along.same_pal(state, sim.state, int(Friends.number(item.pal)))
		given.append(int(Friends.number(item.get("uid"), -1)))
	if not came.is_empty():
		if not game.save_file.write(Rooms.whole(sim)):
			for item: Dictionary in came:
				sim.state.home.items.erase(item)
			return false
		game.home.refresh()
	return SaveFile.put_down(JSON.stringify({"uids": given, "all": is_all}), one.folders[0] + "/given.json") and is_all


## Which of its presents have come along, by number, and whether that is all of them.
func _given(folder: String) -> Dictionary:
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + "/given.json")) if FileAccess.file_exists(folder + "/given.json") else {}
	json = Friends._group(json)
	return {"uids": Friends._list(json.get("uids")).map(func(n: Variant) -> int: return int(Friends.number(n))), "all": is_same(json.get("all"), true)}
