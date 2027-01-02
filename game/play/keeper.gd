class_name Keeper
extends Node
## Says the little there is to say about saving, and only when something is wrong: the phone is full, an older copy had to
## be opened, or the home can't be read just now. The saving itself is in core/save_file.gd.

const AGAIN := 600.0  ## Seconds before a full phone is mentioned once more.

var game: Node
var holding := false  ## There is a home here that can't be read. Nothing is saved until the player has said what to do.
var _failed := 0
var _told := -AGAIN
var _is_full := false
var _older := ""


func _init(main: Node) -> void:
	game = main


## The game has just tried to open what is on the phone.
func opened(saved: Dictionary) -> void:
	var went: SaveFile.Went = game.save_file.went
	holding = went in [SaveFile.Went.UNREAD, SaveFile.Went.NEWER]
	_older = ""
	if went == SaveFile.Went.BACK and game.clock.now() - float(saved.get("last_seen_utc", 0.0)) > SaveFile.OLD:
		_older = game.words.saving.older % game.backup._when(HomeCopies.played_at(saved))
	if game.save_file.another:  # However short a time ago that was, it isn't where they were.
		_older = game.words.saving.another % game.backup._title({"crab": str(saved.crab.get("name", "")), "begun": int(saved.get("created_utc", 0.0))}, false)


func saved(well: bool) -> void:
	_failed = 0 if well else _failed + 1
	if well and _is_full:
		_is_full = false
		game.hud.say(game.words.saving.room_again, 5.0)


func _process(_dt: float) -> void:
	if game.cover.visible or not game.hud.may_ask() or game.hud.cloth.open or game.mode == game.Mode.LOADING:
		return
	var words: Dictionary = game.words.saving
	if holding:
		game.hud.open_choice(words.newer if game.save_file.went == SaveFile.Went.NEWER else words.unread, [[words.try_again, _again], [words.new_for_now, _begin]])
	elif _older != "":
		game.hud.open_choice(_older, [[words.all_right, _heard]])
	elif _failed >= 3 and game.time() - _told > AGAIN and game.mode in [game.Mode.HOME, game.Mode.SHORE] and not game.hands.busy() and game.travel.untouched > 1.0:
		_told = game.time()
		_is_full = true
		game.hud.open_choice(words.no_room, [[words.all_right, game.hud.close]])


func _heard() -> void:
	_older = ""
	game.hud.close()


func _again() -> void:
	game.swap_home(game.clock.skipped)


## What can't be read is put aside by the first save, not thrown away.
func _begin() -> void:
	holding = false
	game.backup.gave_up()
	game.hud.close()
	game.save()
