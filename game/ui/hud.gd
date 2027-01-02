class_name Hud
extends CanvasLayer
## The little that is drawn flat over the world: words with no box, place names on the sky, one satchel and the cloth
## that unrolls from it. It never changes the game itself.

const CREAM := Color("fff4dc")
const INK := Color("1d3a52")
const NIGHT := Color("0d2230")
const THREAD := Color("efd49c")
const AMBER := Color("a4511b")  ## Thread, for words on a pale sky.
const SATCHEL := 92.0

var thumbs := {}:  ## Picture of each thing, by ID. All of them come at once, while the game opens.
	set(all):
		thumbs = all
		note.thumbs = all
var satchel := TextureRect.new()
var cloth := Cloth.new()
var dark := 0.0  ## Names on the sky are ink by day and cream by night.
var no_sky := false  ## Sea, land or trees are behind the hint, and no sky.
var _sea := 0.0  ## Follows it, 0 to 1.
var under := 0.0  ## How high the tray for ground stands, for what is said above it.
var beside := 0.0  ## What the Build button takes up beside the satchel.
var building := false  ## The tray for ground is out, and takes the place of the satchel and the line at the top.
var eager := false  ## Something that belongs in the satchel is being carried, so it opens to take it.
var labels_on := false  ## For players who would rather have things named.
var _root := Control.new()
var _names := {}
var _labels := {}
var tells := ""  ## The one of those names that opens a page when it is touched. It has dots under it.
var _does: Label  ## What a touch does, under one of the names.
var _said := NamedLabel.new()
var _said_left := 0.0
var _unread := false  ## Said while something was open over it. Its time begins once that has gone.
var _who := Label.new()  ## Whose words those are, if they are somebody's.
var dial := SkyDial.new()
var _dial_on := false
var arrived := PlaceName.new()  ## The name of a place, large, as they come to it.
var note := GuideNote.new()  ## What stands round the goal: a face, the place, and what comes next.
const COG := 44.0
var cog := Control.new()  ## Settings, top right.
const COG_FAINT := 0.45  ## How much of it is left during a small quiet thing. It can still be touched.
var cog_wants := 0.0  ## Above 0 while Nipper is pointing it out.
var _cog_turn := 0.0
var meal := MealSign.new()  ## The bowl on the satchel while a meal does good.
var way_home := WayHome.new()  ## Under the cog, on a beach.
var _goal := NamedLabel.new()  ## The one thing worth doing now, small and out of the way.
var _goal_want := ""
var _goal_about := {}  ## The same as a row of the note: key, text, kind, have, need.
var _goal_on := ""  ## What _goal is showing, with its count.
var _goal_shift := 0.0
var _goal_glow := 0.0  ## It warms for a moment when what it asked for has been done.
var _got := Label.new()  ## What was just picked up, beside the satchel it goes into. It never talks over anybody.
var _got_left := 0.0
const GOT_LINES := 3
const FAINT := 0.5  ## How much of it there is under words that only pass.
var _foot := TextureRect.new()  ## A soft darkening low on the screen, under words.
var _satchel_on := false
var _bump := 0.0
var _sheet: VBoxContainer
var _page: Control  ## The crab book, while it is open.
var _dish := Control.new()  ## The tray under a sheet, unless the sheet is what somebody says.
var _dish_out := 0.0
var _dish_top := 0.0  ## Where its rim is on the screen once it is out.
var _closer := Control.new()  ## The button over the corner of whatever tray is out.
var _pull_from := Vector2.INF  ## Where a finger went down on that tray.
var _pull_finger := -1
var _catch := Control.new()  ## Takes touches while a sheet of words is open.
var _outside := Callable()
var player_head := func() -> Rect2: return Rect2()  ## Where that is on the screen, or nothing.
var _goal_laid := []  ## What _goal_wide was worked out for.
var _goal_wide := 0.0
var lifted := 0.0  ## How much higher words stand while there are two buttons under them (play/pastimes.gd).
var over_button := 0.0  ## And while a walk can be turned back (ui/crab_button.gd).
var _aside: Bubble  ## The same words as _said, over the head of whoever was touched, while that can be seen.
var touched_at := Vector2.ZERO  ## Where the last touch outside a sheet was.
var _fresh := 0.0  ## Seconds in which a sheet that has just opened hears no touch. It may be the second of two quick ones.
var _reading: Credits  ## The credits or the privacy page, while one is over Settings.
var _clear := Rect2i()  ## What the phone last said is clear of its camera and corners, in its own dots.
var _safe := Vector2.ZERO  ## Top and bottom space kept clear of the notch and home bar.
var left_hand := false:  ## The satchel and what goes with it are at the left thumb.
	set(yes):
		left_hand = yes
		Tray.left = yes
var still := false  ## The player wants less movement, so cloths are simply there.
var hushed := false  ## Someone is sitting quietly. Words wait, and only the last of them is kept.
var goal_gone := 0.0  ## How far the guide has faded because of that, or for a small quiet thing being done.
var kept := []  ## That one: the words, for how long and whose.
var keyboard := _keyboard_now  ## How much of the screen the phone's keyboard covers. A test puts its own here.
var _over_keys := 0.0
var notch := Vector2.ZERO  ## What to keep clear instead, for pictures of how it looks on an iPhone.
var looking := false  ## Something is looked at from afar, and any touch goes back. Nothing else is on offer.
var framing := false  ## A postcard is being made. Everything drawn over the world waits, and so do any words.
var _fps := Label.new()  ## Shown in test versions only.


func _ready() -> void:
	layer = 5
	_root.theme = Paper.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = [0.0, 0.32, 1.0]
	g.gradient.colors = [Color(NIGHT, 0.0), Color(NIGHT, 0.60), Color(NIGHT, 0.80)]
	g.fill_to = Vector2(0, 1)
	g.width = 4
	g.height = 128
	_foot.texture = g
	_foot.stretch_mode = TextureRect.STRETCH_SCALE
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot.modulate.a = 0.0
	_root.add_child(_foot)
	_words(_said, 17)
	_said.add_theme_constant_override("outline_size", 5)  # Legible over a bright beach without darkening it much.
	_said.add_theme_color_override("font_outline_color", Color(NIGHT, 0.62))
	_said.add_theme_constant_override("line_spacing", -1)
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_said.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_said.modulate.a = 0.0
	_root.add_child(cloth)
	_root.add_child(_said)
	_words(_who, 14, THREAD)
	_who.add_theme_constant_override("outline_size", 5)
	_who.add_theme_color_override("font_outline_color", Color(NIGHT, 0.62))
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_who.modulate.a = 0.0
	_root.add_child(_who)
	_words(_goal, 19)
	_goal.add_theme_constant_override("outline_size", 6)
	_goal.add_theme_constant_override("line_spacing", -4)
	_goal.add_theme_color_override("font_outline_color", Color(NIGHT, 0.62))
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal.modulate.a = 0.0
	_root.add_child(note)  # Its strip lies under the words.
	_root.add_child(arrived)
	_root.add_child(_goal)
	_goal.dotted = true
	note.goal = _goal
	note.thumbs = thumbs
	_words(_got, 18)
	_got.add_theme_constant_override("outline_size", 6)
	_got.add_theme_color_override("font_outline_color", Color(NIGHT, 0.62))
	_got.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_got.modulate.a = 0.0
	_root.add_child(_got)
	dial.modulate.a = 0.0
	_root.add_child(dial)
	cog.size = Vector2.ONE * COG
	cog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cog.modulate.a = 0.0
	cog.draw.connect(_draw_cog)
	_root.add_child(cog)
	_root.add_child(way_home)
	satchel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	satchel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	satchel.size = Vector2.ONE * SATCHEL
	satchel.pivot_offset = Vector2(46, 80)
	satchel.modulate.a = 0.0
	_root.add_child(satchel)
	_root.add_child(meal)
	_catch.set_anchors_preset(Control.PRESET_FULL_RECT)
	_catch.visible = false
	_catch.gui_input.connect(func(e: InputEvent) -> void:
		# A touch arrives twice, as itself and as a mouse click, and would skip every other line. Only the click counts.
		# It is answered once both have been, or the second would go to the garden behind.
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and _sheet and _fresh <= 0.0:
			if not (_dish.visible and e.global_position.y > _dish_top):  # Between two answers is not outside.
				touched_at = e.global_position
				_touch_outside.call_deferred(_sheet.get_instance_id()))
	_root.add_child(_catch)
	for part: Control in [_dish, _closer]:
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.visible = false
		_root.add_child(part)
	_dish.draw.connect(func() -> void: Tray.lay(_dish, Rect2(0, 0, _dish.size.x, _dish.size.y - _dish_top + 30.0), _pulls()))
	_closer.draw.connect(func() -> void: Glyphs.closer(_closer, Vector2.ZERO, "down"))
	_words(_fps, 13)
	_fps.modulate.a = 0.8
	_fps.visible = ProjectSettings.get_setting("shellbound/test_version", false)
	_root.add_child(_fps)
	get_viewport().size_changed.connect(_layout)
	visibility_changed.connect(_seen_again)
	_layout()


## Something drawn over the world and over the cloth, but behind any words.
func lay_over_cloth(what: Control) -> void:
	_root.add_child(what)
	_root.move_child(what, cloth.get_index() + 1)


func _touch_outside(sheet: int) -> void:
	if _sheet and _sheet.get_instance_id() == sheet and _outside.is_valid():
		_outside.call()


func _words(l: Label, size: int, color := CREAM) -> void:
	l.add_theme_font_override("font", Paper.font("Alegreya", 700))
	l.add_theme_font_size_override("font_size", Paper.pt(size))
	l.set_meta("size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Where the hint starts, on the screen.
func hint_at() -> Vector2:
	return _goal.position + Vector2(60, 12)


## Words straight on the world are ink by day and cream by night, like the names on the sky, and cream over the deep sea. `warm` turns them amber.
func _ink(l: Label, warm: float, on_dark := false) -> void:
	var now := Vector2(1.0 if on_dark else snappedf(maxf(dark, _sea), 0.02), snappedf(warm, 0.05))
	if l.get_meta("ink", Vector2(-1, -1)) == now:
		return
	l.set_meta("ink", now)
	l.add_theme_color_override("font_color", INK.lerp(CREAM, now.x).lerp(AMBER.lerp(THREAD, now.x), now.y))
	l.add_theme_color_override("font_outline_color", Color(CREAM.lerp(NIGHT, now.x), 0.94))


## The player has chosen another size for words. Those that are always there change at once, and pages are made anew.
func resize_words() -> void:
	_root.theme = Paper.theme()
	for l: Label in _root.find_children("*", "Label", true, false):
		if l.has_meta("size"):
			l.add_theme_font_size_override("font_size", Paper.pt(l.get_meta("size")))
	_layout()


## How much to keep clear at the top and bottom, in points, from what the phone says in its own dots. `high` is the height of
## the screen in points. Android says nothing at all until its window is up, which isn't the same as a screen of no height.
static func edges(clear: Rect2i, screen: Vector2, high: float) -> Vector2:
	if clear.size.y <= 0 or screen.y <= 0.0:
		return Vector2(8, 10)
	return Vector2(maxf(8, clear.position.y / screen.y * high), maxf(10, (screen.y - clear.end.y) / screen.y * high))


func _layout() -> void:
	var size := _root.get_viewport_rect().size
	_safe = Vector2(8, 10)
	if OS.has_feature("mobile"):
		_clear = DisplayServer.get_display_safe_area()
		_safe = edges(_clear, Vector2(DisplayServer.window_get_size()), size.y)
	if notch != Vector2.ZERO:
		_safe = notch
	satchel.position = Vector2(12.0 if left_hand else size.x - 104, size.y - _safe.y - 100)
	cloth.screen = size.y
	cloth.edge = _safe.y
	cloth.size = Vector2(size.x, cloth.height() + _safe.y)
	_fps.position = Vector2(size.x - 62 if left_hand else 12.0, size.y - _safe.y - 22)
	dial.position = Vector2(size.x - SkyDial.SIZE - 14, _safe.x + 6)
	cog.position = Vector2(size.x - COG - 14, _safe.x + 6)
	way_home.position = cog.position + Vector2(0, COG + 12)
	note.top = _safe.x
	note.foot = _safe.y
	note.tall = size.y
	note.left_hand = left_hand
	_place_sheet()


## Godot lays out nothing while it is hidden. What was opened meanwhile, or had its words changed, is measured only now.
func _seen_again() -> void:
	if not visible or _sheet == null:
		return
	_fresh = 0.25  # A finger that was skipping a scene must not answer it.
	_root.move_child(_catch, -1)
	if not _sheet is Bubble:  # It comes up as if it had opened now.
		_sheet.modulate.a = 0.0
		_dish_out = 0.0
	_place_sheet()
	await get_tree().process_frame  # Only then do words know how many lines they take.
	_place_sheet()


## In the same measure as everything drawn here.
func _keyboard_now() -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	return DisplayServer.virtual_keyboard_get_height() / float(DisplayServer.window_get_size().y) * _root.get_viewport_rect().size.y


## A sheet with a name to type rides on top of the keyboard, or it would be typed unseen.
func _step_over_keys(dt: float) -> void:
	var to: float = keyboard.call() if _sheet else 0.0
	if _over_keys != to and not (_sheet and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):  # Never from under a finger.
		_over_keys = to if absf(_over_keys - to) < 0.5 else lerpf(_over_keys, to, 1.0 - exp(-dt * 16.0))
		_place_sheet()


func _process(dt: float) -> void:
	_step_over_keys(dt)
	if _fresh > 0.0:
		_fresh -= dt
		if _fresh <= 0.0 and _sheet:
			_root.move_child(_catch, _sheet.get_index())
	if OS.has_feature("android") and Engine.get_process_frames() % 30 == 0 and DisplayServer.get_display_safe_area() != _clear:
		_layout()  # It can change without the size of the screen, and nothing tells of it.
	if _fps.visible and Engine.get_process_frames() % 30 == 0:
		_fps.text = "%d fps" % Engine.get_frames_per_second()
	var size := _root.get_viewport_rect().size
	_unread = _unread and _hides_words()
	if not framing and not _unread and not _list_is_open():  # Words wait while the list of quests lies over them.
		_said_left -= dt
	_said.modulate.a = move_toward(_said.modulate.a, float(_said_left > 0.0 and _sheet == null and not framing and not _list_is_open()), dt * 3.0)
	_lay_aside(dt)
	var high := _said.get_line_count() * _said.get_line_height()
	var spare := maxf(maxf(44.0 * meal.modulate.a, maxf(maxf(0.0, note.over_basket()), (_got.size.y + 4.0) * _got.modulate.a if note.low else 0.0)), maxf((cloth.height() + cloth.over() - 56) * cloth.out, maxf(under - 56.0, maxf(lifted, over_button))))  # Over the button that closes it, too.
	_said.size = Vector2(size.x - 52, high)
	_who.size = Vector2(size.x - 52, Paper.pt(20))
	_who.self_modulate.a = _said.self_modulate.a
	_who.modulate.a = _said.modulate.a if _who.text != "" else 0.0
	_who.position = Vector2(26, size.y - _safe.y - 114 - spare - _said.get_line_count() * _said.get_line_height() - Paper.pt(21))
	_said.position = Vector2(26, size.y - _safe.y - 114 - high - spare)
	var tall := 144.0 + high + (cloth.height() - 60) * cloth.out if _sheet == null else maxf(300.0, _sheet.size.y * _sheet.scale.y + maxf(_safe.y, _over_keys) + 130.0)
	_foot.position = Vector2(0, size.y - tall)
	_foot.size = Vector2(size.x, tall)
	_foot.modulate.a = move_toward(_foot.modulate.a, 1.0 if _sheet and not _sheet.has_meta("tray") and not _sheet is Bubble else FAINT * _said.modulate.a * _said.self_modulate.a, dt * 4.0)
	if _sheet is Bubble:
		_sheet.dark = dark
		_sheet.lay(_bubble_room(), dt)
	if _sheet:
		_sheet.modulate.a = 0.0 if _sheet is Bubble and _sheet.is_early() else move_toward(_sheet.modulate.a, 1.0, dt * 5.0)
	_step_tray(dt)
	_bump = move_toward(_bump, 0.0, dt * 3.0)
	dial.modulate.a = move_toward(dial.modulate.a, float(_dial_on and framing and _sheet == null), dt * 4.0)
	cog.modulate.a = move_toward(cog.modulate.a, float(_dial_on and (not is_open() or _sheet is SettingsFold or _list_is_open() and note.low) and not cloth.open and not building and not framing and not _closer_on_cog()), dt * 4.0)
	way_home.step(dt, not is_open() and not cloth.open and not building and not framing and not looking)
	_cog_turn = lerpf(_cog_turn, float(_sheet is SettingsFold), 1.0 - exp(-dt * 9.0))
	if cog.modulate.a > 0.0:  # Drawn again only while something about it moves.
		var now := [cog_wants > 0.0, snappedf(_cog_turn, 0.001), Glyphs.sheet != null, thumbs.has("settings")]
		if cog_wants > 0.0 or cog.get_meta("now", []) != now:
			cog.set_meta("now", now)
			cog.queue_redraw()
	# The goal slips away when it changes, and the new one slides in.
	_goal_glow = maxf(0.0, _goal_glow - dt / 1.1)
	var room_for_it: bool = not is_open() and not cloth.open and not building and not framing and not looking and (not note.low or under <= 0.0)
	var room_for_line: bool = room_for_it and not _said_over_line()
	var showing: bool = _goal_want != "" and _goal_on == _goal_want and room_for_line
	if _goal_glow <= 0.0 or not room_for_line:
		_goal.modulate.a = move_toward(_goal.modulate.a, float(showing), dt * 3.5)
	_sea = move_toward(_sea, 1.0 if no_sky else 0.0, dt * 4.0)
	_ink(_goal, smoothstep(0.0, 0.25, _goal_glow), true)  # It lies on its own dark strip.
	note.ink = _goal.get_theme_color("font_color")
	note.edge = Color(_goal.get_theme_color("font_outline_color"), 1.0)
	_ink(_got, 0.0)
	_got_left -= dt
	_got.modulate.a = move_toward(_got.modulate.a, float(_got_left > 0.0 and _sheet == null and not cloth.open and not framing), dt * 5.0)
	_got.size = Vector2(size.x - 124 - beside, Paper.pt(26))
	_got.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if left_hand else HORIZONTAL_ALIGNMENT_RIGHT
	_got.position = Vector2(112 + beside if left_hand else 12.0, size.y - _safe.y - 44 - _got.size.y * 0.5)
	if note.low:  # The line has the room beside the satchel.
		_got.position = Vector2(12.0 + (0.0 if not left_hand else 50.0 * meal.modulate.a), satchel.position.y - _got.size.y - 2.0)
		_got.size.x = size.x - 24.0 - 50.0 * meal.modulate.a
	var head: String = _goal_about.get("head", _goal_about.get("text", _goal_want))
	if _goal_glow <= 0.0 and _goal_want != "" and _goal.text == head:  # Only what comes next is new, so the rest keeps still.
		_goal_on = _goal_want
		if note.shown != _goal_about:
			note.shown = _goal_about
	if _goal.modulate.a <= 0.0 and _goal_on != _goal_want:
		_goal_on = _goal_want
		_goal.text = head
		_goal.names = _goal_about.get("names", [])
		note.shown = _goal_about if _goal_want != "" else {}
		_goal_shift = 1.0
	if not note.shown.is_empty() and _goal_about.has("here") and note.shown.get("here", "") != _goal_about.here:  # Where they are doesn't wait for the words to change.
		note.shown = note.shown.merged({"here": _goal_about.here, "short": _goal_about.short}, true)
	_goal_shift = 0.0 if still else lerpf(_goal_shift, 0.0, 1.0 - exp(-dt * 7.0))
	note.beside = beside if note.low else 0.0
	var laid := [_goal.text, note.room(size.x), _goal.get_theme_font_size("font_size")]
	if laid != _goal_laid:
		_goal_laid = laid
		_goal_wide = Paper.evenly(_goal.get_theme_font("font"), laid[0], laid[2], laid[1])
	_goal.size = Vector2(_goal_wide, 0)
	_goal.position = note.goal_at() - Vector2(16.0 * _goal_shift, 0)
	note.there = move_toward(note.there, float(_goal_want != "" and goal_gone <= 0.0 and room_for_line), dt * 4.0)
	note.step(dt, size.x, still)
	arrived.step(dt, size.x, _safe.x, room_for_it)
	_goal.self_modulate.a = note.line_shows() * (1.0 - goal_gone)
	_fps.modulate.a = 0.8 * (1.0 - maxf(cloth.out, float(building or note.low or _list_is_open() or _dish.visible)))  # Or it would lie over the names of things.
	satchel.modulate.a = move_toward(satchel.modulate.a, float(_satchel_on and not cloth.open and not building and not is_open() and not framing), dt * 6.0)
	meal.still = still
	meal.step(dt, satchel.modulate.a * satchel.self_modulate.a, Rect2(satchel.position, satchel.size))
	var s := 1.0 + 0.22 * sin(_bump * PI) + (0.12 if eager else 0.0)
	satchel.scale = satchel.scale.lerp(Vector2(s, 2.0 - s if _bump > 0.0 else s), 1.0 - exp(-dt * 18.0))
	cloth.out = lerpf(cloth.out, float(cloth.open), 1.0 - exp(-dt * 11.0))
	cloth.still = still
	cloth.size.y = cloth.height() + _safe.y
	cloth.position = Vector2(0, size.y - cloth.size.y * cloth.out + 8.0 * (1.0 - cloth.out))
	cloth.visible = cloth.out > 0.01


## With the largest words Settings reaches so high that the button over its corner lands on the cog. One of them is enough.
func _closer_on_cog() -> bool:
	return _closer.visible and _closer.get_rect().grow(10.0).intersects(cog.get_rect())


## The tray under a sheet comes up, and the button that closes whatever is out goes with it.
func _step_tray(dt: float) -> void:
	var size := _root.get_viewport_rect().size
	var on := _sheet != null and _sheet.has_meta("tray")
	_dish_out = 0.0 if not on else (1.0 if still else move_toward(_dish_out, 1.0, dt * 5.0))
	_dish.visible = on
	if on:
		var top := _sheet.position.y - Tray.LIP - 6.0
		if top != _dish_top:
			_dish_top = top
			_dish.queue_redraw()
		_dish.position.y = lerpf(size.y, _dish_top, 1.0 - pow(1.0 - _dish_out, 3.0))
	var rim := INF
	if on and _outside.is_valid():
		rim = _dish.position.y
	elif cloth.open and cloth.out > 0.3:
		rim = cloth.position.y
	_closer.visible = rim < size.y
	if _closer.visible:
		_closer.position = Tray.closer_at(size.x, rim)


## A tray can be pulled down out of the way. One with a list that slides, or a question that needs an answer, stays.
func _pulls() -> bool:
	return _sheet != null and _outside.is_valid() and not _sheet.find_children("*", "ScrollContainer", true, false).any(func(s: ScrollContainer) -> bool: return s.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED)


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if not visible:  # Nobody pulls down what they can't see, and that would be an answer.
		_pull_from = Vector2.INF
		return
	if is_instance_valid(_reading):  # What is read lies over the tray, and its words are pulled down to go back up.
		_pull_from = Vector2.INF
		return
	if event is InputEventScreenTouch and event.pressed and _pull_from != Vector2.INF:  # A second finger.
		return
	if not (_sheet and _dish.visible and _outside.is_valid()):
		_pull_from = Vector2.INF
	elif event is InputEventScreenTouch:
		_pull_finger = event.index
		_pull_from = event.position if event.pressed and event.position.y > _dish_top and _pulls() else Vector2.INF
	elif _pull_from != Vector2.INF and event.index == _pull_finger:
		var by: Vector2 = event.position - _pull_from
		if by.y > Tray.PULLED and by.y > absf(by.x) * 1.2:
			_pull_from = Vector2.INF
			_touch_outside.call_deferred(_sheet.get_instance_id())


## How far the garden is held up over a tray that isn't the satchel's, in metres, like Hands.lift_view.
func lift_view() -> float:
	return 2.2 if _sheet is SettingsFold else lift_for_words()


## And while somebody writes to a friend, who should stay in view over the keyboard. Also at a friend's.
func lift_for_words() -> float:
	return _sheet.get_meta("lifts", 0.0) if _sheet else 0.0


## Words low on the screen take over as soon as the head they belong to is out of sight.
func _lay_aside(dt: float) -> void:
	var over := false
	if _aside:
		_aside.dark = dark
		over = _aside.at.call() != Vector2.INF
		_aside.lay(_bubble_room(), dt)
		_aside.modulate.a = _said.modulate.a if over else 0.0
		if _said_left <= 0.0 and _said.modulate.a <= 0.0:
			_aside.queue_free()
			_aside = null
	_said.self_modulate.a = 0.0 if over else 1.0


## With large words, a bubble over a head can reach up to the line at the top. The line makes way until it has been said.
func _said_over_line() -> bool:
	if _aside == null or note.low or _said_left <= 0.0 or _said.self_modulate.a > 0.0:
		return false
	return Rect2(_aside.position - Bubble.PAD * _aside.scale, (_aside.size + Bubble.PAD * 2.0) * _aside.scale).intersects(note.words_at())


# --- Names ----------------------------------------------------------------------------------------------------------


func add_name(id: String, text: String) -> void:
	var l := Label.new()
	_words(l, 30)
	l.add_theme_constant_override("outline_size", 7)
	l.text = text
	l.modulate.a = 0.0
	_root.add_child(l)
	_root.move_child(l, 0)
	_names[id] = l


## Where a place name goes on the sky, and how clearly it should show (0 to 1).
## `on_land` is for a name with trees and hills behind it, and not the sky.
func set_name_at(id: String, at: Vector2, want: float, dt: float, on_land := false) -> void:
	var l: Label = _names[id]
	l.modulate.a = move_toward(l.modulate.a, want, dt * 2.5)
	l.visible = l.modulate.a > 0.0 and not framing
	if l.visible:  # Asked for every place on every frame, and colouring a label is slow.
		var pale := 1.0 if on_land else dark
		l.add_theme_color_override("font_color", INK.lerp(CREAM, pale))
		l.add_theme_color_override("font_outline_color", Color(CREAM.lerp(NIGHT, pale), 0.55))  # Hills behind may be as dark as the words.
		l.reset_size()
		var limit := _root.get_viewport_rect().size
		l.position = (at - Vector2(l.size.x * 0.5, l.size.y)).clamp(Vector2(14, _safe.x + 50), limit - l.size - Vector2(14, 200))


## Names of the things that can be tapped, if the player has asked for them. `at` is text to a point on the screen.
## `does` is a line to go under one of them.
func show_labels(at: Dictionary, does := {}) -> void:
	if _does == null:
		_does = Label.new()
		_words(_does, 15)
		_does.add_theme_constant_override("outline_size", 5)
		_does.add_theme_color_override("font_outline_color", Color(NIGHT, 0.75))
		_root.add_child(_does)
	_does.visible = false
	for text: String in _labels:
		_labels[text].visible = at.has(text) and not is_open() and not cloth.open and not framing and not building
	var limit := _root.get_viewport_rect().size
	for text: String in at:
		if not _labels.has(text):
			var l := NamedLabel.new()
			_words(l, 18)
			l.add_theme_constant_override("outline_size", 5)
			l.add_theme_color_override("font_outline_color", Color(NIGHT, 0.75))
			l.text = text
			_root.add_child(l)
			_labels[text] = l
		var l: NamedLabel = _labels[text]
		l.text = "‹ " + text if at[text].x < 0.0 else (text + " ›" if at[text].x > limit.x else text)  # Which way to turn to see it.
		if l.dotted != (text == tells):
			l.dotted = text == tells
			l.add_theme_font_override("font", Paper.font("Alegreya", 900 if l.dotted else 700))
		l.names = [{"id": text, "from": 0, "to": l.text.length()}] if l.dotted else []
		l.reset_size()
		l.position = (at[text] - Vector2(l.size.x * 0.5, l.size.y)).clamp(Vector2(10, _safe.x + 40), limit - l.size - Vector2(10, 40))
		if note.there > 0.1 and note.covers().intersects(l.get_rect()):  # Not across the line for what is at hand.
			l.position.y = note.covers().position.y - l.size.y - 4.0 if note.low else note.covers().end.y + 4.0
		var corner := Rect2(cog.position, cog.size).grow(6)
		if cog.modulate.a > 0.1 and corner.intersects(l.get_rect()):  # Nor over Settings, which is touched too.
			l.position.x = corner.position.x - l.size.x
		if way_home.visible and way_home.covers().grow(6).intersects(l.get_rect()):
			l.position.x = way_home.covers().position.x - 6.0 - l.size.x
		for other: String in at:  # Two names held at the same edge lay one through the other.
			if other == text:
				break
			if _labels[other].visible and _labels[other].get_rect().intersects(l.get_rect()):
				l.position.y = _labels[other].get_rect().end.y
		if text != "Satchel" and satchel.modulate.a > 0.1 and Rect2(satchel.position, satchel.size).intersects(l.get_rect()):
			l.position.y = satchel.position.y - l.size.y
		if _said.modulate.a > 0.1 and _said.get_rect().grow(-8.0).intersects(l.get_rect()):  # What somebody says comes first.
			l.visible = false
		if does.has(text) and l.visible:
			_does.visible = true
			_does.text = does[text]
			_does.reset_size()
			l.position.y = maxf(l.position.y - _does.size.y, _safe.x + 40)
			_does.position = Vector2(clampf(l.position.x + (l.size.x - _does.size.x) * 0.5, 10, limit.x - _does.size.x - 10), l.position.y + l.size.y - 3.0)


## What the label with these words covers, or nothing if there is none now.
func label_rect(text: String) -> Rect2:
	if not _labels.has(text) or not _labels[text].is_visible_in_tree():
		return Rect2()
	var rect: Rect2 = _labels[text].get_global_rect()
	return rect.merge(_does.get_global_rect()) if _does.visible and rect.grow(4).intersects(_does.get_global_rect()) else rect


## Which label is under a touch, or nothing.
func label_at(at: Vector2) -> String:
	for text: String in _labels:
		if _labels[text].is_visible_in_tree() and _labels[text].get_global_rect().grow(12).has_point(at):
			return text
	return ""


## Whether that name is only held at the edge of the screen, to say which way to turn.
func is_aside(text: String) -> bool:
	return _labels.has(text) and _labels[text].text != text


# --- Words ----------------------------------------------------------------------------------------------------------


## `names` are the parts of it to make heavier, from Names.spans.
func say(text: String, seconds := 0.0, who := "", aloud := false, names := [], head := Callable()) -> void:
	if hushed and not aloud:
		kept = [text, seconds, who]
		return
	_said.text = text
	_said.names = names
	_who.text = who
	_unread = _hides_words()
	_said_left = seconds if seconds > 0.0 else (2.6 + text.length() * 0.05) * maxf(1.0, Paper.text)  # Whoever wants larger words may want longer to read them.
	if _aside:
		_aside.queue_free()
		_aside = null
	if head.is_valid():
		_aside = Bubble.new(who)
		_aside.at = head
		_aside.keeps_off = player_head
		_aside.still = still
		_root.add_child(_aside)
		_root.move_child(_aside, _said.get_index())
		_aside.put(text, names)


## Leaves out the last sentences of what is being said until it fits on this many lines. The first one always stays, and so
## does all of `keep`, which only makes sense whole.
func shorten(lines: int, keep := "") -> void:
	while not fits(_said.text, lines):
		var ends := maxi(_said.text.rfind(". "), maxi(_said.text.rfind("? "), _said.text.rfind("! ")))
		if ends < 0 or keep != "" and _said.text.left(ends + 1).find(keep) < 0:
			return
		_said.text = _said.text.left(ends + 1)


## Whether words said at the foot of the screen would take no more lines than this.
func fits(text: String, lines: int) -> bool:
	var font := _said.get_theme_font("font")
	var high := _said.get_theme_font_size("font_size")
	return roundi(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, _root.get_viewport_rect().size.x - 52, high).y / font.get_height(high)) <= lines


func hush() -> void:
	_said_left = 0.0


func words_width() -> float:
	return minf(_said.get_theme_font("font").get_string_size(_said.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _said.get_theme_font_size("font_size")).x, _said.size.x)


## Whether a touch here is on words that are being said, at the foot of the screen or over somebody's head.
func words_have(at: Vector2) -> bool:
	if _said_left <= 0.0 or _said.modulate.a < 0.5:
		return false
	if _said.self_modulate.a <= 0.0:
		return _aside != null and Rect2(_aside.position - Bubble.PAD * _aside.scale, (_aside.size + Bubble.PAD * 2.0) * _aside.scale).has_point(at)
	var wide := words_width()
	return Rect2(_said.position + Vector2((_said.size.x - wide) * 0.5, 0.0), Vector2(wide, _said.size.y)).has_point(at)


## Whether something lies over the words at the foot of the screen. The cup's page is one the world is seen through.
func _hides_words() -> bool:
	return _sheet != null or is_covered() and not _page is CupPage


## Everything but words fades while somebody rests. 0 is all there, 1 is all gone. The way to Settings stays faintly there
## while they are `busy` with something small and quiet, and is quite clear again while Settings is out.
func set_rest(amount: float, busy := 0.0) -> void:
	for part: CanvasItem in [satchel, dial, _fps] + _names.values() + _labels.values() + ([_does] if _does else []):
		part.self_modulate.a = 1.0 - amount
	way_home.self_modulate.a = (1.0 - amount) * (1.0 - busy)  # A stray touch must not end that.
	cog.self_modulate.a = (1.0 - amount) * lerpf(1.0, COG_FAINT, busy * (1.0 - _cog_turn))


func toast_text() -> String:
	if _sheet is Bubble:
		return _sheet.said.text
	return _said.text if _said_left > 0.0 else ""


## The one thing worth doing now, at the top of the screen.
## `about` is the same in parts, as a row of the note. The count is in the text too, after two spaces.
func set_goal(text: String, about := {}) -> void:
	_goal_want = text
	_goal_about = about if not about.is_empty() else {"key": "", "text": text, "kind": "try", "have": 0, "need": 0}


func goal_text() -> String:
	return _goal_want


## What the line at the top asked for has been done. It stays a moment longer, warm, before the next one slides in.
## A count shows the last one as well.
func warm_goal(whole := "") -> void:
	if _goal.modulate.a > 0.5 and _goal_on != "":
		if whole != "" and _goal_on.get_slice("  ", 0) == whole.get_slice("  ", 0):
			note.shown = note.shown.merged({"have": note.shown.need}, true)
		_goal_glow = 1.0


## Names what has just gone into the satchel, small and beside it.
func got(what: String) -> void:
	# Picked quickly one after another, they stand under each other, so that nothing goes into the satchel unread.
	var lines := _got.text.split("\n", false) if _got_left > 0.0 else PackedStringArray()
	lines.append_array(what.split("\n"))
	_got.text = "\n".join(lines.slice(-GOT_LINES))
	_got_left = 1.8 + 0.5 * (mini(lines.size(), GOT_LINES) - 1)


func goal_has(at: Vector2) -> bool:
	return note.at(at) != ""


func show_dial(on: bool) -> void:
	_dial_on = on


func dial_has(at: Vector2) -> bool:
	return dial.modulate.a > 0.4 and Rect2(dial.position, dial.size).grow(8).has_point(at)


func cog_has(at: Vector2) -> bool:
	return cog.modulate.a > 0.4 and Rect2(cog.position, cog.size).grow_individual(10, 14, 14, 10).has_point(at)


func _draw_cog() -> void:
	var c := Vector2.ONE * COG * 0.5
	cog.draw_set_transform(c, 0.0, Vector2.ONE * (1.0 + 0.09 * cog_wants * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))))
	c = Vector2.ZERO
	Glyphs.put(cog, "cog", c)
	if thumbs.get("settings"):
		cog.draw_set_transform(Vector2.ONE * COG * 0.5, _cog_turn * TAU / 8.0)  # It turns as the cloth folds out.
		cog.draw_texture_rect(thumbs.settings, Rect2(c - Vector2.ONE * 21.0, Vector2.ONE * 42.0), false)


# --- The satchel ----------------------------------------------------------------------------------------------------


func show_satchel(on: bool) -> void:
	_satchel_on = on


func satchel_shown() -> bool:
	return _satchel_on and not cloth.open and not building and _sheet == null


func satchel_has(at: Vector2) -> bool:
	return satchel_shown() and Rect2(satchel.position, satchel.size).grow(8).has_point(at)


func bump() -> void:
	_bump = 1.0


# --- Sheets of words ------------------------------------------------------------------------------------------------


func is_open() -> bool:
	return _sheet != null or _page_is_open()


## Whether something may open by itself now. During a scene that takes the view it waits.
func may_ask() -> bool:
	return visible and not is_open()


## A page hides the whole world. A postcard is a page the world is seen through.
func is_covered() -> bool:
	return (_page_is_open() and not _list_is_open() or is_instance_valid(_reading)) and not framing


## Whether something is open that holds the eye, with the world behind it: the satchel, Settings or a page. Not words that
## somebody out there is saying, a question about something in view, or the cup's page, which looks out at the world.
func is_reading() -> bool:
	return not framing and (cloth.open or _sheet is SettingsFold or is_instance_valid(_reading) or _page_is_open() and not _page is CupPage)


## Whether something is open that nobody's errand may shut or lie on top of: a page, Settings, or a name being given.
func comes_first() -> bool:
	return is_covered() or _sheet is SettingsFold or _sheet != null and _sheet.has_meta("naming")


## The list of quests lies over the world, and the world goes on behind it.
func _list_is_open() -> bool:
	return _page_is_open() and _page is HopePage


func _page_is_open() -> bool:
	return _page != null and is_instance_valid(_page) and not _page.is_queued_for_deletion()


## A page over everything, or null once it has gone.
func show_page(page: Control) -> void:
	_page = page
	if page:
		_root.add_child(page)
	if framing:
		_root.move_child(dial, -1)  # The light can still be changed.


## A page that lay under another is the open one again.
func lay_open(page: Control) -> void:
	_page = page


## Over whatever page is open.
func add_over(page: Control) -> void:
	_root.add_child(page)


func close() -> void:
	cloth.open = false
	if _sheet:
		# It is there until the end of the frame, and a second touch must not find it. Hiding it would press the button again.
		for b: BaseButton in _sheet.find_children("*", "BaseButton", true, false):
			b.disabled = true
		_sheet.queue_free()
		_sheet = null
	_catch.visible = false
	_outside = Callable()
	if is_instance_valid(_reading):
		_reading.queue_free()


## Words and answers low on the screen. Tapping elsewhere runs `outside`.
## They lie on the tray, unless `spoken` is said: talk has no box.
func _open(parts: Array, outside := Callable(), sheet: VBoxContainer = null, spoken := false) -> void:
	var again := sheet is SettingsFold and _sheet is SettingsFold
	close()
	_sheet = sheet if sheet else VBoxContainer.new()
	if sheet == null:
		_sheet.add_theme_constant_override("separation", 4 if spoken else 7)
		_sheet.modulate.a = 0.0
		_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in parts:
		_sheet.add_child(part)
	_outside = outside
	_catch.visible = true
	if not spoken and (sheet == null or sheet is SettingsFold):
		_sheet.set_meta("tray", true)
		if not again:
			_dish_out = 0.0
		_root.move_child(_dish, -1)
		_root.move_child(_closer, -1)
		for b: Button in _sheet.find_children("*", "Button", true, false):
			if b.text != "" and b.modulate.a > 0.0 and not b.has_meta("bare"):  # A row of a list has its own look.
				Tray.dress(b)
	_root.add_child(_sheet)
	if not _sheet is SettingsFold and not _sheet is Bubble:
		_keep_in(_root.get_viewport_rect().size.x)
	if not again:
		_fresh = 0.25
		_root.move_child(_catch, -1)
	_place_sheet()
	_place_sheet.call_deferred()


## One long name in large words made the whole sheet smaller. It takes two lines instead, and what a field asks for shrinks.
func _keep_in(wide: float) -> void:
	var width := minf(wide - 52.0, 440.0)
	for b: Button in _sheet.find_children("*", "Button", true, false):
		if b.get_combined_minimum_size().x > width:
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for field: LineEdit in _sheet.find_children("*", "LineEdit", true, false):
		var points := field.get_theme_font_size("font_size")
		while points > 11 and field.get_theme_font("font").get_string_size(field.placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > width - 28.0:
			points -= 1
		field.add_theme_font_size_override("font_size", points)


func _place_sheet() -> void:
	if _sheet == null:
		return
	var size := _root.get_viewport_rect().size
	if _sheet is SettingsFold:
		_place_fold(size)
		return
	if _sheet is Bubble:
		_sheet.lay(_bubble_room(), 0.0)
		return
	var width := minf(size.x - 52.0, 440.0)
	var below := maxf(_safe.y, _over_keys)
	_sheet.custom_minimum_size.x = width
	var buttons := _sheet.find_children("*", "Button", true, false)
	for b: Button in buttons:  # As high as it was made. What the last look at the sheet came to may not hold any more.
		if not b.has_meta("made_high"):
			b.set_meta("made_high", b.custom_minimum_size.y)
		b.custom_minimum_size.y = b.get_meta("made_high")
	_sheet.reset_size()
	# Large words may not all fit. Then the whole sheet is made just small enough.
	var fits := _shrinks_to(size, below)
	if 50.0 * fits < 44.0:  # Its buttons stay high enough for a finger.
		for b: Button in buttons:
			b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 46.0 / fits)
		_sheet.reset_size()
		fits = _shrinks_to(size, below)
	_sheet.scale = Vector2.ONE * fits
	_sheet.position = Vector2((size.x - _sheet.size.x * fits) * 0.5, size.y - _sheet.size.y * fits - below - 14)


func _shrinks_to(size: Vector2, below: float) -> float:
	return minf(1.0, minf((size.x - 24.0) / _sheet.size.x, (size.y - _safe.x - below - 40.0) / _sheet.size.y))


## As wide as the tray, made smaller only if large words wouldn't fit otherwise.
func _place_fold(size: Vector2) -> void:
	_sheet.custom_minimum_size.x = minf(size.x - Tray.PAD * 2.0, SettingsFold.WIDE)
	_sheet.reset_size()
	var fits := minf(1.0, (size.y - _safe.x - maxf(_safe.y, _over_keys) - (90.0 if _over_keys <= _safe.y else 20.0)) / _sheet.size.y)
	_sheet.scale = Vector2.ONE * fits
	_sheet.position = Vector2((size.x - _sheet.size.x * fits) * 0.5, size.y - _sheet.size.y * fits - maxf(maxf(_safe.y, _over_keys), 12.0))


func _line(text: String, size := 21, color := CREAM) -> Label:
	var l := Label.new()
	_words(l, size, color)
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## An answer to tap: only words, with room for a thumb.
func _answer(text: String, action: Callable, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_font_override("font", Paper.font("Alegreya", 700))
	b.add_theme_font_size_override("font_size", Paper.pt(size))
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(state, THREAD)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Color.WHITE)
	b.pressed.connect(action)
	return b


func _side_by_side(parts: Array, columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for part: Control in parts:
		g.add_child(part)
	return g


## Answers that belong to the one above them, such as the places behind a beach: set in, smaller, two beside each other.
func further_in(options: Array) -> Control:
	var in_ := MarginContainer.new()
	in_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	in_.add_theme_constant_override("margin_left", 34)
	var row := _side_by_side(options.map(func(o: Array) -> Button:
		var b := _answer(o[0], o[1], 18)
		b.custom_minimum_size.y = 44
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return b), mini(options.size(), 2))
	row.draw.connect(func() -> void:  # It hangs on the one above.
		var y := row.size.y * 0.5
		row.draw_polyline([Vector2(-17, -7), Vector2(-17, y), Vector2(-6, y)], Color(THREAD, 0.55), 2.0, true))
	in_.add_child(row)
	return in_


## A sheet made by somebody else out of the pieces above.
func open_parts(parts: Array, outside := Callable()) -> void:
	_open(parts, outside)


## A question over answers of which there may be any number. Once they would take up most of the screen, they slide under it.
func open_list(title: Control, rows: Array, outside := Callable()) -> void:
	_open([title] + rows, outside)
	var sheet := _sheet
	while not visible and sheet == _sheet:  # Nothing is measured while it is hidden.
		await get_tree().process_frame
	await get_tree().process_frame  # Only then is it known which words take two lines.
	await get_tree().process_frame
	var most := _root.get_viewport_rect().size.y * Cloth.HIGHEST - _safe.y - 14.0
	if not is_instance_valid(sheet) or sheet != _sheet or sheet.size.y <= most:
		return
	for row: Control in rows:
		sheet.remove_child(row)
	sheet.add_child(many(rows, 1, most - title.size.y - 7.0))
	for b: Button in sheet.find_children("*", "Button", true, false):
		b.mouse_filter = Control.MOUSE_FILTER_PASS
	_place_sheet()


## Many answers in little room: they slide under the finger.
func many(parts: Array, columns: int, high: float) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.scroll_deadzone = 12
	s.custom_minimum_size.y = high
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var g := _side_by_side(parts, columns)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	for part: Control in parts:
		part.mouse_filter = Control.MOUSE_FILTER_PASS
	s.add_child(g)
	return s


## One line of talk at a time. Tap anywhere for the next.
func open_talk(who: String, lines: Array, done: Callable) -> void:
	var left := lines.duplicate()  # Changed in place, because the function below only gets a copy of plain values.
	var said := _line(left.pop_front(), 22)
	said.custom_minimum_size.y = 92
	said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var hint := _line("Touch to go on", 15, THREAD)  # For whoever has read it and is still waiting.
	hint.modulate.a = 0.0
	var next := func() -> void:
		if left.is_empty():
			done.call()
		else:
			said.text = left.pop_front()
			_hint_later(hint)
	_open([_line(who, 18, THREAD), said, hint] if who != "" else [said, hint], next, null, true)
	_hint_later(hint)


func _hint_later(hint: Control) -> void:
	if hint.has_meta("fade"):
		(hint.get_meta("fade") as Tween).kill()
	hint.modulate.a = 0.0
	var fade := hint.create_tween()
	fade.tween_property(hint, "modulate:a", 0.75, 0.8).set_delay(6.0)
	hint.set_meta("fade", fade)


## A bubble over somebody's head. `at` gives where that is on the screen. What a touch does is set with on_touch().
func open_bubble(who: String, at: Callable) -> Bubble:
	var bubble := Bubble.new(who)
	bubble.at = at
	bubble.keeps_off = player_head
	bubble.still = still
	bubble.modulate.a = 0.0
	_open([], Callable(), bubble)
	return bubble


func on_touch(what: Callable) -> void:
	_outside = what


func has_bubble() -> bool:
	return _sheet is Bubble


## What it takes up on the screen, tail and all.
func bubble_rect() -> Rect2:
	return Rect2(_sheet.position - Bubble.PAD * _sheet.scale, (_sheet.size + Bubble.PAD * 2.0) * _sheet.scale + Vector2(0, Bubble.TAIL)) if _sheet is Bubble else Rect2()


## For whoever has read it and is still waiting.
func remind_later(bubble: Bubble) -> void:
	if bubble.has_meta("fade"):
		(bubble.get_meta("fade") as Tween).kill()
	var wait := bubble.create_tween()
	wait.tween_callback(bubble.remind).set_delay(6.0)
	bubble.set_meta("fade", wait)


## Everything but the notch and a margin. Nobody's head is lower than the middle of the screen, so there is room over it.
func _bubble_room() -> Rect2:
	var size := _root.get_viewport_rect().size
	return Rect2(16.0, _safe.x + 8.0, size.x - 32.0, size.y - _safe.x - _safe.y - 24.0)


## `note` is a smaller line under the question, such as that it is asked only once.
## With `beside`, that many go next to each other, all but the last.
func open_choice(question: String, options: Array, outside := Callable(), note := "", beside := 1) -> void:
	var parts := [_line(question)] + ([_line(note, 16, THREAD)] if note != "" else [])
	for o: Array in options:
		var answer := _answer(o[0], o[1])
		answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		parts.append(answer)
	if beside > 1:
		var from := parts.size() - options.size()
		parts = parts.slice(0, from) + [_side_by_side(parts.slice(from, -1), beside), parts[-1]]
	_open(parts, outside if outside.is_valid() else _way_out(options))


## One way to close everywhere: where an answer only closes, or goes back to another page, the world, a pull and the round
## button close as well. Where every answer does something, one has to be chosen, and a stray touch doesn't end a wait.
func _way_out(options: Array) -> Callable:
	var waits: bool = options.size() == 1 and options[0][0] not in ["Back", "Close"]
	return close if not waits and options.any(func(o: Array) -> bool: return o[1] == close or o[0] == "Back") else Callable()


## With `later`, nothing has to be chosen: there is an answer for it, and a touch on the world does the same. While a name is
## being typed, that touch only puts the keyboard away. `now` is the name it has already.
func open_naming(names: Array, chosen: Callable, asks := ["", "What will you call it?"], later := Callable(), now := "") -> void:
	var field := name_field("or type a name")
	field.max_length = 16
	field.text_submitted.connect(func(_t: String) -> void:
		if field.text.strip_edges() != "":
			chosen.call(field.text.strip_edges()))
	field.text_changed.connect(func(t: String) -> void:
		field.get_meta("use").visible = t.strip_edges() != ""
		_place_sheet.call_deferred())  # One line more, or one less.
	var use := _answer("Use this name", func() -> void: chosen.call(field.text.strip_edges()))
	use.visible = false
	field.set_meta("use", use)
	_open(([_line(asks[0], 18, THREAD)] if asks[0] != "" else []) + [_line(asks[1]), _side_by_side(names.filter(func(n: String) -> bool: return n != now).map(func(n: String) -> Control: return _answer(n, chosen.bind(n))), 3 if Paper.text < 1.3 else 2),
		field, use, _answer("Keep " + now if now != "" else "Not now", later, 18) if later.is_valid() else _answer("You choose", chosen.bind(names.pick_random()), 18)], (func() -> void:
			if field.has_focus() and field.text.strip_edges() != "":
				field.release_focus()
			else:
				later.call()) if later.is_valid() else later)
	_sheet.set_meta("naming", true)


## A place to type a name, on the tray.
func name_field(asks: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = asks
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.custom_minimum_size.y = 50
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_override("font", Paper.font("Alegreya", 700))
	field.add_theme_font_size_override("font_size", Paper.pt(22))
	field.add_theme_color_override("font_color", CREAM)
	field.add_theme_color_override("caret_color", THREAD)
	field.add_theme_color_override("font_placeholder_color", Color(CREAM, 0.6))
	var under := StyleBoxFlat.new()
	under.draw_center = false
	under.border_width_bottom = 1
	under.border_color = Color(CREAM, 0.45)
	for state: String in ["normal", "focus"]:
		field.add_theme_stylebox_override(state, under)
	return field


## `options` says how everything stands, and `act` is told what was touched. "light:dusk" and so on choose a time of day.
func open_settings(version: String, options: Dictionary, act: Callable, more := false) -> void:
	var on := func(what: bool) -> String: return "on" if what else "off"
	var fold := SettingsFold.new()
	fold.still = still
	fold.out = _sheet.out if _sheet is SettingsFold else 0.0  # Something on it was changed. It is out already.
	if more:
		var links := [_answer("Rename the crab", act.bind("name"), 17), _answer("What you're called", act.bind("you"), 17), _answer("How you look", act.bind("looks"), 17),
				_answer("Satchel: " + ("left" if options.get("left_hand", false) else "right"), act.bind("hand"), 17),
				_answer("Quests: " + ("bottom" if options.get("quests_low", false) else "top"), act.bind("quests_low"), 17),
				_answer("Quest line: " + ("picture only" if note.tucked else "in full"), act.bind("tucked"), 17)]
		links.append(_answer("How to move", act.bind("moving"), 17))
		if options.get("privacy", false):
			links.append(_answer("Privacy", act.bind("privacy"), 17))
		links.append(_answer("Frames: %d a second" % (30 if options.get("halved", false) else 60), act.bind("rate"), 17))
		links.append(_answer("Credits", act.bind("credits"), 17))
		if options.testing:
			links.append(_answer("For testing", act.bind("testing"), 17))
		for link: Button in links:
			link.custom_minimum_size.y = 48
		fold.add_child(_side_by_side(links, 2 if Paper.text < 1.3 else 1))
		if not options.get("still", false):  # With less movement it always melts, whatever was chosen.
			var up_close := _answer("Talking up close: " + ("move in" if options.get("zoom", false) else "fade in"), act.bind("zoom"), 17)  # Too long for a switch.
			up_close.custom_minimum_size.y = 48
			fold.add_child(up_close)
		fold.add_child(_line(version, 13, Color(CREAM, 0.8)))
	else:
		fold.add_lights(func(light: String) -> void: act.call("light:" + light), _line("", 15, Cloth.SOFT))
		fold.show_light(options.get("light", ""), options.get("light_says", ""), options.get("light_wants", 0.0))
		for row: Array in [["sound", "Sound: " + on.call(options.sound)], ["volume", "Volume"],
				["touch", "Vibration: " + on.call(options.get("touch", true))], ["labels", "Labels: " + on.call(options.labels)], ["ideas", "Ideas: " + on.call(options.ideas)],
				["text", "Text: " + Paper.CALLED[Paper.nearest(options.text)]], ["still", "Movement: " + ("less" if options.still else "full")]]:
			if row[0] != "touch" or options.has("touch"):  # Only where there is something to feel.
				fold.add_switch(row[0], row[1], act.bind(row[0]))
	var turn := func() -> void: open_settings(version, options, act, not more)
	if more:
		var back := _answer("Back", turn, 17)
		back.custom_minimum_size.y = 46
		fold.add_child(back)
	else:
		fold.add_switch("more", "More", turn)
		if options.has("saving"):
			fold.add_wide("cloud", options.cloud + ": " + options.saving, act.bind("saving"))
		if options.get("play_with", false):
			fold.add_wide("friends", "Play with friends", act.bind("play_with"))
		fold.add_wide("home", options.homes, act.bind("homes"))
		if options.testing:
			fold.add_foot("tell", options.tell_us, act.bind("tell_us"))
	_open([], close, fold)


## `loudness` is that of Sound, `changed` is told a part and how loud it is by now, and `act` is that of Settings.
func open_volume(loudness: Dictionary, on: bool, changed: Callable, act: Callable, waits := false) -> void:
	var fold := SettingsFold.new()
	fold.still = still
	fold.out = _sheet.out if _sheet is SettingsFold else 0.0
	for row: Array in [["Music", "music", "Music"], ["Nature", "nature", "Nature"], ["Small", "touch_sound", "Effects"]]:
		var one := Loudness.new(row[1], row[2], loudness[row[0]])
		one.name = row[0]
		one.value_changed.connect(func(value: float) -> void: changed.call(row[0], value))
		if row[0] == "Small":  # The others go on by themselves. This one has to be tried.
			one.drag_ended.connect(func(_moved: bool) -> void: act.call("volume_heard"))
		fold.add_child(one)
	if not on:
		fold.add_child(_line("All sound is off.", 15, Cloth.SOFT))
	elif waits:
		fold.add_child(_line("Music waits while something else is playing on this phone.", 15, Cloth.SOFT))
	var under := [_answer("Sound: " + ("on" if on else "off"), act.bind("volume_sound"), 17), _answer("Back", act.bind("settings"), 17)]
	for b: Button in under:
		b.custom_minimum_size.y = 46
	fold.add_child(_side_by_side(under, 2))
	_open([], close, fold)


## The light has changed while Settings is out.
func show_light(light: String, says: String) -> void:
	if _sheet is SettingsFold:
		_sheet.show_light(light, says)


## A short list on the tray. Each of `rows` is [sign, name, the line under it, whether it is lit, what it does], and each of
## `under` is a line of answers, [words, what it does], side by side where there is room.
func open_rows(title: String, note: String, rows: Array, under: Array) -> void:
	var fold := SettingsFold.new()
	fold.still = still
	fold.out = _sheet.out if _sheet is SettingsFold else 0.0
	fold.add_child(_line(title, 20))
	if note != "":
		fold.add_child(_line(note, 16, Cloth.SOFT))
	for row: Array in rows:
		fold.add_row(row[0], row[1], row[2], row[3], row[4])
	for line: Array in under:
		var answers := line.map(func(a: Array) -> Button: return _answer(a[0], a[1], 17))
		for b: Button in answers:
			b.custom_minimum_size.y = 48
		fold.add_child(_side_by_side(answers, answers.size() if Paper.text < 1.3 else 1))
	_open([], close, fold)
	_fresh = 0.25  # The second of two quick touches must not answer the question that the first one opened.
	_root.move_child(_catch, -1)


## Homes, each as a card with its picture (ui/homes_fold.gd). `under` is as for open_rows.
func open_homes(title: String, note: String, lay: Callable, under: Array, outside := close) -> void:
	var fold := HomesFold.new()
	fold.still = still
	fold.out = _sheet.out if _sheet is SettingsFold else 0.0
	fold.add_child(_line(title, 20))
	if note != "":
		fold.add_child(_line(note, 16, Cloth.SOFT))
	lay.call(fold)
	for line: Array in under:
		var answers := line.map(func(a: Array) -> Button: return _answer(a[0], a[1], 17))
		for b: Button in answers:
			b.custom_minimum_size.y = 48
		fold.add_child(_side_by_side(answers, answers.size() if Paper.text < 1.3 else 1))
	fold.fit(_root.get_viewport_rect().size.y - _safe.x - _safe.y)
	_open([], outside, fold)
	_fresh = 0.25  # As in open_rows.
	_root.move_child(_catch, -1)


## Several lines to read, with answers under them.
func open_note(text: String, answers: Array) -> void:
	var words := _line(text, 17)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_open([words] + answers.map(func(a: Array) -> Control: return _answer(a[0], a[1])), _way_out(answers))


func open_credits(done: Callable, pieces := []) -> void:
	var ways := HBoxContainer.new()  # As on every page: Back to where it was opened, Close to the world.
	ways.add_theme_constant_override("separation", 8)
	for way: Array in [["Back", done], ["Close", close]]:
		var b := _answer(way[0], func() -> void:
			_reading.queue_free()
			way[1].call(), 21)
		Tray.dress(b)
		ways.add_child(b)
	_reading = Credits.new(ways, _safe, pieces)
	if _sheet:  # It has a Back of its own.
		_sheet.visible = false
	_root.add_child(_reading)
