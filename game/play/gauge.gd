class_name Gauge
extends Node
## Keeps count of how smoothly the game runs, place by place, and how hot the phone says it is, so that a tester can send
## it to us in one touch. Everything stays on the phone until they do. It also passes on what the phone knows about its
## owner's wishes: larger text, less movement, and whether something else, such as the news, is playing.

const FILE := "user://how_it_runs.json"
const HEAT := ["normal", "a little warm", "hot", "very hot"]
const SLOW := 0.025  ## A frame longer than this is seen as a stutter at 60 a second. At 30 it is twice as long.
const ASK_AFTER := 720.0  ## Seconds of play before a tester is asked, once for each version.
const CLOSED_KEPT := 5  ## How many times of closing by itself are remembered.
const TIRED_TWICE := 2  ## After so many openings in which the phone couldn't do 60, the next begin at 30. Once may have been a bad start.
const WORST := 6  ## How many of the worst seconds are kept.
const JUST := 0.6  ## Seconds for which something that has happened may be the cause of a pause.
const MOVES := {"HOME": "coming home", "PROW": "sitting down between the eyes", "LOOKING": "looking at the whole crab", "SHORE": "stepping ashore", "MOVING": "leaving", "PASTIME": "beginning a pastime"}
static var PLACES := Places.with("gauge", {"home": "At home", "seat": "Between the eyes", "crab": "The whole crab", "book": "Crab book", "long_sand": "Long Sand", "river_mouth": "River Mouth",
	"green_pool": "Green Pool", "dunes": "Dunes", "middle": "The Middle", "burrows": "The Burrows", "washing_cove": "Washing Cove", "iceberg": "Near an iceberg", "grass_shoulder": "Grass Shoulder", "sounding_caves": "Sounding Caves"})

var game: Node
var phone := {}  ## What the phone last said about itself: heat, saving, battery, charging, model, system, other_sound, less_motion, text, used, room.
var data := {}
var ticks: Callable = Time.get_ticks_usec  ## A test counts frames instead.
var _apple: Node
var _post := ReportPost.new()
var _waiting: Control  ## The tray that says a report is on its way.
var _before := 0
var _steps := []  ## The opening so far: what was done, and in how many milliseconds.
var _step_at := 0
var _chip := 0.0  ## Milliseconds the last pictures cost the graphics chip, and the game's own work and handing it over.
var _own := 0.0
var _work_from := 0
var _took := 0.0  ## The last frame's seconds.
var _taught := -1
var _told_tired := false
var _second := {}  ## What this second was like so far. See _by_the_second.
var _look_in := 0.0
var _save_in := 30.0
var _skip := 30  ## Frames left out, after starting or coming back.
var _asking := 0.0
var _away := false  ## Put away, or under the phone's own pages. A game closed from there was closed by its player.
var _was := {}  ## How things stood in the last frame. See _notice.
var _lately := ""
var _lately_at := -99.0  ## In seconds of play.


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	add_child(_post)
	(Engine.get_main_loop() as SceneTree).process_frame.connect(func() -> void: _work_from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(_on_worked)
	_apple = game.backup.apple
	if _apple:
		_apple.happened.connect(_on_apple)
		_apple.ask("phone")
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if kept is Dictionary and kept.get("version") == game.version_text() and kept.get("places") is Dictionary:
		data = kept
	else:
		data = {"version": game.version_text(), "places": {}, "heat": [0.0, 0.0, 0.0, 0.0], "played": 0.0, "asked": false, "less_sharp": 0.0}
	if int(data.get("tired", 0)) >= TIRED_TWICE:  # Forgotten with each new version, which may be lighter.
		game.look.start_tired()
		_told_tired = true
	if data.get("open") is Dictionary:  # It was in front of the player and never put away, so it went by itself.
		data["closed"] = (data.get("closed", []) + [data.open]).slice(-CLOSED_KEPT)
	_mark("opening")
	save()


## Writes down that the game is in front of the player, and where. Whatever puts it away wipes this out again (_notification).
func _mark(place: String) -> void:
	data["open"] = {"place": place, "after": _lately if data.played - _lately_at < 10.0 else "", "played": data.played, "used": float(phone.get("used", 0.0))}


func _on_apple(event: Dictionary) -> void:
	if event.get("e") != "phone":
		return
	var first := phone.is_empty()
	phone = event
	game.look.set_heat(clampi(int(event.get("heat", 0)), 0, 3))
	game.look.set_saving(event.get("saving", false))
	_weigh()
	game.sound.others = event.get("other_sound", false)
	if first:
		data["battery_from"] = [event.get("battery", -1.0), data.played]
	if first or game.wishes_changed():
		game.apply_wishes()


## The most memory in use so far, in MB, with how much the phone would still have given then, and where that was.
func _weigh() -> void:
	var used := float(phone.get("used", 0.0))
	if used > float(data.get("memory", [0.0])[0]):
		data["memory"] = [used, float(phone.get("room", 0.0)), _here()]


## Where the time is being counted, or "" while moving between places.
func _here() -> String:
	if game.crabs.book and is_instance_valid(game.crabs.book):
		return "book"
	match game.mode:
		game.Mode.HOME: return "iceberg" if Berg.is_near(game.sim) else "home"
		game.Mode.PROW: return "seat"
		game.Mode.LOOKING: return "crab"
		game.Mode.SHORE: return game.ashore.part().place
	return ""


func _process(_dt: float) -> void:
	var now: int = ticks.call()
	var took := (now - _before) / 1000000.0
	_before = now
	if game.mode == game.Mode.LOADING:
		_skip = 30
		return
	_look_in -= took
	if _look_in <= 0.0:
		_look_in = 10.0
		if _apple:
			_apple.ask("phone")
	if _skip > 0:  # Not the first frames, nor the gap while the phone was put away. However long any other pause is, it's the game's own.
		_skip -= 1
		return
	data.played += took
	_notice()
	if game.look.is_tired() and not _told_tired:
		_told_tired = true
		data["tired"] = int(data.get("tired", 0)) + 1
	data.heat[clampi(int(phone.get("heat", 0)), 0, 3)] += took
	if game.look.sharpness() < Look.SHARPNESS[0]:
		data.less_sharp += took
	var place := _here()
	if place != "":
		var p: Array = data.places.get_or_add(place, [0, 0.0, 0, 0.0, ""])  # Frames, seconds, slow frames, the longest, and what had just happened then.
		p[0] += 1
		p[1] += took
		p[2] += int(took > (SLOW * 2.0 if game.look.is_halved() else SLOW))
		if took > p[3]:
			p[3] = took
			p.resize(5)
			p[4] = _lately if data.played - _lately_at < JUST + took else ""
		if game.look.full:  # Only in a trial of what a phone can do. The privacy words for reports don't speak of these.
			_share_out(place)
			_by_the_second(place, took)
	_save_in -= took
	if _save_in <= 0.0:
		_save_in = 30.0
		if not _away:
			_mark(place)
		save()
	_perhaps_ask(took)


## One more step of the opening is done.
func step(what: String) -> void:
	var now := Time.get_ticks_msec()
	_steps.append([what, now - _step_at])  # The first counts from when the engine began.
	_step_at = now


## The first opening of a version does more than the later ones, so both are kept.
func opened() -> void:
	data["opened"] = _steps
	if not data.has("opened_first"):
		data["opened_first"] = _steps
	_steps = []
	save()


## Just before each picture is handed over: how long the game's own work for it took.
func _on_worked() -> void:
	_own = (Time.get_ticks_usec() - _work_from) / 1000.0


## What a picture costs the graphics chip, and what it costs the rest of the phone. The slower of the two sets the pace.
func _share_out(place: String) -> void:
	var stage: RID = game.look.stage.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(stage, true)
	_chip = RenderingServer.viewport_get_measured_render_time_gpu(stage)
	var own := _own + RenderingServer.viewport_get_measured_render_time_cpu(stage) + RenderingServer.get_frame_setup_time_cpu()
	var w: Array = data.get_or_add("work", {}).get_or_add(place, [0, 0.0, 0.0, 0])  # Frames, both in milliseconds, uneven frames.
	w[0] += 1
	w[1] += _chip
	w[2] += own
	_second["chip"] = _second.get("chip", 0.0) + _chip
	_second["own"] = _second.get("own", 0.0) + own


## Keeps the worst seconds, each with what it was made of, so that a dip can be told from a single long pause. A frame is
## uneven when it stays much longer or shorter than the one before, which looks like a jerk at any rate.
func _by_the_second(place: String, took: float) -> void:
	if _took > 0.0 and absf(took - _took) > 0.006:
		data.work[place][3] += 1
	_took = took
	if _second.get("place", place) != place:
		_second = {}
		return
	_second["place"] = place
	_second["frames"] = _second.get("frames", 0) + 1
	_second["took"] = _second.get("took", 0.0) + took
	_second["longest"] = maxf(_second.get("longest", 0.0), took)
	_second["new"] = _second.get("new", 0) + _drawn_first()
	if _second.took < 1.0:
		return
	var rate: float = _second.frames / _second.took
	var worst: Array = data.get_or_add("worst", [])
	var why := _lately if data.played - _lately_at < 1.0 + JUST else ""
	var one := [rate, place, why, _second.longest, _second.chip / _second.frames, _second.own / _second.frames, _second.new, data.played, int(phone.get("heat", 0))]
	_second = {}
	if rate > (30.0 if game.look.is_halved() else 60.0) * 0.85:
		return
	for i in worst.size():  # One of each kind, so that one bad spot doesn't push out the others.
		if worst[i][1] == place and worst[i][2] == why:
			if rate < worst[i][0]:
				worst[i] = one
			one = []
			break
	if not one.is_empty():
		worst.append(one)
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	worst.resize(mini(worst.size(), WORST))


## How many ways of drawing the graphics chip had to be taught since the last frame.
func _drawn_first() -> int:
	var all := 0
	for each: int in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		all += int(Performance.get_monitor(each))
	var more := all - _taught if _taught >= 0 else 0
	_taught = all
	return more


## What has changed since the last frame, in words for the tester's page, so that a long pause can be traced to its cause.
func _notice() -> void:
	var now := {
		"mode": game.mode,
		"page": game.hud.is_covered(),
		"sheet": game.hud.is_open(),
		"satchel": game.hud.cloth.open,
		"passing": game.wildlife.going_by.id,
		"light": game.light_now(),
		"walking": game.sim.is_walking(),
		"saving": game.save_file.is_writing(),
	}
	for what: String in now:
		if _was.is_empty() or _was[what] == now[what]:
			continue
		var words := ""
		match what:
			"mode": words = MOVES.get(game.Mode.find_key(game.mode), "")
			"page": words = "opening a page" if now.page else "closing a page"
			"sheet": words = "opening a note" if now.sheet else "closing a note"
			"satchel": words = "opening the satchel" if now.satchel else "closing the satchel"
			"passing": words = "an animal passing by" if now.passing != "" else ""
			"light": words = "the light changing"
			"walking": words = "the crab setting off" if now.walking else "the crab arriving"
			"saving": words = "saving" if now.saving else ""
		if words != "":
			_lately = words
			_lately_at = data.played
			if what == "mode":
				_save_in = 0.0  # If the game goes by itself now, this is what it was doing.
			break  # The first in the list is what the others came from.
	_was = now


func save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func _notification(what: int) -> void:
	if data.is_empty():
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE]:
		_skip = 30
		_away = true
		data.erase("open")
		save()
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_away = false
		_skip = 30
		_save_in = 0.0
	elif what == NOTIFICATION_OS_MEMORY_WARNING:
		data["low"] = int(data.get("low", 0)) + 1
		save()


## Once for each test version, at a quiet moment at home.
func _perhaps_ask(dt: float) -> void:
	if data.asked or data.played < ASK_AFTER or _apple == null or OS.has_feature("android") or not ProjectSettings.get_setting("shellbound/test_version", false):
		return
	var calm: bool = game.mode == game.Mode.HOME and not game.hud.is_open() and not game.hud.cloth.open and game.hud.toast_text() == "" \
			and not game.hands.busy() and not game.chores.busy() and not game.crabs.busy() and not game.postcards.is_open() and game.travel.untouched > 4.0 and game.travel.untouched < 40.0
	_asking = _asking + dt if calm else 0.0
	if _asking < 1.5:
		return
	data.asked = true
	save()
	game.hud.open_choice("Would you send us how smoothly %s runs on your phone? It's only numbers, and you see them first." % GameName.text(),
		[["Show me", open_page.bind(game.hud.close)], ["No thanks", game.hud.close]])


# --- The page and the message ---------------------------------------------------------------------------------------


func open_page(back: Callable) -> void:
	var answers := []
	if _apple and not OS.has_feature("android"):  # The privacy words for reports speak of iPhones only.
		answers.append(["Send it", send])
	else:
		if _apple:
			answers.append(["Share it", func() -> void: _apple.ask("share", {"text": report()})])
		answers.append(["Copy it", func() -> void:
			DisplayServer.clipboard_set(report())
			game.hud.close()
			game.hud.say("Copied. Paste it into a message.", 4.0)])
	answers.append(["Stress test", open_stress])
	answers.append(["Close" if back == game.hud.close else "Back", back])
	game.hud.open_note(report(), answers)


## A scene of its own, so the home is saved and closed first. It comes back to the game by itself.
func open_stress() -> void:
	game.save()
	game.get_tree().change_scene_to_file("res://stress/stress_page.tscn")


func send() -> void:
	save()
	game.hud.open_choice(ReportPost.SENDING, [["Close", game.hud.close]])
	_waiting = game.hud._sheet
	_post.send(report(), _on_sent)


func _on_sent(arrived: bool) -> void:
	if not is_instance_valid(_waiting) or game.hud._sheet != _waiting:  # They have gone back to playing.
		game.hud.say(ReportPost.thanks() if arrived else "Your report couldn't be sent. It is still under Test this phone.", 5.0)
	elif arrived:
		game.hud.open_choice(ReportPost.thanks(), [["Close", game.hud.close]])
	else:
		game.hud.open_choice(ReportPost.NOT_SENT, [["Try again", send], ["Close", game.hud.close]])


func report() -> String:
	var lines: Array[String] = ["How %s runs" % GameName.text(), data.version]
	if not phone.is_empty():
		lines.append("%s, %s %s%s" % [phone.get("model", "iPhone"), "Android" if OS.has_feature("android") else "iOS", phone.get("system", "?"), ", Low Power Mode on" if phone.get("saving", false) else ""])
	elif OS.has_feature("android"):
		lines.append("%s, Android %s" % [OS.get_model_name(), OS.get_version()])
	if OS.has_feature("android"):  # Phones differ far more than iPhones do, and one that can't use Vulkan draws another way.
		var screen := DisplayServer.window_get_size()
		lines.append("%s with %s, %d by %d dots, %d times a second" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), screen.x, screen.y, roundi(DisplayServer.screen_get_refresh_rate())])
	if game.look.full:
		lines.append("Always the full picture")
	lines.append("Played %s in this version" % _minutes(data.played))
	lines.append("")
	lines.append("Frames a second (%s):" % ("30 was chosen" if game.look.wanted == 30 else "30 now, because 60 was too much" if game.look.is_halved() else "60 is the aim"))
	var some := false
	for id: String in data.places:
		var p: Array = data.places[id]
		if p[1] < 3.0:
			continue
		some = true
		lines.append("%s: %d, %s of frames slow, longest %d ms%s" % [PLACES.get(id, id), roundi(p[0] / p[1]), _share(p[2] / float(p[0])), roundi(p[3] * 1000.0), " after " + p[4] if p.size() > 4 and p[4] else ""])
	for id: String in data.get("work", {}):
		var w: Array = data.work[id]
		if w[0] > 100:
			lines.append("%s, each picture: graphics %.1f ms, the rest %.1f ms, %s uneven" % [PLACES.get(id, id), w[1] / w[0], w[2] / w[0], _share(w[3] / float(w[0]))])
	if not some:
		lines.append("Not counted yet. Play for a minute first.")
	if data.get("worst", []):
		lines.append("")
		lines.append("The worst seconds:")
	for one: Array in data.get("worst", []):
		lines.append("%d a second, %s%s, %s in: longest %d ms, graphics %.1f, the rest %.1f, %d drawn for the first time%s" % [roundi(one[0]), PLACES.get(one[1], one[1]), " after " + one[2] if one[2] else "", _minutes(one[7]), roundi(one[3] * 1000.0), one[4], one[5], one[6], ", " + HEAT[clampi(int(one[8]), 0, 3)] if one[8] else ""])
	for pair: Array in [["opened_first", "First opening"], ["opened", "Last opening"]]:
		var steps: Array = data.get(pair[0], [])
		if steps and game.look.full:
			lines.append("%s: %.1f s (%s)" % [pair[1], steps.reduce(func(sum: float, s: Array) -> float: return sum + s[1], 0.0) / 1000.0, ", ".join(steps.map(func(s: Array) -> String: return "%s %.1f" % [s[0], s[1] / 1000.0]))])
	lines.append("")
	if phone.is_empty():
		lines.append("Heat: this phone doesn't say")
	else:
		var heat: Array[String] = []
		for i in 4:
			if data.heat[i] >= 1.0:
				heat.append("%s for %s" % [HEAT[i], _minutes(data.heat[i])])
		lines.append("Heat: now %s%s" % [HEAT[clampi(int(phone.get("heat", 0)), 0, 3)], ". So far " + ", ".join(heat) if not heat.is_empty() else ""])
		var from: Array = data.get("battery_from", [-1.0, 0.0])
		if float(phone.get("battery", -1.0)) >= 0.0 and float(from[0]) >= 0.0:
			lines.append("Battery: %d%% to %d%% over %s%s" % [roundi(float(from[0]) * 100.0), roundi(float(phone.battery) * 100.0), _minutes(data.played - float(from[1])), ", charging" if phone.get("charging", false) else ""])
	var most: Array = data.get("memory", [])
	if most.size() == 3 and float(most[0]) > 0.0:
		lines.append("Memory: %d MB now, %d MB at most%s, with %d MB to spare" % [roundi(float(phone.get("used", 0.0))), roundi(float(most[0])), _where(most[2]), roundi(float(most[1]))])
	if data.get("low", 0) > 0:
		lines.append("The phone asked for memory back: %d times" % data.low)
	for one: Dictionary in data.get("closed", []):
		lines.append("Closed by itself%s%s, %s in%s" % [_where(one.place), " after " + one.after if one.after else "", _minutes(one.played), ", with %d MB in use" % roundi(one.used) if one.used > 0.0 else ""])
	lines.append("Drawn at %s of full sharpness%s" % [_share(game.look.sharpness() / Look.SHARPNESS[0]), ", less for %s" % _minutes(data.less_sharp) if data.less_sharp >= 1.0 else ""])
	var stress := Findings.new()
	stress.read()
	if stress.in_short():
		lines.append(stress.in_short())
	return "\n".join(lines)


static func _where(place: String) -> String:
	return " while opening" if place == "opening" else " (%s)" % PLACES.get(place, "between places")


static func _share(of: float) -> String:
	return "%s%%" % (str(roundi(of * 100.0)) if of >= 0.1 or of == 0.0 else "%.1f" % (of * 100.0))


static func _minutes(seconds: float) -> String:
	if seconds < 90.0:
		return "%d seconds" % roundi(seconds)
	return "%d minutes" % roundi(seconds / 60.0)
