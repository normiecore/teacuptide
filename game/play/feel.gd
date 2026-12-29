class_name Feel
extends Node
## What the hand feels: a short tap from the phone when something is picked up, set down, snaps in or answers.
## Everything asks through game.buzz(). Each tap is made by Apple's own feedback, which stays silent when the phone's owner
## has switched System Haptics or Vibration off. Settings has a switch as well, for this game alone.
##
## When to ask: once, at the moment something in the world meets the finger or is finished. About 0.1 for a brush, 0.3 for
## taking hold, 0.5 for done, 0.8 for something heavy. Never for buttons, pages, steps, or what happens by itself far away.

const GAP := 0.09  ## Two taps closer than this blur into a rattle. Only a clearly stronger one may follow so soon.
const TIRE := 0.12  ## Each tap that follows soon makes the next a little softer,
const TIRED := 0.5  ## never more than this,
const RESTED := 2.5  ## and in this many seconds all of it is forgotten.

signal felt(how_hard: float)  ## For tests.

var game: Node
var on := true
var here := OS.has_feature("mobile")  ## Browsers and computers have nothing to feel. A test may say otherwise.
var _last := -99.0
var _hard := 0.0
var _tired := 0.0


func _init(main: Node) -> void:
	game = main


## Whether there is anything to switch on or off.
func can() -> bool:
	return here and not str(game.gauge.phone.get("model", "")).begins_with("iPad")


func tap(how_hard: float) -> void:
	if not on or not can() or how_hard <= 0.0:
		return
	var since: float = game.time() - _last
	if since < GAP and how_hard < _hard + 0.2:
		return
	_tired = maxf(0.0, _tired - since * TIRED / RESTED)
	var hard := clampf(how_hard, 0.0, 1.0) * (1.0 - _tired)
	_tired = minf(TIRED, _tired + TIRE)
	_last = game.time()
	_hard = how_hard
	felt.emit(hard)
	if game.backup.apple and game.backup.apple.ask("touch", {"hard": hard}):
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(int(lerpf(12.0, 38.0, hard)), clampf(0.25 + 0.6 * hard, 0.0, 1.0))
