class_name HelpYourself
extends Node
## Things in somebody's home that ask to be used: what hangs on a peg can be tried on, what is poured can be drunk, and a stove
## warms the hands. A touch does it, and nothing is taken. What is only there to be looked at has a line in steps.look_at.
## What is said: help_yourself in data/words.json. A new thing: its name as Shore.tells() or a tile has it, in USED and in touch().

const USED := ["coat", "burrow_table", "stove"]
const SIPS := 6.5  ## Seconds with the cup in the hand.

var game: Node
var lent := ""  ## What they have on that isn't theirs. It stays in the room it hangs in, and is never saved.
var _cup := 0.0
var _turn := {}  ## How often each was used, so that the lines take turns.


func _init(main: Node) -> void:
	game = main


## Somebody has walked up to it. Gives whether it was something to be used.
func touch(what: String) -> bool:
	if what not in USED:
		return false
	match what:
		"coat":
			_lend("" if lent == what else what)
		"burrow_table":
			if _cup <= 0.0:
				_cup = SIPS
				game.person.cup = true
				game.sound.effect("water", 0.3, 1.3)
			_say("cup")
		"stove":
			game.person.warm_hands()
			_say("stove")
	return true


func step(dt: float) -> void:
	if lent != "" and not _is_inside():
		_lend("")
	if lent != "" and game.shore:
		_show_peg()
	if _cup > 0.0:
		_cup -= dt
		if _cup <= 0.0 or game.walker.is_walking() or not _is_inside():
			_cup = 0.0
			game.person.cup = false


func _is_inside() -> bool:
	return game.mode == game.Mode.SHORE and game.shore != null and game.ashore.walked_in() == Burrows.PLACE


func _lend(what: String) -> void:
	var was := lent
	lent = what
	_show_peg()
	game.dressing._flourish()
	if what != "":
		_say(what)
	elif _is_inside():
		_say(was + "_back")
	elif game.hud.toast_text() == "":
		_say(was + "_left")


## The peg is empty while they have it on.
func _show_peg() -> void:
	for shore: Shore in game.ashore.shores.values():
		for part: Shore in shore.parts():
			if part.place == Burrows.PLACE and part.extras.has("coat"):
				part.extras.coat.visible = lent != "coat"


## Whoever lives there says something if they are awake and near, and otherwise it is only told.
func _say(what: String) -> void:
	var words: Dictionary = game.words.help_yourself[what]
	var her: Node3D = game.neighbours.node_of("doris")
	var hers: bool = words.has("doris") and her != null and game.light_now() != "night" and her.global_position.distance_to(game.person.global_position) < 10.0
	var lines: Array = words["doris" if hers else "told"]
	var n: int = _turn.get(what, 0)
	_turn[what] = n + 1
	if hers:
		game.hud.say(lines[n % lines.size()], 5.0, Named.about("doris").name, false, [], game.scenes.above(her))
	else:
		game.hud.say(lines[n % lines.size()], 4.5)
