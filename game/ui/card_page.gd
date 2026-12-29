class_name CardPage
extends Control
## The screen where a card is made (play/postcards.gd). The card lies above, and a tray under it has the paper, words,
## stickers and what a finger draws with. Whatever lies on the card can be touched, dragged, turned and taken off, with one
## finger by its corners or with two. Undo takes back the last thing done, as far as it goes.
## The card is painted into one picture, only when something on it changes, and that same picture is what is kept and sent.

const SHARP := 3.5  ## Pixels for each unit of the card, so a card is 1260 by 1680.
const TABS := ["paper", "words", "stickers", "draw"]
const BODY := 172.0  ## Enough for two whole rows of stickers under their kinds.
const ROW := 46.0
const STRIP := 46.0  ## Between the card and the tray, for the hint and Undo. Larger words get more.
const ACROSS := 6
const HOLD := 24.0  ## How far from the middle of a corner's button a finger may land.
const SLACK := 7.0  ## A finger moves this far before something moves with it.
const STEPS := 80
const MINI := Vector2(63, 84)

signal wants(what: String)  ## "keep", "send", "back" or "close".
signal changed  ## Something on the card has, and no finger is on it now.
signal turned(by: float)  ## A finger drawn across a picture of a crab.

var card := Postcard.new()
var design: Dictionary:
	set(to):
		card.design = to
	get:
		return card.design
var tab := "paper"
var held := -1  ## Which of the things on the card is chosen.
var ink := CardDesign.INKS[0]
var hand := "marker"
var wide: float = CardDesign.WIDES[1]
var rubbing := false
var kept := false  ## It has been kept, and the tray offers to send it.
var turns := false  ## The picture is a crab that a finger can turn.
var _hud: Hud
var _said: Dictionary
var _stickers: Stickers
var _papers := []
var _lines := []
var _all := {}  ## The stickers there are, by kind.
var _kind := "all"
var _steps := []
var _view := new_view()
var _shown := TextureRect.new()
var _desk := Control.new()
var _tray := Control.new()
var _tabs := HBoxContainer.new()
var _body := VBoxContainer.new()
var _ways := HBoxContainer.new()
var _field: LineEdit
var _hint: Label
var _kept_line: Label
var _framed := false  ## There is a picture frame at home, so it is said that a card can go in one.
var _undo: Button
var _minis: SubViewport
var _out := 0.0
var _fingers := {}  ## Where each one is on the card.
var _doing := ""  ## "move", "turn", "two", "line", "rub", "spin" or "" while a finger is down.
var _from := {}  ## How things were when that began.
var _far := 0.0
var _drawn := PackedVector2Array()
var _typing := false  ## The words being written have been remembered for Undo.
var _sound := Callable()


func _init(hud: Hud, words: Dictionary, about: Dictionary) -> void:
	_hud = hud
	_said = words
	_stickers = about.stickers
	_papers = about.papers
	_lines = about.lines
	_sound = about.sound
	turns = about.get("turns", false)
	_framed = about.get("framed", false)
	card.stickers = _stickers
	card.design = about.design
	card.picture = about.picture
	card.before = about.get("before")
	card.backdrop = about.get("backdrop", false)
	if about.has("blank"):  # It was begun another time. Undo goes all the way back.
		_steps.append(about.blank)
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_view.add_child(card)
	add_child(_view)
	_shown.texture = _view.get_texture()
	_shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shown.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shown)
	_desk.gui_input.connect(_touched)
	_desk.draw.connect(_draw_held)
	add_child(_desk)
	_hint = hud._line("", 16)
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	_hint.size.x = 240.0  # Or its first words are laid out one letter to a line.
	add_child(_hint)
	_undo = _button(_said.undo, undo, 18)
	add_child(_undo)
	_tray.draw.connect(func() -> void: Tray.lay(_tray, Rect2(Vector2.ZERO, _tray.size), false))
	_tray.mouse_filter = MOUSE_FILTER_STOP
	add_child(_tray)
	for part: BoxContainer in [_tabs, _body, _ways]:
		part.add_theme_constant_override("separation", 6)
		part.mouse_filter = MOUSE_FILTER_IGNORE
		_tray.add_child(part)
	_stickers.painted.connect(_on_painted)
	show_tab("paper")
	refresh()


## Where a card is painted, as sharp as it is kept.
static func new_view() -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(Postcard.CARD * SHARP)
	view.size_2d_override = Vector2i(Postcard.CARD)
	view.size_2d_override_stretch = true
	view.disable_3d = true
	view.msaa_2d = Viewport.MSAA_4X
	view.gui_disable_input = true
	return view


func _exit_tree() -> void:
	if _field and _field.has_focus():
		DisplayServer.virtual_keyboard_hide()


# --- The card -----------------------------------------------------------------------------------------------------


## Paints the card again. A crab that can be turned is always being painted.
func refresh() -> void:
	card.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if turns else SubViewport.UPDATE_ONCE
	_desk.queue_redraw()
	_undo.visible = not _steps.is_empty() and not kept


func _on_painted(id: String) -> void:
	if design.items.any(func(i: Dictionary) -> bool: return i.k == "sticker" and i.id == id):
		refresh()
	for b: Node in _body.find_children("*", "Button", true, false):
		if b.has_meta("sticker") and b.get_meta("sticker") == id:
			b.queue_redraw()


## The whole card as a picture, once everything on it has been painted.
func compose() -> Image:
	if DisplayServer.get_name() == "headless":  # A blank one, so that all that follows can be tried.
		return Image.create_empty(int(Postcard.CARD.x), int(Postcard.CARD.y), false, Image.FORMAT_RGB8)
	await _stickers.ready_for(design)
	refresh()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := _view.get_texture().get_image()
	if out:
		out.convert(Image.FORMAT_RGB8)
	return out


func _remember() -> void:
	_steps.append(design.duplicate(true))
	if _steps.size() > STEPS:
		_steps.pop_front()


func _did(what := "tap", at := 1.0) -> void:
	if what != "":
		_sound.call(what, at, 0.5)
	refresh()
	changed.emit()


func undo() -> void:
	if _steps.is_empty():
		return
	var was: Dictionary = _steps.pop_back()
	design = was
	held = -1
	_typing = false
	_lay_body()
	_did("page", 0.95)


func can_undo() -> bool:
	return not _steps.is_empty()


func tell(text: String) -> void:
	_hint.text = text


func hint() -> String:
	return _hint.text


func item() -> Dictionary:
	return design.items[held] if held >= 0 and held < design.items.size() else {}


func choose(i: int) -> void:
	if i == held:
		return
	_typing = false
	held = i
	var one := item()
	if not one.is_empty():
		var wanted: String = {"words": "words"}.get(one.k, "stickers")
		if one.has("ink"):
			ink = one.ink
		if one.k == "words":
			hand = one.hand
		if wanted != tab:
			show_tab(wanted)
			return
	_lay_body()
	refresh()


func _add(one: Dictionary) -> void:
	if not CardDesign.has_room(design):
		tell(_said.full)
		return
	_remember()
	design.items.append(one)
	held = design.items.size() - 1
	_did("place", 1.3)


func take_off() -> void:
	if item().is_empty():
		return
	_remember()
	design.items.remove_at(held)
	held = -1
	_typing = false
	_lay_body()
	_did("page", 0.9)


# --- Fingers on the card ------------------------------------------------------------------------------------------


func _by() -> float:
	return _shown.size.x / Postcard.CARD.x


func _on_card(at: Vector2) -> Vector2:
	return (at + _desk.position - _shown.position) / _by()


## Where a unit of the card is on the desk.
func on_desk(at: Vector2) -> Vector2:
	return at * _by() + _shown.position - _desk.position


## The corners of what is chosen, on the desk: the first takes it off and the third turns and sizes it.
func corners() -> Array:
	var one := item()
	if one.is_empty():
		return []
	var half := (Postcard.box_of(one) * 0.5 * _by()).max(Vector2(24, 18)) + Vector2(8, 8)
	var middle := on_desk(CardDesign.at_of(one))
	var out := []
	for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(middle + (half * way).rotated(float(one.turn)))
	var room := Rect2(Vector2.ZERO, _desk.size).grow(-14.0)
	for i: int in [0, 2]:  # Those two can always be reached.
		out[i] = (out[i] as Vector2).clamp(room.position, room.end)
	return out


## The topmost thing under a finger. Small ones answer a little way round them as well.
func thing_at(at: Vector2) -> int:
	for i in range(design.items.size() - 1, -1, -1):
		var one: Dictionary = design.items[i]
		if CardDesign.is_thing(one):
			var half := (Postcard.box_of(one) * 0.5).max(Vector2.ONE * 22.0 / _by())
			var gap := (at - CardDesign.at_of(one)).rotated(-float(one.turn)).abs()
			if gap.x <= half.x and gap.y <= half.y:
				return i
	return -1


func _touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
			_begin(event.index, event.position)
		elif _fingers.has(event.index):
			_fingers.erase(event.index)
			_end()
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		var was: Vector2 = _fingers[event.index]
		_fingers[event.index] = event.position
		_far += event.position.distance_to(was)
		_go_on(event.position, event.position - was)


func _begin(finger: int, at: Vector2) -> void:
	if _field and _field.has_focus():
		_field.release_focus()
	if kept:
		return
	if _fingers.size() == 2 and tab != "draw":
		if not item().is_empty() and _doing != "two":
			if _doing not in ["move", "turn"] or _far < SLACK:
				_remember()
			_doing = "two"
			_far = SLACK
			_from = _pair().merged({"item": item().duplicate(true)})
		return
	if _fingers.size() > 1:
		return
	_far = 0.0
	_doing = ""
	var on := _on_card(at)
	if tab == "draw":
		if rubbing:
			_doing = "rub"
			_from = {"rubbed": false}
			_rub(on)
		elif CardDesign.has_room(design, true):
			_doing = "line"
			_drawn = PackedVector2Array([on])
			_remember()
			design.items.append(CardDesign.line(ink, wide))
			design.items[-1].points = [on.x, on.y]
			refresh()
		else:
			tell(_said.full_lines)
		return
	var ends := corners()
	if not ends.is_empty():
		if at.distance_to(ends[0]) < HOLD and at.distance_to(ends[0]) <= at.distance_to(ends[2]):
			_doing = "off"
			return
		if at.distance_to(ends[2]) < HOLD:
			_doing = "turn"
			_from = {"item": item().duplicate(true), "at": at}
			return
	var i := thing_at(on)
	if i < 0:
		_doing = "spin" if turns else ""
		return
	choose(i)
	_doing = "move"
	_from = {"item": item().duplicate(true), "at": at}


func _go_on(at: Vector2, by: Vector2) -> void:
	match _doing:
		"line":
			var on := _on_card(at)
			if on.distance_to(_drawn[-1]) > 0.8:
				_drawn.append(on)
				design.items[-1].points = CardDesign.simplify(_drawn)
				refresh()
		"rub":
			_rub(_on_card(at))
		"spin":
			turned.emit(by.x)
		"move", "turn":
			if _far < SLACK:
				return
			if not _from.has("begun"):
				_from.begun = true
				_from.at = at
				_remember()
				if held != design.items.size() - 1:  # What is picked up lies on top.
					design.items.append(design.items.pop_at(held))
					held = design.items.size() - 1
				CardDesign.own(item())
			var one := item()
			var middle := on_desk(CardDesign.at_of(_from.item))
			if _doing == "move":
				CardDesign.put(one, CardDesign.at_of(_from.item) + (at - _from.at) / _by())
			else:
				_turn_to(one, (at - middle).angle() - ((_from.at as Vector2) - middle).angle(), at.distance_to(middle) / maxf((_from.at as Vector2).distance_to(middle), 1.0))
			refresh()
		"two":
			var now := _pair()
			if now.is_empty() or item().is_empty():
				return
			CardDesign.own(item())
			CardDesign.put(item(), CardDesign.at_of(_from.item) + (now.middle - _from.middle) / _by())
			_turn_to(item(), now.turn - _from.turn, now.apart / maxf(_from.apart, 1.0))
			refresh()


## Turned and sized from how it was. It comes to rest upright when it is nearly so.
func _turn_to(one: Dictionary, by: float, larger: float) -> void:
	var turn := wrapf(float(_from.item.turn) + by, -PI, PI)
	one.turn = 0.0 if absf(turn) < 0.05 else snappedf(turn, 0.001)
	one.size = snappedf(clampf(float(_from.item.size) * larger, CardDesign.LEAST, CardDesign.LARGEST), 0.001)


func _pair() -> Dictionary:
	if _fingers.size() < 2:
		return {}
	var both := _fingers.values()
	var a: Vector2 = both[0]
	var b: Vector2 = both[1]
	return {"middle": (a + b) * 0.5, "turn": (b - a).angle(), "apart": a.distance_to(b)}


func _end() -> void:
	var was := _doing
	if was == "two" and not _fingers.is_empty():  # The one that stays does nothing more.
		_doing = "ended"
		_did("")
		return
	if not _fingers.is_empty():
		return
	_doing = ""
	match was:
		"off":
			if _far < HOLD:
				take_off()
		"line":
			_did("")
		"rub":
			if _from.rubbed:
				_did("")
		"move", "turn":
			if _from.has("begun"):
				_did("")
		"", "spin":
			if _far < SLACK and held >= 0:
				choose(-1)


## Whole lines go, and only lines. The rest has a corner of its own to take it off by.
func _rub(at: Vector2) -> void:
	for i in range(design.items.size() - 1, -1, -1):
		var one: Dictionary = design.items[i]
		if one.k != "line":
			continue
		var points := CardDesign.points_of(one)
		var near := float(one.wide) * 0.5 + 9.0 / _by()
		var hit := points[0].distance_to(at) < near
		for n in points.size() - 1:
			hit = hit or Geometry2D.get_closest_point_to_segment(at, points[n], points[n + 1]).distance_to(at) < near
		if hit:
			if not _from.rubbed:
				_from.rubbed = true
				_remember()
			design.items.remove_at(i)
			_sound.call("page", 1.4, 0.3)
			refresh()


## Round what is chosen, with a cross to take it off and an arrow to turn it by.
func _draw_held() -> void:
	var ends := corners() if tab != "draw" and not kept else []
	if ends.is_empty():
		return
	for i in 4:
		_desk.draw_dashed_line(ends[i], ends[(i + 1) % 4], Color(0.05, 0.14, 0.18, 0.55), 3.4, 7.0)
		_desk.draw_dashed_line(ends[i], ends[(i + 1) % 4], Tray.RIM, 1.8, 7.0)
	for i: int in [0, 2]:
		var at: Vector2 = ends[i]
		_desk.draw_circle(at + Vector2(0, 1.5), 15.0, Color(0.02, 0.06, 0.10, 0.35), true, -1.0, true)
		_desk.draw_circle(at, 14.5, Tray.RIM, true, -1.0, true)
		_desk.draw_circle(at, 12.5, Tray.LIT, true, -1.0, true)
	for s: float in [-1.0, 1.0]:
		_desk.draw_line(ends[0] + Vector2(-4.5, -4.5 * s), ends[0] + Vector2(4.5, 4.5 * s), Tray.RIM, 2.4, true)
	_desk.draw_arc(ends[2], 6.2, -PI * 0.5, PI * 0.85, 16, Tray.RIM, 2.2, true)
	_desk.draw_colored_polygon([ends[2] + Vector2(-4.5, -6.2), ends[2] + Vector2(0.5, -10.0), ends[2] + Vector2(0.5, -2.4)], Tray.RIM)


# --- The tray -----------------------------------------------------------------------------------------------------


func _button(text: String, action: Callable, points := 19) -> Button:
	var b := _hud._answer(text, action, roundi(points * minf(1.0, 1.12 / Paper.text)))
	b.custom_minimum_size.y = ROW
	Tray.dress(b)
	return b


func show_tab(to: String) -> void:
	tab = to
	kept = false
	rubbing = false
	if held >= 0 and (to == "draw" or to == "paper" or (to == "words") != (item().get("k") == "words")):
		held = -1
	tell(_said.hints.held if held >= 0 and to == "stickers" else _said.hints[to])
	_lay()


## It is in Pictures now. The tray says so, and offers to send it.
func show_kept() -> void:
	kept = true
	held = -1
	tell("")
	_lay()


func _lay() -> void:
	_empty(_tabs)
	_empty(_ways)
	if not kept:
		for t: String in TABS:
			var b := _button(_said.tabs[t], func() -> void:
				_sound.call("tap", 1.0, 0.5)
				show_tab(t))
			Tray.dress(b, t == tab)
			_tabs.add_child(b)
	_ways.add_child(_button(_said.back, func() -> void:
		if kept:
			_sound.call("tap", 1.0, 0.5)
			show_tab(tab)
		else:
			wants.emit("back")))
	var on := _button(_said.send if kept else _said.keep, func() -> void: wants.emit("send" if kept else "keep"))
	Tray.dress(on, true)
	on.size_flags_stretch_ratio = 1.7
	_ways.add_child(on)
	_ways.add_child(_button(_said.close, func() -> void: wants.emit("close")))
	_lay_body()
	refresh()


static func _empty(what: Node) -> void:
	for each in what.get_children():  # At once, or for a frame there would be two of each.
		what.remove_child(each)
		each.queue_free()


func _lay_body() -> void:
	_field = null
	_kept_line = null
	_empty(_body)
	if kept:
		var said := _hud._line(_said.kept_frame if _framed else _said.kept, 18)
		said.size_flags_vertical = SIZE_EXPAND_FILL
		said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_body.add_child(said)
		_kept_line = said
		return
	match tab:
		"paper": _lay_papers()
		"words": _lay_words()
		"stickers": _lay_stickers()
		"draw": _lay_draw()


func _row(parts: Array) -> HBoxContainer:
	var out := HBoxContainer.new()
	out.add_theme_constant_override("separation", 6)
	out.mouse_filter = MOUSE_FILTER_PASS
	for part: Control in parts:
		out.add_child(part)
	return out


## A row that goes on past the side of the screen.
func _sliding(parts: Array, high: float) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.scroll_deadzone = 10
	s.custom_minimum_size.y = high
	for part: Control in parts:
		part.mouse_filter = MOUSE_FILTER_PASS
	s.add_child(_row(parts))
	return s


func _bare(action: Callable, size_: Vector2) -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = size_
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(action)
	return b


# --- Paper


func _lay_papers() -> void:
	if _minis == null:
		_draw_minis()
	var parts := []
	for id: String in _papers:
		var b := _bare(choose_paper.bind(id), Vector2(MINI.x + 8.0, 116))
		b.name = id
		b.draw.connect(_draw_paper.bind(b, id))
		parts.append(b)
	_body.add_child(_sliding(parts, 116))
	if card.before:
		var both := _button(_said.then_now, func() -> void:
			_remember()
			design.then = not design.then
			_lay_body()
			_did("page", 1.1), 17)
		Tray.dress(both, design.then)
		_body.add_child(both)


func _draw_paper(b: Button, id: String) -> void:
	var on: bool = design.paper == id
	var at := Rect2(4, 5, MINI.x, MINI.y)
	if on:
		b.draw_style_box(Paper.box(Tray.RIM, 6), at.grow(3.5))
		b.draw_style_box(Paper.box(Tray.DEEP, 4), at.grow(1.5))
	var cell := MINI * SHARP * 0.8
	b.draw_texture_rect_region(_minis.get_texture(), at, Rect2(Vector2(_papers.find(id) * cell.x, 0), cell))
	var font := Paper.font("Alegreya", 700)
	var points := mini(Paper.pt(14), 16)
	var said: String = _said.papers[id]
	while points > Paper.LEAST and font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > b.size.x + 4.0:
		points -= 1
	b.draw_string(font, Vector2((b.size.x - font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x) * 0.5, 107), said, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Tray.RIM)


## Every paper with the player's own picture on it, painted once into one picture.
func _draw_minis() -> void:
	_minis = SubViewport.new()
	_minis.size = Vector2i(ceili(_papers.size() * MINI.x * SHARP * 0.8), ceili(MINI.y * SHARP * 0.8))
	_minis.size_2d_override = Vector2i(ceili(_papers.size() * MINI.x), int(MINI.y))
	_minis.size_2d_override_stretch = true
	_minis.disable_3d = true
	_minis.msaa_2d = Viewport.MSAA_4X
	_minis.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_minis)
	for i in _papers.size():
		var one := Postcard.new()
		one.design = CardDesign.fresh(_papers[i], "")
		one.picture = card.picture
		one.backdrop = card.backdrop
		one.clip_contents = true
		one.scale = MINI / Postcard.CARD
		one.position.x = i * MINI.x
		_minis.add_child(one)


func choose_paper(id: String) -> void:
	if id == design.paper:
		return
	_remember()
	CardDesign.set_paper(design, id)
	_did("page", 1.2)
	for b: Button in _body.find_children("*", "Button", true, false):
		b.queue_redraw()


# --- Words


func _lay_words() -> void:
	var one := item()
	_field = LineEdit.new()
	_field.placeholder_text = _said.write
	_field.max_length = CardDesign.LETTERS
	_field.custom_minimum_size.y = ROW
	_field.size_flags_horizontal = SIZE_EXPAND_FILL
	_field.add_theme_font_override("font", Paper.font("Alegreya", 700))
	_field.add_theme_font_size_override("font_size", mini(Paper.pt(20), 26))
	_field.add_theme_color_override("font_placeholder_color", Color(Paper.INK, 0.62))
	_field.text = one.text.replace("\n", " ") if one.get("k") == "words" else ""
	_field.text_changed.connect(_write)
	_field.text_submitted.connect(func(_t: String) -> void: _field.release_focus())
	_field.focus_exited.connect(func() -> void: _typing = false)
	_body.add_child(_field)
	_lay_under_words()


## Under the line are things to say, or once words are chosen, how they look.
func _lay_under_words() -> void:
	for each in _body.get_children():
		if each != _field:
			_body.remove_child(each)
			each.queue_free()
	if item().get("k") != "words":
		var parts := []
		for l: String in _lines:
			var b := _button(l, func() -> void:
				_put_words(l)
				_lay_body(), 17)
			b.size_flags_horizontal = SIZE_SHRINK_BEGIN
			b.custom_minimum_size.x = b.get_theme_font("font").get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x + 28.0
			parts.append(b)
		_body.add_child(_sliding(parts, ROW))
		return
	var hands := []
	for id: String in CardDesign.HANDS:
		var b := _button("Abc", func() -> void:
			hand = id
			_change({"hand": id})
			_lay_under_words(), 20)
		b.name = id
		b.add_theme_font_override("font", Postcard.hand(id))
		Tray.dress(b, id == item().hand)
		hands.append(b)
	_body.add_child(_row(hands))
	_body.add_child(_inks())


func _put_words(text: String) -> void:
	var n: int = design.items.filter(func(i: Dictionary) -> bool: return i.k == "words" and not i.has("auto")).size()
	var on_picture: bool = n > 0 or design.paper == "full"
	var dark: bool = on_picture or design.paper == "stars"
	if ink in CardDesign.INKS.slice(0, 2):  # Unless another colour was picked, one that can be read there.
		ink = CardDesign.INKS[1] if dark else CardDesign.INKS[0]
	_add(CardDesign.words(text, hand, ink, Vector2(180, 40 + 46 * (n % 7)) if n > 0 else CardDesign.FIRST))


## What is typed goes on the card at once. Emptied, the words are gone from it.
func _write(text: String) -> void:
	var one := item()
	if one.get("k") != "words":
		if text.strip_edges() == "":
			return
		_put_words(text)
		_typing = true
		_lay_under_words()
		return
	if not _typing:
		_remember()
		_typing = true
	if text.strip_edges() == "":
		design.items.remove_at(held)
		held = -1
		_lay_under_words()
	else:
		one.text = text
	_did("")


func _change(to: Dictionary) -> void:
	if item().is_empty():
		return
	_remember()
	_typing = false
	item().merge(to, true)
	if to.has("ink"):  # The place and the day keep their place, in the colour that was picked.
		CardDesign.own(item())
	_did()


func _inks() -> HBoxContainer:
	var parts := []
	for hex: String in CardDesign.INKS:
		var b := _bare(func() -> void:
			ink = hex
			if tab == "draw":
				rubbing = false
				_lay_body()
				_sound.call("tap", 1.0, 0.5)
			else:
				_change({"ink": hex})
			for other: Variant in parts:
				if is_instance_valid(other):
					other.queue_redraw(), Vector2(0, 44))
		b.name = "ink_" + hex
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.draw.connect(func() -> void:
			var at := b.size * 0.5
			var on: bool = hex == ink and not rubbing
			b.draw_circle(at, 17.0 if on else 14.0, Tray.RIM if on else Color(Tray.RIM, 0.5), true, -1.0, true)
			b.draw_circle(at, 13.5 if on else 13.0, Tray.DEEP if on else Color(hex), true, -1.0, true)
			b.draw_circle(at, 12.0, Color(hex), true, -1.0, true))
		parts.append(b)
	return _row(parts)


# --- Stickers


func _lay_stickers() -> void:
	if _all.is_empty():
		_all = _stickers.all()
		_all.shapes = CardDesign.SHAPES.map(func(s: String) -> String: return "shape:" + s)
	if item().get("k") == "shape":
		_body.add_child(_inks())
	else:
		var kinds := ["all"] + Stickers.KINDS.filter(func(k: String) -> bool: return not _all[k].is_empty())
		_body.add_child(_sliding(kinds.map(func(k: String) -> Button:
			var b := _button(_said.kinds[k], func() -> void:
				_kind = k
				_sound.call("tap", 1.0, 0.5)
				_lay_body(), 17)
			b.name = "kind_" + k
			b.size_flags_horizontal = SIZE_SHRINK_BEGIN
			b.custom_minimum_size.x = maxf(50.0, b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x + (17.0 if Paper.text < 1.2 else 24.0))  # Larger, the last is cut, so that it is seen that there are more.
			Tray.dress(b, k == _kind)
			return b), ROW))
	var s := ScrollContainer.new()
	s.size_flags_vertical = SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.scroll_deadzone = 10
	var grid := GridContainer.new()
	grid.columns = ACROSS
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.mouse_filter = MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	for k: String in Stickers.KINDS:
		if _kind == "all" or _kind == k:
			for id: String in _all[k]:
				grid.add_child(_sticker(id))
	s.add_child(grid)
	_body.add_child(s)


func _sticker(id: String) -> Button:
	var b := _bare(stick.bind(id), Vector2(0, 58))
	b.name = id.replace(":", "_")
	b.set_meta("sticker", id)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.mouse_filter = MOUSE_FILTER_PASS
	b.draw.connect(func() -> void:
		Tray.well(b, Rect2(Vector2.ZERO, b.size), false, b.button_pressed)
		if id.begins_with("shape:"):
			b.draw_set_transform(b.size * 0.5, 0.0, Vector2.ONE * (0.5 if id == "shape:tape" else 0.72))
			Postcard.draw_shape(b, id.get_slice(":", 1), Color(_ink_of(id)))
			return
		if not b.get_global_rect().grow(70.0).intersects(_body.get_global_rect()):
			_look_again(b)
			return
		var on := _stickers.small(id)
		if on:
			b.draw_texture_rect(on, Rect2(b.size * 0.5 - Vector2.ONE * 26.0, Vector2.ONE * 52.0), false))
	return b


## Painted when it is about to be seen, and not before.
func _look_again(b: Button) -> void:
	await get_tree().create_timer(0.12).timeout
	if is_instance_valid(b) and b.is_inside_tree():
		b.queue_redraw()


static func _ink_of(id: String) -> String:
	return {"tape": "e8c04a", "heart": "c8452f", "star": "e8c04a", "moon": "fffaf0", "sun": "e08a2c", "shell": "e08a2c", "leaf": "4f8a4a", "wave": "2f8790"}[id.get_slice(":", 1)]


## Puts one on the card, near the middle and each a little aside, so that two don't hide each other.
func stick(id: String) -> void:
	if not CardDesign.has_room(design):
		tell(_said.full)
		return
	var n: int = design.items.size()
	var at := Vector2(180, 210) + Vector2.from_angle(n * 2.4) * (26.0 + 9.0 * (n % 5))
	var turn := [-0.12, 0.08, 0.0, 0.14, -0.06][n % 5] as float
	if id.begins_with("shape:"):
		_add(CardDesign.shape(id.get_slice(":", 1), _ink_of(id), at, turn))
	else:
		_add(CardDesign.sticker(id, at, turn))
	if not item().is_empty() and item().has("ink"):
		ink = item().ink
	tell(_said.hints.held)


# --- Drawing


func _lay_draw() -> void:
	_body.add_child(_inks())
	var parts := []
	for w: float in CardDesign.WIDES:
		var b := _button("", func() -> void:
			wide = w
			rubbing = false
			_sound.call("tap", 1.0, 0.5)
			_lay_body())
		b.name = "wide_%d" % roundi(w)
		Tray.dress(b, w == wide and not rubbing)
		b.draw.connect(func() -> void: b.draw_line(Vector2(b.size.x * 0.28, b.size.y * 0.5), Vector2(b.size.x * 0.72, b.size.y * 0.5), Tray.RIM, w * 1.15, true))
		parts.append(b)
	var rub := _button(_said.rub, func() -> void:
		rubbing = not rubbing
		_sound.call("tap", 1.0, 0.5)
		_lay_body(), 17)
	Tray.dress(rub, rubbing)
	rub.size_flags_stretch_ratio = 1.6
	parts.append(rub)
	_body.add_child(_row(parts))


# --- Where everything goes ----------------------------------------------------------------------------------------


func _place() -> void:
	var keys: float = _hud.keyboard.call() if _field and _field.has_focus() else 0.0
	var typing := keys > 0.0
	_tabs.visible = not typing and not kept
	_ways.visible = not typing
	for each in _body.get_children():
		each.visible = not typing or each == _field
	var foot := keys + 8.0 if typing else _hud._safe.y + 8.0
	var tall_body := maxf(96.0, _kept_line.get_combined_minimum_size().y + 8.0) if _kept_line else BODY
	var strip := maxf(STRIP, _hint.get_line_height() * 2.0 + 4.0)
	var high := Tray.LIP + ROW + foot if typing else Tray.LIP + (ROW + 8.0 if not kept else 0.0) + tall_body + 8.0 + ROW + foot
	var top := size.y - high
	_tray.position = Vector2(0, top)
	_tray.size = Vector2(size.x, high)
	_tray.queue_redraw()
	var wide_ := size.x - Tray.PAD * 2.0
	var y := Tray.LIP
	if _tabs.visible:
		_tabs.position = Vector2(Tray.PAD, y)
		_tabs.size = Vector2(wide_, ROW)
		y += ROW + 8.0
	_body.position = Vector2(Tray.PAD, y)
	_body.size = Vector2(wide_, ROW if typing else tall_body)
	_ways.position = Vector2(Tray.PAD, high - foot - ROW)
	_ways.size = Vector2(wide_, ROW)
	var above := _hud._safe.x + 8.0
	var room := top - strip - above
	var tall := minf(room, (size.x - 28.0) * Postcard.CARD.y / Postcard.CARD.x)
	_shown.size = Vector2(tall * Postcard.CARD.x / Postcard.CARD.y, tall)
	_shown.position = Vector2((size.x - _shown.size.x) * 0.5, above + (room - tall) * 0.5)
	_desk.position = Vector2.ZERO
	_desk.size = Vector2(size.x, top - strip + 2.0)
	var aside := 88.0 if _undo.visible else 0.0
	_undo.size = Vector2(82, 44)
	_undo.position = Vector2(size.x - Tray.PAD - 82.0, top - strip + (strip - 44.0) * 0.5)
	_hint.position = Vector2(Tray.PAD, top - strip)
	_hint.size = Vector2(wide_ - aside, strip)


func _process(dt: float) -> void:
	_out = move_toward(_out, 1.0, dt * 4.0)
	modulate.a = _out
	var was := [_shown.size, _shown.position]
	_place()
	if was != [_shown.size, _shown.position]:
		_desk.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), CrabBook.PAGE)
