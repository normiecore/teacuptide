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
var _look_in := 0.0
var _save_in := 30.0
var _skip := 30  ## Frames left out, after starting or coming back.
var _asking := 0.0
var _away := false  ## Put away, or under the phone's own pages. A game closed from there was closed by its player.
var _was := {}  ## How things stood in the last frame. See _notice.
var _steps := []  ## How long each part of opening took: [what, milliseconds].
var _hand_in := INF  ## Seconds until memory used only for opening is handed back to the phone.
var _lately := ""
var _lately_at := -99.0  ## In seconds of play.


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	add_child(_post)
	_apple = game.backup.apple
	if _apple:
		_apple.happened.connect(_on_apple)
		_apple.ask("phone")
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if kept is Dictionary and kept.get("version") == game.version_text() and kept.get("places") is Dictionary:
		data = kept
	else:
		data = {"version": game.version_text(), "places": {}, "heat": [0.0, 0.0, 0.0, 0.0], "played": 0.0, "asked": false, "less_sharp": 0.0}
	if data.get("open") is Dictionary:  # It was in front of the player and never put away, so it went by itself.
		data["closed"] = (data.get("closed", []) + [data.open]).slice(-CLOSED_KEPT)
	_mark("opening")
	save()


## Writes down that the game is in front of the player, and where. Whatever puts it away wipes this out again (_notification).
func _mark(place: String) -> void:
	data["open"] = {"place": place, "after": _lately if data.played - _lately_at < 10.0 else "", "played": data.played, "used": float(phone.get("used", 0.0))}


## A part of opening is done. The first also counts what came before the game's own code.
func opening(what: String) -> void:
	_steps.append([what, Time.get_ticks_msec() - _steps.reduce(func(sum: int, s: Array) -> int: return sum + int(s[1]), 0)])


## The first opening of a version is kept beside the newest, because it has more to do.
func opened() -> void:
	data["opening"] = [data.opening[0], _steps] if data.get("opening") is Array and data.opening.size() else [_steps]
	_hand_in = 4.0  # The loading picture has gone by then.
	save()


func _hand_back(when: String) -> void:
	if _apple and OS.has_feature("android"):  # What an iPhone counts as in use has not been looked at.
		_apple.ask("hand_back", {"when": when})


func _on_apple(event: Dictionary) -> void:
	if event.get("e") == "handed_back":
		data.get_or_add("handed", {})[str(event.get("when", ""))] = [float(event.get("from", 0.0)), float(event.get("to", 0.0))]
		_apple.ask("phone")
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
	_hand_in -= took
	if _hand_in <= 0.0:
		_hand_in = INF
		_hand_back("opening")
	if _skip > 0:  # Not the first frames, nor the gap while the phone was put away. However long any other pause is, it's the game's own.
		_skip -= 1
		return
	data.played += took
	_notice()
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
	_save_in -= took
	if _save_in <= 0.0:
		_save_in = 30.0
		if not _away:
			_mark(place)
		save()
	_perhaps_ask(took)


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
		if what == NOTIFICATION_APPLICATION_PAUSED:  # The less it holds, the longer the phone keeps it open.
			_hand_back("put away")
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_away = false
		_skip = 30
		_save_in = 0.0
	elif what == NOTIFICATION_OS_MEMORY_WARNING:
		_hand_back("asked for")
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
	if _sends():
		answers.append(["Send it", send])
	else:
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


## Whether the page has Send it. The privacy words for reports speak of iPhones only, and not of how long opening took.
func _sends() -> bool:
	return _apple != null and not OS.has_feature("android")


## `told` is for Tell us. Its privacy words in data/privacy.json name how long opening took and, on Android, the graphics chip
## and the size of the screen, and nothing else about the screen. Those for Test this phone don't name them.
func report(told := false) -> String:
	var lines: Array[String] = ["How %s runs" % GameName.text(), data.version]
	if not phone.is_empty():
		lines.append("%s, %s %s%s" % [phone.get("model", "iPhone"), "Android" if OS.has_feature("android") else "iOS", phone.get("system", "?"), ", Low Power Mode on" if phone.get("saving", false) else ""])
	elif OS.has_feature("android"):
		lines.append("%s, Android %s" % [OS.get_model_name(), OS.get_version()])
	if OS.has_feature("android"):  # Phones differ far more than iPhones do, and one that can't use Vulkan draws another way.
		var screen := DisplayServer.window_get_size()
		lines.append("%s, %d by %d dots" % [RenderingServer.get_video_adapter_name(), screen.x, screen.y] if told else "%s with %s, %d by %d dots, %d times a second" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), screen.x, screen.y, roundi(DisplayServer.screen_get_refresh_rate())])
	if game.look.full:
		lines.append("Always the full picture")
	lines.append("Played %s in this version" % _minutes(data.played))
	if told or not _sends():  # What is sent from Test this phone is what is on its page, so there it stands on neither.
		lines.append_array(_openings())
	lines.append("")
	lines.append("Frames a second (%s):" % ("30 was chosen" if game.look.wanted == 30 else "30 now, because 60 was too much" if game.look.is_halved() else "60 is the aim"))
	var some := false
	for id: String in data.places:
		var p: Array = data.places[id]
		if p[1] < 3.0:
			continue
		some = true
		lines.append("%s: %d, %s of frames slow, longest %d ms%s" % [PLACES.get(id, id), roundi(p[0] / p[1]), _share(p[2] / float(p[0])), roundi(p[3] * 1000.0), " after " + p[4] if p.size() > 4 and p[4] else ""])
	if not some:
		lines.append("Not counted yet. Play for a minute first.")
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
	var handed: Dictionary = data.get("handed", {})
	for when: String in handed:
		lines.append("Handed back %s: %d MB to %d MB" % [{"opening": "after opening", "put away": "when put away"}.get(when, "when asked"), roundi(handed[when][0]), roundi(handed[when][1])])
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


func _openings() -> Array[String]:
	var lines: Array[String] = []
	var openings: Array = data.get("opening", [])
	for i in openings.size():
		lines.append("%s %s seconds: %s" % ["Opened the first time in" if i == 0 else "The last time in", _seconds(openings[i].reduce(func(sum: float, s: Array) -> float: return sum + s[1], 0.0)),
			", ".join(openings[i].map(func(s: Array) -> String: return "%s %s" % [s[0], _seconds(s[1])]))])
	return lines


static func _seconds(ms: float) -> String:
	return "%.1f" % (ms / 1000.0)


static func _share(of: float) -> String:
	return "%s%%" % (str(roundi(of * 100.0)) if of >= 0.1 or of == 0.0 else "%.1f" % (of * 100.0))


static func _minutes(seconds: float) -> String:
	if seconds < 90.0:
		return "%d seconds" % roundi(seconds)
	return "%d minutes" % roundi(seconds / 60.0)
