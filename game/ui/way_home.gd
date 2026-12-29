class_name WayHome
extends Control
## The button that leads back up from a beach, for everybody: a small house on a round of glaze with a word under it.
## In a house it leads outside, and shows a doorway.
## It lies under the cog and never moves. It used to be a name pinned to the giant crab, which slid down the side of
## the screen as the view turned and took touches meant for the sand.

const R := 22.0
const WORD := 13
const GAP := 4.0  ## From the round to the word.

var says := "":
	set(to):
		if says != to:
			says = to
			queue_redraw()
var mark := "home":  ## Or "out", a doorway, for whoever is indoors.
	set(to):
		if mark != to:
			mark = to
			queue_redraw()
var _font := Paper.font("Nunito", 750)
var _drawn := 0


func _init() -> void:
	size = Vector2.ONE * R * 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	modulate.a = 0.0


func step(dt: float, shown: bool) -> void:
	modulate.a = move_toward(modulate.a, float(shown and says != ""), dt * 4.0)
	visible = modulate.a > 0.0
	if _drawn != Paper.pt(WORD):
		_drawn = Paper.pt(WORD)
		queue_redraw()


## The round and its word, as they lie on the screen.
func covers() -> Rect2:
	var round_ := Rect2(position, size)
	return round_.merge(Rect2(position + _word_from(), Vector2(_wide(), _font.get_height(Paper.pt(WORD))))) if visible else Rect2()


## Only what can be seen of it, and a finger's edge on the sides away from the world.
func has(at: Vector2) -> bool:
	return modulate.a * self_modulate.a > 0.4 and covers().grow_individual(4, 2, 14, 2).has_point(at)


func _wide() -> float:
	return _font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(WORD)).x


## Under the middle of the round, or as near as the side of the screen lets it.
func _word_from() -> Vector2:
	return Vector2(minf(R - _wide() * 0.5, R * 2.0 + 8.0 - _wide()), R * 2.0 + GAP)


func _draw() -> void:
	Glyphs.put(self, "round", Vector2.ONE * R)
	Glyphs.mark(self, mark, Vector2.ONE * R, 11.0, Cloth.CREAM, Glyphs.GLAZE)
	var at := _word_from() + Vector2(0, _font.get_ascent(Paper.pt(WORD)))
	draw_string_outline(_font, at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(WORD), 5, Color(Hud.NIGHT, 0.75))
	draw_string(_font, at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(WORD), Cloth.CREAM)
