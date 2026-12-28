extends SceneTree
## The hidden ID every player has: who gets one, that it stays theirs, and that no friend's phone is ever sent it.
##   godot --headless --path game -s res://tests/player_id_test.gd

const NOW := 1766500000.0
const PretendLock := preload("res://tests/pretend_lock.gd")

var failures := PackedStringArray()
var content := Content.new()


func _initialize() -> void:
	Visits.switched_on = true
	for test: String in ["new_players", "stays", "worked_out", "two_phones", "damaged", "another_home", "not_sent"]:
		var before := failures.size()
		call("test_" + test)
		print(("ok      " if failures.size() == before else "FAILED  ") + test)
	for f in failures:
		printerr("FAILED: " + f)
	print("Player ID test passed" if failures.is_empty() else "Player ID test failed")
	quit(0 if failures.is_empty() else 1)


func check(good: bool, what: String) -> void:
	if not good:
		failures.append(what)


func begun() -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(NOW)
	return sim


## A home from before there was any of this.
func old() -> Dictionary:
	return SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))


func opened(state: Dictionary) -> Sim:
	var sim := Sim.new(content, 7)
	Mend.home(state, content, NOW)
	sim.resume(state, NOW)
	return sim


func test_new_players() -> void:
	var one := begun()
	check(PlayerId.of(one).length() == PlayerId.LONG and PlayerId.of(one).is_valid_hex_number(), "a new player has an ID")
	check(PlayerId.of(one) != PlayerId.of(begun()), "and nobody else has it, though chance fell the same in both games")
	var came := opened(old())
	check(PlayerId.of(came).length() == PlayerId.LONG and came.dirty, "so has a home from before, and it will be saved")
	check(PlayerId.of(came) != PlayerId.of(opened(old())), "one of its own")


func test_stays() -> void:
	var one := opened(old())
	var id := PlayerId.of(one)
	for n in 3:
		one = opened(SaveFile.decode(SaveFile.encode(one.state)))
		check(PlayerId.of(one) == id, "it is the same after saving")
	var copies := HomeCopies.new()
	copies.writer = "a"
	var copy := HomeCopies.read(JSON.stringify(copies.wrap(Rooms.whole(one), "iPhone")))
	check(PlayerId.of(opened(HomeCopies.open(copy))) == id, "and on a new phone, out of a copy")
	one.sleep_on(one.state, NOW + 90.0)
	check(PlayerId.of(one) == id, "and after a first night")


## If this fails, every ID there is has changed. Mend the code and not the test.
func test_worked_out() -> void:
	check(PlayerId.id_for("ab".repeat(32)) == ("player id " + "ab".repeat(32)).sha256_text().left(32), "the ID comes from the key in the one way")
	check(PlayerId.id_for("ab".repeat(32)) == "e192965432d38d4f8e450e598a3d0bd0", "which gives this for that: %s" % PlayerId.id_for("ab".repeat(32)))


func test_two_phones() -> void:
	var home := opened(old())
	Visits.take_lock(home, PretendLock.new_lock())
	home.state.erase(PlayerId.PART)
	var text := SaveFile.encode(home.state)
	var phone := opened(SaveFile.decode(text))
	var tablet := opened(SaveFile.decode(text))
	check(PlayerId.of(phone) == PlayerId.of(tablet), "a home friends visit gets the same ID on both of its phones")
	check(not Visits.of(phone).lock.open in JSON.stringify(phone.state.player_id), "and its lock can't be read from it")
	var id := PlayerId.of(phone)
	Visits.stop(phone)
	check(PlayerId.of(opened(SaveFile.decode(SaveFile.encode(phone.state)))) == id, "it stays when visits are stopped")


func test_damaged() -> void:
	for wrong: Variant in [null, "x", 3, [], {}, {"key": null}, {"key": 7}, {"key": ""}, {"key": "g".repeat(64)}, {"key": "AB".repeat(32)}, {"key": "-" + "a".repeat(63)}, {"key": "ab"}]:
		var state := old()
		state.player_id = wrong
		var one := opened(state)
		check(PlayerId.of(one).length() == PlayerId.LONG and one.state.player_id.key.length() == 64, "a wrong one is made again: %s" % [wrong])
		check(one.state.home.items.size() == old().home.items.size(), "and the home is whole")
	var newer := old()
	newer.player_id = {"key": "ab".repeat(32), "later": 5}
	check(opened(newer).state.player_id == {"key": "ab".repeat(32), "later": 5}, "what a newer build keeps with it stays")


func test_another_home() -> void:
	var mine := begun()
	var next := begun()
	PlayerId.same_player(mine.state, next.state)
	check(PlayerId.of(next) == PlayerId.of(mine), "a home begun after another is the same player's")
	var without := old()
	PlayerId.lend(mine.state, without)
	check(PlayerId.of(opened(without)) == PlayerId.of(mine), "an older home of theirs gets their ID")
	var theirs := begun()
	var id := PlayerId.of(theirs)
	PlayerId.lend(mine.state, theirs.state)
	check(PlayerId.of(theirs) == id, "one that has an ID keeps it")
	var visited := opened(old())
	Visits.take_lock(visited, PretendLock.new_lock())
	visited.state.erase(PlayerId.PART)
	PlayerId.lend(mine.state, visited.state)
	check(not visited.state.has(PlayerId.PART), "and one that friends visit comes by its own")
	PlayerId.same_player({}, theirs.state)
	check(PlayerId.of(theirs) == id, "nothing to go by changes nothing")


## Whatever goes to a friend's phone or lies where friends can read it.
func test_not_sent() -> void:
	var ann := opened(old())
	var ben := opened(old())
	Visits.take_lock(ann, PretendLock.new_lock())
	Visits.take_lock(ben, PretendLock.new_lock())
	ann.state.friends.name = "n_fern"
	var pal := Visits.add_pal(ann, Visits.of(ben).code, "n_wren", NOW)
	Visits.greet(pal, NOW)
	var copy := Visits.copy_of(ann)
	var home := Party.unpack(JSON.parse_string(copy).home)
	check(not home.is_empty(), "the copy can be read here")
	check(Visits.copy_of(ann) == copy, "it is the same when it is made again, so it isn't sent once more")
	var sent := {"the copy": copy, "the home in it": JSON.stringify(home), "the home on a live visit": JSON.stringify(Party.for_friends(Rooms.whole(ann))),
		"the gate": Visits.gate_of(ann), "a note": Visits.note(ann, pal, {"kind": "moss"}), "what is locked for another phone": Visits.own_words(ann)}
	for what: String in sent:
		check(not PlayerId.PART in sent[what] and not ann.state.player_id.key in sent[what] and not PlayerId.of(ann) in sent[what], "nothing of the ID is in " + what)
