extends SceneTree
## Copies of a home in iCloud: the rules, then the real game on pretend phones that share a pretend iCloud.
##   godot --headless --path game -s res://tests/backup_test.gd
## Add `-- FOLDER` (and a real display) for pictures.

const DAY := 86400

var failures := PackedStringArray()
var pictures := ""
var cloud := {}  ## What iCloud holds, for every phone.
var before := FileAccess.get_file_as_string("res://tests/home_20261222.json")
var folder := "user://backup_test_%d" % OS.get_process_id()


## One phone's side of iCloud. `line` is whether it has signal; what it writes waits until it does.
class Pretend extends Node:
	signal happened(event: Dictionary)
	var cloud: Dictionary
	var line := true
	var takes := true  ## Whether the phone passes on what it is given.
	var mine := {}  ## What this phone believes is in iCloud.
	var unsent := {}
	var asked := []
	var file := ""  ## What was last sent to the Files app.
	var _later := []

	func ask(what: String, with := {}) -> bool:
		asked.append(what)
		match what:
			"keep" when not takes:
				_later.append({"e": "keeping", "key": with.key, "ok": false})
			"keep":
				mine[with.key] = with.text
				unsent[with.key] = with.text
				_later.append({"e": "keeping", "key": with.key, "ok": true})
			"forget":
				mine.erase(with.key)
				unsent[with.key] = null
			"share":
				file = FileAccess.get_file_as_string(with.image) if with.has("image") else ""
				_later.append({"e": "shared", "done": true, "to": "files"})
			"open_file":
				_later.append({"e": "file", "chosen": true, "found": true, "text": file})
			"all_kept":
				_later.append({"e": "all_kept", "ok": true, "all": mine.duplicate()})
		sync()
		return true

	func sync() -> void:
		if not line:
			return
		for key: String in unsent:
			if unsent[key] == null:
				cloud.erase(key)
			else:
				cloud[key] = unsent[key]
		unsent.clear()
		if mine != cloud:
			mine = cloud.duplicate()
			_later.append({"e": "kept_changed", "why": "changed", "keys": []})

	func _process(_dt: float) -> void:
		var now := _later
		_later = []
		for e: Dictionary in now:
			happened.emit(e)


func check(good: bool, what: String) -> void:
	print(("ok      " if good else "FAILED  ") + what)
	if not good:
		failures.append(what)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	await process_frame
	root.size = Vector2i(390, 844)
	rules()
	Engine.time_scale = 1.0 if pictures else 6.0
	await phones()
	_sweep(folder)
	for f in failures:
		printerr("FAILED: " + f)
	print("Backup test passed" if failures.is_empty() else "Backup test failed")
	quit(0 if failures.is_empty() else 1)


# --- The rules ----------------------------------------------------------------------------------------------------


func _home(at: int, crab := "Pebble") -> Dictionary:
	var state := SaveFile.decode(before)
	state.last_seen_utc = float(at)
	state.test_skip_seconds = 0
	state.crab.name = crab
	return state


func _put(shelf: Dictionary, from: HomeCopies, at: int, crab := "Pebble") -> Dictionary:
	from.found(shelf)
	var copy := from.wrap(_home(at, crab), "iPhone")
	var text := JSON.stringify(copy)
	for key: String in from.to_remove(copy, text.length()):
		shelf.erase(key)
	shelf[HomeCopies.key_of(copy)] = text
	from.found(shelf)
	return copy


func _copies() -> HomeCopies:
	var c := HomeCopies.new()
	c.from_notes({})
	return c


func rules() -> void:
	var t := 1766448000  # Midnight UTC, so "+ 3600" stays in the day.
	var shelf := {}
	var a := _copies()
	var copy := _put(shelf, a, t)
	var back := HomeCopies.read(shelf.values()[0])
	check(SaveFile.encode(HomeCopies.open(back)) == SaveFile.encode(_home(t)), "a home comes back from a copy exactly")
	check(shelf.keys()[0].length() < 64, "keys are shorter than Apple's 64")
	check(HomeCopies.read(shelf.values()[0].left(500)).is_empty() and HomeCopies.read("[]").is_empty(), "half a copy is no copy")
	var hurt := back.duplicate()
	hurt.save = hurt.save.left(300)
	check(HomeCopies.open(hurt).is_empty(), "a damaged home does not open")
	hurt = back.duplicate()
	hurt.save_version = 99
	check(HomeCopies.open(hurt).is_empty(), "a home from a newer game is left alone")
	for i in range(1, 12):
		_put(shelf, a, t + i * DAY)
		_put(shelf, a, t + i * DAY + 3600)
	check(shelf.size() == 7, "seven days are kept, one copy each: %d" % shelf.size())
	check(a.newest()[a.writer].at == t + 11 * DAY + 3600, "the last of a day is the one kept")
	check(a.to_ask(t).is_empty(), "a phone is not asked about its own home")

	var b := _copies()
	b.found(shelf)
	check(b.to_ask(t + 20 * DAY).is_empty(), "an older home elsewhere is not asked about")
	check(b.to_ask(t + 5 * DAY).writer == a.writer, "a newer one is")
	b.fresh = true
	check(b.to_ask(t + 20 * DAY).writer == a.writer, "and so is an older one, on a phone that had none")
	b.stayed(b.to_ask(t))
	check(b.to_ask(0).is_empty() and shelf.size() == 7, "a no is remembered and removes nothing")
	_put(shelf, a, t + 30 * DAY)
	b.found(shelf)
	check(b.to_ask(0).is_empty(), "even when the other phone plays on")

	b = _copies()
	b.found(shelf)
	b.opened(b.to_ask(0))
	check(b.to_ask(0).is_empty(), "nothing more to ask after a yes")
	_put(shelf, b, t + 31 * DAY)
	a.found(shelf)
	check(a.to_ask(t + 30 * DAY).writer == b.writer, "the first phone hears that it was carried on")
	_put(shelf, a, t + 31 * DAY + 60)
	b.found(shelf)
	check(b.to_ask(t + 31 * DAY).writer == a.writer, "and playing the first on is noticed too")
	_put(shelf, b, t + 31 * DAY + 120)
	check(a.writer in b.newest() and b.newest()[a.writer].at == t + 31 * DAY + 60, "the newest from another phone is never removed the same week")

	# Going back a few days, then playing on.
	shelf = {}
	var c := _copies()
	for i in 4:
		_put(shelf, c, t + i * DAY)
	var last: String = c.newest()[c.writer].save
	var was := c.writer
	c.opened(c.all.values()[0])
	_put(shelf, c, t + 3 * DAY + 60)
	check(c.newest()[was].save == last, "going back to an old day never replaces the newest")
	check(c.to_ask(0).is_empty(), "nor is it asked about")

	# Full.
	var many := {}
	for i in 30:
		var other := _copies()
		var big := other.wrap(_home(t - i * DAY), "iPhone")
		big.save = big.save.rpad(40000, "x")
		many[HomeCopies.key_of(big)] = JSON.stringify(big)
	var d := _copies()
	d.found(many)
	check(d.to_remove(d.wrap(_home(t), "iPhone"), 40000) == null, "with no room, nothing of anyone's is removed")
	var kept := HomeCopies.new()
	kept.from_notes(JSON.parse_string(JSON.stringify(b.to_notes())))
	kept.found(shelf)
	check(kept.writer == b.writer and kept.known.size() == b.known.size(), "notes come back the same")
	check(copy.at == t, "times are whole seconds")

	# A home from a newer game waits until this phone has it too, whatever else is answered meanwhile.
	shelf = {}
	var e := _copies()
	var newer := _copies().wrap(_home(t + 100), "iPad")
	newer.save_version = 99
	shelf[HomeCopies.key_of(newer)] = JSON.stringify(newer)
	e.found(shelf)
	check(e.to_ask(t).is_empty() and e.wait_for_update(t) and not e.wait_for_update(t), "a home from a newer game is noted once and not asked about")
	e.stayed(_put(shelf, _copies(), t + 50))
	newer.save_version = 1
	shelf[HomeCopies.key_of(newer)] = JSON.stringify(newer)
	e.found(shelf)
	check(e.to_ask(t + DAY).get("writer") == newer.writer, "after the update it is")
	e.began_again()
	check(e.to_ask(0).is_empty(), "and not once the player starts again")

	# A copy that iCloud doesn't show yet.
	shelf = {}
	var g := _copies()
	_put(shelf, g, t)
	check(not g.is_missing(), "a copy that is there is not missing")
	g.known[g.writer] = t
	var own := g.writer
	g.found({})
	check(g.is_missing(), "one that isn't shown is")
	g.went_missing()
	g.found(shelf)
	check(g.to_ask(t + DAY).is_empty() and g.to_ask(0).is_empty(), "when it comes as this phone left it, nothing is asked")
	var ahead := HomeCopies.new()
	ahead.from_notes({"writer": own})
	_put(shelf, ahead, t + 3600)
	g.found({})
	g.stayed(newer)
	g.found(shelf)
	check(g.to_ask(t + DAY).get("writer") == own, "when it is newer it is asked about, however late")
	for i in 60:
		g.known[g.writer] = t
		g.found({})
		g.went_missing()
	check(g.waiting.size() <= HomeCopies.TOP + 1 and g.known.size() <= HomeCopies.TOP + 2, "what is remembered of such copies stays short")


# --- The real game ------------------------------------------------------------------------------------------------


func phones() -> void:
	# A home from the first test version, on a phone where nobody has turned copies on.
	DirAccess.make_dir_recursive_absolute(folder)
	var start := SaveFile.decode(before)
	start.steps_seen.append("nipper")  # Or he would turn up to say hello in the middle of this.
	_file("one", SaveFile.encode(start))
	var one := await _open("one")
	await _wait(2.0)
	one.save()
	one.backup.put_away()
	var stays := ["phone", "bells_look"]  # Both only ask the iPhone about itself, and send nothing.
	check(cloud.is_empty() and one.backup.apple.asked.all(func(what: String) -> bool: return what in stays), "nothing is sent until the player turns it on")
	var home_id: String = one.sim.state.save_id
	one.open_settings()
	await _press(one, "More")
	await _press(one, "Homes")
	await _press(one, "Backups")
	await _picture("off")
	await _press(one, "Back")
	await _press(one, "Back")
	await _press(one, "Back")  # Homes is behind More, so that is where it goes first.
	await _press(one, "Save to iCloud: off")
	check(one.backup.on and one.hud._sheet is SettingsFold, "one touch on the first page of Settings turns it on")
	await _press(one, "Save to iCloud: on")
	check(not one.backup.on, "and another turns it off")
	await _press(one, "Save to iCloud: off")
	await _picture("settings")
	Friends.switched_on = false
	Visits.switched_on = false
	one.open_settings()
	await _wait(0.2)
	check(not _buttons(one).any(func(b: Button) -> bool: return b.text == "Play with friends"), "nobody is asked to play with friends while that is switched off")
	Friends.switched_on = true
	one.open_settings()
	await _press(one, "Play with friends")
	check(one.hud.is_open() and not one.hud._sheet is SettingsFold, "with it on, Settings leads to the page for friends")
	Friends.switched_on = null
	Visits.switched_on = null
	await _wait(0.3)
	one.hud.close()
	await _put_away(one)
	check(cloud.size() == 1, "then one copy is made")
	await _put_away(one)
	check(one.backup.apple.asked.count("keep") == 1, "and not again when nothing has changed")
	one.sim.state.crab.name = "Pebble"
	one.sim.dirty = true
	await _put_away(one)
	check(cloud.size() == 1 and cloud.values()[0].contains("Pebble"), "a change replaces today's copy")
	var said: String = one.backup.in_short()
	one.backup.apple.takes = false
	one.sim.dirty = true
	await _put_away(one)
	check(one.backup.in_short() == one.words.backup.short.refused and cloud.size() == 1, "one that the phone won't pass on is not said to be there: " + one.backup.in_short())
	one.backup.apple.takes = true
	await _put_away(one)
	check(one.backup.in_short().begins_with("on, today") and said.begins_with("on, today"), "and it is tried again: " + one.backup.in_short())
	one.open_settings()
	await _press(one, "More")
	await _press(one, "Homes")
	await _press(one, "Backups")
	await _picture("on")
	one.hud.close()
	await _close(one)
	one = await _open("one")
	await _wait(3.0)
	check(not one.hud.is_open(), "opening the same phone again asks nothing")

	# The game is deleted and put back. iCloud takes a while. (One game at a time: landmarks are shared between them.)
	var things: int = one.sim.state.home.items.size()
	await _close(one, -3600.0)
	var two := await _open("two", true)
	two.backup.apple.line = false
	two.backup.apple.mine = {}
	await _until(func() -> bool: return two.mode == two.Mode.WAKING and not two.cover.visible, "a phone with no home begins a new one")
	check(not two.hud.is_open(), "without waiting for iCloud")
	two.backup.apple.line = true
	two.backup.apple.sync()
	await _until(func() -> bool: return two.hud.is_open(), "when the old home arrives, it is offered")
	await _picture("welcome_back")
	await _press(two, "Pebble's home")
	check(two.sim.state.save_id == home_id and two.sim.state.crab.name == "Pebble", "the home is back")
	check(two.sim.state.home.items.size() == things, "with everything in it")
	check(two.backup.spares().is_empty(), "a home nobody had begun is not kept")
	await _until(func() -> bool: return two.mode == two.Mode.HOME and not two.cover.visible, "and it opens as usual")
	await _wait(2.0)
	await _picture("home_again")
	check(two.person.action == "", "on your feet")

	# Playing on the second, then opening the first.
	two.sim.state.bag.materials.stone = 77
	two.sim.dirty = true
	two.sim.state.last_seen_utc += 5.0
	await _put_away(two)
	check(cloud.size() == 2, "each phone keeps its own copy")
	await _close(two)
	var file := FileAccess.get_file_as_string(folder + "/one.json")
	one = await _open("one")
	await _until(func() -> bool: return one.hud.is_open(), "the first phone asks which to carry on with")
	check(SaveFile.decode(file).save_id == one.sim.state.save_id and one.sim.state.bag.materials.get("stone", 0) != 77, "having changed nothing")
	await _picture("which")
	await _press(one, "Decide later")
	await _close(one)
	one = await _open("one")
	await _wait(3.0)
	check(not one.hud.is_open(), "later means later, not at once")
	one.backup._notes.quiet_until = 0
	one.backup._write_notes()
	await _close(one)
	one = await _open("one")
	await _until(func() -> bool: return one.hud.is_open(), "but it is not forgotten")
	await _press(one, "The one from the iPhone")
	check(int(one.sim.state.bag.materials.stone) == 77, "the newer home opens")
	check(one.backup.spares().size() == 1, "and the other is kept on the phone")
	await _until(func() -> bool: return one.mode == one.Mode.HOME and not one.cover.visible, "play goes on")
	await _wait(3.0)
	check(not one.hud.is_open(), "with no more questions")

	# And back again, from Settings.
	one.open_settings()
	await _press(one, "More")
	await _press(one, "Homes")
	await _picture("homes")
	check(_buttons(one).filter(func(b: Button) -> bool: return b.text.begins_with("Pebble's home")).size() == 1, "one home is one line, however many days there are of it")
	await _press(one, "Pebble's home: You are here")
	await _picture("days")
	var older: int = one.backup.spares()[0].at
	var choice := ""
	for b: Button in _buttons(one):
		if "things, on an" in b.text and choice == "":
			choice = b.text
	check(choice != "", "a touch on it lists its other days")
	var pick: Dictionary = one.backup.homes().filter(func(h: Dictionary) -> bool: return h.at == older)[0]
	one.backup._confirm(pick, one.backup.open_page.bind(false))
	await _picture("confirm")
	await _press(one, "Go back to " + Backup._date(older))
	check(int(one.sim.state.bag.materials.get("stone", 0)) != 77, "the first home is back")
	check(one.backup.spares().size() == 2, "and the one it replaced is kept too")
	check(cloud.values().any(func(t: String) -> bool: return int(HomeCopies.open(HomeCopies.read(t)).bag.materials.get("stone", 0)) == 77), "iCloud still has the newer one")

	# No signal for a while.
	one.backup.apple.line = false
	one.sim.state.crab.name = "Olive"
	one.sim.dirty = true
	await _put_away(one)
	check(not cloud.values().any(func(t: String) -> bool: return t.contains("Olive")), "with no signal nothing arrives")
	one.backup.apple.line = true
	one.backup.apple.sync()
	check(cloud.values().any(func(t: String) -> bool: return t.contains("Olive")), "and with signal it does")

	# A damaged copy.
	var hurt := HomeCopies.read(cloud.values()[0])
	hurt.save = "9:zzzz"
	var id: String = one.sim.state.save_id
	var had: int = one.backup.spares().size()
	one.backup.take(hurt)
	check(one.sim.state.save_id == id and one.sim.state.crab.name == "Olive" and one.backup.spares().size() == had, "a damaged copy changes nothing")
	var shelf: String = one.backup._spare_folder()
	for i in one.backup.SPARES:  # The writer's name can be nearly all digits.
		one.backup._put_by({"at": 1900000000 + i, "writer": "9999999999"})
	one.backup._put_by({"at": 1900000099, "writer": "a"})
	var left := Array(DirAccess.get_files_at(shelf))
	check(left.size() == one.backup.SPARES and "1900000099_a.json" in left and not "1900000000_9999999999.json" in left, "the oldest home makes room, whatever the writer is called")
	for name: String in left:
		if name.begins_with("19000000"):
			DirAccess.remove_absolute(shelf + "/" + name)

	# Starting again is not a lost home.
	var player := PlayerId.of(one.sim)
	one.start_again()
	await _until(func() -> bool: return one.mode == one.Mode.WAKING and not one.cover.visible, "start again begins a new home")
	check(PlayerId.of(one.sim) == player, "of the same player")
	await _wait(3.0)
	check(not one.hud.is_open(), "and does not offer the old one")
	check(one.sim.state.save_id != id and one.backup.homes().any(func(h: Dictionary) -> bool: return h.home == id), "which is still in Settings")

	# Turning it off, and clearing up.
	one.backup.open_page()
	await _press(one, "Backups")
	await _press(one, "Save to iCloud: " + one.backup.in_short())
	await _press(one, "Delete the copies in iCloud")
	await _press(one, "Delete them")
	check(cloud.is_empty(), "the player can delete every copy")
	one.sim.mark_seen("water")
	await _put_away(one)
	check(cloud.is_empty(), "and none are made after that")

	# A home that cannot be read, with its copies still about.
	await _close(one)
	two = await _open("two")
	two.sim.dirty = true
	await _put_away(two)
	await _close(two)
	for name: String in ["two.json", "two.json.last"]:
		FileAccess.open(folder + "/" + name, FileAccess.WRITE).store_string("{")
	two = await _open("two")
	await _until(func() -> bool: return two.hud.is_open(), "a home lost on the phone is offered back from iCloud")
	await _press(two, "Pebble's home")
	check(int(two.sim.state.bag.materials.stone) == 77, "just as it was")

	# This phone is set up from another's backup, and both go on being used.
	var writer: String = two.backup.copies.writer
	two.backup._notes.phone = "another phone"
	two.backup._write_notes()
	await _close(two)
	two = await _open("two")
	check(two.backup.copies.writer != writer, "a phone copied from another writes under a new name")
	await _wait(3.0)
	check(not two.hud.is_open(), "and asks nothing when both homes are the same")
	await _close(two)
	await established()
	await unread()
	await behind()
	await notes_on_a_full_phone()
	await files()


## A phone's first home, played for days, and only then are copies turned on. An older home elsewhere is not "welcome back".
func established() -> void:
	cloud.clear()
	var other := _copies()
	other.found({})
	var old := other.wrap(_home(1700000000, "Longago").merged({"save_id": "third"}, true), "iPad")
	cloud[HomeCopies.key_of(old)] = JSON.stringify(old)
	for days: float in [0.01, 9.0]:
		var state := SaveFile.decode(before)
		state.steps_seen.append("nipper")
		state.last_seen_utc = GameClock.time() - 600.0
		state.created_utc = state.last_seen_utc - days * DAY
		state.test_skip_seconds = 0
		_file("five", SaveFile.encode(state))
		FileAccess.open(folder + "/five_backup.json", FileAccess.WRITE).store_string('{"on": true, "fresh": true}')
		var five := await _open("five")
		if days < 1.0:
			await _until(func() -> bool: return five.hud.is_open(), "a home begun just now may still have an older one waiting in iCloud")
		else:
			await _wait(4.0)
			check(not five.hud.is_open() and five.sim.state.save_id == state.save_id, "a home played for days is not offered an older one")
			check(five.backup.homes().any(func(h: Dictionary) -> bool: return h.home == "third"), "which can still be opened from Settings")
		await _close(five)


## The home can't be read for a moment, and then it can. Its own copies are still its own.
func unread() -> void:
	cloud.clear()
	var state := SaveFile.decode(before)
	state.steps_seen.append("nipper")
	state.crab.name = "Pebble"
	_file("six", SaveFile.encode(state))
	FileAccess.open(folder + "/six_backup.json", FileAccess.WRITE).store_string('{"on": true}')
	var six := await _open("six")
	await _wait(1.0)
	six.sim.dirty = true
	await _put_away(six)
	check(cloud.size() == 1, "the home has a copy in iCloud")
	var writer: String = six.backup.copies.writer
	await _close(six)
	var whole := FileAccess.get_file_as_string(folder + "/six.json")
	for kind: String in ["unread", "newer"]:
		_sweep(folder + "/six_kept")
		DirAccess.remove_absolute(folder + "/six.json.last")
		_file("six", "locked" if kind == "unread" else JSON.stringify(JSON.parse_string(whole).merged({"save_version": 99}, true)))
		six = await _open("six")
		await _until(func() -> bool: return six.hud.is_open(), "%s: the player is asked" % kind)
		await _wait(1.0)
		_file("six", whole)
		six._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		six.hud.close()
		six.swap_home(0.0)  # What "Try again" does. It is the same as closing the game and opening it later.
		await _wait(4.0)
		check(six.sim.state.crab.name == "Pebble" and six.backup.copies.writer == writer and not six.backup.copies.fresh, "%s: once it can be read it goes on as it was" % kind)
		check(not six.hud.is_open(), "%s: and is not offered an old copy of itself" % kind)
		await _close(six)
	# With a new home begun instead, the two are kept apart.
	_sweep(folder + "/six_kept")
	DirAccess.remove_absolute(folder + "/six.json.last")
	_file("six", "locked")
	six = await _open("six")
	await _until(func() -> bool: return six.hud.is_open(), "the copy is offered while the home can't be read")
	await _press(six, six.words.backup.start_new)
	await _until(func() -> bool: return six.hud.is_open(), "then the player hears of the home here")
	await _press(six, six.words.saving.new_for_now)
	var fresh_writer: String = six.backup.copies.writer
	check(fresh_writer != writer and six.save_file.kept().any(func(f: String) -> bool: return FileAccess.get_file_as_string(f) == "locked"), "a new home has a name of its own, and the old one is put aside")
	await _close(six)
	six = await _open("six")
	await _wait(3.0)
	check(six.backup.copies.writer == fresh_writer and not six.hud.is_open(), "it keeps it, and is asked nothing more")
	await _close(six)
	# With the copy taken but no room to write it, nothing has changed. With room, it opens under a name of its own.
	_sweep(folder + "/six_kept")
	DirAccess.remove_absolute(folder + "/six.json.last")
	FileAccess.open(folder + "/six_backup.json", FileAccess.WRITE).store_string(JSON.stringify({"on": true, "writer": writer}))
	_file("six", "locked")
	six = await _open("six")
	await _until(func() -> bool: return six.hud.is_open(), "the copy is offered again")
	DirAccess.make_dir_absolute(folder + "/six.json.new")
	await _press(six, "Pebble's home")
	check(FileAccess.get_file_as_string(folder + "/six.json") == "locked" and JSON.parse_string(FileAccess.get_file_as_string(folder + "/six_backup.json")).writer == writer, "with no room for it, the home and its name stay as they were")
	DirAccess.remove_absolute(folder + "/six.json.new")
	six.backup.take(six.backup.copies.all.values()[0])
	await _wait(1.0)
	check(six.sim.state.crab.name == "Pebble" and six.backup.copies.writer != writer and six.backup.copies.came_from.has(writer), "with room, it opens under a new name")
	await _close(six)


## The home on the phone is from an earlier day than its own copy in iCloud. The copy is asked about and never replaced.
func behind() -> void:
	for how: String in ["an older day had to be opened", "the whole phone was put back to an earlier day"]:
		cloud.clear()
		_sweep(folder + "/seven_kept")
		var state := SaveFile.decode(before)
		state.steps_seen.append("nipper")
		state.crab.name = "Pebble"
		state.last_seen_utc = GameClock.time() - 2.0 * DAY
		state.test_skip_seconds = 0
		_file("seven", SaveFile.encode(state))
		FileAccess.open(folder + "/seven_backup.json", FileAccess.WRITE).store_string('{"on": true}')
		var seven := await _open("seven")
		await _wait(1.0)
		var notes := FileAccess.get_file_as_string(folder + "/seven_backup.json")
		seven.sim.state.bag.materials.stone = 77
		seven.sim.dirty = true
		await _put_away(seven)
		var writer: String = seven.backup.copies.writer
		await _close(seven)
		seven = await _open("seven")
		await _wait(3.0)
		check(not seven.hud.is_open() and seven.backup.copies.writer == writer, "nothing is asked while the two go together")
		await _close(seven)
		check(seven_days().size() == 1, "the day before is kept")
		if how.begins_with("an older"):
			for name: String in ["seven.json", "seven.json.last"]:
				FileAccess.open(folder + "/" + name, FileAccess.WRITE).store_string("{")
		else:
			_file("seven", SaveFile.encode(state))
			FileAccess.open(folder + "/seven_backup.json", FileAccess.WRITE).store_string(notes)
		seven = await _open("seven")
		await _wait(1.0)
		seven.sim.dirty = true
		await _put_away(seven)
		check(cloud.values().any(func(t: String) -> bool: return int(HomeCopies.open(HomeCopies.read(t)).bag.materials.get("stone", 0)) == 77), "%s: playing on leaves the newer copy in iCloud" % how)
		for i in 3:  # What the phone has to say about the older day may come first.
			await _until(func() -> bool: return seven.hud.is_open(), "%s: the player is asked" % how)
			if _buttons(seven).any(func(b: Button) -> bool: return b.text == "The one from the iPhone"):
				break
			await _press(seven, seven.words.saving.all_right)
		await _press(seven, "The one from the iPhone")
		check(int(seven.sim.state.bag.materials.get("stone", 0)) == 77, "%s: and it opens" % how)
		await _wait(3.0)
		check(not seven.hud.is_open(), "%s: with no more questions" % how)
		await _close(seven)


func seven_days() -> Array:
	return Array(DirAccess.get_files_at(folder + "/seven_kept")).filter(func(f: String) -> bool: return f.begins_with("day_"))


## The notes beside the home say whose copies are whose. With no room for new ones, the old ones stay.
func notes_on_a_full_phone() -> void:
	if not FileAccess.file_exists("/dev/full"):  # Takes nothing that is written to it, as a full phone does. Only Linux has it.
		return
	_file("eight", SaveFile.encode(SaveFile.decode(before)))
	var eight := await _open("eight")
	eight.backup.on = true
	eight.backup._notes.on = true
	check(eight.backup._write_notes(), "the notes are written")
	var at := folder + "/eight_backup.json"
	var was := FileAccess.get_file_as_string(at)
	OS.execute("ln", ["-s", "/dev/full", ProjectSettings.globalize_path(at + ".new")])
	eight.backup.copies.moved_phone()
	check(not eight.backup._write_notes() and FileAccess.get_file_as_string(at) == was and was.contains('"on":true'), "a full phone keeps the notes it had")
	check(eight.backup._write_notes() and FileAccess.get_file_as_string(at).contains(eight.backup.copies.writer), "and writes them once there is room")
	await _close(eight)


## The game is taken off a phone with no iCloud. A file saved first brings the home back.
func files() -> void:
	cloud.clear()
	_file("three", SaveFile.encode(SaveFile.decode(before)))
	var three := await _open("three")
	three.sim.state.crab.name = "Pebble"
	three.sim.state.bag.materials.stone = 55
	three.sim.dirty = true
	three.backup.open_backups()
	await _press(three, "Save a copy to Files: A spare of Pebble's home")
	await _picture("filed")
	await _press(three, "Check the file")
	await _picture("file opens")
	check(_buttons(three).any(func(b: Button) -> bool: return b.text == "Go to Pebble's home"), "a home saved to Files can be read back before anything is deleted")
	await _press(three, "Back")
	var file: String = three.backup.apple.file
	three.backup.apple.file = "not a home"
	await _press(three, "Open a copy from Files: Pebble's home stays in the list")
	check(not _buttons(three).any(func(b: Button) -> bool: return b.text == "Go to Pebble's home"), "another kind of file is refused")
	three.backup.apple.file = file.left(file.length() / 2)
	three.backup.open_from_files()
	await _wait(0.2)
	check(not _buttons(three).any(func(b: Button) -> bool: return b.text == "Go to Pebble's home"), "and so is half a home")
	three.backup.apple.happened.emit({"e": "file", "chosen": false, "found": false, "text": ""})
	check(int(three.sim.state.bag.materials.stone) == 55, "and the home here is untouched")
	# Twelve homes put by, the older ones under names with more digits in them.
	for i in 12:
		three.backup._put_by({"writer": "1234567890" if i < 6 else "abcdefabcd", "at": 1798000000 + i, "came_from": []})
	var kept := Array(DirAccess.get_files_at(three.backup._spare_folder()))
	check(kept.size() == Backup.SPARES and not kept.any(func(f: String) -> bool: return f.begins_with("1798000000_") or f.begins_with("1798000001_")),
			"when there are too many homes put by, the oldest go")
	# Another home, put by long ago, and then a fortnight of going back and forth between two.
	three.backup._put_by(three.backup.copies.wrap(_home(1700000000, "Longago").merged({"save_id": "third"}, true), "iPhone"))
	for i in 14:
		three.backup._put_by(three.backup.copies.wrap(_home(1799000000 + i).merged({"save_id": "ab"[i % 2]}, true), "iPhone"))
	check(three.backup.spares().any(func(c: Dictionary) -> bool: return c.home == "third"), "the only copy of a home never makes room for others")
	check(three.backup.spares().size() <= Backup.SPARES, "and no more are kept than before: %d" % three.backup.spares().size())
	await _close(three)
	var four := await _open("four")  # As after a new install: nothing here, nothing in iCloud.
	four.backup.apple.file = file
	four.backup.open_backups()
	await _press(four, "Open a copy from Files: An unnamed crab's home stays in the list")
	await _press(four, "Go to Pebble's home")
	check(four.sim.state.crab.name == "Pebble" and int(four.sim.state.bag.materials.stone) == 55, "the file brings the home back on an empty phone")
	await _close(four)


func _file(phone: String, text: String) -> void:
	FileAccess.open("%s/%s.json" % [folder, phone], FileAccess.WRITE).store_string(text)


func _open(phone: String, dark := false, anew := true) -> Node:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("%s/%s.json" % [folder, phone])
	var apple := Pretend.new()
	apple.cloud = cloud
	apple.mine = cloud.duplicate()
	main.backup.apple = apple
	if dark:  # iCloud has said nothing yet.
		if anew:
			FileAccess.open("%s/%s_backup.json" % [folder, phone], FileAccess.WRITE).store_string('{"on": true}')
		apple.line = false
		apple.mine = {}
	root.add_child(main)
	await _until(func() -> bool: return main.mode != main.Mode.LOADING, "phone %s opens" % phone)
	return main


## As when the player goes to another app.
func _put_away(main: Node) -> void:
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _wait(0.2)


## `ago` puts the last play back in time, so that another phone's is newer.
func _close(main: Node, ago := 0.0) -> void:
	main.save()
	if ago:
		main.sim.state.last_seen_utc += ago
		main.save_file.write(main.sim.state)
	main.set_process(false)
	main.queue_free()
	await process_frame
	await process_frame


func _buttons(main: Node) -> Array:
	return main.hud._sheet.find_children("*", "Button", true, false) if main.hud._sheet else []


func _press(main: Node, text: String) -> void:
	for b: Button in _buttons(main):
		if b.text == text:
			b.pressed.emit()
			await _wait(0.2)
			return
	check(false, "there is an answer called %s among %s" % [text, _buttons(main).map(func(b: Button) -> String: return b.text)])


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _until(done: Callable, what: String) -> void:
	for i in 900:
		if done.call():
			check(true, what)
			return
		await create_timer(0.1).timeout
	check(false, what)


func _picture(title: String) -> void:
	if pictures == "":
		return
	await _wait(0.8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [pictures, title])


func _sweep(at: String) -> void:
	for d in DirAccess.get_directories_at(at):
		_sweep(at + "/" + d)
	for f in DirAccess.get_files_at(at):
		DirAccess.remove_absolute(at + "/" + f)
	DirAccess.remove_absolute(at)
