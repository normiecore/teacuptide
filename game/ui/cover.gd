class_name Cover
extends CanvasLayer
## The picture shown while the game starts. The phone shows the same one before the game is running, so the three
## (phone, Godot, game) look like one picture. Once the game is running it moves a little: the sea swells, clouds pass and the crab
## breathes, looks about and blinks. Then it fades into the first scene. tools/make_cover.py makes the picture.
##
## Building the island takes seconds. Whatever takes part in that calls `await Cover.breath()` between its steps, which
## lets a frame be drawn when one is due and costs nothing at any other time. Godot can also be told to draw from the
## middle of the work (RenderingServer.force_draw), but an iPhone only lends three frames until the work is let go of.

const SIZE := Vector2(1080, 2340)  ## Of the picture.
const NAME_TOP := 219.0  ## How much may be cut off the top without the name coming too near the edge.
const WORK := 26000  ## Microseconds of building between two frames, so that with the drawing it comes to 30 a second.
const LAYERS := ["sea", "clouds", "name", "crab", "head", "half", "shut"]
const BLINK := [[0.05, 1.0], [0.15, 2.0], [0.21, 1.0]]  ## Until when, and how far the lids are down.

static var work := WORK  ## A test sets 0, to stop at every breath, which it otherwise never does.
static var unseen := false  ## Nobody looks: for tests that play inside the finished app, where nothing is drawn (tests/on_phone.gd).
static var _building: Cover  ## The one to keep moving while the game is built, or null.
static var _since := 0

var still := false  ## For players who have asked for less movement: it only blinks.
var _chosen := false  ## They have said so in Settings, whatever the phone says.
var _picture := TextureRect.new()
var _up := true
var _game: Node
var _paint: ShaderMaterial
var _time := 0.0
var _move := 0.0
var _passed := 0.0  ## How long the clouds have been going.
var _blink := -0.8  ## Seconds since the last blink began, or below 0 until the next.
var _blinks := 0


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_picture.texture = load("res://cover/cover.png")
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


## Fills the screen from the middle, as the phone does with its own copy. The shape an iPad gives the game is so wide that
## the name would be cut off, so there the picture hangs lower.
func _fit() -> void:
	var room := get_viewport().get_visible_rect().size
	var scale_by := maxf(room.x / SIZE.x, room.y / SIZE.y)
	_picture.size = SIZE * scale_by
	_picture.position = (room - _picture.size) / 2.0
	_picture.position.y = maxf(_picture.position.y, -NAME_TOP * scale_by)


# --- While the game is built ------------------------------------------------------------------------------------------


## From here to end() frames are drawn in between. The game itself waits, because half of it isn't there yet.
func begin(game: Node) -> void:
	if unseen or (DisplayServer.get_name() == "headless" or OS.has_feature("web")) and work > 0:
		return  # Nobody sees it, or the web page shows its own picture on top.
	_game = game
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.look.covered = true
	if game.backup.apple:
		game.backup.apple.process_mode = Node.PROCESS_MODE_ALWAYS  # It says whether the phone's owner wants less movement.
	_wake()
	_building = self
	await get_tree().process_frame
	await get_tree().process_frame
	_since = Time.get_ticks_usec()


func end() -> void:
	if _building != self:
		return
	_building = null
	_game.process_mode = Node.PROCESS_MODE_INHERIT
	_game.look.covered = false
	if _game.backup.apple:
		_game.backup.apple.process_mode = Node.PROCESS_MODE_INHERIT


## Lets a frame be drawn if the last one was long enough ago, or `now`.
static func breath(now := false) -> void:
	if _building == null or not now and Time.get_ticks_usec() - _since < work:
		return
	await _building.get_tree().process_frame
	_since = Time.get_ticks_usec()


func _exit_tree() -> void:
	if _building == self:
		_building = null


# --- The picture ------------------------------------------------------------------------------------------------------


func _wake() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://look/shaders/cover.gdshader")
	var at: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://cover/layers.json"))
	for id: String in LAYERS:
		_paint.set_shader_parameter("half_shut" if id == "half" else id, load("res://cover/%s.png" % id))
		if id != "shut":  # The same place as half.
			var box: Array = at[id]
			_paint.set_shader_parameter("eyes_at" if id == "half" else id + "_at", Vector4(box[0], box[1], box[2], box[3]))
	_picture.material = _paint
	var saved: Dictionary = _game.save_file.read().get("options", {})
	_chosen = saved.has("still")
	if _chosen:
		still = saved.still
	else:
		still = DisplayServer.accessibility_should_reduce_animation() == 1


func lift() -> void:
	_up = false


func put_back() -> void:
	_up = true
	visible = true
	_picture.modulate.a = 1.0


func _process(dt: float) -> void:
	if not visible:
		return
	dt = minf(dt, 0.05)  # The first frames can be long ones.
	if _paint:
		_step(dt)
	if _up:
		return
	_picture.modulate.a = move_toward(_picture.modulate.a, 0.0, dt * 1.1)
	if _picture.modulate.a <= 0.0:
		visible = false
		_picture.material = null  # The layers are not needed again until the next start.
		_paint = null


func _step(dt: float) -> void:
	if not _chosen:
		still = _game.gauge.phone.get("less_motion", still)  # The phone answers after a frame or two.
	_time += dt
	_move = move_toward(_move, 0.0 if still else 1.0, dt / 1.2)
	_blink += dt
	var lids := 0.0
	if _blink >= 0.0:
		for part: Array in BLINK:
			if _blink < part[0]:
				lids = part[1]
				break
		if _blink >= BLINK[-1][0]:
			_blinks += 1
			_blink = -0.12 if _blinks % 3 == 2 else -2.4  # Now and then it blinks twice.
	_passed += dt * _move
	_paint.set_shader_parameter("t", _time)
	_paint.set_shader_parameter("sway", _passed)
	_paint.set_shader_parameter("move", smoothstep(0.0, 1.0, _move))
	_paint.set_shader_parameter("lids", lids)
