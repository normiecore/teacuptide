class_name StagePage
extends YardPage
## What comes next on something large that is built in stages: how it will look, what that brings, and what it still wants.
## It is laid out and touched like the storehouse's tray. The rules are in core/stages.gd, and play/stages.gd opens it.
##
## The numbers count what has gone in together with what is in the satchel, so they answer "have I got enough yet?".

signal put
signal see  ## The whole of it, as it would stand there.

var called := ""  ## The stage.
var brings := ""
var cost := {}
var there := {}  ## Of every material: what is in it already and what is in the satchel, together.
var can_give := false
var list: Callable  ## {what: how many} in words.
var can_see := false  ## Whether that can be shown (play/house_look.gd).
var look := ""  ## The picture of it.


func _init(for_id: String, words: Dictionary, safe: Vector2) -> void:
	super(for_id, words, safe)


func is_machine() -> bool:
	return false


func lacks() -> Dictionary:
	var out := {}
	for m: String in cost:
		if int(there.get(m, 0)) < int(cost[m]):
			out[m] = int(cost[m]) - int(there.get(m, 0))
	return out


func button_box() -> Rect2:
	var high := 54.0 * _grown()
	var box := Rect2(Tray.PAD, size.y - _safe.y - 12.0 - high, size.x - Tray.PAD * 2.0, high)
	return box.grow_side(SIDE_LEFT, -box.size.x * 0.38 - 8.0) if can_see else box


func see_box() -> Rect2:
	var box := button_box()
	return Rect2(Tray.PAD, box.position.y, box.position.x - Tray.PAD - 8.0, box.size.y) if can_see else Rect2()


func row_box() -> Rect2:
	return Rect2(Tray.PAD, button_box().position.y - 10.0 - _cell(), size.x - Tray.PAD * 2.0, _cell())


func head_box() -> Rect2:
	var high := 74.0 * _grown()
	return Rect2(Tray.PAD, row_box().position.y - 8.0 - high, size.x - Tray.PAD * 2.0, high)


func tray_top() -> float:
	return head_box().position.y - Tray.LIP


## Few kinds are wanted at once, so they lie in the middle.
func cell_box(i: int) -> Rect2:
	var wide := minf(row_box().size.x / maxi(3, kinds.size()), 124.0)
	return Rect2(Vector2(row_box().get_center().x + wide * (i - kinds.size() * 0.5), row_box().position.y), Vector2(wide, _cell())).grow(-2.5)


func _at(at: Vector2) -> String:
	return "see" if see_box().has_point(at) else super(at)


func _do(what: String) -> void:
	if what == "see":
		see.emit()
		return
	if what != "button":
		super(what)
	elif can_give:
		put.emit()
	elif not lacks().is_empty():
		chosen = lacks().keys()[0]
		help = about.call(chosen)


func _draw_shelves() -> void:
	var head := head_box()
	var side := head.size.y
	var shown: Texture2D = picture.call(look)
	if shown:
		draw_texture_rect(shown, Rect2(head.position, Vector2.ONE * side), false)
	var left := head.position.x + side + 12.0
	var wide := head.end.x - 4.0 - left
	var large := Paper.pt(20)
	while large > Paper.LEAST and _font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, large).x > wide:
		large -= 1
	draw_string(_font, Vector2(left, head.position.y + 4.0 + _font.get_ascent(large)), called, HORIZONTAL_ALIGNMENT_LEFT, wide, large, CREAM)
	var small := Paper.pt(16)
	var from := head.position.y + 5.0 + _font.get_height(large)
	while small > Paper.LEAST and _font.get_multiline_string_size(brings, HORIZONTAL_ALIGNMENT_LEFT, wide, small).y > head.end.y - from:
		small -= 1
	draw_multiline_string(_font, Vector2(left, from + _font.get_ascent(small)), brings, HORIZONTAL_ALIGNMENT_LEFT, wide, small, -1, Color(CREAM, 0.92))
	for i in kinds.size():
		var box := cell_box(i)
		var of: String = kinds[i]
		Tray.well(self, box, of == chosen, _down and _on == "kind:" + of)
		var stuff: Texture2D = picture.call(of)
		var across := minf(box.size.x, box.size.y) - 14.0
		if stuff:
			var tall := across * Tray.size_of(of)
			draw_texture_rect(stuff, Rect2(Vector2(box.get_center().x, box.position.y + across * 0.5 - 1.0) - Vector2.ONE * tall * 0.5, Vector2.ONE * tall), false)
		var n := mini(int(there.get(of, 0)), int(cost[of]))
		var enough := n >= int(cost[of])
		var under := Rect2(box.position.x, box.end.y - 14.0 - 8.0 * _grown(), box.size.x, 18.0)
		_middle(said.of.format({"n": n, "all": int(cost[of])}), under, 16, CREAM if enough else LACKS)
		if not enough:
			draw_line(Vector2(under.get_center().x - 22.0, under.end.y), Vector2(under.get_center().x + 22.0, under.end.y), LACKS, 1.6)
	if can_see:
		Tray.well(self, see_box(), false, _down and _on == "see")
		_middle(said.finished, see_box(), 17, CREAM)
	Tray.well(self, button_box(), can_give, _down and _on == "button")
	_middle(said.finish if lacks().is_empty() else said.put if can_give else said.lacks.format({"wants": list.call(lacks())}), button_box(), 21, CREAM if can_give else LACKS)
