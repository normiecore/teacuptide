extends "res://tests/visits_test.gd"
## Friends who come along from one home of a player to another: the rules in core/along.gd. Ann has the homes, Ben is her friend.
##   godot --headless --path game -s res://tests/along_test.gd

const AT_HOME := Vector2i(3, 4)


func _initialize() -> void:
	OS.add_logger(slips)
	Visits.switched_on = true
	for test: String in ["a_new_home", "and_back", "let_go_meanwhile", "another_players", "two_lists", "the_last_of_a_list", "a_code_nobody_used", "played_on_a_tablet", "only_waiting",
			"stopped_on_a_tablet", "what_is_about_one_home", "older_games", "read_on_the_other_phone", "same_home_elsewhere", "a_swap_still_asked_about", "the_name_strangers_see", "skipped_days", "damaged", "a_long_time"]:
		ann = home("ann", "n_fern")
		ben = home("ben", "n_wren")
		ann.state[PlayerId.PART] = {"key": "a".repeat(64)}
		var before := failures.size()
		call("test_" + test)
		for slip: String in slips.said.slice(0, 3):
			check(false, "%s: a slip in the rules, %s" % [test, slip])
		slips.said.clear()
		print(("ok      " if failures.size() == before else "FAILED  ") + test)
	for f in failures:
		printerr("FAILED: " + f)
	print("Along test passed" if failures.is_empty() else "Along test failed")
	quit(0 if failures.is_empty() else 1)


# --- Help -------------------------------------------------------------------------------------------------------------


func played_to(sim: Sim, when: float) -> Sim:
	sim.state.last_seen_utc = when
	return sim


func saved(sim: Sim) -> Dictionary:
	return SaveFile.decode(SaveFile.encode(sim.state))


func opened(state: Dictionary) -> Sim:
	var said := Array(Mend.home(state, content, NOW)).filter(func(w: String) -> bool: return w != "pigface.waits")  # `thirsty` makes its plant young again.
	check(said.is_empty(), "nothing in it has to be mended: %s" % [said])
	var out := Sim.new(content, 9)
	out.state = state
	return out


## Another home of hers, begun from the one that is open.
func begin(from: Sim, id: String, when: float) -> Sim:
	var next := Sim.new(content, hash(id))
	next.start_new(when)
	next.state.save_id = id
	PlayerId.same_player(from.state, next.state)
	Along.hand_on(played_to(from, when).state, next.state, content)
	return next


## Goes from one to the other, which has lain on the disk.
func go(from: Sim, to: Sim, when: float, later := {}) -> Sim:
	var state := saved(to)
	Along.hand_on(saved(played_to(from, when)), state, content, later)
	return opened(state)


func codes(sim: Sim) -> Array:
	return Visits.pals(sim).map(func(p: Dictionary) -> String: return p.code)


## Something of hers that wants water.
func thirsty(sim: Sim) -> Dictionary:
	var plant: Dictionary = sim.state.home.plants[0]
	plant.merge({"stage": 1, "cared_this_stage": false, "stage_ready_utc": null}, true)
	return plant


func parcels(sim: Sim) -> Array:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL)


func ginger(from: Sim, pal: Dictionary, when: float, mark := "") -> void:
	from.state.bag.gifts.ginger = 1
	check(Visits.leave_gift(from, pal, {"kind": "gift", "id": "ginger"}, AT_HOME, when, false, mark), "a present is left")


# --- What is tried ----------------------------------------------------------------------------------------------------


func test_a_new_home() -> void:
	meet()
	ann.state.friends.merge({"called": "Fern", "shown": true, "writes": true, "agreed": 1, "airs": true, "pushes": false, "served": true, "hidden": ["=Rude"], "unread": ["m"], "visits": 4, "hosted": 5, "seen": ["gull"]}, true)
	ginger(ann, Visits.pals(ann)[0], NOW + 5.0)
	Visits.of(ann).prints = [{"tile": [2, 4], "from": 1, "crab": "", "t": NOW, "until_utc": NOW + 9000.0}]
	var away: Dictionary = Visits.of(ann).duplicate(true)
	var next := begin(ann, "id-second", NOW + 10.0)
	for key: String in Along.GOES:
		check(next.state.friends.get(key) == ann.state.friends[key], key + " comes along")
	var there: Dictionary = Visits.of(next).duplicate(true)
	check(there.prints.is_empty() and int(next.state.friends.visits) == 0 and int(next.state.friends.hosted) == 0 and not next.state.friends.has("seen"), "what belongs to the place stays")
	away.prints = []
	check(JSON.stringify(there) == JSON.stringify(away), "the list of friends is the same, a present on its way too")
	Visits.pals(next)[0].name = "n_pip"
	check(Visits.pals(ann)[0].name == "n_wren", "and nothing in the first home changes with it")
	check(next.stored_count(Visits.HALF) == 0, "what they were given stays at the first")


func test_and_back() -> void:
	meet()
	ginger(ann, Visits.pals(ann)[0], NOW + 5.0)
	var next := begin(ann, "id-second", NOW + 10.0)
	Visits.pals(next)[0].acts.clear()  # Ben found it while the second home was open.
	next.state.friends.erase("airs")
	next.state.friends.called = "Robin"
	var teal := Visits.add_pal(next, Visits.new_code(), "n_teal", NOW + 20.0)
	ann.state.friends.airs = true
	var back := go(next, ann, NOW + 50.0)
	check(Visits.pals(back)[0].acts.is_empty(), "a present that was found isn't left once more")
	check(codes(back) == [Visits.of(ben).code, teal.code], "and who was met there is a friend here")
	check(back.state.friends.called == "Robin" and not back.state.friends.has("airs"), "what was changed or taken back there holds here")
	check(back.stored_count(Visits.HALF) == 1, "she has her half of a shell")
	var again := go(back, next, NOW + 90.0)
	check(codes(again) == codes(back) and again.state.friends.along.id == "id-ann", "and so it goes on")


func test_let_go_meanwhile() -> void:
	meet()
	var uid := int(Visits.pals(ann)[0].uid)
	var other := Visits.add_pal(ann, Visits.new_code(), "n_pip", NOW)
	for friend: int in [uid, int(other.uid)]:
		Friends.leave_parcel(ann, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4 + friend), "n_wren", NOW)
		parcels(ann)[-1].pal = friend
		ann.crabs.data.waiting[Visits.BEACH + str(friend)] = {"kind": "moss", "from_utc": NOW, "met": false}
	Visits.of(ann).prints = [uid, int(other.uid)].map(func(u: int) -> Dictionary: return {"tile": [2, 4], "from": u, "crab": "", "t": NOW, "until_utc": NOW + 9000.0})
	var next := begin(ann, "id-second", NOW + 10.0)
	Visits.let_go(next, Visits.pals(next)[0])
	var fresh := Visits.add_pal(next, Visits.new_code(), "n_teal", NOW + 20.0)
	var back := go(next, ann, NOW + 50.0)
	check(Visits.of(ben).code not in codes(back) and int(fresh.uid) != uid, "whoever was let go there is a stranger here")
	check(parcels(back).map(func(i: Dictionary) -> int: return int(i.pal)) == [0, int(other.uid)], "a present of theirs is still here, and nobody else's")
	check(back.crabs.data.waiting.keys() == [Visits.BEACH + str(int(other.uid))], "nothing waits on a beach of theirs")
	check(Visits.of(back).prints.map(func(p: Dictionary) -> int: return int(p.from)) == [int(other.uid)], "nor are there tracks")


func test_another_players() -> void:
	meet()
	var theirs := home("cat", "n_hazel")
	theirs.state[PlayerId.PART] = {"key": "c".repeat(64)}
	var was := JSON.stringify(theirs.state)
	Along.hand_on(ann.state, theirs.state, content)
	check(JSON.stringify(theirs.state) == was, "a home that somebody gave away keeps its own friends")
	theirs.state.erase(PlayerId.PART)
	Along.hand_on(ann.state, theirs.state, content)
	check(codes(theirs).is_empty(), "also one from before there were keys")
	var day := saved(ann)
	Visits.let_go(ann, Visits.pals(ann)[0])
	Along.hand_on(ann.state, day, content)
	check(day.friends.away.pals.size() == 1, "an earlier day of the same home is left to keep_to, as before")


func test_two_lists() -> void:
	meet()
	ann.state.friends.served = true
	var second := home("second", "n_robin")
	PlayerId.same_player(ann.state, second.state)
	Visits.add_pal(second, Visits.new_code(), "n_teal", NOW)
	second.state.friends.airs = true
	var was: Array = codes(second)
	var code: String = Visits.of(second).code
	var there := go(ann, second, NOW + 10.0)
	check(codes(there) == was and Visits.of(there).code == code, "a home with friends of its own from before keeps them")
	check(there.state.friends.served and there.state.friends.airs and there.state.friends.name == "n_fern", "but what she said and what she is called is hers")


func test_the_last_of_a_list() -> void:
	meet()
	var second := begin(ann, "id-second", NOW + 10.0)
	Visits.add_pal(second, Visits.new_code(), "n_teal", NOW + 20.0)
	var third := home("third", "n_robin")
	PlayerId.same_player(ann.state, third.state)
	Visits.add_pal(third, Visits.new_code(), "n_pip", NOW)
	third = go(second, third, NOW + 30.0)
	var back := go(third, ann, NOW + 40.0, saved(second))
	check(codes(back) == codes(second) and codes(third).size() == 1, "her first friends are as the home knew them that had them last")


func test_a_code_nobody_used() -> void:
	meet()
	var second := home("second", "")
	PlayerId.same_player(ann.state, second.state)
	var gate_there := Visits.home_record(Visits.of(second).code)
	var there := go(ann, second, NOW + 10.0)
	check(codes(there) == [Visits.of(ben).code] and Visits.of(there).code == Visits.of(ann).code, "friends come along to a home that had a code and nobody")
	check(gate_there in Visits.of(there).gone, "whose gate is taken away")
	var bare := home("bare", "")
	PlayerId.same_player(ann.state, bare.state)
	check(codes(go(bare, ann, NOW + 20.0)) == [Visits.of(ben).code], "and a home with nobody takes nobody away")


## Her first home went on, on a tablet, while she was in the second on her phone.
func test_played_on_a_tablet() -> void:
	meet()
	ginger(ann, Visits.pals(ann)[0], NOW + 2.0)
	var second := begin(ann, "id-second", NOW + 10.0)
	Visits.pals(second)[0].acts.clear()
	var teal := Visits.add_pal(second, Visits.new_code(), "n_teal", NOW + 20.0)
	var tablet := opened(saved(ann))
	var pip := Visits.add_pal(tablet, Visits.new_code(), "n_pip", NOW + 30.0)
	check(int(pip.uid) == int(teal.uid), "two friends have the same number")
	Friends.leave_parcel(tablet, {"kind": "gift", "id": "ginger"}, AT_HOME, "n_pip", NOW + 31.0)
	parcels(tablet)[-1].pal = int(pip.uid)
	tablet.crabs.data.waiting[Visits.BEACH + str(int(pip.uid))] = {"kind": "moss", "from_utc": NOW, "met": false}
	Visits.leave_page(tablet, Visits.pals(tablet)[0], 41, "moon", "", NOW + 40.0)
	Visits.of(tablet).door["0"].n = int(NOW) + 35
	played_to(tablet, NOW + 50.0)
	var back := go(second, tablet, NOW + 60.0)
	check(codes(back) == [Visits.of(ben).code, teal.code, pip.code], "everybody is there, from both")
	var now := Visits.find_pal(back, pip.code)
	check(int(now.uid) not in [int(teal.uid), 1] and int(Visits.of(back).next_uid) > int(now.uid), "each with a number of their own")
	check(int(parcels(back)[-1].pal) == int(now.uid) and back.crabs.data.waiting.keys() == [Visits.BEACH + str(int(now.uid))], "and what was theirs still is")
	var acts: Array = Visits.pals(back)[0].acts
	check(acts.size() == 1 and acts[0].do == "page", "what was left from the tablet goes on, and the present that was found doesn't: %s" % [acts])
	check(int(Visits.of(back).door["0"].n) == int(NOW) + 35, "nothing is read twice")
	var once := go(back, second, NOW + 70.0)
	var twice := go(once, back, NOW + 80.0)
	check(codes(twice) == codes(back) and Visits.pals(twice)[0].acts.size() == 1, "going back and forth adds nothing")


func test_only_waiting() -> void:
	meet()
	Visits.leave_page(ann, Visits.pals(ann)[0], 41, "moon", "", NOW + 5.0)
	var second := begin(ann, "id-second", NOW + 5.0)
	Visits.pals(second)[0].acts.clear()
	Visits.let_go(second, Visits.pals(second)[0])
	check(codes(go(second, ann, NOW + 9.0)).is_empty(), "a home that only waited has nothing to add")
	var copy_of_it := saved(ann)
	copy_of_it.friends.away.pals[0].acts[0].n = int(NOW) + 7
	check(codes(go(second, opened(copy_of_it), NOW + 9.0)).is_empty(), "nor by a number a little ahead")


func test_stopped_on_a_tablet() -> void:
	meet()
	var second := begin(ann, "id-second", NOW + 10.0)
	var tablet := opened(saved(ann))
	Visits.stop(tablet)
	played_to(tablet, NOW + 50.0)
	var back := go(second, tablet, NOW + 60.0)
	Visits.keep_to(back, [])
	check(Visits.of(back).code == "" and codes(back).size() == 1, "visits that were stopped there stay stopped, and Ben stays in the list")


## Ben was at her first home, and she has gone to the second by the time his note is read.
func test_what_is_about_one_home() -> void:
	var pal: Dictionary = meet()[0]
	var mark: String = copy().mark
	check(mark == Along.mark_of(ann.state) and mark != "", "a copy says which home it is")
	var plant := thirsty(ann)
	ginger(ben, pal, NOW + 20.0, mark)
	Visits.leave_water(ben, pal, plant, NOW + 20.0, mark)
	Visits.leave_page(ben, pal, 41, "moon", "", NOW + 20.0)
	Visits.leave_print(ben, pal, AT_HOME, NOW + 20.0, mark)
	var first := ann
	ann = begin(first, "id-second", NOW + 10.0)
	var sprout := thirsty(ann)
	sprout.uid = plant.uid
	var news := deliver(pal, NOW + 30.0)
	check(news.gifts == 1 and parcels(ann).size() == 1 and news.wrote, "the present and the page come to the home that is open")
	check(news.watered.is_empty() and not sprout.cared_this_stage and not news.printed and Visits.of(ann).prints.is_empty(), "no plant is watered that he never saw, and nobody walked there")
	check(deliver(pal, NOW + 31.0).is_empty(), "once")
	first = go(ann, first, NOW + 40.0)
	ann = first
	check(deliver(pal, NOW + 41.0).is_empty() and parcels(ann).is_empty(), "and not at the other as well")
	pal.acts.clear()
	Visits.leave_water(ben, pal, thirsty(ann), NOW + 50.0, mark)
	Visits.leave_print(ben, pal, AT_HOME, NOW + 50.0, mark)
	news = deliver(pal, NOW + 51.0)
	check(news.watered.size() == 1 and news.printed, "back at the first his next visit counts as ever")


## Games from before this don't say which home they mean.
func test_older_games() -> void:
	var pal: Dictionary = meet()[0]
	Visits.leave_water(ben, pal, thirsty(ann), NOW + 5.0)
	check(deliver(pal, NOW + 6.0).watered.size() == 1, "with one home it can only be that")
	ann = begin(ann, "id-second", NOW + 10.0)
	Visits.leave_water(ben, pal, thirsty(ann), NOW + 20.0)
	Visits.leave_print(ben, pal, AT_HOME, NOW + 20.0)
	ginger(ben, pal, NOW + 20.0)
	var news := deliver(pal, NOW + 21.0)
	check(news.gifts == 1 and news.watered.is_empty() and not news.printed, "with two a present is all that comes")
	var old: Dictionary = JSON.parse_string(Visits.copy_of(ann))
	old.erase("mark")
	check(Visits.read_copy(JSON.stringify(old), ben, "x").mark == "", "a copy from an older game has no mark")
	for bad: Variant in [null, 7, "x", "zzzzzzzz", [], {}]:
		check(Visits.known_mark(bad) == "", "nor is %s one" % [bad])


## The second home is open on the phone, the first on a tablet, and both look at her door.
func test_read_on_the_other_phone() -> void:
	var pal: Dictionary = meet()[0]
	var second := begin(ann, "id-second", NOW + 10.0)
	ginger(ben, pal, NOW + 20.0)
	pal.merge({"lines": [{"n": 3, "at_utc": NOW, "x": "l"}]}, true)
	var first := ann
	ann = second
	check(deliver(pal, NOW + 21.0).gifts == 1, "it comes to the phone that looks first")
	Visits.pals(second)[0].heard = 3
	var says := Visits.read_gate(Visits.gate_of(second), first, Visits.of(first).code)
	check(Visits.take_up(first, says), "the tablet sees that another home was open")
	ann = first
	check(deliver(pal, NOW + 30.0).is_empty() and parcels(first).is_empty() and int(Visits.pals(first)[0].heard) == 3, "and has nothing twice")
	check(not Visits.take_up(first, Visits.read_gate(Visits.gate_of(first), first, Visits.of(first).code)), "its own gate tells it nothing")
	ben.state.bag.gifts.ginger = 0
	Visits.take_read(ben, pal, Visits.read_gate(Visits.gate_of(first), ben, Visits.of(first).code))
	check(pal.acts.is_empty(), "Ben hears that it was found, also from the tablet")
	says.shut = "x"
	Visits.of(first).door = {}
	check(not Visits.take_up(first, says) and Visits.of(first).door.is_empty(), "a gate that isn't hers is left alone")


## The same home on two phones: the player chooses which goes on, so each has what it read, as before.
func test_same_home_elsewhere() -> void:
	var pal: Dictionary = meet()[0]
	var tablet := opened(saved(ann))
	ginger(ben, pal, NOW + 20.0)
	deliver(pal, NOW + 21.0)
	check(not Visits.take_up(tablet, Visits.read_gate(Visits.gate_of(ann), tablet, Visits.of(ann).code)), "it is the same home")
	ann = tablet
	check(deliver(pal, NOW + 30.0).gifts == 1, "and the present is there too")


func test_a_swap_still_asked_about() -> void:
	meet()
	ann.state.swaps = {"waiting": [{"id": "0123456789abcdef", "gave": [], "want": [], "t_utc": NOW}], "done": [{"id": "fedcba9876543210", "gift": {"kind": "gift", "id": "ginger"}, "t_utc": NOW}]}
	var second := begin(ann, "id-second", NOW + 10.0)
	check(Swap.gift_for(second, "fedcba9876543210").gift.id == "ginger" and second.state.swaps.waiting.is_empty(), "what a friend is still to get can be asked for in the second home")
	Swap.forget(second, "fedcba9876543210")
	var back := go(second, ann, NOW + 20.0)
	check(back.state.swaps.done.is_empty() and back.state.swaps.waiting.size() == 1, "once, and what the first home waits for is still its own")


func test_the_name_strangers_see() -> void:
	ann.state.friends.merge({"name": "", "called": "Fern", "shown": true}, true)
	meet()
	var second := begin(ann, "id-second", NOW + 10.0)
	check(Friends.outside(second) == Friends.outside(ann) and Friends.outside(ann) != "", "it is the same from both homes")


## Only with the test menu: one home has been moved on by some days, and the other hasn't.
func test_skipped_days() -> void:
	meet()
	ann.state.test_skip_seconds = 3.0 * 86400.0
	Visits.pals(ann)[0].seen_utc = NOW + 3.0 * 86400.0
	var second := begin(ann, "id-second", NOW + 3.0 * 86400.0)
	check(float(Visits.pals(second)[0].seen_utc) == NOW, "when a friend was last home goes by the clock of the home that is open")


func test_damaged() -> void:
	meet()
	for bad: Variant in [null, 7, "x", [], {}, {"id": 3, "past": {}}, {"id": "a", "past": []}, {"id": "a", "past": {"x": "y", "z": 4}}]:
		var state := saved(ann)
		state.friends.along = bad
		check(not Mend.home(state, content, NOW).is_empty(), "%s is mended" % [bad])
		check(Mend.home(state, content, NOW).is_empty() and Along.id_of(state) != "", "once")
		Along.hand_on(ann.state, state, content)
	for part: String in ["away", "along", "name", "hidden"]:
		for bad: Variant in [null, 7, "x", [], {}]:
			var second := begin(ann, "id-second", NOW + 10.0)
			second.state.friends[part] = bad
			Mend.home(second.state, content, NOW)
			var back := go(ann, second, NOW + 20.0)
			check(codes(back).size() == 1, "%s as %s: Ben is still a friend" % [part, bad])
	Along.hand_on({}, ann.state, content)
	Along.hand_on(ann.state, {}, content)


func test_a_long_time() -> void:
	meet()
	var homes: Array[Sim] = [ann]
	for i in 45:
		homes.append(begin(homes[-1], "id-%d" % i, NOW + 10.0 * i))
	check(homes[-1].state.friends.along.past.size() <= Along.MOST_PAST and homes[-1].state.friends.along.id == "id-ann", "what is kept of homes before has an end")
	check(codes(homes[-1]) == [Visits.of(ben).code], "and Ben has come all the way")
