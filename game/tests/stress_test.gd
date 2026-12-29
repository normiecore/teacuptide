extends SceneTree
## The stress test, opened from Settings and played through with pretend phones that can take so much and no more: it has to
## find how much, give way when the phone warms up, keep what it found if the app closes, and never touch the home.
##   godot --headless --fixed-fps 160 --path game -s res://tests/stress_test.gd

const Page := preload("res://tests/pretend_page.gd")

var failures := PackedStringArray()
var page: Node
var phone: Pretend
var clock := 0  ## The pretend phone's, in millionths of a second.


## Takes so many squares or things at 60 frames a second, and less when it is warm.
class Pretend extends Node:
	signal happened(event: Dictionary)
	var says := {"e": "phone", "heat": 0, "saving": false, "battery": 0.9, "charging": false, "model": "iPhone16,1", "system": "20.1", "used": 400.0, "room": 1500.0}
	var takes := {"detail": 50, "things": 500, "garden": 40, "warm": 30}
	var shared := []

	func ask(what: String, with := {}) -> bool:
		if what == "share":
			shared.append(with.text)
		if what == "phone":
			happened.emit(says)
		return true


func _initialize() -> void:
	limits()
	await from_the_game()
	await finds()
	await stops()
	await closes()
	await weak()
	print("Stress test: %s" % ("fine" if failures.is_empty() else "%d problems" % failures.size()))
	for f in failures:
		print("FAILED ", f)
	quit(int(not failures.is_empty()))


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


## The climb alone, for every size of phone.
func limits() -> void:
	for takes: int in [0, 1, 2, 3, 10, 47, 333, 5000]:
		var c := Limits.Climb.new(1, 600)
		var turns := 0
		while not c.done and turns < 100:
			turns += 1
			c.tell(c.many <= takes)
		check(c.done and c.good <= takes and c.good >= mini(takes, 600) * 0.94 - 1.0, "a phone that takes %d is found to take %d" % [takes, c.good])
		check(turns < 40, "and that took %d turns" % turns)
	var lucky := Limits.Climb.new(1, 600)
	lucky.tell(false)
	lucky.tell(true)
	check(lucky.good == 0 and lucky.bad < 0, "one bad stretch alone is tried again")
	var s := Limits.Stretch.new()
	for i in 150:
		s.add(1.0 / 60.0)
	check(s.is_steady(), "60 is steady")
	for i in 10:
		s.add(1.0 / 30.0)
	check(not s.is_steady(), "one frame missed in sixteen is not")
	var half := Limits.Stretch.new()
	for i in 100:
		half.add(1.0 / 50.0)
	check(not half.is_steady(), "nor is 50")


## Everything kept on the phone but what the test itself keeps, and what counts how the game runs.
func kept() -> Dictionary:
	var out := {}
	for file in DirAccess.get_files_at("user://"):
		if file.get_file() not in ["stress_test.json", "how_it_runs.json"]:
			out[file] = FileAccess.get_md5("user://" + file)
	return out


func button(text: String) -> Button:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null


func press(text: String) -> void:
	var b := button(text)
	check(b != null, "there is a button that says \"%s\"" % text)
	if b:
		b.pressed.emit()
	await process_frame


func until(what: Callable, about: String, frames := 60000) -> void:
	for i in frames:
		if what.call():
			return
		await process_frame
	check(false, "never: " + about)


func from_the_game() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Findings.FILE))
	change_scene_to_file("res://main.tscn")
	await until(func() -> bool: return current_scene != null and current_scene.get("mode") != null and current_scene.mode != current_scene.Mode.LOADING, "the game opens")
	current_scene._on_settings("runs")
	await process_frame
	await press("Stress test")
	await until(func() -> bool: return current_scene != null and current_scene.get("plenty") != null, "the test opens")
	page = current_scene
	check(root.find_children("*", "Hud", true, false).is_empty(), "the game is closed while it is open")
	check(page.found.is_empty(), "nothing has been found yet")
	await until(func() -> bool: return page._built, "it gets ready")
	page.apple.queue_free()
	_give(page)


## The page gets a pretend phone and its clock.
func _give(to: Node) -> void:
	phone = Pretend.new()
	to.apple = phone
	to.add_child(phone)
	phone.happened.connect(to._on_apple)
	to.ticks = _tick
	to.work = 0
	phone.ask("phone")


func _tick() -> int:
	var most := 9999999
	if page and page.part != "":
		var heated: bool = page.part == "warm" and page._warmed > 60.0
		most = phone.takes[("warm" if heated else "garden") if page.part == "warm" else page.part]
		phone.says.heat = 1 if heated else 0
	clock += 16667 if page == null or page.many <= most else 33333
	return clock


func finds() -> void:
	var before := kept()
	check(not before.is_empty(), "there is a home to leave alone")
	page.warm_for = 200.0
	check(page._look.stage.mesh_lod_threshold == 1.0 and not page._look.is_processing(), "nothing makes the picture simpler by itself")
	phone.says.saving = true
	phone.ask("phone")
	await press("Start")
	check(page.part == "", "it doesn't begin in Low Power Mode")
	phone.says.saving = false
	phone.ask("phone")
	await press("Start")
	check(page.part == "detail", "it begins with plants")
	await until(func() -> bool: return page.part == "", "it runs to the end")
	var parts: Dictionary = page.found.data.parts
	for what: String in ["detail", "things", "garden"]:
		var most: int = phone.takes[what]
		check(int(parts[what].many) <= most and int(parts[what].many) >= most * 0.94 - 1.0, "%s: the phone takes %d and %d was found" % [what, most, parts[what].many])
	var last: Array = page.found.data.warm[-1]
	check(int(last[1]) <= 30 * 16 and int(last[1]) >= 26 * 16, "warm, it gives way to %d squares" % last[1])
	check(page.found.data.ended == "done", "it says it ran to the end")
	check(kept() == before, "nothing else on the phone has changed")
	var site := Page.new("")
	root.add_child(site)
	ReportPost.to = "http://127.0.0.1:9/report"
	await press("Send it")
	await until(func() -> bool: return button("Try again") != null, "with no signal it says so")
	ReportPost.to = site.at("report")
	site.answer = "{}"
	await press("Try again")
	await until(func() -> bool: return button("See the result") != null, "it is sent in one touch, with a thank you")
	check(site.body() is Dictionary and phone.shared.is_empty(), "to our page, without a share sheet")
	var went: String = site.body().report if site.body() is Dictionary else ""
	ReportPost.to = ReportPost.SITE
	site.queue_free()
	await press("See the result")
	if went != "":
		for part: String in ["iPhone16,1", "A whole garden: ", "After 3 minutes: ", "a little warm", "It ran to the end", "Battery: 90%"]:
			check(part in went, "it says \"%s\": %s" % [part, went])
	print(went)


func stops() -> void:
	await press("Run it again")
	await until(func() -> bool: return page.part == "things", "it gets to the second part")
	page.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var stretch: Limits.Stretch = page._stretch
	for i in 50:
		await process_frame
	check(page._stretch == stretch, "nothing is counted while the app is put away")
	page.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await until(func() -> bool: return page.many > 20, "it goes on")
	await press("Stop and see what it found")
	var says: String = page.found.report()
	check("stopped by hand" in says and "put away once" in says and "Plants in full detail" in says and "so far" in says, "what it had found is kept: %s" % says)
	await press("Run it again")
	phone.says.heat = 3
	page.ticks = func() -> int:
		clock += 16667
		return clock
	await until(func() -> bool: return page.part == "", "it stops when the phone is very hot", 2000)
	check("very hot" in page.found.report(), "and says so")
	phone.says.heat = 0
	page.ticks = _tick


## The phone closes the app in the middle. The next time it says at how much.
func closes() -> void:
	await press("Run it again")
	await until(func() -> bool: return page.part == "things", "it gets to the second part again")
	var next := Findings.new()
	next.read()
	check("closed by itself" in next.report(), "the next time it says so: %s" % next.report())
	await press("Stop and see what it found")


## A phone that can't even draw nothing at 60, and one whose every frame takes a second.
func weak() -> void:
	phone.takes = {"detail": -1, "things": -1, "garden": -1, "warm": -1}
	page.warm_for = 30.0
	await press("Run it again")
	await until(func() -> bool: return page.part == "", "it ends on a weak phone too")
	check("not steady even with nothing added" in page.found.report() and "never steady" in page.found.report(), "it says so: %s" % page.found.report())
	await press("Run it again")
	page.ticks = func() -> int:
		clock += 1000000
		return clock
	await until(func() -> bool: return page.part == "", "and on one that hardly moves", 3000)
	page.ticks = _tick
	await press("Back to the game")
	page = null
	await until(func() -> bool: return current_scene != null and current_scene.get("mode") != null and current_scene.mode != current_scene.Mode.LOADING, "the game opens again")
	check("Stress test" not in current_scene.gauge.report(), "nothing is told of a run that found nothing")
