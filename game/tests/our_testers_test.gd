extends "res://tests/radio_test.gd"
## Testers keep their friends when our own server comes. Ann and Ben are the friends in friends_1215.json, two homes with their
## iCloud as TestFlight build 20261227.1215 left them. Here both open them in this build and still know each other, visit, give
## things, call and leave lines by way of our server, without adding anybody again, and iCloud is cleared of what they left.
## At first only Ann says okay to it, and Ben is to her like somebody who still has that build.
##   scripts/test.py our_testers

const Mixed := preload("res://tests/our_mixed_test.gd")
const SETTING := "shellbound/friends_server"

var server := OurServer.new()
var from: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/friends_1215.json"))


func _initialize() -> void:
	Visits.switched_on = true
	Chat.switched_on = true
	root.add_child(server)
	root.add_child(shelf)
	shelf.records = from.shelf
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	server.clock = shelf.clock
	ProjectSettings.set_setting(SETTING, server.address())
	await set_up(["ann", "ben"])
	await play([still_friends, they_are_told, only_ann, both, turning_it_on, he_answers, over_to_hers, she_hangs_up, leaving, he_reads, server_away, back_again, nobody_lost])
	ProjectSettings.set_setting(SETTING, "")
	finish("Our testers test")


func home_for(who: String) -> Dictionary:
	return from[who].duplicate(true)


func new_apple() -> Pretend:
	return Mixed.Real.new(shelf)


## The crab keeps the name it had, and the home the ID it had.
func turn_on(who: String) -> void:
	await super(who)
	phones[who].apple.cloud.name = who
	var letters := near(who).letters  # As in our_mixed_test.gd.
	letters.two_rows = true
	letters.first_place = phones[who].apple.link.first_place()
	letters.had_icloud = phones[who].apple.link.had_icloud()


func shared() -> String:
	return phones.ann.apple.cloud.said


## Our server knows people by IDs of its own. There are only two here, so whoever is with one is the other.
func names_of(who: String) -> Array:
	return super(who).map(func(_id: String) -> String: return "ben" if who == "ann" else "ann")


func key(who: String) -> String:
	return phones[who].sim.state.player_id.key


## Requests to our server that say who they are from.
func asked_by(who: String) -> int:
	return server.asked.filter(func(a: Dictionary) -> bool: return a.headers.get("authorization", "") == "Key " + key(who)).size()


func see_each_other() -> bool:
	return party("ann") != null and party("ben") != null and names_of("ann").size() == 1 and names_of("ben").size() == 1


## Ben goes over while Ann is home, gives her something, and goes home.
func visit_live() -> void:
	await quiet("ann")
	await quiet("ben")
	await round_of("ben")
	await round_of("ann")
	var before := parcels()
	near("ben").go(pal("ben"))
	await until(see_each_other, "Ann and Ben see each other", 120.0)
	check(phones.ann.main.together.hosting() and phones.ben.main.mode == phones.ben.main.Mode.VISITING and away("ben").pal.is_empty(), "he is in her garden as it is now")
	await give()
	await until(func() -> bool: return parcels() == before + 1, "his present stands there", 40.0)
	await wait(6.0)
	check(see_each_other(), "and they stay together")
	await go_home()


func parcels() -> int:
	return phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel").size()


func give() -> void:
	phones.ben.sim.state.bag.gifts["ginger"] = 3
	await quiet("ben")
	await pull_out("ben", "gift", "ginger")
	await wait(1.0)


func go_home() -> void:
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME and party("ann") == null, "he goes home", 60.0)
	await quiet("ben")
	await quiet("ann")


func still_friends() -> void:
	for who: String in ["ann", "ben"]:
		var them := Visits.friends(phones[who].sim)
		check(them.size() == 1 and Visits.called(phones[who].sim, them[0]) == {"ann": "Pip", "ben": "Fern"}[who], who + " has the friend from before")
		check(them[0].code == from[{"ann": "ben", "ben": "ann"}[who]].friends.away.code and code(who) == from[who].friends.away.code, "under the same codes")
		check(not Friends.is_served(phones[who].sim), "and hasn't been asked yet")


## Nothing goes to our server before they have read of it. Putting the page away isn't okay: it is back
## on the page of friends.
func they_are_told() -> void:
	for who: String in ["ann", "ben"]:
		await until(func() -> bool:
			phones[who].main.travel.untouched = 5.0
			return button(who, "Stop visits") != null, who + " is told", 60.0)
		check("Your friends stay as they are" in read_page(who) and asked_by(who) == 0, "before anything of hers or his goes there")
	await fits("ann", "the page about our server")
	await picture("ann", "server_new")
	await press("ann", "Okay")
	await quiet("ben")
	await wait(8.0)
	check(button("ann", "Stop visits") == null and button("ben", "Stop visits") == null, "once")
	check(Friends.is_served(phones.ann.sim) and not Friends.is_served(phones.ben.sim) and asked_by("ben") == 0, "and nothing of Ben's goes there, who only put it away")


## Until Ben has said okay too, or while he has an older build, she can't go to him. He stays her friend, and what they send
## each other meanwhile arrives afterwards.
func only_ann() -> void:
	await round_of("ann")
	await round_of("ann")
	check(Visits.friends(phones.ann.sim).size() == 1 and near("ann").copies.is_empty(), "Ann still has Ben as a friend, and can't go to his home")
	near("ann").go(pal("ann"))
	await until(func() -> bool: return "update the game" in phones.ann.main.hud.toast_text(), "she reads why that may be: " + phones.ann.main.hud.toast_text(), 20.0)
	await quiet("ann")
	check(shelf.records.values().any(func(r: Dictionary) -> bool: return r.by == "ben") and Visits.of(phones.ben.sim).has("off_icloud") == false, "what Ben left in iCloud is still there")
	check(not shelf.records.values().any(func(r: Dictionary) -> bool: return r.by == "ann"), "and hers is gone")
	var before := parcels()
	phones.ben.sim.state.bag.seeds["taro"] = 1
	near("ben").send_parcel(pal("ben"), {"kind": "seed", "id": "taro"})
	await quiet("ben")
	near("ben")._next = 0.0
	await wait(5.0)
	check(asked_by("ben") == 0, "what Ben sends waits on his phone")
	near("ben").open_page()
	await press("ben", "Okay")
	await quiet("ben")
	check(Friends.is_served(phones.ben.sim), "until he says okay where his friends are")
	await until(func() -> bool: return not near("ben")._busy and near("ben")._next > 1.0 and Visits.of(phones.ben.sim).kept, "his home is kept at our server", 90.0)  # The first time he looks at his whole door.
	for i in 2:
		for who: String in ["ann", "ben"]:
			await round_of(who)
	await round_of("ann")
	check(near("ben").copies.size() == 1 and near("ann").copies.size() == 1, "each can go to the other's home again")
	check(parcels() == before + 1, "and she finds what he sent: %d" % (parcels() - before))


func both() -> void:
	await visit_live()
	check(asked_by("ann") > 0 and asked_by("ben") > 0 and server.said.size() > 10, "by way of our server")


func server_away() -> void:
	server.refuse = 503
	for line in server._lines.duplicate():
		server._end(line)
	near("ben").copies.clear()
	near("ben")._known.clear()
	await round_of("ben")
	near("ben").go(pal("ben"))
	await until(func() -> bool: return "can't reach our server" in phones.ben.main.hud.toast_text(), "Ben hears that our server is away", 60.0)
	await quiet("ben")


func back_again() -> void:
	server.refuse = 0
	await visit_live()


func nobody_lost() -> void:
	for who: String in ["ann", "ben"]:
		check(Visits.friends(phones[who].sim).size() == 1 and Visits.knocks(phones[who].sim).is_empty(), who + " has the same one friend still, and nobody had to knock")
		var left := shelf.records.keys().filter(func(id: String) -> bool: return shelf.records[id].by == who)
		check(left.is_empty() and Visits.of(phones[who].sim).icloud.is_empty(), "and nothing of theirs is left in iCloud: %s" % [left])
