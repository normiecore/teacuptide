extends "res://tests/meet_anytime_test.gd"
## Invitations and codes when something is in the way: a full house, no iCloud on this phone, no answer from it, another
## page or a story, a clock that is wrong, and somebody who has only just got the game.
##   scripts/test.py break_invites


## One phone's way to a pretend iCloud that can also be slow or say nothing at all, for a phone that isn't signed in too.
class Fickle extends PretendCloud.Cloud:
	var signed_out := false
	var mute := false
	var slow := 0.0

	func ask(what: String, with := {}) -> bool:
		if what in ["publish", "visit", "unpublish"]:
			if mute:
				return true
			if signed_out and what != "visit":
				shelf.on_way.append([0.15, self, {"e": "cloud_failed", "about": what, "id": with.id, "code": 9}])
				return true
		var there := shelf.on_way.size()
		var out := super(what, with)
		if what in ["publish", "visit", "unpublish"] and shelf.on_way.size() > there:
			shelf.on_way[-1][0] += slow
		return out


func new_apple() -> Pretend:
	var c := Fickle.new()
	c.shelf = shelf
	return c


func home_for(who: String) -> Dictionary:
	return preload("res://tests/homes.gd").new_home(Content.new()) if who == "new" else super(who)


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	if OS.has_environment("ALL"):
		await play([twice, each_other, let_go_and_back, own_other_phone, full_house, signed_out, two_at_once, late_and_busy, no_answer, stopped_elsewhere, clock_ahead, link_in_a_talk, link_while_away, link_twice, run_out, back_by_a_link, put_away_before_the_answer, both_at_once, stop_with_a_guest, brand_new])
	else:  # What once went wrong. The rest has always held, and takes longer.
		await play([own_other_phone, full_house, signed_out, no_answer, stopped_elsewhere, clock_ahead, link_twice, back_by_a_link, put_away_before_the_answer])
	finish("Invitations test")


## Everybody is a stranger again, with visits on and nothing in iCloud.
func strangers() -> void:
	for who: String in phones:
		var p: Phone = phones[who]
		p.apple.mute = false
		p.apple.signed_out = false
		p.apple.slow = 0.0
		p.main.clock.skipped = 0.0
		if p.main.mode != p.main.Mode.HOME:
			p.main.together.go_home()
			await until(func() -> bool: return p.main.mode == p.main.Mode.HOME, who + " goes home", 60.0)
		await until(func() -> bool: return not near(who)._busy, who + "'s round is over", 300.0)
		p.main.hud.close()
	shelf.records.clear()
	for who: String in phones:
		var sim: Sim = phones[who].sim
		Friends.ensure(sim)
		sim.state.friends.erase("away")
		sim.state.friends.shown = true
		Friends.call_me(sim, {"ann": "Fern", "ben": "Pip"}.get(who, "Teal"))
		near(who).moved_in([])
		near(who).letters.trouble = 0
		near(who)._next = 900.0
		Visits.take_lock(sim, await near(who).letters.new_lock())
		phones[who].apple.said = ""
		await quiet(who)


## Somebody's invitation, all the way to the share sheet.
func invites(who: String) -> String:
	phones[who].apple.said = ""
	near(who).invite()
	await until(func() -> bool: return phones[who].apple.said != "", who + " has an invitation to send", 60.0)
	phones[who].main.hud.close()
	return Visits.find_code(phones[who].apple.said)


## With whatever was open before out of the way.
func takes(who: String, code: String) -> void:
	phones[who].main.hud.close()
	await wait(0.3)
	near(who).use_code(code)


func link_of(invitation: String) -> String:
	return "teacuptide://visit/" + invitation


func says(who: String, what: String) -> bool:
	return read_page(who).contains(what)


## For one with 12 friends or a few: others who exist only on this phone, and in iCloud if `at_home`.
func made_up(who: String, many: int) -> void:
	for i in many:
		var pal := Visits.add_pal(phones[who].sim, Visits.new_code(), "=Friend%d" % i, 1000.0)
		pal.shut = "x".repeat(Visits.SHUT_LONG)


# --- What holds -----------------------------------------------------------------------------------------------------


func twice() -> void:
	await strangers()
	var code := await invites("ann")
	for i in 2:
		await takes("ben", code)
		await until(func() -> bool: return button("ben", "Visit") != null, "Ben is in", 40.0)
		check(says("ben", "You're friends with Fern now" if i == 0 else "a friend of yours already"), "and hears which: " + read_page("ben"))
		phones.ben.main.hud.close()
	check(phones.ben.sim.stored_count(Visits.HALF) == 1 and Visits.pals(phones.ben.sim).size() == 1, "one friend, one half shell")


func each_other() -> void:
	await strangers()
	var halves := [phones.ann.sim.stored_count(Visits.HALF), phones.ben.sim.stored_count(Visits.HALF)]
	var anns := await invites("ann")
	var bens := await invites("ben")
	await takes("ann", bens)
	await takes("ben", anns)
	for who: String in ["ann", "ben"]:
		await until(func() -> bool: return button(who, "Visit") != null, who + " is in", 60.0)
		phones[who].main.hud.close()
	for who: String in ["ann", "ben", "ann", "ben"]:
		await round_of(who)
	for who: String in ["ann", "ben"]:
		check(Visits.friends(phones[who].sim).size() == 1 and Visits.knocks(phones[who].sim).is_empty() and near(who).copies.size() == 1, who + " has one friend and a way in")
	check(phones.ann.sim.stored_count(Visits.HALF) == halves[0] + 1 and phones.ben.sim.stored_count(Visits.HALF) == halves[1] + 1, "one half each")


func let_go_and_back() -> void:
	await strangers()
	var old := await invites("ann")
	await takes("ben", old)
	await until(func() -> bool: return button("ben", "Visit") != null, "Ben is in", 40.0)
	phones.ben.main.hud.close()
	await round_of("ben")
	await round_of("ann")
	check(Visits.friends(phones.ann.sim).size() == 1, "Ann knows him")
	Visits.let_go(phones.ann.sim, Visits.pals(phones.ann.sim)[0])
	await round_of("ann")
	await takes("ben", old)
	await until(func() -> bool: return says("ben", "doesn't work any more"), "the old one is no use", 40.0)
	phones.ben.main.hud.close()
	await round_of("ben")
	await round_of("ann")
	check(Visits.pals(phones.ann.sim).is_empty() and Visits.knocks(phones.ann.sim).is_empty(), "and Ann isn't bothered")
	near("ben").go(pal("ben"))
	await until(func() -> bool: return toast("ben").contains("isn't open to visitors") or toast("ben").contains("isn't in sight"), "nor can he go there: " + toast("ben"), 30.0)
	var new := await invites("ann")
	await takes("ben", new)
	await until(func() -> bool: return button("ben", "Visit") != null, "a new one lets him in again", 40.0)
	await press("ben", "Visit")
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "and over", 40.0)
	await round_of("ben")
	await round_of("ann")
	check(Visits.friends(phones.ann.sim).size() == 1, "and Ann has him back")


## The same home on another phone doesn't know of the invitation.
func own_other_phone() -> void:
	await strangers()
	var code := await invites("ann")
	Visits.of(phones.ann.sim).invites = []
	await takes("ann", code)
	await until(func() -> bool: return button("ann", "Close") != null, "an answer", 40.0)
	check(says("ann", "That's your own"), "it is called her own: " + read_page("ann"))


# --- What didn't ----------------------------------------------------------------------------------------------------


func full_house() -> void:
	await strangers()
	made_up("ann", Visits.PLACES)
	near("ann").invite()
	await until(func() -> bool: return says("ann", "fifty friends") or phones.ann.apple.said != "", "an answer", 900.0)
	check(phones.ann.apple.said == "", "with no room nobody is invited")


func signed_out() -> void:
	await strangers()
	var code := await invites("ann")
	phones.ben.apple.signed_out = true
	await takes("ben", code)
	await until(func() -> bool: return button("ben", "Visit") != null, "Ben is in", 60.0)
	check(says("ben", "isn't signed in to iCloud"), "and hears why Ann won't know: " + read_page("ben"))
	phones.ben.main.hud.close()
	phones.ben.apple.signed_out = false
	await round_of("ben")
	await round_of("ann")
	check(Visits.friends(phones.ann.sim).size() == 1, "later she does")


## He asks for one home, hears nothing for a while, and asks for another.
func two_at_once() -> void:
	await strangers()
	await turn_on("cat")
	Friends.call_me(phones.cat.sim, "Teal")
	phones.cat.sim.state.friends.shown = true
	Visits.take_lock(phones.cat.sim, await near("cat").letters.new_lock())
	for who: String in ["ann", "cat"]:
		await takes("ben", await invites(who))
		await until(func() -> bool: return button("ben", "Visit") != null, "Ben is in", 40.0)
		phones.ben.main.hud.close()
	near("ben").copies.clear()
	near("ben")._next = 900.0
	var opened := [0]
	var count := func(n: Node) -> void:
		if n is Home:
			opened[0] += 1
	phones.ben.main.crab.back.child_entered_tree.connect(count)
	phones.ben.apple.slow = -0.12
	var pals := Visits.pals(phones.ben.sim)
	near("ben").go(pals[0])
	near("ben").go(pals[1])
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "he is at one of them", 40.0)
	await wait(4.0)
	phones.ben.main.crab.back.child_entered_tree.disconnect(count)
	check(opened[0] == 1, "one home was opened, not %d" % opened[0])
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "home again", 40.0)
	var homes: Array = phones.ben.main.crab.back.get_children().filter(func(n: Node) -> bool: return n is Home)
	check(homes.size() == 1, "with only his own there: %d" % homes.size())


## The answer comes when he has begun something else.
func late_and_busy() -> void:
	await strangers()
	await takes("ben", await invites("ann"))
	await until(func() -> bool: return button("ben", "Visit") != null, "Ben is in", 40.0)
	var main: Node = phones.ben.main
	for what: String in ["postcard"]:
		await quiet("ben")
		near("ben").copies.clear()
		near("ben")._next = 900.0
		phones.ben.apple.slow = 4.0
		near("ben").go(pal("ben"))
		await wait(1.0)
		match what:
			"postcard": main.postcards.open()
		await wait(14.0)
		check(main.mode != main.Mode.VISITING, "nobody is taken away from " + what)
		phones.ben.apple.slow = 0.0
		if main.mode == main.Mode.VISITING:
			main.together.go_home()
			await until(func() -> bool: return main.mode == main.Mode.HOME, "home", 30.0)
		if main.postcards.is_open():
			main.postcards.close()
		await wait(1.0)


## iCloud says nothing at all, as on a train. She has a few friends, and a round has just begun.
func no_answer() -> void:
	await strangers()
	made_up("ann", 5)
	await round_of("ann")
	phones.ann.apple.mute = true
	near("ann")._next = 0.0
	await wait(1.0)
	near("ann").invite()
	var began: float = near("ann")._time
	await until(func() -> bool: return button("ann", "Try again") != null, "she hears that iCloud isn't answering", 400.0)
	check(near("ann")._time - began < 90.0, "in good time, not after %d seconds" % (near("ann")._time - began))


## Visits were stopped on another phone with this home, and this one finds out as she sends an invitation.
func stopped_elsewhere() -> void:
	await strangers()
	await round_of("ann")
	shelf.records.clear()
	near("ann").invite()
	await wait(4.0)
	check(not says("ann", "iCloud isn't answering"), "it isn't iCloud's fault: " + read_page("ann"))
	if button("ann", "Try again") != null:
		await press("ann", "Try again")
		await wait(30.0)
		check(not says("ann", "Getting your invitation ready"), "nor does it get ready for ever")


func clock_ahead() -> void:
	await strangers()
	var code := await invites("ann")
	phones.ben.main.clock.skipped = 20.0 * 86400.0
	await wait(1.0)
	await takes("ben", code)
	await until(func() -> bool: return button("ben", "Visit") != null or button("ben", "Try again") != null, "an answer", 60.0)
	check(button("ben", "Visit") != null, "a new invitation works whatever his clock says: " + read_page("ben"))


func link_in_a_talk() -> void:
	await strangers()
	var code := await invites("ann")
	var main: Node = phones.ben.main
	var told := [0]
	var ended := [0]
	main.close.talk(main.nipper.body, "Nipper", ["One.", "Two."], func() -> void: told[0] += 1, {"ended": func() -> void: ended[0] += 1})
	await wait(1.0)
	open_by("ben", link_of(code))
	await wait(2.0)
	await until(func() -> bool: return button("ben", "Say yes") != null, "the question comes", 20.0)
	await press("ben", "Say yes")
	await until(func() -> bool: return button("ben", "Visit") != null, "Ben is in", 40.0)
	await press("ben", "Visit")
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "over", 40.0)
	check(not main.close.has_view() and ended[0] == 1, "the talk is over: %s %s" % [main.close.has_view(), ended])


func link_while_away() -> void:
	await strangers()
	var code := await invites("ann")
	await takes("ben", code)
	await until(func() -> bool: return button("ben", "Visit") != null, "Ben is in", 40.0)
	await press("ben", "Visit")
	var main: Node = phones.ben.main
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "over", 40.0)
	await quiet("ben")
	for i in 2:
		open_by("ben", link_of(code))
		await until(func() -> bool: return toast("ben").contains("There's an invitation for you"), "he hears of it, time %d" % (i + 1), 5.0)
		main.hud.hush()
		await wait(8.0)
	main.together.go_home()
	await until(func() -> bool: return button("ben", "Say yes") != null, "and at home it opens", 60.0)


func link_twice() -> void:
	await strangers()
	var code := await invites("ann")
	phones.ben.apple.slow = 2.0
	open_by("ben", link_of(code))
	await press("ben", "Say yes")
	open_by("ben", link_of(code))
	await press("ben", "Say yes")
	await until(func() -> bool: return button("ben", "Visit") != null, "Ben is in", 60.0)
	check(Visits.pals(phones.ben.sim).size() == 1, "once")
	phones.ben.main.hud.close()


## It runs out between the question and the yes, and while he is over there.
func run_out() -> void:
	await strangers()
	var code := await invites("ann")
	var text: Dictionary = JSON.parse_string(shelf.records[Visits.invite_record(code)].text)
	text.until = int(phones.ben.main.clock.now()) + 1
	shelf.records[Visits.invite_record(code)].text = JSON.stringify(text)
	open_by("ben", link_of(code))
	await until(func() -> bool: return button("ben", "Say yes") != null, "the question")
	await wait(12.0)
	await press("ben", "Say yes")
	await wait(3.0)
	await until(func() -> bool: return says("ben", "doesn't work any more"), "it has run out", 60.0)


## The game was in the background for an hour, and the link brings it back.
func back_by_a_link() -> void:
	await strangers()
	var code := await invites("ann")
	var main: Node = phones.ben.main
	sleep("ben", true)
	main.sim.state.last_seen_utc -= 3600.0
	await wait(1.0)
	sleep("ben", false)
	open_by("ben", link_of(code))
	await wait(20.0)
	check(button("ben", "Say yes") != null, "the question is still there: " + read_page("ben"))


## He says yes, and answers a call before iCloud has answered him. And once more with the question itself.
func put_away_before_the_answer() -> void:
	await strangers()
	var code := await invites("ann")
	var main: Node = phones.ben.main
	phones.ben.apple.slow = 3.0
	open_by("ben", link_of(code))
	for what: String in ["the question", "the answer"]:
		await until(func() -> bool: return button("ben", "Say yes") != null, what + " waits for him", 20.0)
		if what == "the answer":
			await press("ben", "Say yes")
		sleep("ben", true)
		main.sim.state.last_seen_utc -= 3600.0
		await wait(1.0)
		sleep("ben", false)
		await wait(8.0)
	await until(func() -> bool: return button("ben", "Say yes") != null, "he isn't left wondering", 40.0)
	await press("ben", "Say yes")
	await until(func() -> bool: return button("ben", "Visit") != null, "and gets there in the end", 60.0)
	phones.ben.main.hud.close()
	await wait(8.0)
	check(button("ben", "Say yes") == null, "and isn't asked again")


## Two people touch the same message in the same second, and both go for the first place by her door.
func both_at_once() -> void:
	await strangers()
	if not phones.has("cat"):
		await turn_on("cat")
		await strangers()
	var code := await invites("ann")
	for who: String in ["ben", "cat"]:
		near(who).use_code(code)
	for who: String in ["ben", "cat"]:
		await until(func() -> bool: return button(who, "Visit") != null, who + " is in", 60.0)
		phones[who].main.hud.close()
	for who: String in ["ben", "cat", "ann"]:
		await round_of(who)
	check(Visits.friends(phones.ann.sim).size() == 2, "Ann has them both: %s" % [Visits.friends(phones.ann.sim).size()])
	check(int(pal("ben").slot) != int(pal("cat").slot), "each at a place of their own")


## Ben is with her when she stops visits, and has just left something.
func stop_with_a_guest() -> void:
	await strangers()
	var ben: Node = phones.ben.main
	await takes("ben", await invites("ann"))
	await until(func() -> bool: return button("ben", "Visit") != null, "Ben is in", 40.0)
	await press("ben", "Visit")
	await round_of("ann")
	await until(func() -> bool: return "ben" in names_of("ann") and "ann" in names_of("ben"), "they are together", 120.0)
	await quiet("ann")
	near("ann")._ask_stop()
	await press("ann", "Stop visits")
	await until(func() -> bool: return party("ann") == null and shelf.records.keys().filter(func(id: String) -> bool: return shelf.records[id].by == "ann").is_empty(), "her home is her own, and nothing of it is left in iCloud", 60.0)
	check(phones.ann.main.mode == phones.ann.main.Mode.HOME and toast("ann") != "", "she hears so: " + toast("ann"))
	await until(func() -> bool: return party("ben") == null, "Ben isn't kept waiting for her", 60.0)
	if ben.mode == ben.Mode.VISITING:
		ben.together.go_home()
	await until(func() -> bool: return ben.mode == ben.Mode.HOME, "and he gets home", 60.0)
	await round_of("ben")
	near("ben").go(pal("ben"))
	await until(func() -> bool: return toast("ben").contains("isn't open to visitors") or toast("ben").contains("isn't in sight"), "a visit now gets a clear word: " + toast("ben"), 40.0)


## Somebody got the game because of the invitation, and touches the link again while the crab sleeps.
func brand_new() -> void:
	await strangers()
	var code := await invites("ann")
	turn_on("new")
	await until(func() -> bool: return phones.has("new") and phones.new.main.mode == phones.new.main.Mode.WAKING, "a new home", 60.0)
	var main: Node = phones.new.main
	open_by("new", link_of(code))
	await wait(4.0)
	await tap_at("new", Vector2(200, 400))
	await wait(2.0)
	main._watered = true
	main.first._first_water(main.sim.state.home.plants[0])
	await until(func() -> bool: return button("new", main.words.crab_names[0]) != null or main.hud.find_children("*", "LineEdit", true, false).size() > 0, "a name for the crab", 60.0)
	check(button("new", "Say yes") == null, "the crab's name first")
	await type_name("new", "Bolt")
	await until(func() -> bool: return button("new", "Say yes") != null, "then the invitation", 30.0)
	await press("new", "Say yes")
	await type_name("new", "Teal")
	await press("new", "Let friends visit")
	await until(func() -> bool: return button("new", "Visit") != null, "in", 60.0)
	await press("new", "Visit")
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "over", 60.0)
	await wait(5.0)
	main.together.go_home()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "and home", 60.0)
	await wait(20.0)
	check(main.sim.seen("water") and main.sim.state.crab.name == "Bolt" and main.nipper.goal != "" if "goal" in main.nipper else true, "with everything still to do")
