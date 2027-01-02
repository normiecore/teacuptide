extends "res://tests/faults.gd"
## The small note for each day played: only what changed, in a file of its own that is no part of the home, with a limit,
## one for each home, and gone when the home is deleted.
##   scripts/test.py day_record

const DAY := 86400.0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func a_home(id: String, things: Array) -> Dictionary:
	return {"save_id": id, "home": {"items": things.map(func(t: String) -> Dictionary: return {"id": t}), "plants": [{"id": "pigface"}]},
		"rooms": {"1": {"items": [{"id": "stool"}], "plants": []}}, "kitchen": {"recipes_utc": {"green_soup": 1.0}}, "patterns_utc": {}, "places": {"long_sand": {"visits": 2}, "dunes": {}}}


func fresh() -> DayRecord:
	var days := DayRecord.new()
	days.folder = "user://days_test_%d" % (randi() % 1000000)
	return days


func case_only_what_changed() -> void:
	var days := fresh()
	var now := 1798020000.0
	var told := []
	days.keep_out = func(at: String) -> void: told.append(at)
	check(DayRecord.summary(a_home("a", ["bench"])) == {"thing:bench": 1, "thing:stool": 1, "plant:pigface": 1, "dishes": 1, "patterns": 0, "places": 1}, "what is counted: %s" % DayRecord.summary(a_home("a", ["bench"])))
	check(days.note(a_home("a", ["bench"]), now) and days.days_of("a").is_empty(), "the first day begins from what is there, with nothing to say")
	check(told.size() == 1 and told[0].is_absolute_path(), "the folder is kept out of the phone's backup, once: %s" % [told])
	check(days.note(a_home("a", ["bench", "lamp", "lamp"]), now + 60.0) and days.days_of("a") == [{"day": Crabs.day_of(now), "changed": {"thing:lamp": 2}}], "two lamps more: %s" % [days.days_of("a")])
	check(not days.note(a_home("a", ["bench", "lamp", "lamp"]), now + 90.0), "nothing is written while nothing changes")
	days.note(a_home("a", ["bench"]), now + 120.0)
	check(days.days_of("a").is_empty(), "put away again the same day, and there is no note")
	days.note(a_home("a", ["lamp"]), now + 9.0 * DAY)
	check(days.days_of("a") == [{"day": Crabs.day_of(now + 9.0 * DAY), "changed": {"thing:lamp": 1, "thing:bench": -1}}], "nine days on there is one note, and not a word about the days between: %s" % [days.days_of("a")])
	days.note(a_home("a", ["lamp", "rug"]), now + 10.0 * DAY)
	check(days.days_of("a").size() == 2 and days.days_of("a")[1].changed == {"thing:rug": 1}, "the next day counts from where the last ended")
	var text := FileAccess.get_file_as_string(days.file_of("a"))
	check(not "away" in text and not "last_seen" in text and not "utc" in text, "no times in it but the days that have a note")
	var again := DayRecord.new()
	again.folder = days.folder
	again.note(a_home("a", ["lamp", "rug", "rug"]), now + 10.0 * DAY + 50.0)
	check(again.days_of("a").size() == 2 and again.days_of("a")[1].changed == {"thing:rug": 2}, "it carries on after the game was closed: %s" % [again.days_of("a")])


func case_one_for_each_home() -> void:
	var days := fresh()
	var now := 1798020000.0
	days.note(a_home("a", []), now)
	days.note(a_home("a", ["bench"]), now + 5.0)
	days.note(a_home("b", []), now + 10.0)
	days.note(a_home("b", ["rug"]), now + 15.0)
	check(days.days_of("a")[0].changed == {"thing:bench": 1} and days.days_of("b")[0].changed == {"thing:rug": 1}, "each home has its own, and the one that isn't open waits")
	days.note(a_home("a", ["bench", "lamp"]), now + 20.0)
	check(days.days_of("a")[0].changed == {"thing:bench": 1, "thing:lamp": 1}, "and goes on when it is opened again")
	days.forget_home("a")
	check(not FileAccess.file_exists(days.file_of("a")) and FileAccess.file_exists(days.file_of("b")) and days.days_of("a").is_empty(), "a deleted home's notes go with it, and only those")
	check(not days.note({"home": {}}, now), "a home without a name has none")


func case_it_has_a_limit_and_mends() -> void:
	var days := fresh()
	var now := 1798020000.0
	for i in DayRecord.DAYS + 30:
		days.note(a_home("a", range(i % 7).map(func(n: int) -> String: return "thing_%d" % n)), now + i * DAY)
	var kept := days.days_of("a")
	check(kept.size() <= DayRecord.DAYS and kept[-1].day == Crabs.day_of(now + (DayRecord.DAYS + 29) * DAY), "the oldest go first: %d" % kept.size())
	check(FileAccess.get_file_as_string(days.file_of("a")).length() <= DayRecord.BYTES, "and it stays small: %d" % FileAccess.get_file_as_string(days.file_of("a")).length())
	for broken: String in ["", "{", "[1, 2]", "{\"home\": \"a\", \"days\": 3}", "{\"home\": \"a\", \"start\": {}, \"at\": {\"x\": \"y\"}, \"days\": []}", "{\"home\": \"b\", \"start\": {}, \"at\": {}, \"days\": []}"]:
		var file := FileAccess.open(days.file_of("a"), FileAccess.WRITE)
		file.store_string(broken)
		file.close()
		var next := DayRecord.new()
		next.folder = days.folder
		check(next.days_of("a").is_empty(), "a broken one reads as none: %s" % broken)
		next.note(a_home("a", ["bench"]), now)
		check(next.note(a_home("a", ["bench", "rug"]), now + 5.0) and next.days_of("a").size() == 1, "and a new one begins: %s" % broken)
	check(DayRecord.summary({"home": 5, "rooms": [1], "kitchen": "x", "places": {"a": 3}}) == {"places": 0}, "a home that makes no sense counts as empty: %s" % DayRecord.summary({"home": 5, "rooms": [1], "kitchen": "x", "places": {"a": 3}}))


func case_it_is_no_part_of_the_home() -> void:
	await quiet_home([["bench", 5, 5]])
	main.days = fresh()
	sim.dirty = true
	main.save()
	var home: String = str(sim.state.save_id)
	check(FileAccess.file_exists(main.days.file_of(home)), "saving the home writes it")
	sim.state.kitchen.recipes_utc.green_soup = main.clock.now()
	sim.dirty = true
	main.save()
	check(main.days.days_of(home).size() == 1 and main.days.days_of(home)[0].changed == {"dishes": 1}, "a new dish today: %s" % [main.days.days_of(home)])
	var whole := SaveFile.encode(Rooms.whole(sim))
	check(not "thing:bench" in whole and not sim.state.has("days"), "none of it is in the home that is saved, copied or sent")
