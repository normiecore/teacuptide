extends "res://tests/visits_test.gd"
## Lines that friends leave for each other with the radio: the rules, between two homes.
##   scripts/test.py radio_lines

var pal: Dictionary  ## Ben's friend Ann.
var his: Dictionary  ## Ann's friend Ben.


func _initialize() -> void:
	OS.add_logger(slips)
	Visits.switched_on = true
	for test: String in ["off_at_first", "a_word", "left_and_read", "somebody_else", "taken_back", "five_at_most", "two_weeks", "not_read_any_more", "stopping_visits", "wrong_things", "calls", "the_sea_brings_one", "the_clock"]:
		ann = home("ann", "n_fern")
		ben = home("ben", "n_wren")
		pal = meet()[0]
		his = Visits.friends(ann)[0]
		fetch_key(pal)
		var before := failures.size()
		call("test_" + test)
		for slip: String in slips.said.slice(0, 3):
			check(false, "%s: a slip in the rules, %s" % [test, slip])
		slips.said.clear()
		print(("ok      " if failures.size() == before else "FAILED  ") + test)
	for f in failures:
		printerr("FAILED: " + f)
	print("Radio lines test passed" if failures.is_empty() else "Radio lines test failed")
	quit(0 if failures.is_empty() else 1)


func turn_on(sim: Sim) -> void:
	sim.state.friends.writes = true
	sim.state.friends.agreed = Chat.RULES
	sim.state.friends.airs = true


func lock_for(shut: String, text: String) -> String:
	return PretendLock.craft("lock", {"shut": shut, "text": text}).text


func unlock_for(sim: Sim, text: String) -> String:
	return PretendLock.craft("unlock", {"open": Visits.of(sim).lock.open, "text": text}).get("text", "")


## Locks the word of `sim` for each friend it is still missing for.
func words_of(sim: Sim) -> void:
	for p: Dictionary in RadioLines.without_word(sim):
		RadioLines.give_word(sim, p, lock_for(p.shut, RadioLines.word_for(sim, p)))


## What `to` makes of the note that `from` keeps at their door: every line it can read.
func hand_over(from: Sim, p: Dictionary, to: Sim, now := NOW) -> Array:
	var note := RadioLines.in_note(to, Visits.note(from, p, {"kind": "moss"}))
	if note.is_empty():
		return []
	if RadioLines.needs_air(note.pal, note.air):
		RadioLines.take_air(to, note.pal, note.air, unlock_for(to, note.air))
	return note.lines.map(func(l: Dictionary) -> Dictionary: return RadioLines.opened(to, note.pal, l.n, unlock_for(to, l.x), now)).filter(func(l: Dictionary) -> bool: return not l.is_empty())


func leave(text: String, now := NOW) -> bool:
	var n := Visits._next_n(pal, now)
	return RadioLines.can_leave(pal) and RadioLines.leave(ben, pal, n, lock_for(pal.shut, RadioLines.to_lock(pal, n, text, now)), now)


## Both have a radio that is on, and each knows it of the other.
func both_on() -> void:
	for sim: Sim in [ann, ben]:
		turn_on(sim)
		words_of(sim)
	hand_over(ann, his, ben)
	hand_over(ben, pal, ann)


func test_off_at_first() -> void:
	check(not RadioLines.is_on(ann) and RadioLines.without_word(ann).is_empty(), "nobody may write before it is turned on")
	check(not Visits.note(ann, his, {"kind": "moss"}).contains("\"air\""), "and nothing says so")
	ann.state.friends.airs = true
	check(not RadioLines.is_on(ann), "writing has to be on as well")
	ann.state.friends.writes = true
	check(not RadioLines.is_on(ann), "and the rules agreed to")
	ann.state.friends.agreed = float(Chat.RULES)
	check(RadioLines.is_on(ann), "then it is on, also as a saved home brings it back")
	ann.state.friends.erase("writes")
	ann.state.friends.erase("agreed")
	check(not RadioLines.can_leave(pal) and not leave("hello"), "Ben can't leave her anything")


func test_a_word() -> void:
	turn_on(ann)
	check(RadioLines.without_word(ann) == [his], "her word for Ben is still to be locked")
	words_of(ann)
	check(RadioLines.without_word(ann).is_empty(), "once")
	check(not Visits.note(ann, his, {"kind": "moss"}).contains(RadioLines.word_for(ann, his)), "nobody else can read it")
	hand_over(ann, his, ben)
	check(pal.air.w == RadioLines.word_for(ann, his) and RadioLines.can_leave(pal), "Ben has it, and may write to her")
	check(RadioLines.word_for(ann, his) != RadioLines.word_for(ann, {"code": "OTHER"}), "another friend gets another")
	check(not RadioLines.hears(ben, pal), "his own is still off")


func test_left_and_read() -> void:
	both_on()
	check(leave("Have you seen the zeppelin?"), "he leaves a line")
	check(not Visits.note(ben, pal, {"kind": "moss"}).contains("zeppelin"), "which nobody can read on the way")
	check(not JSON.stringify(ben.state).contains("zeppelin"), "and which isn't saved as he wrote it")
	var got := hand_over(ben, pal, ann)
	check(got.size() == 1 and got[0].text == "Have you seen the zeppelin?", "she reads it: %s" % [got])
	deliver(pal)
	check(hand_over(ben, pal, ann).size() == 1, "it stays until she has")
	RadioLines.read_to(ann, his, got[0].n)
	check(hand_over(ben, pal, ann).is_empty(), "then it is no news")
	RadioLines.take_read(ben, pal, gate())
	check(not pal.has("lines") and int(pal.sent) == -1, "and it goes from her door with his next note")


## Cat is a friend of Ann's as well, and has her key. She still can't pass for Ben.
func test_somebody_else() -> void:
	both_on()
	var n := 7
	var wrong := {"t": "It's me, Ben", "n": n, "at": int(NOW)}
	for proof: Variant in [null, "", RadioLines._proof("air", n, int(NOW), wrong.t), RadioLines._proof(RadioLines.word_for(ann, {"code": "CAT"}), n, int(NOW), wrong.t)]:
		check(RadioLines.opened(ann, his, n, JSON.stringify(wrong.merged({"p": proof})), NOW).is_empty(), "a line without Ben's word isn't his")
	var good := RadioLines.to_lock(pal, n, wrong.t, NOW)
	check(not RadioLines.opened(ann, his, n, good, NOW).is_empty(), "with it, it is")
	check(RadioLines.opened(ann, his, n + 1, good, NOW).is_empty(), "but not as another line")
	check(RadioLines.opened(ann, his, n, good.replace("me, Ben", "me, Bob"), NOW).is_empty(), "or with other words")


func test_taken_back() -> void:
	both_on()
	leave("one")
	leave("two")
	RadioLines.take_back(ben, pal, int(pal.lines[0].n))
	var got := hand_over(ben, pal, ann)
	check(got.size() == 1 and got[0].text == "two", "what is taken back isn't there: %s" % [got])
	RadioLines.take_back(ben, pal, int(pal.lines[0].n))
	check(not pal.has("lines"), "nor is the other")


func test_five_at_most() -> void:
	both_on()
	for i in RadioLines.MOST:
		check(leave("line %d" % i), "there is room for five")
	check(not leave("one more"), "and not for another")
	var got := hand_over(ben, pal, ann)
	check(got.map(func(l: Dictionary) -> String: return l.text) == range(5).map(func(i: int) -> String: return "line %d" % i), "in the order he wrote them: %s" % [got])
	RadioLines.read_to(ann, his, got[2].n)
	RadioLines.take_read(ben, pal, gate())
	check(pal.lines.size() == 2 and leave("one more"), "room again for those she has read")


func test_two_weeks() -> void:
	both_on()
	leave("old news")
	var later := NOW + RadioLines.LASTS + 60.0
	check(hand_over(ben, pal, ann, later).is_empty(), "she isn't shown what is older than two weeks")
	RadioLines.end_old(ben, later - 120.0)
	check(pal.has("lines"), "until then it waits")
	RadioLines.end_old(ben, later)
	check(not pal.has("lines") and int(pal.sent) == -1, "then his phone takes it out of iCloud")


func test_not_read_any_more() -> void:
	both_on()
	his.mute = true
	RadioLines.take_words_back(ann)
	check(not Visits.note(ann, his, {"kind": "moss"}).contains("\"air\"") and not RadioLines.hears(ann, his), "her note doesn't ask for his lines any more")
	var note := RadioLines.in_note(ben, Visits.note(ann, his, {"kind": "moss"}))
	check(note.air == "", "his phone sees that")
	RadioLines.lose_air(ben, pal)
	check(not leave("hello?"), "and he can leave nothing")
	his.erase("mute")
	check(RadioLines.without_word(ann) == [his], "it can be had again")


func test_stopping_visits() -> void:
	both_on()
	leave("soon gone")
	Visits.stop(ben)
	check(not pal.has("lines") and not pal.has("air") and not pal.has("air_out"), "with Stop visits every line goes")


func test_wrong_things() -> void:
	both_on()
	leave("fine")
	var good: Dictionary = JSON.parse_string(Visits.note(ben, pal, {"kind": "moss"}))
	for lines: Variant in [null, 4, "x", {}, [null], [3], [{}], [{"n": 1}], [{"n": "1", "x": "a"}], [{"n": 1e300, "x": "a"}], [{"n": -1, "x": "a"}], [{"n": 5, "x": "a".repeat(5000)}], [{"n": 5, "x": 5}], range(500)]:
		var note := RadioLines.in_note(ann, JSON.stringify(good.merged({"lines": lines}, true)))
		check(note.lines.is_empty(), "%s is no line" % str(lines).left(60))
	for air: Variant in [null, 5, [], "a".repeat(5000)]:
		check(RadioLines.in_note(ann, JSON.stringify(good.merged({"air": air}, true))).air == "", "nor is that a word")
	for text: String in ["", "[]", "{", "{}", "{\"from\": 4}"]:
		check(RadioLines.in_note(ann, text).is_empty(), "nor that a note")
	check(RadioLines.in_note(ann, JSON.stringify(good.merged({"shut": "another"}, true))).is_empty(), "a note with another lock isn't by Ben")
	check(RadioLines.in_note(ann, JSON.stringify(good.merged({"from": "NOBODYYYY"}, true))).is_empty(), "nor is a stranger's")
	for plain: Variant in ["", "x", "[]", "{}", JSON.stringify({"t": 5}), JSON.stringify({"t": "a", "n": [], "at": {}, "p": 4})]:
		check(RadioLines.opened(ann, his, 5, plain, NOW).is_empty(), "nor is %s a line" % plain)
	for said: String in ["www.example.com", "call 0412 345 678"]:
		check(RadioLines.opened(ann, his, 9, RadioLines.to_lock(pal, 9, said, NOW), NOW).is_empty(), "what can't be said is dropped by her phone too: " + said)
	for wrong: Variant in [4, "x", [3], [{"n": 1}], {}]:
		his.lines = wrong
		his.air = wrong
		his.air_out = wrong
		his.heard = wrong
		his.mute = wrong
		var state := SaveFile.decode(SaveFile.encode(ann.state))
		check(not Mend.home(state, content, NOW).is_empty(), "something was mended: %s" % [wrong])
		var again := Sim.new(content, 3)
		again.resume(state, NOW)
		var p: Dictionary = Visits.friends(again)[0]
		check(RadioLines.for_note(p) is Dictionary and not RadioLines.can_leave(p), "a broken home is mended: %s" % [wrong])


func test_calls() -> void:
	var mark := RadioLines.call_mark("secret", Visits.of(ben).code, "123")
	check(RadioLines.caller(ann, "secret", mark, "123") == his, "she knows who calls")
	check(RadioLines.caller(ann, "secret", mark, "124").is_empty() and RadioLines.caller(ann, "other", mark, "123").is_empty(), "and nobody can use it again")
	check(not mark.contains(Visits.of(ben).code), "it doesn't say his code")


func test_the_sea_brings_one() -> void:
	check(SeaFinds.next(ann, NOW) != SeaFinds.RADIO, "not among the first")
	SeaFinds.of(ann).made["washed_bottle"] = {"n": 1, "t": NOW}
	check(SeaFinds.wants_radio(ann) and SeaFinds.next(ann, NOW) == SeaFinds.RADIO, "it is next for somebody with a friend")
	var alone := home("cat", "n_teal")
	SeaFinds.of(alone).made["washed_bottle"] = {"n": 1, "t": NOW}
	check(not SeaFinds.wants_radio(alone), "and not for anybody else")
	SeaFinds.bring_whole(ann, SeaFinds.RADIO, NOW)
	check(ann.stored_count(SeaFinds.RADIO) == 1 and not SeaFinds.wants_radio(ann), "there is one of them")
	var again := through_disk(ann, NOW)
	check(again.stored_count(SeaFinds.RADIO) == 1, "also after a night")


func test_the_clock() -> void:
	both_on()
	leave("hello")
	var was := float(pal.lines[0].at_utc)
	Visits.shift(ben, 3600.0)
	check(float(pal.lines[0].at_utc) == was + 3600.0, "a line moves with the clock")
	var again := through_disk(ben, NOW)
	check(Visits.friends(again)[0].lines.size() == 1 and RadioLines.can_leave(Visits.friends(again)[0]), "and is there after a night")
