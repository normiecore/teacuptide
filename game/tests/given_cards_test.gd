extends "res://tests/radio_lines_test.gd"
## Pictures and cards that friends give each other: the rules, between two homes, and what comes damaged or from somebody
## who means harm.
##   scripts/test.py given_cards

const LINE := {"eye": [1.0, 3.0, 9.0, 0.0, 0.0, 0.0, 1.0, 1.1, 0.0, 0.0], "hour": 17.5, "sun": 0.4, "crab": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0], "land": "terrace_1", "about": [],
	"cast": [{"id": "hermit", "at": [1, 0, 1, 0], "act": "", "for": 0, "n": 0}],
	"me": {"at": [2, 0, 4, 0.5], "act": "wave", "looks": {"skin": 2}, "on": {"head": {"id": "straw_hat", "dye": ""}}, "rosy": true}, "friends": [], "clothes": []}

var records := {}  ## What lies in iCloud.


func _initialize() -> void:
	OS.add_logger(slips)
	Visits.switched_on = true
	for test: String in ["who_can", "given_and_taken", "another_friend", "three_at_most", "room_for_all", "two_weeks_out", "letting_go", "stopping", "what_cannot", "typed_things", "designs", "harm", "in_a_note", "saved"]:
		ann = home("ann", "n_fern")
		ben = home("ben", "n_wren")
		pal = meet()[0]
		his = Visits.friends(ann)[0]
		fetch_key(pal)
		records.clear()
		var before := failures.size()
		call("test_" + test)
		for slip: String in slips.said.slice(0, 3):
			check(false, "%s: a slip in the rules, %s" % [test, slip])
		slips.said.clear()
		print(("ok      " if failures.size() == before else "FAILED  ") + test)
	for f in failures:
		printerr("FAILED: " + f)
	print("Given cards test passed" if failures.is_empty() else "Given cards test failed")
	quit(0 if failures.is_empty() else 1)


func a_line(more := {}) -> String:
	return JSON.stringify(LINE.duplicate(true).merged({"things": [["bench", 2, 3, 1, 41], ["taro", 3, 3, 2, 42]]}).merged(more, true))


func a_card(words := "Tea at four", more := []) -> Dictionary:
	var design := CardDesign.fresh("kraft", "At home, 29 December 2026")
	design.items.append(CardDesign.words(words, "pencil", CardDesign.INKS[2], CardDesign.FIRST))
	design.items.append(CardDesign.sticker("me", Vector2(80, 90)))
	design.items.append_array(more)
	return {"card": design, "of_again": a_line(), "again": "", "by": ""}


func give(p: Dictionary, now := NOW) -> bool:
	var text := GivenCards.packed(p, content, now, {"looks": ben.state.get("looks"), "on": {}})
	if text == "" or GivenCards.can_give(ben, pal) != "":
		return false
	var r := GivenCards.record(Visits.new_code(Visits.KEY_LONG))
	records[r] = lock_for(pal.shut, text)
	var n := Visits._next_n(pal, now)
	return GivenCards.give(ben, pal, n, r, lock_for(pal.shut, GivenCards.to_lock(pal, n, r, records[r], now)), now)


## What Ann makes of Ben's note.
func take(now := NOW) -> Array:
	var out := []
	var note := GivenCards.in_note(ann, Visits.note(ben, pal, {"kind": "moss"}))
	for c: Dictionary in note.get("cards", []):
		var says := GivenCards.opened(ann, his, c.n, unlock_for(ann, c.x), now)
		if not says.is_empty() and records.has(says.r) and records[says.r].sha256_text() == says.h:
			out.append(GivenCards.unpacked(unlock_for(ann, records[says.r]), content, now).merged({"n": c.n}))
	return out


func test_who_can() -> void:
	check(GivenCards.can_give(ben, pal) == "radio" and not give(a_card()), "not before her radio is on")
	both_on()
	check(GivenCards.can_give(ben, pal) == "" and give(a_card()), "then he can")
	his.mute = true
	check(take().is_empty(), "she doesn't get any from somebody she won't read")


func test_given_and_taken() -> void:
	both_on()
	check(give(a_card()), "a card")
	check(give({"again": a_line(), "by": ""}), "and a plain picture")
	check(not Visits.note(ben, pal, {"kind": "moss"}).contains("Tea at") and not records.values().any(func(t: String) -> bool: return t.contains("Tea at")), "nobody can read it on the way")
	check(JSON.stringify(pal.cards).length() < 2500, "and his home keeps only little of it: %d" % JSON.stringify(pal.cards).length())
	var got := take()
	check(got.size() == 2 and got[0].card.items.any(func(i: Dictionary) -> bool: return i.get("text") == "Tea at four") and got[1].card.is_empty(), "she has both, in order: %s" % [got.map(func(g: Dictionary) -> Dictionary: return g.card)])
	if got.size() < 2:
		return
	check(got[0].card.items.any(func(i: Dictionary) -> bool: return i.get("text") == "At home, 29 December 2026"), "with the place and the day")
	check(got[0].card.items.any(func(i: Dictionary) -> bool: return i.k == "sticker" and i.id.begins_with("me:")), "his own face is his, and not hers")
	var line := DrawnAgain.read(got[0].again)
	check(line.things.size() == 2 and line.me.on.has("head") and line.me.act == "wave", "all that was in the picture is in it: %s" % got[0].again)
	deliver(pal)
	GivenCards.taken(ann, his, got[0].n)
	GivenCards.take_read(ben, pal, gate())
	check(pal.cards.size() == 1 and Visits.of(ben).gone.size() == 1 and int(pal.sent) == -1, "the one she has goes from iCloud: %s" % [Visits.of(ben).gone])
	check(take().size() == 1, "and she isn't given it twice")
	check(not his.has("heard"), "what she has read on the radio is another matter")


func test_another_friend() -> void:
	both_on()
	give(a_card())
	var c: Dictionary = pal.cards[0]
	var plain: Dictionary = JSON.parse_string(unlock_for(ann, c.x))
	check(not GivenCards.opened(ann, his, c.n, JSON.stringify(plain), NOW).is_empty(), "his own is his")
	for wrong: Dictionary in [{"p": ""}, {"p": null}, {"r": "card-" + Visits.new_code(Visits.KEY_LONG)}, {"h": "x"}, {"r": "home-" + Visits.of(ann).code}, {"r": 4}, {"at": 5}, {"n": 99}]:
		check(GivenCards.opened(ann, his, c.n, JSON.stringify(plain.merged(wrong, true)), NOW).is_empty(), "nobody passes for him with %s" % [wrong])
	check(GivenCards.opened(ann, his, c.n + 1, JSON.stringify(plain), NOW).is_empty(), "nor uses it again")


func test_three_at_most() -> void:
	both_on()
	for i in GivenCards.MOST:
		check(give(a_card()), "three can wait")
	check(GivenCards.can_give(ben, pal) == "full" and not give(a_card()), "and no more")
	GivenCards.take_back(ben, pal, int(pal.cards[1].n))
	check(take().size() == 2 and Visits.of(ben).gone.size() == 1 and give(a_card()), "one that is taken back makes room")


func test_room_for_all() -> void:
	both_on()
	var others := {"uid": 77, "code": "OTHER", "cards": range(GivenCards.MOST_OUT).map(func(i: int) -> Dictionary: return {"n": i, "r": "card-%d" % i, "x": "x", "at_utc": NOW})}
	Visits.pals(ben).append(others)
	check(GivenCards.can_give(ben, pal) == "full_all", "so many out at once, whoever they are for")


func test_two_weeks_out() -> void:
	both_on()
	give(a_card())
	var later := NOW + RadioLines.LASTS + 60.0
	check(take(later).is_empty(), "too old for her")
	GivenCards.end_old(ben, later)
	check(not pal.has("cards") and Visits.of(ben).gone.size() == 1, "and gone from iCloud")


func test_letting_go() -> void:
	both_on()
	give(a_card())
	var r: String = pal.cards[0].r
	check(r in Visits.records(ben), "it is among what he keeps in iCloud")
	Visits.let_go(ben, pal)
	check(r in Visits.of(ben).gone, "it goes with the friend")


func test_stopping() -> void:
	both_on()
	give(a_card())
	var r: String = pal.cards[0].r
	pal.carded = 5
	Visits.stop(ben)
	check(r in Visits.of(ben).gone and not pal.has("cards") and not pal.has("carded"), "and with Stop visits")


func test_what_cannot() -> void:
	both_on()
	var drawn := CardDesign.line(CardDesign.INKS[0], 5.0)
	drawn.points = [1, 2, 3, 4]
	check(GivenCards.why_not(a_card("Hi", [drawn])) == "drawn", "nothing a finger drew")
	for said: String in ["see www.example.com", "call 0412 345 678"]:
		check(GivenCards.why_not(a_card(said)) == "words", "nor what can't be said: " + said)
	check(GivenCards.why_not({"again": "", "by": ""}) == "undrawable", "nor what has no line")
	check(GivenCards.why_not({"again": a_line(), "by": "Wren"}) == "undrawable", "nor what somebody else made")
	var then := a_card()
	then.card.then = true
	check(GivenCards.why_not(then) == "undrawable", "nor then and now")
	check(GivenCards.why_not(a_card()) == "" and GivenCards.why_not({"again": a_line(), "by": ""}) == "", "anything else")


## Nothing that was typed or painted, or that is only the player's business, is in the line.
func test_typed_things() -> void:
	var secret := {"look": {"photo": "1766000000123", "painting": "x", "up": true, "secret": "zeppelin"}, "pal": "zeppelin", "gift": "zeppelin", "note": "zeppelin", "name": "zeppelin", "from": "zeppelin"}
	var text := a_line({"things": [["bench", 2, 3, 1, 41, secret]], "name": "zeppelin", "about": ["zeppelin"], "cast": [LINE.cast[0].merged({"name": "zeppelin", "act": "Zeppelin!", "on": {"head": {"id": "zeppelin", "dye": "zeppelin"}}})],
		"me": LINE.me.merged({"name": "zeppelin", "act": "zeppelin is my name"}, true)})
	var out := GivenCards.clean_line(text, content, NOW)
	check(out != "" and not out.to_lower().contains("zeppelin") and not out.contains("1766000000123") and not out.contains("painting"), "nothing of it gets through: " + out)


func test_designs() -> void:
	var line := CardDesign.line(CardDesign.INKS[0], 5.0)
	line.points = [1, 2, 3, 4]
	var from: Dictionary = a_card("www.example.com", [line, {"k": "foil", "of": "later"}, {"k": "sticker", "id": "x".repeat(900), "at": [1, 2]}, {"k": "sticker", "id": "me:{", "at": [1, 2]}, {"k": "shape", "id": "star", "ink": "c8452f", "at": [9, 9]}]).card
	from.glitter = "zeppelin"
	from.items[0].more = "zeppelin"
	var out := GivenCards.clean_design(from, content)
	check(out.items.map(func(i: Dictionary) -> String: return i.k) == ["words", "sticker", "shape"], "only what a friend may send: %s" % [out])
	check(not JSON.stringify(out).contains("zeppelin"), "and nothing beside it")
	check(GivenCards.clean_design(out, content) == out, "twice is the same as once")


## Every part of a line wrong in turn. It is cleaned or dropped, and never a slip.
func test_harm() -> void:
	var wrongs := [null, 4, -1e300, 1e13, "x", "x".repeat(400), [], [1], [null], [[]], {}, {"id": 4}, true, [1e300, 1, 1, 1, 1, 1, 1, 1, 1, 1], ["bench", 1e300, 2, 3, 4], ["bench", 2, 3, 1, 4, {"look": []}]]
	var whole: Dictionary = JSON.parse_string(a_line({"room": [0, 0], "over": [1, 2, 3], "on": [2, 3], "nip": [1, 0, 1, 0], "scarf": [["wool", 3]], "shell": {"nth": 2}, "near": "x", "at": "river_mouth",
		"clothes": [{"id": "scarf", "at": "line", "line_uid": 41, "peg": 1}], "friends": [LINE.me]}))
	var tried := [0]
	var each: Array = [null]
	each[0] = func(v: Variant, put: Callable) -> void:
		for wrong: Variant in wrongs:
			put.call(wrong)
			var out := GivenCards.clean_line(JSON.stringify(whole), content, NOW)
			check(out == "" or GivenCards.clean_line(out, content, NOW) != "", "what is left can be read again: " + out.left(200))
			tried[0] += 1
		put.call(v)
		if v is Dictionary:
			for key: String in v.keys():
				each[0].call(v[key], func(to: Variant) -> void: v[key] = to)
		elif v is Array:
			for i: int in v.size():
				each[0].call(v[i], func(to: Variant) -> void: v[i] = to)
	for key: String in whole.keys():
		each[0].call(whole[key], func(to: Variant) -> void: whole[key] = to)
	each.clear()
	print("%d wrong lines" % tried[0])
	for text: String in ["", "x", "[]", "{}", "[".repeat(3000), "x".repeat(DrawnAgain.LONGEST + 1)]:
		check(GivenCards.clean_line(text, content, NOW) == "", "no line")
	for text: String in ["", ":", "5:", "5:AAAA", "-1:AAAA", "99999999:AAAA", "20:" + "A".repeat(400), "20:%%%%", "x".repeat(GivenCards.PACKED + 1)]:
		check(GivenCards.unpacked(text, content, NOW).is_empty(), "nothing to unpack: " + text.left(30))
	for it: Variant in [[], 4, {}, {"v": 1}, {"v": 1, "again": 4}, {"v": [], "again": "x", "card": 5}]:
		check(GivenCards.unpacked(squeezed(it), content, NOW).is_empty(), "nor in %s" % [it])
	check(GivenCards.unpacked(squeezed({"v": 2}), content, NOW).has("newer"), "one from a newer game waits")


func squeezed(it: Variant) -> String:
	var bytes := JSON.stringify(it).to_utf8_buffer()
	return "%d:%s" % [bytes.size(), Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_GZIP))]


func test_in_a_note() -> void:
	both_on()
	give(a_card())
	var good: Dictionary = JSON.parse_string(Visits.note(ben, pal, {"kind": "moss"}))
	for cards: Variant in [null, 4, "x", {}, [null], [3], [{}], [{"n": 1}], [{"n": "1", "x": "a"}], [{"n": 1e300, "x": "a"}], [{"n": -1, "x": "a"}], [{"n": 5, "x": "a".repeat(5000)}], [{"n": 5, "x": 5}]]:
		check(GivenCards.in_note(ann, JSON.stringify(good.merged({"cards": cards}, true))).get("cards", []).is_empty(), "%s is no card" % str(cards).left(60))
	check(GivenCards.in_note(ann, JSON.stringify(good.merged({"cards": range(90).map(func(i: int) -> Dictionary: return {"n": i + 1, "x": "a"})}, true))).cards.size() == GivenCards.MOST, "no more than three of them")
	check(GivenCards.in_note(ann, "{").is_empty() and GivenCards.in_note(ann, JSON.stringify(good.merged({"from": "NOBODYYYY"}, true))).is_empty(), "nor from a stranger")


func test_saved() -> void:
	both_on()
	give(a_card())
	pal.carded = 4
	var p: Dictionary = Visits.friends(through_disk(ben, NOW))[0]
	check(p.cards.size() == 1 and int(p.carded) == 4, "they are there after a night")
	Visits.shift(ben, 3600.0)
	check(float(pal.cards[0].at_utc) == NOW + 3600.0, "and move with the clock")
	for wrong: Variant in [4, "x", [3], [{"n": 1}], {}]:
		pal.cards = wrong
		pal.carded = wrong if not wrong is int else "x"
		var state := SaveFile.decode(SaveFile.encode(ben.state))
		check(not Mend.home(state, content, NOW).is_empty(), "something was mended: %s" % [wrong])
		var again := Sim.new(content, 3)
		again.resume(state, NOW)
		check(GivenCards.waiting(Visits.friends(again)[0]).is_empty() and Visits.records(again) is Array, "a broken home is mended: %s" % [wrong])
