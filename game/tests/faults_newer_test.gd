extends "res://tests/faults.gd"
## The words about a newer version: who hears of which, that they come at a calm moment and once a day, and that a phone
## with no signal, a slow one or a spoilt answer just goes on playing.
##   scripts/test.py faults_newer

const TEAM := '{"team": "20261230.915", "friends": ["20261224.1915", "20261228.30"], "store": "1.1.0"}'

var opened: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


## `page` answers what is asked of it with `answer`, or never when that is empty.
class Page extends Node:
	var server := TCPServer.new()
	var answer := ""
	var asked := 0
	var _callers: Array[StreamPeerTCP] = []

	func _init(says: String) -> void:
		answer = says
		server.listen(0, "127.0.0.1")

	func at() -> String:
		return "http://127.0.0.1:%d/newest.json" % server.get_local_port()

	func _process(_dt: float) -> void:
		if server.is_connection_available():
			_callers.append(server.take_connection())
			asked += 1
		for caller in _callers:
			caller.poll()
			if answer != "" and caller.get_status() == StreamPeerTCP.STATUS_CONNECTED and caller.get_available_bytes() > 0:
				caller.get_data(caller.get_available_bytes())
				caller.put_data(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [answer.to_utf8_buffer().size(), answer]).to_utf8_buffer())


func _fresh(build := "20261227.243", testing := true) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Newer.FILE))
	await open_home(Homes.full(main.content, GameClock.time()))
	main.hud.close()
	main.hud.hush()
	main.newer.found = ""
	main.newer.build = build
	main.newer.testing = testing
	opened.clear()
	main.newer.open_page = func(page: String) -> Error:
		opened.append(page)
		return OK


func _is_told(what: String) -> void:
	main.travel.untouched = 5.0
	await until(func() -> bool: return button("Update now") != null, what, 60.0)


func case_who_hears_of_what() -> void:
	var about: Dictionary = JSON.parse_string(TEAM)
	var wanted := [["20261227.243", true, "20261230.915"], ["20261230.915", true, ""], ["20261230.1118", true, ""], ["20261231.1", true, ""],
		["20261224.1915", true, "20261228.30"], ["20261228.30", true, ""], ["1.0.0", false, "1.1.0"], ["1.1.0", false, ""], ["1.10.0", false, ""], ["dev", true, ""]]
	for w: Array in wanted:
		check(Newer.newer_than(w[0], about, w[1]) == w[2], "%s hears of \"%s\", not \"%s\"" % [w[0], w[2], Newer.newer_than(w[0], about, w[1])])
	check(Newer.newer_than("20261227.243", {"team": "20261227.1118"}, true) == "20261227.1118", "a later time on the same day is newer")
	check(Newer.newer_than("1.0.0", {"team": "20261230.915", "store": ""}, false) == "", "before the store has one, its players hear nothing")


func case_it_is_said_and_leads_there() -> void:
	await _fresh()
	var page := Page.new(TEAM)
	root.add_child(page)
	main.newer.feed = page.at()
	main.newer.look()
	await _is_told("it says that there is a newer one")
	await picture("newer")
	await press("Update now")
	check(opened == [Newer.TESTFLIGHT[0]], "and goes to TestFlight: %s" % [opened])
	check(not main.hud.is_open(), "with nothing left open")
	main.newer.heard(TEAM)
	check(main.newer.found == "", "the same one isn't spoken of again that day")
	main.newer.heard(TEAM.replace("1230.915", "1231.915"))
	check(main.newer.found == "20261231.915", "but the next one is")
	main.newer.found = ""
	page.queue_free()


func case_carry_on_playing() -> void:
	await _fresh("1.0.0", false)
	main.newer.heard(TEAM)
	await _is_told("a player from the store hears of the store's")
	await press("Not now")
	check(not main.hud.is_open() and opened.is_empty(), "not now is enough")
	main.newer.found = "1.1.0"
	await _is_told("asked for again")
	main.newer.open_page = func(_page: String) -> Error: return ERR_CANT_OPEN
	await press("Update now")
	check("App Store" in main.hud.toast_text(), "if the phone won't go there, it says where: %s" % main.hud.toast_text())


func case_it_waits_for_a_calm_moment() -> void:
	await _fresh()
	main._on_settings("privacy")
	await wait(1.0)
	main.newer.heard(TEAM)
	main.travel.untouched = 5.0
	await wait(4.0)
	check(button("Update now") == null and main.newer.found != "", "nothing comes over an open page")
	await open_home()  # The very first scene.
	main.newer.found = "20261230.915"
	main.travel.untouched = 5.0
	await wait(6.0)
	check(button("Update now") == null, "or into the first scene")
	main.newer.found = ""


func case_no_answer_or_a_bad_one() -> void:
	await _fresh()
	for bad: String in ["", "<html>", "[]", "{}", "null", '{"team": 5, "friends": 3, "store": {}}', '{"team": "soon"}', '{"team": "99999999"}', '{"team": "1.2.3.4", "friends": [null]}']:
		main.newer.heard(bad)
		check(main.newer.found == "", "\"%s\" means nothing newer" % bad)
	main.newer.feed = "http://127.0.0.1:9/newest.json"
	main.newer.look()
	await until(func() -> bool: return main.newer._ask == null, "with no signal it gives up", 60.0)
	var page := Page.new("")
	root.add_child(page)
	main.newer.feed = page.at()
	main.newer.look()
	await wait(2.0)
	check(main.mode == main.Mode.HOME and not main.hud.is_open(), "while it waits the game goes on")
	await until(func() -> bool: return main.newer._ask == null, "with no answer it gives up as well", 60.0)
	check(page.asked > 0 and main.newer.found == "", "and nothing is said")
	page.queue_free()
