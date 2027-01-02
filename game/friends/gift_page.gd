class_name GiftPage
extends RefCounted
## Two trays that look alike. One shows what is in a parcel: everything in it is ticked, a touch takes a tick away, and the
## player takes what is ticked. The other is for wrapping: a touch puts something in, and how much of it is chosen under it.

const COLUMNS := 4
const HIGH := 98.0  ## Of one thing on the tray, at the usual size of words.
const GAP := 6.0

var giving: Giving
var game: Node:
	get: return giving.game
var _tiles := []
var _kinds: ChipRow  ## What kinds of things there are, once there are many. What is ticked stays so when another is looked at.
var _bag: PulledRows  ## What the things lie on. It can be pulled up.
var _title: Label
var _main: Button
var _item := {}
var _elsewhere := false
var _to := ""  ## Who the parcel is for, or "" for the friend whose home the player is at.
var _pal := {}  ## The friend it is sent to from home, or {}.
var _last: Tile  ## What was touched last, whose amount can be changed.
var _amount: Label
var _steps := []  ## The buttons for less, more and all.


## One thing on the tray.
class Tile extends Button:
	var line := {}
	var name_text := ""
	var face: Callable  ## Gives its picture, which may only be painted a little later.
	var chosen := 0  ## How many of it.
	var have := 1
	var faint := false
	var last := false
	var _picture: Texture2D
	var _bold := Paper.font("Alegreya", 700)

	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(64, roundf(HIGH - 30.0 + 30.0 * Paper.text))
		for state: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_picture = face.call()

	func _process(_dt: float) -> void:
		var now: Texture2D = face.call()
		if now != _picture:
			_picture = now
			queue_redraw()

	func _draw() -> void:
		Tray.well(self, Rect2(Vector2.ZERO, size), chosen > 0, button_pressed)
		var words := 30.0 * Paper.text
		var side := size.y - words - 6.0
		var clear := 0.4 if faint else 1.0
		if _picture:
			draw_texture_rect(_picture, Rect2((size.x - side) * 0.5, 4.0, side, side), false, Color(1, 1, 1, clear))
		var points := Paper.pt(14)
		while points > 11 and _widest(points) > size.x - 6.0:
			points -= 1
		var all := _lines(points)
		var y := size.y - words * 0.5 + points * 0.35 - 2.0 - (all.size() - 1) * points * 0.5
		for each: String in all:
			draw_string(_bold, Vector2(3.0, y), each, HORIZONTAL_ALIGNMENT_CENTER, size.x - 6.0, points, Color(Tray.RIM, lerpf(0.55, 1.0, clear)))
			y += points
		if have > 1 or chosen > 1:  # How many, in the corner of the picture.
			var n := "×%d" % (chosen if chosen > 0 else have)
			var small := Paper.pt(14)
			var wide := _bold.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
			draw_string_outline(_bold, Vector2(6.0, 6.0 + small * 0.8), n, HORIZONTAL_ALIGNMENT_LEFT, wide + 4.0, small, 5, Tray.WELL)
			draw_string(_bold, Vector2(6.0, 6.0 + small * 0.8), n, HORIZONTAL_ALIGNMENT_LEFT, wide + 4.0, small, Tray.RIM)
		if faint:
			return
		var at := Vector2(size.x - 15.0, 15.0)
		draw_circle(at, 10.0, Tray.RIM if chosen > 0 else Color(Tray.DEEP, 0.85), true, -1.0, true)
		draw_arc(at, 10.0, 0.0, TAU, 28, Tray.RIM, 1.5, true)
		if chosen > 0:
			draw_polyline(PackedVector2Array([at + Vector2(-4.5, 0.2), at + Vector2(-1.2, 3.8), at + Vector2(4.8, -3.8)]), Tray.INK, 2.6, true)

	## A name of several words takes two lines, as even as they can be.
	func _lines(points: int) -> Array:
		var parts := name_text.split(" ")
		if parts.size() == 1 or _wide(name_text, points) <= size.x - 6.0:
			return [name_text]
		var best := []
		for i in range(1, parts.size()):
			var two := [" ".join(parts.slice(0, i)), " ".join(parts.slice(i))]
			if best.is_empty() or maxf(_wide(two[0], points), _wide(two[1], points)) < maxf(_wide(best[0], points), _wide(best[1], points)):
				best = two
		return best

	func _wide(text: String, points: int) -> float:
		return _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x

	func _widest(points: int) -> float:
		return _lines(points).map(_wide.bind(points)).max()


func _init(of: Giving) -> void:
	giving = of


func is_up() -> bool:
	return is_instance_valid(_title) and game.hud._sheet != null and game.hud._sheet.is_ancestor_of(_title)


# --- What is in a parcel ------------------------------------------------------------------------------------------


func open(item: Dictionary, elsewhere := false) -> void:
	_item = item
	_elsewhere = elsewhere
	var lines := Presents.lines(item.get("gift"))
	if lines.is_empty():  # It couldn't be read, so there is nothing to choose.
		giving.take_out(item, [], elsewhere)
		return
	_tiles = lines.map(func(l: Dictionary) -> Tile:
		var t := _tile(l, Presents.many(l))
		t.chosen = t.have
		t.pressed.connect(_tick.bind(t))
		return t)
	_title = game.hud._line(Friends.say("parcel_whose", {"name": Friends.name_of(str(item.get("from", "")))}), 21)
	_main = _button("parcel_take_all", _take)
	var leave := _button("parcel_leave", _leave, 18)
	_show([game.hud._side_by_side([leave, _main], 2)], _leave)
	_count_ticks()


func _tick(t: Tile) -> void:
	t.chosen = 0 if t.chosen > 0 else t.have
	t.queue_redraw()
	game.sound.effect("tap", 1.1 if t.chosen > 0 else 0.85, 0.5)
	_count_ticks()


func _wanted() -> Array:
	return range(_tiles.size()).filter(func(i: int) -> bool: return _tiles[i].chosen > 0)


func _count_ticks() -> void:
	var n := _wanted().size()
	_main.text = Friends.say("parcel_take_it" if _tiles.size() == 1 or n == 1 else "parcel_take_all" if n == _tiles.size() else "parcel_take_some", {"n": n})
	_can(_main, n > 0)


func _take() -> void:
	var wanted := _wanted()
	if wanted.is_empty():
		return
	game.hud.close()
	giving.take_out(_item, wanted, _elsewhere)


func _leave() -> void:
	game.hud.close()
	giving.take_out(_item, [], _elsewhere)


# --- Wrapping one -------------------------------------------------------------------------------------------------


## From the satchel. With several friends here the player says first who it is for.
func begin() -> void:
	var together := giving.together
	game.hud.cloth.open = false
	if together.away.on():
		if not together.away.pal.is_empty() and not together.neighbours.can_leave():  # It says why.
			return
		_wrap_for("")
	elif together.others().size() == 1:
		_wrap_for(together.others()[0])
	elif together.hosting():
		game.hud.open_choice(Friends.say("wrap_who"), together.others().map(func(id: String) -> Array: return [together.called(id), _wrap_for.bind(id)]) + [[Friends.say("wrap_not"), game.hud.close]], game.hud.close)


## For a friend who isn't here, sent from home.
func begin_for(pal: Dictionary) -> void:
	_wrap_for("", pal)


func _wrap_for(id: String, pal := {}) -> void:
	_to = id
	_pal = pal
	_last = null
	var all := Presents.in_satchel(game.sim)
	if not all.any(func(l: Dictionary) -> bool: return l.why == ""):
		game.hud.close()
		giving.together.say("wrap_empty")
		return
	# What came or went last leads, as in the satchel, because that is most often what is being given.
	var lately := Recent.among(game.sim, all.filter(func(l: Dictionary) -> bool: return l.why == ""))
	all = lately + all.filter(func(l: Dictionary) -> bool: return l not in lately)
	_tiles = all.map(func(l: Dictionary) -> Tile:
		var t := _tile(l, int(l.have))
		t.faint = l.why != ""
		t.pressed.connect(_put_in.bind(t))
		return t)
	_title = game.hud._line(Friends.say("wrap", {"name": _whose()}), 20)
	_main = _button("wrap_give", _give)
	_amount = game.hud._line("", 17)
	_amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_amount.size_flags_vertical = Control.SIZE_FILL
	_steps = [_step("−", _change.bind(-1)), _step("+", _change.bind(1)), _step(Friends.say("wrap_all"), _change.bind(Presents.MOST_MANY))]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_steps[0], _amount, _steps[1], _steps[2]]:
		row.add_child(part)
	_show([row, game.hud._side_by_side([_button("wrap_not", game.hud.close, 18), _main], 2)], game.hud.close)
	_count_in()


func _whose() -> String:
	if not _pal.is_empty():
		return giving.together.neighbours.called(_pal)
	return giving.together.called(_to) if _to != "" else giving.together.host_name()


## The first touch puts one in, or takes out all there are of it.
func _put_in(t: Tile) -> void:
	if t.faint:
		game.sound.effect("tap", 0.7, 0.7)
		_last = null
		_count_in(Friends.say(t.line.why))
		return
	var had := t.chosen
	t.chosen = 0 if had > 0 else 1
	if had == 0 and not Presents.fits(_preview()):
		t.chosen = 0
		game.sound.effect("tap", 0.7, 0.7)
		_count_in(Friends.say("wrap_full"))
		return
	game.sound.effect("tap", 1.1 if t.chosen > 0 else 0.85, 0.5)
	_last = t if t.chosen > 0 else null
	_count_in()


func _change(by: int) -> void:
	if not is_instance_valid(_last):
		return
	var had := _last.chosen
	_last.chosen = clampi(had + by, 1, _last.have)
	if _last.chosen > had and not Presents.fits(_preview()):  # Things that differ, such as two pots, each take room.
		_last.chosen = had
		_count_in(Friends.say("wrap_full"))
		return
	game.sound.effect("tap", 1.0, 0.4)
	_count_in()


func _lines_in() -> Array:
	return _tiles.filter(func(t: Tile) -> bool: return t.chosen > 0).map(func(t: Tile) -> Dictionary:
		var line := {"kind": t.line.kind, "id": t.line.id, "many": t.chosen}
		if t.line.has("key"):
			line.key = t.line.key
		return line)


## The present as it would be sent. Everything goes back at once.
func _preview() -> Dictionary:
	return Presents.preview(game.sim, _lines_in())


func _count_in(says := "") -> void:
	for t: Tile in _tiles:
		t.queue_redraw()
	var some := is_instance_valid(_last) and _last.have > 1 and says == ""
	_amount.text = says if says != "" else Friends.say("wrap_amount", {"n": _last.chosen, "have": _last.have}) if some else Friends.say("wrap_touch") if _lines_in().is_empty() else Friends.say("wrap_in", {"n": _lines_in().size()})
	for b: Button in _steps:
		b.visible = some
	_can(_main, not _lines_in().is_empty())
	if is_up():  # Large words may take another line.
		game.hud._place_sheet.call_deferred()


func _give() -> void:
	var lines := _lines_in()
	if lines.is_empty():
		return
	var together := giving.together
	game.hud.close()
	var gift := {"kind": Presents.BUNDLE, "id": Presents.BUNDLE, "holds": lines}
	if not _pal.is_empty():
		together.neighbours.send_parcel(_pal, gift)
	elif _to != "" and together.others().has(_to) and together.hosting():
		giving.give_to(_to, gift)
	elif _to == "" and not together.away.pal.is_empty():  # Chosen now, because the friend may have come or gone meanwhile.
		together.neighbours.leave_gift(gift, -1)
	elif _to == "" and together.away.on() and together.party:
		giving.give_to(together.party.host, gift)
	else:
		together.say("wrap_gone", {"name": together._start_name(giving._name_now(_to))}, 5.0)


# --- What both are made of ----------------------------------------------------------------------------------------


func _tile(line: Dictionary, have: int) -> Tile:
	var t := Tile.new()
	var look: Dictionary = line.get("item", line)
	var dye := FurnitureModels.dye_of({"id": line.id, "skin": look.get("skin"), "look": look.get("look"), "other": look.get("other", false), "woven": look.get("woven", []), "parts": look.get("parts", [])}) if line.kind == "stored" else ""
	t.line = line
	t.have = have
	t.face = func() -> Texture2D: return game.satchel.face_of(line.kind, line.id, dye)[0]
	t.name_text = game.satchel.face_of(line.kind, line.id, dye)[1] + str({"seed": " " + Cuttings.seed_word(line.id, have), "potted": " plant" if have == 1 else " plants"}.get(line.kind, ""))
	return t


func _show(foot: Array, outside: Callable) -> void:
	_kinds = ChipRow.new()
	_kinds.lay(_tiles.map(func(t: Tile) -> Dictionary: return t.line))
	_kinds.chosen.connect(_show_kind)
	var columns := mini(_columns(), _tiles.size())
	var grid: GridContainer = game.hud._side_by_side(_tiles, columns)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	for t: Tile in _tiles:
		t.mouse_filter = Control.MOUSE_FILTER_PASS
	_bag = PulledRows.new([_kinds], grid)
	_bag.still = game.hud.still
	_bag.moved.connect(func() -> void: game.hud._place_sheet.call_deferred())
	_fit()
	if _kinds.visible:  # As wide as it is among all of them, however few there are of one kind.
		var wide: float = minf(game.hud._root.get_viewport_rect().size.x - 52.0, 440.0)
		for t: Tile in _tiles:
			t.size_flags_horizontal = Control.SIZE_FILL
			t.custom_minimum_size.x = floorf((wide - GAP * (_columns() - 1)) / _columns()) - 1.0
	game.hud.open_parts([_title, _bag] + foot, outside)


## As many side by side as in the satchel.
func _columns() -> int:
	return COLUMNS if Paper.text < 1.2 else COLUMNS - 1


## A few things have no gap under them, and many leave the friend and the parcel in view.
func _fit() -> void:
	var screen: Vector2 = game.hud._root.get_viewport_rect().size
	var seen := _tiles.filter(func(t: Tile) -> bool: return t.visible).size()
	_bag.fit(roundf(HIGH - 30.0 + 30.0 * Paper.text) + GAP, ceili(seen / float(mini(_columns(), _tiles.size()))), 2, screen.y * Cloth.HIGHEST - 200.0 * maxf(1.0, Paper.text))


func _show_kind() -> void:
	game.sound.effect("tap", 1.0, 0.5)
	for t: Tile in _tiles:
		t.visible = _kinds.shows(t.line)
	_fit()
	_bag.slide.scroll_vertical = 0


func _button(says: String, act: Callable, size := 21) -> Button:
	return game.hud._answer(Friends.say(says), act, size)


func _step(says: String, act: Callable) -> Button:
	var b: Button = game.hud._answer(says, act, 20)
	b.custom_minimum_size = Vector2(56, 46)
	b.size_flags_horizontal = Control.SIZE_FILL
	return b


func _can(b: Button, can: bool) -> void:
	b.disabled = not can
	b.modulate.a = 1.0 if can else 0.45
