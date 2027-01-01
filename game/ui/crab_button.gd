class_name CrabButton
extends Control
## A strip of cloth at the bottom of the screen for what the giant crab can be asked for. While it walks, "Skip the walk",
## for whoever would rather be there: after a few seconds, so that a walk begins as a walk, sooner on the way back to a place, not with friends about, whose
## walk it is too, and not on the first ride until the large thing has gone over. While you sit between its eyes,
## "Where to?", which opens the map, or a list of places before there is one. A second one over it says "Turn back", for whoever set off by mistake.

const HIGH := 50.0  ## At least, for thumbs.
const SIDE := 18.0
const WAITS := 6.0  ## Seconds of a walk before it comes,
const WAITS_KNOWN := 2.5  ## and on the way to somewhere they have been.

var game: Node
var _font: Font
var _letters := 0
var _words := ""
var _what := ""  ## What it says, a key in words.steps.
var _turns := false  ## Whether this is the one that turns back.
var _for := 0.0  ## Seconds this walk has been watched.


func _init(main: Node, turns := false) -> void:
	game = main
	_turns = turns
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	modulate.a = 0.0


func step(dt: float) -> void:
	_for = _for + dt if game.sim.is_walking() else 0.0
	var now := _offers()
	if now != "" and now != _what and modulate.a <= 0.0:
		_what = now
		_letters = 0
	modulate.a = move_toward(modulate.a, float(now != "" and now == _what), dt * 2.5)
	visible = modulate.a > 0.0
	if visible:
		_lay()
	if _turns:  # Words that come while it is there stand over it, not under.
		game.hud.over_button = maxf(0.0, get_viewport_rect().size.y - game.hud._safe.y - 114.0 - position.y + 8.0) * modulate.a if visible else 0.0


## "skip_walk", "where_button", "turn_back" or "".
func _offers() -> String:
	if _turns:  # As soon as a walk can be seen to be one. What is being said has the room until then.
		return "turn_back" if _for > WAITS_KNOWN and not game.towing.is_under_way() and _may() and (visible or game.hud.toast_text() == "") else ""
	if game.travel.seated and not game.travel.busy and game.travel.going() == "" and game.mode == game.Mode.PROW and _clear():
		return "where_button"
	return "skip_walk" if _for > (WAITS_KNOWN if game.sim.been_to(game.sim.bound_for()) else WAITS) and _may() else ""


func _clear() -> bool:
	return not game.together.away.on() and not game.rooms.on() and not game.quiet.hushes() and not game.postcards.is_open() \
			and not game.hud.is_open() and not game.hud.cloth.open and not game.build.on and not game.hands.busy()


func _may() -> bool:
	return game.sim.is_walking() and game.mode in [game.Mode.HOME, game.Mode.PROW] and game.sim.walk_progress(game.clock.now()) < 0.9 \
			and (game.sim.seen("shadow") or int(game.sim.state.crab.walks) > 0) and game.together.party == null and _clear()


func _lay() -> void:
	var letters := Paper.pt(19)
	if letters != _letters:
		_letters = letters
		_font = Paper.font("Alegreya", 700)
		_words = game.words.steps[_what]
		size = Vector2(_font.get_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters).x + SIDE * 2.0, maxf(HIGH, _letters * 1.1 + 18.0)).round()
		queue_redraw()
	position = Vector2(get_viewport_rect().size.x - 18.0 - size.x if game.hud.left_hand else 18.0, game.hud.satchel.position.y + (game.hud.satchel.size.y - size.y) * 0.5 - (size.y + 12.0 if _turns else 0.0)).round()
	position.y = game.hud.note.clear_of(position.y + (size.y + 12.0 if _turns else 0.0), size.y) - (size.y + 12.0 if _turns else 0.0)


func _draw() -> void:
	draw_style_box(Paper.box(Color(0.02, 0.06, 0.10, 0.28), 16), Rect2(Vector2(0, 3), size))
	Tray.well(self, Rect2(Vector2.ZERO, size), true)
	draw_string(_font, Vector2(SIDE, size.y * 0.5 + _letters * 0.31), _words, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters, Cloth.CREAM)


func has(at: Vector2) -> bool:
	return modulate.a > 0.4 and _offers() == _what and _what != "" and Rect2(position, size).grow(8.0).has_point(at)


func tap() -> void:
	if _what == "where_button":
		game.travel.choose()
		return
	game.sound.effect("tap", 1.0, 0.5)
	if game.sim.turn_back(game.clock.now()) if _turns else game.sim.skip_walk(game.clock.now()):
		game.view.blink()
		game.save()
