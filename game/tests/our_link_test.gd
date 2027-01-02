extends SceneTree
## Friends by way of our own server and not Apple's: friends/our_link.gd against a pretend one (tests/our_server.gd), over a
## real line on this computer. Two phones find each other and are let in, lines break, and notes are left and found.
## our_visit_test.gd plays a whole visit this way.
##   scripts/test.py our_link

const SETTING := "shellbound/friends_server"
const KEYS := {"ann": "a", "ben": "b", "cat": "c"}

var failures := 0
var server := OurServer.new()
var phones := {}


## As much of a phone as a visit needs.
class Phone extends Node:
	var link: OurLink
	var door := Door.new()
	var letters := Letters.new()
	var lost := true
	var news := []
	var came := []
	var went := []
	var heard := []
	var trouble := []

	func _init(at: String, who: Callable) -> void:
		link = OurLink.new(at)
		link.who = who
		link.apart = 0.0
		add_child(link)
		add_child(letters)
		link.happened.connect(func(e: Dictionary) -> void: news.append(e))
		door.attach(link)
		letters.attach(link)
		door.came.connect(func(id: String, _name: String) -> void:
			came.append(id)
			lost = false)
		door.went.connect(func(id: String, _for_good: bool) -> void:
			went.append(id)
			lost = true)
		door.heard.connect(func(_from: String, text: String) -> void: heard.append(text))
		door.trouble.connect(func(what: String) -> void: trouble.append(what))
		door.knocked.connect(func(id: String, _name: String) -> void: door.gate.open(id))

	func _process(dt: float) -> void:
		door.step(dt, lost and not door.gate.hosting)

	func told(what: String) -> Array:
		return news.filter(func(e: Dictionary) -> bool: return e.e == what)


func _initialize() -> void:
	root.add_child(server)
	await process_frame
	for who: String in KEYS:
		var key: String = KEYS[who].repeat(64)
		phones[who] = Phone.new(server.address(), func() -> Dictionary: return {"key": key, "name": who.capitalize()})
		root.add_child(phones[who])
	for step: Callable in [switched_off, switched_on, asks_apple_seldom, names, find_each_other, talk, much_to_say, breaks, on_two_phones, too_many_calls, no_answer, strangers, notes, notes_fail, one_at_a_time]:
		var before := failures
		await step.call()
		print(("ok      " if failures == before else "FAILED  ") + step.get_method())
	print("Our link test: ", "passed" if failures == 0 else "%d failed" % failures)
	quit(mini(failures, 1))


## As it is on a computer, and was for players before there was a server.
func switched_off() -> void:
	check(ProjectSettings.get_setting(SETTING) == "https://friends.teacuptide.com" and not OurLink.is_on(), "the game as it is shipped has our server, and a computer stays away from it")
	var side := Apple.new()
	check(side.ours == null and side.get_child_count() == 0, "without a phone there is nothing of ours")
	check(not side.works() and not side.ask("start") and not side.ask("code", {"room": "x"}) and not side.ask("publish", {"id": "x", "text": "x"}), "and a computer has no friends, as before")
	var heard := []
	side.happened.connect(func(e: Dictionary) -> void: heard.append(e))
	side.hear('{"e":"signed_in","id":"G:1","name":"Real","allowed":1,"personal":0}')
	for what: String in Apple.FROM_GAME_CENTER:
		side.hear('{"e":"%s","id":"G:2"}' % what)
	check(heard.size() == 1 + Apple.FROM_GAME_CENTER.size() and heard[0].id == "G:1" and heard[0].name == "Real", "all that Apple says arrives as it was said")
	side.free()
	for wrong: String in ["http://example.com", "example.com", "ftp://x", "http://127.0.0.1.example.com"]:
		check(not OurLink.is_address(wrong), "a key never goes to " + wrong)


## Home is where backup.gd keeps its link, with a game that has a home.
class Place extends Node:
	class Game extends RefCounted:
		var sim := Sim.new(Content.new(), 7)
	var game := Game.new()


func switched_on() -> void:
	ProjectSettings.set_setting(SETTING, server.address() + "/")
	var home := Place.new()
	var side := Apple.new()
	home.add_child(side)
	root.add_child(home)
	home.game.sim.start_new(1700000000.0)
	Friends.ensure(home.game.sim)
	home.game.sim.state.friends.name = Friends.offered()[0][0]
	var heard := []
	side.happened.connect(func(e: Dictionary) -> void: heard.append(e))
	Visits.switched_on = true
	check(not Friends.is_served(home.game.sim) and side.ours.who.call().is_empty(), "nobody is known to our server before they have been told of it")
	home.game.sim.state.friends.served = true
	check(side.works() and side.ask("start"), "with an address there are friends without Apple")
	await wait(func() -> bool: return not heard.is_empty(), "an answer to start")
	var key: String = home.game.sim.state.player_id.key
	check(heard[0].id == OurLink.seen(key) and heard[0].allowed and heard[0].personal, "somebody is who the server says: %s" % heard[0])
	check(heard[0].name == Friends.offered()[0][0], "by the name that anybody may see")
	check(not side.ask("invite", {"max": 4}), "Apple's own page has no counterpart")
	check(not side.ask("share", {"text": "x"}), "what only a phone can do, a computer still can't")
	heard.clear()
	side.hear('{"e":"signed_in","id":"G:1","name":"Real","allowed":1,"personal":0}')
	check(heard[0].id == OurLink.seen(key) and "Real" not in str(heard[0]) and is_same(heard[0].personal, false), "Game Center says only whether they may: %s" % heard[0])
	heard.clear()
	for what: String in Apple.FROM_GAME_CENTER:
		side.hear('{"e":"%s","id":"G:2"}' % what)
	check(heard.is_empty(), "a visit by way of Game Center is none")
	side.hear('{"e":"kept","key":"x"}')
	check(heard.size() == 1, "all else from the phone arrives")
	home.free()
	ProjectSettings.set_setting(SETTING, "")


## The iPhone's own side, which writes down what it is asked.
class Iphone extends Object:
	var asked := []

	func ask(what: String, _with: String) -> bool:
		asked.append(what)
		return true

	func take() -> String:
		return ""


## Apple shows a banner each time the game signs in to Game Center. So it does that seldom, and not each time it is opened.
func asks_apple_seldom() -> void:
	ProjectSettings.set_setting(SETTING, server.address() + "/")
	Apple.kept_at = "user://game_center_test_%d.json" % OS.get_process_id()
	Visits.switched_on = true
	var yes := '{"e":"signed_in","id":"G:1","name":"Real","allowed":1,"personal":1}'
	var phone := await _opened(false)
	check(phone.side.ask("start") and phone.asked().is_empty(), "before a yes to our server there is nothing to ask Apple")
	phone.home.free()
	phone = await _opened()
	check(phone.side.ask("start") and phone.asked() == ["start"], "the first time Apple is asked")
	phone.side.hear(yes)
	check(phone.heard.size() == 1 and phone.heard[0].personal, "and its yes arrives")
	phone.home.free()
	phone = await _opened()
	check(phone.side.ask("start"), "the game is opened again")
	await wait(func() -> bool: return not phone.heard.is_empty(), "an answer without Apple")
	check(phone.asked().is_empty() and phone.heard[0].e == "signed_in" and phone.heard[0].allowed and phone.heard[0].personal, "and Apple isn't asked: %s" % [phone.heard])
	check(not phone.side.ask("may_write") and phone.asked().is_empty(), "nor for writing on the same day")
	_kept_ago(2.0)
	check(phone.side.ask("may_write") and not phone.side.ask("may_write") and phone.asked() == ["start"], "after a day it is, once, by whoever is about to write")
	phone.side.hear(yes.replace('"personal":1', '"personal":0'))
	check(is_same(phone.heard[-1].personal, false) and not FileAccess.file_exists(Apple.kept_at), "a no arrives, and the old yes is gone")
	phone.home.free()
	for days: float in [8.0, -3.0]:
		_kept_ago(days)
		phone = await _opened()
		check(phone.side.ask("start") and phone.asked() == ["start"], "a yes of %d days ago is too old, or from a wrong clock" % days)
		phone.side.hear('{"e":"sign_in_failed","why":"x"}')
		check(not FileAccess.file_exists(Apple.kept_at), "and without an answer it is gone")
		phone.home.free()
	for broken: String in ["", "[]", '{"yes_utc":"x"}', "{"]:
		FileAccess.open(Apple.kept_at, FileAccess.WRITE).store_string(broken)
		phone = await _opened()
		check(phone.side.ask("start") and phone.asked() == ["start"], "a broken file is no yes")
		phone.home.free()
	DirAccess.remove_absolute(Apple.kept_at)
	Apple.kept_at = Apple.KEPT
	ProjectSettings.set_setting(SETTING, "")


func _kept_ago(days: float) -> void:
	FileAccess.open(Apple.kept_at, FileAccess.WRITE).store_string(JSON.stringify({"yes_utc": Time.get_unix_time_from_system() - days * 86400.0}))


class Opened extends RefCounted:
	var home := Place.new()
	var side := Apple.new()
	var iphone := Iphone.new()
	var heard := []

	func asked() -> Array:
		return iphone.asked.filter(func(what: String) -> bool: return what == "start")


func _opened(served := true) -> Opened:
	var it := Opened.new()
	it.side._link = it.iphone
	it.side._is_apple = true
	it.home.add_child(it.side)
	it.home.game.sim.start_new(1700000000.0)
	Friends.ensure(it.home.game.sim)
	it.home.game.sim.state.friends.name = Friends.offered()[0][0]
	it.home.game.sim.state.friends.served = served
	it.side.happened.connect(func(e: Dictionary) -> void: it.heard.append(e))
	root.add_child(it.home)
	await process_frame
	return it


## The server works these out for itself, so they can never change.
func names() -> void:
	var key := "0123456789abcdef".repeat(4)
	check(PlayerId.id_for(key) == ("player id " + key).sha256_text().left(32), "an ID is what it was")
	check(OurLink.seen(key) == ("friend " + ("player id " + key).sha256_text().left(32)).sha256_text().left(24), "and so is what others see")
	check(OurLink.note_name("home-ABC") == "note home-ABC".sha256_text().left(40) and OurLink.room_name("ABC") == "room ABC".sha256_text().left(40), "and so are the names of notes and rooms")


func find_each_other() -> void:
	var ann: Phone = phones.ann
	ann.door.open_home()
	await wait(func() -> bool: return server.people().size() == 1, "Ann waits in her room")
	OurLink.ahead += 5.0
	await frames(160 * 60)
	check(asked("/v1/live").size() == 1, "whoever waits alone for a minute keeps one line: %d" % asked("/v1/live").size())
	check(ann.told("match").is_empty() and ann.trouble.is_empty(), "and isn't told that somebody is there")
	phones.ben.door.visit(ann.door.code)
	await wait(func() -> bool: return ann.came == [id("ben")] and phones.ben.came == [id("ann")], "Ben is let in")
	check(ann.told("joined")[0].name == "Ben" and phones.ben.told("match").size() == 1, "they come as they do by way of Apple")
	phones.cat.door.visit(ann.door.code)
	await wait(func() -> bool: return id("cat") in ann.came and id("cat") in phones.ben.came and phones.cat.came.size() == 2, "and so is Cat, and the guests know each other")
	for one in server.asked:
		check(ann.door.code not in one.path and ann.door.code not in str(one.headers) and "Key " not in one.path, "the server hears no code: " + one.path)


func talk() -> void:
	phones.ann.door.send("", true, "to all \"quoted\" ünï")
	phones.ann.door.send(id("cat"), false, "to Cat")
	phones.ben.door.send(id("ann"), true, "to Ann")
	await wait(func() -> bool: return phones.cat.heard.size() == 2 and phones.ben.heard.size() == 1 and phones.ann.heard.size() == 1, "all of it arrives")
	check(phones.cat.heard == ["to all \"quoted\" ünï", "to Cat"] and phones.ben.heard == ["to all \"quoted\" ünï"] and phones.ann.heard == ["to Ann"], "whole, and only where it should")
	phones.ann.link.ask("send", {"to": "", "sure": true, "text": "x".repeat(100001)})
	await frames(5)
	check(phones.ann.told("failed").size() == 1, "what is too long isn't sent")
	var long := "{\"a\":\"ü\"}".repeat(10000)
	phones.ann.door.send(id("ben"), true, long)
	await wait(func() -> bool: return phones.ben.heard.size() == 2, "a long one arrives")
	check(phones.ben.heard[1] == long, "whole")
	clear()


## A home goes out in hundreds of pieces. The server hangs up on somebody who says too much at once.
func much_to_say() -> void:
	server.said.clear()
	for i in 400:
		phones.ann.door.send(id("ben"), true, "piece %d" % i)
		phones.ann.door.send(id("ben"), false, "here")
	var at_once: int = phones.ann.link._waiting.size()
	check(at_once >= 299 and at_once < 400, "no more at once than the server allows: %d wait" % at_once)
	await frames(20)
	check(server.said.size() <= 120, "%d were said at once" % server.said.size())
	for i in 12:
		OurLink.ahead += 1.0
		await frames(3)
	await wait(func() -> bool: return phones.ann.link._waiting.is_empty() and phones.ben.heard.has("piece 399"), "all pieces arrive")
	var pieces: Array = phones.ben.heard.filter(func(t: String) -> bool: return t.begins_with("piece"))
	check(pieces.size() == 400 and pieces[0] == "piece 0" and range(400).all(func(i: int) -> bool: return pieces[i] == "piece %d" % i), "each once and in order")
	check(phones.ben.heard.count("here") < 100, "where somebody stands isn't said later on: %d" % phones.ben.heard.count("here"))
	clear()


func breaks() -> void:
	var lines := asked("/v1/live").size()
	OurLink.ahead += OurLink.STEADY
	server.cut(id("ben"))
	await wait(func() -> bool: return id("ben") in phones.ann.went and phones.ben.went.size() == 2, "both sides hear that the line has gone")
	OurLink.ahead += OurLink.AGAIN
	await wait(func() -> bool: return id("ben") in phones.ann.came and phones.ben.came.has(id("ann")), "and it is back by itself")
	check(phones.ben.trouble.is_empty() and phones.ben.told("looking_failed").is_empty(), "with no word of trouble")
	check(asked("/v1/live").size() == lines + 1, "after one call: %d" % (asked("/v1/live").size() - lines))
	clear()
	OurLink.ahead += OurLink.PING + 1.0
	await frames(10)
	check(phones.ann.went.is_empty() and server.people().size() == 3, "a quiet line stays open")
	server.deaf = true
	OurLink.ahead += OurLink.PING + 1.0
	await frames(10)
	OurLink.ahead += OurLink.PONG + 1.0
	await wait(func() -> bool: return phones.ann.told("left").size() == 2, "a line that says nothing back is a broken one")
	server.deaf = false
	OurLink.ahead += OurLink.AGAIN
	await wait(func() -> bool: return phones.ann.came.size() >= 2 and not phones.ben.lost and not phones.cat.lost, "and all three are together again", 60 * 160)
	phones.cat.door.leave()
	await wait(func() -> bool: return id("cat") not in server.people(), "whoever goes is gone")
	clear()


## The same home on an iPad. The two must not push each other out for ever.
func on_two_phones() -> void:
	OurLink.ahead += OurLink.STEADY
	var pad := Phone.new(server.address(), phones.ben.link.who)
	root.add_child(pad)
	pad.door.visit(phones.ann.door.code)
	await wait(func() -> bool: return pad.came.has(id("ann")), "Ben goes on with the iPad")
	var lines := asked("/v1/live").size()
	await frames(160 * 30)
	check(asked("/v1/live").size() == lines and server.people().count(id("ben")) == 1, "and the iPhone leaves it the place")
	pad.door.leave()
	await wait(func() -> bool: return id("ben") not in server.people(), "the iPad is put away")
	pad.free()
	OurLink.ahead += OurLink.LEAVE_IT
	await wait(func() -> bool: return phones.ben.came.has(id("ann")), "then the iPhone takes it again", 60 * 160)
	phones.ben.door.leave()
	phones.ann.door.leave()
	await wait(func() -> bool: return server.people().is_empty(), "all have gone")
	clear()


## Cloudflare turns everything away for ten seconds when a house has called too often. A friend's home isn't gone then.
func too_many_calls() -> void:
	phones.ann.door.open_home()
	await wait(func() -> bool: return server.people() == [id("ann")], "Ann is at home")
	server.refuse = 429
	var lines := asked("/v1/live").size()
	phones.ben.door.visit(phones.ann.door.code)
	for i in 2:
		await wait(func() -> bool: return asked("/v1/live").size() == lines + i + 1 and phones.ben.link._line == null, "Ben's line is refused")
		await frames(100)
		check(asked("/v1/live").size() == lines + i + 1, "and he waits before he calls again")
		if i == 0:
			OurLink.ahead += OurLink.ASK_LATER
	check(phones.ben.trouble.is_empty() and phones.ben.told("looking_failed").is_empty(), "nobody says that the home can't be found")
	server.refuse = 0
	OurLink.ahead += OurLink.ASK_LATER
	await wait(func() -> bool: return phones.ben.came == [id("ann")], "and then he is let in")
	phones.ben.door.leave()
	phones.ann.door.leave()
	await wait(func() -> bool: return server.people().is_empty(), "both have gone")
	clear()


func no_answer() -> void:
	server.refuse = 503
	phones.ben.door.visit("ABCDEFGH")
	await wait_long(func() -> bool: return phones.ben.trouble == ["not_found"], "a server that is closed is told of")
	check(phones.ben.told("looking_failed")[0].domain == "ours", "as ours")
	phones.ann.door.open_home()
	await wait_long(func() -> bool: return phones.ann.trouble == ["unheard"], "and a host hears that nobody can find the home")
	server.refuse = 0
	await wait(func() -> bool: return server.people() == [id("ann")], "whose door looks again by itself", 60 * 160)
	phones.ann.door.leave()
	phones.ben.door.leave()
	await frames(400)
	clear()
	server.mute = true
	phones.ben.door.visit("ABCDEFGH")
	await frames(20)
	check(phones.ben.trouble.is_empty(), "a slow server gets its time")
	OurLink.ahead += OurLink.OPENS + 1.0
	await wait(func() -> bool: return phones.ben.trouble == ["not_found"], "and not more than that")
	server.mute = false
	phones.ben.door.leave()
	await frames(400)
	clear()


## Nothing a server says can close the game, and somebody who left hears no more.
func strangers() -> void:
	var link: OurLink = phones.cat.link
	for text: String in ["", "[]", "1", "nonsense", '{"e":1}', '{"e":"joined"}', '{"e":"joined","id":5}', '{"e":"joined","id":"x"}', '{"e":"heard","from":null,"text":1}',
			'{"e":"heard","from":"%s","text":"from somebody who never came"}' % id("ann"), '{"e":"left","id":"%s"}' % id("ann")]:
		link._hear(text)
	await frames(3)
	check(phones.cat.news.is_empty(), "nonsense is nothing: %s" % [phones.cat.news])
	link.who = func() -> Dictionary: return {}
	link.ask("start")
	link.ask("code", {"room": "x"})
	link.ask("visit", {"id": "x"})
	await frames(3)
	check(phones.cat.news.map(func(e: Dictionary) -> String: return e.e) == ["sign_in_failed", "looking_failed", "cloud_failed"], "with no home open every answer is no: %s" % [phones.cat.news])
	link.who = func() -> Dictionary: return {"key": "c".repeat(64), "name": "Cat"}
	clear()


func notes() -> void:
	var ann: Letters = phones.ann.letters
	var ben: Letters = phones.ben.letters
	check(await ann.write("home-ABC", "{\"ü\":1}") == {"done": true}, "a copy of a home is left")
	check(await ben.read("home-ABC") == {"found": true, "text": "{\"ü\":1}", "saved": 1700000000.0}, "and found")
	check(await ben.read("home-XYZ") == {"found": false, "text": "", "saved": 0.0}, "what isn't there isn't there")
	check(await ben.write("home-ABC", "mine") == {"taken": true}, "nobody writes over somebody else's")
	check((await ben.remove("home-ABC")).get("done") != true, "or takes it away")
	check(await ann.remove("home-ABC") == {"done": true} and await ann.remove("home-ABC") == {"done": true}, "whoever left it can, twice")
	check(server.notes.is_empty(), "then it is gone")
	ann.two_rows = true  # As it is with the game's own link, which these stand in for.
	ben.two_rows = true
	check(await ann.write("home-BCD", "gate") == {"done": true} and await ben.write("door-BCD-50", "x") == {"done": true} and await ben.write("copy-K", "y") == {"done": true}, "Ben leaves a note by Ann's door")
	check((await ann.remove("door-BCD-50")).get("done") != true and await ben.clear("door-BCD-50") == {"done": true} and await ben.write("door-BCD-50", "x") == {"done": true}, "which is his to take away, and not hers just like that")
	check(await ben.clear("home-BCD") == {"taken": true} and await ann.clear("copy-K") == {"taken": true} and server.notes.size() == 3, "nobody clears what isn't by their own door")
	check(await ann.clear("door-BCD-50") == {"done": true} and not server.notes.has(OurLink.note_name("door-BCD-50")), "whoever lives there can clear a place by her door")
	check(server.asked.filter(func(a: Dictionary) -> bool: return a.headers.has("door")).size() == 4, "and the server hears which door only then")
	check(await ann.remove("home-BCD") == {"done": true} and await ben.remove("copy-K") == {"done": true} and server.notes.is_empty(), "and all of it can be taken away again")
	ann.two_rows = false
	ben.two_rows = false
	check(await ann.write("invite-Q", "x") == {"done": true} and server.notes.values()[0].kind == "invite", "an invitation is marked as one")
	check(await ann.ring("bell-1", "to-ben", 7) == {"done": true} and server.bells.values()[0] == {"to": "to-ben", "n": 7.0}, "a bell rings")
	var long := "é".repeat(450000)
	check(await ann.write("copy-L", long) == {"done": true} and (await ben.read("copy-L")).get("text") == long, "the longest there is arrives whole")
	check(await ann.write("copy-L", long + "é") == {} and ann.trouble == 1, "a longer one is refused here")
	for one in server.asked:
		check("home-ABC" not in one.path and "copy-L" not in one.path, "the server hears no name: " + one.path)


func notes_fail() -> void:
	var ann: Letters = phones.ann.letters
	for code: int in [401, 413, 500, 503]:
		server.refuse = code
		check(await ann.read("home-ABC") == {} and not ann.silent, "%d is no answer" % code)
		check(await ann.write("home-ABC", "x") == {} and ann.trouble == 1, "%d wrote nothing" % code)
	server.refuse = 429
	var out := {}
	var read := func() -> void: out.merge(await ann.read("copy-L"))
	read.call()
	await frames(100)
	check(out.is_empty() and ann._asking.size() == 2, "somebody who asked too much hears nothing yet")
	server.refuse = 0
	OurLink.ahead += OurLink.ASK_LATER
	await wait(func() -> bool: return out.get("found") == true, "and is answered a moment later")
	server.refuse = 429
	phones.ann.news.clear()
	phones.ann.link.ask("visit", {"id": "copy-L"})
	for i in 5:
		await frames(100)
		OurLink.ahead += OurLink.ASK_LATER
	await wait(func() -> bool: return phones.ann.told("cloud_failed").size() == 1, "but not for ever")
	server.refuse = 302
	check(await ann.read("home-ABC") == {}, "nobody sends the key on to somewhere else")
	server.refuse = 0
	server.mute = true
	ann.patience = 0.5
	var strayed := []
	ann.strayed.connect(func(id_: String) -> void: strayed.append(id_))
	check(await ann.write("home-LATE", "x") == {} and ann.silent, "no answer at all is silence")
	server.mute = false
	await wait(func() -> bool: return strayed == ["home-LATE"], "what arrives after that has strayed")
	server.mute = true
	phones.ann.news.clear()
	phones.ann.link.ask("visit", {"id": "home-ABC"})
	await frames(5)
	OurLink.ahead += OurLink.NOTE_WAITS + 1.0
	await wait(func() -> bool: return phones.ann.told("cloud_failed").size() == 1, "and nothing is waited for for ever")
	server.mute = false


## A round of somebody with fifty friends is more than a hundred questions.
func one_at_a_time() -> void:
	var link: OurLink = phones.ann.link
	link.apart = OurLink.APART
	phones.ann.news.clear()
	server.asked.clear()
	var names_ := range(12).map(func(i: int) -> String: return "home-%d" % i)
	for each: String in names_:
		link.ask("visit", {"id": each})
	link.who = func() -> Dictionary: return {"key": "d".repeat(64), "name": "Ann"}
	await frames(20)
	check(server.asked.size() < 3, "they don't all go at once: %d" % server.asked.size())
	var before := OurLink._now()
	for i in 200:
		if phones.ann.told("visited").size() == 12:
			break
		OurLink.ahead += 0.05
		await frames(10)
	check(phones.ann.told("visited").map(func(e: Dictionary) -> String: return e.id) == names_, "all are answered, in order")
	check(OurLink._now() - before > 9 * OurLink.APART, "at no more than six a second: %.1f s" % (OurLink._now() - before))
	check(server.asked.all(func(a: Dictionary) -> bool: return a.headers.authorization == "Key " + KEYS.ann.repeat(64)), "for the home that asked, though another is open now")


# --- Helpers ------------------------------------------------------------------------------------------------------


func id(who: String) -> String:
	return OurLink.seen(KEYS[who].repeat(64))


func asked(path: String) -> Array:
	return server.asked.filter(func(a: Dictionary) -> bool: return a.path.begins_with(path))


func clear() -> void:
	for p: Phone in phones.values():
		for list: Array in [p.news, p.came, p.went, p.heard, p.trouble]:
			list.clear()


func frames(many: int) -> void:
	for i in many:
		await process_frame


## The line is a real one, so a frame may be over before anything has crossed it. Each waits a moment.
func wait(until: Callable, what: String, most := 4000) -> void:
	for i in most:
		if until.call():
			return
		OS.delay_usec(200)
		await process_frame
	check(false, what)


## For what takes several tries, with some seconds between them.
func wait_long(until: Callable, what: String) -> void:
	for i in 400:
		if until.call():
			return
		OurLink.ahead += 0.5
		for j in 80:
			await process_frame
		OS.delay_usec(500)
	check(false, what)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAILED: ", what)
