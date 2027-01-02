extends SceneTree
## Friend codes, copies of homes and what visitors leave: the rules, between two homes and a shelf that stands in for iCloud.
##   godot --headless --path game -s res://tests/visits_test.gd

const NOW := 1766500000.0
const PretendLock := preload("res://tests/pretend_lock.gd")

var failures := PackedStringArray()
var content := Content.new()
var ann: Sim
var ben: Sim


## Anything the engine calls a script error, which a test would otherwise step over.
class Slips extends Logger:
	var said := []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			said.append("%s:%d %s %s" % [file.get_file(), line, code, rationale])


var slips := Slips.new()


func _initialize() -> void:
	OS.add_logger(slips)
	Visits.switched_on = true
	for test: String in ["codes", "old_home", "private", "pair", "glow", "round_trip", "found", "one_gift", "bundle", "made_gift", "no_room", "too_many", "goodbye", "stopping", "clock", "nonsense", "indoors", "tide", "same_beach", "alone", "wrong_types", "their_words", "only_seen", "strange_things", "full_home", "clock_put_back", "somebody_elses_place", "same_door_twice", "never_found", "other_account", "comes_back", "old_copy", "far_future", "newer_present", "huge_numbers", "friends_again", "how_often", "newer_copy", "newer_gift", "knocking", "nobody_answers", "turned_away", "both_knock", "keys", "friends_before", "gate_nonsense", "borrowed_code", "gone_meanwhile", "moved_knock", "given_up", "stopped_since", "guest_book", "codes_in_words", "invited", "invited_again", "invite_ends", "invite_withdrawn", "two_phones", "stopped_meanwhile", "invite_nonsense", "note_from_the_tablet", "locked_note", "words_once"]:
		ann = home("ann", "n_fern")
		ben = home("ben", "n_wren")
		var before := failures.size()
		call("test_" + test)
		for slip: String in slips.said.slice(0, 3):
			check(false, "%s: a slip in the rules, %s" % [test, slip])
		slips.said.clear()
		print(("ok      " if failures.size() == before else "FAILED  ") + test)
	for f in failures:
		printerr("FAILED: " + f)
	print("Visits test passed" if failures.is_empty() else "Visits test failed")
	quit(0 if failures.is_empty() else 1)


func check(good: bool, what: String) -> void:
	if not good:
		failures.append(what)


## A home from before there was any of this.
func home(who: String, name: String) -> Sim:
	var sim := Sim.new(content, hash(who))
	var state := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	state.save_id = "id-" + who
	state.crab.name = "Secret " + who
	sim.resume(state, NOW)
	sim.state.friends.name = name
	sim.crabs.data.mine.append({"uid": 1, "kind": "biscuit", "glaze": 0, "name": "Private " + who, "age": "little", "shell": "", "shared": 4, "out": true,
		"ready_utc": null, "for_uid": -1, "extra_day": "", "last_day": "", "met_utc": 0.0, "met_at": "long_sand"})
	Visits.take_lock(sim, PretendLock.new_lock())
	return sim


## Ben has typed Ann's code, and she has let him in. Returns [Ben's friend Ann, what Ann's phone made of his note].
func meet() -> Array:
	var pal := Visits.add_pal(ben, Visits.of(ann).code, "n_fern", NOW)
	Visits.greet(pal, NOW)
	pal.slot = 0
	deliver(pal)
	Visits.let_in(ann, Visits.of(ben).code, NOW)
	return [pal, deliver(pal)]


func deliver(pal: Dictionary, now := NOW) -> Dictionary:
	return Visits.read_note(ann, int(pal.slot), Visits.note(ben, pal, {"kind": "moss"}), now)


func copy() -> Dictionary:
	return Visits.read_copy(Visits.copy_of(ann), ben, Visits.of(ann).code)


func gate() -> Dictionary:
	PretendLock.lock_keys(ann)
	return Visits.read_gate(Visits.gate_of(ann), ben, Visits.of(ann).code)


## Somebody types somebody's code.
func knock(from: Sim, at: Sim) -> Dictionary:
	return Visits.knock(from, Visits.of(at).code, Visits.read_gate(Visits.gate_of(at), from, Visits.of(at).code), NOW)


## Ben looks at Ann's gate. Whether there was a key for him that he hadn't got.
func fetch_key(pal: Dictionary) -> bool:
	var g := gate()
	return Visits.is_theirs(ben, pal, g.shut) and Visits.has_yes(pal, g) and Visits.take_key(ben, pal, g, PretendLock.unlock(ben, g))


func through_disk(sim: Sim, now: float) -> Sim:
	var again := Sim.new(content, 3)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), now)
	return again


func test_codes() -> void:
	var seen := {}
	for i in 500:
		var code := Visits.new_code()
		check(code.length() == 9 and Visits.read_code(code) == code, "a new code is a code: " + code)
		seen[code] = true
	check(seen.size() == 500, "no two are the same")
	var code := Visits.new_code()
	check(Visits.read_code(Visits.written(code).to_lower()) == code, "small letters and spaces are fine")
	check(Visits.read_code(" " + code.insert(3, "-") + "\n") == code, "so are dashes")
	for i in 9:
		for letter: String in Visits.LETTERS:
			if letter != code[i]:
				var slip := code.substr(0, i) + letter + code.substr(i + 1)
				if Visits.read_code(slip) != "":
					check(false, "one wrong letter is noticed: %s for %s" % [slip, code])
	for bad: String in ["", "hello", code.left(8), code + "2", "AAAAAAAAA", "?".repeat(9)]:
		check(Visits.read_code(bad) == "", "\"%s\" is no code" % bad)


func test_old_home() -> void:
	var state := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	var things: int = state.home.items.size()
	var sim := Sim.new(content, 4)
	sim.resume(state, NOW)
	check(sim.state.home.items.size() == things, "everything still stands")
	check(Visits.pals(sim).is_empty() and Visits.of(sim).code == "", "nobody can visit until it is asked for")
	check(Visits.records(sim).is_empty(), "and nothing is kept in iCloud")
	meet()
	var again := through_disk(ann, NOW + 60.0)
	check(Visits.of(again).code == Visits.of(ann).code and Visits.pals(again).size() == 1, "friends are saved")
	check(Visits.pals(again)[0].slot is int or int(Visits.pals(again)[0].slot) == -1, "and read back as they were")


func test_private() -> void:
	ann.state.options = {"text": 1.2}
	meet()
	Visits.of(ann).pals[0].name = "n_wren"
	var text := Visits.copy_of(ann)
	var all := text + JSON.stringify(Party.unpack(JSON.parse_string(text).home))
	for secret: String in ["Secret", "Private", "id-ann", Visits.of(ben).code, "options", Visits.of(ann).lock.open]:
		check(secret not in all, "\"%s\" stays on the phone" % secret)
	var pal: Dictionary = Visits.pals(ben)[0]
	Visits.leave_print(ben, pal, Vector2i(3, 3), NOW)
	var note := Visits.note(ben, pal, {"kind": "biscuit", "name": "Private ben"})
	for secret: String in ["Secret", "Private", "id-ben", Visits.of(ben).lock.open]:
		check(secret not in note, "\"%s\" stays out of the note" % secret)


func test_pair() -> void:
	var met := meet()
	check(met[1].is_empty(), "his note has nothing more to say")
	for sim: Sim in [ann, ben]:
		check(sim.stored_count(Visits.HALF) == 1, "half a shell each")
	var scarf := func(sim: Sim) -> Dictionary: return sim.state.wardrobe.items.filter(func(i: Dictionary) -> bool: return i.id == "scarf")[-1]
	check(scarf.call(ann).dye == scarf.call(ben).dye and scarf.call(ann).dye in Wardrobe.dyes(), "scarves of one colour")
	check(deliver(met[0]).is_empty(), "the same note again is no news")
	check(ann.stored_count(Visits.HALF) == 1, "and brings nothing more")
	Visits.let_go(ben, met[0])
	Visits.add_pal(ben, Visits.of(ann).code, "n_fern", NOW)
	check(ben.stored_count(Visits.HALF) == 1, "making friends again brings no second shell")
	check(Visits.add_pal(ben, Visits.of(ben).code, "n_wren", NOW).is_empty(), "nobody is their own friend")


func test_glow() -> void:
	meet()
	var pal: Dictionary = Visits.pals(ben)[0]
	check(not Visits.shells_glow(ben, NOW), "dark until Ann has been home")
	pal.seen_utc = NOW - 3600.0
	check(Visits.shells_glow(ben, NOW), "it glows when she has")
	check(not Visits.shells_glow(ben, NOW + 86400.0), "and not a day later")


func test_round_trip() -> void:
	var pal: Dictionary = meet()[0]
	var c := copy()
	check(c.get("name") == "n_fern" and c.crabs.size() == 1 and c.state.home.items.size() == ann.state.home.items.size(), "the copy is Ann's home")
	check(c.tide.size() == 3, "with three kinds of crab")
	ben.state.bag.gifts["ginger"] = 2
	var plant: Dictionary = ann.state.home.plants.filter(func(p: Dictionary) -> bool: return ann.can_care(p)).front() if ann.state.home.plants.any(func(p: Dictionary) -> bool: return ann.can_care(p)) else {}
	if plant.is_empty():
		plant = ann.state.home.plants[0]
		plant.merge({"stage": 1, "cared_this_stage": false, "stage_ready_utc": null}, true)
	check(ann.can_care(plant), "something wants water")
	Visits.leave_water(ben, pal, plant, NOW)
	check(Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW), "Ben leaves a present")
	check(int(ben.state.bag.gifts.ginger) == 1, "which was his")
	Visits.leave_print(ben, pal, Vector2i(3, 4), NOW)
	var news := deliver(pal, NOW + 3600.0)
	check(news.get("gifts") == 1 and news.watered.size() == 1 and news.printed, "Ann finds it all: %s" % [news])
	check(not ann.can_care(plant), "the plant has had its water")
	var parcel: Dictionary = ann.state.home.items[-1]
	check(parcel.id == Friends.PARCEL and parcel.from == "n_wren", "the parcel says who from")
	check(Visits.prints(ann, NOW + 3600.0).size() == 1 and Visits.prints(ann, NOW + 5 * 86400.0).is_empty(), "tracks last three days")
	check(deliver(pal, NOW + 7200.0).is_empty(), "nothing comes twice")
	check(int(ann.state.friends.hosted) == 1 and int(ben.state.friends.visits) == 1, "both count one visit")


func test_found() -> void:
	var pal: Dictionary = meet()[0]
	ben.state.bag.gifts["ginger"] = 2
	Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW)
	Visits.take_read(ben, pal, gate())
	check(not Visits.can_leave_gift(pal), "it isn't found yet")
	deliver(pal)
	ben = through_disk(ben, NOW + 10.0)
	pal = Visits.pals(ben)[0]
	Visits.take_read(ben, pal, gate())
	check(Visits.can_leave_gift(pal) and pal.acts.is_empty(), "now it is")


func test_one_gift() -> void:
	var pal: Dictionary = meet()[0]
	ben.state.bag.gifts["ginger"] = 3
	check(Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW), "one")
	check(not Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW), "not two")
	check(int(ben.state.bag.gifts.ginger) == 2, "the second stays with Ben")


## Several things in one present, by way of the saves and the note, and back again when it wasn't found.
func test_bundle() -> void:
	var pal: Dictionary = meet()[0]
	Kitchen.ensure(ben)
	MakeSpace.ensure(ben)
	ben.state.bag.materials.driftwood = 9
	ben.state.bag.potted = [{"id": "taro", "stage": 1, "cared_this_stage": true, "stage_ready_utc": 600.0, "gift_ready_utc": null, "from_place": "long_sand", "planted_utc": NOW - 50.0}]
	ben.state.bag.stored_items.append({"id": "rug", "from_place": "long_sand", "skin": "pigface"})
	var gift := {"kind": "bundle", "id": "bundle", "holds": [{"kind": "material", "id": "driftwood", "many": 5}, {"kind": "potted", "id": "taro"}, {"kind": "stored", "id": "rug", "key": "rug:pigface"}]}
	check(Visits.leave_gift(ben, pal, gift.duplicate(true), Vector2i(3, 4), NOW), "Ben leaves three things")
	check(int(ben.state.bag.materials.driftwood) == 4 and ben.state.bag.potted.is_empty(), "which were his")
	ben = through_disk(ben, NOW + 10.0)
	pal = Visits.pals(ben)[0]
	check(deliver(pal).get("gifts") == 1, "Ann finds one parcel")
	var parcel: Dictionary = ann.state.home.items[-1]
	check(Presents.lines(parcel.gift).size() == 3 and not Presents.lines(parcel.gift)[2].has("key"), "with all three in it: %s" % [parcel.gift])
	Presents.take_out(ann, parcel, [2])
	check(ann.next_stored("rug").skin == "pigface" and Presents.lines(parcel.gift).size() == 2, "she takes the rug and leaves the rest")
	# Another time the note never went.
	pal.acts = []
	pal.slot = -1
	Visits.leave_gift(ben, pal, {"kind": "material", "id": "driftwood", "many": 4}, Vector2i(3, 4), NOW + 60.0)
	check(int(ben.state.bag.materials.driftwood) == 0, "all of his wood is on its way")
	Visits._take_back(ben, pal)
	check(int(ben.state.bag.materials.driftwood) == 4, "and it is his again")


## Something made by hand is the same when it is unwrapped, and when it comes back.
func test_made_gift() -> void:
	var made := {"id": Friends.BLANKET, "from_place": "long_sand", "skin": null, "by": ["n_wren"], "built_utc": 77.0, "sewn": "a0b0c0d0e0"}
	for back: bool in [false, true]:
		ann = home("ann", "n_fern")
		ben = home("ben", "n_wren")
		var pal: Dictionary = meet()[0]
		ben.state.bag.stored_items.append(made.duplicate(true))
		var had: int = ben.stored_count(Friends.BLANKET)
		check(Visits.leave_gift(ben, pal, {"kind": "stored", "id": Friends.BLANKET}, Vector2i(3, 4), NOW), "Ben leaves the blanket")
		check(ben.stored_count(Friends.BLANKET) == had - 1, "and no longer has it")
		var found := {}
		if back:
			pal.slot = -1  # It never went.
			Visits.let_go(ben, pal)
			found = ben.next_stored(Friends.BLANKET)
		else:
			deliver(pal)
			for item: Dictionary in ann.state.home.items:
				if item.id == Friends.PARCEL:
					found = item.gift
		check(found.get("sewn") == made.sewn and found.get("by") == made.by and found.get("built_utc") == made.built_utc, "it is still the one he sewed: %s" % [found])


func test_no_room() -> void:
	var pal: Dictionary = meet()[0]
	ben.state.bag.gifts["ginger"] = 3
	Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW)
	var had: Array = ann.state.home.items.duplicate()
	var uid := 9000
	for x in range(-8, 16):
		for y in range(-8, 16):
			uid += 1
			ann.state.home.items.append({"id": "lantern", "uid": uid, "tile": [x, y], "turn": 0, "from_place": "long_sand", "skin": null})
	var full: int = ann.state.home.items.size()
	deliver(pal)
	if ann.state.home.items.size() == full:
		ann.state.home.items = had
		check(deliver(pal).get("gifts") == 1, "a present waits until there is room")


func test_too_many() -> void:
	for i in Visits.PLACES + 8:
		Visits.add_pal(ann, Visits.new_code(), "n_wren", NOW)
	check(Visits.pals(ann).size() == Visits.PLACES, "fifty and no more")
	check(Visits.called(ann, Visits.pals(ann)[1]) == "the other Wren", Visits.called(ann, Visits.pals(ann)[1]))


func test_goodbye() -> void:
	var pal: Dictionary = meet()[0]
	Visits.let_go(ann, Visits.pals(ann)[0])
	Visits.leave_print(ben, pal, Vector2i(3, 3), NOW + 5.0)
	check(deliver(pal).is_empty() and Visits.pals(ann).is_empty(), "somebody let go can't call")
	check(Visits.of(ann).prints.is_empty(), "or leave tracks")


func test_stopping() -> void:
	var pal: Dictionary = meet()[0]
	var code: String = Visits.of(ben).code
	Visits.stop(ben)
	check(Visits.of(ben).gone.has(Visits.home_record(code)) and Visits.of(ben).gone.has(Visits.door_record(pal.code, 0)), "all Ben kept in iCloud is to go: %s" % [Visits.of(ben).gone])
	check(Visits.of(ben).code == "" and ben.stored_count(Visits.HALF) == 1, "he keeps the shell")
	check(Visits.records(ben) == Visits.of(ben).gone, "and nothing else is left there")


func test_clock() -> void:
	meet()
	var pal: Dictionary = Visits.pals(ben)[0]
	pal.seen_utc = NOW
	Visits.shift(ben, -5000.0)
	check(is_equal_approx(pal.seen_utc, NOW - 5000.0), "a clock put back moves these too")
	var fresh := Sim.new(content, 9)
	fresh.start_new(NOW)
	fresh.state.erase("friends")
	Visits.shift(fresh, 5.0)


func test_nonsense() -> void:
	meet()
	var good: Dictionary = JSON.parse_string(Visits.copy_of(ann))
	for bad: String in ["", "[]", "{}", "{\"v\":1}", "{\"v\":1,\"home\":\"99999999999:xx\"}", "{\"v\":2,\"home\":\"\"}"]:
		check(Visits.read_copy(bad, ben, "x").is_empty(), "no home in " + bad)
	var state := Party.unpack(good.home)
	state.home.items.append_array([{"id": "no_such_thing", "uid": 1, "tile": [1, 1], "turn": 0}, {"id": "lantern"}, 7, {"id": "lantern", "uid": 5, "tile": [9999, 0], "turn": 0}])
	state.home.plants.append({"id": "fern", "uid": 3, "tile": [0, 0]})
	state.secrets = "x"
	state.erase("creatures")
	state.crab.erase("whims")
	good.home = Party.pack(state)
	good.crabs = [{"kind": "dragon"}, 3, null]
	good.tide = ["dragon", 5]
	good.name = 12
	var c := Visits.read_copy(JSON.stringify(good), ben, "x")
	check(not c.is_empty() and c.state.home.items.size() == ann.state.home.items.size(), "what can't be drawn is left out")
	check(c.crabs.is_empty() and c.tide.size() == 3 and c.tide.all(func(k: String) -> bool: return ben.crabs.kinds.has(k)), "and strange crabs")
	check(c.state.secrets is Array and c.state.creatures is Dictionary and c.state.crab.whims is Dictionary, "gaps are filled")
	var code := Visits.new_code()
	Visits.add_pal(ann, code, "", NOW)
	for acts: Variant in [5, [5], [{"n": "x"}], [{"n": 5, "do": "gift", "gift": {"kind": "gift", "id": "gold"}}], [{"n": 6, "do": "gift", "gift": 4, "tile": "a"}], [{"n": 7, "do": "water", "uid": "q"}], [{"n": 8, "do": "print", "tile": {}, "at": 9e30}], [{"n": 9, "do": "gift"}]]:
		var things: int = ann.state.home.items.size()
		Visits.read_note(ann, 3, JSON.stringify({"v": 1, "from": code, "name": 4, "crab": [], "acts": acts}), NOW)
		check(ann.state.home.items.size() == things, "nothing comes of %s" % [acts])
	check(Friends.name_of(str(Visits.find_pal(ann, code).name)) != "4", "a name that isn't on the list is not shown")


## Somebody calls while Ann is in her hut: the present stands in the garden, and the copy she sends is of the garden.
func test_indoors() -> void:
	var both := meet()
	ben.state.bag.gifts["ginger"] = 1
	ann.state.home.items.append({"id": "hut", "uid": ann._uid(), "tile": [0, -4], "turn": 0, "skin": null})
	var n := Rooms.number_of(ann, ann.state.home.items[-1])
	var sent := copy()
	Rooms.enter(ann, n)
	var inside: int = ann.state.home.items.size()
	check(copy().state.home == sent.state.home, "a friend sees the garden while she is in")
	Visits.leave_gift(ben, both[0], {"kind": "gift", "id": "ginger"}, Vector2i(2, 2), NOW)
	deliver(both[0])
	check(Rooms.is_inside(ann) and ann.state.home.items.size() == inside, "she stays in, and nothing lands on the floor")
	check(Rooms.garden(ann).items.any(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL), "the present is in the garden")


## Ben's and Ann's beaches: three kinds more often, none kept from anybody.
func test_tide() -> void:
	var told := Visits.home_tide(ann)
	for id: String in told:
		check(ann.crabs.kinds[id].rarity in ["common", "uncommon"], id + " isn't a rare one")
	check(Visits.home_tide(ann) == told, "it is the same every time")
	ben.crabs.abroad = {"key": Visits.BEACH + "1", "place": "long_sand", "tide": told}
	var met := {}
	var at := NOW
	for i in 1500:
		at += 40000.0
		var c := ben.crabs.waiting_at(Visits.BEACH + "1", at)
		if c.is_empty():
			continue
		met[c.kind] = int(met.get(c.kind, 0)) + 1
		ben.crabs.data.waiting.erase(Visits.BEACH + "1")
	var most := met.keys()
	most.sort_custom(func(a: String, b: String) -> bool: return met[a] > met[b])
	print("        on Ann's beach Ben meets %s, her tide is %s" % [most.slice(0, 5).map(func(k: String) -> Array: return [k, met[k]]), told])
	check(told.filter(func(k: String) -> bool: return k in most.slice(0, 6)).size() >= 2, "her kinds are the ones he sees most")
	check(met.size() > 6, "and others too")


## A shell waiting on a friend's beach doesn't change what waits on one's own.
func test_same_beach() -> void:
	var own := ben.crabs.waiting_at("long_sand", NOW).duplicate(true)
	ben.crabs.abroad = {"key": Visits.BEACH + "1", "place": "long_sand", "tide": Visits.home_tide(ann)}
	ben.crabs.waiting_at(Visits.BEACH + "1", NOW)
	ben.crabs.abroad = {}
	check(ben.crabs.waiting_at("long_sand", NOW).hash() == own.hash(), "my own beach is as it was")


func test_alone() -> void:
	check(Tides.all().has(Visits.HALF), "half a shell can wash up")
	ben.by_night = true
	check(Visits.shells_glow(ben, NOW), "and with no friends it glows after dark")
	ben.by_night = false
	check(not Visits.shells_glow(ben, NOW), "not by day")


## Ann's game is newer than Ben's.
func test_newer_copy() -> void:
	var things: int = ann.state.home.items.size()
	ann.state.crab.place = "new_place"
	ann.state.home.items.append({"id": "new_chair", "uid": 901, "tile": [4, 4], "turn": 0, "new_part": 1})
	ann.state.home.items.append({"id": "table", "uid": 902, "tile": [3, 4], "turn": 0, "holds": {"kind": "dish", "id": "new_soup"}})
	ann.state.home.plants.append({"id": "new_flower", "uid": 903, "tile": [5, 5], "stage": 1})
	ann.state.creatures["new_bird"] = {"step": "settled", "since_utc": 0.0, "home_uid": null}
	ann.state.crab["new_part"] = 1
	ann.state.friends.name = "n_new_name"
	var whole: Dictionary = JSON.parse_string(Visits.copy_of(ann))
	whole.merge({"new_part": [1], "read": {"0": {"new_part": 1}}})
	whole.crabs.append({"kind": "new_crab", "age": "new_age"})
	var c := Visits.read_copy(JSON.stringify(whole), ben, "x")
	check(not c.is_empty() and c.state.crab.place in Island.ORDER, "Ben can go over")
	check(c.state.home.items.size() == things + 1 and not c.state.home.items[-1].has("holds"), "what he knows is there, without the new soup")
	check("new_" not in SaveFile.encode(c.state) and c.crabs.size() == 1, "and nothing he doesn't")
	check(Friends.name_of(c.name) == "A friend", "Ann is a friend")


## A present too new for Ann's game isn't lost. Her phone reads on once it has caught up.
func test_newer_gift() -> void:
	var pal: Dictionary = meet()[0]
	pal.acts.append({"n": Visits._next_n(pal, NOW), "do": "gift", "gift": {"kind": "gift", "id": "new_fruit"}, "tile": [3, 4]})
	Visits.leave_print(ben, pal, Vector2i(3, 4), NOW)
	var things: int = ann.state.home.items.size()
	deliver(pal, NOW + 10.0)
	Visits.take_read(ben, pal, gate())
	check(ann.state.home.items.size() == things and not Visits.can_leave_gift(pal), "it waits at the door")
	content.plants["new_fruit"] = content.plants.ginger
	var news := deliver(pal, NOW + 20.0)
	check(news.get("gifts") == 1 and news.printed and ann.state.home.items[-1].gift.id == "new_fruit", "and comes in later: %s" % [news])
	check(Visits.by_uid(ann, int(ann.state.home.items[-1].get("pal", 0))).get("name") == ann.state.home.items[-1].from and not Friends.thing_for(ann.state.home.items[-1]).has("pal"), "it is known which friend it came from, and nobody else hears")
	Visits.take_read(ben, pal, gate())
	check(pal.acts.is_empty(), "once")
	content.plants.erase("new_fruit")


# --- Hard cases -----------------------------------------------------------------------------------------------------


const WRONG := [null, true, -7, 1e300, "x", [], {}, [[]], {"n": {}}]


## Every place in a record, each as a path.
func paths(what: Variant, at := []) -> Array:
	var out := [at] if not at.is_empty() else []
	if what is Dictionary:
		for key: String in what:
			out.append_array(paths(what[key], at + [key]))
	elif what is Array:
		for i in mini(what.size(), 2):
			out.append_array(paths(what[i], at + [i]))
	return out


func with_put(what: Variant, at: Array, value: Variant) -> Variant:
	var out: Variant = what.duplicate(true)
	var into: Variant = out
	for step: Variant in at.slice(0, -1):
		into = into[step]
	into[at[-1]] = value
	return out


## Uses a copy the way going over does, as far as the rules know.
func look_round(c: Dictionary) -> void:
	var there := Sim.new(content)
	there.state = c.state
	var now := float(there.state.last_seen_utc)
	for thing: Dictionary in there.state.home.items:
		there.is_on(thing)
		there.goes_under(thing, Sim.tile_of(thing))
		Wardrobe.on_line(there, int(thing.uid)).values().map(Wardrobe.look_of)
		check(Shelf.shows(thing).all(func(id: Variant) -> bool: return id is String), "a shelf shows things")
		check(thing.get("holds") == null or thing.holds.id is String and thing.holds.kind is String, "a table holds a thing")
		check(int(thing.turn) in [0, 1, 2, 3], "it stands one of four ways")
		check(int(float(thing.get("built_utc", 0.0))) >= 0 and Friends.tidy_names(thing.get("by", [])).size() == thing.get("by", []).size(), "whoever built it is on the list")
	for plant: Dictionary in there.state.home.plants:
		check(int(plant.stage) in [0, 1, 2], "a plant is of some size")
		there.has_gift(plant, now)
		there.care(plant, now)
	for x in range(-3, 8):
		for y in range(-11, 7):
			there.can_place("lantern", Vector2i(x, y), 0)
	for id: String in content.creatures:
		if there.creature_step(id) != "":
			check(there.creature_step(id) in ["passing", "visiting", "settled"] and there.state.creatures[id].since_utc < there.state.visit.started_utc + 1e15, "an animal comes or stays")
	var lamp: String = there.state.choices.get("c_lamp", "")
	check(lamp in ["", "lit", "dark"] and int(there.state.visit.number) % 3 >= 0 and not "s_teapot" in there.state.secrets, "the beach can be dressed")
	Cove.sock_count(there)
	Island.crab_pose(there.state.crab.place, there.state.crab.next_place if there.is_walking() else "", there.walk_progress(now))
	Visits.common_first(ben.crabs, c.tide, 1)


## One thing in a record of the wrong kind, for every thing there is in it.
func test_wrong_types() -> void:
	meet()
	put_everything(ann)
	var good: Dictionary = JSON.parse_string(Visits.copy_of(ann))
	var state := Party.unpack(good.home)
	var tried := 0
	for bad: Variant in WRONG:
		for at: Array in paths(good):
			var c := Visits.read_copy(JSON.stringify(with_put(good, at, bad)), ben, "x")
			tried += 1
			if not c.is_empty():
				look_round(c)
		for at: Array in paths(state):
			var odd := good.duplicate()
			odd.home = Party.pack(with_put(state, at, bad))
			var c := Visits.read_copy(JSON.stringify(odd), ben, "x")
			tried += 1
			if not c.is_empty():
				look_round(c)
		if failures.size() > 5:
			return
	Visits.new_key(ann)
	var at_gate: Dictionary = JSON.parse_string(Visits.gate_of(ann))
	for bad: Variant in WRONG:
		for at: Array in paths(at_gate):
			tried += 1
			var g := Visits.read_gate(JSON.stringify(with_put(at_gate, at, bad)), ben, Visits.of(ann).code)
			if not g.is_empty():
				Visits.take_key(ben, Visits.pals(ben)[0], g, "x")
				Visits.has_yes(Visits.pals(ben)[0], g)
				Visits.is_theirs(ben, Visits.pals(ben)[0], g.shut)
				Visits.opens(Visits.pals(ben)[0], g)
				Visits.take_read(ben, Visits.pals(ben)[0], g)
	var note := {"v": 1, "from": Visits.of(ben).code, "name": "n_wren", "crab": "moss", "has": "0", "acts": [{"n": 2e9, "do": "gift", "gift": {"kind": "gift", "id": "ginger"}, "tile": [2, 2]},
		{"n": 2e9 + 1, "do": "water", "uid": 1, "stage": 0}, {"n": 2e9 + 2, "do": "print", "tile": [3, 3], "at": NOW}]}
	for bad: Variant in WRONG:
		for at: Array in paths(note):
			tried += 1
			ann = home("ann", "n_fern")
			Visits.add_pal(ann, Visits.of(ben).code, "n_wren", NOW)
			Visits.read_note(ann, 1, JSON.stringify(with_put(note, at, bad)), NOW)
			for p: Dictionary in Visits.prints(ann, NOW):
				check(p.tile.size() == 2 and p.tile.all(func(n: Variant) -> bool: return absf(n) < 41.0), "tracks are on the ground: %s" % [p])
			through_disk(ann, NOW + 5.0)
	print("        %d records with something wrong in them" % tried)


## A home with one of everything a visitor can see.
func put_everything(sim: Sim) -> void:
	var free := func(id: String) -> Array:
		var t: Variant = Friends.room_for(sim, id, Vector2i(3, 3))
		return [t.x, t.y] if t != null else [5, 5]
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	for more: Dictionary in [{"id": "washing_line"}, {"id": "keepsake_shelf", "shows": ["s_teapot"]}, {"id": "side_table", "holds": {"kind": "dish", "id": "pot_luck"}}, {"id": "sandcastle", "by": ["n_wren", "n_fern"], "built_utc": NOW}, {"id": "fire_ring", "on": true}]:
		if content.objects.has(more.id):
			more.merge({"uid": sim._uid(), "tile": free.call(more.id), "turn": 1, "from_place": "long_sand", "skin": null, "placed_utc": NOW, "placed_at": "long_sand", "memory": null})
			sim.state.home.items.append(more)
			if more.id == "washing_line":
				Wardrobe.line_placed(sim, int(more.uid), NOW)
	sim.state.creatures["crablets"] = {"step": "settled", "since_utc": NOW, "home_uid": null}
	sim.state.choices["c_lamp"] = "dark"
	sim.state.secrets.append("s_hook")
	sim.state.places["washing_cove"] = {"refills_utc": NOW, "spots": [], "visits": 3}


## Nothing from another phone is kept as words, on this phone or in what this phone passes on.
func test_their_words() -> void:
	var pal: Dictionary = meet()[0]
	var rude := "Call me on 555 " + "x".repeat(4000)
	var note: Dictionary = JSON.parse_string(Visits.note(ben, pal, {}))
	note.name = rude
	note.crab = rude
	note.acts = [{"n": 3e9, "do": "gift", "gift": {"kind": "gift", "id": "ginger", "say": rude}, "tile": [2, 2], "say": rude}, {"n": 3e9 + 1, "do": "print", "tile": [rude], "at": rude}]
	Visits.read_note(ann, 0, JSON.stringify(note), NOW)
	check("me on 555" not in JSON.stringify(ann.state), "a visitor's words aren't kept with the home")
	check(ann.state.home.items.any(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL), "though the present is")
	var passed := Visits.copy_of(ann)
	check("me on 555" not in passed + JSON.stringify(Party.unpack(JSON.parse_string(passed).home)), "or passed on to anybody")
	var odd: Dictionary = JSON.parse_string(Visits.copy_of(ann))
	var state := Party.unpack(odd.home)
	odd.name = rude
	state.home.items[0].say = rude
	state.home.items[0].by = [rude, "n_wren"]
	state.crab.name = rude
	state.rude = rude
	state.choices.c_lamp = rude
	state.secrets = [rude]
	state.creatures[rude] = {"step": rude, "since_utc": 0.0}
	odd.home = Party.pack(state)
	var c := Visits.read_copy(JSON.stringify(odd), ben, "x")
	check(not c.is_empty() and "me on 555" not in JSON.stringify(c), "nor kept with a friend's home")


## What a copy and a note hold is what the Privacy page says, and nothing more.
func test_only_seen() -> void:
	var pal: Dictionary = meet()[0]
	put_everything(ann)
	ann.state.steps_seen.append("steps-of-mine")
	ann.state.people["bartle"] = {"talks": 4242}
	ann.state.tales.gull_news = "4242"
	ann.state.kitchen.recipes_utc["pot_luck"] = NOW - 4242.0
	ann.state.test_skip_seconds = 4242.0
	ann.state.created_utc = NOW - 4242.0
	ann.state.home.items[0].placed_utc = NOW - 4242.0
	ann.state.crab.gifts = 4242
	ann.state.home.items.append({"id": Friends.PARCEL, "uid": 777, "tile": [5, 5], "turn": 0, "gift": {"kind": "gift", "id": "secret-present"}, "from": "n_quill"})
	var copy: Dictionary = JSON.parse_string(Visits.copy_of(ann))
	var all := JSON.stringify(copy) + SaveFile.encode(Party.unpack(copy.home))
	for secret: String in ["steps-of-mine", "4242", Time.get_datetime_string_from_unix_time(int(NOW) - 4242), "secret-present", "n_quill", "c7bf4add539d5d08"]:
		check(secret not in all, "\"%s\" is nobody's business" % secret)
	Visits.leave_print(ben, pal, Vector2i(3, 3), NOW)
	Visits.leave_water(ben, pal, ann.state.home.plants[0], NOW)
	var note: Dictionary = JSON.parse_string(Visits.note(ben, pal, {"kind": "moss", "name": "Private", "shared": 5}))
	check(note.keys().all(func(k: String) -> bool: return k in ["v", "from", "name", "crab", "has", "shut", "inv", "acts"]), "a note says no more than it must: %s" % [note.keys()])


## A copy with thousands of things, or with things where there is no ground, is still a home of the usual size.
func test_strange_things() -> void:
	var good: Dictionary = JSON.parse_string(Visits.copy_of(ann))
	var state := Party.unpack(good.home)
	for i in 5000:
		state.home.items.append({"id": "lantern", "uid": 5000 + i, "tile": [2, 2], "turn": 0})
		state.home.plants.append({"id": "fern", "uid": 15000 + i, "tile": [30, 30], "stage": 1, "cared_this_stage": false, "stage_ready_utc": null, "gift_ready_utc": null})
	state.crab.state = "walking"
	state.crab.next_place = "nowhere"
	state.crab.walk_started_utc = null
	good.home = Party.pack(state)
	good.crabs = range(40).map(func(_i: int) -> Dictionary: return {"kind": "biscuit", "age": "grand", "shell": "square", "glaze": 1e300})
	var c := Visits.read_copy(JSON.stringify(good), ben, "x")
	check(not c.is_empty(), "it can be visited")
	if c.is_empty():
		return
	check(c.state.home.items.size() + c.state.home.plants.size() < 150, "with a home's worth of things: %d" % (c.state.home.items.size() + c.state.home.plants.size()))
	check(c.crabs.size() <= Visits.CRABS, "and of crabs")
	var there := Sim.new(content)
	there.state = c.state
	check(not there.is_walking() or there.state.crab.next_place in Island.ORDER, "the giant crab is somewhere: %s" % [c.state.crab])
	for again: String in ["{\"v\":1,\"home\":\"4000000:%s\"}" % "A".repeat(500000), "[".repeat(100000), "{\"v\":1,\"home\":\"5:////\"}"]:
		check(Visits.read_copy(again, ben, "x").is_empty(), "nothing comes of a heap of rubbish")
	Visits.add_pal(ann, Visits.of(ben).code, "n_wren", NOW)
	Visits.read_note(ann, 2, JSON.stringify({"v": 1, "from": Visits.of(ben).code, "name": "n_wren", "acts": range(20000).map(func(i: int) -> Dictionary: return {"n": i + 1, "do": "gift", "gift": {"kind": "gift", "id": "ginger"}, "tile": [2, 2]})}), NOW)
	check(ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size() == 1, "one parcel at a time")


## iCloud takes no more than 1 MB. Years of play and every tile full stay far below that.
func test_full_home() -> void:
	put_everything(ann)
	ann.state.home.terraces = Shell.FIRST.keys()
	var plants := content.plants.keys()
	for r: Rect2i in Shell.FIRST.keys().map(func(id: String) -> Rect2i: return Content.TERRACE_RECTS[id]):
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				if ann.item_at(Vector2i(x, y)).is_empty() and ann.plant_at(Vector2i(x, y)).is_empty():
					var p := ann._add_plant(plants[(x * 7 + y * 3 + 90) % plants.size()], Vector2i(x, y), "long_sand", NOW + x * 977.0 + y * 131.0)
					ann.state.home.items.append({"id": "path", "uid": ann._uid(), "tile": [x, y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": NOW + float(p.uid) * 7919.0})
	for i in 40000:
		ann.state.events.append({"t": NOW - i * 3571.0, "type": "place", "id": "long_sand"})
	for i in 3000:
		ann.state.crab.nudges["place_%d" % i] = hash(i)
	for i in 12:
		Visits.add_pal(ann, Visits.new_code(), "n_wren", NOW)
		Visits.of(ann).door[str(i)] = {"code": Visits.pals(ann)[i].code, "n": int(NOW) + i}
	var text := Visits.copy_of(ann)
	print("        a full home is %d KB in iCloud" % (text.length() / 1024))
	check(text.length() < 60000, "a full home is %d bytes" % text.length())
	var c := copy()
	check(c.state.home.plants.size() == ann.state.home.plants.size() and c.state.home.items.size() == ann.state.home.items.size(), "and all of it is there")


## Ben's clock was put back years, and his phone has an older copy of his home. What he leaves is still new to Ann.
func test_clock_put_back() -> void:
	var pal: Dictionary = meet()[0]
	var kept := SaveFile.encode(ben.state)
	ben.state.bag.gifts["ginger"] = 2
	Visits.leave_print(ben, pal, Vector2i(3, 3), NOW + 86400.0)
	check(deliver(pal, NOW + 86400.0).get("printed") == true, "Ann sees his tracks")
	var long_ago := NOW - 5.0 * 365.0 * 86400.0
	ben = Sim.new(content, 3)
	ben.resume(SaveFile.decode(kept), long_ago)
	ben.state.bag.gifts["ginger"] = 2
	pal = Visits.pals(ben)[0]
	Visits.take_read(ben, pal, gate())
	check(Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), long_ago), "he leaves a present")
	Visits.take_read(ben, pal, gate())
	check(not Visits.can_leave_gift(pal), "which he knows isn't found yet")
	check(deliver(pal, NOW + 90000.0).get("gifts") == 1, "and Ann finds it")


## The place by the door was somebody else's before, whose notes had later times on them.
func test_somebody_elses_place() -> void:
	Visits.of(ann).door["0"] = {"code": Visits.new_code(), "n": int(NOW) + 900000}
	var pal := Visits.add_pal(ben, Visits.of(ann).code, "n_fern", NOW)
	pal.slot = 0
	ben.state.bag.gifts["ginger"] = 1
	Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW)
	Visits.take_read(ben, pal, gate())
	check(not Visits.can_leave_gift(pal), "what Ann read there before was not Ben's")
	Visits.leave_print(ben, pal, Vector2i(3, 4), NOW + 5.0)
	Visits.add_pal(ann, Visits.of(ben).code, "n_wren", NOW)
	check(deliver(pal, NOW + 10.0).get("gifts") == 1, "so his present still reaches her")


## The same plant can want water each time Ben looks at an old copy. Once is enough, and leaves room for the others.
func test_same_door_twice() -> void:
	var pal: Dictionary = meet()[0]
	for i in 9:
		Visits.leave_water(ben, pal, {"uid": 4, "stage": 1}, NOW)
	check(pal.acts.size() == 1, "one plant is watered once: %d" % pal.acts.size())
	Visits.leave_water(ben, pal, {"uid": 5, "stage": 1}, NOW)
	check(pal.acts.size() == 2, "and another as well")


## Ben leaves a present and then stops: being friends, or visits altogether. It never got away, so it is his again.
func test_never_found() -> void:
	for how: String in ["friend", "all"]:
		ann = home("ann", "n_fern")
		ben = home("ben", "n_wren")
		var pal: Dictionary = meet()[0]
		ben.state.bag.gifts["ginger"] = 1
		Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW + 1.0)
		check(int(ben.state.bag.gifts.get("ginger", 0)) == 0, "it is out of his satchel")
		if how == "friend":
			Visits.let_go(ben, pal)
		else:
			Visits.stop(ben)
		check(int(ben.state.bag.gifts.get("ginger", 0)) == 1, "a present that was never sent is back (%s)" % how)
	# One that was sent waits until it is known whether Ann had found it.
	for how: String in ["found", "not found", "no home"]:
		ann = home("ann", "n_fern")
		ben = home("ben", "n_wren")
		var pal: Dictionary = meet()[0]
		ben.state.bag.gifts["ginger"] = 1
		Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW + 1.0)
		Visits.claim(ben, pal, 0)
		if how == "found":
			deliver(pal)
		Visits.let_go(ben, pal)
		ben = through_disk(ben, NOW + 2.0)
		check(int(ben.state.bag.gifts.get("ginger", 0)) == 0 and Visits.of(ben).back.size() == 1, "nobody knows yet (%s)" % how)
		Visits.bring_back(ben, Visits.of(ben).back[0], gate().read if how != "no home" else {})
		check(int(ben.state.bag.gifts.get("ginger", 0)) == (0 if how == "found" else 1) and Visits.of(ben).back.is_empty(), "it is with one of them (%s)" % how)


## Ben's phone has another Apple Account now, so his note stands where he can't change it. What it says isn't said twice.
func test_other_account() -> void:
	var pal: Dictionary = meet()[0]
	ben.state.bag.gifts["ginger"] = 1
	Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW + 1.0)
	var standing := Visits.note(ben, pal, {})
	Visits.leave_print(ben, pal, Vector2i(3, 3), NOW + 2.0)
	Visits.move_place(ben, pal, standing)
	check(pal.acts.size() == 1 and pal.acts[0].do == "print" and int(pal.slot) == -1, "only what is new goes to the new place")
	Visits.claim(ben, pal, 1)
	Visits.read_note(ann, 0, standing, NOW + 3.0)
	deliver(pal, NOW + 4.0)
	check(ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size() == 1 and Visits.prints(ann, NOW + 5.0).size() == 1, "Ann finds all of it once")
	Visits.move_place(ben, pal, "rubbish")
	check(pal.acts.size() == 1, "and somebody else's note there changes nothing")


## A home brought back from an older copy finds what was left since, once, from friends it doesn't know yet as well.
func test_comes_back() -> void:
	var kept := SaveFile.encode(ann.state)
	var pal: Dictionary = meet()[0]
	ben.state.bag.gifts["ginger"] = 1
	Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW)
	check(deliver(pal).get("gifts") == 1, "found")
	ann = Sim.new(content, 5)
	ann.resume(SaveFile.decode(kept), NOW + 50.0)
	check(deliver(pal, NOW + 55.0).has("knock"), "he has to knock again")
	Visits.let_in(ann, Visits.of(ben).code, NOW + 56.0)
	var news := deliver(pal, NOW + 60.0)
	check(news.gifts == 1, "found again in the older home, which hadn't got it")
	check(deliver(pal, NOW + 70.0).is_empty(), "once")
	check(ann.stored_count(Visits.HALF) == 1, "with one half of a shell")


## Ben's older copy doesn't know he has sent anything. He keeps to the place he has.
func test_old_copy() -> void:
	var pal: Dictionary = meet()[0]
	pal.slot = 4
	deliver(pal)
	Visits.leave_print(ben, pal, Vector2i(3, 3), NOW + 5.0)
	deliver(pal, NOW + 6.0)
	pal.slot = -1
	Visits.take_read(ben, pal, gate())
	check(int(pal.slot) == 4, "his place by the door is the one he had: %s" % [pal.slot])


## Clocks years ahead, on either side, and then right again.
func test_far_future() -> void:
	var pal: Dictionary = meet()[0]
	var years := 20.0 * 365.0 * 86400.0
	ben.state.bag.gifts["ginger"] = 2
	Visits.leave_print(ben, pal, Vector2i(3, 3), NOW + years)
	check(deliver(pal, NOW).get("printed") == true and float(Visits.prints(ann, NOW)[0].t) <= NOW, "tracks from the future are from today")
	Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW)
	check(deliver(pal, NOW + 10.0).get("gifts") == 1, "with his clock right again, what he leaves still counts")
	ann.tick(NOW + years)
	ann.tick(NOW + 20.0)
	Visits.leave_print(ben, pal, Vector2i(3, 3), NOW + 30.0)
	check(deliver(pal, NOW + 30.0).get("printed") == true and Visits.prints(ann, NOW + 40.0).size() == 1, "and so it does when hers has been wrong")


## Ben's game is newer and knows a present that Ann's doesn't. It waits by her door until hers knows it as well.
func test_newer_present() -> void:
	var note := {"v": 1, "from": Visits.of(ben).code, "name": "n_wren", "crab": "", "acts": [{"n": 5, "do": "gift", "gift": {"kind": "gift", "id": "from_next_year"}, "tile": [2, 2]}]}
	Visits.add_pal(ann, Visits.of(ben).code, "n_wren", NOW)
	Visits.read_note(ann, 0, JSON.stringify(note), NOW)
	check(int(Visits.of(ann).door["0"].n) < 5, "Ben isn't told that it was found")
	note.acts[0].gift.id = "ginger"
	check(Visits.read_note(ann, 0, JSON.stringify(note), NOW).get("gifts") == 1, "and it comes once it is known")


## Numbers no clock would give, in a note or a copy, don't stop what is left after them from counting.
func test_huge_numbers() -> void:
	var pal: Dictionary = meet()[0]
	Visits.read_note(ann, 0, JSON.stringify({"v": 1, "from": Visits.of(ben).code, "name": "n_wren", "acts": [{"n": 1e300, "do": "print", "tile": [2, 2], "at": 1}, {"n": 5e11, "do": "print", "tile": [2, 2], "at": 1}]}), NOW)
	var c := gate()
	c.read["0"].n = int(9e11)
	Visits.take_read(ben, pal, c)
	ben.state.bag.gifts["ginger"] = 1
	Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW + 5.0)
	check(deliver(pal, NOW + 5.0).get("gifts") == 1, "his present still comes")


## Ben stops being friends with a present on its way, and types Ann's code again before anybody knows whether she had it.
func test_friends_again() -> void:
	for found: bool in [true, false]:
		ann = home("ann", "n_fern")
		ben = home("ben", "n_wren")
		var pal: Dictionary = meet()[0]
		ben.state.bag.gifts["ginger"] = 1
		Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW + 1.0)
		Visits.claim(ben, pal, 0)
		if found:
			deliver(pal)
		Visits.let_go(ben, pal)
		pal = Visits.add_pal(ben, Visits.of(ann).code, "n_fern", NOW + 2.0)
		Visits.greet(pal, NOW + 2.0)
		if int(pal.slot) < 0:
			pal.slot = 0
		Visits.leave_print(ben, pal, Vector2i(3, 3), NOW + 3.0)
		deliver(pal, NOW + 3.0)
		for b: Dictionary in Visits.of(ben).back.duplicate():
			Visits.bring_back(ben, b, gate().read)
		var parcels: int = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size()
		check(parcels + int(ben.state.bag.gifts.get("ginger", 0)) == 1, "one of them has it, once (%s): Ann %d, Ben %d" % [found, parcels, int(ben.state.bag.gifts.get("ginger", 0))])


## How many times somebody has played isn't in the copy, only which of three ways their beaches look today.
func test_how_often() -> void:
	ann.state.visit.number = 4242
	check(int(copy().state.visit.number) < 10 and int(copy().state.visit.number) % 3 == 4242 % 3, "how often somebody plays is their own business")


# --- Knocking ---------------------------------------------------------------------------------------------------------


## Ben has typed Ann's code. Until she lets him in he has her name and nothing else, and she can take as long as she likes.
func test_knocking() -> void:
	Visits.new_key(ann)
	Visits.new_key(ben)
	var pal := knock(ben, ann)
	pal.slot = 0
	check(ben.stored_count(Visits.HALF) == 0 and Visits.friends(ben).is_empty(), "nobody has anything for knocking")
	var news := deliver(pal)
	check(news.has("knock") and Visits.knocks(ann).size() == 1 and Visits.pals(ann).is_empty(), "Ann hears a knock")
	check(ann.stored_count(Visits.HALF) == 0, "and nothing has changed")
	check(deliver(pal).is_empty() and Visits.knocks(ann).size() == 1, "she hears it once")
	check(Visits.of(ann).key not in Visits.gate_of(ann) and gate().yes == "" and not Visits.opens(pal, gate()), "the key isn't at the gate")
	check(gate().keys().all(func(k: String) -> bool: return k in ["v", "name", "at", "shut", "read", "yes", "mark", "turn", "own", "notes"]) and "home" not in JSON.parse_string(Visits.gate_of(ann)), "nor is her home")
	ann = through_disk(ann, NOW + 50.0)
	check(Visits.knocks(ann).size() == 1, "it keeps")
	var friend := Visits.let_in(ann, Visits.of(ben).code, NOW + 60.0)
	check(friend.name == "n_wren" and Visits.knocks(ann).is_empty() and ann.stored_count(Visits.HALF) == 1, "she lets him in")
	check(fetch_key(pal) and pal.key == Visits.of(ann).key, "and he finds the key")
	Visits.welcome(ben, pal)
	check(ben.stored_count(Visits.HALF) == 1 and Visits.opens(pal, gate()), "which opens her home")
	check(Visits.of(ann).key not in Visits.gate_of(ann), "nobody can read it off the gate")
	deliver(pal, NOW + 70.0)
	check(JSON.parse_string(Visits.gate_of(ann)).yes.is_empty(), "once he has it, it is taken down")
	friend.slot = 0
	var greeting := Visits.read_note(ben, 0, Visits.note(ann, friend, {}), NOW + 80.0)
	check(greeting.is_empty() and Visits.pals(ben).size() == 1, "her note back is from a friend")
	PretendLock.lock_keys(ben)
	var for_her := Visits.read_gate(Visits.gate_of(ben), ann, Visits.of(ben).code)
	check(Visits.take_key(ann, friend, for_her, PretendLock.unlock(ann, for_her)), "and his key is there for her")
	var scarf := func(sim: Sim) -> Dictionary: return sim.state.wardrobe.items.filter(func(i: Dictionary) -> bool: return i.id == "scarf")[-1]
	check(scarf.call(ann).dye == scarf.call(ben).dye, "scarves of one colour")


func test_nobody_answers() -> void:
	var pal := knock(ben, ann)
	Visits.claim(ben, pal, 0)
	deliver(pal)
	var asked := [int(pal.uid)]
	Visits.tired_of_waiting(ben, NOW + 29.0 * 86400.0, asked)
	check(Visits.pals(ben).size() == 1, "a knock waits a month")
	check(not Visits.tired_of_waiting(ben, NOW + 31.0 * 86400.0, []) and Visits.pals(ben).size() == 1, "and until her gate was looked at")
	check(Visits.tired_of_waiting(ben, NOW + 31.0 * 86400.0, asked), "a month has gone by")
	check(Visits.pals(ben).is_empty() and Visits.door_record(pal.code, 0) in Visits.of(ben).gone, "and is taken back")
	check(Visits.of(ben).let_go.is_empty(), "Ann isn't somebody he has let go")
	Visits.nobody_at(ann, 0)
	check(Visits.knocks(ann).is_empty(), "nobody is at her door any more")
	check(not knock(ben, ann).is_empty(), "he can knock again")
	Visits.stop(ben)
	check(Visits.pals(ben).is_empty() and Visits.of(ben).let_go.is_empty(), "stopping visits takes a knock back too")


func test_turned_away() -> void:
	Visits.new_key(ann)
	var pal := knock(ben, ann)
	pal.slot = 0
	var before := Visits.gate_of(ann)
	deliver(pal)
	var waiting := Visits.gate_of(ann)
	Visits.turn_away(ann, Visits.of(ben).code)
	check(before != waiting and Visits.gate_of(ann) == waiting, "Ben's phone can't tell")
	check(deliver(pal).is_empty() and Visits.knocks(ann).is_empty(), "Ann isn't asked again")
	check(not Visits.add_pal(ann, Visits.of(ben).code, "n_wren", NOW).is_empty() and not deliver(pal).has("knock"), "unless she types his code herself")
	check(fetch_key(pal), "and then he is let in")


func test_both_knock() -> void:
	var there := knock(ben, ann)
	var back := knock(ann, ben)
	there.slot = 0
	back.slot = 0
	check(deliver(there).get("new") == true and Visits.friends(ann).size() == 1, "Ann had knocked as well, so they are friends")
	check(Visits.read_note(ben, 0, Visits.note(ann, back, {}), NOW).get("new") == true, "on both phones")
	check(ann.stored_count(Visits.HALF) == 1 and ben.stored_count(Visits.HALF) == 1, "with half a shell each")


## Somebody let go can't look any more, and the friends who stay find the new key.
func test_keys() -> void:
	var pal: Dictionary = meet()[0]
	Visits.new_key(ann)
	fetch_key(pal)
	deliver(pal, NOW + 5.0)
	var old: String = Visits.of(ann).key
	var cat := Visits.add_pal(ann, Visits.new_code(), "n_pip", NOW)
	Visits.let_go(ann, cat)
	check(Visits.of(ann).key != old and Visits.copy_record(old) in Visits.of(ann).gone, "the copy moves")
	check(not Visits.opens(pal, gate()) and fetch_key(pal) and Visits.opens(pal, gate()), "Ben finds the new key")
	Visits.let_go(ann, Visits.pals(ann)[0])
	check(gate().yes == "" and not Visits.opens(pal, gate()), "and not once he is let go himself")
	check(Visits.records(ann).has(Visits.copy_record(Visits.of(ann).key)), "the copy is among what is taken away with visits")
	Visits.stop(ann)
	check(Visits.of(ann).key == "" and Visits.of(ann).knocks.is_empty(), "stopping leaves no key")


## Friends from a build in which nobody had to knock.
func test_friends_before() -> void:
	meet()
	for sim: Sim in [ann, ben]:
		for part: String in ["key", "knocks", "lock"]:
			Visits.of(sim).erase(part)
		for p: Dictionary in Visits.of(sim).pals:
			for part: String in ["key", "has", "wait", "shut", "yes"]:
				p.erase(part)
	ann = through_disk(ann, NOW + 5.0)
	ben = through_disk(ben, NOW + 5.0)
	var pal: Dictionary = Visits.pals(ben)[0]
	var code: String = Visits.of(ann).code
	for sim: Sim in [ann, ben]:
		Visits.take_lock(sim, PretendLock.new_lock(), false)
	check(Visits.of(ann).code == code, "with the codes they had")
	Visits.new_key(ann)
	deliver(pal, NOW + 5.5)
	check(Visits.friends(ben).size() == 1 and Visits.knocks(ann).is_empty(), "they are friends still")
	check(fetch_key(pal) and Visits.opens(pal, gate()), "and Ben finds the key without knocking")
	check(not deliver(pal, NOW + 6.0).has("knock") and ben.stored_count(Visits.HALF) == 1, "nothing comes twice")
	check(Visits.read_gate(JSON.stringify({"v": 1, "name": "n_fern", "read": {"0": {"n": 5, "to": 7}}, "home": "x"}), ben, "x").read["0"].n == 5, "an older home still says what was read")


func test_gate_nonsense() -> void:
	for bad: String in ["", "[]", "{}", "{\"v\":3}", "[".repeat(100000)]:
		check(Visits.read_gate(bad, ben, "x").is_empty(), "no gate in " + bad.left(20))
	var pal := knock(ben, ann)
	Visits.new_key(ann)
	for key: String in ["", "abc", "../x", Visits.new_code(), Visits.new_code(Visits.KEY_LONG)]:
		check(not Visits.take_key(ben, pal, gate(), key), "\"%s\" is no key" % key)


## Somebody who has seen Ben's code writes a note or puts up a gate with it on. It isn't Ben's lock, so nothing comes of it.
func test_borrowed_code() -> void:
	Visits.new_key(ann)
	var pal := knock(ben, ann)
	pal.slot = 1
	var cat := home("cat", "n_wren")
	var note: Dictionary = JSON.parse_string(Visits.note(ben, pal, {}))
	note.shut = Visits.of(cat).lock.shut
	check(Visits.read_note(ann, 0, JSON.stringify(note), NOW).is_empty() and Visits.knocks(ann).is_empty(), "a knock before his")
	check(deliver(pal).has("knock"), "his own is heard")
	Visits.let_in(ann, Visits.of(ben).code, NOW)
	note.acts = [{"n": 5, "do": "print", "tile": [2, 2], "at": NOW}]
	check(Visits.read_note(ann, 0, JSON.stringify(note), NOW).is_empty() and Visits.of(ann).prints.is_empty(), "or a note after it")
	var g := gate()
	check(PretendLock.unlock(cat, g) == "" and PretendLock.unlock(ben, g) == Visits.of(ann).key, "the key is for Ben alone")
	check(not Visits.is_theirs(ben, pal, Visits.of(cat).lock.shut), "another gate under Ann's code isn't hers")
	check(Visits.code_for(Visits.of(ben).lock.shut) == Visits.of(ben).code and Visits.read_code(Visits.of(ben).code) != "", "a code goes with its lock")


## The guest book: what somebody wrote while the player was out, on the page that tells of the rest of that visit.
func test_guest_book() -> void:
	var pal: Dictionary = meet()[0]
	var before := GuestBook.pages(ann).size()
	Visits.leave_page(ben, pal, 41, "moon", "", NOW)
	Visits.leave_page(ben, pal, 41, "boat", GuestBook.lines()[0][0], NOW)
	check(pal.acts.filter(func(a: Dictionary) -> bool: return a.do == "page").size() == 1, "writing again changes the page")
	var news := deliver(pal)
	check(news.get("wrote", false) and GuestBook.pages(ann).size() == before + 1, "a page has come: %s" % [news])
	var page: Dictionary = GuestBook.pages(ann)[-1]
	check(page.stamp == "boat" and page.line == GuestBook.lines()[0][0] and page.who == ben.state.friends.name and page.crab == "moss", "with what he chose: %s" % [page])
	deliver(pal)
	check(GuestBook.pages(ann).size() == before + 1, "once")
	Visits.leave_page(ben, pal, 41, "fish", "", NOW)
	deliver(pal)
	check(GuestBook.pages(ann).size() == before + 1 and page.stamp == "fish", "and can still be changed")
	var note: Dictionary = JSON.parse_string(Visits.note(ben, pal, {"kind": "moss"}))
	var n := 1000000000000
	note.acts = [{"n": n, "do": "page", "k": 1e300, "s": [], "l": {}}, {"n": n + 1, "do": "page", "k": "x", "s": "rude words", "l": "more"}, {"n": n + 2, "do": "page"}, {"n": n + 3, "do": "later"}]
	Visits.read_note(ann, int(pal.slot), JSON.stringify(note), NOW)
	check(not str(GuestBook.pages(ann)).contains("rude") and page.stamp == "fish", "what isn't on the lists is not kept")
	check(GuestBook.pages(ann).size() <= before + 2, "and a note is about one page")
	check(not Visits.copy_of(ann).contains("guests"), "the copy for friends has no book of names in it")


## Ben takes his knock back while Ann is still looking at the question.
func test_gone_meanwhile() -> void:
	var pal := knock(ben, ann)
	pal.slot = 0
	deliver(pal)
	Visits.nobody_at(ann, 0)
	check(Visits.let_in(ann, Visits.of(ben).code, NOW).is_empty() and Visits.pals(ann).is_empty() and ann.stored_count(Visits.HALF) == 0, "then there is nobody to let in")


func test_moved_knock() -> void:
	var pal := knock(ben, ann)
	pal.slot = 3
	check(deliver(pal).has("knock"), "Ann hears him")
	pal.slot = 1
	check(deliver(pal).is_empty(), "not again when he is at another place")
	Visits.nobody_at(ann, 3)
	check(Visits.knocks(ann).size() == 1, "and he is still there when the first is empty")


## Ann opens a copy of her home from before she let Ben go, and before she turned somebody away.
func test_given_up() -> void:
	Visits.new_key(ann)
	var pal: Dictionary = meet()[0]
	fetch_key(pal)
	deliver(pal, NOW + 1.0)
	var cat := home("cat", "n_pip")
	Visits.knock(ann, Visits.of(cat).code, {"name": "n_pip", "shut": Visits.of(cat).lock.shut}, NOW)
	var older := SaveFile.encode(ann.state)
	check(Visits.opens(pal, gate()), "Ben can look at her home")
	Visits.let_go(ann, Visits.find_pal(ann, Visits.of(ben).code))
	var given_up: Array = Visits.of(through_disk(ann, NOW + 2.0)).given_up
	ann = Sim.new(content, 5)
	ann.resume(SaveFile.decode(older), NOW + 50.0)
	Visits.keep_to(ann, given_up)
	check(Visits.find_pal(ann, Visits.of(ben).code).is_empty() and Visits.pals(ann).size() == 1, "he is no friend in the older copy either, and the others are")
	check(not Visits.opens(pal, gate()) and deliver(pal, NOW + 55.0).is_empty(), "nor can he look, or knock")
	check(Visits.of(ann).code != "", "visits go on")
	var key: String = Visits.of(ann).key
	Visits.keep_to(ann, Visits.of(ann).given_up.duplicate())
	check(Visits.of(ann).key == key, "nothing more is given up the next time")
	check(not Visits.add_pal(ann, Visits.of(ben).code, "n_wren", NOW + 60.0).is_empty(), "she can ask him herself")
	Visits.keep_to(ann, Visits.of(ann).given_up.duplicate())
	check(not Visits.find_pal(ann, Visits.of(ben).code).is_empty(), "and then he stays")
	for i in 100:
		Visits.new_key(ann)
	check(Visits.of(ann).given_up.size() <= Visits.MOST_GIVEN_UP, "the list has an end")


## And one from before she stopped visits, also with another home in between.
func test_stopped_since() -> void:
	Visits.new_key(ann)
	meet()
	var older := SaveFile.encode(ann.state)
	Visits.stop(ann)
	Visits.keep_to(ben, Visits.of(ann).given_up)
	check(Visits.of(ben).code != "", "another home goes on as it was")
	ann = Sim.new(content, 5)
	ann.resume(SaveFile.decode(older), NOW + 50.0)
	var code: String = Visits.of(ann).code
	Visits.keep_to(ann, Visits.of(ben).given_up)
	check(Visits.of(ann).code == "" and Visits.home_record(code) in Visits.of(ann).gone, "her visits stay stopped")
	Visits.take_lock(ann, PretendLock.new_lock())
	Visits.keep_to(ann, Visits.of(ann).given_up.duplicate())
	check(Visits.of(ann).code != "", "until she starts them again")


# --- Invitations --------------------------------------------------------------------------------------------------


func test_codes_in_words() -> void:
	for i in 30:
		var code := Visits.new_code(Visits.INVITE_LONG)
		var friend := Visits.new_code()
		check(Visits.find_code(Friends.say("invitation", {"link": Visits.link_to(code)})) == code, "the whole message can be pasted: " + code)
		check(Visits.find_code(" " + Visits.written(code).to_lower() + "\n") == code and Visits.find_code(code) == code, "or only the code")
		check(Visits.find_code("My code is %s, come over" % Visits.written(friend)) == friend and Visits.find_code(friend) == friend, "a friend code as well: " + friend)
		check(Visits.code_in_link("teacuptide://visit/" + code) == code, "the link opens the game with it")
		check(Visits.code_in_link("teacuptide://visit/" + friend) == "" and Visits.code_in_link("teacuptide://other/" + code) == "" and Visits.code_in_link("https://example.com/" + code) == "", "and no other link does")
	for text: String in ["", "teacuptide://visit/", "teacuptide://visit/../../x", "teacuptide://visit/" + "A".repeat(150)]:
		check(Visits.code_in_link(text) == "", "nothing comes of " + text.left(40))
	for text: String in ["", "Come over", "K7QF 2MWT XHBB", "K7QF 2MWT", "AAAA BBBB CCCC", "K7Q", "1234 5678 9012"]:
		check(Visits.find_code(text) == "" or Visits.read_code(Visits.find_code(text), Visits.INVITE_LONG) != "", "nothing is made up from " + text)


## What Ben's phone does with Ann's invitation.
func accept(code: String, now := NOW) -> Dictionary:
	var one: Array = Visits.of(ann).invites.filter(func(i: Dictionary) -> bool: return i.code == code)
	var says := Visits.read_invite(Visits.invite_text(ann, one[0]), now) if not one.is_empty() else {}
	return Visits.take_invite(ben, code, says, gate(), now) if not says.is_empty() else {}


func test_invited() -> void:
	Visits.new_key(ann)
	Visits.new_key(ben)
	var one := Visits.invite(ann, NOW)
	check(is_same(Visits.invite(ann, NOW + 86400.0), one), "the same one can go to more than one friend")
	check(Visits.invite_record(one.code) in Visits.records(ann), "and is among what is hers in iCloud")
	var pal := accept(one.code)
	check(not pal.is_empty() and not pal.has("wait") and Visits.opens(pal, gate()), "Ben can go over before Ann has heard of it")
	check(ben.stored_count(Visits.HALF) == 1, "with half a shell")
	pal.slot = 0
	var news := deliver(pal)
	check(news.get("new") == true and news.invited and Visits.knocks(ann).is_empty() and Visits.friends(ann).size() == 1, "Ann isn't asked, and has a friend")
	check(ann.stored_count(Visits.HALF) == 1 and Visits.friends(ann)[0].has("shut"), "and the other half")
	check(deliver(pal).is_empty() and Visits.pals(ann).size() == 1, "she hears it once")
	check(one.code not in Visits.gate_of(ann) and one.code not in Visits.note(ben, pal, {}), "the invitation itself is nowhere to be read")


## Somebody who was let go, and has been asked again since.
func test_invited_again() -> void:
	Visits.new_key(ann)
	var pal := accept(Visits.invite(ann, NOW).code)
	pal.slot = 0
	deliver(pal)
	Visits.let_go(ann, Visits.pals(ann)[0])
	check(deliver(pal).is_empty() and Visits.pals(ann).is_empty() and Visits.knocks(ann).is_empty(), "what he had doesn't bring him back")
	check(accept(Visits.invite(ann, NOW).code) == pal and Visits.pals(ben).size() == 1, "a new one does, and he has her in his list once")
	check(deliver(pal).get("new") == true and Visits.pals(ann).size() == 1, "she has him again")
	check(ann.stored_count(Visits.HALF) == 1, "and no second shell")


func test_invite_ends() -> void:
	Visits.new_key(ann)
	var one := Visits.invite(ann, NOW)
	var pal := accept(one.code)
	pal.slot = 0
	var later := NOW + Visits.INVITE_FOR + 60.0
	check(Visits.read_invite(Visits.invite_text(ann, one), later).is_empty(), "after two weeks it opens nothing")
	Visits.end_invites(ann, later)
	check(Visits.invite_record(one.code) in Visits.of(ann).gone and Visits.invite_record(one.code) not in Visits.records(ann).slice(1 + Visits.of(ann).gone.size()), "and is taken away")
	check(Visits.invite(ann, later).code != one.code, "the next one is new")
	check(deliver(pal, later).get("invited") == true, "whoever used it in time comes in, however late Ann looks")


func test_invite_withdrawn() -> void:
	Visits.new_key(ann)
	var one := Visits.invite(ann, NOW)
	var pal := accept(one.code)
	pal.slot = 0
	var old: String = Visits.of(ann).key
	Visits.let_go(ann, Visits.add_pal(ann, Visits.new_code(), "n_pip", NOW))
	check(Visits.of(ann).invites.is_empty() and Visits.invite_record(one.code) in Visits.of(ann).gone, "letting somebody go withdraws what is out there")
	check(Visits.of(ann).key != old and not Visits.opens(pal, gate()), "with the key in it")
	check(deliver(pal).has("knock"), "somebody she hadn't heard of yet knocks instead")
	check(Visits.live(old) != Visits.live(Visits.of(ann).key) and old not in Visits.live(old), "and nobody finds her by the old key")


## Ann has her home on an iPhone and an iPad. On one she lets Ben go.
func test_two_phones() -> void:
	Visits.new_key(ann)
	Visits.new_key(ben)
	var pal := accept(Visits.invite(ann, NOW).code)
	pal.slot = 0
	deliver(pal)
	Visits.add_pal(ann, Visits.new_code(), "n_teal", NOW)
	var other := Sim.new(content, 5)
	other.resume(SaveFile.decode(SaveFile.encode(ann.state)), NOW)
	var mine := func(of: Sim) -> Dictionary:
		if Visits.needs_own(of):
			Visits.lock_own(of, Visits.of(of).key, PretendLock.craft("lock", {"shut": Visits.of(of).lock.shut, "text": Visits.own_words(of)}).text)
		return Visits.read_gate(Visits.gate_of(of), of, Visits.of(of).code)
	check(not Visits.is_changed(other, mine.call(ann)), "nothing has changed")
	Visits.let_go(ann, Visits.find_pal(ann, Visits.of(ben).code))
	Visits.invite(other, NOW)
	var now: Dictionary = mine.call(ann)
	check(Visits.is_changed(other, now), "the other one sees that the key is new")
	check(not Visits.keep_up(other, now, "nonsense"), "and takes nothing else for it")
	check(Visits.keep_up(other, now, PretendLock.craft("unlock", {"open": Visits.of(other).lock.open, "text": now.own}).get("text", "")), "it can read it")
	check(Visits.of(other).key == Visits.of(ann).key and Visits.pals(other).size() == 1 and Visits.pals(other)[0].name == "n_teal", "Ben is gone there too, and nobody else")
	check(Visits.of(other).invites.is_empty() and not Visits.is_changed(other, now) and not Visits.is_changed(ann, mine.call(other)), "and the two agree")
	check(ann.state.friends.away.key not in Visits.gate_of(ann), "the key can't be read there")
	Visits.new_key(other)
	check(Visits.is_changed(ann, mine.call(other)) and not Visits.is_changed(other, now), "the newest key counts")


func test_stopped_meanwhile() -> void:
	Visits.new_key(ann)
	Visits.of(ann).kept = true
	Visits.invite(ann, NOW)
	Visits.stop(ann)
	var d := Visits.of(ann)
	check(not d.kept and d.invites.is_empty() and d.own.is_empty() and Visits.records(ann) == d.gone, "nothing is left that could be kept again")
	check(d.gone.any(func(id: String) -> bool: return id.begins_with("invite-")), "the invitation is taken away as well")


func test_invite_nonsense() -> void:
	Visits.new_key(ann)
	var good := {"v": 1, "code": Visits.of(ann).code, "key": Visits.of(ann).key, "until": NOW + 5.0}
	check(not Visits.read_invite(JSON.stringify(good), NOW).is_empty(), "this one is sound")
	for part: String in good:
		for bad: Variant in [null, 7, -1e30, "x", "", [], {}, true]:
			var all := good.duplicate()
			all[part] = bad
			if part == "v" and bad is bool:
				continue
			check(Visits.read_invite(JSON.stringify(all), NOW).is_empty(), "%s can't be %s" % [part, bad])
	for text: String in ["", "x", "[]", "7", "null"]:
		check(Visits.read_invite(text, NOW).is_empty(), "nor is this one: " + text)
	var says := {"code": Visits.of(ann).code, "key": Visits.new_code(Visits.KEY_LONG)}
	check(Visits.take_invite(ben, "x", says, gate(), NOW).is_empty() and Visits.pals(ben).is_empty(), "a key that doesn't fit the gate makes no friend")
	for bad: Variant in [null, 7, "x", [], {}, "0".repeat(32)]:
		var note: Dictionary = JSON.parse_string(Visits.note(ben, {"acts": []}, {}))
		note.inv = bad
		Visits.read_note(ann, 0, JSON.stringify(note), NOW)
		check(Visits.pals(ann).is_empty(), "nobody comes in with %s" % [bad])


## Ben has his home on a phone and on a tablet, which share one place by Ann's door. A note from the tablet takes the place
## of the one from the phone, and with it goes a present that Ann hasn't seen. Her gate says so, and then it goes again.
func test_note_from_the_tablet() -> void:
	for seen_first: bool in [false, true]:
		ann = home("ann", "n_fern")
		ben = home("ben", "n_wren")
		var pal: Dictionary = meet()[0]
		var phone := ben
		var tablet := through_disk(ben, NOW)
		phone.state.bag.stored_items = [{"id": "rug", "from_place": "long_sand", "skin": "pigface"}]
		check(Visits.leave_gift(phone, pal, {"kind": "stored", "id": "rug"}, Vector2i(3, 4), NOW + 10.0), "Ben leaves a rug")
		Visits.claim(phone, pal, 0)
		if seen_first:
			check(deliver(pal).get("gifts") == 1, "Ann finds it")
		var other: Dictionary = Visits.pals(tablet)[0]
		Visits.leave_print(tablet, other, Vector2i(3, 4), NOW + 5000.0)
		ben = tablet
		check(deliver(other, NOW + 6000.0).get("printed") == true, "then his tablet's note stands there")
		ben = phone
		for day in 2:
			Visits.take_read(ben, pal, gate())
			if int(pal.sent) != int(pal.n):
				Visits.claim(ben, pal, 0)
				deliver(pal, NOW + 90000.0 * (day + 1))
				pal.sent = pal.n
		Visits.take_read(ben, pal, gate())
		var parcels: Array = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL)
		check(parcels.size() == 1 and parcels[0].gift.id == "rug" and pal.acts.is_empty(), "one rug has come, seen first or not (%s): %d" % [seen_first, parcels.size()])
	# If they stop being friends before that, the rug is Ben's again.
	pal_stops()


func pal_stops() -> void:
	ann = home("ann", "n_fern")
	ben = home("ben", "n_wren")
	var pal: Dictionary = meet()[0]
	var tablet := through_disk(ben, NOW)
	ben.state.bag.gifts = {"ginger": 1}
	Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW + 10.0)
	Visits.claim(ben, pal, 0)
	var phone := ben
	ben = tablet
	Visits.leave_print(ben, Visits.pals(ben)[0], Vector2i(3, 4), NOW + 5000.0)
	deliver(Visits.pals(ben)[0], NOW + 6000.0)
	ben = phone
	Visits.let_go(ben, pal)
	for b: Dictionary in Visits.of(ben).back.duplicate():
		if not Visits.can_tell(ben, b, gate().read, NOW + 7000.0, NOW + 7000.0):
			check(Visits.can_tell(ben, b, gate().read, NOW + 8000.0, NOW + 8000.0), "a later gate can be believed")
		Visits.bring_back(ben, b, gate().read)
	check(int(ben.state.bag.gifts.get("ginger", 0)) == 1, "what Ann never saw is Ben's again")


## JSON keeps only the last of two with one name, so the first would never be said.
## A note goes locked once the friend's gate says that their game opens one, and says nothing to anybody else.
func test_locked_note() -> void:
	var pal: Dictionary = meet()[0]
	check(Visits.is_theirs(ben, pal, gate().shut) and not Visits.locks_for(ben, pal), "to a game from before, a note goes as it always did")
	var old: Dictionary = JSON.parse_string(Visits.gate_of(ann))
	old.erase("notes")
	check(not Visits.take_locks(pal, Visits.read_gate(JSON.stringify(old), ben, Visits.of(ann).code)) and not Visits.locks_for(ben, pal), "and an older gate changes nothing")
	check(Visits.take_locks(pal, gate()) and Visits.locks_for(ben, pal), "her gate says she can open a locked one")
	check(not Visits.take_locks(pal, gate()), "which is news once")
	check(knock(home("cat", "n_pip"), ann).get("locks") == true, "somebody who knocks knows it from the start")
	Visits.leave_print(ben, pal, Vector2i(3, 4), NOW + 10.0)
	var plain := Visits.note(ben, pal, {"kind": "moss"})
	var text := Visits.wrap(ben, pal, PretendLock.craft("lock", {"shut": pal.shut, "text": plain}).text)
	for secret: String in [Visits.of(ben).code, "n_wren", Visits.of(ben).lock.shut, Visits.of(ben).lock.open, "print", "moss"]:
		check(secret not in text, "a locked note doesn't show " + secret)
	check(Visits.read_note(ann, 0, text, NOW + 20.0).is_empty(), "and isn't read as it stands")
	var opened: String = PretendLock.craft("unlock", {"open": Visits.of(ann).lock.open, "text": Visits.locked_in(text)}).text
	check(opened == plain and Visits.read_note(ann, 0, opened, NOW + 20.0).get("printed") == true, "Ann unlocks it and reads the same note")
	check(Visits.locked_in(plain) == "" and Visits.locked_in("{") == "" and Visits.locked_in(JSON.stringify({"v": 3, "x": 5})) == "", "a plain one has nothing locked in it")
	check(Visits.is_mine(ben, pal, text) and Visits.is_mine(ben, pal, plain), "Ben knows his own note, locked or not")
	var cat := home("cat", "n_pip")
	var hers := knock(cat, ann)
	check(not Visits.is_mine(cat, hers, text) and not Visits.is_mine(cat, hers, plain) and not Visits.is_mine(ben, pal, "[]"), "and nobody else's")
	var standing: int = pal.acts.size()
	Visits.leave_print(ben, pal, Vector2i(2, 2), NOW + 30.0)
	Visits.move_place(ben, pal, text)
	check(int(pal.slot) == -1 and standing == 1 and pal.acts.size() == 1 and int(pal.acts[0].tile[0]) == 2, "what stands in a locked note isn't said again at another place")
	Visits.take_locks(pal, Visits.read_gate(JSON.stringify(old), ben, Visits.of(ann).code))
	check(not Visits.locks_for(ben, pal) and not pal.has("locks"), "a gate that no longer says so gets a plain one again")
	for nobodys: String in ["", "x", "[]", "{}", JSON.stringify({"v": 3, "of": "a"}), JSON.stringify({"v": 1, "from": Visits.of(ann).code}), JSON.stringify({"v": 1, "from": "ABC"}), JSON.stringify({"v": 2, "from": 5})]:
		check(Visits.is_nobodys(ann, nobodys), "this is nobody's note: " + nobodys)
	for somebodys: String in [plain, text, JSON.stringify({"v": 4, "from": "later"}), Visits.note(cat, hers, {})]:
		check(not Visits.is_nobodys(ann, somebodys), "and this is somebody's: " + somebodys.left(60))
	Visits.read_note(ann, 1, Visits.note(cat, hers, {}), NOW)
	Visits.turn_away(ann, Visits.of(cat).code)
	check(Visits.is_nobodys(ann, Visits.note(cat, hers, {})) and not Visits.is_nobodys(ann, plain), "once she has turned somebody away, their note is nobody's")
	var through := through_disk(ben, NOW)
	check(Visits.take_locks(Visits.pals(through)[0], gate()) and Visits.locks_for(through, Visits.pals(through)[0]), "and it is kept with the home")


func test_words_once() -> void:
	var text := FileAccess.get_file_as_string("res://data/friends.json")
	var from := text.find("\"words\": {")
	var part := text.substr(from, text.find("\n },", from) - from)
	for key: String in Friends._data.words:
		check(part.count("\n  \"%s\":" % key) == 1, "\"%s\" is in the words once" % key)
