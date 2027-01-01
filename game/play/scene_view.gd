class_name SceneView
extends Node
## A scene that takes the view: one of the big moments of the story. The player can't walk or touch anything while it is on,
## and can skip it from its first second. They are data/scenes.json, under "views". The small scenes, where everybody is free
## to walk about, are play/scenes.gd.
##
##   game.scene_view.begin("whose_hand", func() -> void: ...)
##
## Whoever begins one saves what it changes BEFORE that, so that skipping it, closing the game or a flat battery leaves the
## same home as watching it. This never touches the home. It has actors of its own, and those who live there are only not
## drawn meanwhile, so that watching it again is the same as the first time.
##
## A scene is {"id", "place", "cast", "shots"}, with "past": true for one in blue and white, as on a teacup. `cast` is {who: {model, kind, size, young, at, yaw}}, `at` in the place's own
## tiles. A shot is
##   {"frame": one of FRAMES, "on": [who, ...], "for": seconds, "join": "cut" or "melt", "acts": [...]}
## and may have "says" with "who"; "from", in degrees, the side it is seen from; "up", how steeply it looks down; "share", how much
## of the picture's height they take; "low", how far down it their middle is; "past", over whose shoulder. With words it lasts at least
## as long as they take to read.
##   near       one or two faces. `from` is measured from the way the first of `on` looks at the start of the shot
##   wide       all of them and where they are. `from` is measured from the way the place faces
##   over       past the shoulder of `past`, to the first of `on`
##   following  goes along with whoever moves, at the same distance and from the same side
##   still      as wide, and nobody moves
## An act is {"at": seconds into the shot, or nothing for how it is when the shot begins, "who": id} and one or more of
##   "stands": [x, y], there from now on, "goes": [[x, y], ...] with "pace", "does": what it plays, "mood": one of Face.MOODS, "looks": who, [x, y], "lens" or "", "turns": who or [x, y]
##
## The view never sweeps, and never goes dark: a shot is cut to, or the picture melts. With less movement every shot is one still
## picture, everybody already where they were going, and they all melt.

signal shown(id: String, shot: int)  ## A shot has begun. -1 is over, or skipped.

const FRAMES := ["near", "wide", "over", "following", "still"]
const FOV := 34.0
const MELT := 0.9  ## Seconds.
const HOLD := 0.1  ## Before that, for what has to be made ready behind the old picture.
const SHARE := {"near": 0.42, "wide": 0.22, "over": 0.34, "following": 0.30, "still": 0.22}
const UP := {"near": 0.10, "wide": 0.22, "over": 0.20, "following": 0.14, "still": 0.22}
const LOW := 0.58  ## How far down the picture their middle is, to leave room for words over it.
const OFF_GROUND := 0.3  ## Metres the view keeps over it.
const TURN := 6.0
const READS := [1.6, 0.06]  ## Seconds for any words, and for each letter.

var game: Node
var now := {}  ## The scene that is on, or {}.
var shot := -1
var actors := {}  ## {who: Node3D}
var clock := 0.0  ## Seconds into the shot.
var _stage: Node3D
var _done := Callable()
var _left := 0.0
var _acts := []  ## Those of this shot still to come.
var _goes := {}  ## {who: [points still to go, metres a second]}
var _turns := {}  ## {who: yaw}
var _looks := {}  ## {who: what}
var _eye := Vector3.ZERO
var _to := Vector3.ZERO
var _off := Vector3.ZERO  ## From whoever is followed to the view.
var _aim_off := Vector3.ZERO
var _hidden: Array[Node3D] = []
var _layer: CanvasLayer
var _bubble: Bubble
var _speaks := ""
var _was := {}
var _shot_before := ""


func _init(main: Node) -> void:
	game = main


static func all() -> Array:
	return Scenes.data.get("views", [])


static func by_id(id: String) -> Dictionary:
	for s: Dictionary in all():
		if s.id == id:
			return s
	return {}


## Whether a scene takes the place of the words somebody would say. Not before the whole of the new story is in.
static func may_show(id: String) -> bool:
	var is_open: bool = ProjectSettings.get_setting("shellbound/chapter_one", false)
	return is_open and not by_id(id).is_empty()


func is_on() -> bool:
	return not now.is_empty()


## Where whoever is looked at stands, for what must not hide them.
func middle() -> Vector3:
	return _to


func can_begin(id: String) -> bool:
	var s := by_id(id)
	return not is_on() and not s.is_empty() and game.shore != null and game.ashore.part().place == s.place and not game.together.away.on()


## False if it can't be shown from where the player is. Then `done` has not been called.
func begin(id: String, done := Callable()) -> bool:
	if not can_begin(id):
		return false
	var s := by_id(id)
	game.close.finish()
	game.scenes.stop()
	game.hud.hush()
	if game.walker.is_walking():
		game.walker.stop()
	now = s
	shot = -1
	_done = done
	_was = game.view.kept()
	_shot_before = game.view.shot
	_stage = Node3D.new()
	game.ashore.part().add_child(_stage)
	for who: String in s.cast:
		_enter(who, s.cast[who])
	_lay_over()
	_next()
	return true


## Over at once. The home is as it would be after watching it, because all of that was saved before.
func skip() -> void:
	if is_on():
		_end()


func _enter(who: String, how: Dictionary) -> void:
	var a := Regulars.make(game.look, how.model, int(how.get("kind", 0)))
	a.scale *= float(how.get("size", 1.0))
	a.young = float(how.get("young", 0.0))
	_stage.add_child(a)
	a.position = _point(how.at)
	a.rotation.y = deg_to_rad(float(how.get("yaw", 0.0)))
	a.mood = how.get("mood", "")
	a.play(how.get("does", "rest"))
	actors[who] = a


func _point(at: Array) -> Vector3:
	var area: Shore = game.ashore.part()
	var from: Vector2i = Shore.ORIGIN.get(area.place, Vector2i.ZERO)
	var p := Vector3(float(at[0]) + from.x - 7.5, 0, float(at[1]) + from.y - 7.5)
	return Vector3(p.x, area.floor_at(p.x, p.z), p.z)


# --- Shot by shot --------------------------------------------------------------------------------------------------------


func _next() -> void:
	shot += 1
	if shot >= now.shots.size():
		_end()
		return
	var s: Dictionary = now.shots[shot]
	clock = 0.0
	_finish_moves()
	_acts = s.get("acts", []).duplicate()
	_speaks = s.get("who", "")
	var words: String = game.islanders.fill(s.says) if s.has("says") else ""
	_left = maxf(float(s.get("for", 3.0)), (READS[0] + words.length() * READS[1]) * maxf(1.0, Paper.text) if words != "" else 0.0)
	while not _acts.is_empty() and not _acts[0].has("at"):  # So it was before anybody looked.
		_act(_acts.pop_front())
	for who: String in _turns:
		actors[who].rotation.y = _turns[who]
	if is_still():  # One picture of how the shot ends.
		for a: Dictionary in _acts:
			_act(a)
		_acts.clear()
		_finish_moves()
		for i in 40:
			_pose(0.05)
	_say(words)
	_aim(s)
	if shot == 0 or is_still() or s.get("join", "cut") == "melt":
		game.view.blink(HOLD, MELT)
	shown.emit(now.id, shot)


func is_still() -> bool:
	return game.view.still


func _say(words: String) -> void:
	if _bubble:
		_bubble.queue_free()
		_bubble = null
	if words == "":
		return
	_bubble = Bubble.new(str(Named.about(_speaks).name) if Named.all().has(_speaks) else "")
	_bubble.at = _head
	_bubble.still = is_still()
	_bubble.waits = game.view.is_leaving
	_layer.add_child(_bubble)
	_bubble.put(words)
	_bubble.modulate.a = 0.0
	if actors.has(_speaks) and not is_still():
		actors[_speaks].talking = 0.6 + words.length() * 0.04
	game.sound.voice(_speaks, words, actors[_speaks].mood if actors.has(_speaks) else "", 1.0)


func _head() -> Vector2:
	var node: Node3D = actors.get(_speaks)
	if node == null:
		return Vector2.INF
	var box := CloseUp.room_of(node)
	var at := Vector3(box.get_center().x, box.end.y, box.get_center().z)
	return Vector2.INF if game.view.is_position_behind(at) else game.view.unproject_position(at)


func step(dt: float) -> void:
	if not is_on():
		return
	if not is_instance_valid(_stage) or game.shore == null:  # The ground went from under it.
		_end()
		return
	_hide_others()
	if _bubble:
		var size: Vector2 = _bubble.get_viewport_rect().size
		_bubble.modulate.a = move_toward(_bubble.modulate.a, 0.0 if game.view.is_leaving() else 1.0, dt * 5.0)
		_bubble.lay(Rect2(16.0, 64.0, size.x - 32.0, size.y - 170.0), dt)
	if game.view.is_leaving():
		return
	clock += dt
	if not is_still():
		while not _acts.is_empty() and float(_acts[0].get("at", 0.0)) <= clock:
			_act(_acts.pop_front())
		if now.shots[shot].frame != "still":
			_pose(dt)
	if clock >= _left:
		_next()


func _act(a: Dictionary) -> void:
	var who: String = a.who
	var node: Animal = actors[who]
	if a.has("stands"):
		node.position = _point(a.stands)
	if a.has("mood"):
		node.mood = a.mood
	if a.has("does"):
		node.play(a.does)
	if a.has("looks"):
		_looks[who] = a.looks
	if a.has("turns"):
		var way := _spot(a.turns) - node.global_position
		_turns[who] = atan2(way.x, way.z) - _stage.global_rotation.y
	if a.has("goes"):
		_goes[who] = [a.goes.map(_point), float(a.get("pace", 1.0))]


func _spot(what: Variant) -> Vector3:
	return _stage.to_global(_point(what)) if what is Array else (actors[what] as Node3D).global_position


## Whoever is still on the way when a shot ends is there when the next begins.
func _finish_moves() -> void:
	for who: String in _goes:
		var to: Array = _goes[who][0]
		if not to.is_empty():
			var from: Vector3 = to[-2] if to.size() > 1 else actors[who].position
			actors[who].position = to[-1]
			_turns[who] = atan2(to[-1].x - from.x, to[-1].z - from.z)
			actors[who].play("rest")
	_goes.clear()
	for who: String in _turns:
		actors[who].rotation.y = _turns[who]
	_turns.clear()


func _pose(dt: float) -> void:
	for who: String in actors:
		var a: Animal = actors[who]
		var gone := 0.0
		if _goes.has(who):
			gone = _go_on(a, who, dt)
		elif _turns.has(who):
			a.rotation.y = lerp_angle(a.rotation.y, _turns[who], 1.0 - exp(-dt * TURN))
		var at: Variant = _looks.get(who, "")
		if at is String and at == "":
			a.gaze = Vector3.INF
		elif at is String and at == "lens":
			a.gaze = _eye
		else:
			a.gaze = _spot(at) + Vector3(0, 0.35, 0)
		a.step(dt, gone / a.scale.x)


func _go_on(a: Animal, who: String, dt: float) -> float:
	var to: Array = _goes[who][0]
	var off := Vector2(to[0].x - a.position.x, to[0].z - a.position.z)
	var by := off.limit_length(float(_goes[who][1]) * dt)
	var x := a.position.x + by.x
	var z := a.position.z + by.y
	a.position = Vector3(x, game.ashore.part().floor_at(x, z), z)
	a.play("go")
	if off.length() > 0.02:
		a.rotation.y = lerp_angle(a.rotation.y, atan2(off.x, off.y), 1.0 - exp(-dt * TURN))
	if off.length() <= by.length() + 0.001:
		to.pop_front()
		if to.is_empty():
			_goes.erase(who)
			a.play("rest")
	return by.length()


# --- The view --------------------------------------------------------------------------------------------------------------


## Set by who is in it and how large they are, so that nothing here is in metres.
func _aim(s: Dictionary) -> void:
	var box := AABB()
	for who: String in s.on:
		var its := CloseUp.room_of(actors[who])
		box = box.merge(its) if box.has_volume() else its
	var shape: Vector2 = game.get_viewport().get_visible_rect().size
	var wide := maxf(box.size.x, box.size.z)
	var high := box.size.y / float(s.get("share", SHARE[s.frame]))
	if s.on.size() > 1 and not s.has("share"):
		high = maxf(high, wide * 1.3 * shape.y / shape.x)
	var far := high / (2.0 * tan(deg_to_rad(FOV) * 0.5))
	var first: Node3D = actors[s.on[0]]
	var yaw := deg_to_rad(float(s.get("from", 0.0)))
	match s.frame:
		"near", "following":
			yaw += first.global_rotation.y
		"over":
			var back: Vector3 = actors[s.past].global_position - first.global_position
			yaw += atan2(back.x, back.z)
			far = maxf(far, Vector2(back.x, back.z).length() + CloseUp.room_of(actors[s.past]).size.y * 2.2)
		_:
			yaw += _stage.global_rotation.y
	var up := float(s.get("up", UP[s.frame]))
	_to = box.get_center()
	_eye = _to + Vector3(sin(yaw) * cos(up), sin(up), cos(yaw) * cos(up)) * far
	if s.frame == "over":  # A little over the top of their head, so that it stands low in the picture, whichever of the two is higher up.
		var theirs := CloseUp.room_of(actors[s.past])
		var top := Vector3(theirs.get_center().x, theirs.end.y, theirs.get_center().z)
		var flat := Vector2(top.x - _to.x, top.z - _to.z).length()
		_eye.y = lerpf(_to.y, top.y + theirs.size.y * (up + 0.15), far * cos(up) / maxf(flat, 0.1))
	_eye.y = maxf(_eye.y, _ground(_eye) + OFF_GROUND)
	_eye.y += _over_banks(_eye, Vector3(_to.x, box.position.y + 0.06, _to.z))
	_to.y += high * (float(s.get("low", LOW)) - 0.5)
	_off = _eye - first.global_position
	_aim_off = _to - first.global_position


## How much higher it must be for no bank to hide their feet.
func _over_banks(eye: Vector3, foot: Vector3) -> float:
	var up := 0.0
	for i in range(3, 20):  # Right at their feet the ground is always as high as they are.
		var k := i / 20.0
		up = maxf(up, (_ground(foot.lerp(eye, k)) + 0.05 - lerpf(foot.y, eye.y, k)) / k)
	return up


func _ground(at: Vector3) -> float:
	var area: Shore = game.ashore.part()
	var here := area.to_local(at)
	return area.to_global(Vector3(here.x, area.floor_at(here.x, here.z), here.z)).y


## Called by the game for every frame in which it aims the view. True while this does it.
func aims(dt: float) -> bool:
	if not is_on() or shot < 0:
		return false
	var s: Dictionary = now.shots[shot]
	if s.frame == "following" and not is_still():  # Level, because a hop would shake it.
		var at: Vector3 = actors[s.on[0]].global_position
		_eye = _eye.lerp(at + _off, 1.0 - exp(-dt * 12.0))
		_eye.y = maxf(_eye.y, _ground(_eye) + OFF_GROUND)
		_to = _to.lerp(at + _aim_off, 1.0 - exp(-dt * 12.0))
	game.view.put(dt, _eye, _to, FOV)
	return true


# --- What lies over it, and the end -----------------------------------------------------------------------------------------


## Nothing under it can be touched, and the one thing that can is Skip.
func _lay_over() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 50
	add_child(_layer)
	var catch := Control.new()
	catch.set_anchors_preset(Control.PRESET_FULL_RECT)
	catch.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(catch)
	if now.get("past", false):
		var glaze := ColorRect.new()
		glaze.set_anchors_preset(Control.PRESET_FULL_RECT)
		glaze.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var painted := ShaderMaterial.new()
		painted.shader = load("res://look/shaders/past.gdshader")
		painted.set_shader_parameter("brush", game.look.brush)
		glaze.material = painted
		_layer.add_child(glaze)
		_layer.move_child(glaze, 0)
	var b := Button.new()
	b.name = "Skip"
	b.text = "Skip"
	b.flat = true
	b.custom_minimum_size = Vector2(88, 48)
	b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	b.offset_top -= 24
	b.offset_bottom -= 24
	b.pressed.connect(skip)
	catch.add_child(b)
	game.hud.visible = false


func _hide_others() -> void:
	var there: Array[Node3D] = game.close.who_is_about()
	there.append(game.nipper.body)
	for group: Node in game.ashore.part().find_children("*", "NeighbourSpots", false, false):
		there.append(group)
	for each in there:
		if is_instance_valid(each) and each.visible and each.get_parent() != _stage:
			each.visible = false
			_hidden.append(each)


func _end() -> void:
	var id: String = now.id
	now = {}
	shot = -1
	for each in _hidden:
		if is_instance_valid(each):
			each.visible = true
	_hidden.clear()
	actors.clear()
	_goes.clear()
	_turns.clear()
	_looks.clear()
	_acts.clear()
	_bubble = null
	if is_instance_valid(_stage):
		_stage.queue_free()
	_layer.queue_free()
	game.hud.visible = true
	game.view.unframe(_shot_before, _was)
	game.view.blink(HOLD, MELT)
	shown.emit(id, -1)
	var then := _done
	_done = Callable()
	if then.is_valid():
		then.call()
