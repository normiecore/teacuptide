class_name Sixteen
extends Node
## Friends are for players of 16 and over. The game never asks anybody's age: it asks the phone, which knows an age group from
## the player's Apple or Google account. Without an answer friends stay closed, and everything else is as it was.
##
## Only a yes is kept, on this phone and not in the home, so that a copy of a home doesn't open friends on another phone. It is
## never sent anywhere. An answer that says under 16 stops visits, as Stop visits does, which also takes away what our server had.
##
## asks:    age {quiet}, where `quiet` asks only where a law has every app do so each time it opens, and shows nothing elsewhere
## happens: age {says, quiet}, where `says` is yes, no (under 16), unshared, unclear (an age group that
##          has 16 in the middle), old (the phone can't say), store (not from Google
##          Play), verify (Google wants to see to it first), none (no answer this time) or skip (quiet, and no law asks)

const PATH := "user://sixteen.json"
const ANSWERS := ["yes", "no", "unshared", "unclear", "old", "store", "verify", "none"]
const SETTLES := 2.0  ## Seconds the home has been open before the quiet question goes.

static var needed: Variant = null  ## A test sets this. Otherwise every phone needs it, and a computer has nobody to ask.
static var path := PATH
static var _may: Variant = null  ## Null until the file has been read.

var game: Node
var said := ""  ## What the phone last answered, since the game was opened.
var has_stopped := false  ## Visits have stopped since then, because it said under 16.
var is_to_be_told := false  ## That happened with no page open. They hear of it at a quiet moment (friends/neighbours.gd).
var _apple: Node
var _then := Callable()
var _sheet: Variant = null  ## The page that waits for the answer.
var _quiet_in := SETTLES


static func is_needed() -> bool:
	var on: bool = OurLink.on_phone  # In steps on purpose: see works() in friends/apple.gd.
	if needed != null:
		on = needed
	return on


## Whether friends may be used on this phone.
static func may() -> bool:
	if not is_needed():
		return true
	if _may == null:
		var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_may = kept is Dictionary and is_same(kept.get("old_enough"), true)
	return _may


static func keep(yes: bool) -> void:
	_may = yes
	if yes:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify({"old_enough": true}))
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _init(main: Node) -> void:
	game = main


func attach(to: Node) -> void:
	_apple = to
	if _apple:
		_apple.happened.connect(_on_phone)


## Every frame. Where a law has each app ask whenever it opens, that is done once, without a page of ours.
func step(dt: float) -> void:
	if _quiet_in < 0.0 or not is_needed() or game.mode != game.Mode.HOME:
		return
	_quiet_in -= dt
	if _quiet_in < 0.0 and _apple:
		_apple.ask("age", {"quiet": true})


## The page before anything about friends. `then` goes on once the phone has said yes.
func open_page(then: Callable) -> void:
	_then = then
	var has_friends: bool = game.together.neighbours.is_open()
	if said == "no":
		_tell("no")
		return
	var answers := [["Ask my phone", _ask], ["Not now", game.hud.close]]
	if has_friends:
		answers.insert(1, ["Stop visits", game.together.neighbours._ask_stop])
	game.hud.open_note(Friends.say("age_had" if has_friends else "age_ask"), answers)


func _ask() -> void:
	game.hud.open_choice(Friends.say("age_asking"), [["Close", game.hud.close]])
	_sheet = game.hud._sheet
	if _apple == null or not _apple.ask("age", {"quiet": false}):
		_answer("old")


func _on_phone(event: Dictionary) -> void:
	if event.get("e") == "age":
		_answer(str(event.get("says", "")), Friends.yes(event.get("quiet")))


func _answer(says: String, quiet := false) -> void:
	if says not in ANSWERS:
		return
	if says == "yes" or says == "no":
		said = says
		keep(says == "yes")
	if says == "no":
		stop_visits()
	if quiet:  # Nobody has asked for anything, so nobody is told.
		return
	var waits: bool = is_instance_valid(_sheet) and _sheet == game.hud._sheet
	_sheet = null
	if not waits:  # They have put the page away meanwhile. They find it open the next time.
		return
	if says == "yes":
		game.hud.close()
		_then.call()
	else:
		_tell(says)


## Also for another home of theirs, opened after the phone has said no, that has friends of its own.
func stop_visits() -> void:
	if game.together.neighbours.is_open():
		game.together.neighbours.close_for_good()
		has_stopped = true
		is_to_be_told = true


func _tell(says: String) -> void:
	var answers := [["Ask again", _ask], ["Close", game.hud.close]]
	if says == "old":  # Only an update helps, and asking again doesn't.
		answers.remove_at(0)
	if says == "no":
		is_to_be_told = false
	game.hud.open_note(Friends.say("age_stopped" if says == "no" and has_stopped else "age_" + says), answers)


func tell_stopped() -> void:
	_tell("no")
