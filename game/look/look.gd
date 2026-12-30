class_name Look
extends Node3D
## The glazed pottery look: palettes, light, sky and sea. Game code only calls the functions here, so the
## style can change without touching the rules. Other look files: the shaders beside this one and the models/ folder.

enum { TOP, HORIZON, LIGHT, SHADE, SEA, DEEP, CLOUD }

## Seven colours at each time of day: high sky, horizon, light, shade, shallow sea, deep sea, cloud.
const PALETTES := {
	"dawn": ["b9c4d6", "f3d6bc", "ffdfc0", "7480a4", "44589a", "2a3a78", "f4e0d0"],
	"day": ["ccd4d4", "e8dfce", "fff3e0", "66789c", "33549a", "25407a", "dedacd"],
	"dusk": ["7d7fae", "f0b492", "ffc48e", "645c8c", "42468c", "272c66", "eac0a8"],
	"night": ["131c38", "2b3c60", "98aadc", "2c3450", "1a2c5c", "0c173a", "4a5f90"],
}
## The same seven at noon in a storm.
const STORM := ["8b98a6", "a3adb4", "b4bcc4", "566274", "35506e", "223650", "8e98a4"]
## The light blends between these hours of the player's own day.
const HOURS := [[0.0, "night"], [4.6, "night"], [6.0, "dawn"], [8.5, "day"], [16.0, "day"], [18.3, "dusk"], [19.4, "dusk"],
	[20.6, "night"], [24.0, "night"]]
const HOUR_OF := {"dawn": 6.4, "day": 12.0, "dusk": 18.8, "night": 22.5}
const SEA_WIDE := 890.0  ## How far the sea reaches from the eye.
const SEA_HALF := 256.0  ## Half the width of the coast map, see tools/bake_coast.gd.
## Shadow depth, colour strength in light, dark edges, colour strength in shade.
const TONE := Vector4(1.0, 0.92, 0.35, 0.95)
const TONE_NIGHT := Vector4(0.76, 1.0, 0.15, 1.0)
## Pixels drawn per point of screen. The first is used if the phone keeps up. Menus are always drawn at full sharpness.
const SHADOW_OFF := 0.045  ## How far the shape of such a shadow may be from the thing, in metres.
const SHADOW_DETAIL := 0.06  ## How finely a shadow from lighten_shadow() is drawn. 1 is as finely as the thing.
const SHARPNESS := [2.0, 1.75, 1.5]
static var MOST := 60 if OS.has_feature("android") else 0  ## Frames a second at most. An iPhone's screen is held to 60 in project.godot, and an Android one may do 120.

var paint := ShaderMaterial.new()
var joined := ShaderMaterial.new()  ## The same paint, for many things drawn as one.
var land := ShaderMaterial.new()  ## The island, coloured from a picture seen from above. Made by tools/make_island.py.
var edge := ShaderMaterial.new()  ## The faint line round what can be picked up.
var tall := ShaderMaterial.new()  ## The same paint, for things ashore that sink away when they hide the player.
var ground := ShaderMaterial.new()  ## The same paint, for what people walk on: it runs into the hill, and turns green bit by bit in the dunes. See world/ground.gd.
var melting := ShaderMaterial.new()  ## The same paint, for what goes away grain by grain. See look/melt.gd.
var melting_tall := ShaderMaterial.new()  ## And for what sinks away.
var water := ShaderMaterial.new()
var stage := SubViewport.new()  ## The world is drawn into this picture. The camera lives in it.
var finish := ShaderMaterial.new()
var brush: Texture2D  ## Glaze unevenness: slope in red and green, fine height in blue, broad patches in alpha.
var waves: Texture2D  ## What moves on all water, from tools/make_waves.py.
var night := 0.0
var _dusk := 0.0
var _sun := DirectionalLight3D.new()
var _far_sun := DirectionalLight3D.new()  ## The same light without shadows. Things under the main one are drawn twice, so the island uses this.
var _sharp := 0  ## Steps down for a phone that is too slow.
var heat := 0  ## How hot the phone says it is, 0 to 3. Two steps up from normal, less is drawn until it cools.
var saving := false  ## In Low Power Mode an iPhone gives 30 frames a second however little there is to draw.
var wanted := 0  ## Frames a second the player asked for: 30 or 60, or 0 to leave it to the game.
var _slower := 0  ## It couldn't hold 60 even with the least to draw, so it does this many, 0 for no fewer. A steady rate looks smoother than one that jumps.
var screen := 0.0  ## The most times a second this phone's screen can show a picture, or 0 if it doesn't say. Only Android phones do.
var shows: Callable = DisplayServer.screen_get_refresh_rate  ## How often it does so now. Tests say it themselves.
## Never draws less by itself, however slow or hot the phone is: only for trying what a phone can do (shellbound/full_picture).
## It still keeps to an even rate.
var full: bool = ProjectSettings.get_setting_with_override("shellbound/full_picture")
var rate: Callable = Engine.get_frames_per_second  ## Frames a second just now. Tests say it themselves.
var _slow := 0.0
var sun_yaw := 0.0  ## Which way the sun or moon stands.
var _rest := 0  ## How still things are drawn just now, 0 to 2. See rest().
var _still := 0
var _waited := 0.0
var _frame := 0
var _lamps_sent := PackedVector4Array()
var _light_sent := []
var sun_at := Vector3.UP  ## Which way the sun stands in the sky, or the moon at night.
var chill := 0.0  ## 1 when an iceberg is near and the light turns cool.
var gloom := 0.0  ## 1 in the thick of a storm: less light, and grey a long way down the sky.
var _settle := 6.0
var budget := Budget.new()
var beside := OutOfFrame.new()
var _sky := SkyDome.new()
var _sea := MeshInstance3D.new()
var _outside := true  ## The world out there is to be seen at all.
var _has_hole := false
var _holed := {}  ## Land and sea with a pool left out of them.
var _page := ColorRect.new()
var _kept: Array[SubViewport] = []  ## Two, so that a picture can be kept while the last is still melting.
var _kept_in := 0
var _held := 0.0
var _whale_paint: ShaderMaterial


func _ready() -> void:
	brush = load("res://look/tex/glaze.png")
	waves = load("res://look/tex/waves.png")
	for pair: Array in [[paint, "paint"], [water, "water"], [finish, "finish"], [land, "land"]]:
		pair[0].shader = load("res://look/shaders/%s.gdshader" % pair[1])
	for each: ShaderMaterial in [water, finish, land, ground]:
		each.set_shader_parameter("brush", brush)
	water.set_shader_parameter("waves", waves)
	for pair: Array in [[tall, "CLEAR"], [joined, "JOINED"], [ground, "GROUND"], [melting, "MELT"], [melting_tall, "CLEAR\n#define MELT"]]:
		var variant := Shader.new()
		variant.code = paint.shader.code.replace("// VARIANT HERE", "#define " + pair[1])
		pair[0].shader = variant
		Stuffs.give(pair[0])
	edge.shader = load("res://look/shaders/edge.gdshader")
	Stuffs.give(paint)
	land.set_shader_parameter("picture", load("res://look/tex/land.png"))
	ground.set_shader_parameter("hill_picture", land.get_shader_parameter("picture"))
	land.set_shader_parameter("speck", load("res://look/tex/speck.png"))
	land.set_shader_parameter("tree_shade", load("res://look/tex/land_shade.png"))
	_whale_paint = paint.duplicate()
	_whale_paint.set_shader_parameter("bend", 0.55)

	_sky.build(brush)
	_pace()  # The last scene may have left it at 30.
	add_child(_sky)
	_sea.mesh = _disc(SEA_WIDE)
	_sea.material_override = water
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sea)

	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.shadow_bias = 0.12
	_sun.shadow_normal_bias = 2.0
	_sun.light_cull_mask = 1
	add_child(_sun)
	_far_sun.light_cull_mask = 2
	add_child(_far_sun)

	stage.msaa_3d = Viewport.MSAA_2X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.size_2d_override_stretch = true
	add_child(stage)
	stage.add_child(beside)
	get_viewport().disable_3d = true
	finish.set_shader_parameter("world", stage.get_texture())
	get_viewport().size_changed.connect(_fit)
	_fit()

	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_page.material = finish
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_page)


## The sea is round, so that the horizon is level whichever way the player looks.
static func _disc(radius: float) -> ArrayMesh:
	var m := SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Array in [[0.0, 0.12], [0.12, 1.0]]:  # Small triangles near the eye keep the pattern steady.
		for i in 64:
			var a := Vector3(sin(i * TAU / 64), 0, cos(i * TAU / 64)) * radius
			var b := Vector3(sin((i + 1) * TAU / 64), 0, cos((i + 1) * TAU / 64)) * radius
			for p: Vector3 in [a * ring[0], b * ring[1], a * ring[1], a * ring[0], b * ring[0], b * ring[1]]:
				m.add_vertex(p)
	return m.commit()


func _fit() -> void:
	var points := get_viewport().get_visible_rect().size
	var screen := get_viewport().get_final_transform().get_scale().x
	stage.size_2d_override = Vector2i(points)
	stage.size = Vector2i((points * minf(sharpness(), screen)).round()).max(Vector2i(8, 8))


## Pixels drawn for each point of the screen just now.
func sharpness() -> float:
	return SHARPNESS[mini(maxi(_sharp, heat - 1), SHARPNESS.size() - 1)]


## A hot phone gets a little less to draw, before it slows everything down by itself. The hottest gets half the frames.
func set_heat(to: int) -> void:
	if to == heat or full:
		return
	heat = to
	_slow = 0.0
	_settle = 6.0
	_pace()
	_fit()


## What the player chose in Settings.
func want(frames: int) -> void:
	if frames == wanted:
		return
	wanted = frames
	_slower = 0
	_slow = 0.0
	_settle = 6.0
	_pace()


## Whether it gives 30 frames a second by the player's choice or its own, however hot the phone is.
func is_halved() -> bool:
	return wanted == 30 or _slower == 30


## Frames a second it means to give just now, unless the phone is very hot.
func aim() -> int:
	return 30 if is_halved() else _slower if _slower else 60


func _pace() -> void:
	Engine.max_fps = 30 if heat >= 3 else aim() if aim() < 60 else MOST


## The next rate below 60 that this screen can show evenly, each picture for as long as the last: 40 on one that shows 120
## a second. Between two such rates some pictures stay twice as long as others, and everything that moves seems to jerk.
func _next_even() -> int:
	if _slower == 0:
		for each: int in [3, 2]:
			var even := screen / each
			if even > 32.0 and even < 50.0:
				return roundi(even)
	return 30


## Whether the screen has gone over to a rate that ours fits in. It may be held to 60 in the phone's own settings.
func _fits() -> bool:
	var now: float = shows.call()
	return now <= 0.0 or absf(now / _slower - roundf(now / _slower)) < 0.06


## What was measured before says nothing about the phone after this.
func set_saving(to: bool) -> void:
	if to == saving:
		return
	saving = to
	_sharp = 0
	_slower = 0
	_pace()
	_slow = 0.0
	_settle = 6.0
	_fit()


## Draws a little less sharply if the phone can't hold a smooth rate for some seconds.
func _process(dt: float) -> void:
	if not covered:
		_keep_to_budget(dt)
	_settle -= dt
	if _settle > 0.0 or dt > 0.5 or heat >= 3:
		return
	if _slower > 30 and not _fits():
		_slower = 30
		_pace()
		_settle = 4.0
		return
	_slow = maxf(0.0, _slow + (dt if rate.call() < (25.0 if saving else {60: 50.0, 30: 25.0}.get(aim(), aim() * 0.9)) else -dt))
	if _slow <= 6.0:
		return
	if not full and _sharp < SHARPNESS.size() - 1:
		_sharp += 1
		_fit()
	elif wanted == 0 and not saving and _slower != 30:
		_slower = _next_even()
		_pace()
	_slow = 0.0
	_settle = 4.0


func _keep_to_budget(dt: float) -> void:
	var triangles := 0
	for kind: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		triangles += RenderingServer.viewport_get_render_info(stage.get_viewport_rid(), kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	var off := budget.step(dt, triangles, heat >= 2)
	if off != stage.mesh_lod_threshold:
		stage.mesh_lod_threshold = off
		for each: ShaderMaterial in [melting, melting_tall]:
			each.set_shader_parameter("nearer", Melt.nearer(off))


## A page that fills the screen is open, so the world behind it isn't drawn at all, awake or at rest.
var covered := false:
	set(on):
		covered = on
		stage.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS


## How still things are: 0 is awake, 1 draws the world 30 times a second, 2 draws it 20 times. The screen itself and words
## keep their usual rate, and touches are read at once, so call rest(0) with the first one.
func rest(step: int) -> void:
	_still = clampi(step, 0, 2)
	_slow_down()


## The same for a world that is only the background of something being read. The stiller of the two counts.
var behind := 0:
	set(step):
		behind = clampi(step, 0, 2)
		_slow_down()


func _slow_down() -> void:
	var step := maxi(_still, behind)
	if step == _rest:
		return
	_rest = step
	_waited = 0.0
	_frame = 0
	if step == 0 and not covered:
		stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Asked once at the start of each frame: how much time the game should move on by, or 0 in a frame that keeps the last
## picture. main.gd does nothing in such a frame, so it saves the working out as well as the drawing.
func due(dt: float) -> float:
	if _rest == 0:
		return dt
	_waited += dt
	_frame += 1
	if _frame <= _rest and _waited + dt * 0.4 < (_rest + 1) / 60.0:  # A phone that is slow already draws each frame.
		return 0.0
	dt = _waited
	_waited = 0.0
	_frame = 0
	if not covered:
		stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	return dt


static func environment() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	return e


## Puts a finished mesh into the scene with the shared paint.
func put(kit: MeshKit, parent: Node3D, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	return put_mesh(kit.mesh(), parent, at, shadow)


func put_mesh(mesh: Mesh, parent: Node3D, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	if mesh and mesh.has_meta("paint"):  # A mended plate has a painting of its own, and is too thin for its shadow to be missed.
		node.material_override = mesh.get_meta("paint")
		shadow = false
	node.position = at
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func keep_clear(eye: Vector3, person: Vector3, on: bool) -> void:
	for each: ShaderMaterial in [tall, melting_tall]:
		each.set_shader_parameter("eye", eye)
		each.set_shader_parameter("person", Vector4(person.x, person.y, person.z, float(on)))


## The tree standing here stays up although the player is behind it, `much` from 0 to 1: they have touched it and are going
## there, or its buttons lie beside it.
func keep_standing(foot: Vector3, much: float) -> void:
	for each: ShaderMaterial in [tall, melting_tall]:
		each.set_shader_parameter("meant", Vector3(foot.x, foot.z, much))


## What to draw the shadow of a mesh with: a rough copy where one is known, or else the mesh itself.
static func shade_mesh(mesh: Mesh) -> Mesh:
	if mesh and mesh.has_meta("rough"):
		return mesh.get_meta("rough")
	if mesh and mesh.has_meta("from"):
		var parts := Better.parts_of(mesh)
		var shade := Better.shade_of(parts)
		if shade.size() < parts[0][Mesh.ARRAY_INDEX].size():
			mesh.set_meta("rough", Better.rough(parts[0], shade))
			return mesh.get_meta("rough")
	return mesh


## Lets something large throw its shadow from its simpler copies. A shadow is small and soft, so nobody sees the difference,
## and drawing the shadow no longer costs as much as drawing the thing. It is a twin under the node that only throws the
## shadow. Give it the new mesh too if the node ever gets one: shade_of(node).mesh = shade_mesh(new). Beside the node instead of under it, the
## shadow stays when the node is hidden.
static func lighten_shadow(node: MeshInstance3D, beside := false) -> MeshInstance3D:
	var twin := MeshInstance3D.new()
	twin.mesh = shade_mesh(node.mesh)
	twin.material_override = node.material_override
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	twin.lod_bias = SHADOW_DETAIL
	twin.set_meta("shade", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("no_shadow", true)
	node.set_meta("shaded_by", twin)
	if beside:
		twin.transform = node.transform
		node.get_parent().add_child(twin)
	else:
		node.add_child(twin)
	return twin


static func shade_of(node: MeshInstance3D) -> MeshInstance3D:
	return node.get_meta("shaded_by") if node.has_meta("shaded_by") else null


## Marks something as distant: lit without shadows, and so drawn only once.
func set_far(node: GeometryInstance3D) -> void:
	node.layers = 2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lets a node and everything under it throw shadows, or not. What never did still won't.
func set_casting(root: Node, on: bool) -> void:
	var all := root.find_children("*", "GeometryInstance3D", true, false)
	if root is GeometryInstance3D:
		all.append(root)
	for node: GeometryInstance3D in all:
		if node.has_meta("shade"):
			node.visible = on
		elif on and node.has_meta("casts"):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			node.remove_meta("casts")
		elif not on and node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.set_meta("casts", true)


func whale_paint() -> ShaderMaterial:
	return _whale_paint


## The sea floor, the edge of the land and what lies on the bottom, from tools/bake_coast.gd.
func set_depth_map(texture: Texture2D) -> void:
	water.set_shader_parameter("coast", texture)
	water.set_shader_parameter("world_half", SEA_HALF)


func set_whale_shadow(at: Vector2, heading: float, strength: float) -> void:
	RenderingServer.global_shader_parameter_set("g_whale", Vector4(at.x, at.y, heading, strength))


func set_page(amount: float) -> void:
	finish.set_shader_parameter("fade", amount)


## `veil` is how dark the picture is, and `held` how much of the one kept last still lies over it.
func set_veil(veil: float, held := 0.0) -> void:
	finish.set_shader_parameter("veil", veil)
	held = smoothstep(0.0, 1.0, held)
	if held == _held:
		return
	_held = held
	finish.set_shader_parameter("held", held)
	if held == 0.0:
		for each in _kept:
			each.size = Vector2i(8, 8)  # They would take as much memory as the screen.


## Keeps what is on the screen now, to melt into whatever is drawn next. See View.blink().
func keep_picture() -> void:
	if _kept.is_empty():
		for i in 2:
			var copy := SubViewport.new()
			copy.disable_3d = true
			copy.render_target_update_mode = SubViewport.UPDATE_DISABLED
			var all := ColorRect.new()
			all.material = ShaderMaterial.new()
			all.material.shader = load("res://look/shaders/melt.gdshader")
			all.material.set_shader_parameter("world", stage.get_texture())
			all.set_anchors_preset(Control.PRESET_FULL_RECT)
			copy.add_child(all)
			add_child(copy)
			_kept.append(copy)
		for i in 2:
			_kept[i].get_child(0).material.set_shader_parameter("old", _kept[1 - i].get_texture())
	_kept_in = 1 - _kept_in
	var into := _kept[_kept_in]
	into.size = stage.size
	into.get_child(0).material.set_shader_parameter("held", _held)
	into.render_target_update_mode = SubViewport.UPDATE_ONCE
	finish.set_shader_parameter("old", into.get_texture())


## The clouds overhead make room, 0 to 1.
func open_sky(amount: float) -> void:
	_sky.open_up(amount)


## Every lamp there is, as positions in the world with brightness in w, and what is being looked at. See lamp_light.gd.
func set_lamps(lamps: Array[Vector4], about: Vector3) -> void:
	var list := PackedVector4Array()
	if night >= 0.01 or _dusk >= 0.01:  # By day they add nothing, so the shaders can skip them.
		list = PackedVector4Array(LampLight.chosen(lamps, about))
	list.resize(8)
	if list == _lamps_sent:
		return
	_lamps_sent = list
	for material: ShaderMaterial in [paint, joined, tall, melting, melting_tall, ground, water, land]:
		material.set_shader_parameter("lamps", list)
	PhotoModels.light_up(list)


## Repaints everything for an hour of the day, as seen by this camera.
func light_scene(hour: float, camera: Camera3D, focus_distance: float, yaw: float) -> void:
	_sky.position = camera.global_position
	_sea.position = Vector3(camera.global_position.x, 0, camera.global_position.z)
	var asked := [snappedf(hour, 0.002), focus_distance, yaw, chill, snappedf(gloom, 0.01)]  # Seven seconds of the day: no eye sees the step.
	if asked == _light_sent:
		return
	_light_sent = asked
	var i := 0
	while hour > HOURS[i + 1][0]:
		i += 1
	var k := smoothstep(0.0, 1.0, (hour - HOURS[i][0]) / (HOURS[i + 1][0] - HOURS[i][0]))
	var from: Array = PALETTES[HOURS[i][1]]
	var to: Array = PALETTES[HOURS[i + 1][1]]
	var names := ["g_top", "g_horizon", "g_light", "g_shade", "g_sea", "g_deep", "g_cloud"]
	for n in names.size():
		var c := Color(from[n]).lerp(Color(to[n]), k)
		if chill > 0.0 and n < 4:  # Sky and light, not the sea.
			c = c.lerp(Color(c.r * 0.82, c.g * 0.96, minf(c.b * 1.10 + 0.03, 1.0)), chill)
		if gloom > 0.0:
			c = c.lerp(Color(STORM[n]) * lerpf(1.0, 0.35, float(HOURS[i][1] == "night") * (1.0 - k) + float(HOURS[i + 1][1] == "night") * k), gloom * 0.75)
		RenderingServer.global_shader_parameter_set(names[n], Vector3(c.r, c.g, c.b))
	night = lerpf(float(HOURS[i][1] == "night"), float(HOURS[i + 1][1] == "night"), k)
	_dusk = lerpf(float(HOURS[i][1] == "dusk"), float(HOURS[i + 1][1] == "dusk"), k)
	RenderingServer.global_shader_parameter_set("g_night", maxf(night, 0.55 * _dusk))

	# The sun is placed for the picture, not for astronomy: ahead in the usual view, with the light on things coming
	# from beside it so shapes stay readable. It does not follow when the player turns the camera.
	RenderingServer.global_shader_parameter_set("g_tone", TONE.lerp(TONE_NIGHT, night))
	var day := clampf((hour - 5.0) / 15.0, 0.0, 1.0)
	var dark := night > 0.5
	sun_yaw = yaw + PI + (-0.10 if dark else lerpf(-0.9, 0.5, day))
	var sun_height := 0.30 if dark else 0.14 + 0.75 * sin(day * PI)
	# One goes down behind the sea before the other comes up, so the disc never jumps across the sky.
	var disc := _direction(sun_yaw, lerpf(-0.14, sun_height, smoothstep(0.5, 0.95, night) if dark else smoothstep(0.5, 0.05, night)))
	sun_at = disc
	RenderingServer.global_shader_parameter_set("g_sun", disc)
	_sky.paint(HOURS[i][1], HOURS[i + 1][1], k, disc, dark, chill)
	# From one side all day, a little further behind things in the morning. Light from behind the camera would hide
	# every shadow behind the thing that casts it, and then nothing seems to stand on the ground.
	var key := _direction(yaw + (-1.1 if dark else lerpf(1.9, 1.0, day)), clampf(sun_height, 0.6, 0.8) + 0.06)
	_sun.look_at_from_position(Vector3.ZERO, -key, Vector3.UP)
	_far_sun.basis = _sun.basis
	land.set_shader_parameter("slant", Vector2(key.x, key.z) / key.y)
	_sun.directional_shadow_max_distance = focus_distance + 26.0
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(focus_distance + 14.0, 0.0065))


## Leaves out the land and the sea inside a circle, where a pool stands lower than they do. A radius of 0 puts them back.
## They only have a hole in them while there is one to be seen, because it costs a little everywhere.
func open_pool(at: Vector3, radius: float) -> void:
	_has_hole = radius > 0.0
	for solid: ShaderMaterial in [paint, joined, tall, melting, melting_tall]:
		solid.set_shader_parameter("wet_below", 0.0 if radius <= 0.0 else -0.82)
	for ground: ShaderMaterial in [land, water]:
		var whole := "land" if ground == land else "water"
		var file: Shader = load("res://look/shaders/%s.gdshader" % whole)
		if radius <= 0.0:
			ground.shader = file
			continue
		if not _holed.has(whole):
			_holed[whole] = Shader.new()
			_holed[whole].code = file.code.replace("void fragment() {", "uniform vec3 hole;\nvoid fragment() {\n\tif (distance(world_pos.xz, hole.xy) < hole.z) discard;")
		ground.shader = _holed[whole]
		ground.set_shader_parameter("hole", Vector3(at.x, at.z, radius))


## Sky and sea, which nobody sees from inside a room.
func show_outside(on: bool) -> void:
	_outside = on
	_sky.visible = on
	_sea.visible = on


## Looking down from home, the sky is all behind the sea and the land, and so it isn't drawn.
func leave_out_sky(camera: Camera3D) -> void:
	_sky.visible = _outside and (beside.is_off() or _has_hole or not _looks_below_horizon(camera))


## Draws all there is, for a picture taken from somewhere else than the player's eye. Call it with false after that picture.
func leave_nothing_out(on: bool) -> void:
	beside.show_all(on)
	_sky.visible = _outside


## Whether even the highest corner of the picture looks down at the sea, by a little more than the horizon lies below the eye.
static func _looks_below_horizon(camera: Camera3D) -> bool:
	var up := tan(deg_to_rad(camera.fov) * 0.5)
	var size := camera.get_viewport().get_visible_rect().size
	var rise := -camera.global_basis.z.y + up * absf(camera.global_basis.y.y)
	var way := sqrt(1.0 + up * up * (1.0 + pow(size.x / size.y, 2.0)))
	return rise / way < -(camera.global_position.y + 2.0) / SEA_WIDE - 0.02


## Less haze, for looking along the coast.
func see_far() -> void:
	_light_sent = []  # So that the usual haze comes back.
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(80.0, 0.0022))


## Which way the light falls just now, for pictures with a light of their own.
func sun_basis() -> Basis:
	return _sun.basis


static func _direction(yaw: float, height: float) -> Vector3:
	return Vector3(sin(yaw) * cos(height), sin(height), cos(yaw) * cos(height))


static func hour_of(light: String) -> float:
	return HOUR_OF[light]
