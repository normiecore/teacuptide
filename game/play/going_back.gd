class_name GoingBack
extends Node
## What an Android phone's own Back does: the swipe from the side of the screen, or the button. An iPhone never asks.
## It does what the way out that is on show does, one thing at a time, so a new page needs nothing here as long as it has
## Back or Close like every other page. With nothing open the game goes to the background, as Home on the phone does. It
## never sends the player home from a beach or ends a visit, because a swipe that was meant to turn the view is easily one
## for Back.
##
## `press` says what it did. tests/going_back_test.gd opens every page there is and goes back until the world is there.

const AWAY := "away"  ## Nothing was open, so the game was put away.
const WAITS := "waits"  ## Something that must not be cut short is going on, or has to be answered.
const OUT := "out"  ## One thing was closed, or the page before is there again.
## The first of these that can be seen. The page before comes before the world, and the last two leave a question as it was.
const WAYS := ["Back", "Close", "Keep them", "Keep it"]

var game: Node
var put_away: Callable = _put_away  ## A test puts its own here.


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	get_tree().quit_on_go_back = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		press()


func press() -> String:
	if game.mode == game.Mode.LOADING:
		put_away.call()
		return AWAY
	var did := _press()
	if did == OUT:
		game.travel.touched()
	elif did == AWAY:
		put_away.call()
	return did


func _press() -> String:
	var hud: Hud = game.hud
	if is_instance_valid(hud._reading) and not hud._reading.is_queued_for_deletion():
		return _by_button(hud._reading)
	if hud._sheet:
		var sheet: Node = hud._sheet
		var did := _by_button(sheet)
		# The same as a touch on the world: the next line, or away with the tray. Also where the page before is gone by now.
		if hud._sheet == sheet and hud._outside.is_valid():
			hud._outside.call()
			return OUT
		return WAITS if hud._sheet == sheet else did
	if game.postcards.is_open() and not game.postcards.framing:
		return _by_button(game.postcards.page)
	if is_instance_valid(game.crabs.book) and not game.crabs.book.is_queued_for_deletion():
		return _by_button(game.crabs.book)
	if hud._page_is_open():
		if hud._page.has_signal("done"):
			hud._page.emit_signal("done")
			return OUT
		return _by_button(hud._page)
	if hud.cloth.open:
		hud.close()
		return OUT
	for tray: Node in [game.build, game.trying]:
		if tray.on if tray == game.build else tray.id != "":
			tray.close()
			return OUT
	if game.mode == game.Mode.MOVING or game.sleeping.is_on() or game.crabs.busy() or game.hands.busy():
		return WAITS
	if game.pastimes.is_on():
		game.sound.play("tap")
		game.pastimes.now.back()
		return OUT
	if game.quiet._on:
		game.quiet.wake()
		return OUT
	if game.travel.seated:
		game.travel.leave()
		return OUT
	if game.mode == game.Mode.LOOKING and not game.new_shell.on():
		game.set_mode(game.Mode.HOME)
		return OUT
	if game.mode == game.Mode.HOME and hud.way_home.visible:  # In a house, where that button leads out of it.
		game.inside.go_out()
		return OUT
	return AWAY


## Presses the way out on this page, if there is one.
func _by_button(page: Node) -> String:
	var all := page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion())
	for says: String in WAYS:
		for b: Button in all:
			if b.text == says:
				b.pressed.emit()
				return OUT
	return WAITS


## The game stays open behind the phone's own pages, as it does on an iPhone. Leaving saves the home (main.gd).
func _put_away() -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var activity: Object = Engine.get_singleton("AndroidRuntime").getActivity()
	if activity:
		activity.moveTaskToBack(true)
