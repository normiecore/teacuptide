class_name Backup
extends Node
## Keeps copies of the home in the player's own iCloud, and brings one back on a new phone. It never holds up play: with
## no signal, no iCloud or no iPhone the game is just as it was. The rules are in home_copies.gd.
##
## Off until it has been seen to work on real phones, unless the player turns it on in Settings, on the first page or under Homes.
## `shellbound/home_backup` in project.godot is what it is before they choose.

const EVERY := 600.0  ## Seconds between copies while playing. One is always made when the game is put away.
const ASK_WITHIN := 90.0  ## A question about another home comes near the start or waits for next time.
const SETTLED := 24.0 * 3600.0  ## A home played for longer than this is the player's home, whatever comes late from iCloud.
const QUIET := 20.0 * 3600.0  ## After "Decide later".
const SPARES := 10  ## Homes that were swapped out, kept on this phone. The last of each home stays, however many there are.
const PAGE := 4
const PICTURES := "home_pictures_"  ## Begins as the copies of homes do, so that one question to iCloud brings both. A home it is not.
const PICTURES_ROOM := 45000  ## Letters for one phone's pictures, as lines to draw them again from,
const PICTURES_PHONES := 3  ## and of how many phones they stay.
const FILE := "user://Teacup Tide home.json"  ## Handed to the share sheet, whose "Save to Files" keeps this name.

var game: Node
var apple: Node  ## Null where there is no iCloud.
var copies := HomeCopies.new()
var faces: HomeFaces
var bin: HomeBin  ## Recently deleted.
var deleting: DeletePages
var on := false
var told_full := false
var last_kept := 0  ## When the last copy was handed to iCloud.
var refused := false  ## The phone would not take the last one, so nothing may say that it is there.
var _kept_before := 0  ## `last_kept` before that one.
var _notes := {}
var _since := 0
var link := ""  ## What the game was opened by, if it was a link, until somebody deals with it.
var links := 0  ## How many there have been.
var _looked := false  ## What iCloud has is known. After a new install it may still be on its way.
var _ask := {}
var _asked := false
var _open_for := 0.0
var _changed := false
var _on_purpose := false  ## The player asked to start again, so there is no lost home to look for.
var _before := {}  ## The notes as they were, while there is a home here that can't be read. It may open yet, and they are its own.
var _page: Node  ## Settings > Homes, or its Backups, while it is on the screen.
var _again: Callable  ## Lays that page once more.
var _next := EVERY
var _pictures := {}  ## Key to when, for the copies of pictures that iCloud has.
var _filing := false  ## The share sheet that is open is for a home, not a postcard.


func _init(main: Node) -> void:
	game = main
	faces = HomeFaces.new(main)
	bin = HomeBin.new(main)
	add_child(bin)
	deleting = DeletePages.new(main)


func _ready() -> void:
	if apple == null:
		var side := Apple.new()
		if side.works():
			apple = side
		else:
			side.free()
	if OS.has_feature("mobile"):
		print("Our server for friends: ", "yes" if OurLink.is_on() and apple and apple.ours else "no")  # And scripts/try-in-simulator.sh and try-in-emulator.sh look for this,
	if OS.get_name() == "iOS":
		print("Link to Apple: ", "yes" if apple else "no")  # and the first of them waits for this.
	if apple:
		add_child(apple)
		apple.happened.connect(_on_apple)
		if OS.is_stdout_verbose():
			apple.ask("bells_try")
			apple.ask("new_lock", {"id": "check"})


func can() -> bool:
	return apple != null


# --- What the game tells it ---------------------------------------------------------------------------------------


## The game has opened or come back. `state` is the home as it was last left, or nothing.
func opened(state: Dictionary) -> void:
	if not can():
		return
	if game.keeper.holding and not state.is_empty():  # Back from another app, and the player hasn't answered yet.
		return
	_read_notes()
	var home := str(state.get("save_id", ""))
	if home != "" and _notes.get("home", home) != home:
		copies.not_ours()
	_before = _notes.merged(copies.to_notes(), true).duplicate(true) if game.keeper.holding else {}
	if state.is_empty() and not _on_purpose:
		copies.known.erase(copies.writer)  # Its own copies are the ones to offer.
		copies.all.clear()  # What was found for the last try is no answer to this one. _look finds it again.
		copies.began_again()
		copies.fresh = true
	elif state.is_empty():  # Once more, in case there was no room to write that down.
		copies.began_again()
	elif "water" in state.get("steps_seen", []) and float(state.last_seen_utc) - float(state.get("created_utc", 0.0)) > SETTLED:
		copies.fresh = false
	_since = HomeCopies.played_at(state) if not state.is_empty() else int(GameClock.time()) if _on_purpose else 0
	_on_purpose = false
	if game.save_file.went == SaveFile.Went.BACK:  # The last copy in iCloud may be newer than the home that could be opened here.
		copies.fell_behind()
		game.save_file.went = SaveFile.Went.WELL  # Once is enough. This is asked again each time the game comes back.
	_notes.home = home
	if home == "":  # It has no name yet.
		_notes.erase("home")
	_ask = {}
	_asked = GameClock.time() < float(_notes.get("quiet_until", 0.0))
	_open_for = 0.0
	_write_notes()
	_look(not bin.untils().is_empty())  # A copy of a home that was deleted may still have to go, also with copies off.


func saved(changed: bool) -> void:
	_changed = _changed or changed


## The home that can't be read is put aside for a new one.
func gave_up() -> void:
	if not _before.is_empty():
		_before = {}
		_write_notes()


func put_away() -> void:
	if _changed:
		_keep()
	_keep_pictures()


## Called once the old home is gone and before the new one is saved.
func began_again() -> void:
	_before = {}
	copies.began_again()
	_notes.erase("home")
	if can():
		_on_purpose = true
		_write_notes()


# --- iCloud -------------------------------------------------------------------------------------------------------


func _look(even_if_off := false) -> void:
	if on or even_if_off:
		apple.ask("all_kept", {"starts": HomeCopies.STARTS})


func _on_apple(event: Dictionary) -> void:
	match event.get("e"):
		"opened":
			link = str(event.get("url", ""))
			links += 1
			print("Opened by a link")  # scripts/try-in-simulator.sh waits for this.
		"all_kept":
			_looked = true
			copies.found(event.all)
			_forget_deleted()
			_found_pictures(event.all)
			if copies.is_behind(last_kept):
				copies.fell_behind()
				_write_notes()
			if on:
				_think()
			if is_instance_valid(_page) and _page == game.hud._sheet:
				_again.call()
		"keeping":
			if str(event.get("key", "")).begins_with(PICTURES):
				game.pictures.changed = game.pictures.changed or not Friends.yes(event.get("ok"))
			else:
				_was_kept(Friends.yes(event.get("ok")))
		"shared", "share_failed":
			if _filing:
				_filing = false
				_filed(event.e == "shared" and event.get("done", false))
		"file":
			_from_file(event)
		"bells_code":
			if OS.is_stdout_verbose():
				print("Code from Apple: ", "yes" if event.get("code") == "try".to_utf8_buffer().hex_encode() else "no")  # And for this.
		"crafted":
			if event.get("id") == "check":
				print("Lock from Apple: ", "yes" if Friends.yes(event.get("ok")) and event.get("shut") is String else "no")  # And for this.
		"kept_changed":
			if event.why == "full":
				told_full = true
			else:
				_look()


## Copies of homes that were deleted go from iCloud too, as soon as they are seen there. What was played on since, on another
## phone, stays.
func _forget_deleted() -> void:
	var untils := bin.untils()
	for key: String in copies.all.keys() if not untils.is_empty() else []:
		if HomeBin.hides(untils, copies.all[key]):
			apple.ask("forget", {"key": key})
			copies.all.erase(key)


## A copy worth asking about is remembered, so that closing the game without answering doesn't lose the question.
func _think() -> void:
	var ask := copies.to_ask(_since)
	var more := copies.wait_for_update(_since)
	if not ask.is_empty() and copies.waiting.get(ask.writer) != ask.at:
		copies.waiting[ask.writer] = ask.at
		more = true
	if more:
		_write_notes()
	_ask = {} if _asked else ask


func _keep() -> void:
	if not on or not can() or not _looked or game.mode == game.Mode.LOADING or not game.sim.seen("water"):
		return
	if copies.is_missing():
		copies.went_missing()
	var copy := copies.wrap(Rooms.whole(game.sim), _this_phone())
	var text := JSON.stringify(copy)
	var remove: Variant = copies.to_remove(copy, text.length())
	told_full = remove == null
	if told_full:
		return
	for key: String in remove:
		apple.ask("forget", {"key": key})
		copies.all.erase(key)
	var key := HomeCopies.key_of(copy)
	if not apple.ask("keep", {"key": key, "text": text}):
		return
	copy.size = text.length()
	copies.all[key] = copy
	_kept_before = last_kept
	last_kept = copy.at
	copies.known[copy.writer] = copies.newest()[copy.writer].at  # Later than this one if the clock was ahead for a while.
	_changed = false
	_next = EVERY
	_notes.home = copy.home
	_write_notes()


## The pictures of this phone, each as a line from which it can be drawn again (play/drawn_again.gd). They are no part of a home:
## one copy for each phone, written over whenever there is a new picture.
func _keep_pictures() -> void:
	if not on or not can() or not _looked or not game.pictures.changed or game.mode == game.Mode.LOADING:
		return
	if not _notes.has("pictures"):
		_notes.pictures = HomeCopies.new_name()
		_write_notes()
	var key: String = PICTURES + str(_notes.pictures)
	var text: String = game.pictures.as_lines(PICTURES_ROOM)
	if text == "":
		game.pictures.changed = false
		if _pictures.erase(key):
			apple.ask("forget", {"key": key})
		return
	var at := int(GameClock.time())
	if not apple.ask("keep", {"key": key, "text": "%d|%s" % [at, text]}):
		return
	game.pictures.changed = false
	_pictures[key] = at
	var old := _pictures.keys()
	old.sort_custom(func(a: String, b: String) -> bool: return _pictures[a] > _pictures[b])
	for k: String in old.slice(PICTURES_PHONES):
		if k != key:
			apple.ask("forget", {"key": k})
			_pictures.erase(k)


## Those this phone never had come in as lines, and are drawn when somebody looks at them.
func _found_pictures(texts: Dictionary) -> void:
	_pictures.clear()
	for key: String in texts:
		if key.begins_with(PICTURES):
			_pictures[key] = str(texts[key]).get_slice("|", 0).to_int()
			if on:
				game.pictures.bring_lines(str(texts[key]).get_slice("|", 1))
	if on and not _pictures.has(PICTURES + str(_notes.get("pictures", ""))) and not game.pictures.all().is_empty():
		game.pictures.changed = true  # Copies have just been turned on, or what was kept is gone.


## The phone's answer to a copy. One that it refused is tried again with the next change, and until then Settings says so.
func _was_kept(well: bool) -> void:
	var before := refused
	refused = not well
	if refused:
		last_kept = _kept_before
		_changed = true
		_write_notes()
	if refused != before and is_instance_valid(_page) and _page == game.hud._sheet:
		_again.call()


func _process(dt: float) -> void:
	if not on or not can():
		return
	if game.shore == null and not game.hud.is_open():  # Back on a beach or at a page, the question can still come once they are home.
		_open_for += dt
	_next -= dt
	if _next <= 0.0:
		_next = EVERY
		if _changed:
			_keep()
		_keep_pictures()
	if not _ask.is_empty() and not _asked and (copies.fresh or _open_for < ASK_WITHIN) and _is_calm():
		_asked = true
		_ask_about(_ask)


## Nothing else is being said, carried, made or watched.
func _is_calm() -> bool:
	if not game.hud.may_ask() or game.hud.cloth.open or game.cover.visible:
		return false
	if game.mode == game.Mode.WAKING:
		return not game._watered
	return game.mode == game.Mode.HOME and game.travel.untouched > 1.2 and not game.hands.busy() and not game.chores.busy() \
			and not game.crab_is_moving() and game._close_for <= 0.0


# --- Asking -------------------------------------------------------------------------------------------------------


func _ask_about(copy: Dictionary) -> void:
	faces.take()  # Either answer may leave the home that is here.
	var words: Dictionary = game.words.backup
	var name := _name_of(copy)
	if copies.fresh:
		game.hud.open_choice(words.welcome_back % [name, _when(copy.at), copy.things], [
			[words.open_that % name, take.bind(copy)], [words.start_new, _stay.bind(copy)], [words.later, _later]])
	elif copy.get("home") == game.sim.state.get("save_id"):
		game.hud.open_choice(words.same % [name, _phrase(copy.on), _when(copy.at), copy.things, _when(_since)], [
			[words.from_there % copy.on, take.bind(copy)], [words.keep_this, _stay.bind(copy)], [words.later, _later]])
	else:
		game.hud.open_choice(words.which % [name, _phrase(copy.on), _when(copy.at), copy.things, _when(_since)], [
			[words.open_that % name, take.bind(copy)], [words.keep_this, _stay.bind(copy)], [words.later, _later]])


func _later() -> void:
	_asked = true
	_notes.quiet_until = GameClock.time() + QUIET
	_write_notes()
	game.hud.close()


func _stay(copy: Dictionary) -> void:
	_asked = true
	copies.stayed(copy)
	_write_notes()
	game.hud.close()
	game.hud.say(game.words.backup.stayed)


## Keeps the home that is open now with the others in Settings > Homes, before another takes its place.
func put_by() -> bool:
	if copies.writer == "":  # Without iCloud nobody has needed a name yet.
		copies.writer = HomeCopies.new_name()
	return not game.sim.seen("water") or _put_by(copies.wrap(Rooms.whole(game.sim), _this_phone()))


## The home that is open is about to be left for a new one, so iCloud gets it as it is now and not as it was up to ten minutes ago.
func keep_last() -> void:
	_keep()


## Opens a copy in place of the home that is here, which is put by first. If anything goes wrong, nothing changes, and it says so.
func take(copy: Dictionary) -> bool:
	var state := HomeCopies.open(copy)
	game.hud.close()
	if state.is_empty():
		copies.is_broken(copy)
		_write_notes()
		game.hud.say(game.words.backup.broken)
		return false
	game.save()
	if not put_by():
		game.hud.say(game.words.backup.no_room)
		return false
	if game.sim.seen("water"):
		_keep()
	_keep_wishes(state)
	PlayerId.lend(game.sim.state, state)
	_bring_friends(state)
	var reported := Friends.reported(game.sim)
	var was := copies.to_notes().duplicate(true)
	var before := _before
	_before = {}
	var home: Variant = _notes.get("home")
	copies.opened(copy)
	_notes.home = str(state.get("save_id", ""))
	if not _write_notes() or not game.save_file.write(state):
		_before = before
		copies.from_notes(was)
		_notes.home = home
		if home == null:
			_notes.erase("home")
		_write_notes()
		game.hud.say(game.words.backup.no_room)
		return false
	game.swap_home(float(state.get("test_skip_seconds", 0.0)))
	Friends.hide_too(game.sim, reported)
	_asked = true
	game.hud.say(game.words.backup.opened % _name_of(copy), 6.0)
	return true


## Friends are the player's, so they come along to the home about to be opened, as they are now. One that has other friends
## than this home, from before they came along, keeps its own: as they are in whichever home with them was left last.
func _bring_friends(state: Dictionary) -> void:
	var here: Dictionary = game.sim.state
	if state.get("save_id") == here.get("save_id") or not PlayerId.is_one(here, state):
		return
	var now := GameClock.time()
	Mend.home(state, game.content, now + float(state.get("test_skip_seconds", 0.0)))
	var later := {}
	if not Along.is_shared(here, state):
		for copy: Dictionary in spares():
			var other := HomeCopies.open(copy)
			if not other.is_empty() and PlayerId.is_one(other, state) and Along.is_shared(other, state) and Along.played(other) > Along.played(state if later.is_empty() else later):
				Mend.home(other, game.content, now + float(other.get("test_skip_seconds", 0.0)))
				later = other
	Along.hand_on(here, state, game.content, later)


## What was chosen in Settings on this phone still holds in the home about to be opened.
func _keep_wishes(state: Dictionary) -> void:
	var chosen: Dictionary = game.sim.state.get("options", {})
	if not chosen.is_empty():
		state.options = (state.options if state.get("options") is Dictionary else {}).merged(chosen, true)


# --- Homes that were swapped out ----------------------------------------------------------------------------------


func _put_by(copy: Dictionary) -> bool:
	var folder := _spare_folder()
	DirAccess.make_dir_recursive_absolute(folder)
	var path := spare_file(copy)
	var text := JSON.stringify(copy)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	if FileAccess.get_file_as_string(path) != text:
		DirAccess.remove_absolute(path)
		return false
	_thin_spares(folder)
	return true


func spare_file(copy: Dictionary) -> String:
	return "%s/%d_%s.json" % [_spare_folder(), copy.at, copy.writer]


## Going back and forth between two homes must not push out a third that was put by long ago, nor one that somebody left for
## an earlier day of the same home. So only what another one here was carried on from may go.
func _thin_spares(folder: String) -> void:
	var there := Array(DirAccess.get_files_at(folder))
	if there.size() <= SPARES:
		return
	# Only the time before the underscore: to_int() on the whole name would run the digits after it on to the end.
	there.sort_custom(func(a: String, b: String) -> bool: return a.get_slice("_", 0).to_int() > b.get_slice("_", 0).to_int())
	var all := {}
	for file: String in there:
		var copy := HomeCopies.read(FileAccess.get_file_as_string(folder + "/" + file))
		all[file] = copy if not copy.is_empty() else {"writer": "", "at": file.get_slice("_", 0).to_int(), "came_from": []}  # What can't be read counts as one home.
	var spare := there.filter(func(file: String) -> bool:
		return all.values().any(func(c: Dictionary) -> bool: return HomeCopies.goes_on(c, all[file])))
	for i in mini(there.size() - SPARES, spare.size()):
		DirAccess.remove_absolute(folder + "/" + spare.pop_back())


func spares() -> Array:
	var out := []
	for file in DirAccess.get_files_at(_spare_folder()) if DirAccess.dir_exists_absolute(_spare_folder()) else PackedStringArray():
		var copy := HomeCopies.read(FileAccess.get_file_as_string(_spare_folder() + "/" + file))
		if not copy.is_empty():
			copy.file = _spare_folder() + "/" + file
			out.append(copy)
	return out


## Older days of the homes on this phone, which the save file keeps.
func _older() -> Array:
	var out := []
	for file: String in game.save_file.kept():
		var state := SaveFile.decode(FileAccess.get_file_as_string(file))
		if not state.is_empty():
			var copy := copies.wrap(state, _this_phone())
			# The name and the past here are not this one's. For an older day of this home, nothing says how far it had been
			# played, so the home as it is now is never taken to be in it.
			var same: bool = copy.home == str(game.sim.state.get("save_id"))
			copy.merge({"writer": HomeCopies.new_name(), "came_from": copies.came_from + [copies.writer] if same else [],
				"came_at": copies.came_at.merged({copies.writer: 0}, true) if same else {}}, true)
			out.append(copy)
	return out


func _spare_folder() -> String:
	return game.save_file.path.get_basename() + "_spares"


# --- Settings > Homes ---------------------------------------------------------------------------------------------


## Each home once, whatever days there are of it, with the one that is open at the top and room for a new one at the bottom.
func open_page(look := true) -> void:
	var words: Dictionary = game.words.backup
	var others := by_home().filter(func(days: Array) -> bool: return not _is_here(days[0]))
	var dates := _dates(others.map(func(days: Array) -> int: return days[0].at))
	game.hud.open_homes(words.homes, "", func(fold: HomesFold) -> void:
		fold.add_here(_title(_this()), words.here, faces.of(str(game.sim.state.get("save_id", ""))), open_days.bind("", 0))
		for i: int in others.size():
			var copy: Dictionary = others[i][0]
			fold.add_home(_title(copy), words.last_played % dates[i], faces.of(str(copy.get("home", ""))), _confirm.bind(copy, open_page.bind(false)))
		fold.add_empty(words.create, words.others_stay if not others.is_empty() else words.this_stays, ask_new),
		([[[words.recent, deleting.open_recent]]] if not bin.all().is_empty() else []) + [[[words.backups, open_backups], [words.back, game.open_settings]]])
	_shown(open_page.bind(false), look)
	if look and await faces.take() and is_instance_valid(_page) and _page == game.hud._sheet and _page is HomesFold:
		(_page as HomesFold).show_here(faces.of(str(game.sim.state.get("save_id", ""))))


## `again` lays the page that is open now once more, when iCloud has said what is there.
func _shown(again: Callable, look := false) -> void:
	_page = game.hud._sheet
	_again = again
	if look and can():
		_look(true)


## As much of a copy of the home that is open as it takes to name it.
func _this() -> Dictionary:
	return {"crab": str(game.sim.state.crab.get("name", "")), "begun": int(game.sim.state.get("created_utc", 0.0))}


func _here() -> String:
	return _title(_this(), false)


## What a home is called: after its crab, or after the day it was begun, so that two without a name can be told apart. `first`
## is whether it begins a line.
func _title(copy: Dictionary, first := true) -> String:
	var words: Dictionary = game.words.backup
	if copy.crab != "":
		return words.home_of % copy.crab
	if not copy.has("begun"):  # Made by a build that didn't write it down.
		copy.begun = int(HomeCopies.open(copy).get("created_utc", 0.0))
	var out: String = words.nameless_from % _date(int(copy.begun)) if int(copy.begun) > 0 else words.nameless
	return out.left(1).to_upper() + out.substr(1) if first else out


func _is_here(copy: Dictionary) -> bool:
	return copy.get("home", "") == game.sim.state.get("save_id")


## The question before a new home, with the one that stays.
func ask_new() -> void:
	var words: Dictionary = game.words.backup
	var note: String = words.new_note
	if can() and (not on or refused or told_full):
		note += " " + (words.only_here if not on else words.refused if refused else words.full)
	game.hud.open_homes(words.new_sure, note, func(fold: HomesFold) -> void:
		fold.add_here(_title(_this()), words.stays_here, faces.of(str(game.sim.state.get("save_id", ""))), Callable()),
		[[[words.create, game.start_again]], [[words.back, open_page.bind(false)]]])


func open_backups(look := true) -> void:
	var words: Dictionary = game.words.backup
	var rows := []
	var note := ""
	if can():
		rows.append(["cloud", words.to_cloud, in_short(), on, func() -> void:
			switch()
			open_backups()])
		note = words.off if not on else words.refused if refused else words.full if told_full else words.get("keeps", "")
		if ProjectSettings.get_setting("shellbound/test_version", false):  # So that iCloud can be tried on one phone with nothing to lose.
			note = (note + " " + words.files_care).strip_edges()  # The file has this home's keys in it, and those friends gave.
			rows.append(["down", words.to_files, words.to_files_note % _here(), false, save_to_files])
			rows.append(["home", words.from_files, words.stays % _title(_this()), false, open_from_files])
	else:
		note = words.no_cloud
	var under := []
	if can() and not on and not (copies.all.is_empty() and _pictures.is_empty()):
		under.append([[words.delete, _ask_delete]])
	under.append([[words.back, open_page.bind(false)]])
	game.hud.open_rows(words.backups, note, rows, under)
	_shown(open_backups.bind(false), look)


## What the switch on the first page of Settings says, beginning with "on" or "off".
func in_short() -> String:
	var words: Dictionary = game.words.backup.short
	if not on:
		return words.off
	return words.refused if refused else words.full if told_full else (words.kept % _when(last_kept) if last_kept else words.not_yet)


func switch() -> void:
	on = not on
	_notes.on = on
	_changed = true
	_write_notes()
	if on:
		game.nipper._small_news.erase(game.words.nipper.home_copies)  # He was going to say how, and a touch there would now switch it off.
		_notes.quiet_until = 0
		_looked = false
		_asked = false
		_open_for = 0.0
		_look()


## Every home that could be opened, newest first. The one that is open now is left out.
func homes() -> Array:
	var out := {}
	for copy: Dictionary in copies.all.values() + spares():
		if copy.writer != copies.writer or copy.at < (copies.newest().get(copies.writer, copy) as Dictionary).at:
			out["%s %d" % [copy.writer, copy.at]] = copy
	var now := HomeCopies.played_at(game.sim.state)
	for copy: Dictionary in _older():
		if (copy.home != game.sim.state.get("save_id") or now - copy.at > 60) and not out.values().any(func(c: Dictionary) -> bool: return c.home == copy.home and c.at == copy.at):
			out[out.size()] = copy
	var untils := bin.untils()
	var list := out.values().filter(func(c: Dictionary) -> bool: return not HomeBin.hides(untils, c))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at)
	return list


## The same homes, but all the days of one home together, newest first.
func by_home() -> Array:
	var out := {}
	for copy: Dictionary in homes():
		(out.get_or_add(_id_of(copy), []) as Array).append(copy)
	# The first is the one that opens. After a clock that was ahead, the latest date is not where the home was last left.
	for days: Array in out.values():
		var last := {}
		for copy: Dictionary in days:
			last[copy] = [int(not days.any(func(c: Dictionary) -> bool: return HomeCopies.goes_on(c, copy))), int(copy.at <= GameClock.time() + 60.0), copy.at]
		days.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return last[a] > last[b])
	return out.values()


func _id_of(copy: Dictionary) -> String:
	return str(copy.get("home", "")) if copy.get("home") else str(copy.get("writer", ""))


## Every day there is of one home. "" is the home that is open.
func open_days(home: String, from: int) -> void:
	var words: Dictionary = game.words.backup
	var days := homes().filter(func(c: Dictionary) -> bool: return _is_here(c) if home == "" else _id_of(c) == home)
	var rows := []
	var dates := _dates(days.map(func(c: Dictionary) -> int: return c.at))
	for i in range(from, mini(from + PAGE, days.size())):
		var copy: Dictionary = days[i]
		rows.append(["home", dates[i], words.day_note % [copy.things, _phrase(copy.on)], false, _confirm.bind(copy, open_days.bind(home, from))])
	var under := []
	if days.size() > from + PAGE:
		under.append([[words.more, open_days.bind(home, from + PAGE)]])
	var before := open_page.bind(false)
	if from > 0:
		before = open_days.bind(home, maxi(0, from - PAGE))
	elif home != "" and not days.is_empty():
		before = _confirm.bind(days[0], open_page.bind(false))
	if home == "" and from == 0 and game.sim.seen("water"):
		under.append([[words.delete_home, deleting.ask.bind({})], [words.back, before]])
	else:
		under.append([[words.back, before]])
	var title := _title(_this() if home == "" or days.is_empty() else days[0])
	game.hud.open_rows(title, words.no_days if days.is_empty() else words.days, rows, under)


## The question before a home, or an earlier day of one, takes the place of the one that is open. `back` is the page before.
func _confirm(copy: Dictionary, back: Callable) -> void:
	var words: Dictionary = game.words.backup
	if not HomeCopies.can_open(copy):
		game.hud.open_rows(_title(copy), words.too_new, [], [[[words.back, back]]])
		return
	var name := _title(copy, false)
	var says: String = words.as_it_was % [_date(copy.at), _phrase(copy.on), copy.things]
	if _is_here(copy):
		game.hud.open_rows(words.go_back_sure % _date(copy.at), says + " " + words.now_kept, [], [[[words.go_back % _date(copy.at), take.bind(copy)]], [[words.back, back]]])
		return
	var under := [[words.back, back]]
	if by_home().any(func(days: Array) -> bool: return days.size() > 1 and days[0] == copy):
		under.push_front([words.earlier, open_days.bind(_id_of(copy), 0)])
	game.hud.open_rows(words.go_sure % name, says + " " + words.stays_so % _title(_this()), [], [[[words.go % name, take.bind(copy)]], [[words.delete_home, deleting.ask.bind(copy)]], under])


func _ask_delete() -> void:
	var words: Dictionary = game.words.backup
	game.hud.open_choice(words.delete_sure, [[words.delete_yes, func() -> void:
		for key: String in copies.all:
			apple.ask("forget", {"key": key})
		copies.all.clear()
		for key: String in _pictures:
			apple.ask("forget", {"key": key})
		_pictures.clear()
		last_kept = 0
		_write_notes()
		open_backups()], [words.back, open_backups]])


# --- A copy in the Files app, for testers ---------------------------------------------------------------------------
# It outlives the game being taken off the phone, so iCloud can be tried on one phone with nothing to lose.


func save_to_files() -> void:
	game.save()
	if copies.writer == "":
		copies.writer = HomeCopies.new_name()
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(copies.wrap(Rooms.whole(game.sim), _this_phone())))
		file.close()
	var copy := HomeCopies.read(FileAccess.get_file_as_string(FILE))
	_filing = not copy.is_empty() and not HomeCopies.open(copy).is_empty() \
			and apple.ask("share", {"image": ProjectSettings.globalize_path(FILE)})
	if not _filing:
		_filed(false)


## A page over the game was opened at home, and a friend let the player in before it was closed.
func _is_out() -> bool:
	return game.together.away.on() or game.together._turning


func _filed(done: bool) -> void:
	if _is_out():
		return
	var words: Dictionary = game.words.backup
	if done:
		game.hud.open_choice(words.filed, [[words.check_file, open_from_files], [words.back, open_backups.bind(false)]])
	else:
		game.hud.open_choice(words.not_filed, [[words.back, open_backups.bind(false)]])


func open_from_files() -> void:
	apple.ask("open_file")


func _from_file(event: Dictionary) -> void:
	if _is_out():
		return
	var words: Dictionary = game.words.backup
	var back := [words.back, open_backups.bind(false)]
	if not event.get("chosen", false):
		open_backups(false)
		return
	var copy := HomeCopies.read(str(event.get("text", "")))
	if copy.is_empty():
		game.hud.open_choice(words.not_a_home, [back])
	elif not HomeCopies.can_open(copy):
		game.hud.open_choice(words.too_new, [back])
	elif HomeCopies.open(copy).is_empty():
		game.hud.open_choice(words.broken, [back])
	else:
		game.hud.open_choice(words.file_opens % [_name_of(copy), _when(copy.at), copy.things, _title(_this())], [[words.go % _title(copy, false), take.bind(copy)], back])


# --- Words --------------------------------------------------------------------------------------------------------


static func _this_phone() -> String:
	if OS.has_feature("android"):
		return "Android phone"
	return "iPad" if OS.get_model_name().begins_with("iPad") else "iPhone"


static func _phrase(on_what: String) -> String:
	return "on an " + (on_what if on_what in ["iPad", "iPhone", "Android phone"] else "iPhone")


func _name_of(copy: Dictionary) -> String:
	return copy.crab if copy.crab != "" else game.words.backup.unnamed


## Plain dates for a list, with the time as well for those that share a day.
static func _dates(all: Array) -> Array:
	var days := all.map(_date)
	return range(all.size()).map(func(i: int) -> String:
		if days.count(days[i]) == 1:
			return days[i]
		var t := Time.get_datetime_dict_from_unix_time(int(all[i]) + int(GameClock.zone()))
		return "%s, %d:%02d" % [days[i], t.hour, t.minute])


func _when(at: int) -> String:
	var zone := int(GameClock.zone())
	var then := at + zone
	var today := floori((GameClock.time() + zone) / 86400.0)
	var ago := today - floori(then / 86400.0)
	var t := Time.get_datetime_dict_from_unix_time(then)
	var hour := "%d:%02d" % [t.hour, t.minute]
	if ago <= 0:
		return "today at " + hour
	if ago == 1:
		return "yesterday at " + hour
	if ago < 7:
		return "%s at %s" % [["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][t.weekday], hour]
	return _date(at)


## The day alone, such as "20 December".
static func _date(at: int) -> String:
	var t := Time.get_datetime_dict_from_unix_time(at + int(GameClock.zone()))
	return "%d %s" % [t.day, ["", "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][t.month]]


# --- Notes, kept beside the save and never copied anywhere --------------------------------------------------------


func _notes_path() -> String:
	return game.save_file.path.get_basename() + "_backup.json"


func _read_notes() -> void:
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(_notes_path())) if FileAccess.file_exists(_notes_path()) else {}
	_notes = json if json is Dictionary else {}
	copies.from_notes(_notes)
	on = _notes.get("on", ProjectSettings.get_setting("shellbound/home_backup", false))
	last_kept = int(_notes.get("last_kept", 0))
	# A phone set up from another's backup has the same notes. Apple's ID for the phone tells them apart; it stays here.
	var phone := OS.get_unique_id()
	if _notes.get("phone", phone) != phone:
		copies.moved_phone()
		_notes.erase("pictures")
	_notes.phone = phone


## Whether they are safely on the phone. If not, the ones from before still are.
func _write_notes() -> bool:
	_notes.merge(copies.to_notes(), true)
	_notes.last_kept = last_kept
	var fresh := _notes_path() + ".new"
	if SaveFile.put_down(JSON.stringify(_notes if _before.is_empty() else _before), fresh):
		return DirAccess.rename_absolute(fresh, _notes_path()) == OK
	DirAccess.remove_absolute(fresh)
	return false
