extends "res://tests/together_test.gd"
## The time when some iPhones have a build that knows our own server and some don't, with an Android phone among them. Ann's
## iPhone is new and uses both places, Ben's is older and knows only iCloud, and Cat has an Android phone, which knows only our
## server. Ann has both as friends, and each finds what was left for them.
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

	func ask(what: String, with := {}) -> bool:
		if cloud:
			cloud.who = who
			cloud.wire = wire
		return link.ask(what, with)


func _initialize() -> void:
	Visits.switched_on = true
	OurLink.tells_on = false
	PretendCloud.Cloud.has_bells = true
	root.add_child(server)
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.ann.main.clock.now()
	server.clock = shelf.clock
	halves()
	await set_up(["ann", "ben", "cat"])
	Friends.switched_on = false
	await play([open_up, not_before_told, knock, come_in, gifts, back, switched_off, bells, moved, told_once, half_a_minute, one_place_down, stop])
	ProjectSettings.set_setting(SETTING, "")
	finish("Our mixed test")


func turn_on(who: String) -> void:
	ProjectSettings.set_setting(SETTING, "" if who == "ben" else server.address())
	await super(who)
	var letters := near(who).letters
	if who != "ben":  # The tests' phones stand in for Apple, so what Letters.attach asks of it is said here.
		letters.two_rows = true
		letters.first_place = phones[who].apple.link.first_place()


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
	await until(func() -> bool: return not near(who)._busy, who + " is done with the last round")
	near(who)._kept_at = -INF
	near(who)._next = 0.0
	await until(func() -> bool: return near(who)._busy, who + " starts a round")
	await until(func() -> bool: return not near(who)._busy, who + "'s round ends", 90.0)


# --- What two answers come to -------------------------------------------------------------------------------------


func halves() -> void:
	var there := func(text: String, saved: float) -> Dictionary: return {"e": "visited", "id": "x", "found": text != "", "text": text, "saved": saved}
	var no := func(what: String, code_: int) -> Dictionary: return {"e": "cloud_failed", "about": what, "id": "x", "code": code_}
	var yes := func(what: String) -> Dictionary: return {"e": Apple.IN_BOTH[what], "id": "x"}
	check(Apple.together("visit", there.call("old", 5.0), there.call("new", 9.0)).text == "new" and Apple.together("visit", there.call("new", 9.0), there.call("old", 5.0)).text == "new", "the newer of two is read")
	check(Apple.together("visit", there.call("a", 5.0), there.call("", 0.0)).text == "a" and Apple.together("visit", there.call("", 0.0), there.call("a", 5.0)).text == "a", "or the only one")
	check(Apple.together("visit", no.call("visit", 3), there.call("a", 5.0)).text == "a", "also while the other place doesn't answer")
	check(Apple.together("visit", no.call("visit", 3), there.call("", 0.0)).e == "cloud_failed" and Apple.together("visit", there.call("", 0.0), no.call("visit", 1)).e == "cloud_failed", "nobody is said to be gone while one place is silent")
	check(Apple.together("visit", there.call("", 0.0), there.call("", 0.0)).found == false, "nothing in both is nothing")
	check(Apple.together("publish", yes.call("publish"), yes.call("publish")).e == "published", "kept in both is kept")
	check(Apple.together("publish", no.call("publish", 9), yes.call("publish")).code == 9 and Apple.together("publish", yes.call("publish"), no.call("publish", 1)).code == 1, "kept in one isn't yet")
	check(Apple.together("publish", no.call("publish", 3), no.call("publish", 10)).code == 10, "a name that is taken in one place is taken")
	check(Apple.together("visit", there.call("a", 9000.0), there.call("a", 9002.0)).ours and Apple.together("visit", there.call("", 0.0), there.call("a", 5.0)).ours, "whoever keeps their notes at our server rings there")
	check(not Apple.together("visit", there.call("a", 9000.0), there.call("a", 5.0)).ours and not Apple.together("visit", there.call("a", 5.0), there.call("", 0.0)).ours, "somebody with an older build, or back on one, doesn't")
	check(not Apple.together("visit", no.call("visit", 3), there.call("a", 5.0)).has("ours") and Apple.together("visit", no.call("visit", 9), there.call("a", 5.0)).ours, "with iCloud silent nobody can say, and signed out of it only our server is left")
	check(Apple.together("unpublish", yes.call("unpublish"), no.call("unpublish", 11)).e == "unpublished" and Apple.together("unpublish", no.call("unpublish", 10), yes.call("unpublish")).e == "unpublished", "what was in one place only is gone")
	check(Apple.together("unpublish", yes.call("unpublish"), no.call("unpublish", 1)).code == 1, "and it isn't gone while a place is silent")
	check(Apple.together("unpublish", no.call("unpublish", 11), no.call("unpublish", 11)).code == 11, "nothing to take away")


# --- What happens -------------------------------------------------------------------------------------------------


func open_up() -> void:
	for who: String in phones:
		await friends_page(who)
		await type_name(who, {"ann": "Fern", "ben": "Pip", "cat": "Wren"}[who])
		await press(who, "Let friends visit")
		await press(who, "Close")
		await until(func() -> bool: return code(who) != "" and Visits.of(phones[who].sim).get("kept", false), who + "'s home is kept", 60.0)
	var id := Visits.home_record(code("ann"))
	check(shelf.records.has(id) and note(id).get("text") == shelf.records[id].text, "Ann's gate stands in both places")
	check(shelf.records.has(Visits.home_record(code("ben"))) and note(Visits.home_record(code("ben"))).is_empty(), "Ben's only in iCloud")
	check(not shelf.records.has(Visits.home_record(code("cat"))) and not note(Visits.home_record(code("cat"))).is_empty(), "Cat's only on our server")
	check("iCloud" in Friends.say("visits_ask") and "our server" in Friends.say("visits_ask"), "the question names both places")


## Ann as somebody who had visits before there was a server. She is told of it, and until then nothing of hers goes there.
func not_before_told() -> void:
	var key: String = phones.ann.sim.state.player_id.key
	var hers := func() -> int: return server.asked.filter(func(a: Dictionary) -> bool: return a.headers.get("authorization", "") == "Key " + key).size()
	phones.ann.sim.state.friends.erase("served")
	phones.ann.main.travel.untouched = -1000.0  # So that the round comes first.
	var before: int = hers.call()
	await round_of("ann")
	near("ann").letters.write("home-try", "x")
	await wait(3.0)
	check(shelf.records.has("home-try") and hers.call() == before, "her notes go to iCloud as ever, and none to our server")
	near("ann").letters.remove("home-try")
	await wait(3.0)
	check(not shelf.records.has("home-try") and hers.call() == before, "and can be taken back")
	await friends_page("ann")
	check(button("ann", "Okay") != null and button("ann", "Stop visits") != null and hers.call() == before, "the page of friends tells her")
	await fits("ann", "the page about our server")
	await press("ann", "Okay")
	check(phones.ann.sim.state.friends.served and button("ann", "Add a friend") != null, "and then opens")
	await press("ann", "Close")
	await round_of("ann")
	check(hers.call() > before, "and now it goes to both")


func quiet_hands(who: String) -> void:
	phones[who].main.hud.close()
	phones[who].main.hud.hush()
	await calm(who)


## Neither sees the other, and still they don't end up in one place.
func knock() -> void:
	for who: String in ["ben", "cat"]:
		near(who).use_code(code("ann"))
		await until(func() -> bool: return not pal(who, "ann").is_empty() and int(pal(who, "ann").slot) >= 0, who + " has knocked", 60.0)
		phones[who].main.hud.close()
	check(int(pal("ben", "ann").slot) == 0 and int(pal("cat", "ann").slot) == Visits.SLOTS / 2, "at two places by the door: %s, %s" % [pal("ben", "ann").slot, pal("cat", "ann").slot])
	await round_of("ann")
	var codes := Visits.knocks(phones.ann.sim).map(func(k: Dictionary) -> String: return k.code)
	check(codes.size() == 2 and code("ben") in codes and code("cat") in codes, "Ann hears both")


func come_in() -> void:
	for who: String in ["ben", "cat"]:
		Visits.let_in(phones.ann.sim, code(who), phones.ann.main.clock.now())
	for i in 2:
		for who: String in ["ann", "ben", "cat"]:
			await round_of(who)
	for who: String in ["ben", "cat"]:
		check(Visits.friends(phones[who].sim).size() == 1 and near(who).copies.size() == 1, who + " is in, and has Ann's home to go to")
	check(near("ann").copies.size() == 2, "Ann can go to both")


func gifts() -> void:
	for who: String in ["ben", "cat"]:
		phones[who].sim.state.bag.materials.driftwood = 9
		near(who).go(pal(who, "ann"))
		await until(func() -> bool: return phones[who].main.mode == phones[who].main.Mode.VISITING, who + " is at Ann's", 60.0)
		await give(who)
		await go_home(who)
		await round_of(who)
	await round_of("ann")
	var parcels: Array = phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel")
	check(parcels.size() == 2, "Ann finds a present from each: %d" % parcels.size())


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


## While our server sends nothing, notifications are as in the build of 29 December: iCloud tells Ann of everybody it can, she
## is asked nothing new, and what our server says to a bell doesn't matter.
func switched_off() -> void:
	var hers := near("ann").bells
	var cloud: PretendCloud.Cloud = phones.ann.apple.cloud
	await quiet_hands("ann")
	cloud.may = true
	cloud.asked_may = true
	for kind: String in Bells.KINDS:
		hers._choose(kind, true)
	hers.woke()
	await round_of("ann")
	await until(func() -> bool: return at_icloud().size() == 6, "iCloud tells of both friends: %s" % [at_icloud()], 30.0)
	check(phones.ann.main.sim.state.friends.served and not hers.is_to_be_asked(), "she has said yes to our server, and isn't asked about this")
	hers.open_page()
	check(button("ann", "Use our server") == null and "server" not in read_page("ann"), "and the page doesn't speak of it: " + read_page("ann"))
	hers._switch("gift")
	hers._switch("gift")
	check(hers.is_on("gift") and button("ann", "Not now") == null, "nor does turning one on")
	phones.ann.main.hud.close()
	await quiet_hands("ann")

	var his: PretendCloud.Cloud = phones.ben.apple
	his.may = true
	his.asked_may = true
	near("ben").bells._choose("visit", true)
	near("ben").bells.woke()
	await round_of("ben")
	await until(func() -> bool: return his.bells.size() == 1, "Ben's older build asks iCloud too: %s" % [his.bells], 30.0)
	server.refuse = 503
	cloud.told.clear()
	his.told.clear()
	for who: Array in [["ben", "ann"], ["ann", "ben"]]:
		pal(who[0], who[1]).erase("rang_utc")
		pal(who[0], who[1]).erase("says_yes")
		await near(who[0]).bells.came(pal(who[0], who[1]))
		check(pal(who[0], who[1]).has("rang_utc"), who[0] + "'s bell has rung, though our server is away")
	await wait(2.0)
	server.refuse = 0
	check(cloud.told == [["visit", "Pip has come over to your home."]], "Ann hears of Ben once: %s" % [cloud.told])
	check(his.told.size() == 1 and his.told[0][0] == "visit", "and Ben of Ann: %s" % [his.told])
	check(server.phones.is_empty() and server.told.is_empty() and not server.asked.any(func(a: Dictionary) -> bool: return a.path == "/v1/phone"), "and our server knows nothing of her phone")
	var words := "\n".join(Privacy.pieces(true).map(func(p: Array) -> String: return p[0]))
	check("the game gives Apple the words to show" in words and "Our server then hands Apple" not in words, "which is what the privacy page says")
	OurLink.tells_on = true
	words = "\n".join(Privacy.pieces(true).map(func(p: Array) -> String: return p[0]))
	check("Our server then hands Apple" in words and words.count("Notifications\n") <= 1, "until it is switched on")
	near("ben").bells._choose("visit", false)
	near("ben").bells.tell()
	for kind: String in Bells.KINDS:
		hers._choose(kind, false)
	hers.tell()
	await until(func() -> bool: return at_icloud().is_empty(), "all off again", 20.0)


## A bell has rung once it has in both places. Rung again with the same number, it goes only where it hasn't been.
func bells() -> void:
	var ann: Real = phones.ann.apple
	var heard := []
	var listen := func(e: Dictionary) -> void:
		if e.e == "published" and e.id == "bell-x" or e.get("about") == "ring":
			heard.append(e.e)
	ann.happened.connect(listen)
	var rings := func() -> Array: return [ann.side.asked.count("ring"), server.asked.filter(func(a: Dictionary) -> bool: return a.path == "/v1/bells/" + OurLink.note_name("bell-x")).size()]
	var before: Array = rings.call()
	server.refuse = 503
	ann.ask("ring", {"id": "bell-x", "to": "somebody", "n": 1})
	await wait(3.0)
	check(heard == ["cloud_failed"], "with our server away it hasn't rung: %s" % [heard])
	server.refuse = 0
	ann.ask("ring", {"id": "bell-x", "to": "somebody", "n": 1})
	await wait(3.0)
	check(heard == ["cloud_failed", "published"] and rings.call() == [before[0] + 1, before[1] + 2], "then only our server is asked again: %s %s" % [heard, rings.call()])
	shelf.down = true
	ann.ask("ring", {"id": "bell-x", "to": "somebody", "n": 2})
	await wait(3.0)
	shelf.down = false
	ann.ask("ring", {"id": "bell-x", "to": "somebody", "n": 2})
	await wait(3.0)
	check(heard.slice(2) == ["cloud_failed", "published"] and rings.call() == [before[0] + 3, before[1] + 3], "and only iCloud when it was that: %s %s" % [heard, rings.call()])
	ann.happened.disconnect(listen)
	await until(func() -> bool: return not server.bells.has(OurLink.note_name("bell-x")) and not shelf.records.has("bell-x"), "one that nobody asked for is taken back in both places", 60.0)


func at_icloud() -> Array:
	return phones.ann.apple.cloud.bells.map(func(b: Dictionary) -> String: return b.text.get_slice(" ", 0))


func at_ours() -> Array:
	return server.phones.get(CODE, {"all": []}).all.map(func(b: Dictionary) -> String: return b.text.get_slice(" ", 0))


## Ann had notifications before our server sent any. She is asked, and until then nothing about them goes there.
func moved() -> void:
	var hers := near("ann").bells
	await quiet_hands("ann")
	phones.ann.main.travel.untouched = -1000.0
	phones.ann.apple.cloud.may = true
	phones.ann.apple.cloud.asked_may = true
	for kind: String in Bells.KINDS:
		hers._choose(kind, true)
	hers.woke()
	await round_of("ann")
	await until(func() -> bool: return at_icloud().size() == 6, "iCloud tells of both friends: %s" % [at_icloud()], 30.0)
	check(server.phones.is_empty() and not server.asked.any(func(a: Dictionary) -> bool: return a.path == "/v1/phone"), "and our server knows nothing of it")
	phones.ann.main.travel.untouched = 10.0
	near("ann")._told_of_server = true
	await wait(3.0)
	check(button("ann", "Okay") == null, "she isn't asked right after another question")
	near("ann")._told_of_server = false
	await until(func() -> bool: return button("ann", "Okay") != null, "then she is asked, once", 20.0)
	await picture("ann", "bells_move")
	await fits("ann", "asking about the move of notifications")
	await press("ann", "Not now")
	await wait(3.0)
	check(at_icloud().size() == 6 and server.phones.is_empty(), "after Not now all stays as it was")
	hers.open_page()
	await picture("ann", "bells_page_server")
	await fits("ann", "notifications with a way to our server")
	await press("ann", "Use our server")
	server.refuse = 503
	await press("ann", "Okay")
	await until(func() -> bool: return hers.trouble, "our server is away", 20.0)
	check("Our server isn't answering" in read_page("ann") and at_icloud().size() == 6, "which the page says, and iCloud goes on: " + read_page("ann"))
	await fits("ann", "notifications without our server")
	server.refuse = 0
	await until(func() -> bool: return not hers.trouble and at_ours() == ["Wren", "Wren", "Wren"], "then it tells of Cat", 40.0)
	await until(func() -> bool: return at_icloud() == ["Pip", "Pip", "Pip"], "and iCloud only of Ben, whose build knows nothing else: %s" % [at_icloud()], 20.0)
	check(button("ann", "Use our server") == null and "answering" not in read_page("ann"), "and the page is as ever")
	await quiet_hands("ann")


func told_once() -> void:
	var hers := near("ann").bells
	var cloud: PretendCloud.Cloud = phones.ann.apple.cloud
	var all := func() -> Array: return [cloud.told.size(), server.told.size()]
	cloud.told.clear()
	server.told.clear()
	phones.ann.sim.state.friends.away.pals.map(func(p: Dictionary) -> void: p.erase("rang_utc"))
	for who: String in ["ben", "cat"]:
		pal(who, "ann").erase("rang_utc")
		await near(who).bells.came(pal(who, "ann"))
	await wait(2.0)
	check(cloud.told == [["visit", "Pip has come over to your home."]], "Ben's visit comes by iCloud: %s" % [cloud.told])
	check(server.told == [[CODE, "visit", "Wren has come over to your home."]], "Cat's by our server: %s" % [server.told])

	# Ben gets the build that keeps notes at both and rings at both.
	pal("ann", "ben").at_ours = true
	hers.tell()
	await until(func() -> bool: return at_icloud().is_empty() and at_ours().size() == 6, "with Ben on a newer build iCloud has nothing left to tell", 20.0)
	var to := Bells.code_of(Visits.of(phones.ann.sim).key, "gift", code("ben"))
	for n: int in [5, 5, 6]:
		phones.ben.apple.ask("ring", {"id": "bell-b", "to": to, "n": n})
		server._ring("b", {"to": to, "n": n}, "ben")
	await wait(2.0)
	check(all.call() == [1, 3], "and what rings in both places is told of once: %s" % [all.call()])
	shelf.down = true
	hers._switch("gift")
	await until(func() -> bool: return hers._owes, "iCloud is away", 20.0)
	check(not hers.trouble and at_ours().size() == 4, "which is no trouble when it has nobody to tell of")
	shelf.down = false
	hers._switch("gift")
	await until(func() -> bool: return at_ours().size() == 6 and not hers._owes, "all are on again", 20.0)
	await quiet_hands("ann")


## While friends are together by our line, iOS is asked for half a minute when somebody looks at another app.
func half_a_minute() -> void:
	var ann: Real = phones.ann.apple
	ann.side.asked.clear()
	ann.ours.happened.emit({"e": "match", "players": 1})
	check(ann.side.asked == ["stay"], "asked once they are together")
	ann.link.ask("leave")
	check(ann.side.asked == ["stay", "stay"], "and taken back when they part: %s" % [ann.side.asked])


## With our server away, Ann and Ben still have iCloud, and Ann goes on trying to tell Cat.
func one_place_down() -> void:
	server.refuse = 503
	near("ann").copies.clear()
	near("ann")._known.clear()
	await round_of("ann")
	check(near("ann").copies.has(int(pal("ann", "ben").uid)), "Ben's home can still be looked at")
	check(not pal("ann", "cat").is_empty(), "and nobody is taken for gone")
	server.refuse = 0
	await round_of("ann")
	check(near("ann").copies.size() == 2, "both are back")


func stop() -> void:
	var mine := PlayerId.id_for(phones.ann.sim.state.player_id.key)
	check(server.notes.values().any(func(n: Dictionary) -> bool: return n.owner == mine), "our server has something of Ann's")
	near("ann")._ask_stop()
	await press("ann", "Stop visits")
	await until(func() -> bool: return Visits.of(phones.ann.sim).gone.is_empty(), "Ann has taken everything back", 90.0)
	check(not shelf.records.values().any(func(r: Dictionary) -> bool: return r.by == "ann"), "nothing of Ann's is left in iCloud")
	var left: Array = server.notes.values().filter(func(n: Dictionary) -> bool: return n.owner == mine)
	check(left.is_empty(), "nor on our server: %s" % [left])
	await until(func() -> bool: return server.phones.is_empty(), "which has forgotten her phone too", 40.0)
