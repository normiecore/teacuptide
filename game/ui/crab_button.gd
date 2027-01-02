class_name CrabButton
extends Control
## A strip of cloth at the bottom of the screen for what the giant crab can be asked for. While it walks, "Skip the walk",
## for whoever would rather be there: as soon as it sets off, on the first ride too, because people think that they have to wait. Not with friends
## about, whose walk it is too. While you sit between its eyes,
## "Where to?", which opens the map, or a list of places before there is one. A second one over it says "Turn back", for whoever set off by mistake.

const HIGH := 50.0  ## At least, for thumbs.
const SIDE := 18.0
const BESIDE := 6.0  ## Seconds that "Where to?" stays by a finger that touched an eye.
const SEATED := 7.0  ## Seconds after sitting down in which a drink from the satchel is offered.
const WAITS := 2.5  ## Seconds of a walk before "Turn back" comes.

var game: Node
var _font: Font
var _letters := 0
var _words := ""
var _what := ""  ## What it says, a key in words.steps.
var _turns := false  ## Whether this is the one that turns back.
var _by := Vector2.INF  ## The finger that touched an eye, and how long it still stays there.
var _by_for := 0.0
var _sat := 0.0  ## Seconds since they sat down.
var _for := 0.0  ## Seconds this walk has been watched.


func _init(main: Node, turns := false) -> void:
	game = main
	_turns = turns
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	modulate.a = 0.0


func step(dt: float) -> void:
	_for = _for + dt if game.sim.is_walking() else 0.0
	_by_for = maxf(0.0, _by_for - dt)
	_sat = _sat + dt if game.person.action in PersonModel.SITS else 0.0
	if _by != Vector2.INF and (_by_for <= 0.0 or not game.travel.seated):
		_by = Vector2.INF
		modulate.a = 0.0  # It comes back where it always lies, and doesn't slide across the picture.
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
		return "turn_back" if _for > WAITS and not game.towing.is_under_way() and _may() and (visible or game.hud.toast_text() == "") else ""
	if game.travel.seated and not game.travel.busy and game.travel.going() == "" and game.mode == game.Mode.PROW and _clear():
		return "where_button"
	if _may():
		return "skip_walk"
	return "drink_button" if _sat > 0.0 and _sat < SEATED and game.mode in [game.Mode.HOME, game.Mode.VISITING, game.Mode.SHORE] and not game.pastimes.is_on() and _is_bare() and game.cooking.may_sip() else ""


func _clear() -> bool:
	return not game.together.away.on() and _is_bare()


func _is_bare() -> bool:
	return not game.rooms.on() and not game.quiet.hushes() and not game.postcards.is_open() \
			and not game.hud.is_open() and not game.hud.cloth.open and not game.build.on and not game.hands.busy()


func _may() -> bool:
	if not _turns and game.together.party and game.together.outing.may_skip():
		return _is_bare() and game.shore == null and game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.VISITING]
	return game.sim.is_walking() and game.mode in [game.Mode.HOME, game.Mode.PROW] and game.sim.walk_progress(game.clock.now()) < 0.9 \
			and game.together.party == null and _clear()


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
	if _by != Vector2.INF:
		var room := get_viewport_rect().size
		position = Vector2(clampf(_by.x - size.x * 0.5, 14.0, room.x - size.x - 14.0), clampf(_by.y + 34.0, 120.0, room.y - size.y - 130.0)).round()


## Whoever touches an eye may want to go somewhere. It is a pat, and the way to ask comes to the finger.
func come_to(at: Vector2) -> void:
	if _offers() != "where_button":
		return
	_by = at
	_by_for = BESIDE
	modulate.a = 0.0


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
	if _what == "drink_button":
		game.cooking.eat(game.cooking.to_drink())
		return
	game.sound.effect("tap", 1.0, 0.5)
	if game.together.party:
		game.together.outing.skip()
		return
	game.sim.mark_seen("shadow")  # On the first ride it would go over just as they get there.
	if game.sim.turn_back(game.clock.now()) if _turns else game.sim.skip_walk(game.clock.now()):
		game.view.blink()
		game.save()
