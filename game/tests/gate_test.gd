extends "res://tests/together_test.gd"
## Who may come in, and what a stranger learns who isn't let in. First the gate by itself, then whole games: two homes
## that share a number at Apple, somebody who comes by invite, and one more than there is room for.

const CODE := "K7QF2MW2"


func _initialize() -> void:
	codes()
	proofs()
	attacks()
	losses()
	old_builds()
	for by_itself: Callable in [sent_home_unheard, invite_to_nobody, looks_after_goodbye, rests_behind_the_page, not_allowed, why_they_are_apart, asked_again_from_a_page, nobody_answers, called_off, host_slips_at_the_door]:
		by_itself.call()
	if not failures.is_empty():
		finish("Gate test")
		return
	await set_up(["ann", "ben", "cat"])
	doorman.on = false
	await play([stranger, by_invite, sent_home, turned_away, one_too_many, long_look, invited_and_left, in_the_middle])
	finish("Gate test")


# --- By itself ----------------------------------------------------------------------------------------------------


## Two or more gates that hear each other. `lost` says which messages fall.
class Lane:
	var gates := {}
	var said := []  ## [from, to, text]
	var let := []
	var kind := true  ## Whether hosts let in everybody who knocks.
	var no := {}
	var lost := func(_n: int) -> bool: return false
	var _queue := []

	func add(id: String, host: bool, code: String) -> Gate:
		var g := Gate.new()
		g.post = func(to: String, _sure: bool, text: String) -> void:
			said.append([id, to, text])
			if not lost.call(said.size()):
				_queue.append([id, to, text])
		g.let_in.connect(func(who: String, _name: String) -> void: let.append(id + " lets in " + who))
		g.sent_home.connect(func(who: String) -> void: let.erase(id + " lets in " + who))
		g.knocked.connect(func(who: String, _name: String) -> void:
			if kind:
				g.open(who))
		g.refused.connect(func(why: String) -> void: no[id] = why)
		g.begin(host, code)
		gates[id] = g
		return g

	func meet() -> void:
		for a: String in gates:
			for b: String in gates:
				if a != b:
					gates[a].met(b, "Name of " + b)
		run()

	func run(seconds := 0.0) -> void:
		var left := seconds
		while not _queue.is_empty() or left > 0.0:
			while not _queue.is_empty():
				var m: Array = _queue.pop_front()
				if gates.has(m[1]):
					gates[m[1]].hear(m[0], m[2])
			left -= 0.5
			for g: Gate in gates.values():
				g.step(0.5 if left > 0.0 else 0.0)


func codes() -> void:
	var had := {}
	var groups := {}
	for i in 3000:
		var code := Gate.new_code()
		had[code] = true
		groups[Gate.group_of(code)] = true
		check(code.length() == 8 and Gate.read_code(code) == code and Gate.read_code(" " + Gate.written(code).to_lower()) == code, "a code can be read back: " + code)
		check(Gate.group_of(code) >= 100000 and Gate.group_of(code) < 1 << 31, "Apple's number fits")
	check(had.size() == 3000 and groups.size() >= 2999, "none comes twice")
	check(Gate.read_code(CODE) == CODE, "the one in the hint is a real one")
	var slips := 0
	for i in 8:
		for c in Visits.LETTERS:
			if c != CODE[i] and Gate.read_code(CODE.left(i) + c + CODE.substr(i + 1)) != "":
				slips += 1
	check(slips == 0, "one wrong letter is always noticed")
	for bad: String in ["", "1234", "123 456", Visits.new_code(), "K7QF 2MW", "K7QF-2MW!"]:
		check(Gate.read_code(bad) == "", "not a code: " + bad)


func proofs() -> void:
	var lane := Lane.new()
	var host := lane.add("ann", true, CODE)
	lane.add("ben", false, CODE)
	lane.add("cat", false, CODE)
	lane.meet()
	check(lane.let.size() == 6, "everybody with the code knows everybody: %s" % [lane.let])
	check(not lane.said.any(func(m: Array) -> bool: return CODE in m[2] and m[0] != "ann"), "and no guest says it")
	# The host has the last word, also when somebody knows the code.
	lane = Lane.new()
	lane.kind = false
	host = lane.add("ann", true, CODE)
	var ben := lane.add("ben", false, CODE)
	var cat := lane.add("cat", false, CODE)
	lane.meet()
	lane.run(30.0)
	check(lane.let.is_empty() and host.is_waiting("ben") and ben.is_expected() and cat.is_expected(), "with the code they may knock, and are told that the host has been asked: %s" % [lane.let])
	check(not lane.said.any(func(m: Array) -> bool: return CODE in m[2] or m[0] == "ann" and "pass" in m[2] or "key" in m[2]), "and learn nothing before that, not even whether the code is right")
	host.open("ben")
	lane.run(30.0)
	check(host.knows("ben") and ben.knows("ann") and not ben.knows("cat") and not cat.knows("ben") and not host.knows("cat"), "one who is in isn't shown to one who waits")
	host.open("cat")
	lane.run(10.0)
	check(lane.let.size() == 6, "until they are both in: %s" % [lane.let])
	host.send_home("cat")
	lane.run(1.0)
	check(not host.knows("cat") and not ben.knows("cat") and host.knows("ben") and ben.knows("ann"), "whoever is sent home is out of everybody's sight")
	cat.begin(false, CODE)
	host.gone("cat")
	ben.gone("cat")
	lane.meet()
	lane.run(30.0)
	check(not host.knows("cat") and not ben.knows("cat") and not cat.knows("ann") and not host.is_waiting("cat") and lane.no.get("cat") == "no", "and can't knock again, though they have the code")
	var dee := lane.add("dee", false, CODE)
	lane.meet()
	host.open("dee")
	lane.run(20.0)
	check(ben.knows("dee") and dee.knows("ben") and not dee.knows("cat"), "somebody who comes later meets the others")
	# Two homes with one number.
	lane = Lane.new()
	host = lane.add("ann", true, CODE)
	lane.add("ben", false, "BBBBBBB" + Visits._last_letter("BBBBBBB"))
	lane.meet()
	check(lane.let.is_empty() and lane.no == {"ben": "not_found"}, "another code isn't let in, and looks on: %s %s" % [lane.let, lane.no])
	check(not lane.said.any(func(m: Array) -> bool: return CODE in m[2] or "Name" in m[2]), "and is told nothing")
	# Two who both keep the home. Each says so, and a guest is somebody else.
	lane = Lane.new()
	lane.add("ann", true, CODE)
	lane.add("dee", true, CODE)
	lane.meet()
	lane.run(20.0)
	check(lane.let.is_empty(), "a home's own proof is for its guests: %s" % [lane.let])
	# Every number is for one person.
	for hosting: bool in [true, false]:
		lane = Lane.new()
		var one := lane.add("ann", hosting, CODE)
		one.met("ben", "Ben")
		one.met("cat", "Cat")
		var before := lane.said.size()
		one.hear("ben", "@" + JSON.stringify({"k": "who", "v": Gate.VERSION, "n": one.people.cat.mine, "host": not hosting, "asked": false}))
		check(lane.said.size() == before, "only a number of their own is answered")
	# By invite.
	lane = Lane.new()
	host = lane.add("ann", true, CODE)
	lane.add("ben", false, CODE)
	lane.add("cat", false, "")
	lane.kind = false
	lane.meet()
	host.open("ben")
	lane.run()
	check(host.is_waiting("cat") and not host.knows("cat") and not lane.gates.ben.knows("cat"), "whoever was asked over waits")
	lane.run(20.0)
	check(not host.knows("cat"), "for as long as it takes")
	host.open("cat")
	lane.run(20.0)
	check(host.knows("cat") and lane.gates.cat.knows("ann") and lane.gates.ben.knows("cat") and lane.gates.cat.knows("ben"), "then everybody knows them")


func attacks() -> void:
	# Eve says back whatever she hears, and says she was asked over.
	var lane := Lane.new()
	var host := lane.add("ann", true, CODE)
	host.met("eve", "Eve")
	for i in 5:
		for m: Array in lane.said.duplicate():
			host.hear("eve", m[2])
			var back: Dictionary = JSON.parse_string(m[2].substr(1))
			for with: Dictionary in [{"n": "0".repeat(32)}, {"to": host.people.eve.mine}, {"k": "pass", "to": host.people.eve.mine}, {"k": "who", "asked": false}, {"k": "in", "code": CODE}]:
				host.hear("eve", "@" + JSON.stringify(back.merged(with, true)))
		host.step(5.0)
	check(not host.knows("eve"), "saying things back opens nothing")
	for junk: Variant in ["@", "@{", "@[]", "@null", "@{\"k\":5}", "@{\"k\":\"who\"}", "@{\"k\":\"pass\",\"p\":{},\"to\":[],\"n\":3}", "@" + "[".repeat(5000), "{\"k\":\"hello\"}", ""]:
		host.hear("eve", junk)
		host.hear("nobody", junk)
	check(not host.knows("eve") and host.people.size() <= 2, "nor does nonsense")
	var before := lane.said.size()
	for i in 500:
		host.hear("eve", "@" + JSON.stringify({"k": "who", "v": Gate.VERSION, "n": "1".repeat(32), "host": false, "asked": false}))
	check(lane.said.size() - before <= 21, "and nobody can keep the phone busy: %d" % (lane.said.size() - before))
	for i in 100:
		host.hear("eve%d" % i, "@" + JSON.stringify({"k": "who", "v": Gate.VERSION, "n": "1".repeat(32), "host": false, "asked": true}))
	check(host.people.size() <= Gate.MOST_PEOPLE, "or fill it")
	# Eve stands between a guest who knows the code and the host, and hands on what each says to the other.
	lane = Lane.new()
	lane.kind = false
	host = lane.add("ann", true, CODE)
	var guest := lane.add("ben", false, CODE)
	host.met("eve", "Eve")
	guest.met("eve", "Eve")
	for i in 40:
		for m: Array in lane.said.slice(-6):
			(guest if m[0] == "ann" else host).hear("eve", m[2])
		host.step(1.0)
		guest.step(1.0)
	check(not host.knows("eve") and not guest.knows("eve"), "handing things on opens nothing by itself")
	check(host.is_waiting("eve"), "the host is asked, and sees Eve's own name")
	# A guest isn't turned away by anybody once they are in.
	lane = Lane.new()
	lane.add("ann", true, CODE)
	var ben := lane.add("ben", false, CODE)
	lane.meet()
	ben.met("eve", "Eve")
	for k: String in ["no", "full", "in", "out", "wait"]:
		ben.hear("eve", "@" + JSON.stringify({"k": k, "code": "BBBBBBB", "key": "0".repeat(32), "id": "ann"}))
	check(lane.no.is_empty() and ben.code == CODE and ben.knows("ann") and not ben.knows("eve") and ben._key != "0".repeat(32), "a stranger can't end somebody's visit")


func losses() -> void:
	for every in [2, 3, 5]:
		for asked: bool in [false, true]:
			var lane := Lane.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = every
			lane.lost = func(_n: int) -> bool: return rng.randi() % every == 0
			var host := lane.add("ann", true, CODE)
			lane.add("ben", false, "" if asked else CODE)
			lane.meet()
			lane.run(10.0)
			for i in 25:
				host.open("ben")
				lane.run(8.0)
			check(host.knows("ben") and lane.gates.ben.knows("ann"), "they meet although one in %d is lost (asked: %s)" % [every, asked])


func old_builds() -> void:
	var lane := Lane.new()
	var host := lane.add("ann", true, CODE)
	host.met("old", "Old")
	host.hear("old", JSON.stringify({"k": "hello", "v": 3.0, "host": false}))
	var told: Array = lane.said.filter(func(m: Array) -> bool: return not Gate.is_for_me(m[2]))
	check(told.size() == 1 and JSON.parse_string(told[0][2]) == {"k": "hello", "v": float(Party.VERSION), "host": true}, "an older game hears that the versions differ, and no more")
	var guest := lane.add("ben", false, CODE)
	guest.met("old", "Old")
	guest.hear("old", JSON.stringify({"k": "hello", "v": 3.0, "host": true}))
	check(lane.no.get("ben") == "version", "and so do we")


# --- Whole games --------------------------------------------------------------------------------------------------


## Sent home while the line was down, somebody hears of it as soon as it is back.
func sent_home_unheard() -> void:
	var lane := Lane.new()
	var host := lane.add("ann", true, CODE)
	var ben := lane.add("ben", false, CODE)
	lane.meet()
	var gone := []
	ben.sent_home.connect(func(who: String) -> void: gone.append(who))
	host.gone("ben")
	ben.gone("ann")
	host.send_home("ben")
	lane.run()
	check(ben.knows("ann"), "a line that is down says nothing")
	lane.meet()
	lane.run(5.0)
	check(gone == ["ann"] and not ben.knows("ann") and not host.knows("ben"), "sent home meanwhile, and told so once: %s" % [gone])


# --- The door by itself -------------------------------------------------------------------------------------------


## An Apple that only writes down what it is asked.
class Notebook extends Node:
	signal happened(event: Dictionary)
	var asked := []

	func ask(what: String, _with := {}) -> bool:
		if what != "send":
			asked.append(what)
		return true

	func says(what: String, with := {}) -> void:
		happened.emit(with.merged({"e": what}))


## Whether they may comes from the phone as a number.
func a_door(allowed := 1.0) -> Door:
	var d := Door.new()
	d.attach(Notebook.new())
	d.listen()
	d.apple.says("signed_in", {"id": "me", "allowed": allowed})
	d.apple.asked.clear()
	return d


func pass_time(d: Door, seconds: float, lost := false) -> void:
	for i in int(seconds * 10.0):
		d.step(0.1, lost)


func invite_to_nobody() -> void:
	for somebody_was_there: bool in [false, true]:
		var d := a_door()
		var said := []
		d.trouble.connect(func(what: String) -> void: said.append(what))
		d.apple.says("accepted")
		d.apple.says("match")
		if somebody_was_there:
			d.apple.says("joined", {"id": "ann", "name": "Real Name"})
			pass_time(d, 60.0, true)
			check(said.is_empty(), "whoever stands at a door may wait for as long as the host takes")
			d.apple.says("left", {"id": "ann"})
		pass_time(d, Door.MEND, true)
		check(said.is_empty(), "Apple has a moment to put it right")
		pass_time(d, 40.0, true)
		check(said == ["not_found"], "then an invite that leads to nobody is over: %s" % [said])
		d.apple.free()


## The code is shared just after the only guest has gone.
func looks_after_goodbye() -> void:
	var d := a_door()
	d.open_home()
	d.apple.says("match")
	d.apple.asked.clear()
	d.share()
	pass_time(d, 1.0)
	check(d.apple.asked == ["share"], "somebody who is just coming isn't left: %s" % [d.apple.asked])
	d.apple.says("joined", {"id": "ben", "name": "Real Name"})
	pass_time(d, 4.0)
	d.apple.says("match")
	d.apple.says("joined", {"id": "cat", "name": "Real Name"})
	d.apple.says("left", {"id": "ben"})
	d.apple.says("left", {"id": "cat"})
	d.apple.asked.clear()
	d.share()
	pass_time(d, 8.0)
	check(d.apple.asked == ["share", "leave", "code"], "the home is looked for afresh, not on behalf of nobody: %s" % [d.apple.asked])
	d.apple.free()


func rests_behind_the_page() -> void:
	var d := a_door()
	d.open_home()
	d.apple.says("match")
	d.apple.says("joined", {"id": "ben", "name": "Real Name"})
	d.invite()
	d.apple.asked.clear()
	d.apple.says("left", {"id": "ben"})
	pass_time(d, 30.0)
	d.apple.says("joined", {"id": "ben", "name": "Real Name"})
	pass_time(d, 30.0)
	check(d.apple.asked.is_empty(), "nothing is asked while Apple's page is up: %s" % [d.apple.asked])
	d.apple.says("closed")
	pass_time(d, 2.0)
	check(d.apple.asked == ["code"], "and the home looks on after it: %s" % [d.apple.asked])
	d.invite()
	d.apple.asked.clear()
	d.page_gone()
	pass_time(d, 2.0)
	check(d.apple.asked == ["code"], "also when the page went without a word: %s" % [d.apple.asked])
	d.apple.free()


func not_allowed() -> void:
	var d := a_door(0.0)
	var said := []
	d.trouble.connect(func(what: String) -> void: said.append(what))
	d.ready_to_host.connect(func() -> void: said.append("open"))
	d.open_home()
	d.apple.says("signed_in", {"id": "me", "allowed": 0.0})
	check(said == ["no_apple"], "a phone that may not play with others doesn't open a home: %s" % [said])
	d.open_home()
	d.apple.says("signed_in", {"id": "me", "allowed": 1.0})
	check(said == ["no_apple", "open"], "until it may: %s" % [said])
	d.apple.free()


## Two friends who look for each other by themselves are never told in the middle of a game, but their page can say why.
func why_they_are_apart() -> void:
	var d := Door.new()
	d.attach(Notebook.new())
	d.quietly(true, "secret")
	check(d.why_apart() == "", "nothing is wrong before Apple has answered")
	d.apple.says("sign_in_failed")
	check(d.why_apart() == "no_apple", "somebody who isn't signed in can read it")
	d.apple.asked.clear()
	d.apple.says("signed_in", {"id": "me", "allowed": 1.0})
	check(d.why_apart() == "" and d.apple.asked == ["code"], "and friends are looked for once they are, however late: %s" % [d.apple.asked])
	for i in Door.UNHEARD:
		d.apple.says("looking_failed")
		pass_time(d, 60.0)
	check(d.why_apart() == "no_meeting", "and when Apple keeps failing")
	d.stop_quietly()
	check(d.why_apart() == "", "but not when nobody is looked for")
	d.apple.free()


## Somebody put Apple's page to sign in away. Opening a page about friends asks again, with the game never put away.
func asked_again_from_a_page() -> void:
	for host: bool in [true, false]:
		var d := Door.new()
		d.attach(Notebook.new())
		d.ask_again()
		check(d.apple.asked.is_empty(), "nobody is asked again who hasn't said no: %s" % [d.apple.asked])
		d.quietly(host, "secret")
		d.apple.says("sign_in_failed")
		d.apple.asked.clear()
		d.quietly(host, "another")
		check(not "start" in d.apple.asked, "going out or home doesn't ask: %s" % [d.apple.asked])
		d.apple.asked.clear()
		d.ask_again()
		check(d.apple.asked == ["start"], "a page about friends does: %s" % [d.apple.asked])
		check(d.why_apart() == "no_apple", "and goes on saying why until the answer comes")
		d.ask_again()
		check(d.apple.asked == ["start"], "one question at a time: %s" % [d.apple.asked])
		d.apple.says("sign_in_failed")
		d.ask_again()
		check(d.apple.asked == ["start"] and d.why_apart() == "no_apple", "and not at every page they turn: %s" % [d.apple.asked])
		d._asked_again -= Door.ASK_AGAIN
		d.ask_again()
		d.apple.asked.clear()
		d.apple.says("signed_in", {"id": "me", "allowed": 1.0})
		check(d.why_apart() == "" and d.apple.asked == ["code"], "once they have signed in, friends are looked for: %s" % [d.apple.asked])
		d._asked_again = -INF
		d.ask_again()
		check(d.apple.asked == ["code"], "and nobody is asked any more: %s" % [d.apple.asked])
		d.apple.free()


func nobody_answers() -> void:
	var d := a_door()
	var said := []
	d.trouble.connect(func(what: String) -> void: said.append(what))
	d.open_home()
	for i in 6:
		d.apple.says("looking_failed", {"domain": "GKErrorDomain", "code": 3})
		check(d.is_unheard() == (i >= 2), "the home knows whether it can be found")
		d.apple.asked.clear()
		pass_time(d, 35.0)
		check(d.apple.asked.has("code"), "and goes on trying")
	check(said.count("unheard") == 1, "the host is told once: %s" % [said])
	pass_time(d, 300.0)
	d.apple.says("looking_failed", {"domain": "GKErrorDomain", "code": 13})
	check(not d.is_unheard(), "a long look that found nobody isn't silence")
	d.apple.free()


## Apple calls off a search by itself.
func called_off() -> void:
	var d := a_door()
	d.open_home()
	d.apple.asked.clear()
	d.apple.says("looking_failed", {"domain": "GKErrorDomain", "code": Door.CALLED_OFF})
	pass_time(d, 8.0)
	check(d.apple.asked.has("code"), "an open home looks again: %s" % [d.apple.asked])
	d.leave()
	pass_time(d, 2.0)
	d.visit(CODE)
	d.apple.asked.clear()
	d.apple.says("looking_failed", {"domain": "GKErrorDomain", "code": Door.CALLED_OFF})
	pass_time(d, 25.0, true)
	check(d.apple.asked.has("code"), "and so does a guest: %s" % [d.apple.asked])
	d.apple.free()


func host_slips_at_the_door() -> void:
	var d := a_door()
	d.visit(CODE)
	d.apple.says("joined", {"id": "ann", "name": "Real Name"})
	d.apple.says("heard", {"from": "ann", "text": "@" + JSON.stringify({"k": "wait"})})
	check(d.gate.is_expected(), "the host has been asked")
	d.apple.says("left", {"id": "ann"})
	check(not d.gate.is_expected(), "and isn't being asked once they have gone")
	d.apple.asked.clear()
	pass_time(d, Door.MEND + 6.0, true)
	check(d.apple.asked == ["leave", "code"], "so the guest soon looks again: %s" % [d.apple.asked])
	d.apple.free()


func door(who: String) -> Door:
	return phones[who].main.together.door


func open_up(who: String) -> void:
	door(who).open_home()
	await until(func() -> bool: return phones[who].main.together.hosting(), who + "'s home is open")


func home(who: String) -> void:
	phones[who].main.together.stop()
	await until(func() -> bool: return phones[who].main.mode == phones[who].main.Mode.HOME and not phones[who].main.together.away.on() and not phones[who].main.together._turning and wire.rooms.get(who, "") == "", who + " is home", 30.0)
	phones[who].main.hud.close()


func is_at(who: String, host: String) -> bool:
	var there: Together = phones[who].main.together
	return phones[who].main.mode == phones[who].main.Mode.VISITING and there.party != null and there.party.host == host and company(host).people.has(who)


func accept(who: String, host: String) -> void:
	phones[who].apple.happened.emit({"e": "accepted", "name": "Real Name"})
	wire.leave(who)
	wire.invited(who, str(Gate.group_of(door(host).code)))


## Cat types a code that Apple can't tell from Ann's.
func stranger() -> void:
	for who: String in ["ann", "ben", "cat"]:
		phones[who].sim.state.friends.name = {"ann": "n_fern", "ben": "n_wren", "cat": "n_pip"}[who]
	await open_up("ann")
	wire.log.clear()
	phones.cat.main.together.visit("BBBBBBB" + Visits._last_letter("BBBBBBB"))
	await until(func() -> bool: return wire.rooms.get("cat", "") != "", "Cat looks")
	wire.leave("cat")
	wire.enter("cat", wire.rooms.ann)
	await until(func() -> bool: return wire.rooms.get("cat", "") != wire.rooms.ann, "she lets go again, and her place is free")
	check(not wire.log.is_empty() and wire.log.all(func(t: String) -> bool: return Gate.is_for_me(t) and t.length() < Gate.LONGEST), "nothing of anybody's was sent: %s" % [wire.log.filter(func(t: String) -> bool: return not Gate.is_for_me(t)).map(func(t: String) -> String: return t.left(80))])
	check(phones.ann.main.together.party.people.is_empty() and phones.cat.main.together.party.people.is_empty(), "and neither game was told of the other")
	await until(func() -> bool: return wire.rooms.get("cat", "") == str(Gate.group_of("BBBBBBB" + Visits._last_letter("BBBBBBB"))), "she looks on for her own friend")
	await press("cat", "Stop looking")
	await home("cat")
	phones.cat.main.together.visit(door("ann").code)
	await until(func() -> bool: return button("ann", "Let them in") != null, "with the right code Ann is asked about her")
	await until(func() -> bool: return phones.cat.main.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("You're at the door")), "and she is told so")
	await picture("cat", "at_door")
	await fits("cat", "the page at the door")
	await wait(Door.LOOK_AGAIN + 3.0)
	check(button("ann", "Let them in") != null and not is_at("cat", "ann"), "she waits for as long as Ann takes")
	await press("ann", "Let them in")
	await until(func() -> bool: return is_at("cat", "ann"), "then she is there", 30.0)


func by_invite() -> void:
	phones.ann.main.together.open_page()
	accept("ben", "ann")
	await until(func() -> bool: return button("ann", "Let them in") != null, "Ann is asked about Ben")
	await picture("ann", "knock")
	await fits("ann", "the question at the door")
	check(not phones.ben.main.together.away.on() and not company("cat").people.has("ben"), "and he waits outside")
	await press("ann", "Let them in")
	await until(func() -> bool: return is_at("ben", "ann") and company("cat").people.has("ben") and company("ben").people.has("cat"), "then he is there, and Cat sees him too", 30.0)


func sent_home() -> void:
	phones.ann.main.together.open_page()
	await picture("ann", "hosting_two")
	await fits("ann", "the page with two friends here")
	await press("ann", "Send somebody home")
	await picture("ann", "who_goes")
	await fits("ann", "who should go")
	await press("ann", phones.ann.main.together.called("ben"))
	await picture("ann", "send_home")
	await fits("ann", "the question before that")
	await press("ann", "Send them home")
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME and not phones.ben.main.together._turning, "Ben is home", 30.0)
	check("said goodnight" in phones.ben.main.hud.toast_text(), "in kind words: " + phones.ben.main.hud.toast_text())
	await until(func() -> bool: return not company("cat").people.has("ben") and not company("ann").people.has("ben"), "and nobody sees him any more")
	check(is_at("cat", "ann"), "Cat is still there")
	phones.ben.main.together.visit(door("ann").code)
	await until(func() -> bool: return phones.ben.main.together.party == null, "he can't come back this evening")
	check(button("ann", "Let them in") == null, "and Ann isn't asked")
	await home("ben")


func turned_away() -> void:
	await home("ann")  # Whoever was let in may come back all evening, so this is another evening.
	await home("cat")
	await open_up("ann")
	accept("ben", "ann")
	await until(func() -> bool: return button("ann", "Not now") != null, "he knocks again")
	await press("ann", "Not now")
	await until(func() -> bool: return phones.ben.main.together.party == null, "and hears that it is no")
	check(phones.ben.main.hud.toast_text().begins_with("Your friend can't open the door"), "in kind words: " + phones.ben.main.hud.toast_text())
	await wait(3.0)
	check(button("ann", "Not now") == null, "Ann isn't asked twice")
	await home("ben")


func one_too_many() -> void:
	var counts: Callable = door("ann").gate.is_full
	door("ann").gate.is_full = func() -> bool: return true
	accept("ben", "ann")
	await until(func() -> bool: return phones.ben.main.together.party == null, "there is no room for Ben")
	check("four people" in phones.ben.main.hud.toast_text(), "and he is told so: " + phones.ben.main.hud.toast_text())
	check(button("ann", "Let them in") == null, "without Ann being asked")
	door("ann").gate.is_full = counts
	await home("ben")


func long_look() -> void:
	phones.ben.main.together.visit("BBBBBBB" + Visits._last_letter("BBBBBBB"))
	phones.ben.main.together._looking_for = Together.LONG_LOOK - 3.0  # A slow machine would take minutes over it.
	await until(func() -> bool: return phones.ben.main.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("Nobody has answered yet")), "after a while Ben is told what may be wrong")
	await picture("ben", "long_look")
	await fits("ben", "the page while looking")
	await press("ben", "Stop looking")
	await home("ben")


## Ben is asked over, and Ann says goodnight without having answered. Then Cat is sent home while her line is down.
func invited_and_left() -> void:
	await home("ann")
	await open_up("ann")
	accept("ben", "ann")
	await until(func() -> bool: return button("ann", "Let them in") != null, "Ann is asked about Ben")
	await home("ann")
	await until(func() -> bool: return phones.ben.main.together.party == null, "Ben's wait has an end", 30.0)
	check(phones.ben.main.hud.toast_text().begins_with("Nobody came to the door"), "and he is told so: " + phones.ben.main.hud.toast_text())
	await home("ben")
	await open_up("ann")
	phones.cat.main.together.visit(door("ann").code)
	await until(func() -> bool: return button("ann", "Let them in") != null, "Ann is asked about Cat", 30.0)
	await press("ann", "Let them in")
	await until(func() -> bool: return is_at("cat", "ann"), "Cat is there", 30.0)
	wire.drop("cat")
	await until(func() -> bool: return phones.ann.main.together.party.has_slipped("cat"), "her line goes")
	phones.ann.main.together.send_home("cat")
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.HOME and not phones.cat.main.together._turning, "Cat is home", 30.0)
	check("said goodnight" in phones.cat.main.hud.toast_text(), "in the same kind words: " + phones.cat.main.hud.toast_text())
	await home("cat")
	await home("ann")


## Game Center answers while the player is busy with something else, which stays as it is.
func in_the_middle() -> void:
	var main: Node = phones.ben.main
	var t: Together = main.together
	var hud: Hud = main.hud
	for answer: String in ["sign_in_failed", "signed_in"]:
		t.door._signed_in = false
		t.door._want = "host"
		main.crabs.open_book("mine")
		var book: CrabBook = main.crabs.book
		book._name_it(1)
		check(not book.visible and hud.is_open(), "Ben is choosing a name")
		var sheet: Control = hud._sheet
		phones.ben.apple.happened.emit({"e": answer, "id": "ben", "allowed": true})
		await wait(1.0)
		check(is_instance_valid(sheet) and hud._sheet == sheet, "the names are still there after " + answer)
		hud.close()
		await wait(0.3)
		check(book.visible, "the book comes back, however the names were closed")
		check(button("ben", "Say goodnight") == null, "and nothing lies over it")
		main.crabs.close_book()
		if answer == "signed_in":
			await until(func() -> bool: return button("ben", "Say goodnight") != null, "the page of the open home comes after it")
			check(t.hosting(), "the home is open")
		else:
			await until(func() -> bool: return hud.toast_text().begins_with("Game Center isn't answering"), "what happened is said after it")
	hud.close()
	for i in 3:
		phones.ben.apple.happened.emit({"e": "looking_failed", "domain": "GKErrorDomain", "code": 3})
	await until(func() -> bool: return "nobody can find it yet" in hud.toast_text(), "Ben hears that nobody can find the home")
	t.open_page()
	check(hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return "nobody can find it yet" in l.text), "and his page says the same")
	await fits("ben", "that page")
	await home("ben")
