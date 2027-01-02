class_name LooksPage
extends CrabBook
## How you look: your person, large, who turns under a finger, over rows of things to touch: the face, the hair, and
## what goes on them, each on a tab of its own, and a last tab that leads to the clothes.
## Everything to choose is a picture or a colour, so nobody is called anything. Whatever is touched is worn at once and kept.
## Laid out like the crab book, whose stage and buttons it uses. Something new: HeadModels, then a row in _lay().

const TABS := {"face": "Face", "hair": "Hair", "extras": "Extras", "clothes": "Clothes"}
const HEADS := 5  ## Heads side by side in the picture that all the small ones are cut from.
const DOWN := 9
const ACROSS := 6  ## Ways of wearing hair in one row.
const WIDE := 380.0  ## Room for the rows, in points, however wide the screen is.
const HIGH := 176.0  ## The rows of each tab have as much room as the most, so that the person stays as large.
## How each extra is seen in its small picture: how near, at what height, and turned how far.
const SEEN := {"freckles": [2.0, 1.22, 0.0], "hearing_aid": [1.7, 1.23, -1.15], "moustache": [1.45, 1.17, 0.0], "goatee": [1.45, 1.10, 0.0], "short_beard": [1.30, 1.12, 0.35], "full_beard": [1.30, 1.10, 0.35]}

var person := PersonModel.new()
var _looks := {}
var _stand := Node3D.new()  ## Turned by the finger. The person turns on it by themselves.
var _spin := 0.0
var _held := false
var _heads: SubViewport
var _holders: Array[Node3D] = []
var _to_draw: Array[int] = []  ## Small heads that are out of date.
var _filled := false  ## Every small head has been drawn once.
var _picks := []  ## On the tab that is open.
var _tab := "face"
var _tabs := HBoxContainer.new()
var _rows := VBoxContainer.new()
var _changed := false
var _back: Callable  ## To the page before, if there was one.


func _init(from: CrabPlay, safe: Vector2, back := Callable()) -> void:
	_back = back
	_looks = HeadModels.tidy(from.game.sim.state.get("looks"))
	super(from, "looks", safe)


func show_kinds() -> void:
	_column.add_child(_portrait())
	_heads = _view(Vector2i(HEADS, DOWN) * CELL, SubViewport.UPDATE_DISABLED)
	var camera: Camera3D = _heads.get_node("camera")
	camera.size = DOWN
	camera.look_at_from_position(Vector3(0, 41.2, 12), Vector3(0, 40, 0))
	for i in HeadModels.STYLES.size() + HeadModels.EXTRAS.size():
		var holder := Node3D.new()
		_heads.add_child(holder)
		_holders.append(holder)
	_column.add_child(_tabs)
	_rows.custom_minimum_size.y = HIGH
	_rows.add_theme_constant_override("separation", 4)
	_column.add_child(_rows)
	_lay()
	resized.connect(_fit_rows)
	_foot("", _back)


func _turn_to(tab: String) -> void:
	if tab == "clothes":
		play.close_book()
		play.game.dressing.open_clothes()
	elif tab != _tab:
		_tab = tab
		_lay()


## What lies on the tab that is open.
func _lay() -> void:
	for box: Node in [_tabs, _rows]:
		for old: Node in box.get_children():
			box.remove_child(old)
			old.queue_free()
	_picks.clear()
	_filled = false
	for id: String in TABS:
		if id == "clothes" and not play.game.dressing.can_change():
			continue
		var b := _answer(TABS[id], _turn_to.bind(id), 19 if Paper.text < 1.3 else 16)
		Tray.dress(b, id == _tab)
		_tabs.add_child(b)
	match _tab:
		"face":
			var skins := range(HeadModels.SKINS.size())
			skins.sort_custom(func(a: int, b: int) -> bool: return Color(HeadModels.SKINS[a]).get_luminance() > Color(HeadModels.SKINS[b]).get_luminance())
			_add_row(skins.map(func(i: int) -> Button: return _dot("skin", i, Color(HeadModels.SKINS[i]))))
			_add_row(HeadModels.EYES.keys().map(_eye) + [_extra("freckles")])
			_add_row(HeadModels.BEARDS.map(_extra))
		"hair":
			for from in range(0, HeadModels.STYLES.size(), ACROSS):
				_add_row(range(from, from + ACROSS).map(func(i: int) -> Button: return _head("hair", HeadModels.STYLES[i], i)))
			_add_row(HeadModels.SHADES.keys().map(func(id: String) -> Button: return _dot("shade", id, Color(HeadModels.SHADES[id]))))
		"extras":
			_add_row((HeadModels.GLASSES + ["hearing_aid"]).map(_extra))
	_fit_rows()
	_draw_again()


func _fit_rows() -> void:
	for row: Control in _rows.get_children():
		row.custom_minimum_size.x = minf(WIDE, size.x - 36.0)


func _extra(id: String) -> Button:
	return _head("extras", id, HeadModels.STYLES.size() + HeadModels.EXTRAS.find(id))


## The small heads on this tab, in the looks there are now.
func _draw_again() -> void:
	_to_draw.assign(_picks.filter(func(b: Button) -> bool: return b.has_meta("cell")).map(func(b: Button) -> int: return b.get_meta("cell")))


func _exit_tree() -> void:
	super()
	HeadModels.forget_shades()
	if _changed and play.game.person.is_inside_tree():
		play.game.dressing.show_off()


func _process(dt: float) -> void:
	super(dt)
	if not _held:
		_stand.rotation.y += _spin * dt
		_spin *= exp(-dt * 4.0)
	person.look_at_point(Vector3(0, 41.3, 4), 0.5)
	person.step(minf(dt, 0.05), false)
	if not _to_draw.is_empty():  # One in each frame, so that a touch is answered at once.
		_draw_head(_to_draw.pop_front())
		_filled = _filled or _to_draw.is_empty()
		if _to_draw.is_empty() or not _filled:  # At first each shows as soon as it is there. After that they all change together.
			_heads.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- The person ---------------------------------------------------------------------------------------------------


func _portrait() -> Control:
	var view := _view(Vector2i(840, 840), SubViewport.UPDATE_ALWAYS)
	var camera: Camera3D = view.get_node("camera")
	camera.size = 1.90
	camera.look_at_from_position(Vector3(0, 42.4, 9), Vector3(0, 40.86, 0))
	view.add_child(_stand)
	_stand.position.y = 40.0
	_stand.rotation.y = -0.22
	_stand.add_child(person)
	person.build(_look)
	_dress()
	var p := _picture(view.get_texture(), 200)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.size_flags_horizontal = Control.SIZE_FILL
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(_turn)
	p.resized.connect(func() -> void:  # As large as there is height for: there is nothing to see at the sides.
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if p.size.y > p.size.x else TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	return p


func _turn(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_held = true
		_stand.rotation.y += event.relative.x * 0.012
		_spin = clampf(event.velocity.x * 0.012, -7.0, 7.0) if not play.game.view.still else 0.0
	elif event is InputEventScreenTouch:
		_held = event.pressed
		if event.pressed:
			_spin = 0.0


## In what they have on, but for a hat, which would hide the hair.
func _dress() -> void:
	var worn := {}
	for slot: String in Wardrobe.worn(play.game.sim):
		if slot != "head":
			worn[slot] = Wardrobe.look_of(Wardrobe.worn(play.game.sim)[slot])
	person.looks = _looks
	person.dress(worn)


func _choose(what: String, id: Variant) -> void:
	if what == "extras":
		var on: Array = _looks.extras.duplicate()
		if id in on:
			on.erase(id)
		else:
			on = on.filter(func(other: String) -> bool: return not HeadModels.rules_out(other, id))
			on.append(id)
		_looks.extras = on
	elif _looks[what] == id:
		return
	else:
		_looks[what] = id
	_looks = HeadModels.tidy(_looks)
	_changed = true
	play.game.sim.state.looks = _looks.duplicate(true)
	play.game.sim.dirty = true
	play.game.sound.effect("tap", 1.0, 0.5)
	_dress()
	_be_pleased(what)
	for b: Button in _picks:
		b.queue_redraw()
	if what != "extras":
		_draw_again()


## New hair is shown off from every side, and new eyes are opened wide.
func _be_pleased(what: String) -> void:
	if what == "eyes":
		person.be_amazed(0.9)
	else:
		person.be_glad(1.2)
	if play.game.view.still:
		return
	if what == "hair":
		if person.gesture == "":
			person.play("twirl")
		return
	_stand.scale = Vector3(1.03, 0.95, 1.03)
	create_tween().tween_property(_stand, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# --- What there is to choose from ---------------------------------------------------------------------------------


func _add_row(picks: Array) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_theme_constant_override("separation", 0)
	for b: Button in picks:
		row.add_child(b)
	_rows.add_child(row)


## Something to touch. `draw` paints it, given itself and whether it is chosen.
func _pick(what: String, id: Variant, high: float, draw: Callable) -> Button:
	var b := _answer("", _choose.bind(what, id))
	b.custom_minimum_size = Vector2(0, high)
	b.set_meta("pick", [what, id])
	b.draw.connect(func() -> void: draw.call(b, id in _looks.extras if what == "extras" else _looks[what] == id))
	_picks.append(b)
	return b


## A drop of glaze.
func _dot(what: String, id: Variant, color: Color) -> Button:
	return _pick(what, id, 46, func(b: Button, chosen: bool) -> void:
		var at := b.size * 0.5
		_ring(b, at, chosen)
		b.draw_circle(at, 14.0, color.darkened(0.22), true, -1.0, true)
		b.draw_circle(at - Vector2(0, 1), 13.0, color, true, -1.0, true)
		b.draw_circle(at - Vector2(4.5, 5.5), 3.0, Color(1, 1, 1, 0.5), true, -1.0, true))


func _eye(id: String) -> Button:
	return _pick("eyes", id, 58, func(b: Button, chosen: bool) -> void:
		var at := b.size * 0.5
		_ring(b, at, chosen)
		b.draw_circle(at, 14.0, CREAM, true, -1.0, true)
		b.draw_set_transform(at, 0.0, Vector2(0.72, 1.0))
		b.draw_circle(Vector2.ZERO, 12.0, Color(HeadModels.EYES.dark), true, -1.0, true)
		if id != "dark":
			b.draw_circle(Vector2(0, 1), 9.3, Color(HeadModels.EYES[id]), true, -1.0, true)
			b.draw_circle(Vector2(0, 0.5), 4.6, Color(HeadModels.EYES.dark), true, -1.0, true)
		b.draw_set_transform(Vector2.ZERO)
		b.draw_circle(at - Vector2(3, 5), 2.6, Color.WHITE, true, -1.0, true))


func _ring(b: Button, at: Vector2, chosen: bool) -> void:
	if chosen:
		b.draw_circle(at, 18.5, THREAD, false, 2.4, true)


## A small picture of the same person with something else about them.
func _head(what: String, id: String, i: int) -> Button:
	var piece := AtlasTexture.new()
	piece.atlas = _heads.get_texture()
	piece.region = Rect2(_cell_of(i) * CELL, Vector2.ONE * CELL)
	var card := Paper.box(Color(CREAM, 0.13), 14, 2, 0)
	card.border_color = THREAD
	var made := _pick(what, id, 60, func(b: Button, chosen: bool) -> void:
		if chosen:
			b.draw_style_box(card, Rect2(Vector2(1, 1), b.size - Vector2(2, 2)))
		var side := minf(b.size.x, b.size.y) - 4.0
		b.draw_texture_rect(piece, Rect2((b.size - Vector2.ONE * side) * 0.5, Vector2.ONE * side), false))
	made.set_meta("cell", i)
	made.size_flags_stretch_ratio = 1.0 if what == "hair" else 1.45
	return made


## Where in the large picture a small one is. The extras are seen from closer, so they have empty places all round.
func _cell_of(i: int) -> Vector2:
	var extra := i - HeadModels.STYLES.size()
	return Vector2(i % HEADS, i / HEADS) if extra < 0 else Vector2(extra % 3 * 2, 4 + extra / 3 * 2)


func _draw_head(i: int) -> void:
	var looks := _looks.duplicate()
	var extra := i - HeadModels.STYLES.size()
	if extra < 0:
		looks.hair = HeadModels.STYLES[i]
		looks.extras = []
	else:
		looks.extras = [HeadModels.EXTRAS[extra]]
	var holder := _holders[i]
	for old in holder.get_children():
		old.free()
	for part: Array in HeadModels.parts(looks):
		if part[1] not in ["shut", "mouth"]:
			_look.put_mesh(part[0], holder)
	var seen: Array = [1.12, 1.29, {"ponytail": 1.05, "bun": 1.05, "braids": 0.3}.get(looks.hair, 0.45)] if extra < 0 else SEEN.get(HeadModels.EXTRAS[extra], [1.25, 1.24, 0.0])
	if looks.hair == "long" and extra < 0:
		seen = [0.98, 1.15, 0.45]
	holder.transform = Transform3D(Basis(Vector3.UP, seen[2]).scaled(Vector3.ONE * seen[0]), Vector3.ZERO)
	var at := _cell_of(i) - Vector2(HEADS * 0.5 - 0.5, DOWN * 0.5 - 0.5)
	holder.position = Vector3(0, 40, 0) + (_heads.get_node("camera") as Camera3D).basis * Vector3(at.x, -at.y, 0) - holder.basis * Vector3(0, seen[1], 0)
