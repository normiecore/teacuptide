class_name SwapPage
extends CrabBook
## Two friends exchanging things in person, over the whole screen. At the top lies what each gives, with their
## face in the corner. Below, on the tray, lies the satchel of one of them, which a touch on their side opens. It can be pulled up, as the player's own
## satchel can, and then both of them and what they give make room. A touch puts something of one's own down, or says that one would like
## something of theirs, and so does carrying it up there with a finger. What is asked for lies there faintly, for its owner
## to put down or not. Friends/swapping.gd holds this page and talks to the other phone; the rules are in core/swap.gd.

const GAP := 6.0
const TALL := 84.0  ## Of a thing in the satchel, at the usual size of words.
const SMALL := 50.0  ## Of a thing that has been put down.
const HOLD := Satchel.LIFT  ## Seconds a finger rests on a thing before it comes along.
const LOOK := 1.2  ## Seconds to look at what the other has just changed, before one can be happy with it.
const NEAR := 14.0
const FACE := 44.0
const MOST_LOW := 3  ## Rows of a satchel at first, where there is room.

var swapping: Swapping
var _mine_open := true
var _people: Array[PersonModel] = []
var _sides: Array[Button] = []
var _ticks: Array[Control] = []
var _wells: Array[Control] = []  ## What each has put down.
var _grids: Array[GridContainer] = []  ## The things in each satchel.
var _bag: PulledRows  ## What both lie on. It can be pulled up.
var _top: Control  ## Both of them and what they give, over the tray.
var _whose: Label  ## Whose satchel lies on the tray.
var _slid := false  ## A finger slid what somebody gives, so it didn't mean their satchel.
var _touched_in := -1  ## The frame in which something that lies there was touched.
var _both: Control
var _cards := [[], []]  ## Every thing in each satchel, by its place in it.
var _rows: Array[ChipRow] = []  ## The kinds of things in each satchel.
var _shown := 0  ## What was last shown, so that nothing under a finger is made anew without a reason.
var _says: Label
var _amount: HBoxContainer
var _main: Button
var _last := -1  ## What of mine was put down last, whose amount can be changed.
var _wait := 0.0
var _news := ""  ## What the other has just done, until something else happens.
var _press := {}  ## A finger on a thing: {card, at, for, lifted}.
var _ghost: TextureRect


## One thing in a satchel.
class Card extends GiftPage.Tile:
	var asks := ""  ## Said across it when somebody would like it.
	var _look_in := 0

	func _process(dt: float) -> void:
		_look_in += 1
		if (_look_in + get_index()) % 12 == 0:  # There can be hundreds.
			super(dt)

	func _draw() -> void:
		super()
		if asks != "":
			var points := maxi(11, Paper.pt(12))
			var box := Rect2(4.0, size.y - 30.0 * Paper.text - points - 7.0, size.x - 8.0, points + 6.0)
			while points > 11 and _wide(asks, points) > box.size.x - 6.0:
				points -= 1
			draw_style_box(Paper.box(Tray.RIM, 8), box)
			draw_string(_bold, Vector2(box.position.x, box.get_center().y + points * 0.33), asks, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, Tray.INK)


## One thing that has been put down, or that somebody would like to see there.
class Down extends Button:
	var face: Callable
	var many := 1
	var wished := false
	var _picture: Texture2D

	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		custom_minimum_size = Vector2.ONE * SMALL
		_picture = face.call()
		for state: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())

	func _process(_dt: float) -> void:
		var now: Texture2D = face.call()
		if now != _picture:
			_picture = now
			queue_redraw()

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, size)
		if not wished:
			Tray.well(self, box, true, button_pressed)
		if _picture:
			draw_texture_rect(_picture, box.grow(-5.0), false, Color(1, 1, 1, 0.45 if wished else 1.0))
		var font := Paper.font("Alegreya", 700)
		var says := "?" if wished else "×%d" % many if many > 1 else ""
		if says != "":
			var points := maxi(12, Paper.pt(14))
			draw_string_outline(font, Vector2(5.0, points), says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 5, Tray.WELL)
			draw_string(font, Vector2(5.0, points), says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Tray.RIM)


func _init(from: Swapping, crabs: CrabPlay, safe: Vector2) -> void:
	swapping = from
	super(crabs, "kinds", safe)


func _say(what: String, fill := {}) -> String:
	return swapping._say(what, {"name": _name()}.merged(fill))


func _name() -> String:
	return Sayings.capital(swapping.visit.called(swapping.with))


# --- Laying it out ------------------------------------------------------------------------------------------------


func _wide() -> float:
	return minf(play.game.hud._root.get_viewport_rect().size.x - 36.0, 620.0)


func show_kinds() -> void:
	_clear()
	_people.clear()
	_sides.clear()
	_ticks.clear()
	_wells.clear()
	_grids.clear()
	_rows.clear()
	_bag = null
	_cards = [[], []]
	_last = -1
	_shown = 0
	_both = _pair([_side(0), _side(1)])
	_says = _words("", 17)
	_says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if swapping.swap == null:
		_column.add_child(_both)
		_says.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_column.add_child(_says)
		_foot("swap")
		refresh()
		return
	_top = Control.new()
	_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_top)
	_amount = HBoxContainer.new()
	_amount.add_theme_constant_override("separation", 6)
	_amount.visible = false
	for each: Control in [_both, _says, _amount]:
		_top.add_child(each)
	_top.resized.connect(_share_room)
	for side in 2:
		_rows.append(ChipRow.new())
		_rows[side].chosen.connect(func() -> void:
			play.game.sound.effect("tap", 1.0, 0.5)
			_bag.slide.scroll_vertical = 0
			_shown = 0
			refresh())
		_grids.append(_grid())
	var under := VBoxContainer.new()
	under.mouse_filter = Control.MOUSE_FILTER_PASS
	under.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for g in _grids:
		under.add_child(g)
	_bag = PulledRows.new(_rows, under)
	_bag.still = play.game.view.still
	_bag.taken.connect(func() -> void: _press = {})
	var lip := MarginContainer.new()  # The rim of the tray, and the glaze it is made of, down to the foot of the screen.
	lip.add_theme_constant_override("margin_top", int(Tray.LIP) + 6)
	lip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var on_tray := VBoxContainer.new()
	on_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on_tray.add_theme_constant_override("separation", 4)
	_whose = _words("", 15)
	_whose.autowrap_mode = TextServer.AUTOWRAP_OFF
	_whose.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	on_tray.add_child(_whose)
	on_tray.add_child(_bag)
	lip.add_child(on_tray)
	lip.draw.connect(func() -> void: Tray.lay(lip, Rect2(-18.0, 0.0, lip.size.x + 36.0, get_viewport_rect().size.y - lip.global_position.y + 30.0), _bag.can_pull()))
	_bag.moved.connect(lip.queue_redraw)
	lip.item_rect_changed.connect(lip.queue_redraw)
	_column.add_child(lip)
	_foot("swap")
	_main = _answer("", _press_main)
	_ways.remove_child(_ways.get_child(0))  # The gap where Back would be: what both are waiting for lies there.
	_ways.add_child(_main)
	_ways.move_child(_main, 0)
	_main.size_flags_stretch_ratio = 2.4
	_fill(0, swapping.swap.mine)
	_open_bag(true)


## How high the tray may be: one row of what each gives and the words stay in view over it. At first there is room for more.
func _fit_bag() -> void:
	var row := _tall() + GAP
	var seen: Array = _cards[0 if _mine_open else 1].filter(func(c: Card) -> bool: return c != null and c.visible)
	var most := maxi(1, ceili(seen.size() / float(_columns())))  # A few things have no gap under them.
	var all := get_viewport_rect().size.y - _safe.x - _safe.y - 20.0
	var others := _ways.get_combined_minimum_size().y + 8.0 + 6.0 + Tray.LIP + 6.0 + _whose.get_combined_minimum_size().y + 4.0 + _bag.head()
	var room := all - others - _words_high() - 8.0 - _both.get_combined_minimum_size().y
	_bag.fit(row, most, clampi(floori((room - 2.0 * (SMALL + 4.0)) / row), 1, MOST_LOW), room)


## Two lines of words, or the buttons for how much.
func _words_high() -> float:
	return maxf(50.0, 2.0 * Paper.font("Alegreya", 700).get_height(Paper.pt(17)) + 6.0)


## High enough for what is on one, and in whole points, so that rows add up.
func _tall() -> float:
	return roundf(TALL - 30.0 + 30.0 * Paper.text)


## What the tray leaves is for what the two of them give.
func _share_room() -> void:
	var wide := _top.size.x
	_both.position = Vector2.ZERO
	_both.size = Vector2(wide, _top.size.y - _words_high() - 8.0)
	for each: Control in [_says, _amount]:
		each.position = Vector2(0.0, _top.size.y - _words_high())
		each.size = Vector2(wide, _words_high())


func _pair(of: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for each: Control in of:
		each.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		each.size_flags_stretch_ratio = 1.0
		h.add_child(each)
	return h


## What I give at the left, what my friend gives at the right, each with their face in the corner. A touch opens their satchel.
func _side(side: int) -> Button:
	var b := _answer("", func() -> void:
		if not _slid and _touched_in != Engine.get_process_frames():
			_open_bag(side == 0))
	b.button_down.connect(func() -> void: _slid = false)
	b.clip_contents = true
	Tray.dress(b)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(column)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 6)
	var face := _picture(_face(side), FACE)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name := _words(_say("you_give" if side == 0 else "they_give"), 16, CREAM, false)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name.custom_minimum_size.x = 40.0
	name.size_flags_vertical = Control.SIZE_FILL
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.max_lines_visible = 2
	name.autowrap_mode = TextServer.AUTOWRAP_WORD  # A long name is never broken: its letters get smaller.
	var bold := Paper.font("Alegreya", 700)
	var room := (_wide() - 10.0) * 0.5 - 12.0 - FACE - 24.0 - 12.0
	var points := Paper.pt(16)
	while points > 11 and Array(name.text.split(" ")).any(func(word: String) -> bool: return bold.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room):
		points -= 1
	name.add_theme_font_size_override("font_size", points)
	var tick := Control.new()  # Happy with it: the same tick as on a thing that is chosen.
	tick.custom_minimum_size.x = 24.0
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.draw.connect(func() -> void:
		if not _is_happy(side):
			return
		var at := Vector2(12.0, 12.0)
		tick.draw_circle(at, 11.0, Tray.RIM, true, -1.0, true)
		tick.draw_polyline(PackedVector2Array([at + Vector2(-5, 0.2), at + Vector2(-1.3, 4.2), at + Vector2(5.2, -4.2)]), Tray.INK, 2.8, true))
	for part: Control in [face, name, tick]:
		head.add_child(part)
	column.add_child(head)
	column.add_child(_well())
	head.custom_minimum_size.y = maxf(FACE, 2.0 * Paper.font("Alegreya", 700).get_height(Paper.pt(16)))
	b.custom_minimum_size = Vector2(80.0, 6.0 + head.custom_minimum_size.y + 4.0 + SMALL + 6.0)
	_ticks.append(tick)
	_sides.append(b)
	return b


func _face(side: int) -> Texture2D:
	var view := _view(Vector2i(168, 168), SubViewport.UPDATE_ALWAYS)
	var camera: Camera3D = view.get_node("camera")
	camera.size = 1.12
	camera.look_at_from_position(Vector3(0, 42.0, 9), Vector3(0, 41.30, 0))
	var person := PersonModel.new()
	view.add_child(person)
	person.position.y = 40.0
	person.rotation.y = 0.35 if side == 0 else -0.35  # Towards each other.
	person.build(_look)
	var card: Dictionary = Friends.tidy_card(swapping.visit._me(), play.game.sim) if side == 0 else swapping.visit._card(swapping.with)
	person.looks = card.looks
	person.dress(card.worn, card.rosy)
	_people.append(person)
	return view.get_texture()


## What somebody gives. It slides when there is more than there is room for.
func _well() -> Control:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.scroll_deadzone = 12
	s.custom_minimum_size.y = SMALL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	s.scroll_started.connect(func() -> void: _slid = true)
	var g := HFlowContainer.new()
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	s.add_child(g)
	_wells.append(g)
	return s


func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = _columns()
	g.add_theme_constant_override("h_separation", int(GAP))
	g.add_theme_constant_override("v_separation", int(GAP))
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	return g


func _columns() -> int:
	return clampi(int(_wide() / (84.0 * Paper.text)), 3, 7)


## The things of one satchel, each in its place. What this game doesn't know isn't shown.
func _fill(side: int, lines: Array) -> void:
	var grid := _grids[side]
	var wide := floorf((_wide() - (_columns() - 1) * GAP) / _columns())
	for i in range(_cards[side].size(), lines.size()):
		if lines[i].is_empty():
			_cards[side].append(null)
			continue
		var c := Card.new()
		_dress(c, lines[i])
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.pressed.connect(_touch.bind(side, i))
		_cards[side].append(c)
		grid.add_child(c)
		c.size_flags_horizontal = Control.SIZE_FILL
		c.custom_minimum_size = Vector2(wide, _tall())


func _dress(c: Card, line: Dictionary) -> void:
	c.line = line
	c.have = line.have
	c.face = _face_of(line)
	c.name_text = _called(line, line.have)


func _face_of(line: Dictionary) -> Callable:
	var look: Dictionary = line.get("item", line)
	var dye := FurnitureModels.dye_of({"id": line.id, "skin": look.get("skin"), "look": look.get("look"), "other": look.get("other", false), "woven": look.get("woven", [])}) if line.kind == "stored" else ""
	return func() -> Texture2D: return play.game.satchel.face_of(line.kind, line.id, dye)[0]


func _called(line: Dictionary, many := 1) -> String:
	return play.game.satchel.face_of(line.kind, line.id)[1] + str({"seed": " " + Cuttings.seed_word(line.id, many), "potted": " plant" if many == 1 else " plants"}.get(line.kind, ""))


# --- What the player does -----------------------------------------------------------------------------------------


func _open_bag(mine: bool) -> void:
	if swapping.swap == null:
		return
	_mine_open = mine
	_shown = 0
	_bag.slide.scroll_vertical = 0
	_whose.text = _say("mine" if mine else "theirs")
	for side in 2:
		_grids[side].visible = (side == 0) == mine
		Tray.dress(_sides[side], (side == 0) == mine)
		_sides[side].add_theme_stylebox_override("hover", _sides[side].get_theme_stylebox("normal"))  # So large a thing would look faded after each touch.
	refresh()


## A touch on something in a satchel. Mine goes down, or comes back. Theirs is asked for, or not after all.
func _touch(side: int, i: int) -> void:
	var swap := swapping.swap
	if swap == null or swapping.is_changing_hands() or not _press.is_empty() and _press.lifted:
		return
	_news = ""
	if side == 1:
		_wish(i, not i in swap.ask)
		return
	if i in swap.unknown:
		_refuse("not_known")
		return
	_put(i, 0 if swap.give.has(i) else 1)


func _put(i: int, many: int) -> void:
	var swap := swapping.swap
	if not swap.set_give(play.game.sim, i, many):
		_refuse("full")
		return
	_last = i if swap.give.has(i) else -1
	play.game.sound.effect("tap", 1.1 if many > 0 else 0.85, 0.5)
	swapping.changed()
	refresh()


func _refuse(what: String) -> void:
	play.game.sound.effect("tap", 0.7, 0.7)
	_last = -1
	_news = _say(what)
	refresh()


func _wish(i: int, on: bool) -> void:
	var swap := swapping.swap
	_last = -1
	swap.set_ask(i, on)
	play.game.sound.effect("tap", 1.1 if on else 0.85, 0.5)
	if i in swap.ask:
		_news = _say("you_ask", {"thing": _called(swap.theirs[i]).to_lower()})
	swapping.changed()
	refresh()


func _press_main() -> void:
	var swap := swapping.swap
	if swap == null or swapping.is_changing_hands() or _wait > 0.0:
		return
	_news = ""
	_last = -1
	swap.be_happy(not swap.am_happy())
	if swap.am_happy():
		_people[0].be_glad(2.0)
	swapping.changed()
	if swapping.page == self:  # And it isn't over already.
		refresh()


# --- What the other does ------------------------------------------------------------------------------------------


func their_bag_came() -> void:
	if _grids.size() == 2:
		_fill(1, swapping.swap.theirs)
		refresh()


func they_did(changed: bool, happy: bool) -> void:
	if _grids.size() < 2:
		return
	var swap := swapping.swap
	if changed:
		_wait = LOOK
		_news = _say("changed_it")
		play.game.sound.effect("tap", 0.95, 0.6)
	elif happy:
		_news = ""
		_people[1].be_glad(2.0)
		play.game.sound.effect("tap", 1.25, 0.6)
	var wished := swap.asked.filter(func(i: int) -> bool: return not _cards[0][i].asks != "" and not swap.give.has(i))
	if not changed and not wished.is_empty():
		_news = _say("they_ask", {"thing": _called(swap.mine[wished[0]]).to_lower()})
	refresh()


func _is_happy(side: int) -> bool:
	var swap := swapping.swap
	return swap != null and (swap.am_happy() if side == 0 else swap.are_they_happy())


# --- Showing it as it is ------------------------------------------------------------------------------------------


func refresh() -> void:
	var swap := swapping.swap
	if swap == null:
		_says.text = _say("asked")
		return
	if _grids.size() < 2:
		return
	var now := hash([swap.mine.size(), swap.theirs.size(), swap.give, swap.get_back, swap.ask, swap.asked, swap.unknown, swap.am_happy(), swap.are_they_happy(), swapping.is_changing_hands(), _mine_open, _news, _last, _wait > 0.0])
	if now == _shown:
		return
	_shown = now
	for t in _ticks:
		t.queue_redraw()
	for side in 2:
		_rows[side].lay([swap.mine, swap.theirs][side].filter(func(l: Dictionary) -> bool: return not l.is_empty()))
		_rows[side].visible = _rows[side].visible and (side == 0) == _mine_open
	_show_cards(0, swap.mine, swap.give, swap.asked)
	_show_cards(1, swap.theirs, swap.get_back, swap.ask)
	_fit_bag()
	_show_well(0, swap.mine, swap.give, swap.asked)
	_show_well(1, swap.theirs, swap.get_back, swap.ask)
	_show_amount()
	_says.text = _words_now()
	_says.visible = not _amount.visible
	var busy := swapping.is_changing_hands()
	_main.text = _say("busy" if busy else "not_yet" if swap.am_happy() else "happy")
	_size_main()
	Tray.dress(_main, swap.is_anything() and not swap.am_happy() and not busy)
	_can(_main, swap.is_anything() and not busy and _wait <= 0.0)


## Large words stay on one line beside Close.
func _size_main() -> void:
	var room: float = _wide() - _ways.get_child(1).get_combined_minimum_size().x - 32.0
	var points := Paper.pt(21)
	while points > 14 and Paper.font("Alegreya", 700).get_string_size(_main.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room:
		points -= 1
	_main.add_theme_font_size_override("font_size", points)


func _can(b: Button, can: bool) -> void:
	b.disabled = not can
	b.modulate.a = 1.0 if can else 0.5


func _words_now() -> String:
	var swap := swapping.swap
	if swapping.is_changing_hands():
		return ""
	if _news != "":
		return _news
	if not swap.has_their_bag():
		return _say("coming")
	if swap.am_happy():
		return _say("waiting")
	if swap.are_they_happy() and swap.is_anything():
		return _say("they_are_happy")
	if swap.is_anything():
		return _say("both")
	if not _mine_open:
		return _say("touch_theirs" if not swap.theirs.is_empty() else "theirs_empty")
	return _say("touch_mine" if not swap.mine.is_empty() else "mine_empty")


func _show_cards(side: int, lines: Array, down: Dictionary, wished: Array) -> void:
	for i: int in _cards[side].size():
		var c: Card = _cards[side][i]
		if c == null:
			continue
		c.visible = _rows[side].shows(lines[i])
		var asks: String = _say("wished") if i in wished and not down.has(i) else ""
		var faint: bool = side == 0 and i in swapping.swap.unknown
		if c.chosen != down.get(i, 0) or c.asks != asks or c.faint != faint:
			c.chosen = down.get(i, 0)
			c.asks = asks
			c.faint = faint
			c.queue_redraw()


func _show_well(side: int, lines: Array, down: Dictionary, wished: Array) -> void:
	var g := _wells[side]
	for old: Node in g.get_children():
		g.remove_child(old)
		old.queue_free()
	for i: int in down.keys() + wished.filter(func(w: int) -> bool: return not down.has(w)):
		var d := Down.new()
		d.face = _face_of(lines[i])
		d.wished = not down.has(i)
		d.many = down.get(i, 1)
		d.pressed.connect(_touch_down.bind(side, i))
		g.add_child(d)


## A touch on something that lies there. Mine: how much of it, or put it down if they'd like it. Theirs: what it is.
func _touch_down(side: int, i: int) -> void:
	_touched_in = Engine.get_process_frames()
	var swap := swapping.swap
	if swapping.is_changing_hands():
		return
	_news = ""
	play.game.sound.effect("tap", 1.0, 0.5)
	if side == 0 and swap.give.has(i):
		_last = i
	elif side == 0:
		_touch(0, i)
		return
	else:
		_last = -1
		_news = _called(swap.theirs[i], swap.get_back.get(i, 1)) + (" ×%d" % swap.get_back[i] if swap.get_back.get(i, 1) > 1 else "")
	refresh()


## How much of the last thing, in place of the words.
func _show_amount() -> void:
	var swap := swapping.swap
	for old: Node in _amount.get_children():
		_amount.remove_child(old)
		old.queue_free()
	_amount.visible = _last >= 0 and swap.give.has(_last) and not swapping.is_changing_hands()
	if not _amount.visible:
		return
	var i := _last
	var have: int = swap.mine[i].have
	var now: int = swap.give[i]
	var about := _words((_say("amount", {"n": now, "have": have}) + "\n" if have > 1 else "") + _called(swap.mine[i], now), 16)
	about.size_flags_vertical = Control.SIZE_EXPAND_FILL
	about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if have == 1:
		_amount.add_child(about)
		_amount.add_child(_step(_say("take_back"), _put.bind(i, 0)))
		return
	_amount.add_child(_step("−", _put.bind(i, now - 1)))
	_amount.add_child(about)
	_amount.add_child(_step("+", _put.bind(i, mini(now + 1, have))))
	_amount.add_child(_step(Friends.say("wrap_all"), _put.bind(i, have)))


func _step(says: String, act: Callable) -> Button:
	var b := _answer(says, act, 20)
	b.custom_minimum_size = Vector2(54, 46)
	b.size_flags_horizontal = Control.SIZE_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _process(dt: float) -> void:
	super(dt)
	for person in _people:
		person.step(minf(dt, 0.05), false)
	if _wait > 0.0:
		_wait -= dt
		if _wait <= 0.0 and swapping.swap:
			refresh()
	if not _press.is_empty() and not _press.lifted:
		_press.for += dt
		if _press.for > HOLD:
			_lift()


# --- Carrying something up there ----------------------------------------------------------------------------------


## A finger that rests on a thing picks it up, and so does one that pulls where there is nothing to slide.
func _input(event: InputEvent) -> void:
	if swapping.swap == null or _grids.size() < 2 or swapping.is_changing_hands():
		return
	if event is InputEventScreenTouch and event.pressed:
		_press = {}
		if not _bag.slide.get_global_rect().has_point(event.position):
			return
		var side := 0 if _mine_open else 1
		for i: int in _cards[side].size():
			var c: Card = _cards[side][i]
			if c and c.visible and not c.faint and c.get_global_rect().has_point(event.position):
				_press = {"side": side, "i": i, "at": event.position, "now": event.position, "for": 0.0, "lifted": false, "index": event.index}
				return
	elif _press.is_empty():
		return
	elif event is InputEventScreenDrag and event.index == _press.index:
		_press.now = event.position
		if _press.lifted:
			_ghost.position = _press.now - _ghost.size * Vector2(0.5, 0.8)
			get_viewport().set_input_as_handled()
		elif event.position.distance_to(_press.at) > NEAR:
			var by: Vector2 = event.position - _press.at
			if absf(by.x) > absf(by.y):  # Up and down pulls the tray, or slides what lies on it.
				_lift()
			else:
				_press = {}
	elif event is InputEventScreenTouch and event.index == _press.index:
		var was := _press
		if was.lifted:
			get_viewport().set_input_as_handled()
			_put_ghost_away()
			if event.position.y < _says.get_global_rect().position.y:
				_press = {}
				_news = ""
				if was.side == 1:
					_wish(was.i, true)
				elif not swapping.swap.give.has(was.i):
					_put(was.i, 1)
				else:
					_last = was.i
					refresh()
		_let_go.call_deferred()
	elif _press.lifted and event is InputEventMouse:
		get_viewport().set_input_as_handled()


func _let_go() -> void:
	_press = {}


func _lift() -> void:
	_press.lifted = true
	_bag.leave()
	var c: Card = _cards[_press.side][_press.i]
	c.disabled = true  # It is no touch any more.
	c.set_deferred("disabled", false)
	play.game.buzz(0.15)
	_put_ghost_away()
	_ghost = _picture(c.face.call(), 78.0)
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ghost)
	_ghost.size = Vector2.ONE * 78.0
	_ghost.position = _press.now - _ghost.size * Vector2(0.5, 0.8)


func _put_ghost_away() -> void:
	if is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
