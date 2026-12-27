class_name Newer
extends Node
## Says that a newer version can be installed, once the home has opened, with a button that goes to where it is: TestFlight
## for a test version, the App Store for the store's. An iPhone doesn't let a game update itself.
##
## teacuptide.com passes it on. scripts/newest.py writes the small file it reads, only once Apple says that people can install the version. Nothing waits
## for the answer: without one, or with one that makes no sense, nothing is said. Nothing about the player is sent, and
## the privacy page (data/privacy.json) says that the file is read.

const FEED := "https://teacuptide.com/newest.json"
const HEADERS := ["User-Agent: TeacupTide"]  ## Instead of Godot's own, which names the kind of phone.
const TESTFLIGHT := ["itms-beta://beta.itunes.apple.com/v1/app/6850653687", "https://beta.itunes.apple.com/v1/app/6850653687"]  ## The second if the phone won't have the first.
const STORE := ["https://apps.apple.com/app/id6850653687"]
const FILE := "user://newer.json"
const PATIENCE := 10.0  ## Seconds before it stops waiting for the file.
const LONGEST := 8192  ## Bytes of it that are read.
const AGAIN := 86400.0  ## Seconds before the same version is spoken of again.
const LOOK_AGAIN := 21600.0  ## A game left open for days is only brought back, so it looks then too, this many seconds later.
const CALM := 1.0  ## Seconds of nothing else going on before it speaks.

var game: Node
var feed := FEED  ## A test sets this, and the next three.
var build := ""
var testing := true
var open_page: Callable = OS.shell_open
var found := ""  ## The newer version that is waiting to be told, or "".
var _ask: HTTPRequest
var _looked := -INF
var _calm := 0.0


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	build = game.build_name()
	testing = ProjectSettings.get_setting("shellbound/test_version", false)


## Once the game is open, so that opening never waits for it.
func begin() -> void:
	if OS.get_name() == "iOS" and not _parts(build).is_empty():
		look()


func look() -> void:
	if _ask:
		return
	_looked = Time.get_unix_time_from_system()
	_ask = HTTPRequest.new()
	_ask.use_threads = false  # With a thread, Godot 4.8 stops the whole game for good when a page never answers and the time is up.
	_ask.timeout = PATIENCE
	_ask.body_size_limit = LONGEST
	_ask.max_redirects = 2
	add_child(_ask)
	_ask.request_completed.connect(_on_answer)
	if _ask.request(feed, HEADERS) != OK:
		_done()


func _done() -> void:
	_ask.queue_free()
	_ask = null


func _on_answer(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_done()
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		heard(body.get_string_from_utf8())


## What the file says. Whatever isn't as expected counts as nothing newer.
func heard(text: String) -> void:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return
	var newest := newer_than(build if testing else str(ProjectSettings.get_setting("application/config/version")), json.data, testing)
	if newest != "" and not _told_lately(newest):
		found = newest


## The newer version this phone can install, or "". `about` has "team", the newest build testers have, "friends", every build
## that friends outside the team have, and "store", the version in the App Store. Friends get a build later than the
## team or never, and a phone doesn't know whose it is, so whoever has a build of theirs hears only of the next one of theirs.
static func newer_than(mine: String, about: Dictionary, for_testers: bool) -> String:
	var choices: Array = [about.get("store")]
	if for_testers:
		var friends: Array = about.friends if about.get("friends") is Array else []
		choices = friends if mine in friends else [about.get("team")]
	var best := mine
	for other: Variant in choices:
		if other is String and _parts(other).size() == _parts(mine).size() and _parts(other) > _parts(best):
			best = other
	return best if best != mine else ""


## 20261227.243 is older than 20261227.1118, so the parts are compared as whole numbers. Empty if it isn't a version.
static func _parts(version: String) -> Array:
	var parts := Array(version.split("."))
	return parts.map(func(p: String) -> int: return int(p)) if parts.size() in [2, 3] and parts.all(func(p: String) -> bool: return p.is_valid_int()) else []


func _process(dt: float) -> void:
	if found == "":
		return
	_calm = _calm + dt if _is_calm() else 0.0
	if _calm < CALM:
		return
	_calm = 0.0
	_tell()


## At home with nothing open, said or under way, and never in the first scenes.
func _is_calm() -> bool:
	return game.mode == game.Mode.HOME and not game.cover.visible and game.sim.seen("nipper") and game.here_sim() == game.sim and game._close_for <= 0.0 \
			and not game.hud.is_open() and not game.hud.is_covered() and not game.hud.cloth.open and not game.hud.building and not game.hud.note.open and game.hud.toast_text() == "" \
			and not game.hands.busy() and not game.chores.busy() and not game.crabs.busy() and not game.postcards.is_open() and not game.travel.busy and game.travel.untouched > 1.5


func _tell() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version": found, "told_utc": Time.get_unix_time_from_system()}))
		f.close()
	found = ""
	game.hud.open_choice("A newer %s is ready. Your home stays as it is." % GameName.text(), [["Update now", _go], ["Not now", game.hud.close]])


func _told_lately(version: String) -> bool:
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if not kept is Dictionary or kept.get("version") != version or not kept.get("told_utc") is float:
		return false
	return absf(Time.get_unix_time_from_system() - kept.told_utc) < AGAIN  # Either way, in case the phone's clock was moved.


func _go() -> void:
	game.hud.close()
	game.save()
	for page: String in TESTFLIGHT if testing else STORE:
		if open_page.call(page) == OK:
			return
	game.hud.say("Open %s on your phone to update." % ("TestFlight" if testing else "the App Store"), 5.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _looked > 0.0 and absf(Time.get_unix_time_from_system() - _looked) > LOOK_AGAIN:
		look()
