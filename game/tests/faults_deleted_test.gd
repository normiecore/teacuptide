extends "res://tests/homes_phone.gd"
## Deleting a home: what goes, what stays, and that it is there whole for 30 days, however full the phone is and wherever the
## game is closed in between.
##   scripts/test.py faults_deleted        ONLY=shared scripts/test.py faults_deleted

const MONTH := 30 * DAY


func bin() -> HomeBin:
	return main.backup.bin


func sweep() -> void:
	super()
	var folder := bin()._folder()
	for name in DirAccess.get_directories_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
		for file in DirAccess.get_files_at(folder + "/" + name):
			DirAccess.remove_absolute(folder + "/" + name + "/" + file)
		DirAccess.remove_absolute(folder + "/" + name)


## By its own page, as a player does it. "" is the home that is open.
func delete(id := "") -> void:
	var row := {} if id == "" else entry(id)
	var wanted := DeletePages.to_type(str(main.backup._this().crab if row.is_empty() else row.crab), main.words.backup.delete_word)
	main.backup.deleting.ask(row)
	await wait(0.3)
	var go := button(main.words.backup.delete_go)
	var field: LineEdit = main.hud._sheet.find_children("*", "LineEdit", true, false)[0]
	check(go != null and go.disabled, "nothing can be deleted before the name is typed")
	field.text = wanted.left(-1)
	field.text_changed.emit(field.text)
	check(go.disabled, "nor with part of it")
	field.text = " " + wanted.to_upper() + " "
	field.text_changed.emit(field.text)
	check(not go.disabled, "and then it can, whatever the capitals: " + wanted)
	go.pressed.emit()
	sim = main.sim
	main._close_for = 0.0
	await wait(0.1)
	main.hud.close()


func settle_in() -> void:
	sim = main.sim
	sim.mark_seen("water")
	main.set_mode(main.Mode.HOME)
	await wait(0.2)


func listed() -> Array:
	return main.backup.by_home().map(func(days: Array) -> String: return days[0].home)


func in_bin() -> Array:
	return bin().all().map(func(one: Dictionary) -> String: return one.home)


func bring_home(id: String) -> bool:
	for one: Dictionary in bin().all():
		if one.home == id:
			return bin().bring_back(one)
	return false


func cloud_has(id: String) -> bool:
	return cloud.values().any(func(t: String) -> bool: return not t.contains("|") and HomeCopies.read(t).get("home", "") == id)


func days_on(days: int) -> void:
	GameClock._test_start += float(days) * DAY
	await wait(1.1)


# --- One at a time ------------------------------------------------------------------------------------------------


func case_another_home() -> void:
	var clock := GameClock._test_start
	fresh_phone(["Third", "Other", "Mine"])
	await delete("Other")
	check("Other" not in listed() and "Third" in listed() and in_bin() == ["Other"], "it is out of the list and in Recently deleted: %s" % [listed()])
	check(str(sim.state.save_id) == "Mine", "the home that is open stays open")
	await reopen()
	check("Other" not in listed() and in_bin() == ["Other"], "also when the game is opened again")
	await days_on(29)
	await reopen()
	check(bring_home("Other") and in_bin().is_empty(), "it comes back on day 29")
	none_lost("brought back")
	go_to(entry("Other"))
	check(str(sim.state.save_id) == "Other" and stone(sim.state) == best.Other, "and opens as it was left")
	GameClock._test_start = clock
	await wait(1.2)


func case_the_open_home() -> void:
	var clock := GameClock._test_start
	fresh_phone(["Third", "Other", "Mine"])
	GameClock._test_start += 100.0
	play()
	var was := number
	await delete()
	check(str(sim.state.save_id) == "Other", "the one played last before opens: %s" % sim.state.save_id)
	check("Mine" not in listed() and in_bin() == ["Mine"], "and it is deleted")
	main.save()
	await reopen()
	check(str(sim.state.save_id) == "Other" and "Mine" not in listed(), "also when the game is opened again")
	FileAccess.open(path, FileAccess.WRITE).store_string("{")  # `.last` is the home that was deleted.
	await reopen()
	check(str(sim.state.save_id) != "Mine", "a home that can't be read opens another, and not the deleted one: %s" % sim.state.get("save_id"))
	await days_on(29)
	check(bring_home("Mine"), "it comes back")
	go_to(entry("Mine"))
	check(stone(sim.state) == was, "as it was left")
	GameClock._test_start = clock
	await wait(1.2)


func case_the_only_home() -> void:
	var clock := GameClock._test_start
	fresh_phone(["Mine"])
	var id: String = str(sim.state.get("player_id", {}).get("id", "")) if sim.state.get("player_id") is Dictionary else str(sim.state.get("player_id"))
	await delete()
	check(not sim.seen("water") and str(sim.state.save_id) != "Mine", "a new home begins")
	var on_disk := SaveFile.decode(FileAccess.get_file_as_string(path))
	check(on_disk.get("save_id") == sim.state.save_id, "and is saved")
	check(in_bin() == ["Mine"] and listed().is_empty(), "and the other is deleted")
	check(id == "" or id == (str(sim.state.player_id.get("id", "")) if sim.state.player_id is Dictionary else str(sim.state.player_id)), "the player is the same")
	await settle_in()
	check(bring_home("Mine"), "it comes back")
	go_to(entry("Mine"))
	check(stone(sim.state) == best.Mine, "as it was left")
	GameClock._test_start = clock
	await wait(1.2)


func case_a_home_with_no_name_or_a_hard_one() -> void:
	check(DeletePages.to_type("", "delete") == "delete" and DeletePages.to_type("🦀 Bob", "delete") == "delete" and DeletePages.to_type("  ", "delete") == "delete", "the word is asked for")
	check(DeletePages.to_type("Zoë", "delete") == "Zoë" and DeletePages.is_typed(" zoë ", "Zoë"), "but not for a name with an accent")
	check(DeletePages.is_typed("o’malley", "O'Malley") and DeletePages.is_typed("O'malley", "O’Malley") and not DeletePages.is_typed("", ""), "an apostrophe is one however it is curled")
	check(DeletePages.to_type("O’Malley", "delete") == "O’Malley", "and can be typed")
	fresh_phone(["Other", "Mine"])
	sim.state.crab.name = ""
	sim.state.created_utc -= 5 * DAY
	play()
	main.save()
	await delete()
	check(in_bin() == ["Mine"] and str(sim.state.save_id) == "Other", "one with no name goes too")
	check(bring_home("Mine") and not entry("Mine", best.Mine).is_empty(), "and comes back")


## Its copies go from iCloud at once, also after being offline. Played on with another phone, it is there again.
func case_shared_with_another_phone() -> void:
	var clock := GameClock._test_start
	fresh_phone(["Other", "Mine"], true)
	await wait(0.5)
	main.backup._changed = true
	main.backup.put_away()
	await wait(0.3)
	var far := HomeCopies.new()
	far.writer = "ipad"
	var older := a_home("Mine")
	older.bag.materials.stone = 1000  # Only the other phone has this day.
	older.last_seen_utc -= 2 * DAY
	var theirs := far.wrap(older, "iPad")
	cloud[HomeCopies.key_of(theirs)] = JSON.stringify(theirs)
	var others := HomeCopies.new()
	others.writer = "other"
	var beside := others.wrap(a_home("Other"), "iPad")
	cloud[HomeCopies.key_of(beside)] = JSON.stringify(beside)
	main.backup.apple.sync()
	await wait(0.5)
	check(cloud_has("Mine") and cloud_has("Other"), "both are in iCloud")
	main.backup.apple.line = false
	GameClock._test_start += 50.0
	await delete()
	check("Mine" not in listed(), "it is out of the list")
	main.backup.apple.line = true
	main.backup.apple.sync()
	await wait(0.5)
	check(not cloud_has("Mine"), "and out of iCloud as soon as there is a line")
	check(cloud_has("Other"), "the other home is still there")
	cloud[HomeCopies.key_of(theirs)] = JSON.stringify(theirs)  # That phone had not heard yet.
	main.backup.apple.sync()
	await wait(0.5)
	check(not cloud_has("Mine") and "Mine" not in listed(), "a copy from before that comes back goes again")
	var later := a_home("Mine")
	later.bag.materials.stone = 2000
	later.last_seen_utc = GameClock.time() + 4000.0
	var played := far.wrap(later, "iPad")
	cloud[HomeCopies.key_of(played)] = JSON.stringify(played)
	GameClock._test_start += 5000.0
	main.backup.apple.sync()
	await wait(0.5)
	check(cloud_has("Mine") and "Mine" in listed(), "one played since is there")
	var left: String = bin().copy_of(bin().all()[0]).get("home", "")
	check(left == "Mine", "and what was deleted can still be brought back")
	check(bring_home("Mine"), "it comes back")
	var numbers: Array = main.backup.homes().filter(func(c: Dictionary) -> bool: return c.home == "Mine").map(func(c: Dictionary) -> int: return stone(HomeCopies.open(c)))
	check(1000 in numbers and 2000 in numbers and best.Mine in numbers, "with the days only the other phone had: %s" % [numbers])
	GameClock._test_start = clock
	await wait(1.2)


## Nothing can be written: another home, whose file is only moved, goes, and the open one stays and nothing has changed.
func case_a_full_phone() -> void:
	fresh_phone(["Third", "Other", "Mine"])
	DirAccess.make_dir_absolute(path + ".new")
	await delete()
	DirAccess.remove_absolute(path + ".new")
	check(str(sim.state.save_id) == "Mine" and in_bin().is_empty(), "the open home is still open")
	none_lost("no room")
	var folder: String = bin()._folder()
	DirAccess.remove_absolute(folder)
	FileAccess.open(folder, FileAccess.WRITE).store_string("in the way")
	await delete("Other")
	DirAccess.remove_absolute(folder)
	check(in_bin().is_empty(), "nothing was deleted")
	ear.all()  # The engine says that it could not make the folder.
	none_lost("no folder")
	await delete()
	check(in_bin() == ["Mine"], "and with room it goes")
	var one: Dictionary = bin().all()[0]
	DirAccess.make_dir_recursive_absolute(main.backup.spare_file(bin().copy_of(one)))
	check(not bin().bring_back(one) and in_bin() == ["Mine"], "one that can't be put back stays in Recently deleted")
	DirAccess.remove_absolute(main.backup.spare_file(bin().copy_of(one)))
	check(bin().bring_back(one), "until it can")
	none_lost("back")


## After each step on disk the game is closed and opened again. It is always in the list or in Recently deleted, and whole.
func case_closed_at_every_step() -> void:
	for step in ["taken", "folder", "more", "in", "half back", "back"]:
		fresh_phone(["Other", "Mine"])
		main.save()
		if step == "taken":  # The other one is open, and nothing was put in yet.
			go_to(entry("Other"))
		elif step in ["folder", "more"]:
			go_to(entry("Other"))
			var at := "%s/%d_%d_Mine" % [bin()._folder(), int(GameClock.time()), int(GameClock.time())]
			DirAccess.make_dir_recursive_absolute(at)
			if step == "more":
				FileAccess.open(at + "/more_1.json", FileAccess.WRITE).store_string("{}")
		else:
			await delete()
			if step != "in":
				check(bring_home("Mine"), "back")
			if step == "half back":  # Moved out, and the folder had not gone yet.
				DirAccess.make_dir_recursive_absolute("%s/5_5_Mine" % bin()._folder())
		await reopen()
		if step == "in":
			check(in_bin() == ["Mine"] and bring_home("Mine"), "it is in Recently deleted")
		check(in_bin().is_empty() and DirAccess.get_directories_at(bin()._folder()).is_empty(), "nothing is left half done: " + step)
		none_lost(step)


func case_when_the_time_is_up() -> void:
	var clock := GameClock._test_start
	fresh_phone(["Other", "Mine"])
	GameClock._test_start += DAY
	await wait(1.1)
	play()
	main.save()
	main.backup.faces.remove("Mine")
	DirAccess.make_dir_recursive_absolute(main.backup.faces.file_of("Mine").get_base_dir())
	FileAccess.open(main.backup.faces.file_of("Mine"), FileAccess.WRITE).store_buffer(Image.create(8, 8, false, Image.FORMAT_RGB8).save_jpg_to_buffer())
	await delete()
	main.save()
	check(main.save_file.kept().any(func(f: String) -> bool: return "@Mine" in f), "its days are kept")
	await days_on(31)
	await reopen()
	check(in_bin() == ["Mine"], "the first time it is only noted")
	GameClock._test_start -= 20.0 * DAY  # The clock had been ahead.
	await wait(1.1)
	await reopen()
	await days_on(20)
	await reopen()
	check(in_bin() == ["Mine"], "after a clock that was ahead it is noted afresh")
	await reopen()
	check(in_bin() == ["Mine"], "twice on one day is not enough")
	await days_on(1)
	await reopen()
	check(in_bin().is_empty(), "the next day it goes")
	check("Mine" not in listed() and not main.save_file.kept().any(func(f: String) -> bool: return "@Mine" in f), "with all its days")
	check(not FileAccess.file_exists(main.backup.faces.file_of("Mine")), "and its picture")
	check(FileAccess.get_file_as_string(path + ".last").find("\"Mine\"") == -1, "and the last save of it")
	check(str(sim.state.save_id) == "Other" and stone(sim.state) == best.Other, "the other home is untouched")
	GameClock._test_start = clock
	await wait(1.2)


func case_deleted_for_good_by_hand() -> void:
	fresh_phone(["Other", "Mine"])
	await delete("Other")
	main.backup.open_page(false)
	await wait(0.3)
	var row := button(main.words.backup.recent)
	check(row != null, "there is a way to it")
	row.pressed.emit()
	await wait(0.2)
	var card := buttons().filter(func(b: Button) -> bool: return b.has_meta("name"))
	check(card.size() == 1 and "30" in str(card[0].text + str(card[0].get_meta("under", "30"))), "it is on the page")
	card[0].pressed.emit()
	await wait(0.2)
	button(main.words.backup.delete_now).pressed.emit()
	await wait(0.2)
	check(in_bin() == ["Other"], "it asks first")
	button(main.words.backup.delete_for_good).pressed.emit()
	await wait(0.2)
	check(in_bin().is_empty() and "Other" not in listed(), "and then it is gone")
	check(button(main.words.backup.recent) == null and button(main.words.backup.backups) != null, "back to the page of homes")
	main.hud.close()


## Presents nobody unpacked are the player's, so they come to the home that is open, once.
func case_presents_come_along_once() -> void:
	fresh_phone(["Other", "Mine"])
	var gift := {"id": "stool"}
	for i in 2:
		check(not Friends.leave_parcel(sim, gift.duplicate(), Vector2i(2, 4), "Ada", main.clock.now()).is_empty(), "a present")
	main.save()
	var parcels := func() -> int: return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size()
	var had: int = parcels.call()
	check(had == 2, "two presents lie there: %d" % had)
	await delete()
	bin()._next = 0.0
	await wait(0.3)
	check(parcels.call() == 2, "they came along: %d" % parcels.call())
	await reopen()
	bin()._next = 0.0
	await wait(0.3)
	check(parcels.call() == 2, "once: %d" % parcels.call())
	check(bring_home("Mine"), "the home comes back")
	go_to(entry("Mine"))
	check(parcels.call() == 0, "without them: %d" % parcels.call())


## The page at every size of words: the field and the button are in sight, also over a keyboard.
func case_the_page() -> void:
	fresh_phone(["Other", "Mine"], true)
	await wait(0.5)
	for size: float in Paper.SIZES:
		sim.state.options = {"text": size}
		main.apply_wishes()
		for keys: float in [0.0, 300.0]:
			main.backup.deleting.ask({})
			main.hud.keyboard = func() -> float: return keys
			await wait(1.5)
			var screen: Rect2 = main.get_viewport().get_visible_rect()
			screen.size.y -= keys
			for part: Control in [button(main.words.backup.delete_go), main.hud._sheet.find_children("*", "LineEdit", true, false)[0]]:
				check(screen.encloses(part.get_global_rect()), "in sight at %s with %d of keyboard: %s in %s" % [size, keys, part.get_global_rect(), screen])
			main.hud.close()
	main.hud.keyboard = func() -> float: return 0.0
	sim.state.options = {"text": 1.0}
	main.apply_wishes()
