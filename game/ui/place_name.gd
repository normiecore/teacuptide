class_name PlaceName
extends Control
## The name of a place, large and near the top, for a moment as the player comes to it. After that the small words over the
## quest say it (ui/guide_note.gd). It takes no touch.

const SIZE := 27
const COMES := 0.5
const STAYS := 2.4
const GOES := 0.9
const DOWN := 128.0  ## Under the line, the cog and the way home.

var says := ""
var _at := ""
var _age := INF
var _font: Font
var _clear := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_font = Paper.font("Alegreya", 700)


## They are somewhere now. Only a change is said, not where they were as the game opened.
func at(key: String, name: String) -> void:
	if key == _at:
		return
	if _at != "":
		says = name
		_age = -0.4
	_at = key


func is_showing() -> bool:
	return visible


func step(dt: float, wide: float, top: float, room: bool) -> void:
	size = Vector2(wide, 0)
	position = Vector2(0, top + DOWN)
	if _age < 0.0 and not room:  # Somebody is talking, or a page is open: it waits.
		return
	if _age <= COMES + STAYS + GOES:
		_age += dt
	var to := clampf(_age / COMES, 0.0, 1.0) * clampf((COMES + STAYS + GOES - _age) / GOES, 0.0, 1.0) if room else 0.0
	to = move_toward(_clear, to, dt * 4.0)
	if to != _clear:
		_clear = to
		queue_redraw()
	visible = _clear > 0.01


func _draw() -> void:
	var points := Paper.pt(SIZE)
	var long := _font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	if long > size.x - 72.0:
		points = int(points * (size.x - 72.0) / long)
		long = _font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var high := _font.get_height(points) + 14.0
	draw_style_box(Paper.box(Color(GuideNote.STRIP, 0.62 * _clear), int(high * 0.5), 0, 0), Rect2((size.x - long) * 0.5 - 24.0, 0, long + 48.0, high))
	draw_string(_font, Vector2((size.x - long) * 0.5, 7.0 + _font.get_ascent(points)), says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(Cloth.CREAM, _clear))
