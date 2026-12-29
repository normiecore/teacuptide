extends Pastime
## The three lamps on the old ferry landing at River Mouth. Up here they are out. In the water under them they are alight,
## each with a picture showing. A touch turns a lamp to its next side, and once it shows what the water shows it lights as
## well. With all three alight the boathouse at the end comes unlatched. Nothing can go wrong here, and nothing shuts again.
## Kept with the home: `aims`, the side each shows, and `open`, once the boathouse is.

const WANTED := Guide.LAMPS_SHOW  ## The crab, the bucket and the boat.
const BEGINS := Guide.LAMPS_BEGIN
const SIDES := 4
const STAND := [Vector2i(8, 12), Vector2i(9, 12), Vector2i(11, 12)]
const BY_DOOR := Vector2i(12, 12)
const NOTES := [0, 4, 7, 12, 16]

var words: Dictionary
var river: Shore
var _shades: Array[Node3D] = []
var _sheets: Array[ShaderMaterial] = []
var _water: MeshInstance3D
var _paint := ShaderMaterial.new()
var _door: Node3D
var _aims := BEGINS.duplicate()
var _turned := [0.0, 0.0, 0.0]  ## How far round each is, in quarters, always going up.
var _lit := [0.0, 0.0, 0.0]
var _steady := [0.0, 0.0, 0.0]
var _swung := 0.0
var _run := 0
var _busy := false
var _idle := 0.0
var _said := {}
var _window: Array[Node3D] = []  ## Dark, and lit.
var _leads: Walker  ## Bartle, on his way to the door or back to his cases.


func build() -> void:
	words = game.words.lamps
	river = game.ashore.shores.get("river_mouth")
	if river == null:
		return
	var pictures: Texture2D = load("res://look/tex/river/lamps.png")
	var m := MeshKit.new(171)
	BoathouseModels.shade(m)
	var frame := m.mesh()
	var sheets := BoathouseModels.sheets()
	for i in 3:
		var node := Node3D.new()
		node.position = BoathouseModels.LAMPS[i]
		river.add_child(node)
		_quiet(game.look.put_mesh(frame, node))
		var paint := ShaderMaterial.new()
		paint.shader = load("res://look/shaders/lamp_sheet.gdshader")
		paint.set_shader_parameter("pictures", pictures)
		var sides := MeshInstance3D.new()
		sides.mesh = sheets
		sides.material_override = paint
		node.add_child(_quiet(sides))
		_shades.append(node)
		_sheets.append(paint)
	_paint.shader = load("res://look/shaders/lamp_water.gdshader")
	_paint.set_shader_parameter("pictures", pictures)
	_paint.set_shader_parameter("waves", game.look.waves)
	_water = MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(6.0, 4.2)
	_water.mesh = sheet
	_water.material_override = _paint
	_water.position = Vector3(0.8, 0.07, 1.7)
	river.add_child(_quiet(_water))
	var d := MeshKit.new(172)
	BoathouseModels.door(d)
	_door = _quiet(game.look.put(d, river, BoathouseModels.DOOR + Vector3(BoathouseModels.DOOR_SIZE.x * 0.5, 0, 0)))
	for lit: bool in [false, true]:
		var w := MeshKit.new(180)
		BoathouseModels.window(w, lit)
		_window.append(_quiet(game.look.put(w, river, BoathouseModels.WINDOW)))
	_show_window()


static func _quiet(node: MeshInstance3D) -> MeshInstance3D:
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## As it was left, without any of it being shown happening.
func begin() -> void:
	if river == null:
		return
	_run += 1
	_busy = false
	_said = {}
	var aims: Array = kept().get("aims", [])
	for i in 3:
		_aims[i] = posmod(int(aims[i]), SIDES) if i < aims.size() else BEGINS[i]
		_turned[i] = float(_aims[i])
		_lit[i] = float(is_right(i))
		_steady[i] = _lit[i]
	_swung = float(is_open())
	_show()
	_show_window()


## Somebody waits in there from now on, and the lantern stays lit.
func _show_window() -> void:
	for i in 2:
		_window[i].visible = FerryHouse.is_lit(game.sim) == (i == 1)


func is_open() -> bool:
	return bool(kept().get("open", false))


func is_right(i: int) -> bool:
	return _aims[i] == WANTED[i]


func _show() -> void:
	for i in 3:
		_shades[i].rotation.y = PI + _turned[i] * PI * 0.5
		_sheets[i].set_shader_parameter("lit", _lit[i])
	_door.rotation.y = PI - 1.9 * _swung


# --- Every frame --------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if river == null:
		return
	var here: bool = game.shore == river and game.walker.tile.y >= 0
	_water.visible = here
	if not here:
		return
	_lead(dt)
	var sent := PackedVector4Array()
	for i in 3:
		var to := float(_aims[i])
		if to < _turned[i] - 0.001:
			to += SIDES
		if to > _turned[i]:
			_turned[i] = minf(to, _turned[i] + dt / 0.55)
			if _turned[i] >= to:
				_turned[i] = float(_aims[i])
				_settles(i)
		var right: bool = is_right(i) and _turned[i] == float(_aims[i])
		_lit[i] = move_toward(_lit[i], float(right), dt / 0.7)
		_steady[i] = move_toward(_steady[i], float(right), dt / 1.4)
		var at: Vector3 = river.global_transform * _shades[i].position
		sent.append(Vector4(at.x, at.y, at.z, _steady[i]))
	_paint.set_shader_parameter("lamps", sent)
	# The game may have been closed while the last one was still turning.
	if not _busy and game.mode == game.Mode.SHORE and _steady.min() == 1.0 and not is_open():
		_opens()
	if is_open() and _swung < 1.0 and not _busy:
		_swung = 1.0
	_show()
	_idle += dt
	if game.view.shot == "lamps":
		# The stage, the lamps and what is under them, wherever on it they stand.
		game.view.lean = river.global_transform.basis * Vector3((3.6 if _busy else 1.9) - game.person.position.x, 0, 3.3 - game.person.position.z)
		if (_idle > 16.0 or game.walker.tile.y != 12 or game.walker.tile.x < 6) and not _busy and not game.walker.is_walking():
			game.view.reframe("shore")
			game.view.lean = Vector3.ZERO


## The lights that are on, for the ground and for whoever stands there.
func lights() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if river and game.shore == river:
		for i in 3:
			if _lit[i] > 0.0:
				var at: Vector3 = river.global_transform * _shades[i].position
				out.append(Vector4(at.x, at.y, at.z, 0.9 * _lit[i]))
		if FerryHouse.is_lit(game.sim):
			var pane: Vector3 = river.global_transform * (BoathouseModels.WINDOW + Vector3(0, 0, -0.35))
			out.append(Vector4(pane.x, pane.y, pane.z, 1.0))
	return out


## Bartle goes over to the door once he has asked to see inside, and back to his cases when he has.
func _lead(dt: float) -> void:
	var him: PersonModel = river.people.get("bartle")
	if _leads and (him == null or not is_instance_valid(_leads.person) or _leads.person != him):
		_leads = null
		river.led.erase("bartle")
	if him == null or game.mode != game.Mode.SHORE:
		return
	var home := Vector2i(Shore.SPOTS.river_mouth.bartle[0], Shore.SPOTS.river_mouth.bartle[1])
	var to := FerryHouse.DOOR if FerryHouse.meets(game.sim) else home
	if _leads:
		_leads.step(dt)
		if not _leads.is_walking():
			_leads = null
			river.led.erase("bartle")
			if to == home:
				river.moved.erase("bartle")
		return
	var from := river.spot("bartle")
	if from == to or river.led.has("bartle") or game.close.is_on() or game.hud.is_open() or game.scenes.has(him) or Folk.is_aboard(game.sim, "bartle"):
		return
	if to == home and Folk.usual_place(game.sim, "bartle") != "river_mouth":  # He only came over for this.
		return
	var turned := him.rotation.y
	_leads = Walker.new(him)
	_leads.enter(from, river.at, func(t: Vector2i) -> bool: return (river.can_walk(t) or t == from or t == to) and t != game.walker.tile)
	him.rotation.y = turned
	_leads.pace = 0.6
	river.led.bartle = true
	_leads.go([to] as Array[Vector2i], false)
	river.moved.bartle = to


func _settles(i: int) -> void:
	sound("place_metal", 0.30, 1.25)
	if not is_right(i):
		game.buzz(0.1)
		return
	sound("lamp_on", 0.7, 1.0 + 0.08 * i)
	game.sound.effect("note", pow(2.0, (NOTES[_right()] - 5) / 12.0), 0.32)
	game.buzz(0.28)
	if _right() == 3 and not is_open():
		_opens()
	elif not _said.has("right") and not is_open():
		_said.right = true
		say(words.right, 5.0)


func _right() -> int:
	return range(3).filter(func(i: int) -> bool: return is_right(i)).size()


# --- Touches ------------------------------------------------------------------------------------------------------------


func _points() -> Array:
	var out := []
	if river == null or game.shore != river or game.walker.tile.y < 0:
		return out
	var on := river.global_transform
	for i in 3:
		out.append(["lamp", on * _shades[i].position, i])
		out.append(["lamp", on * (_shades[i].position * Vector3(1, -1, 1)), i])  # Touching the one in the water does as well.
	out.append(["door", on * (BoathouseModels.DOOR + Vector3(0, 0.8, 0)), 0])
	return out


func gap_ashore(at: Vector2) -> float:
	return _points().reduce(func(least: float, p: Array) -> float: return minf(least, game.screen_gap(p[1], at)), INF)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var best: float = game.REACH * 1.2
	var found := []
	for p: Array in _points():
		var gap: float = game.screen_gap(p[1], at)
		if gap < best:
			best = gap
			found = p
	if found.is_empty():
		return false
	_idle = 0.0
	game.sound.play("step")
	if found[0] == "lamp":
		game.view.reframe("lamps")
		_walk(STAND[found[2]], _turn.bind(found[2]))
	else:
		_walk(BY_DOOR, _touch_door)
	return true


func _walk(tile: Vector2i, then: Callable) -> void:
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if game.shore == river and game.walker.tile == tile:
			then.call())


func _pat(at: Vector3) -> void:
	var person: PersonModel = game.person
	var to := at - person.position
	person.rotation.y = atan2(to.x, to.z)
	person.action = "pat"
	person.strike = 1.0
	var run := _run
	await get_tree().create_timer(0.45).timeout
	if run == _run and person.action == "pat":
		person.action = ""


func _turn(i: int) -> void:
	_pat(BoathouseModels.LAMPS[i])
	_idle = 0.0
	if _busy or _turned[i] != float(_aims[i]):
		return
	_aims[i] = (_aims[i] + 1) % SIDES
	kept().aims = _aims.duplicate()
	game.sim.dirty = true
	sound("creak", 0.35, 1.5)
	game.buzz(0.12)
	if not _said.has("turn") and not is_open() and _right() == 0:
		_said.turn = true
		say(words.turn, 5.5)


func _touch_door() -> void:
	if is_open():
		if _busy:
			return
		if game.together.party:
			game.stories.say("company", 4.0)
		else:
			var inside: Pastime = game.pastimes.named("boathouse")
			if inside:
				inside.enter(river)
		return
	_pat(BoathouseModels.DOOR)
	sound("knock", 0.6, 0.9)
	game.buzz(0.12)
	say(words.shut, 5.5)


# --- It comes unlatched ---------------------------------------------------------------------------------------------------


func _opens() -> void:
	_busy = true
	kept().open = true  # Whatever calls them away now, it will be open when they are back.
	game.sim.mark_seen("boathouse_open")
	game.sim.dirty = true
	_run += 1
	var run := _run
	game.hud.hush()
	await get_tree().create_timer(0.8).timeout
	if run != _run:
		return
	for i in 5:  # Along the stage, one after another.
		game.sound.effect("note", pow(2.0, (NOTES[i] - 5) / 12.0), 0.24)
		await get_tree().create_timer(0.16).timeout
		if run != _run:
			return
	sound("knock", 0.8, 0.7)
	game.buzz(0.45)
	await get_tree().create_timer(0.5).timeout
	if run != _run:
		return
	sound("creak", 0.9, 0.7)
	var t := 0.0
	var seconds := 0.6 if game.view.still else 2.4
	while t < 1.0:
		await get_tree().process_frame
		if run != _run:
			return
		t = minf(1.0, t + get_process_delta_time() / seconds)
		_swung = smoothstep(0.0, 1.0, t) + 0.04 * sin(t * PI * 3.0) * (1.0 - t)
	_swung = 1.0
	_busy = false
	_idle = 0.0
	game.sound.play("found")
	if game.shore == river and game.mode == game.Mode.SHORE:
		say(words.open, 6.0)
		game.nipper.later(game.words.nipper.boathouse_open)
	game.save()


## Stands them on the boards before the door, for the way back out of it.
func out_of_the_door() -> void:
	_show_window()
	game.walker.enter(BY_DOOR, river.at, river.can_walk)
	game.person.rotation.y = PI
