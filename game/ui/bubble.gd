class_name Bubble
extends VBoxContainer
## What somebody says, in a bubble over their head: warm paper with a tail that reaches down to them. A line that starts
## with Sayings.TOLD is about them instead of from them, and has no tail. Hud lays it out where `at` says the head is.

const PAPER := Color("fff6e2")
const NIGHT_PAPER := Color("eadcc0")
const RIM := Color("d9b98a")
const INK := Color("1d3a52")
const NAME := Color("a4511b")
const PAD := Vector2(15, 9)
const WIDE := 345.0  ## Smaller words make it narrower, and larger ones wider.
const TAIL := 24.0
const GAP := 10.0  ## Between the tip of the tail and the head.
const NOD := 18.0  ## Points a head can move without the bubble coming along. Heads nod by 1 to 17 while somebody talks.
const LEAN := 5.0  ## Most that the tail begins to one side, towards the middle of the bubble.

var at := Callable()  ## Where the head is on the screen, or Vector2.INF when it can't be seen.
var waits := Callable()  ## True while the view it belongs in isn't there yet. It isn't to be seen before that, and never slides.
var keeps_off := Callable()  ## Where the player's head is on the screen, as a Rect2 that words about something shouldn't cover.
var still := false
var dark := 0.0
var told := false
var said := NamedLabel.new()
var _who := Label.new()
var _more := Label.new()
var _head := Vector2.INF
var _follows := false  ## The head has gone further than a nod, and the bubble is on its way to it.
var _lift := 0.0
var _wide := 0.0  ## Of the words, and what that was worked out for.
var _wide_for := []
var _shown := 0.0  ## It opens from the tip of its tail.


func _init(who: String) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	said.add_theme_constant_override("line_spacing", -2)
	for each: Array in [[_who, 16, NAME, 800], [said, 21, INK, 700], [_more, 14, NAME, 700]]:
		var l: Label = each[0]
		l.add_theme_font_override("font", Paper.font("Alegreya", each[3]))
		l.add_theme_font_size_override("font_size", Paper.pt(each[1]))
		l.set_meta("size", each[1])
		l.add_theme_color_override("font_color", each[2])
		l.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(l)
	speaker(who)
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_more.text = "Touch to go on"
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.visible = false


func speaker(who: String) -> void:
	_who.text = who
	_who.visible = who != ""


## The next line, and whether the bubble opens anew for it.
func put(line: String, names := []) -> void:
	told = line.begins_with(Sayings.TOLD)
	said.text = line.trim_prefix(Sayings.TOLD)
	said.names = names
	_more.visible = false
	_shown = 1.0 if still else 0.55


func remind() -> void:
	_more.visible = true


func is_early() -> bool:
	return waits.is_valid() and waits.call()


## Called by Hud every frame. `room` is what may be used of the screen.
func lay(room: Rect2, dt: float) -> void:
	_shown = move_toward(_shown, 1.0, dt * 4.5)
	var widest := minf(room.size.x - PAD.x * 2.0, WIDE * minf(Paper.text, 1.3) - PAD.x * 2.0)
	var font := said.get_theme_font("font")
	var points := said.get_theme_font_size("font_size")
	var now := [said.text, _who.text, _more.visible, points, widest]
	if now != _wide_for:
		_wide_for = now
		_wide = _width(font, points, widest)
	custom_minimum_size.x = _wide
	if said.size.x != _wide:  # Or the first line of all is as tall as if it had one letter to a row, for a frame.
		said.size.x = _wide
		said.update_minimum_size()
	reset_size()
	var fits := minf(1.0, (room.size.y - PAD.y * 2.0) / size.y)
	var head: Vector2 = at.call() if at.is_valid() else Vector2.INF
	if head == Vector2.INF or is_early():
		_head = Vector2.INF
	else:
		_come_along(head, dt)
	var tip := _head if _head != Vector2.INF else Vector2(room.get_center().x, room.position.y + room.size.y * 0.5)
	var whole := (size + PAD * 2.0) * fits
	var left := clampf(tip.x - whole.x * 0.5, room.position.x, maxf(room.position.x, room.end.x - whole.x))
	var top := clampf(tip.y - GAP - TAIL - whole.y, room.position.y, maxf(room.position.y, room.end.y - whole.y))
	var lift := 0.0
	if told and keeps_off.is_valid():
		var off: Rect2 = keeps_off.call()
		if off.has_area() and off.intersects(Rect2(left, top, whole.x, whole.y)) and off.position.y - whole.y - GAP >= room.position.y:
			lift = top - (off.position.y - whole.y - GAP)
	_lift = lift if still or _shown < 1.0 else lerpf(_lift, lift, 1.0 - exp(-dt * 10.0))
	top -= _lift
	var ease_ := 1.0 - pow(1.0 - _shown, 3.0)
	scale = Vector2.ONE * fits * ease_
	var from := Vector2(clampf(tip.x, left + 30.0, left + whole.x - 30.0), top + whole.y)  # Where the tail begins.
	position = from + (Vector2(left, top) + PAD * fits - from) * ease_
	queue_redraw()


## It holds still over a head that nods, and goes with one that moves off.
func _come_along(head: Vector2, dt: float) -> void:
	if _head == Vector2.INF:
		_head = head
		_follows = false
	elif _follows or head.distance_to(_head) > NOD:
		_head = head if still else _head.lerp(head, 1.0 - exp(-dt * 16.0))
		_follows = head.distance_to(_head) > 1.0


## How far to one side the tail begins. Nothing in the middle and more by and by: over somebody's head it is always nearly in
## the middle, and it must not go from one side to the other there.
static func lean_at(x: float, wide: float) -> float:
	return clampf((wide * 0.5 - x) * 0.1, -LEAN, LEAN)


## No wider than the words need.
func _width(font: Font, points: int, widest: float) -> float:
	var least := minf(widest, 90.0)
	for l: Label in [_who, _more]:
		if l.visible:
			least = maxf(least, l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x + 4.0)
	least = minf(least, widest)
	var needs := font.get_string_size(said.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x * 1.03 + 4.0  # A little more, for names in heavier letters.
	if needs <= widest:
		return maxf(needs, least)
	return Paper.evenly(font, said.text, points, widest, least)


func _draw() -> void:
	var box := Rect2(-PAD, size + PAD * 2.0)
	var paper := PAPER.lerp(NIGHT_PAPER, dark)
	for i in 3:  # Its shadow on the world.
		_paper(box.grow(1.5 + i * 2.0), Color(0.02, 0.08, 0.12, 0.09), Vector2(0, 3))
	_paper(box.grow(2.0), RIM, Vector2.ZERO)
	_paper(box, paper, Vector2.ZERO)


func _paper(box: Rect2, color: Color, off: Vector2) -> void:
	box.position += off
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(int(minf(22.0, box.size.y * 0.5)))
	s.corner_detail = 10
	s.anti_aliasing_size = 1.0
	draw_style_box(s, box)
	if told or _head == Vector2.INF or scale.x <= 0.0:
		return
	var tip := (_head - position) / scale + off - Vector2(0, GAP)
	var grown := (box.size.y - size.y) * 0.5 - PAD.y
	if tip.y < size.y + PAD.y + 6.0:  # The head is behind the bubble, on a small screen with large words.
		return
	var x := clampf(tip.x, 14.0, maxf(14.0, size.x - 14.0))
	tip = Vector2(x, 0) + Vector2(clampf(tip.x - x, -26.0, 26.0), minf(tip.y, size.y + PAD.y + TAIL + off.y) + grown)
	var y := box.end.y - 1.5
	draw_colored_polygon(tail(x, y, tip, lean_at(x, size.x), grown), color)


## From under the bubble at `x` down to `tip` and up again. A short one bends less, or its two sides would cross and none of
## it could be drawn.
static func tail(x: float, y: float, tip: Vector2, lean: float, grown: float) -> PackedVector2Array:
	var up := minf(9.0, (tip.y - y) * 0.5)
	var line := PackedVector2Array()
	for i in 9:
		line.append(Vector2(x - 11.0 - grown + lean, y).bezier_interpolate(Vector2(x - 5.0 + lean, y + 4.0), tip + Vector2(-3, -up), tip, i / 8.0))
	for i in range(1, 9):
		line.append(tip.bezier_interpolate(tip + Vector2(2, -up), Vector2(x + 7.0 + lean, y + 4.0), Vector2(x + 11.0 + grown + lean, y), i / 8.0))
	return line
