extends "res://tests/together_test.gd"
## Friends who are never on at the same time, on a bad day: two whole games with a pretend iCloud that is slow, loses
## answers, gives them twice and says no, and a game that is closed at the worst moments. There is one ginger flower in
## the world, and at the end of every step there must still be one.
##   godot --headless --path game -s res://tests/hard_offline_test.gd
## Takes the same extras as together_test.gd, and SEED=3 for other days in `any_day`.
## In parts, because together they take longer than a test may. The third is what the pages say.
## Also run with: HALF=2
## Also run with: HALF=3


## Anything the engine calls a script error, which a test would otherwise step over.
class Slips extends Logger:
	var said := []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			said.append("%s:%d %s %s" % [file.get_file(), line, code, rationale])


const PretendLock := preload("res://tests/pretend_lock.gd")


## What is in iCloud, where only whoever made a record can change it. As in visits_play_test.gd.
class Records extends Node:
	var records := {}  ## Name to {by, text, saved}
	var down := false
	var on_way := []
	var clock: Callable

	func _process(dt: float) -> void:
		for m: Array in on_way.duplicate():
			m[0] -= dt
			if m[0] <= 0.0:
				on_way.erase(m)
				if is_instance_valid(m[1]):
					m[1].happened.emit(m[2])


## An iCloud that behaves as each step tells it to. A rule is {what, id, do, secs, times}, for names that begin with `id`.
##   slow     it is done and answered after `secs`
##   unheard  it is done at once, and the answer never comes, or after `secs`
##   refused  the answer is `code`
##   twice    the answer comes twice
class Rough extends "res://tests/together_test.gd".Pretend:
	static var rules := []
	var shelf: Records

	func ask(what: String, with := {}) -> bool:
		for rule: Dictionary in rules:
			if rule.what != what or not str(with.get("id", "")).begins_with(rule.id) or rule.get("who", who) != who:
				continue
			rule.times = int(rule.get("times", 1)) - 1
			if rule.times <= 0:
				rules.erase(rule)
			match rule.do:
				"slow":
					_later(what, with, rule.secs)
				"unheard":
					_do(what, with)
					var m: Array = shelf.on_way.pop_back()
					if rule.has("secs"):
						m[0] = rule.secs
						shelf.on_way.append(m)
				"refused":
					asked.append(what)
					shelf.on_way.append([0.1, self, {"e": "cloud_failed", "about": what, "id": with.id, "code": rule.get("code", 3)}])
				"twice":
					_do(what, with)
					shelf.on_way.append([rule.get("secs", 0.3), self, shelf.on_way[-1][2]])
			return true
		return _do(what, with)

	func _later(what: String, with: Dictionary, secs: float) -> void:
		await get_tree().create_timer(secs).timeout
		_do(what, with)

	func _do(what: String, with := {}) -> bool:
		if what in ["new_lock", "lock", "unlock"]:
			shelf.on_way.append([0.05, self, PretendLock.answer(what, with)])
			return true
		if what not in ["publish", "visit", "unpublish", "ring"]:
			return super.ask(what, with)
		asked.append(what)
		var id: String = with.id
		var had: Dictionary = shelf.records.get(id, {})
		var e := {}
		if shelf.down:
			e = {"e": "cloud_failed", "about": what, "id": id, "code": 3}
		elif what == "visit":
			e = {"e": "visited", "id": id, "found": not had.is_empty(), "text": had.get("text", ""), "saved": had.get("saved", 0.0)}
		elif not had.is_empty() and had.by != who:
			e = {"e": "cloud_failed", "about": what, "id": id, "code": 10}
		elif what in ["publish", "ring"]:
			shelf.records[id] = {"by": who, "text": with.get("text", ""), "saved": shelf.clock.call()}
			e = {"e": "published", "id": id}
		else:
			shelf.records.erase(id)
			e = {"e": "unpublished", "id": id}
		shelf.on_way.append([0.15, self, e])
		return true


var shelf := Records.new()
var slips := Slips.new()


func new_apple() -> Pretend:
	var c := Rough.new()
	c.shelf = shelf
	return c


func _initialize() -> void:
	OS.add_logger(slips)
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.ann.main.clock.now()
	await set_up(["ann", "ben"])
	Friends.switched_on = false
	Engine.time_scale = 6.0
	chance.seed = hash("a day " + OS.get_environment("SEED"))
	for who: String in phones:
		near(who).letters.patience = 3.0
	if OS.get_environment("HALF") == "2":
		await play([gaps_by_the_door, as_it_was, fifty, strange_home, older_home, closed_while_sending, slow_to_say, one_account, older_overtakes, any_day, any_day, any_day])
	elif OS.get_environment("HALF") == "3":
		await play([signed_out, no_place_left, another_name, a_month_away, stopped_at_home, older_day])
	else:
		await play([stopping_while_sending, late_after_stopping, unsure_place, someone_elses_answer, answers_twice, closed_and_opened, given_back, she_stops_while_he_is_there, no_signal_going, always_refused])
	for slip: String in slips.said.slice(0, 5):
		check(false, "a slip: " + slip)
	finish("Hard offline test")


# --- Setting things up ----------------------------------------------------------------------------------------------


func near(who: String) -> Neighbours:
	return phones[who].main.together.neighbours


func pal(who: String) -> Dictionary:
	return Visits.pals(phones[who].sim)[0]


func code(who: String) -> String:
	return Visits.of(phones[who].sim).code


func by(who: String) -> Array:
	return shelf.records.keys().filter(func(id: String) -> bool: return shelf.records[id].by == who)


## Ann and Ben as friends, with everything from the step before forgotten. Ben has the ginger.
func begin(met := true) -> void:
	for who: String in phones:
		await until(func() -> bool: return not near(who)._busy, who + " has finished the last step")
	Rough.rules.clear()
	await wait(0.4)
	shelf.records.clear()
	shelf.on_way.clear()
	shelf.down = false
	for who: String in phones:
		var sim: Sim = phones[who].sim
		sim.state.friends = {"name": "n_fern" if who == "ann" else "n_wren", "visits": 0, "hosted": 0}
		sim.state.bag.gifts.erase("ginger")
		sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != Friends.PARCEL)
		Visits.take_lock(sim, PretendLock.new_lock())
		near(who).moved_in([])
		near(who)._next = 1e9
	phones.ben.sim.state.bag.gifts["ginger"] = 1
	if met:
		await round_of("ann")
		Visits.greet(Visits.add_pal(phones.ben.sim, code("ann"), "n_fern", 5.0), phones.ben.main.clock.now())
		await round_of("ben")
		await round_of("ann")
		await round_of("ben")
		check(Visits.pals(phones.ann.sim).size() == 1 and near("ben").copies.size() == 1, "they are friends")


## Whoever knocks is let in, and hears of it at once.
func round_of(who: String) -> void:
	await _one_round(who)
	var knocks: Array = Visits.knocks(phones[who].sim).duplicate()
	for knock: Dictionary in knocks:
		Visits.let_in(phones[who].sim, knock.code, phones[who].main.clock.now())
	if not knocks.is_empty():
		await _one_round(who)


func _one_round(who: String) -> void:
	await until(func() -> bool: return not near(who)._busy, who + " is done with the last round")
	near(who)._kept_at = -INF
	near(who)._kept = 0  # The clock hardly moves here, and a home looks different a minute later.
	near(who)._next = 0.0
	await until(func() -> bool: return near(who)._busy or near(who)._next > 1.0, who + " starts a round")  # With visits stopped it may be over at once.
	await until(func() -> bool: return not near(who)._busy, who + "'s round ends", 60.0)
	near(who)._next = 1e9


func toast(who: String) -> String:
	return phones[who].main.hud.toast_text()


## Ben has left the ginger at Ann's. It hasn't been sent.
func leave_ginger() -> void:
	check(Visits.leave_gift(phones.ben.sim, pal("ben"), {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), phones.ben.main.clock.now()), "Ben leaves the ginger")


func parcels(who: String) -> int:
	return phones[who].sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size()


## Where the ginger is now: with Ben, on its way, or with Ann.
func one_ginger(where: String, what: String) -> void:
	var with := {"ben": int(phones.ben.sim.state.bag.gifts.get("ginger", 0)), "ann": parcels("ann")}
	check(int(with[where]) == 1 and int(with.ann) + int(with.ben) == 1, "%s: the ginger is with %s, not %s" % [what, where, with])


## Never two of them, and if there is none to be seen Ben's phone still knows about it.
func one_or_waiting(what: String) -> void:
	var seen := int(phones.ben.sim.state.bag.gifts.get("ginger", 0)) + parcels("ann")
	check(seen + Visits.of(phones.ben.sim).back.size() == 1, what)


## The game is closed as it is, with only what was last saved, and opened again.
func reopen(who: String) -> void:
	var p: Phone = phones[who]
	p.main.save_file = SaveFile.new("user://closed.json")  # Whatever it still does is lost.
	p.apple.happened.get_connections().map(func(c: Dictionary) -> void: p.apple.happened.disconnect(c.callable))
	p.view.remove_child(p.main)
	p.main.queue_free()
	p.apple = new_apple()
	p.apple.who = who
	p.apple.wire = wire
	wire.links[who] = p.apple
	p.main = (load("res://main.tscn") as PackedScene).instantiate()
	p.main.save_file = SaveFile.new(p.path)
	p.main.backup.apple = p.apple
	p.view.add_child(p.main)
	await until(func() -> bool: return p.main.mode == p.main.Mode.HOME, who + "'s home opens again")
	show_screen(p, false)
	near(who).letters.patience = 3.0
	near(who)._next = 1e9


# --- What goes wrong ------------------------------------------------------------------------------------------------


## Ben stops visits, or being friends, while his note is on its way. Nothing of his is left at anybody's door.
func stopping_while_sending() -> void:
	for how: String in ["visits, first note", "visits", "friend"]:
		await begin(how != "visits, first note")
		if how == "visits, first note":
			await round_of("ann")
			Visits.greet(Visits.add_pal(phones.ben.sim, code("ann"), "n_fern", 5.0), 5.0)
		else:
			leave_ginger()
		Rough.rules.append({"what": "publish", "id": "door-", "do": "slow", "secs": 1.5})
		near("ben")._kept_at = INF
		near("ben")._next = 0.0
		await until(func() -> bool: return near("ben").letters._asking.size() == 2 and near("ben").letters._asking[1].begins_with("door-" + code("ann")) and near("ben").letters._asking[0] == "publish", "his note is on its way")
		if how == "friend":
			Visits.let_go(phones.ben.sim, pal("ben"))
		else:
			Visits.stop(phones.ben.sim)
		await round_of("ben")
		await round_of("ben")
		one_or_waiting("nobody can tell until Ann's home has been heard from (%s)" % how)
		await round_of("ann")
		await round_of("ben")
		check(by("ben").filter(func(id: String) -> bool: return id.begins_with("door-")).is_empty(), "no note stays behind (%s): %s" % [how, by("ben")])
		check(how == "friend" or by("ben").is_empty(), "nor his home (%s): %s" % [how, by("ben")])
		one_ginger("ben", how)


## His home was so long on its way that he had stopped visits by the time it arrived. It is taken away again.
func late_after_stopping() -> void:
	await begin()
	Rough.rules.append({"what": "publish", "id": "home-" + code("ben"), "do": "slow", "secs": 6.0})
	near("ben")._kept = 0
	await round_of("ben")
	Visits.stop(phones.ben.sim)
	await round_of("ben")
	near("ben")._next = 0.0
	await wait(9.0)
	await until(func() -> bool: return by("ben").is_empty(), "nothing is left in iCloud: %s" % [by("ben")])


## Nobody said whether his first note arrived, and then a place nearer the door came free. Ann finds one present.
func unsure_place() -> void:
	await begin(false)
	await round_of("ann")
	shelf.records[Visits.door_record(code("ann"), 0)] = {"by": "cat", "text": Visits.note(phones.ann.sim, {"acts": []}, {}), "saved": 5.0}
	Visits.add_pal(phones.ben.sim, code("ann"), "n_fern", 5.0)
	leave_ginger()
	Rough.rules.append({"what": "publish", "id": Visits.door_record(code("ann"), 1), "do": "unheard"})
	await round_of("ben")
	check(int(pal("ben").sent) != int(pal("ben").n), "Ben doesn't know that it arrived")
	shelf.records.erase(Visits.door_record(code("ann"), 0))
	await round_of("ben")
	await round_of("ann")
	await round_of("ann")
	one_ginger("ann", "an unsure answer")
	check(by("ben").size() == 3, "Ben has a gate, a home and one note: %s" % [by("ben")])


## The answer to an earlier try comes while the next is on its way, and that one never arrives. He tries again.
func someone_elses_answer() -> void:
	await begin()
	Visits.leave_print(phones.ben.sim, pal("ben"), Vector2i(3, 3), phones.ben.main.clock.now())
	Rough.rules.append({"what": "publish", "id": "door-", "do": "unheard", "secs": 4.5})
	await round_of("ben")
	leave_ginger()
	Rough.rules.append({"what": "publish", "id": "door-", "do": "refused", "code": 4, "times": 1})
	shelf.on_way.append([0.0, phones.ben.apple, {"e": "published", "id": "none"}])
	near("ben")._next = 0.0
	await until(func() -> bool: return near("ben").letters._asking.size() == 2 and near("ben").letters._asking[0] == "publish" and near("ben").letters._asking[1].begins_with("door-"), "a second try")
	phones.ben.apple.happened.emit({"e": "published", "id": near("ben").letters._asking[1]})
	await until(func() -> bool: return not near("ben")._busy, "that round ends")
	check(int(pal("ben").sent) == int(pal("ben").n), "Ben believes it arrived")
	await round_of("ann")
	await round_of("ben")
	await round_of("ann")
	one_ginger("ann", "an answer to something else")


func answers_twice() -> void:
	await begin()
	leave_ginger()
	Rough.rules.append_array([{"what": "publish", "id": "", "do": "twice", "times": 8}, {"what": "visit", "id": "", "do": "twice", "times": 60}])
	for i in 3:
		await round_of("ben")
		await round_of("ann")
	one_ginger("ann", "every answer twice")
	check(int(phones.ann.sim.state.friends.hosted) == 0 and Visits.pals(phones.ann.sim).size() == 1, "and one friend")


## The game is closed right after giving, while the note is on its way, once it has arrived unheard, and after Ann has it.
func closed_and_opened() -> void:
	await begin()
	near("ben").go(pal("ben"))
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben is at Ann's")
	near("ben").leave_gift({"kind": "gift", "id": "ginger"}, 0)
	await reopen("ben")
	check(not Visits.can_leave_gift(pal("ben")) and int(phones.ben.sim.state.bag.gifts.get("ginger", 0)) == 0, "what he gave is still given")
	Rough.rules.append({"what": "publish", "id": "door-", "do": "unheard"})
	near("ben")._next = 0.0
	await until(func() -> bool: return near("ben").letters._asking.size() == 2 and near("ben").letters._asking[1].begins_with("door-" + code("ann")) and near("ben").letters._asking[0] == "publish", "his note is on its way")
	await reopen("ben")
	await round_of("ann")
	phones.ann.main.save()
	await reopen("ann")
	await round_of("ben")
	await reopen("ben")
	await round_of("ben")
	await round_of("ann")
	one_ginger("ann", "closing and opening")
	check(phones.ben.sim.stored_count(Visits.HALF) + phones.ben.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Visits.HALF).size() >= 1, "and his half of the shell is his")


## Ben stops being friends after his present was sent. If Ann had found it, it is hers. If not, it comes back to him.
func given_back() -> void:
	for found: bool in [true, false]:
		await begin()
		leave_ginger()
		await round_of("ben")
		if found:
			await round_of("ann")
		Visits.let_go(phones.ben.sim, pal("ben"))
		shelf.down = true
		await round_of("ben")
		check(int(phones.ben.sim.state.bag.gifts.get("ginger", 0)) == 0, "without a signal nobody can tell")
		shelf.down = false
		phones.ben.main.save()
		if found:
			await reopen("ben")
		await round_of("ben")
		await round_of("ann")
		await round_of("ben")
		await round_of("ann")
		one_ginger("ann" if found else "ben", "stopping, and she had%s found it" % ("" if found else "n't"))


## Ann stops visits while Ben is walking round the copy of her home, and his phone hears of it.
func she_stops_while_he_is_there() -> void:
	await begin()
	var main: Node = phones.ben.main
	near("ben").go(pal("ben"))
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "Ben is at Ann's")
	Visits.stop(phones.ann.sim)
	await round_of("ann")
	await round_of("ben")
	near("ben").go_home()
	await until(func() -> bool: return main.mode == main.Mode.HOME and not main.together.away.on(), "he can still walk home")
	check(by("ann").is_empty(), "and nothing of hers is left: %s" % [by("ann")])


## The game has just been opened and there is no signal. Her home isn't closed, it can't be seen.
func no_signal_going() -> void:
	await begin()
	phones.ben.main.save()
	await reopen("ben")
	shelf.down = true
	near("ben").go(pal("ben"))
	await until(func() -> bool: return toast("ben") != "" and not toast("ben").contains("Looking"), "he is told something")
	check(toast("ben").contains("iCloud isn't answering"), "that iCloud isn't answering: " + toast("ben"))
	shelf.down = false
	Rough.rules.append({"what": "visit", "id": "home-", "do": "slow", "secs": 1.0})
	near("ben").go(pal("ben"))
	near("ben").go(pal("ben"))
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "with one he goes over")
	await wait(1.5)
	check(phones.ben.main.crab.back.get_children().filter(func(n: Node) -> bool: return n is Home).size() == 2, "once, though he asked twice")
	near("ben").go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "and home")


## iCloud says no to everything, as when it has not been set up. The code on the postcards stays what it was.
func always_refused() -> void:
	await begin()
	var mine := code("ben")
	Rough.rules.append({"what": "publish", "id": "", "do": "refused", "code": 10, "times": 1000, "who": "ben"})
	phones.ben.apple.asked.clear()
	near("ben")._kept = 0
	near("ben")._kept_at = -INF
	near("ben")._next = 0.0
	await wait(6.0)
	check(phones.ben.apple.asked.count("publish") < 20, "he doesn't go on asking: %d times" % phones.ben.apple.asked.count("publish"))
	Rough.rules.clear()
	await until(func() -> bool: return not near("ben")._busy, "his round ends")
	check(code("ben") == mine, "his code is as it was")
	# One name that is somebody else's does get him a new code.
	shelf.records[Visits.home_record(mine)].by = "cat"
	await round_of("ben")
	check(code("ben") != mine and shelf.records.has(Visits.home_record(code("ben"))), "a name that is taken gets him another")


## An older copy of Ann's home doesn't know who is by the door, and the places between have come free.
func gaps_by_the_door() -> void:
	await begin()
	leave_ginger()
	await round_of("ben")
	var note: Dictionary = shelf.records[Visits.door_record(code("ann"), int(pal("ben").slot))]
	shelf.records.erase(Visits.door_record(code("ann"), int(pal("ben").slot)))
	shelf.records[Visits.door_record(code("ann"), 7)] = note
	Visits.of(phones.ann.sim).door.clear()
	phones.ann.main.save()
	await reopen("ann")
	await round_of("ann")
	one_ginger("ann", "the eighth place by the door")


## A home is only fetched when there is something new in it.
func as_it_was() -> void:
	await begin()
	await round_of("ann")
	await round_of("ben")
	await round_of("ben")
	var asked: Array = phones.ben.apple.asked
	var looks := []
	for forget: bool in [false, true, false]:
		if forget:
			near("ben")._known.clear()
		asked.clear()
		await round_of("ben")
		looks.append(asked.count("visit"))
	check(looks[1] == looks[0] + 1 and looks[2] == looks[0] and near("ben").copies.size() == 1, "one look less while Ann's home is as it was: %s" % [looks])
	var was: float = near("ben")._known.values()[0]
	phones.ann.sim.state.home.items[0].turn = 1 - int(phones.ann.sim.state.home.items[0].turn)
	near("ann")._kept_at = -INF
	await round_of("ann")
	asked.clear()
	await round_of("ben")
	check(asked.count("visit") >= looks[1] and near("ben")._known.values()[0] > was, "and what is new there is fetched")


## Fifty friends, all with something to say, and one of them with a different kind of game.
func fifty() -> void:
	await begin()
	var ann: Sim = phones.ann.sim
	var text: String = shelf.records[Visits.copy_record(Visits.of(phones.ben.sim).key)].text  # As older games keep it, with no gate.
	for i in range(1, Visits.PLACES + 5):  # More notes than there may be friends.
		var lock := PretendLock.new_lock()
		var other := Visits.code_for(lock.shut)
		shelf.records[Visits.home_record(other)] = {"by": "p%d" % i, "text": JSON.stringify(JSON.parse_string(text).merged({"shut": lock.shut})) if i != 5 else "{\"v\":2,\"home\":\"new\"}", "saved": phones.ann.main.clock.now()}
		shelf.records[Visits.door_record(code("ann"), i)] = {"by": "p%d" % i, "saved": 5.0,
			"text": JSON.stringify({"v": 1 if i != 6 else 2, "from": other, "shut": lock.shut, "name": "n_pip", "crab": "moss", "acts": [{"n": 100.0, "do": "gift", "gift": {"kind": "seed", "id": "ginger"}, "tile": [2, 2]}]})}
	var parcels_before := parcels("ann")
	await round_of("ann")
	check(Visits.pals(ann).size() == Visits.PLACES, "everybody whose note could be read is a friend, up to the most there may be: %d" % Visits.pals(ann).size())
	check(parcels("ann") - parcels_before <= Friends.MOST_PARCELS and parcels("ann") > parcels_before, "and there are parcels")
	check(near("ann")._known.size() == Visits.PLACES - 1, "their homes are known, but for the one from another game: %d" % near("ann")._known.size())
	check(near("ann").copies.size() == Neighbours.MOST_COPIES, "and no more of them are kept in mind than there is room for: %d" % near("ann").copies.size())
	var had := parcels("ann")
	var asked: Array = phones.ann.apple.asked
	await round_of("ann")
	check(parcels("ann") == had, "none comes twice")
	await round_of("ann")
	asked.clear()
	await _one_round("ann")  # There are knocks there is no room for, and with those round_of makes two.
	check(asked.count("visit") <= Visits.PLACES * 2 + 10, "once all is said a round is a look at each place by the door and one at each friend's gate: %d" % asked.count("visit"))
	var far: Dictionary = Visits.friends(ann).filter(func(p: Dictionary) -> bool: return near("ann")._known.has(int(p.uid)) and not near("ann").copies.has(int(p.uid)))[0]
	await calm("ann")
	near("ann").open_page()
	await fits("ann", "fifty friends")
	await picture("ann", "fifty")
	var row: Button = button("ann", near("ann").called(far)) if near("ann").called(far) != "the other Pip" else buttons("ann").filter(func(b: Button) -> bool: return b is FriendList.Row)[-1]
	near("ann")._list.ensure_control_visible(row)
	await wait(0.3)
	var at: int = near("ann")._list.scroll_vertical
	check(at > 0, "the list slides")
	await tap_at("ann", row.get_global_rect().get_center())
	await wait(0.4)
	await press("ann", "Back")
	await wait(0.3)
	check(near("ann")._list.scroll_vertical == at, "and is where it was after a look at one of them: %d, not %d" % [near("ann")._list.scroll_vertical, at])
	phones.ann.main.hud.close()
	near("ann").go(far)
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.VISITING, "she can go to one whose home was not in mind", 40.0)
	await until(func() -> bool: return not phones.ann.main.together._turning, "and is there")
	near("ann").go_home()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.HOME, "and home again", 40.0)


## A home that somebody has meddled with. Ben can walk round it all the same.
func strange_home() -> void:
	await begin()
	var id := Visits.copy_record(Visits.of(phones.ann.sim).key)
	var copy: Dictionary = JSON.parse_string(shelf.records[id].text)
	var state := Party.unpack(copy.home)
	var wild := ["x", [], {}, null, -5, 1e300, true]
	var things: Array = state.home.items + state.home.plants
	for i in things.size():
		var keys: Array = things[i].keys().filter(func(k: String) -> bool: return k not in ["id", "uid", "tile"])
		for k in keys.size():
			things[i][keys[k]] = wild[(i + k) % wild.size()]
	for more: Dictionary in [{"id": "washing_line"}, {"id": "keepsake_shelf", "shows": [4, "gold", "s_hook"]}, {"id": "lantern", "holds": {"kind": "dish", "id": "gold"}, "on": "maybe"}, {"id": "sandcastle", "by": 7, "built_utc": "Tuesday"}]:
		more.merge({"uid": 900 + state.home.items.size(), "tile": [state.home.items.size() % 6, 5], "turn": 9})
		state.home.items.append(more)
	state.creatures = {"crablets": 4, "dragon": {"step": "settled"}, "gull": {"step": "settled"}}
	state.choices = {"c_lamp": [], "c_boat": 4}
	state.secrets = [4, "s_hook"]
	state.visit = "today"
	state.wardrobe = {"items": [4, {"at": "line", "id": "crown", "line_uid": [], "peg": 99}]}
	state.crab.merge({"state": "walking", "next_place": "nowhere", "walk_started_utc": "x"}, true)
	copy.home = Party.pack(state)
	copy.crabs = [{"kind": "biscuit", "age": 4, "shell": [], "glaze": {}}, 4]
	copy.tide = {"a": 1}
	shelf.records[id].text = JSON.stringify(copy)
	await round_of("ben")
	var main: Node = phones.ben.main
	near("ben").go(pal("ben"))
	await until(func() -> bool: return main.mode == main.Mode.VISITING, "Ben is there")
	await wait(1.5)
	main.together.away.go_down()
	await wait(3.0)
	check(main.shore != null, "and on her beach")
	near("ben").go_home()
	await until(func() -> bool: return main.mode == main.Mode.HOME, "and home again")


## Ben starts another home on his phone and then goes back to the one before, with a present still on its way to Ann.
func older_home() -> void:
	await begin()
	leave_ginger()
	await round_of("ben")
	var main: Node = phones.ben.main
	var old: Dictionary = phones.ben.sim.state
	var kept: Array = near("ben").left()
	phones.ben.sim.start_new(main.clock.now())
	near("ben").moved_in(kept)
	await round_of("ben")
	check(by("ben").is_empty(), "the first home's notes are gone")
	kept = near("ben").left()
	phones.ben.sim.state = old
	main.home.refresh()
	near("ben").moved_in(kept)
	await round_of("ben")
	await round_of("ann")
	one_ginger("ann", "back in the first home")
	# Ann goes back to a copy from before any of this, and finds the present there as well, because it never had it.
	phones.ann.sim.state.friends.away.pals.clear()
	phones.ann.sim.state.friends.away.door.clear()
	phones.ann.sim.state.home.items = phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != Friends.PARCEL)
	near("ann").moved_in([])
	await round_of("ann")
	await round_of("ann")
	one_ginger("ann", "an older copy of Ann's home")


## His phone is switched off the moment his first note leaves it. Opened again, it knows that the note may be there.
func closed_while_sending() -> void:
	await begin(false)
	await round_of("ann")
	Visits.add_pal(phones.ben.sim, code("ann"), "n_fern", 5.0)
	leave_ginger()
	phones.ben.main.save()
	phones.ben.main._save_in = 20.0  # It isn't saved again of its own accord just yet.
	Rough.rules.append({"what": "publish", "id": "door-", "do": "unheard"})
	near("ben")._next = 0.0
	await until(func() -> bool: return near("ben").letters._asking.size() == 2 and near("ben").letters._asking[0] == "publish" and near("ben").letters._asking[1].begins_with("door-"), "his note is on its way")
	await reopen("ben")
	await round_of("ann")
	Visits.let_go(phones.ben.sim, pal("ben"))
	await round_of("ben")
	await round_of("ann")
	await round_of("ben")
	one_ginger("ann", "closed while sending")


## Ann found his present, but her phone lost its signal before it could say so. Ben, who wants it back, has to wait.
func slow_to_say() -> void:
	await begin()
	leave_ginger()
	await round_of("ben")
	Rough.rules.append({"what": "publish", "id": "home-", "do": "refused", "who": "ann"})
	await round_of("ann")
	Visits.let_go(phones.ben.sim, pal("ben"))
	await round_of("ben")
	await round_of("ben")
	one_ginger("ann", "found, but not yet said")
	check(Visits.of(phones.ben.sim).back.size() == 1, "Ben's phone is waiting to hear")
	await round_of("ann")
	await round_of("ben")
	one_ginger("ann", "found, and said")
	check(Visits.of(phones.ben.sim).back.is_empty(), "and that is the end of it")


## Two homes under one Apple Account, as on a phone and an iPad. Each keeps to its own place by Ann's door.
func one_account() -> void:
	await begin(false)
	await round_of("ann")
	var first := Visits.door_record(code("ann"), 0)
	var other := JSON.stringify({"v": 1, "from": Visits.new_code(), "name": "n_pip", "crab": "", "acts": []})
	shelf.records[first] = {"by": "ben", "text": other, "saved": 5.0}
	Visits.add_pal(phones.ben.sim, code("ann"), "n_fern", 5.0)
	leave_ginger()
	await round_of("ben")
	check(shelf.records[first].text == other, "the other home's note is left alone")
	await round_of("ann")
	one_ginger("ann", "two homes under one account")


## An older note of his was so slow that it lands on top of the newer one. He sends the newer one again.
func older_overtakes() -> void:
	await begin()
	var id := Visits.door_record(code("ann"), int(pal("ben").slot))
	var older: String = shelf.records[id].text
	leave_ginger()
	await round_of("ben")
	shelf.records[id].text = older
	shelf.on_way.append([0.1, phones.ben.apple, {"e": "published", "id": id}])
	await wait(0.5)
	await round_of("ben")
	check(JSON.parse_string(as_ann_reads(shelf.records[id].text)).acts.size() == 1, "the newer note is there again")
	await round_of("ann")
	one_ginger("ann", "an older note overtaking")


var chance := RandomNumberGenerator.new()


## Whatever happens in whatever order: answers lost, late, doubled and refused, both games closed at any moment, and
## sometimes a friendship that ends or begins again. When the signal is back there is one ginger, and one of them has it.
func any_day() -> void:
	await begin(chance.randf() < 0.5)
	if Visits.pals(phones.ben.sim).is_empty():
		await round_of("ann")
		Visits.greet(Visits.add_pal(phones.ben.sim, code("ann"), "n_fern", 5.0), 5.0)
	leave_ginger()
	for who: String in phones:  # Or a phone that is closed opens again on the day before.
		phones[who].main.save()
	var ended := false
	var story := []
	for i in 7:
		var who: String = ["ann", "ben"][chance.randi() % 2]
		var rule := {"what": ["publish", "visit", "unpublish"][chance.randi() % 3], "id": ["home-", "copy-", "door-", ""][chance.randi() % 4], "do": ["slow", "unheard", "refused", "twice"][chance.randi() % 4], "secs": chance.randf_range(0.5, 5.0), "times": chance.randi_range(1, 2)}
		if rule.do == "unheard" and chance.randf() < 0.5:
			rule.erase("secs")
		Rough.rules.append(rule)
		story.append([who, rule])
		near(who)._kept_at = -INF
		near(who)._kept = 0
		near(who)._next = 0.0
		await wait(chance.randf_range(0.1, 4.0))
		var next := chance.randf()
		if next < 0.35:
			story.append("closed")
			await reopen(who)
		elif next < 0.45 and not Visits.pals(phones.ben.sim).is_empty():
			story.append("ended")
			Visits.let_go(phones.ben.sim, pal("ben"))
			ended = true
		elif next < 0.7 and Visits.pals(phones.ben.sim).is_empty():
			story.append("again")
			Visits.greet(Visits.add_pal(phones.ben.sim, code("ann"), "n_fern", 5.0), phones.ben.main.clock.now())
		for each: String in phones:
			near(each)._next = 1e9
	Rough.rules.clear()
	for i in 3:
		await round_of("ben")
		await round_of("ann")
	var now := {"ben": int(phones.ben.sim.state.bag.gifts.get("ginger", 0)), "ann": parcels("ann"), "waiting": Visits.of(phones.ben.sim).back.size()}
	check(now.ben + now.ann == 1 and (ended or now.ann == 1), "one ginger at the end of the day, not %s, after %s" % [now, story])
	check(Visits.pals(phones.ann.sim).size() <= 1 and phones.ann.sim.stored_count(Visits.HALF) >= 1, "and one friend")


# --- What the pages say, and whether it is so ------------------------------------------------------------------------------


func page_of(who: String) -> String:
	return "\n".join(phones[who].main.hud.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree() and not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text))


## Everything of theirs in iCloud, with the home unpacked.
## A note by Ann's door as she reads it: what is locked for her, unlocked.
func as_ann_reads(text: String) -> String:
	return PretendLock.as_read(phones.ann.sim, text)


func all_of(who: String) -> String:
	var out := ""
	for id: String in by(who):
		out += as_ann_reads(shelf.records[id].text) + JSON.stringify(Party.unpack(str(JSON.parse_string(shelf.records[id].text).get("home", ""))))
	return out


## Ben's phone has no iCloud. It can look at what others keep, and keeps nothing itself.
func signed_out() -> void:
	await begin(false)
	await round_of("ann")
	Rough.rules.append({"what": "publish", "id": "", "do": "refused", "code": 9, "times": 1000})
	near("ben").open_page()
	check("signed in" not in page_of("ben"), "nothing is known yet")
	await round_of("ben")
	await wait(3.0)
	check("isn't signed in" in page_of("ben"), "his page says that nobody can find his code yet, and why")
	await fits("ben", "a page with trouble on it")
	near("ben")._add_friend()
	near("ben").use_code(code("ann"))
	await until(func() -> bool: return button("ben", "Try again") != null, "his knock can't go")
	check("isn't signed in" in page_of("ben") and Visits.pals(phones.ben.sim).is_empty(), "he hears why, and waits for nobody")
	Rough.rules.clear()
	near("ben").open_page()
	await round_of("ben")
	await wait(3.0)
	check("isn't signed in" not in page_of("ben") and by("ben").size() == 2, "once he has signed in all is well")
	near("ben").use_code(code("ann"))
	await until(func() -> bool: return "knocked at" in page_of("ben"), "and he can knock")
	check(by("ben").size() == 3, "which is there when he is told")
	phones.ben.main.hud.close()


func no_place_left() -> void:
	await begin(false)
	await round_of("ann")
	for i in Visits.SLOTS:
		shelf.records[Visits.door_record(code("ann"), i)] = {"by": "p%d" % i, "saved": 5.0, "text": "{}"}
	near("ben").open_page()
	near("ben").use_code(code("ann"))
	await until(func() -> bool: return "no room by" in page_of("ben"), "Ben hears that there is no room by her door")
	await fits("ben", "a full door")
	check(Visits.pals(phones.ben.sim).is_empty(), "and isn't left waiting")
	shelf.records.erase(Visits.door_record(code("ann"), 6))
	near("ben").use_code(code("ann"))
	await until(func() -> bool: return "knocked at" in page_of("ben"), "with a place free he can knock")
	phones.ben.main.hud.close()


## The player goes by another name. The old one is nowhere any more.
func another_name() -> void:
	await begin()
	var ben: Sim = phones.ben.sim
	ben.state.friends.shown = true
	for name: String in ["Firstname", "Pippin"]:
		Friends.call_me(ben, name)
		phones.ben.main.together.tell_name()
		await round_of("ben")
		check(all_of("ben").count("=" + name) == 2, "%s stands in the note and with the home" % name)
		check(by("ben").all(func(id: String) -> bool: return not id.begins_with("door-") or "=" + name not in shelf.records[id].text), "and nobody but Ann can read it in the note")
	check("Firstname" not in all_of("ben"), "and the name before is gone")


## Ann lets Ben in while he is away for longer than a knock waits. He hears of it when he is back.
func a_month_away() -> void:
	await begin(false)
	await round_of("ann")
	near("ben").open_page()
	near("ben").use_code(code("ann"))
	await until(func() -> bool: return "knocked at" in page_of("ben"), "Ben knocks")
	phones.ben.main.hud.close()
	await until(func() -> bool: return not near("ben")._busy, "his round is done")
	near("ben")._next = 1e9
	await round_of("ann")
	pal("ben").since_utc = float(pal("ben").since_utc) - 40.0 * 86400.0
	await round_of("ben")
	check(Visits.friends(phones.ben.sim).size() == 1, "he is let in")
	# And somebody who never answered is waited for no longer.
	var lock := PretendLock.new_lock()
	var other := Visits.code_for(lock.shut)
	shelf.records[Visits.home_record(other)] = {"by": "cat", "saved": 5.0, "text": JSON.stringify({"v": 2, "name": "n_pip", "at": "", "shut": lock.shut, "read": {}, "yes": {}})}
	near("ben").open_page()
	near("ben").use_code(other)
	await until(func() -> bool: return "knocked at" in page_of("ben"), "he knocks somewhere else")
	phones.ben.main.hud.close()
	Visits.find_pal(phones.ben.sim, other).since_utc = 5.0
	await round_of("ben")
	await round_of("ben")
	check(Visits.find_pal(phones.ben.sim, other).is_empty() and not by("ben").any(func(id: String) -> bool: return other in id), "that knock is taken back")


## With visits stopped there is no home out at sea to go to, and nothing to leave there.
func stopped_at_home() -> void:
	await begin()
	check(not near("ben").neighbour().is_empty(), "Ann's home is out at sea")
	near("ben")._ask_stop()
	check("let you in again" in page_of("ben"), "stopping says what it means for his friends")
	await fits("ben", "stopping")
	await press("ben", "Stop visits")
	await round_of("ben")
	check(near("ben").neighbour().is_empty() and near("ben").copies.is_empty(), "with visits stopped it isn't")
	near("ben").go(pal("ben"))
	await wait(3.0)
	check(phones.ben.main.mode == phones.ben.main.Mode.HOME and by("ben").is_empty(), "and nobody can go")
	phones.ben.main.hud.close()


## Ann opens a day from before she let Ben go, and later one from before she stopped visits.
func older_day() -> void:
	await begin()
	var main: Node = phones.ann.main
	var older := SaveFile.encode(phones.ann.sim.state)
	Visits.let_go(phones.ann.sim, pal("ann"))
	await round_of("ann")
	for what: String in ["let go", "stopped"]:
		if what == "stopped":
			Visits.stop(phones.ann.sim)
			await round_of("ann")
		var kept := near("ann").left()
		phones.ann.sim.state = SaveFile.decode(older)
		main.home.refresh()
		near("ann").moved_in(kept)
		await round_of("ann")
		await round_of("ann")
		await round_of("ben")
		check(Visits.friends(phones.ann.sim).is_empty() == (what == "let go"), "her friends, %s" % what)
		check(near("ben").copies.is_empty(), "Ben still can't look at her home (%s)" % what)
		check(by("ann").is_empty() == (what == "stopped"), "what she keeps in iCloud (%s): %s" % [what, by("ann")])
