class_name Paper
extends RefCounted
## Fonts, colours and small parts shared by every panel.

const INK := Color("33405a")
const SOFT_INK := Color("5a5f73")
const PAGE := Color("fbf3e2")
const EDGE := Color("e6d5b4")
const WARM := Color("d9694a")
const SEA := Color("3f7f8c")
const SIZES := [0.74, 0.85, 1.02, 1.22, 1.45]  ## How large words can be, as CALLED.
const CALLED := ["small", "normal", "large", "larger", "largest"]
const NORMAL := 0.85
const LEAST := 11  ## No letter is smaller, however small the words.

static var text := NORMAL  ## How large the player wants words. Every size of letter goes through pt().


static func pt(size: float) -> int:
	return maxi(roundi(size * text), mini(LEAST, roundi(size)))


## How narrow words can be laid without taking another line. Their lines are then about as long as each other, and no word is
## left alone on the last. It leaves a little room for names in heavier letters.
static func evenly(from: Font, words: String, points: int, widest: float, least := 90.0) -> float:
	var high := func(wide: float) -> float: return from.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, wide / 1.03 - 4.0, points).y
	var most: float = high.call(widest)
	if most <= from.get_height(points) * 1.5:
		return widest
	var out := widest
	while out - 6.0 >= least and high.call(out - 6.0) <= most:
		out -= 6.0
	return out


## The size for what was chosen, or for what the phone says. Until 25 December 2026 normal was 1.0, and phones still say so.
static func wanted(chosen: float) -> float:
	return NORMAL if is_equal_approx(chosen, 1.0) else chosen


static func nearest(size: float) -> int:
	var best := 0
	for i in SIZES.size():
		if absf(SIZES[i] - size) < absf(SIZES[best] - size):
			best = i
	return best


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font("Nunito", 650)
	t.default_font_size = pt(16)
	t.set_color("font_color", "Label", INK)
	for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.4))
	t.set_stylebox("normal", "Button", box(Color("fffaf0"), 14, 1))
	t.set_stylebox("hover", "Button", box(Color("fffaf0"), 14, 1))
	t.set_stylebox("pressed", "Button", box(Color("f3e2bf"), 14, 1))
	t.set_stylebox("disabled", "Button", box(Color("f2e9d6"), 14, 1))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", box(PAGE, 22, 0, 16))
	t.set_stylebox("normal", "LineEdit", box(Color("fffaf0"), 12, 2))
	t.set_stylebox("focus", "LineEdit", box(Color("ffffff"), 12, 2))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", WARM)
	t.set_font_size("font_size", "LineEdit", pt(18))
	return t


static func font(family: String, weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://fonts/%s.ttf" % family)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}  # Full-height figures. A small 0 reads as an o.
	return f


static func box(color: Color, radius: int, border := 0, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.border_color = EDGE
	s.set_border_width_all(border)
	s.anti_aliasing_size = 0.6
	return s


static func title(text: String, size := 24) -> Label:
	var l := label(text, size)
	l.add_theme_font_override("font", font("Alegreya", 700))
	return l


static func label(text: String, size := 16, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", pt(size))
	l.add_theme_color_override("font_color", color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Buttons are at least 48 points tall, for thumbs.
static func button(text: String, pressed: Callable, main := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = false
	b.focus_mode = Control.FOCUS_NONE
	if main:
		b.add_theme_stylebox_override("normal", box(SEA, 14))
		b.add_theme_stylebox_override("hover", box(SEA, 14))
		b.add_theme_stylebox_override("pressed", box(SEA.darkened(0.2), 14))
		for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, Color("fffaf0"))
	b.pressed.connect(pressed)
	return b


static func row(parts: Array, gap := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	for part: Control in parts:
		h.add_child(part)
	return h
