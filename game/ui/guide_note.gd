class_name GuideNote
extends Control
## The line for what is at hand: a round picture of whoever it is about, the place in small words, what they need, and under
## that what to do next. It stands at the top left, or beside the satchel at the foot of the screen, as the player likes. A
## touch on any of it opens the list it belongs to (ui/hope_page.gd). At the end of that list it can be tucked away behind
## the picture.
## What is said comes from play/nipper.gd (row_of), and the words of it in the middle are a Label of the Hud's.

const R := 23.0
const LEFT := 12.0
const BAR := 92.0  ## How long the bar is that shows how far along something is.
const BASKET := 104.0  ## What the satchel takes up at the foot of the screen.

const PLACE := 13
const NEXT := 15

var tucked := false
var low := false  ## At the foot of the screen.
var left_hand := false  ## The satchel is on the left there, and this beside it.
var beside := 0.0  ## What else stands beside it.
var shown := {}  ## {key, text, names, kind, face, place, next, have, need}. Some of them may be missing.
var there := 0.0  ## How clearly any of it shows.
var thumbs := {}  ## The pictures of the Hud's.
var goal: Label
var cue := ""  ## What a touch on the line does, in small words under it, until somebody has done that once.
var ink := Cloth.CREAM
var edge := Color("0d2230")
var top := 8.0  ## Kept clear of the notch.
var foot := 10.0  ## And of the home bar.
var tall := 844.0  ## The height of the screen.
var held := ""  ## What the finger went down on.
var _tuck := 0.0
var _lands := 0.0  ## Something has just gone into the sign.
var _small: Font
var _line: Font
var _under := TextParagraph.new()  ## What comes next, or what a touch does.
var _under_for := []
var _drawn := []
var _raised := 0.0  ## How far above the satchel a button over this reaches, asked for on this frame and on the one before.
var _raised_was := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_line = Paper.font("Alegreya", 700)
	_small = Paper.font("Nunito", 750)


## How far in from the left it begins.
func _from() -> float:
	return LEFT + (BASKET + beside if low and left_hand and not _is_over() else 0.0)


## Large words don't fit beside the satchel, so they stand over it.
func _is_over() -> bool:
	return low and Paper.text > 1.1


func middle() -> Vector2:
	return Vector2(_from() + R, _top() + maxf(R, _high() * 0.5 if not tucked else R))


## Where the words begin, and how wide they may be on a screen this wide.
func words_from() -> float:
	return _from() + R * 2.0 + 10.0


func room(wide: float) -> float:
	if _is_over():
		return wide - words_from() - 62.0  # Room for the bowl over the satchel.
	return wide - words_from() - (16.0 if low and left_hand else (BASKET + 8.0 + beside if low else 76.0))


func _top() -> float:
	return tall - foot - 6.0 - (BASKET if _is_over() else 0.0) - maxf(R * 2.0, _high() if not tucked else 0.0) if low else top + 6.0


func _place_high() -> float:
	return _small.get_height(Paper.pt(PLACE)) - 2.0 if shown.get("place", "") != "" else 0.0


func _goal_high() -> float:
	return goal.get_line_count() * (goal.get_line_height() + goal.get_theme_constant("line_spacing")) - goal.get_theme_constant("line_spacing")


## The words, all of them.
func _high() -> float:
	return _place_high() + _goal_high() + _under_high()


func _under_high() -> float:
	return (_under.get_size().y + 1.0 if _says_under() != "" else 0.0) + (_bar_high() if _is_begun() else 0.0)


## Something counted that has been begun. Before that there is nothing to show, and the words say how many it takes.
func _is_begun() -> bool:
	return int(shown.get("need", 0)) > 1 and int(shown.get("have", 0)) > 0


func _bar_high() -> float:
	return Paper.pt(PLACE) + 4.0


func _says_under() -> String:
	return shown.next if shown.get("next", "") != "" else (cue if int(shown.get("need", 0)) <= 0 else "")


## Where the label with the heading goes.
func goal_at() -> Vector2:
	return Vector2(words_from(), _top() + maxf(0.0, R - _high() * 0.5) + _place_high())


## How far the words, or a button over them, reach above the satchel.
func over_basket() -> float:
	if not low or there <= 0.0:
		return 0.0
	return maxf(tall - foot - BASKET - _top(), _raised_was)


## Where the top of a button that high goes, which would otherwise be at `y` beside the satchel: over this, if this is there.
func clear_of(y: float, high: float) -> float:
	if not low or _is_over() or there <= 0.0 or _top() - 8.0 >= y + high:
		return y
	var up := _top() - high - 8.0
	_raised = maxf(_raised, tall - foot - BASKET - up)
	return up


func step(dt: float, wide: float, still: bool) -> void:
	_raised_was = _raised
	_raised = 0.0
	size = Vector2(wide, 0)
	_tuck = float(tucked) if still else move_toward(_tuck, float(tucked), dt * 6.0)
	_lands = move_toward(_lands, 0.0, dt * 2.2)
	visible = there > 0.01
	var under := [_says_under(), room(wide), Paper.pt(NEXT)]
	if under != _under_for:
		_under_for = under
		_under.clear()
		_under.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
		_under.width = under[1]
		_under.add_string(under[0], _small, under[2])
	if not visible:
		return
	var now := [_tuck, there, shown, held, goal.position, goal.size, goal.modulate.a, ink, edge, wide, Paper.text, cue, _lands, Faces.picture(thumbs, shown.get("face", "")) != null]
	if now != _drawn:
		_drawn = now.duplicate(true)
		queue_redraw()


## The words fade as they are tucked away.
func line_shows() -> float:
	return 1.0 - _tuck


## The sign swells a little: what has just arrived is here now.
func land() -> void:
	_lands = 1.0


## What a touch is on: "" for nothing, "button" or "line".
func at(p: Vector2) -> String:
	if there < 0.4:
		return ""
	if p.distance_to(middle()) < R + 8.0:
		return "button"
	return "line" if not tucked and _line_box().grow_individual(4, 6, 14, 6).has_point(p) else ""


func covers() -> Rect2:
	var button := Rect2(middle() - Vector2.ONE * R, Vector2.ONE * R * 2.0)
	return button if tucked else button.merge(_line_box())


## The words themselves, and not all the room they were given.
func _line_box() -> Rect2:
	var widest := goal.size.x
	if goal.get_line_count() <= 1:
		widest = minf(widest, _line.get_string_size(goal.text, HORIZONTAL_ALIGNMENT_LEFT, -1, goal.get_theme_font_size("font_size")).x)
	if _says_under() != "":
		widest = maxf(widest, _under.get_size().x)
	return Rect2(goal.position - Vector2(0, _place_high()), Vector2(widest, _high()))


func _draw() -> void:
	if shown.is_empty():
		return
	var clear := there
	Faces.draw(self, thumbs, shown.get("face", ""), shown.kind, middle(), R - 2.0 * float(held != "") + 4.0 * sin(_lands * PI), clear)
	if _tuck > 0.0:
		_mark("right", middle() + Vector2(R + 11.0, 0), 6.0, clear * _tuck)
	clear *= (1.0 - _tuck) * goal.modulate.a
	if clear <= 0.0:
		return
	var x := goal.position.x + 1.0
	if shown.get("place", "") != "":
		_write(shown.place, Vector2(x, goal.position.y - _small.get_descent(Paper.pt(PLACE)) + 1.0), Paper.pt(PLACE), clear)
	var y := goal.position.y + _goal_high()
	if _says_under() != "":
		_under.draw_outline(get_canvas_item(), Vector2(x, y), 5, Color(edge, 0.6 * clear))
		_under.draw(get_canvas_item(), Vector2(x, y), Color(ink, clear))
		y += _under.get_size().y + 1.0
	if _is_begun():
		_draw_bar(Vector2(x, y + _bar_high() * 0.5 + 1.0), clear)


func _write(says: String, at_: Vector2, points: int, clear: float) -> void:
	draw_string_outline(_small, at_, says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 5, Color(edge, 0.6 * clear))
	draw_string(_small, at_, says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(ink, clear))


## A small mark that can be read on sky, sand or water.
func _mark(what: String, p: Vector2, r: float, clear: float) -> void:
	for off: Vector2 in [Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(0, -1.4), Vector2(0, 1.4)]:
		Glyphs.mark(self, what, p + off, r, Color(edge, 0.45 * clear), edge)
	Glyphs.mark(self, what, p, r, Color(ink, clear), edge)


func _draw_bar(p: Vector2, clear: float) -> void:
	var have := int(shown.have)
	var need := int(shown.need)
	draw_style_box(Paper.box(Color(edge, 0.55 * clear), 5), Rect2(p + Vector2(-1.5, -5.0), Vector2(BAR + 3.0, 10.0)))
	draw_style_box(Paper.box(Color(ink, 0.30 * clear), 4), Rect2(p + Vector2(0, -3.5), Vector2(BAR, 7.0)))
	draw_style_box(Paper.box(Color(Cloth.THREAD, clear), 4), Rect2(p + Vector2(0, -3.5), Vector2(maxf(7.0, BAR * minf(1.0, float(have) / need)), 7.0)))
	_write("%d of %d" % [have, need], p + Vector2(BAR + 8.0, Paper.pt(PLACE) * 0.34), Paper.pt(PLACE), clear)
