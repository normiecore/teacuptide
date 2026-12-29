extends Node3D
## The stress test: draws more and more of the game's own land, plants and things until this phone can't keep a steady 60
## frames a second, and then goes on for a quarter of an hour, because a phone slows down as it warms up. It is a scene of
## its own, opened from "How it runs on this phone", so the game is closed while it runs. It never reads or writes a home.
## What keeps the game within its limits (look/budget.gd, less sharpness, 30 frames) is off here, or it would hide them.
## How the limit is found is in limits.gd, what is drawn in plenty.gd, and what was found is kept and told by findings.gd.

const GAME := "res://main.tscn"
const PARTS := ["detail", "things", "garden"]
const SAYS := {"detail": "Adding plants in full detail", "things": "Adding separate things", "garden": "Growing a whole garden", "warm": "Keeping it up while the phone warms"}
const FIRST := {"detail": 1, "things": 10, "garden": 1}  ## With how many each begins, after none at all.
const MOST := {"detail": 600, "things": 4000, "garden": 600}  ## And where it stops, or the phone would run out of memory first.
const SETTLE := 0.8  ## Seconds after a change before frames count.
const LOOK := 2.5  ## Seconds of one stretch while it grows.
const LONG_LOOK := 10.0  ## And while it warms up.
const PAUSE := 0.5  ## A longer frame than this was the phone doing something else, or the game being put away.
const VERY_HOT := 3
const ROOM := 200.0  ## MB the phone must still have to give.
const TURN := PI / 5.0  ## Half way between two landings, whose beaches are only there when somebody is ashore.
const FIELD := Vector3(0.5877853 * 215.0, 11.5, 0.8090170 * 215.0)  ## Where the land lies: out at sea that way, with the island behind it.
## Work for the processor beside the drawing, or the phone would seem able to draw more than it can in play. This many
## turns take about as long as the game's own script in a usual frame with a full garden.
const WORK := 160000

var apple: Node = Apple.new()  ## A test puts something else here first.
var ticks: Callable = Time.get_ticks_usec  ## A test has its own idea of how long frames take.
var warm_for := 900.0  ## Seconds.
var work := WORK  ## None in a test, which has no phone to keep busy.
var many := 0
var part := ""  ## What is being tried, or "" on a page.
var found := Findings.new()
var _post := ReportPost.new()
var plenty := Plenty.new()
var _look := Look.new()
var _camera := Camera3D.new()
var _ui := CanvasLayer.new()
var _tray: Control
var _box := VBoxContainer.new()
var _top := Label.new()
var _climb: Limits.Climb
var _warm: Limits.Warm
var _stretch := Limits.Stretch.new()
var _phone := {}
var _before := 0
var _settle := 0.0
var _warmed := 0.0
var _ask_in := 0.0
var _away := false
var _pauses := 0  ## Long frames in a row.
var _built := false
var _cost := [0, 0]


func _ready() -> void:
	add_child(apple)
	add_child(_post)
	apple.happened.connect(_on_apple)
	apple.ask("phone")
	add_child(_look)
	_look.set_process(false)  # It would draw less as soon as there is much to draw.
	_look.stage.add_child(_camera)
	_camera.environment = Look.environment()
	_camera.near = 0.5
	_camera.far = 1200.0
	_camera.fov = 45.0
	_camera.position = FIELD + Vector3(0, 20, 40)
	_look.set_page(0.0)
	_look.light_scene(12.0, _camera, 40.0, 0.0)
	_lay_page()
	found.read()
	_say([_line("Getting the test ready...")])
	await _build()
	_built = true
	open_first()


func _build() -> void:
	await get_tree().process_frame
	var island := Island.new()
	add_child(island)
	await island.build(_look)
	var crab := CrabModel.new()
	add_child(crab)
	crab.build(_look)
	crab.jump_to(Vector3(FIELD.x, 0, FIELD.z), PI + TURN)
	add_child(plenty)
	plenty.position = FIELD
	plenty.rotation.y = TURN
	await plenty.build(_look)
	_show_many("garden", 4)


func _show_many(what: String, how_many: int) -> void:
	many = how_many
	var half: Vector2 = plenty.show_many(what, how_many).max(Vector2(6, 6))
	var pitch := 0.62
	var way := Vector3(0, sin(pitch), cos(pitch))
	var away := 30.0
	var size := get_viewport().get_visible_rect().size
	var up := tan(deg_to_rad(_camera.fov) * 0.5)
	var across := up * size.x / size.y
	for corner: Vector3 in [Vector3(half.x, 0, half.y), Vector3(half.x, 0, -half.y)]:  # As near as it can be with everything in view.
		var ahead := corner.dot(-way)
		var high := absf(corner.dot(Vector3(0, cos(pitch), -sin(pitch))))
		away = maxf(away, maxf(corner.x / across, high / (up * 0.8)) - ahead)
	_camera.position = FIELD + way.rotated(Vector3.UP, TURN) * away
	_camera.look_at(FIELD)
	_look.light_scene(12.0, _camera, away, TURN)
	_settle = SETTLE
	_pauses = 0
	_stretch = Limits.Stretch.new()


# --- Finding out --------------------------------------------------------------------------------------------------


func start() -> void:
	if _phone.get("saving", false):
		_say([_line("Low Power Mode is on, and with it an iPhone never draws more than 30 frames a second. Switch it off in the iPhone's Settings, under Battery, then touch Start again."), _answer("Start", start, true), _answer("Back to the game", leave)])
		return
	if _heat() >= VERY_HOT:  # It would end at once, and the last result would be gone.
		_say([_line("The phone is very hot. Let it cool for a while, then touch Start again."), _answer("Start", start, true), _answer("Back to the game", leave)])
		return
	found.begin(_phone, _app_version())
	_begin("detail")


func _begin(what: String) -> void:
	part = what
	_away = false
	_before = ticks.call()
	if what == "warm":
		_warm = Limits.Warm.new(maxi(int(found.data.parts.garden.many), 0))
		_warmed = 0.0
		_show_many("garden", _warm.many)
	else:
		_climb = Limits.Climb.new(FIRST[what], MOST[what])
		_show_many(what, 0)
	DisplayServer.screen_set_keep_on(keeps_awake())
	_say([_answer("Stop and see what it found", stop)])


func _process(_dt: float) -> void:
	var now: int = ticks.call()
	var took := (now - _before) / 1000000.0
	_before = now
	if not _built:
		return
	_ask_in -= took
	if _ask_in <= 0.0:
		_ask_in = 5.0
		apple.ask("phone")
	if part == "" or _away:
		return
	_work()
	_pauses = _pauses + 1 if took > PAUSE else 0
	if _pauses in [1, 2]:
		_settle = SETTLE
		_stretch = Limits.Stretch.new()
		return
	if _pauses > 2:  # Nothing else on the phone. This is far too much for it.
		_settle = 0.0
	if part == "warm":
		_warmed += took
	_settle -= took
	if _settle > 0.0:
		return
	_stretch.add(took)
	_cost = [int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))]
	if _stretch.seconds >= (LONG_LOOK if part == "warm" else LOOK):
		_judge()
	if part != "":
		_tell()


## While it runs and no longer: left lying there afterwards, the phone may lock by itself.
func keeps_awake() -> bool:
	return part != ""


func _judge() -> void:
	var steady := _stretch.is_steady()
	var one := {"many": many, "squares": plenty.squares, "triangles": _cost[0], "draws": _cost[1], "rate": snappedf(_stretch.rate(), 0.1)}
	if part == "warm":
		found.warming(_warmed, one, steady, _heat())
		var less := _warm.tell(steady)
		if _heat() >= VERY_HOT:
			_end("hot")
		elif _warmed >= warm_for:
			_end("done")
		elif less:
			_show_many("garden", _warm.many)
		else:
			_stretch = Limits.Stretch.new()
		return
	var full: bool = float(_phone.get("room", 0.0)) > 0.0 and float(_phone.room) < ROOM
	found.growing(part, one, steady)
	_climb.tell(steady)
	if _heat() >= VERY_HOT:
		_end("hot")
	elif _climb.done or full:
		found.reached(part, "memory" if full else "most" if _climb.bad < 0 else "frames")
		var next := PARTS.find(part) + 1
		_begin(PARTS[next] if next < PARTS.size() else "warm")
	else:
		_show_many(part, _climb.many)


func _work() -> void:
	var a := 0.0
	for i in work:
		a += i * 0.5


func stop() -> void:
	_end("stopped")


func _end(how: String) -> void:
	part = ""
	found.end(how, _phone)
	DisplayServer.screen_set_keep_on(keeps_awake())
	_show_many("garden", 4)  # So that the phone can cool.
	open_result()


func _heat() -> int:
	return clampi(int(_phone.get("heat", 0)), 0, 3)


func _on_apple(event: Dictionary) -> void:
	if event.get("e") == "phone":
		_phone = event
		if part != "" and _phone.get("saving", false):
			_end("saving")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:  # Android's own Back.
		if part != "":
			stop()
		else:
			leave()
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_away = true
		found.put_away()
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_away = false
		found.come_back()
		apple.ask("phone")  # Low Power Mode may just have been switched on or off.
		_before = ticks.call()
		_settle = SETTLE
		_stretch = Limits.Stretch.new()


static func _app_version() -> String:
	var number := FileAccess.get_file_as_string("res://build.txt").strip_edges() if FileAccess.file_exists("res://build.txt") else "dev"
	return "%s (%s)" % [ProjectSettings.get_setting("application/config/version"), number]


# --- Pages --------------------------------------------------------------------------------------------------------


func open_first() -> void:
	var parts := [_line("Stress test", 24), _line("A garden grows on the screen until this phone can't keep up. Your home isn't open and nothing in it changes."),
		_line("It takes about 20 minutes, and the phone gets warm. Take it off the charger, leave this page open and put it down. You can stop at any time and keep what it found.")]
	parts.append(_answer("Start", start, true))
	if not found.is_empty():
		parts.append(_answer("See the last result", open_result))
	parts.append(_answer("Back to the game", leave))
	_say(parts)


func open_result() -> void:
	var words := _line(found.report(), 14)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_say([words, _answer("Send it" if _can_share() else "Copy it", send, true), _answer("Run it again", start), _answer("Back to the game", leave)])


func _can_share() -> bool:
	return (not apple.has_method("works") or apple.works()) and not OS.has_feature("android")  # As in play/gauge.gd.


func send() -> void:
	if not _can_share():
		DisplayServer.clipboard_set(found.report())
		_top.text = "Copied. Paste it into a message."
		return
	_say([_line(ReportPost.SENDING)])
	_post.send(found.report(), func(arrived: bool) -> void:
		if arrived:
			_say([_line(ReportPost.thanks()), _answer("Back to the game", leave, true), _answer("See the result", open_result)])
		else:
			_say([_line(ReportPost.NOT_SENT), _answer("Try again", send, true), _answer("Back", open_result)]))


func leave() -> void:
	DisplayServer.screen_set_keep_on(true)  # As the game expects to find it.
	get_tree().change_scene_to_file(GAME)


func _tell() -> void:
	var now := "%d squares" % plenty.squares if part != "things" else "%d things" % many
	var left := ", %d minutes left" % ceili((warm_for - _warmed) / 60.0) if part == "warm" else ""
	_top.text = "%d of 4. %s%s\n%s, %d frames a second" % [(PARTS + ["warm"]).find(part) + 1, SAYS[part], left, now, roundi(_stretch.rate())]


func _lay_page() -> void:
	add_child(_ui)
	var root := Control.new()
	root.theme = Paper.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top.offset_left = 18
	_top.offset_right = -18
	_top.offset_top = _safe().x + 8.0
	_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_top.add_theme_color_override("font_outline_color", Paper.PAGE)
	_top.add_theme_constant_override("outline_size", 6)
	root.add_child(_top)
	_tray = Control.new()
	_tray.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray.draw.connect(func() -> void: Tray.lay(_tray, Rect2(0, _box.position.y - Tray.LIP - 6.0, _tray.size.x, _tray.size.y), false))
	root.add_child(_tray)
	_box.add_theme_constant_override("separation", 8)
	_box.resized.connect(_place)
	get_viewport().size_changed.connect(_place)
	root.add_child(_box)


func _say(parts: Array) -> void:
	_top.text = ""
	for old in _box.get_children():
		_box.remove_child(old)
		old.queue_free()
	for each: Control in parts:
		_box.add_child(each)
	_place.call_deferred()


## At the bottom of the screen, as wide as it is, and smaller if large words wouldn't fit.
func _place() -> void:
	if not is_inside_tree():  # It is asked for a moment ahead, and the page may have been left by then.
		return
	var size := get_viewport().get_visible_rect().size
	var wide := minf(size.x - 36.0, 440.0)
	_box.custom_minimum_size.x = wide
	_box.size = Vector2(wide, 0)
	var high := _box.get_combined_minimum_size().y
	var fits := minf(1.0, (size.y - _safe().x - _safe().y - 40.0) / high)
	_box.scale = Vector2.ONE * fits
	_box.position = Vector2((size.x - wide * fits) * 0.5, size.y - _safe().y - 10.0 - high * fits)
	_tray.queue_redraw()


func _safe() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2(8, 10)
	return Hud.edges(DisplayServer.get_display_safe_area(), Vector2(DisplayServer.window_get_size()), get_viewport().get_visible_rect().size.y)


func _line(text: String, size := 17) -> Label:
	var l := Paper.label(text, size, Tray.RIM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if size > 20:
		l.add_theme_font_override("font", Paper.font("Alegreya", 700))
	return l


func _answer(text: String, action: Callable, lit := false) -> Button:
	var b := Paper.button(text, action)
	b.add_theme_font_override("font", Paper.font("Alegreya", 700))
	b.add_theme_font_size_override("font_size", Paper.pt(20))
	Tray.dress(b, lit)
	return b
