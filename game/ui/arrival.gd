class_name Arrival
extends Control
## The small glazed sign that shows somebody has something new to do: who brought it up, and what it is. It comes up out of
## whoever that was, stays long enough to be read, and goes where it is kept from then on: the line at the top, or the
## satchel. The very first is large and in the middle, so that everybody sees where such things go. When it comes and what it says is up to play/arrivals.gd.

signal leaving  ## It has been read and is on its way.
signal gone  ## It is where it is kept.

const COMES := 0.5  ## Seconds.
const STAYS := 2.6
const LARGE := 1.3  ## How much larger the first is, and
const LONGER := 1.6  ## how many seconds longer it stays.
const GOES := 0.55
const WIDE := 330.0
const SIGN := 22.0
const PAD := 14.0
const SMALL := 0.2  ## Its size where it comes from and where it goes.

var still := false  ## Less movement: it is there, and then it isn't.
var _t := -1.0
var _stays := STAYS
var _left := false
var _by := 1.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _at := Vector2.ZERO  ## Its middle while it is being read.
var _kind := ""
var _over := ""
var _title: TextParagraph
var _small: Font


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func is_on() -> bool:
	return _t >= 0.0


## `row` is a row of the note. `from` may be Vector2.INF for somebody who can't be seen.
func bring(row: Dictionary, over: String, from: Vector2, to: Vector2, top: float, large := false) -> void:
	_by = LARGE if large else 1.0
	_kind = row.kind
	_over = over
	_small = Paper.font("Nunito", 750)
	var screen := get_viewport_rect().size
	var wide := minf(WIDE * _by, screen.x - 28.0)
	var room := wide - PAD * 2.0 - SIGN * _by * 2.0 - 12.0
	_title = NameMarks.paragraph(row.text, row.get("names", []), Paper.font("Alegreya", 700), Paper.font("Alegreya", 900), roundi(Paper.pt(20) * _by), room)
	size = Vector2(wide, maxf(SIGN * _by * 2.0, _small.get_height(roundi(Paper.pt(14) * _by)) + _title.get_size().y) + 20.0 * _by)
	pivot_offset = size * 0.5
	_at = Vector2(screen.x * 0.5, screen.y * 0.42 if large else top + size.y * 0.5)
	_from = from if from != Vector2.INF else _at
	_to = to
	_stays = STAYS * maxf(1.0, Paper.text) + 0.02 * row.text.length() + (LONGER if large else 0.0)
	_t = 0.0
	_left = false
	visible = true
	_pose()
	queue_redraw()


## Sends it on its way now.
func hurry() -> void:
	_t = maxf(_t, COMES + _stays)


## It is where it is kept, without anybody seeing it go.
func drop() -> void:
	if is_on():
		_t = COMES + _stays + GOES
		step(0.0)


func step(dt: float) -> void:
	if not is_on():
		return
	_t += dt
	if not _left and _t >= COMES + _stays:
		_left = true
		leaving.emit()
	if _t >= COMES + _stays + GOES:
		_t = -1.0
		visible = false
		gone.emit()
		return
	_pose()


func _pose() -> void:
	var come := smoothstep(0.0, 1.0, _t / COMES)
	var go := smoothstep(0.0, 1.0, (_t - COMES - _stays) / GOES)
	var middle := _at
	var big := 1.0
	if not still:
		middle = _from.lerp(_at, come) if go <= 0.0 else _at.lerp(_to, go)
		big = lerpf(SMALL, 1.0, come) if go <= 0.0 else lerpf(1.0, SMALL, go)
	scale = Vector2.ONE * big
	position = middle - size * 0.5
	modulate.a = minf(clampf(come * 2.0, 0.0, 1.0), 1.0 - smoothstep(0.7, 1.0, go))


func has(at: Vector2) -> bool:
	return is_on() and not _left and modulate.a > 0.6 and Rect2(position, size).grow(6.0).has_point(at)


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_style_box(Paper.box(Color(0.02, 0.06, 0.10, 0.26), 20), Rect2(Vector2(-1, 5), size + Vector2(2, 0)))
	draw_style_box(Paper.box(Tray.CLAY, 20), Rect2(Vector2(0, 3), size))
	draw_style_box(Paper.box(Tray.RIM, 20), box)
	draw_style_box(Paper.box(Tray.DEEP, 18), box.grow(-2.0))
	Glyphs.button(self, _kind, Vector2(PAD + SIGN * _by, size.y * 0.5), SIGN * _by)
	var x := PAD + SIGN * _by * 2.0 + 12.0
	var points := roundi(Paper.pt(14) * _by)
	var high := _small.get_height(points)
	var y := (size.y - high - _title.get_size().y) * 0.5
	draw_string(_small, Vector2(x, y + _small.get_ascent(points)), _over, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - PAD, points, Cloth.THREAD)
	_title.draw(get_canvas_item(), Vector2(x, y + high), Cloth.CREAM)
