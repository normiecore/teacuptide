class_name GuideNote
extends Control
## The line for what is at hand, on a soft dark strip: a round picture of whoever it is about, in small words where the
## player stands, what somebody needs, and under that what to do next, with the place if it is somewhere else. It stands at
## the top left, or beside the satchel at the foot of the screen, as the player likes. A touch on any of it opens the list it
## belongs to (ui/hope_page.gd), and the arrow at its end says so. In Settings it can be tucked away behind the picture.
## What is said comes from play/nipper.gd (row_of), and the words of it in the middle are a Label of the Hud's.

const R := 23.0
const LEFT := 12.0
const BAR := 92.0  ## How long the bar is that shows how far along something is.
const BASKET := 104.0  ## What the satchel takes up at the foot of the screen.

const ARROW := 12.0  ## The round one at the end, half as wide as it is.
const ENDS := 30.0  ## What the strip has after the words for it, and
const ENDS_BARE := 8.0  ## without it.
const PAD := 6.0  ## Of the strip over and under the words.
const STRIP := Color(0.05, 0.145, 0.18, 0.58)
const PLACE := 13
const NEXT := 15

var tucked := false
var low := false  ## At the foot of the screen.
var left_hand := false  ## The satchel is on the left there, and this beside it.
var beside := 0.0  ## What else stands beside it.
var shown := {}  ## {key, text, names, kind, face, here, where, list, next, have, need}. Some of them may be missing.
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
var _wide := 0.0  ## How wide the words on the strip are. It follows them gently.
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
		return wide - words_from() - _ends() - 62.0  # Room for the bowl over the satchel.
	return wide - words_from() - _ends() - (16.0 if low and left_hand else (BASKET + 8.0 + beside if low else 76.0))


## Where they are, in as many words as there is room for.
func _here() -> String:
	var says: String = shown.get("here", "")
	return says if _small.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(PLACE)).x <= room(size.x) else shown.get("short", says)


func _ends() -> float:
	return ENDS if shown.get("list", false) else ENDS_BARE


func _top() -> float:
	return tall - foot - 6.0 - (BASKET if _is_over() else 0.0) - maxf(R * 2.0, _high() if not tucked else 0.0) if low else top + 6.0


func _place_high() -> float:
	return _small.get_height(Paper.pt(PLACE)) - 2.0 if shown.get("here", "") != "" else 0.0


func _goal_high() -> float:
	return goal.get_line_count() * (goal.get_line_height() + goal.get_theme_constant("line_spacing")) - goal.get_theme_constant("line_spacing")


## Where the whole line is, or would be if it showed.
func words_at() -> Rect2:
	return Rect2(0.0, _top(), size.x, _high()) if not tucked and not shown.is_empty() else Rect2()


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
	if shown.get("next", "") != "":
		return shown.next
	return cue if cue != "" and int(shown.get("need", 0)) <= 0 else shown.get("where", "")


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
		_wide = 0.0
		return
	_wide = _widest() if still or _wide <= 0.0 or absf(_wide - _widest()) < 0.5 else lerpf(_wide, _widest(), 1.0 - exp(-dt * 12.0))
	var now := [_wide, _tuck, there, shown, held, goal.position, goal.size, goal.modulate.a, ink, edge, wide, Paper.text, cue, _lands, Faces.picture(thumbs, shown.get("face", "")) != null]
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
	return "line" if not tucked and _strip().grow_individual(4, 4, 8, 4).has_point(p) else ""


func covers() -> Rect2:
	var button := Rect2(middle() - Vector2.ONE * R, Vector2.ONE * R * 2.0)
	return button if tucked else button.merge(_strip())


## The words themselves, and not all the room they were given.
func _widest() -> float:
	var widest := goal.size.x
	if goal.get_line_count() <= 1:
		widest = minf(widest, _line.get_string_size(goal.text, HORIZONTAL_ALIGNMENT_LEFT, -1, goal.get_theme_font_size("font_size")).x)
	if _says_under() != "":
		widest = maxf(widest, _under.get_size().x)
	if shown.get("here", "") != "":
		widest = maxf(widest, _small.get_string_size(_here(), HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(PLACE)).x)
	if _is_begun():
		widest = maxf(widest, BAR + 8.0 + _small.get_string_size("%d of %d" % [int(shown.have), int(shown.need)], HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(PLACE)).x)
	return widest


## From the middle of the picture to past the arrow.
func _strip() -> Rect2:
	var first := goal_at().y - _place_high()
	var over := minf(first - PAD + 1.0, middle().y - R + 3.0)
	var under := maxf(first + _high() + PAD, middle().y + R - 3.0)
	return Rect2(middle().x, over, words_from() - middle().x + _wide + _ends(), under - over)


func _draw() -> void:
	if shown.is_empty():
		return
	var clear := there
	var strip := _strip()
	var laid := there * (1.0 - _tuck)
	if laid > 0.0:
		draw_style_box(Paper.box(Color(STRIP, STRIP.a * laid), int(minf(R, strip.size.y * 0.5)), 0, 0), strip)
		if shown.get("here", "") != "":
			_write(_here(), Vector2(words_from() + 1.0, goal_at().y - _small.get_descent(Paper.pt(PLACE)) + 1.0), Paper.pt(PLACE), laid, Cloth.THREAD)
		if shown.get("list", false):
			_draw_arrow(Vector2(strip.end.x - ENDS * 0.5 - 1.0, middle().y), laid)
	Faces.draw(self, thumbs, shown.get("face", ""), shown.kind, middle(), R - 2.0 * float(held != "") + 4.0 * sin(_lands * PI), clear)
	if _tuck > 0.0:
		_mark("right", middle() + Vector2(R + 11.0, 0), 6.0, clear * _tuck)
	clear *= (1.0 - _tuck) * goal.modulate.a
	if clear <= 0.0:
		return
	var x := goal.position.x + 1.0
	var y := goal.position.y + _goal_high()
	if _says_under() != "":
		_under.draw_outline(get_canvas_item(), Vector2(x, y), 5, Color(edge, 0.6 * clear))
		_under.draw(get_canvas_item(), Vector2(x, y), Color(ink, clear))
		y += _under.get_size().y + 1.0
	if _is_begun():
		_draw_bar(Vector2(x, y + _bar_high() * 0.5 + 1.0), clear)


## It points the way the list opens.
func _draw_arrow(p: Vector2, clear: float) -> void:
	draw_circle(p, ARROW, Color(Cloth.CREAM, clear), true, -1.0, true)
	draw_circle(p, ARROW - 1.8, Color(Glyphs.GLAZE, clear), true, -1.0, true)
	var way := -1.0 if low else 1.0
	draw_polyline(PackedVector2Array([p + Vector2(-4.4, -2.0 * way), p + Vector2(0, 2.6 * way), p + Vector2(4.4, -2.0 * way)]), Color(Cloth.CREAM, clear), 2.4, true)


func _write(says: String, at_: Vector2, points: int, clear: float, in_ := ink) -> void:
	draw_string_outline(_small, at_, says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 5, Color(edge, 0.6 * clear))
	draw_string(_small, at_, says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(in_, clear))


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
