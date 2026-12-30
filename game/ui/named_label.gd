class_name NamedLabel
extends Label
## A label in which the names of plants, things and animals are heavier, and may have dots under them. It is laid out as
## any label is. Set `names` after the text, to what Names.spans gives for it.

var names := []:
	set(to):
		names = to
		_fit()
var dotted := false  ## The dots mean that a touch tells more, so only where one does.
var _heavy := Paper.font("Alegreya", 900)
var _lines: TextParagraph
var _fitted := []  ## What _lines was made for.


func _init() -> void:
	visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # Letters that are not shown still take their room.


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED:
		_fit()


## The heavier words are a little wider. If that would take a line more than there is room for, the label stays plain.
func _fit() -> void:
	var now := [text, names, size.x, get_theme_font_size("font_size"), get_theme_constant("line_spacing")]
	if now == _fitted:  # Only its height or its colour is new. Laying it out again here could go round for ever.
		queue_redraw()
		return
	_fitted = now.duplicate(true)
	_lines = null
	if not names.is_empty():
		_lines = NameMarks.paragraph(text, names, get_theme_font("font"), _heavy, get_theme_font_size("font_size"), size.x)
		_lines.alignment = horizontal_alignment
		_lines.line_spacing = get_theme_constant("line_spacing")
		if _lines.get_line_count() != get_line_count():
			_lines = null
	visible_characters = -1 if _lines == null else 0
	queue_redraw()


func _draw() -> void:
	if _lines == null:
		return
	var at := Vector2(0, size.y - _lines.get_size().y if vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM else 0.0)
	var edge := get_theme_color("font_outline_color")
	var thick := get_theme_constant("outline_size")
	if thick > 0:
		_lines.draw_outline(get_canvas_item(), at, thick, edge)
	_lines.draw(get_canvas_item(), at, get_theme_color("font_color"))
	if dotted:
		NameMarks.underline_in(self, _lines, text, names, at, get_theme_color("font_color"), edge if thick > 0 else Color.TRANSPARENT)
