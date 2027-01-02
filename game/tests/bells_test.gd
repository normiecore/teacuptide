extends "res://tests/meet_anytime_test.gd"
## Notifications about friends: Ann turns them on with her first invitation and puts her phone away. Ben says yes, comes
## over, leaves a present and writes in her guest book, and iCloud tells her of each. Then she lets him go, and he can't
## ring any more.
##   scripts/test.py bells


func _initialize() -> void:
	PretendCloud.Cloud.has_bells = true
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	await play([codes, asked_once, he_says_yes, he_comes_over, touched, switches, not_allowed, let_go_of, all_gone])
	finish("Bells test")


func bells(who: String) -> Bells:
	return near(who).bells


func told(kind: String) -> Array:
	return phones.ann.apple.told.filter(func(t: Array) -> bool: return t[0] == kind).map(func(t: Array) -> String: return t[1])


func bells_by(who: String) -> Array:
	return by(who).filter(func(id: String) -> bool: return id.begins_with("bell-"))


func codes() -> void:
	var one := Bells.code_of("KEY", "gift", "BEN")
	check(one.length() == 40 and one == Bells.code_of("KEY", "gift", "BEN"), "both phones work out the same")
	for other: Array in [["KEY2", "gift", "BEN"], ["KEY", "visit", "BEN"], ["KEY", "gift", "CAT"], ["KEY", "yes", ""]]:
		check(Bells.code_of(other[0], other[1], other[2]) != one, "and another for %s" % [other])


## The iPhone's own question comes only after hers, and the invitation goes out either way.
func asked_once() -> void:
	await let_visit("ann", "Fern")
	check("bells_ask" not in phones.ann.apple.asked, "nothing is asked before there is anybody to hear of")
	await press("ann", "Add a friend")
	await press("ann", "Send an invitation")
	await until(func() -> bool: return button("ann", "Yes, tell me") != null, "she is asked with the first invitation", 40.0)
	check(shared() == "", "and the message waits for it")
	await picture("ann", "bells_ask")
	await fits("ann", "asking about notifications")
	await press("ann", "Yes, tell me")
	await until(func() -> bool: return shared() != "", "then the message goes", 20.0)
	check(phones.ann.apple.asked.count("bells_ask") == 1 and Bells.KINDS.all(bells("ann").is_on), "with the iPhone's question put once and all four on")
	await until(func() -> bool: return phones.ann.apple.bells.size() == 1, "iCloud is asked to tell of a yes", 40.0)
	await quiet("ann")
	near("ann").invite()
	phones.ann.apple.said = ""
	await until(func() -> bool: return shared() != "", "a second invitation asks nothing", 40.0)
	await quiet("ann")


func he_says_yes() -> void:
	out("ann")
	await let_visit("ben", "Pip")
	await press("ben", "Close")
	await use("ben", shared())
	await until(func() -> bool: return button("ben", "Visit") != null, "he is in", 40.0)
	await until(func() -> bool: return told("yes").size() == 1, "Ann hears that somebody said yes", 60.0)
	check("Pip" not in str(shelf.records.values().filter(func(r: Dictionary) -> bool: return r.has("to"))), "his name isn't in what rang")
	await press("ben", "Later")
	out("ann", false)
	near("ann")._next = 0.0
	await until(func() -> bool: return Visits.friends(phones.ann.sim).size() == 1, "she opens the game and has a friend", 60.0)
	await until(func() -> bool: return phones.ann.apple.bells.size() == 4, "and iCloud is asked to tell of him, by name", 60.0)
	check(phones.ann.apple.bells.filter(func(b: Dictionary) -> bool: return b.text.begins_with("Pip ")).size() == 3, "%s" % [phones.ann.apple.bells])


func he_comes_over() -> void:
	await round_of("ben")
	out("ann")
	pal("ben").rang_utc = 0.0  # His yes was long ago.
	near("ben").go(pal("ben"))
	await until(func() -> bool: return told("visit").size() == 1, "she hears that he came over", 60.0)
	check(told("visit") == ["Pip has come over to your home."], "in these words: %s" % [told("visit")])
	phones.ben.sim.state.bag.gifts["ginger"] = 3
	await quiet("ben")
	await pull_out("ben", "gift", "ginger")
	await until(func() -> bool: return told("gift").size() == 1, "and that he left a gift", 60.0)
	check(by("ben").any(func(id: String) -> bool: return id.begins_with("door-") and "ginger" in PretendLock.as_read(phones.ann.sim, shelf.records[id].text)), "which is there by then")
	phones.ben.main.together.guests.write("moon", "")
	await until(func() -> bool: return told("page").size() == 1, "and that he wrote in her book", 60.0)
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "he goes home", 60.0)
	await quiet("ben")
	await round_of("ben")
	near("ben").go(pal("ben"))
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "and comes straight back", 60.0)
	await wait(5.0)
	check([told("visit").size(), told("gift").size(), told("page").size()] == [1, 1, 1], "which rings nothing twice: %s" % [phones.ann.apple.told])
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "home again", 60.0)
	await quiet("ben")
	check(bells_by("ben").size() == 4, "one record for each kind: %s" % [bells_by("ben")])


func touched() -> void:
	out("ann", false)
	await quiet("ann")
	near("ann")._next = 900.0
	phones.ann.apple.happened.emit({"e": "bell_touched", "kind": "gift"})
	await until(func() -> bool: return phones.ann.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel"), "a touch on one opens the game, and his gift is there soon", 60.0)
	await until(func() -> bool: return not near("ann")._busy, "the round ends", 60.0)
	await quiet("ann")


func switches() -> void:
	bells("ann").open_page()
	await picture("ann", "bells_page")
	await fits("ann", "notifications")
	bells("ann")._switch("visit")
	await until(func() -> bool: return not phones.ann.apple.bells.any(func(b: Dictionary) -> bool: return b.kind == "visit"), "with visits off iCloud isn't asked to tell of them", 20.0)
	check(phones.ann.apple.bells.any(func(b: Dictionary) -> bool: return b.kind == "gift"), "and the others stay")
	await until(func() -> bool: return bells("ann")._sending == 0, "it has answered")
	shelf.down = true
	bells("ann")._switch("gift")
	await until(func() -> bool: return bells("ann").trouble, "without iCloud it is known")
	check("isn't answering" in read_page("ann") and "as they did before" in read_page("ann"), "and said: " + read_page("ann"))
	await picture("ann", "bells_later")
	await fits("ann", "notifications without iCloud")
	near("ann")._next = 900.0  # No round comes to help.
	shelf.why = Letters.SIGNED_OUT
	await until(func() -> bool: return "isn't signed in" in read_page("ann"), "the open page asks again by itself, and says so if the phone is signed out", 30.0)
	await picture("ann", "bells_signed_out")
	await fits("ann", "notifications while signed out")
	shelf.down = false
	shelf.why = 3
	await until(func() -> bool: return not bells("ann").trouble and "iCloud" not in read_page("ann"), "once iCloud answers, the words go by themselves", 60.0)
	check(near("ann")._next > 600.0, "without a round")
	shelf.down = true
	bells("ann")._switch("gift")
	await until(func() -> bool: return bells("ann").trouble, "a change that didn't go")
	shelf.down = false
	bells("ann")._switch("gift")
	await until(func() -> bool: return not bells("ann").trouble, "taken back, it doesn't stay in trouble", 20.0)
	phones.ann.main.hud.close()
	shelf.down = true
	bells("ann")._switch("gift")
	await until(func() -> bool: return bells("ann").trouble, "and again")
	phones.ann.main.hud.close()
	bells("ann")._again = 90.0
	shelf.down = false
	bells("ann").open_page()
	await until(func() -> bool: return not bells("ann").trouble, "whoever opens the page needn't wait", 5.0)
	bells("ann")._switch("visit")
	await until(func() -> bool: return phones.ann.apple.bells.size() == 4 and not bells("ann").trouble, "both are on again", 20.0)
	await quiet("ann")


func not_allowed() -> void:
	phones.ann.apple.may = false  # Switched off in the iPhone's own Settings.
	bells("ann").woke()
	await until(func() -> bool: return not bells("ann").may, "the game hears of it")
	bells("ann").open_page()
	check(button("ann", "Open iPhone Settings") != null and "isn't letting" in read_page("ann"), "and the page says where to go: " + read_page("ann"))
	await picture("ann", "bells_shut")
	await fits("ann", "notifications that the iPhone doesn't allow")
	phones.ann.apple.may = true
	bells("ann").woke()
	await until(func() -> bool: return bells("ann").may and button("ann", "Open iPhone Settings") == null, "once allowed, it goes by itself")
	await quiet("ann")


func let_go_of() -> void:
	var before: Array = phones.ann.apple.bells.duplicate(true)
	Visits.let_go(phones.ann.sim, pal("ann"))
	await round_of("ann")
	await until(func() -> bool: return phones.ann.apple.bells.is_empty(), "she lets him go, and nothing tells of him any more", 40.0)
	check(not before.is_empty() and bells("ann").wanted().is_empty(), "nor would it")


func all_gone() -> void:
	await round_of("ben")
	Visits.stop(phones.ben.sim)
	near("ben")._next = 0.0
	await until(func() -> bool: return by("ben").is_empty(), "Ben stops visits, and every bell of his is gone from iCloud too", 60.0)
