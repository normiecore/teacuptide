extends "res://tests/radio_test.gd"
## Testers keep their friends when our own server comes. Ann and Ben are the friends in friends_1215.json, two homes with their
## iCloud as TestFlight build 20261227.1215 left them. Here both open them in this build, with Game Center, iCloud and our
## server between them, and still know each other, visit, give things, call and leave lines, without adding anybody again.
## At first only Ann has this build: Ben's phone knows no server, as his build doesn't.
##   scripts/test.py our_testers
## With OLD=FILE it writes what this build leaves in iCloud there, for a try with that build itself.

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
	near("ben").open_page()
	await press("ben", "Okay")
	await quiet("ben")
	check(Friends.is_served(phones.ben.sim), "until he says okay where his friends are")


func only_ann() -> void:
	ProjectSettings.set_setting(SETTING, "")
	var link: Apple = phones.ben.apple.link
	var ours := link.ours
	link.ours = null
	phones.ben.main.together.neighbours.letters.two_rows = false
	await round_of("ben")
	ProjectSettings.set_setting(SETTING, server.address())
	await round_of("ann")
	check(near("ben").copies.size() == 1 and near("ann").copies.size() == 1, "each can go to the other's home")
	near("ben").go(pal("ben"))
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben is at Ann's, in the copy", 60.0)
	await give()
	await wait(20.0)
	check(party("ann") == null and not away("ben").pal.is_empty(), "they aren't together while he has the older build")
	await go_home()
	ProjectSettings.set_setting(SETTING, "")
	await round_of("ben")
	ProjectSettings.set_setting(SETTING, server.address())
	var before := parcels()
	await round_of("ann")
	check(parcels() == before + 1, "and she finds what he left")
	link.ours = ours
	phones.ben.main.together.neighbours.letters.two_rows = true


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
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben can go to the copy in iCloud", 60.0)
	await go_home()


func back_again() -> void:
	server.refuse = 0
	await visit_live()


func nobody_lost() -> void:
	for who: String in ["ann", "ben"]:
		check(Visits.friends(phones[who].sim).size() == 1 and Visits.knocks(phones[who].sim).is_empty(), who + " has the same one friend still, and nobody had to knock")
	if OS.has_environment("OLD"):
		FileAccess.open(OS.get_environment("OLD"), FileAccess.WRITE).store_string(JSON.stringify({"shelf": shelf.records, "ann": from.ann, "ben": from.ben}))
