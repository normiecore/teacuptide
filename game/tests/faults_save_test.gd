extends "res://tests/faults.gd"
## Homes are never lost, and only change for another when the player asks.
##   scripts/test.py faults_save
## Also run with: HALF=2


## Every piece of a home, damaged in every way, takes as long as all the rest.
func second_half() -> Array:
	return ["any_piece_can_be_missing_from_the_game", "any_piece_can_be_wrong", "any_newer_piece_can_be_wrong"]


## The home being left used to save itself on its way out, over the one about to be opened, if anything had just changed.
func case_start_again_just_after_a_change() -> void:
	await open_home(Homes.early())
	sim.scratch()
	main.start_again()
	check(main.mode == main.Mode.WAKING and sim.state.steps_seen in [[], [Story.NEW]], "starting again starts again")
	check(main.save_file.read().save_id == sim.state.save_id, "and the new home is the one that is saved")


func case_open_another_home_just_after_a_change() -> void:
	await open_home(Homes.early())
	var other := Homes.early()
	other.save_id = "another"
	sim.scratch()
	main.save_file.write(other)
	sim.scratch()
	main.swap_home(0.0)
	check(sim.state.save_id == "another", "the home that was put in the file is the one that opens")


# --- The file ----------------------------------------------------------------------------------------------------


func _put(file: String, text: String) -> void:
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _clean(at: String) -> void:
	for file: String in [at, at + ".new", at + ".last"]:
		if DirAccess.dir_exists_absolute(file) or FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	for folder: String in [at.get_basename() + "_kept", at.get_basename() + "_spares"]:
		for name in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
			DirAccess.remove_absolute(folder + "/" + name)


## A home as it was `ago` seconds before now, with a name to know it by.
func _home(id: String, ago := 0.0) -> Dictionary:
	var h := Homes.early()
	h.merge({"save_id": id, "last_seen_utc": GameClock.time() - ago}, true)
	return h


## A home whose owner has met Nipper, so nobody has anything to say on opening it.
func _settled() -> Dictionary:
	var h := Homes.early()
	h.steps_seen.append_array(["nipper", "packed", "sky", "dressed"])
	h.crab.name = "Biscuit"
	return h


## The phone can stop the game after any step of a save. Whatever is on it then, a home opens and it is one of the two.
func case_ended_in_the_middle_of_a_save() -> void:
	var at := "user://faults_files.json"
	var old := SaveFile.encode(_home("old", 5.0))
	var new := SaveFile.encode(_home("new"))
	for cut: int in [0, 1, 200, new.length() / 2, new.length() - 1]:
		_clean(at)
		_put(at, old)
		_put(at + ".new", new.left(cut))
		check(SaveFile.new(at).read().save_id == "old", "ended after %d letters, the last good home opens" % cut)
		_clean(at)
		_put(at + ".last", old)
		_put(at, new.left(cut))
		check(SaveFile.new(at).read().save_id == "old", "a file of %d letters is passed over for the one before" % cut)
	_clean(at)
	_put(at + ".last", old)
	_put(at + ".new", new)
	var file := SaveFile.new(at)
	check(file.read().save_id == "new", "ended between the two steps of taking the old one's place, the new one opens")
	check(file.write(_home("newer")) and SaveFile.new(at).read().save_id == "newer", "and it can be saved over")
	_clean(at)


## A home that could not be read used to be saved over with a new one, twice, and was gone.
func case_a_file_that_cannot_be_read_is_never_thrown_away() -> void:
	var at := "user://faults_files.json"
	_clean(at)
	_put(at, "not a home")
	_put(at + ".last", "nor this")
	var file := SaveFile.new(at)
	check(file.read().is_empty() and file.went == SaveFile.Went.UNREAD, "neither can be read")
	for i in 3:
		check(file.write(_home("begun")), "a new home is saved")
	check(file.kept().any(func(f: String) -> bool: return FileAccess.get_file_as_string(f) == "not a home"), "what could not be read is still there")
	_put(at, SaveFile.encode(_home("tomorrow")).replace("\"save_version\": 1", "\"save_version\": %d" % (SaveFile.CAN_READ + 1)))
	check(FileAccess.file_exists(at + ".last") and file.read().is_empty() and file.went == SaveFile.Went.NEWER, "a home from a later version is not opened, nor an older copy in its place")
	check(file.write(_home("begun")) and file.kept().any(func(f: String) -> bool: return "tomorrow" in FileAccess.get_file_as_string(f)), "nor lost")
	_clean(at)


func case_a_copy_of_each_of_the_last_days() -> void:
	var at := "user://faults_files.json"
	_clean(at)
	var file := SaveFile.new(at)
	file.build = "20261223.1"
	for day in 12:
		for save in 3:
			file.write(_home("one", (12 - day) * Homes.DAY - save).merged({"note": str(day)}))
	var names := file.kept().map(func(f: String) -> String: return f.get_file())
	check(names.filter(func(n: String) -> bool: return n.begins_with("day_")).size() == SaveFile.DAYS and names.size() == SaveFile.DAYS, "the last %d days are kept: %s" % [SaveFile.DAYS, names])
	file = SaveFile.new(at)
	file.build = "20261224.1"
	file.write(_home("one", Homes.DAY))
	check(file.kept().any(func(f: String) -> bool: return f.get_file().begins_with("before_") and SaveFile.decode(FileAccess.get_file_as_string(f)).note == "11"), "and the home from before a new build")
	_put(at, "")
	_put(at + ".last", "")
	check(not file.read().is_empty() and file.went == SaveFile.Went.BACK, "when both files are gone, an older day opens")
	_clean(at)


## The kept days give way one at a time, so that a phone with no room left goes on saving for as long as it can.
func case_kept_days_make_room() -> void:
	var at := "user://faults_files.json"
	_clean(at)
	var file := SaveFile.new(at)
	for day in 6:
		file.write(_home("one", (6 - day) * Homes.DAY).merged({"note": str(day)}))
	DirAccess.make_dir_absolute(at + ".new")
	for i in 9:
		check(not file.write(_home("one")), "there is no room")
	check(file.kept().size() == 2 and "\"4\"" in FileAccess.get_file_as_string(file.kept()[0]), "the last two days stay: %s" % [file.kept()])
	check(file.read().note == "5", "and so does the home")
	_clean(at)


## What was kept while the clock was a month ahead looked like the newest. So each day kept after that was thrown away at once,
## and a phone whose home was damaged went back to the oldest one there was.
func case_days_kept_while_the_clock_was_ahead() -> void:
	var at := "user://faults_files.json"
	_clean(at)
	var file := SaveFile.new(at)
	for day in 9:
		file.write(_home("ahead %d" % day, (day - 40.0) * -Homes.DAY - 80.0 * Homes.DAY))
	for old in file.kept():
		OS.execute("touch", ["-d", "+30 days", ProjectSettings.globalize_path(old)])
	for day in 4:
		file.write(_home("now %d" % day, (4 - day) * Homes.DAY))
	var newest := file.kept().slice(0, 4).map(func(f: String) -> String: return SaveFile.decode(FileAccess.get_file_as_string(f)).save_id)
	check(["now 0", "now 1", "now 2"].all(func(id: String) -> bool: return id in newest), "the days since are kept, and come first: %s" % [newest])
	_clean(at)


## Build 20261224.1014 took the floor above off a house from a newer build. A home that has something an older build would spoil
## says so, and every build leaves alone what it can't open.
func case_older_builds_leave_alone_what_they_would_spoil() -> void:
	var at := "user://faults_files.json"
	_clean(at)
	var home := Homes.full(sim.content)
	var file := SaveFile.new(at)
	file.write(home)
	check(int(file.read().save_version) == 9, "two plants on a square of a garden bed need the newest")
	var no_bed := home.duplicate(true)
	for plant: Dictionary in no_bed.home.plants:
		plant.erase("spot")
	check(SaveFile.version_of(no_bed) == 7, "living on the ground of a grown crab needs a new one")
	for list: Array in [home.home.items, home.home.plants]:
		for i in range(list.size() - 1, -1, -1):
			if Grown.is_new(House.down(Sim.tile_of(list[i]))):
				list.remove_at(i)
	file.write(home)
	check(int(file.read().save_version) == 2, "a home with a floor above needs a build that knows of it")
	check(int(HomeCopies.new().wrap(home, "iPhone").save_version) == 2, "and so does its copy in iCloud")
	home.home.items = home.home.items.filter(func(i: Dictionary) -> bool: return not House.is_house(i))
	file.write(home)
	check(int(file.read().save_version) == 1, "without one, any build may open it")
	for made: String in House.WALLS + House.ROOFS + House.SIDES:
		check(House.SINCE.has(made) or made in ["timber", "stone", "lime", "reed", "shingle", "tile", "thatch", "turf", "door", "window", "wall", "open"],
				"%s is newer than build 20261224.1014, which would put another in its place. Say in House.SINCE which save_version it needs" % made)
	var late := {}
	for id: String in sim.content.objects:
		if sim.content.layer_of(id) == Content.SOLID and not House.is_too_big(id) and (Sites.is_site(id) or ObjectModels.height(id) > House.TALL):
			late[id] = sim.content.size_of(id, 0)
	check(late == House.LATELY, "older builds took these from under a roof, so House.LATELY has to know them: %s" % [late])
	check(sim.content.objects.keys().filter(func(id: String) -> bool: return sim.content.layer_of(id) == Content.RIM and not Inner.is_wall(id)) == Rims.IDS, "and all edging is in Rims.IDS")
	var square := {"id": "house", "wall": "timber", "roof": "shingle", "sides": {}, "tile": [2, 2], "turn": 0, "uid": 900}
	for one: Array in [["flag", [2, 2], 0, 3], ["flag", [3, 2], 0, 1], ["photo_line", [0, 2], 0, 3], ["photo_line", [0, 2], 1, 1], ["photo_line", [2, 0], 1, 3], ["lighthouse", [1, 1], 0, 3], ["armchair", [2, 2], 0, 1],
			["log_edging", [2, 2], 0, 1], ["log_edging", [102, 2], 0, 3]]:
		check(House.stands_since({"home": {"items": [square, {"id": one[0], "tile": one[1], "turn": one[2]}]}}) == one[3], "%s at %s, turned %d, needs save_version %d" % one)
	check(House.stands_since({"home": {}, "rooms": {"1": {"items": [{"id": "pebble_edging"}]}, "2": 5}}) == 3, "and so does edging in a hut")
	for one: Array in [["painting", 1], ["hung_painting", 4], ["wall_lamp", 4], ["bunch_hook", 6], ["paper_lantern", 1], ["hung_paper_lantern", 6], ["hung_framed_painting", 6], ["coloured_window", 6], ["one_wall_shelf", 6], ["three_wall_shelf", 6]]:
		check(SaveFile.version_of({"home": {"items": [{"id": one[0], "tile": [1, 1], "turn": 0}]}}) == one[1], "%s needs save_version %d" % one)
	for one: Array in [[{}, 1], [{"look": {"tea": {"id": "tea_tray"}}}, 8]]:
		check(SaveFile.version_of({"home": {}, "rooms": {"1": {"items": [{"id": "dining_table"}.merged(one[0])]}}}) == one[1], "%s needs save_version %d" % one)
	check(SaveFile.version_of({"home": {"items": []}, "rooms": {"1": {"items": [{"id": "wall_lamp"}, {"id": "bunch_hook"}]}}}) == 6, "and in a room too, whatever else hangs there")
	var walls: Array = sim.content.objects.keys().filter(func(id: String) -> bool: return sim.content.layer_of(id) == Content.WALL and not Hanging.is_hung(id))
	walls.sort()
	var known: Array = ["wall_hanging", "wall_lamp", "towel_rail", "curtains"] + Hanging.LATELY.filter(func(id: String) -> bool: return not Hanging.is_hung(id))
	known.sort()
	check(Hanging.CAN.filter(func(id: String) -> bool: return Hanging.MARK + id not in Hanging.LATELY) == ["painting", "picture_frame", "large_picture_frame", "harbour_clock", "mirror", "keepsake_shelf"], "nor do they know of anything new that stands on the floor and hangs as well")
	check(walls == known, "older builds would take a new thing down from a wall, so Hanging.LATELY has to know it: %s" % [walls])
	_clean(at)


## A home that somebody has kept for years, with hundreds of pots, pictures on every wall and all that ever happened in it.
func case_a_very_large_home() -> void:
	var at := "user://faults_files.json"
	_clean(at)
	var home := Homes.full(sim.content)
	var bytes := Crypto.new()
	for i in 5000:
		home.events.append({"t": 1.7e9 + i * 3600.0, "type": "picked", "id": "pigface"})
	for i in 600:
		home.bag.stored_items.append({"id": "clay_pot", "from_place": "long_sand", "skin": null, "look": {"rings": range(12).map(func(r: int) -> Array: return [snappedf(r * 0.02, 0.001), snappedf(0.1 + sin(i + r) * 0.05, 0.001)])}})
	home.paintings = range(120).map(func(i: int) -> Dictionary: return {"id": "p%d" % i, "w": 24, "h": 18, "dabs": Marshalls.raw_to_base64(bytes.generate_random_bytes(864))})
	home.paintings_made = 120
	var from := Time.get_ticks_msec()
	check(SaveFile.new(at).write(home), "it is saved")
	var took := Time.get_ticks_msec() - from
	var whole := SaveFile.encode(SaveFile.decode(SaveFile.encode(home)))  # Where 0.0 has become 0.
	check(SaveFile.encode(SaveFile.new(at).read()) == whole, "and read back the same")
	var copies := HomeCopies.new()
	copies.from_notes({})
	var copy := copies.wrap(home, "iPhone")
	var text := JSON.stringify(copy)
	print("a home of %d KB, saved in %d ms, is %d KB in iCloud" % [whole.length() / 1000, took, text.length() / 1000])
	check(copies.to_remove(copy, text.length()) != null, "there is room for it in iCloud")
	check(SaveFile.encode(HomeCopies.open(HomeCopies.read(text))) == whole, "and it comes back from there the same")
	_clean(at)


# --- What the player sees ----------------------------------------------------------------------------------------


func case_a_home_that_cannot_be_read_just_now() -> void:
	await open_home(Homes.early())
	main.save()
	var whole := FileAccess.get_file_as_string(path)
	_clean(path)
	_put(path, "locked")
	main.swap_home(0.0)
	sim = main.sim
	await until(func() -> bool: return button(main.words.saving.try_again) != null, "the player is told")
	for i in 4:
		main.save()
	check(FileAccess.get_file_as_string(path) == "locked", "nothing is written over it meanwhile")
	await tap_at(Vector2(195, 200))
	await wait(2.0)
	check(button(main.words.saving.try_again) != null, "and it stays until there is an answer")
	_put(path, whole)
	await press(main.words.saving.try_again)
	await wait(2.0)
	sim = main.sim
	check(main.mode == main.Mode.HOME and sim.state.crab.place == Homes.early().crab.place, "once it can be read it opens")
	_clean(path)
	_put(path, "locked")
	main.swap_home(0.0)
	sim = main.sim
	await until(func() -> bool: return button(main.words.saving.new_for_now) != null, "the player is told again")
	await press(main.words.saving.new_for_now)
	check(main.mode == main.Mode.WAKING and main.save_file.read().save_id == sim.state.save_id, "a new home begins, and is saved")
	check(main.save_file.kept().any(func(f: String) -> bool: return FileAccess.get_file_as_string(f) == "locked"), "with the old one put aside")
	_clean(path)


## Starting again in the same sitting said once more that the old home could not be read, and saved nothing of the new one.
func case_starting_again_says_nothing_of_the_home_before() -> void:
	main.save_file.kept()
	_clean(path)
	_put(path, "locked")
	main.swap_home(0.0)
	await until(func() -> bool: return button(main.words.saving.new_for_now) != null, "the player is told")
	await press(main.words.saving.new_for_now)
	main.start_again()
	sim = main.sim
	check(not main.keeper.holding and main.save_file.read().get("save_id") == sim.state.save_id, "the new home is saved")
	await wait(2.0)
	check(not main.hud.is_open(), "and nothing is asked")
	main.save_file.went = SaveFile.Went.BACK
	main.start_again()
	sim = main.sim
	await wait(2.0)
	check(not main.hud.is_open(), "nor said of an older one that was opened")
	main.keeper.holding = false
	main.hud.close()
	_clean(path)


func case_a_full_phone() -> void:
	await open_home(_settled())
	main.save_file.kept()  # Which waits for the last one to be written.
	DirAccess.make_dir_absolute(path + ".new")  # Nothing can be written there now.
	sim.scratch()
	await until(func() -> bool: return main.hud.is_open() and on_panel().begins_with(main.words.saving.no_room.left(30)), "the player hears that the phone is full")
	await press(main.words.saving.all_right)
	await wait(20.0)
	check(not main.hud.is_open(), "once, not over and over")
	check(main.save_file.read().save_id == sim.state.save_id, "the last good save is still there")
	DirAccess.remove_absolute(path + ".new")
	# A try that began while there was no room can still be going on beside the game, and says so a moment later.
	var saved := func() -> bool: return not sim.dirty and not main.save_file.is_writing() and main.save_file._news.is_empty()
	await until(saved, "it saves by itself once there is room")
	check(int(main.save_file.read().crab.scratches) == int(sim.state.crab.scratches), "with everything since")


func case_the_home_before_starting_again_can_be_opened() -> void:
	await open_home(_settled())
	main.start_again()
	sim = main.sim
	check(main.mode == main.Mode.WAKING, "a new home begins")
	main.open_settings()
	await press("Your homes")
	var there := buttons().filter(func(b: Button) -> bool: return b.text.begins_with("Biscuit"))
	check(there.size() == 1, "the old one, once, is in Settings, under Your homes: %s" % [buttons().map(func(b: Button) -> String: return b.text)])
	if there.size():
		await press(there[0].text)
		await press(main.words.backup.earlier)
		check(buttons().size() == 3, "as it was yesterday too: %s" % [buttons().map(func(b: Button) -> String: return b.text)])
		await press("Back")
		await press("Go to Biscuit's home")
		sim = main.sim
		check(main.mode == main.Mode.HOME and sim.state.crab.name == "Biscuit", "and opens from there")
	_clean(path)


# --- Damaged pieces ----------------------------------------------------------------------------------------------


func case_sound_homes_are_left_as_they_are() -> void:
	for h: Dictionary in [Homes.new_home(sim.content), Homes.early(), Homes.full(sim.content)]:
		var was := SaveFile.encode(h)
		var said := Mend.home(h, sim.content, GameClock.time())
		check(said.is_empty() and SaveFile.encode(h) == was, "nothing to mend: %s" % said)


## One wrong piece anywhere could stop the home from opening, for good. ALL=1 tries every piece, which takes minutes.
func case_any_piece_can_be_missing_from_the_game() -> void:
	await open_home(Homes.full(sim.content))
	main.save()
	var whole := FileAccess.get_file_as_string(path)
	var places := []
	_pieces(JSON.parse_string(whole), [], places)
	places.shuffle()
	for where: Array in places if OS.has_environment("ALL") else places.slice(0, 12):
		var home: Dictionary = JSON.parse_string(whole)
		var part: Variant = home
		for step: Variant in where.slice(0, -1):
			part = part[step]
		if part is Array:
			part.remove_at(where[-1])
		else:
			part.erase(where[-1])
		_put(path, JSON.stringify(home))
		main.swap_home(0.0)
		sim = main.sim
		main.hud.close()
		main.keeper.holding = false
		await wait(1.0)
		check(main.mode in [main.Mode.HOME, main.Mode.WAKING], "without %s the home opens" % [where])
		for line in ear.all():
			failures.append("without %s: %s" % [where, line.left(400)])
	_clean(path)


func case_any_piece_can_be_wrong() -> void:
	var whole := SaveFile.encode(Homes.full(sim.content))
	var places := []
	_pieces(JSON.parse_string(whole), [], places)
	places.shuffle()
	var tried := places.size() if OS.has_environment("ALL") else 60
	for where: Array in places.slice(0, tried):
		_go_wrong(whole, where)


## That piece missing, and as everything it can't be: the home is mended, and the days go on in it, even back.
func _go_wrong(whole: String, where: Array) -> void:
	for wrong: Variant in ["gone", null, "x", -1, {}, []]:
		var home: Dictionary = JSON.parse_string(whole)
		var part: Variant = home
		for step: Variant in where.slice(0, -1):
			part = part[step]
		if wrong is String and wrong == "gone":
			if part is Array:
				part.remove_at(where[-1])
			else:
				part.erase(where[-1])
		else:
			part[where[-1]] = wrong
		var state := SaveFile.decode(JSON.stringify(home))
		if state.is_empty():
			continue
		var now := GameClock.time()
		var trial := Sim.new(sim.content, 7)
		Mend.home(state, sim.content, now)
		trial.resume(state, now)
		trial.tick(now + 60.0)
		trial.tick(now - 7200.0)
		trial.tick(now + 30.0 * Homes.DAY)
		for line in ear.all():
			failures.append("with %s as %s: %s" % [where, wrong, line.left(400)])


## How far somebody's story has come outlives a date that can't be read.
func case_a_story_keeps_its_place() -> void:
	var rules := Sim.new(sim.content, 7)
	var home := _lived_in()
	home.neighbours.norris.merge({"told": {"met": "x", "wants": null}, "choice": {"a": 1, "b": "yes"}, "said": {"a": []}, "did": {"a": 4, "b": [1.0]}}, true)
	rules.resume(home, GameClock.time())
	check(Named.step(rules, "norris") == 2 and Named.is_told(rules, "norris", "wants"), "what was told stays told")
	check(Named.chosen(rules, "norris", "a") == "" and Named.chosen(rules, "norris", "b") == "yes", "and a sound answer is kept")


## The same for what isn't in a home that nobody has played in yet: rooms, what grows back ashore, somebody on the crab.
func case_any_newer_piece_can_be_wrong() -> void:
	var whole := SaveFile.encode(_lived_in())
	var home: Dictionary = JSON.parse_string(whole)
	var places := []
	for part: String in ["rooms", "links", "crosses", "revive", "fields", "bay", "rack", "deck", "shop", "swamp", "unfold", "sleep", "ledge", "shell", "fruits", "swaps", "wild", "cuttings", "wild_fruit", "wildlife", "kitchen", "favours", "folk", "paintings", "colours", "patterns_utc", "quiet", "sayings", "berg", "kin", "hoard", "friends", "neighbours", "layouts", "guests", "fishing", "sea_finds", "tea", "flowers", "pack", "packs", "packed", "washed", "along", "album", "lenses", "player_id", "options", "story", "post"]:
		places.append([part])
		_of(home[part], [part], places)
	_of(home.places.long_sand.picked, ["places", "long_sand", "picked"], places)
	var worn: int = home.wardrobe.items.size() - 1
	_of(home.wardrobe.items[worn], ["wardrobe", "items", worn], places)
	places.append(["wardrobe", "loved"])
	var nest: int = home.bag.stored_items.find_custom(func(i: Dictionary) -> bool: return i.id == "clay_nest" and i.has("egg"))
	_of(home.bag.stored_items[nest], ["bag", "stored_items", nest], places)
	places.append_array([["places", "long_sand", "picked"], ["paintings_made"], ["hope"]])
	places.shuffle()
	for where: Array in places if OS.has_environment("ALL") else places.slice(0, 20):
		_go_wrong(whole, where)


## A game for the cafe table, part of the way.
func _laid(id: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var fresh := Sim.new(sim.content, 7)
	fresh.start_new(GameClock.time())
	var s := TableGames.begin(id, [0, 1], fresh, 1, rng)
	while not TableGames.is_over(s) and (id == "tiles" or int(s.n) < 5):
		var place := TableGames.whose(s, [0, 1])
		TableGames.play(s, place, TableGames.RULES[id].think(s, place, rng), rng)
	return s


## A home with something in each of the parts that came later.
func _lived_in() -> Dictionary:
	var now := GameClock.time()
	var rules := Sim.new(sim.content, 7)
	rules.resume(Homes.full(sim.content), now)
	var h := rules.state
	var corner := Content.rect_of("room_hut").position
	h.shell = {"nth": 2, "moved_utc": now - 90.0, "paint": ["plum", "taro", "sky_daisy"], "steps": {"terrace_2": 1, "terrace_9": -2}, "old": {"paint": ["sea", "sun"], "terraces": ["terrace_1", "terrace_4"], "in": ["mapmaker"]}}
	h.home.terraces = Shell.SECOND.keys()
	h.bay = {"mine": 5, "size": 2, "grown_utc": now - 50.0, "kept": {"4": {"size": 3, "paint": ["rust", "slate"]}}, "first": {"3": {"on": "2_3", "t": now - 900.0}, "5": {"on": "4_1", "t": now - 9000000.0}}, "at": {"3": {"2_3": {"id": "pigface", "t": now - 900.0, "from": "long_sand", "cared": 0}}, "5": {"4_1": {"id": "pigface", "t": now - 9000000.0, "gift_utc": now + 90.0}}}}
	h.story = {"began": {"0": 0.0, "1": now - 80.0}, "ended": {"0": 0.0}, "jobs": {"pocket_bed": {"n": 1, "asked": true, "left": true, "at": [4, 6]}, "pocket_drink": {"n": 1, "spots": [0]}, "tidy": {"n": 2, "chose": 1}, "packing": {"n": 1, "mine": [4, 9]}}}
	h.hoard = {"pegs": 2, "visit": 9}
	h.post = {"came": true, "cards": [{"p": "1790000000000", "by": "n_wren"}]}
	h.options = {"text": 1.2, "still": true, "loud_nature": 0.5, "bells": {"visit": true, "gift": false, "radio": true}}
	h.pack = {"driftwood": 2, "stone": 1}
	h.along = {"cost": {"driftwood": 3, "stone": 2}, "what": "plough"}
	h.packs = {"backpack": true}
	h.packed = {"chosen": true}
	h.washed = {"uncommon": 2, "rare": 5, "once_in_a_tide": 40}
	h.places.long_sand.merge({"lies": 77, "find": {"id": "k_cowrie", "rarity": "rare", "taken": false}}, true)
	if h.creatures.get("crablets") is Dictionary:
		h.creatures.crablets.stands = [4, 5]
	h.lenses = {"have": ["long"], "shot_utc": {"owl": now - 60.0, "gecko": now - 50.0}, "on": "long", "at": {"long": 210.0, "kit": 50.0}}
	h.wardrobe.items[-1].merge({"marks": "earth", "wet": 90.0, "wet_utc": now - 5.0, "scent": "pigface", "aired": true, "whose": "crab:1", "of": 1}, true)
	h.fishing = {"along": true, "bucket": [{"id": "sand_whiting", "cm": 28.0, "place": "long_sand", "light": "dawn", "t": now - 60.0}],
		"best": {"mulloway": {"cm": 84.0, "place": "long_sand", "light": "dusk", "t": now - 90.0}}, "first": {"mulloway": {"place": "long_sand", "light": "dusk", "t": now - 90.0}}, "dry": 2, "n": 9, "told": {},
		"giant": {"id": "mulloway", "cm": 128.0, "place": "long_sand", "light": "dusk", "t": now - 30.0}, "hauled": {"mulloway": 121.0}}
	h.sea_finds = {"lump": {"id": "washed_tin", "n": 1, "in": "bag", "rubbed": "01".repeat(SeaFinds.ACROSS * SeaFinds.DOWN / 2), "look": {"handle": "reeds"}},
		"made": {"diver_helmet": {"n": 1, "t": now - 900.0}}, "last_utc": now - 900.0, "special_utc": now - 900.0, "told": {"washed_trumpet": 3, "heavy": true}, "looks": {"washed_trumpet": {"split": "copper"}, "washed_bell": {"bracket": "copper", "pull": "rope"}}}
	h.bag.stored_items.append({"id": "ship_anchor", "from_place": "long_sand", "skin": null, "look": {"ring": "rope", "stock": "planks", "polish": "wax"}})
	h.bag.stored_items.append({"id": "diver_helmet", "from_place": "long_sand", "skin": null, "look": {"window": "glass", "handle": "reeds"}})
	h.layouts = {"garden": [{"t": now - 90.0, "line": Layouts.line(rules)}], "1": [{"t": now - 80.0, "line": "bed_roll,%d,%d,0,8000,;" % [corner.x, corner.y]}]}
	h.rooms["1"] = {"items": [{"id": "bed_roll", "from_place": "long_sand", "skin": null, "uid": 8000, "tile": [corner.x, corner.y], "turn": 0},
		{"id": "hung_painting", "from_place": "long_sand", "skin": null, "look": {"painting": "p1"}, "uid": 8003, "tile": [corner.x, corner.y], "turn": 3},
		{"id": "wall_hanging", "from_place": "long_sand", "skin": "pigface", "look": {"woven": "sun"}, "uid": 8004, "tile": [corner.x, corner.y], "turn": 0},
		{"id": "sofa", "from_place": "long_sand", "skin": "pigface", "uid": 8005, "tile": [corner.x + 1, corner.y + 2], "turn": 0},
		{"id": "inner_wall", "from_place": "long_sand", "skin": null, "look": {"door": true}, "uid": 8006, "tile": [corner.x + 1, corner.y + 1], "turn": 0}], "plants": [], "terraces": ["room_hut"], "next_uid": 8007, "style": 0, "floor": 1, "curtains": true}
	h.bag.stored_items.append({"id": "tiled_table", "from_place": "long_sand", "skin": null, "look": {"lay": TileLay.ready(1, [])}, "parts": [{"id": "clay_tile", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("tiles"), "glaze": "white"})}]})
	h.bag.stored_items.append({"id": "canopy_bed", "from_place": "long_sand", "skin": null, "look": {"stripes": ["pigface", "white"]}, "parts": [{"id": "patchwork", "from_place": "long_sand", "skin": null, "sewn": SewingModels.SAMPLE}]})
	h.bag.stored_items.append({"id": "feeder", "from_place": "long_sand", "skin": null, "look": {"of": "clay", "paint": "pigface", "mark": "dots", "food": ["taro", "taro"], "left": ["ginger"], "eats_utc": now + 900.0, "n": 3}})
	h.bag.stored_items.append({"id": "clay_nest", "from_place": "long_sand", "skin": null, "look": {"rings": Pottery.low(Pottery.lump()), "glaze": "", "bands": []}, "egg": true})
	h.bag.stored_items.append({"id": "clay_plate", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("plate", "japan"), "glaze": "white", "ware": "tobikanna"})})
	h.bag.stored_items.append({"id": "potters_wheel", "from_place": "long_sand", "skin": null, "look": {"clay": Pottery.tidy({"ware": "jun", "glaze": "white"}), "makes": "plate", "shapes": {"pot": Pottery.form("pot")}, "open": 1.0}})
	var jug := {"rings": Pottery.form("jug"), "glaze": "white", "ware": Glazes.of("bark", "glass", "kiln"), "over": Glazes.of("reeds", "shells", "kiln"), "lines": ["10203040"], "wax": ["20304050"]}
	h.pottery = {"lumps": 180, "again": 3, "book": {Glazes.of("bark", "glass", "kiln"): {"t": now - 50.0}}, "fires": [{"item": {"id": "clay_jug", "from_place": "long_sand", "skin": null, "look": Pottery.tidy(jug)}, "many": 1, "fire": "kiln", "walks": 2, "done_utc": now + 100.0}]}
	h.bag.stored_items.append({"id": "clay_jar", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("jar"), "glaze": "white"}), "stood_day": 3, "lodger": "moss"})
	h.bag.stored_items.append({"id": "hut", "from_place": "long_sand", "skin": null, "room": 1})
	var foot := Content.rect_of("room_cottage").position
	var head := Content.rect_of(Loft.LEVEL).position
	h.rooms["2"] = {"items": [{"id": "bed_roll", "from_place": "long_sand", "skin": null, "uid": 8008, "tile": [foot.x + 1, foot.y + 1], "turn": 0}], "plants": [], "terraces": ["room_cottage"], "next_uid": 8009, "style": 0, "stair": [foot.x, foot.y]}
	h.rooms["12"] = {"items": [{"id": "bed", "from_place": "long_sand", "skin": null, "uid": 8009, "tile": [head.x + 1, head.y + 1], "turn": 0}], "plants": [], "terraces": [Loft.LEVEL], "next_uid": 8010, "style": 1, "built": Loft.WALLS, "stair": [head.x, head.y]}
	h.bag.stored_items.append({"id": "cottage", "from_place": "long_sand", "skin": null, "room": 2, "built": Loft.WALLS, "given": {"driftwood": 2}})
	h.bag.stored_items.append({"id": "fruit_garland", "from_place": "long_sand", "skin": null, "look": {"dried": ["starfruit", "mango", "fig"]}})
	h.bag.stored_items.append({"id": "coloured_window", "from_place": "long_sand", "skin": null, "look": {"design": "crab"}})
	h.bag.stored_items.append({"id": "framed_painting", "from_place": "long_sand", "skin": null, "parts": [{"id": "painting", "from_place": "long_sand", "skin": null, "look": {"painting": "p1"}}]})
	h.bag.stored_items.append({"id": "pot_lamp", "from_place": "long_sand", "skin": null, "parts": [{"id": "clay_jug", "from_place": "long_sand", "skin": null, "look": Pottery.tidy(jug)}]})
	h.bag.stored_items.append({"id": "saw_bench", "from_place": "long_sand", "skin": null, "look": {"n": 3, "walks": 2, "done_utc": now + 100.0}})
	h.bag.stored_items.append({"id": "rope_walk", "from_place": "long_sand", "skin": null, "built": 2, "given": {"reeds": 3, "fibre": 4}, "look": {"n": 2, "walks": 2, "done_utc": now + 100.0}})
	h.bag.stored_items.append({"id": "leaf_heap", "from_place": "long_sand", "skin": null, "look": {"holds": 4, "soil": 2}})
	h.home.plants[0].rich = 2
	h.bag.stored_items.append({"id": "water_wheel", "from_place": "long_sand", "skin": null, "built": 4, "look": {"belt": 0}})
	h.bag.stored_items.append({"id": "bath_house", "from_place": "long_sand", "skin": null, "built": 4, "look": {"tiles": ["plain/white", "jun/white"], "milky": "salt", "milky_utc": now + 900.0}})
	h.bag.stored_items.append({"id": "sail_boat", "from_place": "long_sand", "skin": null, "built": 3, "look": {"sail": ["d9694a", "f6ead0"], "woven": ["ginger"]}, "parts": [{"id": "clay_tile", "from_place": "long_sand", "skin": null}]})
	h.bag.materials.merge({"planks": 7, "bricks": 4, "rope": 3, "ship_wheel": 1, "salt": 3})
	h.bag.stored_items.append({"id": "clay_bowl", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("bowl"), "glaze": "white"}).merged({"brine": {"walks": 2, "done_utc": now + 100.0}})})
	h.bag.stored_items.append({"id": "soap", "from_place": "long_sand", "skin": null, "look": {"scent": "pigface", "left": 2}})
	h.bag.stored_items.append({"id": "tune_box", "from_place": "long_sand", "skin": null, "look": {"notes": [0, 2, 4, -1, 7, 5, 3, 1]}})
	var cup := {"id": "clay_cup", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("cup"), "glaze": "white"})}
	h.bag.stored_items.append({"id": "tea_box", "from_place": "long_sand", "skin": null, "look": {"blend": "ginger+taro", "open": true}, "parts": [cup.duplicate(true), cup.duplicate(true)]})
	var shelf: Dictionary = h.home.items[h.home.items.find_custom(func(i: Dictionary) -> bool: return i.id == "cabinet")]
	shelf.pots = [{"at": 7, "thing": {"id": "clay_vase", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("pot", "japan"), "glaze": "white", "ware": "tobikanna"})}}]
	var stems := [{"id": "ginger", "turn": 0.4, "lean": 0.3, "long": 0.4, "bend": 0.1}, {"id": "k_blue_feather", "turn": 2.0, "lean": 1.0, "long": 0.1, "bend": -0.5}]
	shelf.pots[0].thing.look.stems = stems.duplicate(true)
	h.bag.stored_items.append({"id": "clay_bowl", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("bowl", "japan"), "glaze": "white", "ware": "tobikanna"}).merged({"stems": stems.duplicate(true)})})
	h.bag.stored_items.append({"id": "paper_lantern", "from_place": "long_sand", "skin": null, "parts": [{"id": "gift:pigface"}, {"id": "gift:ginger"}]})
	h.bag.stored_items.append({"id": "picnic_hamper", "from_place": "long_sand", "skin": null, "woven": ["ginger", "white"], "parts": [{"id": "clay_cup", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("cup"), "glaze": "white"})}, {"id": "clay_plate", "from_place": "long_sand", "skin": null}]})
	h.flowers = {"stems": 12, "back": {"pigface": 2}}
	var laid: Dictionary = h.home.items[h.home.items.find_custom(func(i: Dictionary) -> bool: return i.id in Meals.TABLES)]
	laid.look = (laid.look if laid.get("look") is Dictionary else {}).merged({"tea": {"id": "tea_tray", "from_place": "long_sand", "skin": "pigface"}}, true)
	h.home.next_uid = 8010
	h.places.long_sand.picked = {"patch_wood": now + 100.0, "patch_flower": now + 100.0}
	h.crosses = {"coral_daisy": now - 30.0, "blue_glory": now + 900.0}
	h.links = {"found": {"bees": now - 100.0}, "seed": {"id": "taro", "tile": [2, 2]}, "seed_utc": now - 50.0, "clouds": 1, "rain": false, "room": {"long_sand": 2}, "shells_utc": now - 10.0}
	h.revive = {"dunes": {"step": 1, "since_utc": now - 100.0, "planted": {"plot_1": {"id": "pigface", "t": now - 90000.0, "from": "long_sand", "cared": 1, "gift_utc": now + 50.0}, "plot_2": {"id": "sea_daisy", "t": now - 100.0}}}}
	h.rack = {"up": true, "wide": true, "wood": 3.4, "t": now - 500.0, "uid": 1}
	h.shop = {"stand": ["hoop_chair", "", "button_couch"], "left": 1, "back": false, "had": {"painted_drawers": 2, "stone": 1}, "walls": [["shells", 7], ["reeds", 3]]}
	h.deck = {"given": {"driftwood": 8, "fibre": 2}}
	h.fields = {"plough": true, "at": {"long_sand": {"rows": 2, "weed_utc": now + 500.0, "beds": {"0_0": {"id": "pigface", "t": now - 90000.0, "from": "long_sand", "cared": 1, "gift_utc": now + 50.0, "rich": true}, "1_3": {"id": "taro", "t": now - 100.0}}},
		"grass_shoulder": {"rows": 12, "wind_utc": now - 50.0, "beds": {"0_2": {"id": "banksia", "t": now - 100.0, "from": "grass_shoulder", "blown": true}, "6_13": {"id": "silver_grass", "t": now - 90000.0, "from": "grass_shoulder", "gift_utc": now + 50.0}, "11_11": {"id": "taro", "t": now - 100.0}}}}}
	h.swamp = {"look": 1, "visits": 2, "last_utc": now - 400.0, "been": false}
	h.unfold = {"walks": 2, "last_utc": now - 400.0, "known": {"field": {"t": now - 400.0}}}
	h.sleep = {"n": 3, "nights_utc": [now - 90000.0, now - 900.0, now - 900.0]}
	h.home.terraces = h.home.terraces.filter(func(id: String) -> bool: return id != "terrace_8")
	for part: String in ["items", "plants"]:
		h.home[part] = h.home[part].filter(func(t: Dictionary) -> bool: return not Content.TERRACE_RECTS.terrace_8.has_point(House.down(Sim.tile_of(t))))
	h.ledge = {"id": "terrace_8", "since_utc": now - 900.0, "given": {"bricks": 5, "glass": 2}, "seen": true, "walks": 3}
	h.fruits = {"own": ["mango", "fig"], "visit": 3, "gave": true}
	h.swaps = {"waiting": [{"id": "00ab00ab00ab00ab", "gave": [{"kind": "material", "id": "glass", "many": 2}], "want": [{"kind": "seed", "id": "taro", "many": 1}], "t_utc": now - 50.0}], "done": [{"id": "10ab00ab00ab00ab", "gift": {"kind": "seed", "id": "taro"}, "t_utc": now - 60.0}]}
	h.cuttings = {"middle": {"boronia": {"back_utc": now + 500.0}}, "river_mouth": {"beach_hibiscus": {"back_utc": now - 60.0}}}
	h.wild_fruit = {"long_sand": {"tree_14_11": {"back_utc": now + 500.0}, "tree_1_0": {"back_utc": now - 60.0}}, "dunes": {"tree_13_8": {"back_utc": now + 900.0}}}
	h.brought = {"norris": {"id": "coast_rosemary", "place": "sounding_caves", "given_utc": now - 90000.0, "heard": true}, "monty": {"id": "blue_glory", "place": "green_pool", "given_utc": now - 50.0, "heard": false}}
	h.wild = {"long_sand": {"patch_flower": {"t": now - 60.0, "grows_utc": now + 500.0}}, "river_mouth": {"patch_grass": {"t": now - 60.0, "grows_utc": null}, "tree_0_6": {"t": now - 60.0, "grows_utc": null},
		"tree_14_12": {"t": now - 60.0, "grows_utc": now + 500.0, "own": "taro"}, "patch_flower": {"t": now - 60.0, "grows_utc": null, "own": "lilly_pilly", "grown": true},
		"tree_4_12": {"t": now - 60.0, "grows_utc": null, "thing": {"id": "table", "from_place": "long_sand", "skin": null, "turn": 1, "holds": {"kind": "keepsake", "id": "float"}}},
		"tree_1_3": {"t": now - 60.0, "grows_utc": null, "thing": {"id": "picnic_hamper", "from_place": "long_sand", "skin": null, "turn": 1, "on": true, "woven": ["ginger"], "parts": [{"id": "clay_cup"}, {"id": "clay_bowl"}], "holds": {"kind": "dish", "id": "jam"}}}}}
	h.paintings = [{"id": "p1", "w": 24, "h": 18, "dabs": "AAAA"}]
	h.paintings_made = 1
	h.album = {"next": 3, "cards": [{"uid": 1, "t": now - 90.0, "what": "ride", "who": ["crab:1", "crab:2"], "words": "The best seat", "place": "home", "again": "{}"},
		{"uid": 2, "t": now - 60.0, "what": "habit", "who": ["wild:gecko"], "words": "Something in its eye", "place": "long_sand", "again": ""}]}
	h.colours = ["pigface", "banksia"]
	h.kitchen.merge({"jars": [{"dish": "jam_red", "left": 2, "item": {"id": "clay_jar", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("jar"), "glaze": "white"})}}], "last": "ginger_tea", "salted": {"ginger_tea": 1}, "last_good": "drink", "good_utc": {"drink": now + 900.0, "stew": now + 300.0}}, true)
	h.tea = {"n": 9, "blends": {"ginger": now - 60.0, "coast_rosemary+ginger": now - 40.0}, "kept": ["coast_rosemary+ginger"], "told": {"two": true}, "wet": ["ginger", "lilly_pilly"]}
	h.either = {"low_wall": true}
	for n: int in [1, 1, 2, 2]:
		h.bag.stored_items.append({"id": [RopePosts.ZIP, RopePosts.BASKET][n - 1], "from_place": "long_sand", "skin": null, "look": {"ropes": [n]}})
	h.bag.stored_items.append({"id": RopePosts.BASKET, "from_place": "long_sand", "skin": null, "look": {"ropes": [3, 4], "came": 1}})
	h.bag.stored_items.append({"id": Ladders.ID, "from_place": "long_sand", "skin": null, "look": {"came": 1}})
	h.wanted_parts = {"pot_lamp": ["clay_vase"]}
	h.bag.stored_items.append({"id": "low_wall", "from_place": "long_sand", "skin": null, "other": true})
	h.handy = {"seed:pigface": 2.3, "made:path": 1.0}
	h.recent = ["seed:taro", "gift:pigface"]
	h.tune = {"notes": [2, -1, 4, 5, 4, -1, 1, -1]}
	h.sayings = {"a": 1}
	h.postcards = {"border": "plain", "paper": "kraft", "told": ["kept"]}
	h.berg = {"place": "sounding_caves", "since_utc": now - 50.0, "until_utc": now + 5000.0, "next_utc": null, "taken": [0], "told": false, "asked": true, "waits": true, "said_in": false, "finds": ["fibre", "driftwood", "driftwood"]}
	for had: Dictionary in h.wardrobe.items.filter(func(i: Dictionary) -> bool: return i.get("who") == "animal:1"):  # Nobody has two of a kind on.
		had.at = "basket"
		had.erase("who")
	h.wardrobe.items.append({"uid": 880, "id": "knit_cowl", "dye": null, "runs": [["ginger", 20], ["silk.moonflower", 16]], "at": "friend", "who": "animal:1", "given_utc": now - 5000.0, "thanked": false, "line_uid": null, "peg": null, "hung_utc": null, "worn_utc": null})
	h.wardrobe.loved = ["biscuit"]
	h.wardrobe.items[-1].first_dye = "sea_daisy"
	h.wardrobe.items.append({"uid": 881, "id": "winter_coat", "dye": null, "woven": ["taro", "white"], "buttons": "clay", "lining": [["wool", 25], ["silk.ginger", 15]], "at": "line", "line_uid": 1, "peg": 3, "hung_utc": now - 50.0, "worn_utc": null})
	h.wardrobe.items.append({"uid": 882, "id": "shawl", "dye": null, "other": true, "woven": ["pigface"], "at": "basket", "line_uid": null, "peg": null, "hung_utc": null, "worn_utc": null})
	Wardrobe.arrive_in(rules, "crab:%d" % int(rules.crabs.out()[0].uid), "bow", "pigface")
	h.crabs.mine[0].merge({"skill": {"water": 9, "bring": 4, "seen": 3}, "rests_from_jobs": true}, true)
	h.crabs.merge({"watered_utc": now - 80.0, "brought_utc": now - 70.0, "sawn_utc": now - 60.0, "came_utc": now - 60.0, "corner": [5, 4]}, true)
	h.crabs.mine[-1].merge({"away": true, "out": false}, true)
	h.crabs.book.values()[0].waved = 1  # Waved off once, and not back yet.
	h.crabs.waiting.long_sand = {"kind": h.crabs.book.keys()[1], "glaze": 1, "from_utc": now - 60.0, "met": false, "shell": "", "again": true, "earned": true}
	h.wildlife = {"met_utc": {"quokka": now - 1000.0}, "last_utc": {"quokka": now - 1000.0}, "gentle_utc": {"quokka": now - 900.0}, "kinds": {"quokka": {"brown": 2}}, "lines": {"quokka": 1}, "dry": 1,
		"shots": {"quokka": {"brown": {"t_utc": now - 800.0, "pic": "1700000000000", "high": 0.3, "own": true}}}, "known": {"quokka": ["brown", "grey"]}, "looked_back": true}
	var little: Dictionary = Kin.USUAL.duplicate(true)
	little.merge({"uid": 1, "name": "Clover", "came_utc": now - 5000.0, "age": "young", "cared": 3, "want": "water", "moments": [{"what": "came", "t": now - 5000.0, "thing": ""}], "who": "little_one"}, true)
	h.kin = {"mine": [little], "next_uid": 2, "news": [{"uid": 1, "what": "grew", "thing": ""}], "came": true,
		"egg": {"parent": 1, "kind": "green", "nature": "jolly", "t": now - 500.0, "days": 1, "day": "2026-12-20", "done": true, "told": true}, "lays_utc": null}
	var asked: String = Favours.all().keys()[0]
	h.favours = {"asked": {asked: now - 5000.0}, "done": {asked: now - 100.0}, "told": {Folk.moments().keys()[0]: now - 5000.0}, "visit": 3, "owed": ["bench"]}
	var ride: String = Folk.rides().keys()[0]
	h.folk.aboard = [{"id": ride, "who": Folk.rides()[ride].who, "walks": 1, "visit": 80}]
	h.neighbours = {"norris": {"told": {"met": now - 9000.0, "wants": now - 100.0}, "days": 3, "last_day": "2026-12-20", "choice": {"later": "a"}, "at": "", "said": {"a": 2}, "did": {"later": [now - 50.0]}}}
	h.friends.seen = ["norris", "little_one"]
	h.friends.merge({"writes": true, "agreed": 1, "airs": true, "served": true, "pushes": true, "unread": ["0123456789abcdef"]}, true)
	var page := GuestBook.begin(rules, "n_fern", "moss", now - 90000.0)
	GuestBook.did(rules, page, "water")
	GuestBook.write(rules, page, {"n": 77, "s": "shell", "l": GuestBook.lines()[0][0]})
	GuestBook.leave(rules, 78, "n_pip", "crab", "", now - 80000.0)
	h.friends.on_way = [{"kind": "stored", "id": "stool", "item": {"id": "stool", "from_place": "long_sand", "skin": "pigface"}}, {"kind": "seed", "id": "taro"}, {"kind": "material", "id": "glass", "many": 4}, {"kind": "potted", "id": "taro", "plant": {"id": "taro", "stage": 1, "cared_this_stage": false, "stage_ready_utc": 60.0, "gift_ready_utc": null, "from_place": "long_sand", "planted_utc": now - 9000.0}}]
	h.friends.away = _with_friends(now)
	h.friends.along = {"id": "the-first-home", "past": {"the-first-home": now - 800.0}}
	h.friends.clay = Pottery.tidy({"makes": "bowl"})
	h.patterns_new = ["log_stool"]
	h.quiet = {"knitting": {"runs": [["ginger", 12], ["pigface", 8]], "wool": "pigface", "stitches": 3, "on": true, "shown": true, "told": true, "id": 2, "goal": 55, "done": false, "wears": 1,
		"more": [{"id": 1, "runs": [["sea_daisy", 55]], "stitches": 0, "goal": 55, "done": true}, {"id": 3, "runs": [["silk.ginger", 4]], "stitches": 0, "goal": 62, "done": false, "what": "knit_hat"}],
		"raw": {"wool": 30, "cotton": 20}, "balls": {"ginger": 12, "tweed.pigface": 30}, "total": 300, "counted": 5, "wish": "knit_jumper", "taught": ["knit_robe", "knit_collar"], "brushed": {"day": "2026-12-20", "who": ["animal:3"]}, "blankets": [{"uid": 1, "id": "knit_blanket", "runs": [["ginger", 160]], "on": 2, "was": 0}, {"uid": 2, "id": "knit_blanket", "runs": [["silk.ginger", 160]], "on": 0, "was": 2}]}, "suds": {"flower": "pigface", "uid": 1}, "lodging": {"stay": "long_sand 3"}, "mending": {"plates": ["wave", "heron"], "taken": [0], "found": ["wave", "heron", "crab_tree", "fox_boat"], "on": "crab_tree", "on_n": 2, "stop": "long_sand 3", "told": true,
			"open": true, "at": range(Plates.pieces(2)).map(func(i: int) -> Variant: return null if i == 0 else [0.1, 0.2]), "order": range(1, Plates.pieces(2))}, "brought": ["sand"], "sand": {"stop": "long_sand 1"}, "prints": {"at": 1}, "cup": {"seen": ["fish"]}, "lamps": {"aims": [1]}, "boathouse": {"told": 3.0, "bench": {"id": "bench", "from_place": "river_mouth", "skin": null}, "bench_at": 2}, "vanes": {"right": [1]},
		"cafe": {"had": {"cafe_coffee": 2}, "tip": {"who": "postie", "drink": "cafe_matcha"}}, "supper": {"n": 4, "called": 2, "cloth": 1, "likes": {"nell": ["shore_stew"], "sid": []}, "last": {"nell": 1}}, "outings": {"cafe": {"n": 2, "with": ["the-first-home"], "utc": now - 800.0}, "pages": [{"id": "kite", "utc": now - 700.0, "with": ["Wren"], "saw": ["sea_eagle"], "pics": ["1790000000000"], "came": [["nell", "shore_stew"]]}]},
		"coast_path": {"log": true, "walks": [{"utc": now - 900.0, "with": ["Wren"], "saw": ["bandicoot"], "pics": ["1790000000000"], "came": [["nell", "shore_stew"]]}]}}
	for item: Dictionary in h.home.items.filter(func(i: Dictionary) -> bool: return i.id in ["cabinet", "table"]):
		item.shows = ["k_button", "s_teapot"]
		item.spots = [2, 0]
		if item.id == "table":
			item.holds = {"kind": "gift", "id": "pigface"}
	for id: String in ["pantry", "picnic_blanket", "lantern", "dining_table", "dish_cupboard", "clay_bowl"]:
		if not h.home.items.any(func(i: Dictionary) -> bool: return i.id == id):
			h.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	for item: Dictionary in h.home.items + h.bag.stored_items:
		match item.id:
			"pantry": item.look = {"on": [{"kind": "dish", "id": "honey", "t": now - 50.0}, null]}
			"dining_table": item.look = {"on": [{"kind": "dish", "id": "honey", "t": now - 50.0, "ware": [3, 0]}, null, {"kind": "dish", "id": "honey", "t": now, "done": 1}, null]}
			"dish_cupboard": item.look = {"on": [{"kind": "keepsake", "id": "plate:wave:4", "t": now}, {"kind": "thing", "id": "clay_bowl", "t": now, "item": {"id": "clay_bowl", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({})}}]}
			"picnic_blanket": item.look = {"dishes": ["honey"]}
			"lantern": item.on = false
			"stool": item.look = {"photo": "1766000000123"}
	h.quiet.campfire = {"plays": 2, "tunes": [{"notes": [2, -1, 3, 4, -1, -1, 1, -1], "utc": now - 70.0, "with": ["n_wren"]}], "had": {"coal_parcels": 2}}
	h.quiet.carts = {"n": 3, "whole": 2, "had": {"fruit": 2, "cups": 1}, "paint": "teal", "lying": [{"w": "teapot", "s": 80.5, "u": 2.5}]}
	h.quiet.table = {"by": [{"with": ["n_wren"], "who": ["me", "n_wren"], "s": _laid("sowing"), "utc": now - 90.0}], "isles": [{"isle": IslandTiles.as_kept(_laid("tiles")), "with": ["Wren"], "utc": now - 60.0}], "n": {"tiles": 1}}
	return h


## Two friends whose homes can be visited, one of them with a present by the door, and somebody who has knocked.
func _with_friends(now: float) -> Dictionary:
	var shut := "s".repeat(Visits.SHUT_LONG)
	var code := Visits.code_for(shut)
	var others := range(4).map(func(i: int) -> String: return Visits.code_for("t%d" % i))
	return {"code": code, "lock": {"open": "o", "shut": shut}, "key": Visits.new_code(Visits.KEY_LONG), "door": {"0": {"code": others[0], "n": 4, "g": 3}}, "let_go": [others[3]], "next_uid": 3,
		"invites": [{"code": Visits.new_code(Visits.INVITE_LONG), "until_utc": now - 5.0, "over": true}, {"code": Visits.new_code(Visits.INVITE_LONG), "until_utc": now + 5000.0}],
		"turn": 3, "own": {"key": "k", "text": "t"}, "kept": true, "gate_utc": now - 60.0, "lapsed": true,
		"pals": [{"uid": 1, "code": others[0], "name": "n_fern", "since_utc": now - 9000.0, "slot": 2, "n": 5, "sent": 5, "tried": 5, "seen_utc": now - 90.0, "visited_utc": now - 80.0,
				"key": "k", "has": "h", "shut": shut, "inv": "i", "yes": {"key": "a", "text": "b"}, "bells": {"gift": "bell-1"}, "rung": 4, "rung_page": 2, "rang_utc": now - 70.0,
				"air": {"x": "a", "w": "0123456789abcdef0123456789abcdef"}, "air_out": {"key": "a", "text": "b"}, "mute": false, "lines": [{"n": 6, "at_utc": now - 60.0, "x": "locked"}], "heard": 3, "cards": [{"n": 6, "at_utc": now - 60.0, "r": "card-x", "x": "locked"}], "carded": 2, "aired_utc": now - 60.0, "rung_line": 6,
				"acts": [{"n": 4, "do": "gift", "gift": {"kind": "bundle", "id": "bundle", "holds": [{"kind": "seed", "id": "taro", "many": 3}, {"kind": "stored", "id": "bench"}]}, "tile": [2, 3],
					"own": [{"kind": "seed", "id": "taro", "many": 3}, {"kind": "stored", "id": "bench", "item": {"id": "bench", "from_place": "long_sand", "skin": null, "memory": "first_whale"}}]}, {"n": 5, "do": "water", "uid": 7, "stage": 1}]},
			{"uid": 2, "code": others[1], "name": "n_wren", "since_utc": now - 900.0, "slot": -1, "n": 1, "sent": 0, "tried": 0, "acts": [], "seen_utc": null, "visited_utc": null, "wait": true}],
		"knocks": [{"code": others[2], "name": "n_pip", "slot": 3, "shut": shut}], "prints": [{"tile": [2, 4], "from": 1, "crab": "", "t": now - 50.0, "until_utc": now + 5000.0}], "paired": [others[0]], "gone": ["door-x-1"], "given_up": [], "icloud": ["home-x", "bell-x"], "off_icloud": true,
		"back": [{"note": "door-y-1", "home": others[3], "to": 9, "slot": 1, "n": 3, "gift": {"kind": "seed", "id": "taro"}, "tile": [2, 4], "saved": now, "asked_utc": now}]}


## Every piece of what lies on things, of quiet things and of friends, wrong: what asks for it goes on, and what was whole is still there.
## ALL=1 tries each in every way, which takes minutes.
func case_damaged_things_friends_and_quiet_things() -> void:
	var rich := _lived_in()
	var said := Mend.home(rich.duplicate(true), sim.content, GameClock.time())
	check(said.is_empty(), "there is nothing to mend: %s" % said)
	var whole := SaveFile.encode(rich)
	var home: Dictionary = JSON.parse_string(whole)
	var places := [["patterns_new"], ["patterns_new", 0], ["berg", "finds", 0], ["berg", "taken", 0], ["kin", "mine", 0, "parents"]]
	for part: String in ["friends", "quiet"]:
		_of(home[part], [part], places)
	places.append(["friends", "away", "pals", 0, "acts", 1])
	_of(home.friends.away.pals[0].acts[1], ["friends", "away", "pals", 0, "acts", 1], places)
	for inside: Array in [["home", "items"], ["bag", "stored_items"]]:
		var had := {}
		for i: int in home[inside[0]][inside[1]].size():
			var item: Dictionary = home[inside[0]][inside[1]][i]
			if had.has(item.id) or item.id not in ["table", "cabinet", "pantry", "picnic_blanket", "lantern", "dining_table", "dish_cupboard", "soap", "tune_box", "tea_box", "clay_bowl", RopePosts.ZIP, RopePosts.BASKET, Ladders.ID]:
				continue
			had[item.id] = true
			for key: String in ["holds", "shows", "spots", "pots", "look", "on"]:
				if item.has(key):
					places.append(inside + [i, key])
					if item[key] is Array or item[key] is Dictionary:
						_of(item[key], inside + [i, key], places)
	check(places.size() > 90, "there is something in all of them: %d" % places.size())
	var wrongs := ["gone", null, "x", -1, {}, [], [3], {"kind": "gift"}]
	for n: int in places.size():
		var where: Array = places[n]
		for wrong: Variant in wrongs if OS.has_environment("ALL") else [wrongs[n % 8]]:
			home = JSON.parse_string(whole)
			var part: Variant = home
			for step: Variant in where.slice(0, -1):
				part = part[step]
			if wrong is String and wrong == "gone":
				if part is Array:
					part.remove_at(where[-1])
				else:
					part.erase(where[-1])
			else:
				part[where[-1]] = wrong
			var state := SaveFile.decode(JSON.stringify(home))
			var now := GameClock.time()
			Mend.home(state, sim.content, now)
			check(Mend.home(state, sim.content, now).is_empty(), "with %s as %s, once is enough" % [where, wrong])
			if where[0] == "home" or where[0] == "bag":
				check(state.home.items.size() == home.home.items.size(), "with %s as %s, everything still stands" % [where, wrong])
			var trial := Sim.new(sim.content, 7)
			trial.resume(state, now)
			trial.tick(now + 60.0)
			_ask_all(trial, now)
			for line in ear.all():
				failures.append("with %s as %s: %s" % [where, wrong, line.left(400)])


## What the game asks of a home for the things in it, its friends and what is quiet.
func _ask_all(s: Sim, now: float) -> void:
	Guide.ideas(s, now)
	Patterns.fresh(s)
	Berg.has_keepsake(s, "k_old_mitten")
	Berg.lying(s, true)
	for item: Dictionary in Rooms.items(s) + s.state.bag.stored_items:
		Sim.look_key(item)
		s.is_on(item)
		Shelf.spots(item)
		Friends.story_of(item)
		for each: Variant in Holds.on(item):
			if each != null:
				Holds.is_dry(each, now)
				Meals.tidy(each)
				Meals.ware_of(s, each)
		if item.id in Meals.TABLES or item.id == Meals.CUPBOARD:
			FurnitureModels.state(item, s)
	Meals.sweep(s)
	Plates.at_tray(s)
	Plates.here(s)
	Plates.waiting(s)
	Plates.lay_next(s)
	FerryHouse.is_lit(s)
	FerryHouse.after(FerryHouse.place(s), true)
	var knitted := Calm.part(s, "knitting")
	for piece: Dictionary in Scarves.all(knitted) + [Scarves.worn(knitted)]:
		Scarves.left(piece)
		Scarves.wools(piece)
		Scarves.is_worn(knitted, piece)
		if Scarves.rows(piece) > 0:
			ScarfSide.picture(piece.runs, Scarves.rows(piece), Scarves.rows(piece) + 3, 9, "ginger")
	Knitted.open_patterns(knitted)
	Knitted.to_ask(s, knitted)
	Knitted.ahead(knitted)
	Knitted.balls(knitted)
	Fleece.wish(s)
	Fleece.have(s)
	Fleece.step(s, now)
	Fleece.stroke(s, Kin.USUAL.merged({"uid": 9}, true), now)
	Knitted.for_tweed(knitted)
	Blankets.gather(s)
	for b: Dictionary in Blankets.items(s):
		Knitted.code(b)
		Scarves.rows(b)
		Wardrobe.about(b.id)
	for item: Dictionary in Wardrobe.items(s):
		if Knitted.is_knitted(str(item.get("id", ""))):
			Knitted.code(item)
			Wardrobe.colour_of(item)
	for c: Dictionary in Kin.mine(s):
		Young.of(s, c)
	Calm.moved(s, "long_sand 1")
	Visits.shift(s, -60.0)
	Visits.gate_of(s)
	Visits.prints(s, now)
	Visits.who_is_home(s, now)
	Visits.without_key(s)
	for pal: Dictionary in Visits.pals(s):
		Visits.called(s, pal)
		Visits.note(s, pal, {})
		Visits.can_leave_gift(pal)
		Visits.opens(pal, {"at": ""})
		Visits.has_yes(pal, {"yes": "", "at": ""})
		Visits.take_read(s, pal, {"read": {}})
	for b: Dictionary in Visits.of(s).back.duplicate():
		Visits.can_tell(s, b, {}, now, now)
		Visits.bring_back(s, b, {})
	for k: Dictionary in Visits.knocks(s).duplicate():
		Visits.let_in(s, k.code, now)
	Visits.tired_of_waiting(s, now, Visits.pals(s).map(func(p: Dictionary) -> int: return int(p.uid)))
	Visits.nobody_at(s, 3)
	Friends.bring_all_back(s)
	Visits.stop(s)
	Visits.records(s)


## A present whose record can't be read is in the satchel again, and the friends beside a damaged one stay.
func case_presents_outlive_a_damaged_record() -> void:
	var home := _lived_in()
	home.friends.on_way[0].erase("kind")
	home.friends.away.pals[0].acts[0].erase("n")
	home.friends.away.pals[1].erase("uid")
	home.friends.away.back[0].erase("home")
	home.friends.away.code = 4
	var had := [_stored(home, "bench"), int(home.bag.seeds.get("taro", 0)), Visits.code_for(home.friends.away.lock.shut)]
	Mend.home(home, sim.content, GameClock.time())
	check(home.friends.on_way.size() == 4 and home.friends.on_way[0].kind == "stored" and home.friends.on_way[0].item.skin == "pigface", "what is on its way is known by what it is")
	check(_stored(home, "bench") == had[0] + 1 and int(home.bag.seeds.taro) == had[1] + 4, "both presents are in the satchel, one with three seeds in it")
	check(home.friends.away.pals.size() == 2 and int(home.friends.away.pals[1].uid) == 3 and int(home.friends.away.next_uid) == 4, "and both friends are there, each with a number of their own")
	check(home.friends.away.code == had[2], "the code is the one that goes with the lock")


func _stored(home: Dictionary, id: String) -> int:
	return home.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == id).size()


## What hung on a wall that is gone lies in the satchel under its own name. Called hung_ it counted as none and stayed there for good.
func case_what_hung_can_be_put_out_again() -> void:
	var home := _settled()
	home.home.items = []
	home.home.plants = []
	var one := func(id: String, more := {}) -> Dictionary: return {"id": Hanging.MARK + id, "from_place": "long_sand", "skin": null}.merged(more)
	home.bag.stored_items = [one.call("mirror")]
	home.home.items.append(one.call("harbour_clock", {"uid": 900, "tile": [3, 3], "turn": 0}))
	home.rooms = {"1": {"terraces": ["room"], "items": [one.call("picture_frame", {"uid": 901, "tile": null, "turn": 0})], "plants": [], "style": 0}}
	Mend.home(home, sim.content, GameClock.time())
	var rules := Sim.new(sim.content, 3)
	rules.resume(home, GameClock.time())
	for id: String in ["mirror", "harbour_clock", "picture_frame"]:
		check(rules.stored_count(id) == 1, "a %s can be put out again: %s" % [id, rules.state.bag.stored_items])


## A dish on a table that can't be read used to stop the drawing of everything after it.
func case_a_damaged_table_hides_nothing() -> void:
	for wrong: Variant in ["x", {}, {"kind": "gift"}]:
		var home := _settled()
		var spot := Vector2i.ZERO
		var rules := Sim.new(sim.content, 7)
		rules.state = home
		for x in 8:
			for y in 8:
				if rules.can_place("table", Vector2i(x, y), 0):
					spot = Vector2i(x, y)
		home.home.items.push_front({"uid": int(home.home.next_uid), "id": "table", "from_place": "long_sand", "skin": null, "tile": [spot.x, spot.y], "turn": 0, "holds": wrong, "shows": wrong})
		home.home.next_uid = int(home.home.next_uid) + 1
		await open_home(home)
		check(main.home.things.size() == sim.state.home.items.size() + sim.state.home.plants.size() and thing("table").get("holds") == null, "with %s on the table all of it is drawn" % [wrong])


## What friends get of a home, because it can be seen at a visit. Anything new has to be named here and in Friends.for_friends.
const FRIENDS_GET := ["save_version", "last_seen_utc", "crab", "giant_scarf", "shell", "home", "creatures", "kin", "folk", "wardrobe", "cups_utc", "visit", "favours", "choices", "secrets", "places"]


## Friends get what they can see, and it is the same home as if they had got all of it.
func case_friends_get_what_they_can_see() -> void:
	var home := _lived_in()
	home.home.items.append({"id": "parcel", "uid": 7001, "tile": [5, 5], "turn": 0, "gift": {"kind": "seed", "id": "taro"}, "from": "n_fern"})
	home.choices.c_lamp = "dark"
	var out := Friends.for_friends(home)
	for part: String in out:
		check(part in FRIENDS_GET, "%s goes to friends' phones, and nobody has said that it may" % part)
	check(not out.has("handy"), "what the player reaches for is nobody else's business")
	check(not out.home.items[-1].has("gift"), "what is in a present stays a surprise")
	check(out.giant_scarf == "sea_daisy*55" and not out.has("quiet"), "of the knitting only what the giant crab wears: %s" % out.giant_scarf)
	home.giant_scarf = out.giant_scarf  # At home it lies with the knitting, which nobody else hears of.
	var content := Content.new()
	var there := Friends.tidy_visit(Party.unpack(Party.pack(out)), content)
	check(not there.is_empty() and SaveFile.encode(there) == SaveFile.encode(Friends.tidy_visit(Party.unpack(Party.pack(home)), content)), "nothing that can be seen is left out")


## What a newer build knows and this one doesn't is kept, and stops nothing.
func case_what_this_build_does_not_know_is_kept() -> void:
	var home := _lived_in()
	home.folk.aboard = [{"id": "later_ride", "who": "later_person", "walks": int(home.crab.walks), "visit": 80}]
	home.hope = "later:thing"
	home.revive.dunes.planted.plot_2 = {"id": "later_plant", "t": 1.7e9, "later": 3}
	home.revive.later_place = {"step": 5, "since_utc": 1.7e9, "planted": {}}
	home.fields.at.long_sand.beds["1_4"] = {"id": "later_plant", "t": 1.7e9, "later": 3}
	home.fields.at.later_place = {"rows": 9, "beds": {}}
	home.later_part = {"mine": [{"uid": 1, "came_utc": 1.7e9}]}
	home.bag.stored_items.append({"id": "later_bowl", "from_place": "long_sand", "skin": null, "look": {"full": true}})
	home.bag.seeds.later_plant = 2
	home.creatures.later_animal = {"step": "settled", "since_utc": 1.7e9, "home_uid": null}
	home.wardrobe.items.append({"uid": 900, "id": "later_hat", "dye": null, "at": "basket", "line_uid": null, "peg": null, "hung_utc": null, "worn_utc": null})
	home.wardrobe.next_uid = 901
	home.quiet.later = 3
	home.friends.away.later = 5
	home.friends.away.pals[0].later = "x"
	home.friends.away.pals[0].acts.append({"n": 6, "do": "later"})
	home.bag.stored_items[-1].holds = {"kind": "later", "id": "later", "more": 1}
	home.bag.stored_items[-1].later = [1]
	home.kin.mine.append({"uid": 50, "id": "tree_frog", "from": "settled", "creature": "later_frog"})
	home.kin.mine.append(Kin.USUAL.merged({"uid": 51, "id": "tree_frog", "from": "born", "creature": "later_frog", "came_utc": 1.7e9}, true).duplicate(true))
	home.kin.news = [{"uid": 1, "what": "job_from", "thing": "77"}]
	await open_home(home)
	await close_and_open(5.0)
	await close_and_open(30.0)
	var now: Dictionary = sim.state
	check(now.folk.aboard.any(func(s: Dictionary) -> bool: return s.id == "later_ride"), "somebody on the crab")
	check(int(now.revive.dunes.planted.plot_2.later) == 3 and int(now.revive.later_place.step) == 5, "what grows in a place that comes back")
	check(now.later_part.mine[0].uid == 1, "a part of the save")
	var bowl: Dictionary = now.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "later_bowl")[0]
	check(int(now.quiet.later) == 3 and int(now.friends.away.later) == 5 and now.friends.away.pals[0].later == "x" and now.friends.away.pals[0].acts.any(func(a: Dictionary) -> bool: return a.do == "later"), "what quiet things and friends keep")
	check(bowl.holds.kind == "later" and int(bowl.holds.more) == 1 and bowl.later.size() == 1, "what lies on a thing")
	check(Kin.by_uid(sim, 50).name != "" and Kin.by_uid(sim, 51).name != "", "somebody new in the garden has a name")
	check(sim.stored_count("later_bowl") == 1 and int(now.bag.seeds.later_plant) == 2, "things in the satchel")
	check(now.creatures.has("later_animal") and now.wardrobe.items.any(func(g: Dictionary) -> bool: return g.id == "later_hat"), "an animal and something to wear")


func _of(part: Variant, where: Array, out: Array) -> void:
	for key: Variant in part.keys() if part is Dictionary else (range(mini(1, part.size())) if part is Array else []):
		out.append(where + [key])
		_of(part[key], where + [key], out)


## Every place in the home where something is kept. Of a long list, the first two. Parts that core/mend.gd hasn't heard of
## are left to ALL=1, so that adding one doesn't fail this by chance.
func _pieces(part: Variant, where: Array, out: Array) -> void:
	if where.size() == 1 and where[0] not in Mend.ALWAYS and not Mend.SINCE.has(where[0]) and not OS.has_environment("ALL"):
		return
	var keys: Array = part.keys() if part is Dictionary else (range(mini(2, part.size())) if part is Array else [])
	for key: Variant in keys:
		out.append(where + [key])
		_pieces(part[key], where + [key], out)
