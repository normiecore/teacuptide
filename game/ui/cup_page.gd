class_name CupPage
extends CrabBook
## The cups on the dresser, one of them in the hand, and the home as it stood on the day it is about: painted blue on
## white china, from the same place the garden is looked at from now. Laid out like the crab book, whose pictures and
## buttons it uses.

const WHITE := Color("f6f3ec")
const INK := Color("22386f")
const COME := 2.6  ## Seconds the painting takes to appear.

const BACK := 17.0  ## Metres further off than the garden is usually seen from, so that the whole shell is in the picture.
const LOW := 7.5  ## And lower in the world, which leaves room under it for the words and the ways out.

var _far := 1.0
var _past: SubViewport  ## The old home, with a crab of its own to stand on.
var _past_home: Home
var _past_crab: CrabModel
var _china: TextureRect
var _under: Label
var _hint: Label
var _ink := 0.0
var _leaving := false
var _held: Dictionary = {}


func _init(from: CrabPlay, safe: Vector2) -> void:
	super(from, "kinds", safe)


func _said() -> Dictionary:
	return play.game.words.cups


func _sim() -> Sim:
	return play.game.sim


# --- The shelf ----------------------------------------------------------------------------------------------------


func show_kinds() -> void:
	_clear()
	var ids := Cups.of(_sim())
	_column.add_child(_words(_said().title, 30))
	var list := _scroll()
	list.add_child(_words(_said().about, 18, Color(CREAM, 0.85)))
	var pictures := _paint(ids.map(func(id: String) -> Array: return _cup_job(id)))
	var grid := GridContainer.new()
	grid.columns = 3 if Paper.text < 1.3 else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 0)
	list.add_child(grid)
	for i in ids.size():
		grid.add_child(_shelf_cup(ids[i], pictures[i], grid.columns))
	_foot("kinds")


func _shelf_cup(id: String, texture: Texture2D, across: int) -> Control:
	var b := _answer("", show_one.bind(id))
	b.custom_minimum_size = Vector2(336.0 / across, 96 + 44 * Paper.text)
	var inside := VBoxContainer.new()
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_theme_constant_override("separation", -4)
	b.add_child(inside)
	var p := _picture(texture, 96)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(p)
	var l := _words(Cups.all()[id].name, 15, THREAD if Cups.is_new(_sim(), id) else CREAM)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(l)
	return b


## A cup for the shelf: the small one, with a pattern in place of its picture.
func _cup_job(id: String) -> Array:
	return [CupModels.shelf_cup(Cups.all()[id].get("glaze", ""), Cups.all().keys().find(id)), 2.9]


# --- One in the hand ----------------------------------------------------------------------------------------------


func show_one(id: String) -> void:
	_clear()
	var about: Dictionary = Cups.all()[id]
	var late := Cups.is_new(_sim(), id) and Cups.is_late(_sim(), id, play.game.clock.now())
	Cups.picked_up(_sim(), id)
	var body := _body()
	body.add_child(_in_hand(id, 320))
	body.add_child(_words(about.name, 30))
	body.add_child(_words(_dated(id), 16, THREAD))
	body.add_child(_words(about.says, 20))
	if late:
		body.add_child(_words(_said().late, 16, Color(CREAM, 0.85)))
	if Cups.can_look_back(_sim(), id):
		_column.add_child(_answer(_said().look, look_back.bind(id)))
	_foot("one:" + id, show_kinds)


## The day it is about, said so that nobody takes it for the day the cup came.
func _dated(id: String) -> String:
	var day := _date(_sim().state.cups_utc[id])
	return day if Cups.all()[id].has("from") else _said().day.format({"day": day})


## The cup, large and turning a little each way so that its picture stays in sight.
func _in_hand(id: String, side: float) -> TextureRect:
	var about: Dictionary = Cups.all()[id]
	var art := _view(Vector2i(512, 256), SubViewport.UPDATE_ONCE)
	var lens: Camera3D = art.get_node("camera")
	lens.size = 1.16
	var thing := _subject(about.paint, art)
	thing.position += Vector3(0, 40.0 - 0.40, 0)
	var view := _view(Vector2i(640, 640), SubViewport.UPDATE_ALWAYS)
	(view.get_node("camera") as Camera3D).size = 1.12
	var node := Node3D.new()
	view.add_child(node)
	var cup := _look.put_mesh(CupModels.held(about.get("glaze", "")), node)
	cup.scale = Vector3.ONE * 3.5
	cup.position.x = -0.09  # Room for the handle.
	cup.material_override = CupModels.printed(_look, art.get_texture(), about.get("glaze", ""))
	node.position = Vector3(0, 40.0 - 0.34, 0)
	node.rotation.y = 0.24
	_held = {"node": node, "t": 0.0}
	return _picture(view.get_texture(), side)


## What is painted on a cup, standing in its own small picture.
func _subject(paint: String, view: SubViewport) -> Node3D:
	var what := paint.get_slice(":", 0)
	var id := paint.get_slice(":", 1)
	var node := Node3D.new()
	view.add_child(node)
	match what:
		"thing":
			var size: Vector2i = play.game.content.size_of(id.trim_suffix("_lit"), 0)
			_look.put_mesh(ObjectModels.get_mesh(id), node)
			node.scale = Vector3.ONE * minf(1.7 / maxi(size.x, size.y), 0.86 / maxf(ObjectModels.height(id.trim_suffix("_lit")), 0.4))
		"plant":
			_look.put_mesh(PlantModels.body(id, 2), node)
			_look.put_mesh(PlantModels.gift(id), node)
			node.scale = Vector3.ONE * minf(0.9, 0.86 / PlantModels.height(id, 2))
		"tide":
			var job := _tide(id)
			_look.put_mesh(job[0], node, Vector3(0, job[2] / job[1], 0))
			node.scale = Vector3.ONE * job[1]
		"dish":
			_look.put_mesh(FoodModels.bowl(id), node)
			node.scale = Vector3.ONE * 2.5
		"crab":
			var mine: Array = play.rules.mine().filter(func(c: Dictionary) -> bool: return c.age == "grand")
			var c: Dictionary = mine[0] if not mine.is_empty() else {"kind": "garden", "age": "grand", "shell": "smooth", "glaze": 0}
			_look.put_mesh(SmallCrabModels.get_mesh(c.kind, c.age, str(c.get("shell", "smooth")).trim_prefix("shell_"), int(c.get("glaze", 0)), "all", play._flower()), node)
			node.rotation.y = 0.35
		"whale":
			var whale := CreatureModels.whale(_look)
			whale.material_override = _look.paint
			node.add_child(whale)
			whale.scale = Vector3.ONE * 0.055
			whale.rotation = Vector3(0.1, 1.9, 0)
			node.position.y = 0.42
		"giant":
			var crab := CrabModel.new()
			node.add_child(crab)
			crab.build(_look)
			crab.jump_to(Vector3.ZERO, 0.7)
			crab.step(0.01, Vector3.ZERO, 0.7)
			node.scale = Vector3.ONE * 0.050
			node.position.y = 0.20
	return node


func _tide(id: String) -> Array:
	var which: String = TidePage.PICTURES.get(id, id)
	return [TideModels.other(which) if TidePage.PICTURES.has(id) else TideModels.find(id), 0.94 / TideModels.width(which), TidePage.LIFTS.get(id, 0.10)]


# --- The home as it was -------------------------------------------------------------------------------------------


## The page turns white, and that day is painted on it.
func look_back(id: String) -> void:
	var game: Node = play.game
	var then := Then.home_at(_sim(), Cups.day_shown(_sim(), id))
	if then == null or _past:
		return
	game.sound.shimmer(2.4)
	_past = _stage(then)
	_china = TextureRect.new()
	_china.texture = _past.get_texture()
	_china.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_china.stretch_mode = TextureRect.STRETCH_SCALE
	_china.set_anchors_preset(Control.PRESET_FULL_RECT)
	var glaze := ShaderMaterial.new()
	glaze.shader = load("res://look/shaders/china.gdshader")
	glaze.set_shader_parameter("brush", _look.brush)
	glaze.set_shader_parameter("ink", 0.0)
	glaze.set_shader_parameter("seen", _past.get_texture())
	_china.material = glaze
	_china.mouse_filter = Control.MOUSE_FILTER_STOP
	_china.gui_input.connect(_touched)
	add_child(_china)
	var about: Dictionary = Cups.all()[id]
	var words := VBoxContainer.new()
	words.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	words.offset_left = 18
	words.offset_right = -18
	words.offset_bottom = -_safe.y - 6
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under = _words(_date(Then.plan_near(_sim(), Cups.day_shown(_sim(), id)).t), 24, INK)
	words.add_child(_under)
	_hint = _words(about.says, 18, INK)
	words.add_child(_hint)
	words.modulate.a = 0.0
	words.add_theme_constant_override("separation", 8)
	var ways := HBoxContainer.new()  # As on every page.
	ways.add_theme_constant_override("separation", 8)
	ways.add_child(_answer("Back", _put_down.bind(id)))
	ways.add_child(_answer("Close", come_home))
	words.add_child(ways)
	_china.add_child(words)
	create_tween().tween_property(words, "modulate:a", 1.0, 1.2).set_delay(1.4)
	game.view.recentre()
	game.view.cut()
	_column.get_parent().visible = false
	_ink = 0.0
	_leaving = false
	_far = 1.0


## A world of its own for that home, so nothing here is touched.
func _stage(then: Sim) -> SubViewport:
	var game: Node = play.game
	var view := SubViewport.new()
	view.size = _look.stage.size
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_2X
	add_child(view)
	_past_crab = CrabModel.new()
	view.add_child(_past_crab)
	_past_crab.build(_look)
	_past_crab.jump_to(game.crab.position, game.crab.yaw())
	_past_home = Home.new()
	_past_crab.back.add_child(_past_home)
	_past_home.build(_look, then)
	_past_home.show_animals()
	_past_home.join_now()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 50.0
	sun.shadow_bias = 0.12
	sun.shadow_normal_bias = 2.0
	sun.basis = _look.sun_basis()
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.name = "camera"
	var plain := Look.environment()
	plain.background_mode = Environment.BG_CLEAR_COLOR
	camera.environment = plain
	view.add_child(camera)
	return view


## A finger turns it.
func _touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag or event is InputEventMouseMotion and event.button_mask != 0:
		play.game.view.spin(event.relative)


## The cup again, as it was before the look back.
func _put_down(id: String) -> void:
	if _leaving:
		return
	for gone: Node in [_china, _past]:
		gone.queue_free()
	_past = null
	play.game.view.recentre()
	play.game.view.cut()
	_column.get_parent().visible = true
	show_one(id)


## The painting melts into the garden as it is now, seen from the same place.
func come_home() -> void:
	if _leaving:
		return
	_leaving = true
	play.game.sound.effect("page", 1.1, 0.5)
	_look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	(get_child(0) as CanvasItem).visible = false
	var t := create_tween()
	t.tween_property(self, "_far", 0.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(_china.get_child(0), "modulate:a", 0.0, 0.6)
	t.tween_property(_china, "modulate:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	t.tween_callback(play.close_book)


func _process(dt: float) -> void:
	var game: Node = play.game
	if _past == null:
		super(dt)
		if not _held.is_empty() and is_instance_valid(_held.node):
			_held.t += dt if not game.view.still else 0.0
			_held.node.rotation.y = 0.24 + 0.36 * sin(_held.t * 0.7)
		return
	_ink = minf(1.0, _ink + dt / (COME if not game.view.still else 0.6))
	(_china.material as ShaderMaterial).set_shader_parameter("ink", _ink)
	if not _leaving:
		_look.light_scene(12.0, game.view, game.view.focus_distance, game._light_yaw - 0.95)
	_past_crab.step(dt, game.crab.position, game.crab.yaw())
	_past_home.animate(game.time(), dt, Vector3(99, 0, 99), false, false)
	var camera: Camera3D = _past.get_node("camera")
	camera.global_transform = game.view.global_transform
	camera.position += camera.basis.z * BACK * _far - camera.basis.y * LOW * _far
	camera.fov = game.view.fov
	camera.v_offset = game.view.v_offset
