extends "res://tests/faults.gd"
## Sending the report from Test this phone: one touch, a thank you, and a plain word with a way to try again whenever it
## doesn't get there. Nothing is lost, sent twice or left hanging.
##   scripts/test.py faults_report

const Page := preload("res://tests/pretend_page.gd")

var page: Node


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


## The page with the report, and a pretend site that answers with `code`, or never.
func _open(answer := "{}", code := 200) -> void:
	await open_home(Homes.full(main.content, GameClock.time()))
	main.hud.close()
	main.hud.hush()
	if page:
		page.queue_free()
	page = Page.new(answer, code)
	root.add_child(page)
	ReportPost.to = page.at("report")
	main.gauge.data.asked = true
	main.hud.open_choice("A stand-in for the page, which offers this only on an iPhone.", [["Send it", main.gauge.send], ["Close", main.hud.close]])


func _reads(what: String) -> bool:
	return main.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return what in l.text and l.is_visible_in_tree())


func case_one_touch_and_a_thank_you() -> void:
	await _open()
	await press("Send it")
	await until(func() -> bool: return _reads("Sent. Thank you!"), "it says thank you", 60.0)
	await picture("sent")
	check(page.sent.size() == 1 and page.sent[0].begins_with("POST /report "), "one report went: %s" % [page.sent])
	var body: Variant = page.body()
	check(body is Dictionary and body.keys() == ["report"] and body.report.get_slice("\n", 0) == "How Teacup Tide runs" and body.report.split("\n").size() == main.gauge.report().split("\n").size(), "the words on the page and nothing else: %s" % [body])
	check("User-Agent: TeacupTide" in page.sent[0] and page.sent[0].count("User-Agent") == 1 and not "Godot" in page.sent[0], "without the kind of phone in the headers")
	await press("Close")
	check(not main.hud.is_open(), "and one touch goes back to the game")


func case_it_does_not_get_there() -> void:
	await _open("{}", 400)
	for wrong: int in [400, 404, 429, 500, 302]:
		page.code = wrong
		var before: int = page.sent.size()
		main.gauge.send()
		await until(func() -> bool: return page.sent.size() > before and _reads("couldn't be sent"), "%d is not a thank you" % wrong, 60.0)
		await wait(0.5)
	page.code = 200
	await picture("not_sent")
	await press("Try again")
	await until(func() -> bool: return _reads("Sent. Thank you!"), "trying again sends it", 60.0)
	ReportPost.to = "http://127.0.0.1:9/report"
	main.gauge.send()
	await until(func() -> bool: return button("Try again") != null, "with no signal it says so", 60.0)
	main.hud.close()


func case_the_site_never_answers() -> void:
	await _open("")
	await press("Send it")
	await wait(2.0)
	check(_reads(ReportPost.SENDING), "it says that it is sending")
	await until(func() -> bool: return button("Try again") != null, "it gives up by itself", 120.0)


## Whoever closes the tray goes on playing and hears of it in a line.
func case_closed_while_it_goes() -> void:
	await _open("")
	await press("Send it")
	await until(func() -> bool: return page.sent.size() == 1, "it is on its way", 60.0)
	await press("Close")
	main.gauge.send()
	await wait(0.5)
	check(page.asked == 1, "pressed again, it doesn't go twice")
	page.queue_free()
	page = null
	await until(func() -> bool: return button("Try again") != null, "and the second tray gets the answer", 120.0)
	await _open("")
	await press("Send it")
	await until(func() -> bool: return page.sent.size() == 1, "on its way once more", 60.0)
	await press("Close")
	page.queue_free()
	page = null
	await until(func() -> bool: return "couldn't be sent" in main.hud.toast_text(), "whoever is playing again hears that it failed", 120.0)
	check(not main.hud.is_open(), "without a tray over the game")


func case_never_the_real_site_from_here() -> void:
	await _open()
	ReportPost.to = ReportPost.SITE
	await press("Send it")
	await until(func() -> bool: return button("Try again") != null, "only an iPhone writes to the real one", 60.0)
	check(page.asked == 0, "and nothing went anywhere")
	main.hud.close()
