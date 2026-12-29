class_name NameMarks
extends RefCounted
## Makes the names of plants, things and animals stand out in a line: heavier letters, and dots under them where a touch
## tells more. Never colour alone. `names` is always what Names.spans gives: [{id, from, to}].


## A line in which the names are written in the heavier font, wrapped to `wide`.
static func paragraph(text: String, names: Array, font: Font, heavy: Font, size: int, wide: float) -> TextParagraph:
	var out := TextParagraph.new()
	out.width = wide
	var at := 0
	for name: Dictionary in names:
		if name.from > at:
			out.add_string(text.substr(at, name.from - at), font, size)
		out.add_string(text.substr(name.from, name.to - name.from), heavy, size)
		at = name.to
	if at < text.length() or text == "":
		out.add_string(text.substr(at), font, size)
	return out


## Dots under the names of a paragraph, which says `said`, drawn at `at`. They lie below the tails of g and p, not through them.
static func underline_in(on: CanvasItem, text: TextParagraph, said: String, names: Array, at: Vector2, color: Color, edge := Color.TRANSPARENT) -> void:
	var server := TextServerManager.get_primary_interface()
	var y := at.y
	for i in text.get_line_count():
		var line := text.get_line_rid(i)
		var range_ := server.shaped_text_get_range(line)
		for name: Dictionary in names:
			var from := maxi(name.from, range_.x)
			var to := mini(name.to, range_.y)
			while to > from and said[to - 1] == " ":  # Where a name goes on in the next line.
				to -= 1
			if from < to:
				for part: Vector2 in server.shaped_text_get_selection(line, from, to):
					_dots(on, at.x + part.x, at.x + part.y, y + text.get_line_ascent(i) + maxf(4.0, text.get_line_descent(i)), color, edge)
		y += text.get_line_size(i).y + text.line_spacing


static func _dots(on: CanvasItem, from: float, to: float, y: float, color: Color, edge: Color) -> void:
	if edge.a > 0.0:
		on.draw_line(Vector2(from - 1.0, y), Vector2(to + 1.0, y), edge, 3.5)
	on.draw_dashed_line(Vector2(from, y), Vector2(to, y), color, 1.5, 2.2)
