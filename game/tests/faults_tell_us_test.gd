extends "res://tests/faults.gd"
## Tell us, at the bottom of Settings: what somebody sees is all that goes, the picture is of the game without Settings over
## it, and what was written is never lost to a bad signal.
##   scripts/test.py faults_tell_us

const Page := preload("res://tests/pretend_page.gd")

var page: Node
var covered := []  ## Whether anything lay over the game when its picture was taken.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func _open(answer := "{}", code := 200) -> void:
	ProjectSettings.set_setting("shellbound/test_version", true)
	await open_home(Homes.full(main.content, GameClock.time()))
	main.hud.close()
	main.hud.hush()
	main.gauge.data.asked = true
	main.tell_us.typed = ""
	main.tell_us.with_picture = true
	main.tell_us.with_report = true
	covered.clear()
	main.tell_us.eye = func() -> Image:
		covered.append(main.hud.is_open())
		var big := Image.create_empty(1206, 2622, false, Image.FORMAT_RGBA8)
		big.fill(Color("3f8790"))
		return big
	if page:
		page.queue_free()
	page = Page.new(answer, code)
	root.add_child(page)
	ReportPost.notes_to = page.at("feedback")


## As a finger does it: the cog, then the button at the bottom of Settings.
func _to_page() -> void:
	await wait(1.0)  # A touch straight after a talk does nothing.
	main._tap(main.hud.cog.get_global_rect().get_center())
	await wait(0.5)
	await press("Tell us")
	await wait(0.5)


func _write(words: String) -> void:
	main.tell_us._field.text = words
	main.tell_us._field.text_changed.emit()


func _reads(what: String) -> bool:
	return main.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return what in l.text and l.is_visible_in_tree())


func _sends() -> void:
	await press("Send it")
	await until(func() -> bool: return _reads("Sent. Thank you!"), "it says thank you", 90.0)


func case_what_is_seen_is_all_that_goes() -> void:
	await _open()
	await _to_page()
	check(covered == [false], "one picture, from before Settings came up: %s" % [covered])
	_write("The lizard won't come out")
	await _sends()
	check(page.sent.size() == 1 and page.sent[0].begins_with("POST /feedback "), "one note went")
	check(not "Godot" in page.sent[0].left(600), "without the kind of phone in the headers")
	var body: Dictionary = page.body()
	var keys := body.keys()
	keys.sort()
	check(keys == ["id", "picture", "report", "words"], "these four and nothing else: %s" % [keys])
	check(body.words == "The lizard won't come out" and (body.id as String).length() == 32, "the words, and a number made for this note")
	var own: Variant = main.sim.state.get("player_id")
	for part: Variant in own.values() if own is Dictionary else [own]:
		check(not part is String or not part in page.sent[0], "never the player's own")
	check(body.report.split("\n").size() == main.gauge.report(true).split("\n").size() and body.report.begins_with("How Teacup Tide runs\n"), "the report they could read: %s" % body.report)
	var picture_ := Image.new()
	picture_.load_jpg_from_buffer(Marshalls.base64_to_raw(body.picture))
	check(picture_.get_size() == Vector2i(700, 1522), "the picture, made smaller: %s" % picture_.get_size())
	await press("Close")
	check(not main.hud.is_open() and main.tell_us.typed == "", "and the next one begins empty")
	await _to_page()
	_write("Another")
	await _sends()
	check(page.body().id != body.id, "under another number")
	main.hud.close()


## data/privacy.json names what is in the report. A new line in it needs new words there first.
func case_the_report_says_only_what_it_may() -> void:
	await _open()
	main.gauge.phone = {"model": "iPhone16,1", "system": "27.2", "battery": 0.5, "used": 800.0, "room": 900.0, "heat": 1}
	main.gauge.data.memory = [905.0, 1147.0, "long_sand"]
	main.gauge.data.battery_from = [0.6, 0.0]
	main.gauge.data.opening = [[["engine", 4200.0]]]
	main.gauge.data.closed = [{"place": "home", "after": "", "played": 60.0, "used": 0.0}]
	var report: String = main.gauge.report(true)
	for part: String in ["iPhone16,1, iOS 27.2", "Played ", "Heat: ", "Memory: ", "Closed by itself", "Battery: ", main.gauge.data.version, "Opened the first time in 4.2 seconds"]:
		check(part in report, "it says %s: %s" % [part, report])
	check(not main.crab_name() in report, "and nothing about the home")
	main.gauge.phone = {}


func case_left_out() -> void:
	await _open()
	await _to_page()
	await press("Send the picture")
	await press("Phone report")
	await press("Send it")
	check(_reads("Write something first") and page.asked == 0, "with nothing in it, it says what is missing")
	_write("Only words")
	await _sends()
	var keys: Array = page.body().keys()
	keys.sort()
	check(keys == ["id", "words"], "only the words: %s" % [keys])
	main.hud.close()


func case_read_and_come_back() -> void:
	await _open()
	await _to_page()
	_write("Half a thought")
	await press("Read it")
	await wait(0.5)
	check(_reads("How Teacup Tide runs"), "the report can be read first")
	await press("Back")
	await wait(0.5)
	check(main.tell_us._field.text == "Half a thought", "and what was begun is still there")
	main.tell_us._show_large()
	await wait(0.5)
	await press("Back")
	check(main.tell_us._field.text == "Half a thought", "after the large picture too")
	main.tell_us._field.grab_focus()
	await wait(0.3)
	check(button("Done") != null and button("Send it") == null, "over the keyboard there is only the field")
	main.hud._outside.call()
	await wait(0.3)
	check(main.hud.is_open() and button("Send it") != null, "a touch on the world puts the keyboard away first")
	await press("Close")
	await _to_page()
	check(main.tell_us._field.text == "Half a thought", "closed and opened again, it is kept")
	_write("x".repeat(5000))
	check(main.tell_us.typed.length() == TellUs.MOST, "nobody writes more than goes")
	main.hud.close()


func case_it_does_not_get_there() -> void:
	await _open("{}", 500)
	await _to_page()
	_write("Keep this")
	await press("Send it")
	await until(func() -> bool: return _reads("couldn't be sent"), "it says so", 90.0)
	var first: String = page.body().id
	page.code = 200
	await press("Try again")
	await until(func() -> bool: return _reads("Sent. Thank you!"), "trying again sends it", 90.0)
	check(page.body().id == first and page.body().words == "Keep this", "the same note under the same number, so it is kept once")
	main.hud.close()


func case_not_in_the_store_and_never_the_real_site() -> void:
	await _open()
	ReportPost.notes_to = ReportPost.NOTES
	await _to_page()
	_write("From a computer")
	await press("Send it")
	await until(func() -> bool: return button("Try again") != null, "only a phone writes to the real one", 90.0)
	check(page.asked == 0, "and nothing went anywhere")
	main.hud.close()
	ProjectSettings.set_setting("shellbound/test_version", false)
	main.tell_us.picture = null
	main.tell_us.look()
	main.open_settings()
	await wait(0.5)
	check(button("Tell us") == null and main.tell_us.picture == null, "the version in the store has no button and takes no picture")
	ProjectSettings.set_setting("shellbound/test_version", true)
	main.hud.close()
