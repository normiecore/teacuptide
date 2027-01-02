extends "res://tests/together_test.gd"
## Our own server beside what older builds left in iCloud. Ann's iPhone had such a build and has this one now, Ben's still has
## the old one and knows only iCloud, and Cat has an Android phone. Nothing of Ann's goes anywhere before she has said okay, and
## then it is all at our server and gone from iCloud. Friends who both had visits before: our_testers_test.gd.
##   scripts/test.py our_mixed

const PretendCloud := preload("res://tests/pretend_cloud.gd")
const PretendLock := preload("res://tests/pretend_lock.gd")
const SETTING := "shellbound/friends_server"
const CODE := "a1b2c3d4"  ## What Apple calls Ann's phone.

var shelf := PretendCloud.Records.new()
var server := OurServer.new()


## Stands where the finished app has Apple's side, or Android's.
class Side extends Object:
	var cloud: PretendCloud.Cloud  ## Null on a phone without iCloud.
	var asked := []
	var _said := []

	func ask(what: String, text: String) -> bool:
		var with: Dictionary = JSON.parse_string(text)
		asked.append(what)
		if what in ["new_lock", "lock", "unlock"]:
			_said.append(JSON.stringify(PretendLock.answer(what, with)))
			return true
		if what in ["bells_look", "bells_ask", "bells_set"]:
			if cloud and what != "bells_set":
				_said.append(JSON.stringify({"e": "bells_code", "phone": "apple", "code": CODE}))
			return cloud != null and cloud.ask(what, with)
		return cloud != null and what in ["publish", "visit", "unpublish", "ring", "stay", "leave", "start", "share"] and (what in ["stay", "leave"] or cloud.ask(what, with))

	func hear(e: Dictionary) -> void:
		_said.append(JSON.stringify(e))

	func take() -> String:
		return _said.pop_front() if not _said.is_empty() else ""


## A phone with the game's own link, as the finished app has it.
class Real extends Pretend:
	var link := Apple.new()
	var side := Side.new()
	var cloud: PretendCloud.Cloud
	var ours: OurLink:
		get: return link.ours
	var game: Node:
		get: return get_parent().game

	func _init(shelf: PretendCloud.Records) -> void:
		if shelf:
			cloud = PretendCloud.Cloud.new()
			cloud.shelf = shelf
			cloud.happened.connect(side.hear)
			add_child(cloud)
			side.cloud = cloud
		link._link = side
		link._is_apple = shelf != null
		link.happened.connect(func(e: Dictionary) -> void: happened.emit(e))
		add_child(link)

	func _ready() -> void:
		if link.ours:  # These seconds are the world's and not the test's: on a quick computer a round would take longer than a test waits.
			link.ours.apart = 0.0

	func ask(what: String, with := {}) -> bool:
		if cloud:
			cloud.who = who
			cloud.wire = wire
		return link.ask(what, with)


func _initialize() -> void:
	Visits.switched_on = true
	PretendCloud.Cloud.has_bells = true
	root.add_child(server)
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.ann.main.clock.now()
	server.clock = shelf.clock
	await set_up(["ann", "ben", "cat"])
	Friends.switched_on = false
	await play([open_up, not_before_told, an_older_friend, knock, come_in, gifts, strangers, back, moved, told_once, half_a_minute, server_away, another_home, a_year_away, stop, stopped_untold])
	ProjectSettings.set_setting(SETTING, "")
	finish("Our mixed test")


func turn_on(who: String) -> void:
	ProjectSettings.set_setting(SETTING, "" if who == "ben" else server.address())
	await super(who)
	var letters := near(who).letters
	if who != "ben":  # The tests' phones stand in for Apple, so what Letters.attach asks of it is said here.
		letters.two_rows = true
		letters.first_place = phones[who].apple.link.first_place()
		letters.had_icloud = phones[who].apple.link.had_icloud()


func new_apple() -> Pretend:
	if phones.has("ann") and not phones.has("ben"):
		var old := PretendCloud.Cloud.new()
		old.shelf = shelf
		return old
	return Real.new(null if phones.has("ben") else shelf)


func near(who: String) -> Neighbours:
	return phones[who].main.together.neighbours


func code(who: String) -> String:
	return Visits.of(phones[who].sim).code


func pal(who: String, other: String) -> Dictionary:
	return Visits.find_pal(phones[who].sim, code(other))


func note(id: String) -> Dictionary:
	return server.notes.get(OurLink.note_name(id), {})


func read_page(who: String) -> String:
	var out := []
	for l: Label in phones[who].main.hud.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and not l.is_queued_for_deletion():
			out.append(l.text)
	return "\n".join(out)


func round_of(who: String) -> void:
	await until(func() -> bool: return not near(who)._busy, who + " is done with the last round", 90.0)  # As long as any round may take, below.
	near(who)._kept_at = -INF
	near(who)._next = 0.0
	await until(func() -> bool: return near(who)._busy, who + " starts a round")
	await until(func() -> bool: return not near(who)._busy, who + "'s round ends", 90.0)


# --- What happens -------------------------------------------------------------------------------------------------


func open_up() -> void:
	for who: String in phones:
		await friends_page(who)
		await type_name(who, {"ann": "Fern", "ben": "Pip", "cat": "Wren"}[who])
		await press(who, "Let friends visit")
		await press(who, "Close")
		await until(func() -> bool: return code(who) != "" and Visits.of(phones[who].sim).get("kept", false), who + "'s home is kept", 60.0)
	for who: String in ["ann", "cat"]:
		var id := Visits.home_record(code(who))
		check(not note(id).is_empty() and not shelf.records.has(id), who + "'s gate stands at our server only")
	check(shelf.records.has(Visits.home_record(code("ben"))) and note(Visits.home_record(code("ben"))).is_empty(), "Ben's only in iCloud")
	check("iCloud" not in Friends.say("visits_ask") and "our server" in Friends.say("visits_ask"), "the question names our server")


func key(who: String) -> String:
	return phones[who].sim.state.player_id.key


func asked_by(who: String) -> int:
	return server.asked.filter(func(a: Dictionary) -> bool: return a.headers.get("authorization", "") == "Key " + key(who)).size()


func in_icloud(who: String) -> Array:
	return shelf.records.keys().filter(func(id: String) -> bool: return shelf.records[id].by == who)


## As an older build left it: all that this home keeps lies in iCloud, and nobody has asked about our server.
func as_before(who: String) -> void:
	var sim: Sim = phones[who].sim
	sim.state.friends.erase("served")
	sim.state.friends.erase("pushes")
	Visits.of(sim).erase("off_icloud")
	Visits.of(sim).erase("icloud")
	for id: String in Visits.records(sim):
		shelf.records[id] = {"by": who, "text": "x", "saved": shelf.clock.call()}
	phones[who].main.travel.untouched = -1000.0  # So that the question waits for the test.


## Nothing is put anywhere or taken away before she has read of it.
func not_before_told() -> void:
	as_before("ann")
	Visits.forget(phones.ann.sim, ["door-long-gone"])
	shelf.records["door-long-gone"] = {"by": "ann", "text": "x", "saved": 1.0}
	var there := in_icloud("ann")
	check(there.size() >= 3, "an older build left things in iCloud: %s" % [there])
	var before := asked_by("ann")
	phones.ann.apple.side.asked.clear()
	near("ann")._next = 0.0
	await wait(6.0)
	check(in_icloud("ann") == there and asked_by("ann") == before and not phones.ann.apple.side.asked.any(func(a: String) -> bool: return a in ["publish", "visit", "unpublish"]), "nothing goes anywhere, and nothing is taken away: %s" % [phones.ann.apple.side.asked])
	near("ann")._say_yes(code("ben"))
	await until(func() -> bool: return button("ann", "Stop visits") != null, "a friend's code asks her first", 20.0)
	await quiet_hands("ann")
	await friends_page("ann")
	check(button("ann", "Okay") != null and button("ann", "Stop visits") != null and asked_by("ann") == before, "so does the page of friends")
	await fits("ann", "the page about our server")
	shelf.down = true
	await press("ann", "Okay")
	check(phones.ann.sim.state.friends.served and button("ann", "Add a friend") != null, "and then opens")
	await press("ann", "Close")
	await round_of("ann")
	check(asked_by("ann") > before and not near("ann").letters.silent and near("ann").letters.trouble == 0, "now it goes to our server, and iCloud being away is no trouble")
	check(Visits.of(phones.ann.sim).icloud.size() == there.size(), "what is to be taken away there is remembered")
	shelf.down = false
	await round_of("ann")
	await until(func() -> bool: return Visits.of(phones.ann.sim).icloud.is_empty(), "and goes later", 30.0)
	check(in_icloud("ann").is_empty() and not in_icloud("ben").is_empty(), "nothing of hers is left in iCloud: %s" % [in_icloud("ann")])
	check(not note(Visits.home_record(code("ann"))).is_empty(), "and her gate stands at our server")


## Ben's home can't be found from here, and the page says what may be the matter.
func an_older_friend() -> void:
	near("ann").use_code(code("ben"))
	await until(func() -> bool: return "update the game" in read_page("ann"), "Ann reads that Ben's game may be an older one", 30.0)
	await fits("ann", "a code that no home has")
	await quiet_hands("ann")


func quiet_hands(who: String) -> void:
	phones[who].main.hud.close()
	phones[who].main.hud.hush()
	await calm(who)


func knock() -> void:
	near("cat").use_code(code("ann"))
	await until(func() -> bool: return not pal("cat", "ann").is_empty() and int(pal("cat", "ann").slot) >= 0, "Cat has knocked", 60.0)
	phones.cat.main.hud.close()
	check(int(pal("cat", "ann").slot) == Visits.SLOTS / 2, "at a place where no note in iCloud can be: %s" % pal("cat", "ann").slot)
	await round_of("ann")
	check(Visits.knocks(phones.ann.sim).map(func(k: Dictionary) -> String: return k.code) == [code("cat")], "Ann hears it")


func come_in() -> void:
	Visits.let_in(phones.ann.sim, code("cat"), phones.ann.main.clock.now())
	for i in 2:
		for who: String in ["ann", "cat"]:
			await round_of(who)
	check(Visits.friends(phones.cat.sim).size() == 1 and near("cat").copies.size() == 1, "Cat is in, and has Ann's home to go to")
	check(near("ann").copies.size() == 1, "Ann can go to Cat's")


## Somebody who only has Ann's code has left things at places by her door. They go, and what a friend or a newer game left stays.
func strangers() -> void:
	var door := func(slot: int) -> String: return OurLink.note_name(Visits.door_record(code("ann"), slot))
	var cats: String = door.call(int(pal("cat", "ann").slot))
	check(Visits.locked_in(server.notes[cats].text) != "" and code("cat") not in server.notes[cats].text, "Cat's note by Ann's door is locked for Ann")
	var free: Array = range(50, 100).filter(func(s: int) -> bool: return not server.notes.has(door.call(s))).slice(0, 3)
	var left := ["not a note", JSON.stringify({"v": 3, "of": "x", "said": [], "x": "for nobody"}), JSON.stringify({"v": 9, "from": "later"})]
	for i in 3:
		server.notes[door.call(free[i])] = {"owner": "stranger", "text": left[i], "saved": 5, "kind": ""}
	await round_of("ann")
	check(not server.notes.has(door.call(free[0])) and not server.notes.has(door.call(free[1])), "what a stranger left by Ann's door is cleared away")
	check(server.notes.has(door.call(free[2])) and server.notes.has(cats), "a newer game's note and Cat's stay")
	server.notes.erase(door.call(free[2]))


func gifts() -> void:
	phones.cat.sim.state.bag.materials.driftwood = 9
	near("cat").go(pal("cat", "ann"))
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.VISITING, "Cat is at Ann's", 60.0)
	await give("cat")
	await go_home("cat")
	await round_of("cat")
	await round_of("ann")
	check(phones.ann.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel"), "Ann finds a present from Cat")


func give(who: String) -> void:
	var page: GiftPage = phones[who].main.together.giving.page
	page.begin()
	await wait(0.5)
	for t: GiftPage.Tile in page._tiles:
		if t.line.id == "driftwood" and t.line.kind == "material":
			page._put_in(t)
	await press(who, "Give")
	await wait(1.0)


func go_home(who: String) -> void:
	await friends_page(who)
	await press(who, "Walk home")
	await until(func() -> bool: return phones[who].main.mode == phones[who].main.Mode.HOME, who + " is home again", 60.0)


## Ann goes to Cat's. Her note has to lie where Cat can see it.
func back() -> void:
	phones.ann.sim.state.bag.materials.driftwood = 9
	near("ann").go(pal("ann", "cat"))
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.VISITING, "Ann is at Cat's", 60.0)
	await give("ann")
	await go_home("ann")
	await round_of("ann")
	await round_of("cat")
	check(phones.cat.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel"), "Cat finds a present from Ann")


func at_ours() -> Array:
	return server.phones.get(CODE, {"all": []}).all.map(func(b: Dictionary) -> String: return b.text.get_slice(" ", 0))


## Ann had notifications from iCloud. What it was asked to tell is taken away, she is asked about ours, and Not now means none.
func moved() -> void:
	var hers := near("ann").bells
	var cloud: PretendCloud.Cloud = phones.ann.apple.cloud
	await quiet_hands("ann")
	phones.ann.main.travel.untouched = -1000.0
	cloud.may = true
	cloud.asked_may = true
	cloud.bells = [{"id": "bell-old", "to": "x", "kind": "visit", "text": "Pip has come over to your home."}]
	for kind: String in Bells.KINDS:
		hers._choose(kind, true)
	shelf.down = true
	hers.woke()
	await wait(2.0)
	check(cloud.bells.size() == 1 and not hers.trouble, "with iCloud away that waits, and is no trouble")
	shelf.down = false
	hers.woke()
	await until(func() -> bool: return cloud.bells.is_empty(), "iCloud is asked to tell of nothing any more", 20.0)
	await wait(1.0)
	phones.ann.apple.side.asked.clear()
	hers.woke()
	await wait(1.0)
	check("bells_set" not in phones.ann.apple.side.asked, "once")
	await round_of("ann")
	check(server.phones.is_empty() and not server.asked.any(func(a: Dictionary) -> bool: return a.path == "/v1/phone"), "and our server knows nothing of her phone")
	phones.ann.main.travel.untouched = 10.0
	near("ann")._told_of_server = false
	await until(func() -> bool: return button("ann", "Okay") != null, "she is asked", 20.0)
	await picture("ann", "bells_move")
	await fits("ann", "asking about the move of notifications")
	await press("ann", "Not now")
	await wait(3.0)
	check(server.phones.is_empty() and not Bells.KINDS.any(hers.is_on), "after Not now they are all off")
	hers.open_page()
	await wait(0.5)
	await picture("ann", "bells_page_server")
	check(button("ann", "Okay") == null, "and the page doesn't ask again")
	hers._switch("gift")
	await wait(0.5)
	check(button("ann", "Not now") != null and not hers.is_on("gift"), "turning one on does")
	server.refuse = 503
	await press("ann", "Okay")
	await until(func() -> bool: return hers.trouble, "our server is away", 20.0)
	check(hers.is_on("gift") and "Our server isn't answering" in read_page("ann"), "which the page says: " + read_page("ann"))
	await fits("ann", "notifications without our server")
	server.refuse = 0
	await until(func() -> bool: return not hers.trouble and at_ours() == ["Wren"], "then it tells of Cat", 40.0)
	check("answering" not in read_page("ann"), "and the page is as ever")
	for kind: String in ["visit", "page", "yes"]:
		hers._switch(kind)
	await until(func() -> bool: return at_ours().size() == 3, "and of the others that are turned on: %s" % [at_ours()], 20.0)
	check(cloud.bells.is_empty(), "never iCloud")
	await quiet_hands("ann")
	await lost()


## Two builds threw away which ones were on. Whoever had said Okay to our server is asked once more, and so is whoever had them
## from iCloud and was never asked about ours.
func lost() -> void:
	var hers := near("ann").bells
	var state: Dictionary = phones.ann.sim.state
	for from: String in ["no", "ours", "iCloud"]:
		await quiet_hands("ann")
		state.options.erase("bells")
		if from == "iCloud":
			state.friends.erase("pushes")
		phones.ann.main.travel.untouched = 10.0
		near("ann")._told_of_server = false
		await until(func() -> bool: return button("ann", "Turn them on") != null, "%s: she is asked once more" % from, 20.0)
		var page := read_page("ann")
		check("A fault in the game" in page and ("our server keeps a code" in page) == (from == "iCloud"), "%s: and told why: %s" % [from, page])
		await picture("ann", "bells_again_" + from)
		await fits("ann", "asking about notifications that were lost")
		await press("ann", "Leave them off" if from == "no" else "Turn them on")
		await wait(1.0)
		check(Bells.KINDS.all(func(k: String) -> bool: return hers.is_on(k) == (from != "no")), "%s: and what she says is so" % from)
		check(not hers.is_to_be_asked(), "%s: once" % from)
		await until(func() -> bool: return at_ours().is_empty() == (from == "no") and not hers.trouble, "%s: and our server knows" % from, 40.0)
	var was := [state.options.bells, Visits.friends(phones.ann.sim).map(func(pal: Dictionary) -> float: return pal.since_utc)]
	state.options.erase("bells")
	state.friends.erase("pushes")
	for pal: Dictionary in Visits.friends(phones.ann.sim):
		pal.since_utc = Bells.LOST_SINCE + 5.0
	check(not hers.is_to_be_asked(), "somebody whose friends came later never lost any")
	state.options.bells = was[0]
	state.friends.pushes = true
	for n: int in was[1].size():
		Visits.friends(phones.ann.sim)[n].since_utc = was[1][n]


func told_once() -> void:
	server.told.clear()
	phones.ann.apple.cloud.told.clear()
	pal("cat", "ann").erase("rang_utc")
	await near("cat").bells.came(pal("cat", "ann"))
	await wait(2.0)
	check(server.told == [[CODE, "visit", "Wren has come over to your home."]], "Cat's visit comes by our server: %s" % [server.told])
	phones.ann.apple.side.asked.clear()
	pal("ann", "cat").erase("rang_utc")
	await near("ann").bells.came(pal("ann", "cat"))
	check("ring" not in phones.ann.apple.side.asked and in_icloud("ann").is_empty(), "and Ann rings nowhere else: %s" % [phones.ann.apple.side.asked])


## While friends are together by our line, iOS is asked for half a minute when somebody looks at another app.
func half_a_minute() -> void:
	var ann: Real = phones.ann.apple
	ann.side.asked.clear()
	ann.ours.happened.emit({"e": "match", "players": 1})
	check(ann.side.asked == ["stay"], "asked once they are together")
	ann.link.ask("leave")
	check(ann.side.asked == ["stay", "stay"], "and taken back when they part: %s" % [ann.side.asked])


func server_away() -> void:
	server.refuse = 503
	near("ann").copies.clear()
	near("ann")._known.clear()
	await round_of("ann")
	check(not pal("ann", "cat").is_empty(), "nobody is taken for gone")
	server.refuse = 0
	await round_of("ann")
	check(near("ann").copies.size() == 1, "and Cat's home is back")


## What a home left in iCloud goes from there also when another is opened before that is done.
func another_home() -> void:
	var sim: Sim = phones.ann.sim
	Visits.of(sim).erase("off_icloud")
	var hers := Visits.records(sim)
	near("ann")._left_icloud = []
	near("ann").left()
	check(hers.all(func(id: String) -> bool: return id in near("ann")._left_icloud), "all that it may have left is remembered")
	Visits.of(sim).off_icloud = true
	near("ann")._left_icloud = ["copy-other"] + hers
	near("ann").moved_in([])
	check(Visits.of(sim).icloud == ["copy-other"], "and listed for the next, but for what is its own: %s" % [Visits.of(sim).icloud])
	shelf.records["copy-other"] = {"by": "ann", "text": "x", "saved": 1.0}
	await round_of("ann")
	await until(func() -> bool: return in_icloud("ann").is_empty() and Visits.of(sim).icloud.is_empty(), "then it goes", 30.0)


## Nobody was here for a year, and our server has let go of all it had of this home. She is asked, and finds her friends again.
func a_year_away() -> void:
	var sim: Sim = phones.ann.sim
	var mine := PlayerId.id_for(key("ann"))
	var hers := func() -> Array: return server.notes.keys().filter(func(id: String) -> bool: return server.notes[id].owner == mine)
	await until(func() -> bool: return not near("ann")._busy, "no round is under way", 60.0)
	var was := code("ann")
	check(Visits.of(sim).has("gate_utc") and not Visits.is_lapsed(sim, phones.ann.main.clock.now()), "she knows when her gate was last there")
	for id: String in hers.call():
		server.notes.erase(id)
	Visits.of(sim).gate_utc = phones.ann.main.clock.now() - 366.0 * 86400.0
	phones.ann.main.travel.untouched = -1000.0
	await round_of("ann")
	await round_of("cat")
	check(hers.call().is_empty() and code("ann") == was and not pal("ann", "cat").is_empty(), "nothing goes there by itself, and she has her code and her friend")
	check(near("cat").copies.is_empty() and not pal("cat", "ann").is_empty(), "Cat can't go there meanwhile, and keeps her too")
	check(through_disk_is_whole(sim), "what it remembers of that is saved")
	phones.ann.main.travel.untouched = 10.0
	await until(func() -> bool: return button("ann", "Okay") != null, "she is asked", 20.0)
	check("about a year" in read_page("ann") and "moved to a new server" not in read_page("ann"), "with words of its own")
	await picture("ann", "server_again")
	await fits("ann", "the page after a long time")
	await press("ann", "Okay")
	await round_of("ann")
	await round_of("cat")
	await round_of("ann")
	check(code("ann") == was and not hers.call().is_empty() and not Visits.of(sim).has("lapsed"), "then all of it is there again, under the same code")
	check(near("cat").copies.size() == 1 and near("ann").copies.size() == 1, "and they can go to each other: %s" % [[near("cat").copies.size(), near("ann").copies.size()]])


## Nothing in this home would be mended if it were read from a file.
func through_disk_is_whole(sim: Sim) -> bool:
	var home: Dictionary = JSON.parse_string(JSON.stringify(sim.state))
	return not Array(Mend.home(home, sim.content, phones.ann.main.clock.now())).any(func(what: String) -> bool: return what.begins_with("friends.away"))


func stop() -> void:
	var mine := PlayerId.id_for(key("ann"))
	check(server.notes.values().any(func(n: Dictionary) -> bool: return n.owner == mine), "our server has something of Ann's")
	near("ann")._ask_stop()
	await press("ann", "Stop visits")
	await until(func() -> bool: return Visits.of(phones.ann.sim).gone.is_empty(), "Ann has taken everything back", 90.0)
	var left: Array = server.notes.values().filter(func(n: Dictionary) -> bool: return n.owner == mine)
	check(left.is_empty(), "nothing of hers is left on our server: %s" % [left])
	await until(func() -> bool: return server.phones.is_empty(), "which has forgotten her phone too", 40.0)
	await until(func() -> bool: return Visits.of(phones.ann.sim).icloud.is_empty() and in_icloud("ann").is_empty(), "nor in iCloud", 40.0)


## Somebody who reads of our server and stops: iCloud is cleared, our server hears nothing, and a present that was on its way is back.
func stopped_untold() -> void:
	await quiet_hands("ann")
	await friends_page("ann")
	await press("ann", "Let friends visit")
	await press("ann", "Close")
	await until(func() -> bool: return Visits.of(phones.ann.sim).get("kept", false), "Ann's home is open again", 60.0)
	await until(func() -> bool: return not near("ann")._busy, "and the round is over", 60.0)
	as_before("ann")
	check(not in_icloud("ann").is_empty(), "as an older build has it")
	var bag: Dictionary = phones.ann.sim.state.bag.seeds
	var had := int(bag.get("taro", 0))
	var now: float = phones.ann.main.clock.now()
	Visits.of(phones.ann.sim).back.append({"note": "door-y-1", "home": code("cat"), "to": 9, "slot": 1, "n": 3, "gift": {"kind": "seed", "id": "taro"}, "tile": [2, 4], "saved": now, "asked_utc": now})
	await wait(5.0)  # What was on its way before is through.
	server.asked.clear()
	await friends_page("ann")
	await press("ann", "Stop visits")
	await press("ann", "Stop visits")
	await until(func() -> bool: return Visits.of(phones.ann.sim).icloud.is_empty() and Visits.of(phones.ann.sim).back.is_empty(), "all is seen to", 60.0)
	check(in_icloud("ann").is_empty() and Visits.of(phones.ann.sim).gone.is_empty(), "nothing of hers is left in iCloud: %s" % [in_icloud("ann")])
	check(int(bag.get("taro", 0)) == had + 1, "the present is back")
	check(asked_by("ann") == 0, "and our server heard nothing of it: %s" % [server.asked.filter(func(a: Dictionary) -> bool: return a.headers.get("authorization", "") == "Key " + key("ann")).slice(-3).map(func(q: Dictionary) -> String: return q.get("method", "") + " " + q.path)])
