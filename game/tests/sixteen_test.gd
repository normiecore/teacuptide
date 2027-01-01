extends "res://tests/our_testers_test.gd"
## Friends are for 16 and over, by what the phone says (friends/sixteen.gd). Ann is a tester with a friend from before, on
## our own server, and her phone is asked only in this version. Everything between friends waits for a yes, and an answer that
## says under 16 stops visits and takes away what our server had.
##   scripts/test.py sixteen


## A phone that knows an age group, or doesn't.
class Aged extends Mixed.Real:
	var says := "none"
	var law := false  ## Whether every app has to ask where this phone is.
	var ages := []  ## Each time it was asked, and whether quietly.

	func ask(what: String, with := {}) -> bool:
		if what != "age":
			return super(what, with)
		ages.append(with.quiet)
		var event := {"e": "age", "says": says if law or not with.quiet else "skip", "quiet": with.quiet}
		get_tree().create_timer(0.3).timeout.connect(func() -> void: happened.emit(event))
		return true


func _initialize() -> void:
	Visits.switched_on = true
	Chat.switched_on = true
	Sixteen.needed = true
	Sixteen.path = "user://sixteen_test_%d.json" % OS.get_process_id()
	root.add_child(server)
	root.add_child(shelf)
	shelf.records = from.shelf
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	server.clock = shelf.clock
	ProjectSettings.set_setting(SETTING, server.address())
	await set_up(["ann"])
	await play([asked_quietly, told_of_it, no_answer, put_away_meanwhile, old_enough, kept, by_law, too_young, all_gone, another_home, still_shut, an_invitation, grown_up])
	ProjectSettings.set_setting(SETTING, "")
	Sixteen.keep(false)
	finish("Sixteen test")


func new_apple() -> Pretend:
	return Aged.new(shelf)


func aged() -> Aged:
	return phones.ann.apple


func sixteen() -> Sixteen:
	return phones.ann.main.together.sixteen


func mine() -> Array:
	return server.notes.values().filter(func(n: Dictionary) -> bool: return n.owner == PlayerId.id_for(key("ann")))


func asked_quietly() -> void:
	await until(func() -> bool: return not aged().ages.is_empty(), "the phone is asked as the game opens")
	check(aged().ages == [true], "once, and quietly: %s" % [aged().ages])
	await wait(1.0)
	check(not Sixteen.may() and sixteen().said == "", "where no law asks, that says nothing")


func told_of_it() -> void:
	await until(func() -> bool:
		phones.ann.main.travel.untouched = 5.0
		return button("ann", "Ask my phone") != null, "she is told", 60.0)
	check("your friends stay as they are" in read_page("ann") and button("ann", "Stop visits") != null, "and can stop instead")
	await fits("ann", "the page about 16")
	await picture("ann", "had")
	near("ann")._next = 0.0
	await wait(8.0)
	check(asked_by("ann") == 0 and not Friends.is_served(phones.ann.sim), "nothing goes to our server meanwhile")
	check(phones.ann.main.together.meeting._wanted() == [] and not phones.ann.main.together.radio.is_allowed(), "nobody is looked for, and nothing is written")


func no_answer() -> void:
	for says: String in ["unshared", "unclear", "store", "verify", "none", "old"]:
		aged().says = says
		await press("ann", "Ask my phone" if button("ann", "Ask my phone") else "Ask again")
		await until(func() -> bool: return Friends.say("age_" + says) in read_page("ann"), "the page says what to do after " + says)
		check((button("ann", "Ask again") == null) == (says == "old"), "and offers to ask again where that can help")
		await fits("ann", "the page after " + says)
		await picture("ann", says)
	check(not Sixteen.may() and near("ann").is_open() and asked_by("ann") == 0, "she keeps her friends, and they wait")
	await press("ann", "Close")


## Apple's own page can take a while, and the player may have gone on with something else.
func put_away_meanwhile() -> void:
	await friends_page("ann")
	aged().says = "unshared"
	await press("ann", "Ask my phone")
	phones.ann.main.hud.close()
	await wait(1.5)
	check(not phones.ann.main.hud.is_open(), "a late answer opens nothing")


func old_enough() -> void:
	await friends_page("ann")
	aged().says = "yes"
	await press("ann", "Ask my phone")
	await until(func() -> bool: return button("ann", "Okay") != null, "then comes the page about our server, as before")
	check(Sixteen.may() and not Friends.is_served(phones.ann.sim) and asked_by("ann") == 0, "which has an Okay of its own")
	await press("ann", "Okay")
	check(button("ann", "Add a friend") != null, "and then her friends")
	await press("ann", "Close")
	await until(func() -> bool: return not mine().is_empty() and not near("ann")._busy, "the round begins that waited", 120.0)
	check(not mine().is_empty() and Visits.friends(phones.ann.sim).size() == 1, "her home is there for the friend she had")


func kept() -> void:
	check(JSON.parse_string(FileAccess.get_file_as_string(Sixteen.path)) == {"old_enough": true}, "only the yes is kept")
	check("old_enough" not in JSON.stringify(phones.ann.sim.state), "and not in the home")
	check(server.asked.all(func(a: Dictionary) -> bool: return "old_enough" not in str(a.body) and "sixteen" not in str(a.body)), "nor with our server")
	Sixteen._may = null
	check(Sixteen.may(), "the next time the game opens it is still a yes")


## Where a law has every app ask, an answer that fails takes nothing away.
func by_law() -> void:
	aged().law = true
	aged().says = "none"
	sixteen()._quiet_in = 0.5
	await wait(2.0)
	check(aged().ages[-1] and Sixteen.may() and near("ann").is_open(), "no answer changes nothing")


func too_young() -> void:
	aged().says = "no"
	sixteen()._quiet_in = 0.5
	await until(func() -> bool: return not near("ann").is_open(), "visits stop")
	check(not Sixteen.may() and not FileAccess.file_exists(Sixteen.path), "the yes is gone")
	await until(func() -> bool:
		phones.ann.main.travel.untouched = 5.0
		return Friends.say("age_stopped") in read_page("ann"), "she is told", 60.0)
	await press("ann", "Close")


func all_gone() -> void:
	await until(func() -> bool: return mine().is_empty(), "our server keeps nothing of hers: %s" % [mine()], 90.0)
	await until(func() -> bool: return not near("ann")._busy and Visits.of(phones.ann.sim).gone.is_empty(), "and she knows it", 60.0)
	await wait(2.0)
	var before := server.asked.size()
	near("ann")._next = 0.0
	await wait(10.0)
	check(server.asked.size() == before, "and hears no more from her: %s" % [server.asked.slice(before).map(func(a: Dictionary) -> String: return a.how + " " + a.path)])


## A home from before friends came along has friends and a code of its own.
func another_home() -> void:
	Visits.of(phones.ann.sim).code = Visits.new_code()
	check(near("ann").is_open(), "as it would be there")
	await until(func() -> bool: return not near("ann").is_open(), "visits stop there too")
	await until(func() -> bool:
		phones.ann.main.travel.untouched = 5.0
		return Friends.say("age_stopped") in read_page("ann"), "she is told", 60.0)
	await press("ann", "Close")


func still_shut() -> void:
	await quiet("ann")
	await friends_page("ann")
	check(Friends.say("age_stopped") in read_page("ann"), "the page says why: " + read_page("ann"))
	await fits("ann", "the page under 16")
	await picture("ann", "no")
	await press("ann", "Ask again")
	await until(func() -> bool: return button("ann", "Ask again") != null, "the same answer")
	await press("ann", "Close")


func an_invitation() -> void:
	sixteen().said = ""
	open_by("ann", Visits.OPENS + Visits.new_code(Visits.INVITE_LONG))
	await until(func() -> bool: return button("ann", "Say yes") != null, "an invitation asks")
	await press("ann", "Say yes")
	check(Friends.say("age_ask") in read_page("ann"), "and the phone has to answer first")
	await fits("ann", "the page before any friends")
	await picture("ann", "ask")
	await press("ann", "Not now")


func grown_up() -> void:
	aged().says = "yes"
	await friends_page("ann")
	await press("ann", "Ask my phone")
	await until(func() -> bool: return button("ann", "Let friends visit") != null, "with a yes she begins as anybody does")
	await press("ann", "Not now")
