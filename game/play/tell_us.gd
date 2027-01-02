class_name TellUs
extends Node
## Tell us, at the bottom of Settings in test versions: a picture of the game, what somebody wrote, and the report of Test
## this phone. They see all of it first, and can leave out the picture and the report. Nothing goes before they touch Send it.
## data/privacy.json says what goes, so nothing may be added here without new words there. The site's half is not in this
## repository.

const MOST := 1500  ## Letters.
const WIDE := 700  ## Dots across the picture that goes. A whole screen of a new phone is three times as much as is needed.
const HEAVY := 150000  ## Bytes. A busier picture is pressed harder.

var game: Node
var picture: Image  ## The game as it was when the cog was touched, without Settings over it.
var typed := ""  ## Kept while the game is open, so that closing the page or a lost signal loses nothing.
var with_picture := true
var with_report := true
var eye: Callable = _last_drawn  ## A test, which draws nothing, gives a picture of its own.
var _id := ""  ## Of this note, so that one sent twice is kept once. By chance, and a new one each time.
var _post := ReportPost.new()
var _waiting: Control
var _field: TextEdit
var _says: Label
var _rest: Array[Control] = []  ## What makes room while somebody writes.


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	add_child(_post)


static func on() -> bool:
	return ProjectSettings.get_setting("shellbound/test_version", false)


func _last_drawn() -> Image:
	return null if DisplayServer.get_name() == "headless" else game.get_viewport().get_texture().get_image()


## The cog was touched. What was drawn last is still there, and Settings isn't in it yet.
func look() -> void:
	if not on():
		return
	picture = eye.call()
	if picture == null or picture.is_empty():
		picture = null
		return
	picture.convert(Image.FORMAT_RGB8)
	var less := minf(1.0, WIDE / float(mini(picture.get_width(), picture.get_height())))
	if less < 1.0:
		picture.resize(roundi(picture.get_width() * less), roundi(picture.get_height() * less), Image.INTERPOLATE_BILINEAR)


func open_page() -> void:
	var words: Dictionary = game.words.tell_us
	var hud: Hud = game.hud
	_rest = []
	var beside := VBoxContainer.new()
	beside.add_theme_constant_override("separation", 4)
	beside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	beside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field = _new_field(words.asks)
	beside.add_child(_field)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if picture:
		var small := _small(ImageTexture.create_from_image(picture))
		small.pressed.connect(_show_large)
		row.add_child(small)
		_rest.append(small)
		beside.add_child(_tick(words.picture, with_picture, func(yes: bool) -> void:
			with_picture = yes
			small.modulate.a = 1.0 if yes else 0.3))
		small.modulate.a = 1.0 if with_picture else 0.3
	var phone := HBoxContainer.new()
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.add_child(_tick(words.report, with_report, func(yes: bool) -> void: with_report = yes))
	var read: Button = hud._answer(words.read, _read, 17)
	read.set_meta("bare", true)
	read.custom_minimum_size = Vector2(56, 46)
	read.size_flags_horizontal = Control.SIZE_SHRINK_END
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		read.add_theme_color_override(state, Hud.CREAM)
	read.draw.connect(func() -> void:  # Underlined, because it only shows something.
		var under := read.size.y * 0.5 + Paper.pt(17) * 0.62
		read.draw_line(Vector2(2, under), Vector2(read.size.x - 2, under), Hud.CREAM, 1.4))
	phone.add_child(read)
	beside.add_child(phone)
	_says = hud._line(words.only if picture else words.nothing_yet, 14)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	beside.add_child(_says)
	_rest.append_array(beside.get_children().slice(1))
	row.add_child(beside)
	var close: Button = hud._answer(words.close, hud.close, 20)
	var go: Button = hud._answer(words.send, send, 20)
	_bright(go)
	var ways := hud._side_by_side([close, go], 2)
	_rest.append(ways)
	var done: Button = hud._answer(words.done, _put_keyboard_away, 20)
	done.visible = false
	_field.focus_entered.connect(_make_room.bind(true, done))
	_field.focus_exited.connect(_make_room.bind(false, done))
	hud.open_parts([hud._line(words.title), row, ways, done], func() -> void:
		if _field.has_focus():  # A touch on the world puts the keyboard away first.
			_put_keyboard_away()
		else:
			hud.close())
	hud._sheet.set_meta("naming", true)  # Nobody's errand shuts it.


func _read() -> void:
	game.hud.open_note(game.gauge.report(true), [[game.words.tell_us.back, open_page]])


## Over the keyboard there is only room for what is being written.
func _make_room(writing: bool, done: Button) -> void:
	for part in _rest:
		if is_instance_valid(part):
			part.visible = not writing
	done.visible = writing
	game.hud._place_sheet.call_deferred()


func _put_keyboard_away() -> void:
	_field.release_focus()
	DisplayServer.virtual_keyboard_hide()


func _new_field(asks: String) -> TextEdit:
	var field := TextEdit.new()
	field.placeholder_text = asks
	field.text = typed
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	field.context_menu_enabled = false
	field.custom_minimum_size = Vector2(0, 44.0 + 72.0 * Paper.text)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_override("font", Paper.font("Alegreya", 700))
	field.add_theme_font_size_override("font_size", Paper.pt(18))
	field.add_theme_color_override("font_color", Paper.INK)
	field.add_theme_color_override("caret_color", Paper.WARM)
	field.add_theme_color_override("font_placeholder_color", Color(Paper.INK, 0.62))
	for state: String in ["normal", "focus"]:
		field.add_theme_stylebox_override(state, Paper.box(Color("fffaf0"), 12, 2))
	field.text_changed.connect(func() -> void:
		if field.text.length() > MOST:
			var line := field.get_caret_line()
			var column := field.get_caret_column()
			field.text = field.text.left(MOST)
			field.set_caret_line(line)
			field.set_caret_column(column)
		typed = field.text)
	return field


## The picture in little, in a cream frame. A touch shows it large.
func _small(shown: Texture2D) -> Button:
	var b := Button.new()
	var inside := Vector2(shown.get_size())
	inside *= minf(104.0 / inside.x, 222.0 / inside.y)
	b.custom_minimum_size = inside + Vector2.ONE * 6.0
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = ""
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, Paper.box(Tray.RIM, 8))
	b.draw.connect(func() -> void: b.draw_texture_rect(shown, Rect2(Vector2.ONE * 3.0, inside), false))
	b.set_meta("says", "picture")
	return b


func _show_large() -> void:
	var shown := TextureRect.new()
	shown.texture = ImageTexture.create_from_image(picture)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shown.custom_minimum_size.y = game.get_viewport().get_visible_rect().size.y * 0.66
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hud.open_parts([shown, game.hud._answer(game.words.tell_us.back, open_page, 20)], open_page)


## A box with or without a tick, and its words. All of it can be touched.
func _tick(says: String, now: bool, changed: Callable) -> Button:
	var b := Button.new()
	var bold := Paper.font("Alegreya", 700)
	var points := Paper.pt(17)
	b.text = says
	b.toggle_mode = true
	b.button_pressed = now
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.set_meta("bare", true)
	b.custom_minimum_size = Vector2(0, 46)  # The page is drawn a little smaller with the largest words.
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var room := StyleBoxEmpty.new()
	room.content_margin_left = 34.0
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, room)
	b.add_theme_font_override("font", bold)
	b.add_theme_font_size_override("font_size", points)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Hud.CREAM)
	b.draw.connect(func() -> void:
		var box := Rect2(0, b.size.y * 0.5 - 13.0, 26, 26)
		b.draw_style_box(Paper.box(Tray.RIM if b.button_pressed else Tray.WELL, 7, 0 if b.button_pressed else 2), box)
		if b.button_pressed:
			Glyphs.mark(b, "tick", box.get_center(), 8.0, Tray.INK, Tray.RIM))
	b.toggled.connect(func(yes: bool) -> void:
		game.sound.play("tap")
		changed.call(yes)
		b.queue_redraw())
	return b


## The one that does what the page is for.
func _bright(b: Button) -> void:
	b.set_meta("bare", true)
	for state: String in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(state, Paper.box(Tray.RIM, 13))
	for state: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, Paper.box(Tray.RIM.darkened(0.07), 13))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Tray.INK)


# --- Sending --------------------------------------------------------------------------------------------------------


## All that goes, and nothing else.
func note() -> Dictionary:
	if _id == "":
		_id = Crypto.new().generate_random_bytes(16).hex_encode()
	var out := {"id": _id, "words": typed.strip_edges()}
	if picture and with_picture:
		var pressed := picture.save_jpg_to_buffer(0.75)
		if pressed.size() > HEAVY:
			pressed = picture.save_jpg_to_buffer(0.5)
		out.picture = Marshalls.raw_to_base64(pressed)
	if with_report:
		out.report = game.gauge.report(true)
	return out


func send() -> void:
	var words: Dictionary = game.words.tell_us
	if typed.strip_edges() == "" and not (picture and with_picture):
		_says.text = words.empty if picture else words.empty_words
		return
	var hud: Hud = game.hud
	hud.open_choice(ReportPost.SENDING, [[words.close, hud.close]])
	_waiting = hud._sheet
	await get_tree().process_frame  # So that the words are on the screen before the picture is pressed.
	_post.send_to(ReportPost.notes_to, note(), _on_sent)


func _on_sent(arrived: bool) -> void:
	var words: Dictionary = game.words.tell_us
	var hud: Hud = game.hud
	if arrived:
		typed = ""
		_id = ""
	if not is_instance_valid(_waiting) or hud._sheet != _waiting:  # They have gone back to playing.
		hud.say(words.thanks if arrived else words.not_sent_later, 5.0)
	elif arrived:
		hud.open_choice(words.thanks, [[words.close, hud.close]])
	else:
		hud.open_choice(words.not_sent, [[words.again, send], [words.back, open_page]])
