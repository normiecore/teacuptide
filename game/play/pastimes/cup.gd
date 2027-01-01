extends Pastime
## A cup of sea. A teacup hangs from a bent rod at the open side of the garden. Let it down, leave it there for as long
## as you like, draw it up, and somebody has got in. Look for a while, then tip it: whoever is somebody goes down the old
## barnacle below and lives in the crab's shell from then on (sea_room.gd), and the rest goes back in the sea. Who it can
## be is in cup_scenes.gd.
## While it floats somebody comes and nudges it, and then pulls. Being quick then makes the unusual ones likelier, and
## that is all it does: there is always somebody in it, and every one of them can come to those who take their time.
## Only this is kept: who was seen lately, where the cup is and what is in it.
##
## Friends sit in a row beside it, and any of them can let it down, draw it up or tip it. The phone of whoever lives there
## settles what happens. Said between phones: all {s, d, i, r}, from the host, how it stands: stage, down or not, who is in it,
## and whether the rod is away. b {b, n}, from the host, what somebody at the other end does. do {do, q}, from a guest, what they
## want done with it. f [x, z], from anybody, a finger in the water.

const FOOT := Vector3(-3.55, 9.66, 2.2)  ## Of the rod, in the home. Where the legs leave the most room, see _aside().
const SEAT := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-3.50, 9.40, 3.72))  ## On the edge of the grass, legs over the sea.
const SEATS := [0.0, 0.80, -0.80]  ## Along the edge from there, for friends.
const ASIDE := 1.20  ## The rod is swung round to the front while nobody is at it, where it can be seen from the garden.
const HANGS := 9.62  ## Height of the cup's foot when it is drawn up.
const AFLOAT := -0.13  ## The same in the water, in the world.
const HOLD := 20.0  ## How near the lower part of the cane, in points, a touch counts.
const FASTEST := 0.34  ## Of the whole way, each second.
const PULL := 330.0  ## Points a thumb slides for the whole way down.
const VIEW := 3.0  ## Where the player looks into the cup from: from beside the rod, with the sea behind it.
const TURNED := VIEW - 0.85  ## The handle is towards them.
const HELLO := 60.0  ## After this long the first touch only says hello.
const NIPPER := "There's a cup on a string at the edge, out over the sea. Same set as my hat. Let it down some time. Somebody always gets in."
const FIRST := "Let it down to the sea, and wait. Somebody always gets in."
const NUDGED := "Feel that? Somebody's having a look at it. When it pulls, be quick."
const HANDS_OFF := 45.0  ## After this long untouched it is only seen to be nudged, not felt or heard.
const PULLED := 0.115  ## How far down a pull takes it.

enum { ROD, SETTING, OPEN, TIPPING }  ## On its string, on its way to the stone, standing there to be looked into, being tipped.

var stage := ROD
var low := 0.0  ## How far down it is, 0 to 1.
var goal := 0.0
var now := 0.0
var water := ShaderMaterial.new()
var dim := 0.0  ## The light here goes down for a moment.
var scene: CupScenes.Tiny
var inside := ""  ## Which one it is, or "" for an empty cup.
var _root: Node3D
var _cup := Node3D.new()
var _in := Node3D.new()  ## The middle of its water, and everything in it.
var _rod: Node3D
var _string: Node3D
var _sling: Node3D
var _rings: MeshInstance3D
var _pour: MeshInstance3D
var _drops := MultiMeshInstance3D.new()
var _falling: Array = []  ## [where, how fast] of each drop.
var _drip := 0.0
var _speed := 0.0
var _turning := 0.0
var _deep := false  ## Whether the view has gone down with the cup.
var _t := 0.0  ## Seconds into setting down or tipping.
var _was_in := false  ## Whether it was in the water a moment ago.
var _filled := false
var _splash := 9.0
var _swing := Vector3.ZERO  ## How far it hangs out of true, and how fast that changes.
var _swinging := Vector3.ZERO
var _tip_was := Vector3.INF
var _aside_now := Vector3.ZERO
var _from := Transform3D.IDENTITY
var _look := Vector3.INF  ## What the view looks at, in the home.
var _idle := 0.0
var _pressed_at := Vector2.ZERO
var _slid := 0.0
var _held := false
var _low_was := 0.0
var _stirs := false
var _ignore := false
var _marks: Array[Vector4] = []
var _trail: Array[Vector4] = []
var _still_for := -1.0
var _bite := Bite.new(_nudged)
var _quick := false  ## It was drawn up just as somebody pulled.
var _again := 0.0
var _theirs := {}  ## At a friend's, how it stands there. It is never kept here.
var _bit := Bite.AWAY
var _gone := false  ## Whether the others know the rod to be away.
var _told_f := 0.0
var _went := false  ## Whoever was in it has gone down the barnacle already, while it is being tipped.


# --- Making it --------------------------------------------------------------------------------------------------------


func build() -> void:
	water.shader = load("res://look/shaders/cup_water.gdshader")
	water.set_shader_parameter("brush", game.look.brush)


func kept() -> Dictionary:
	return _theirs if _is_guest() else super()


func _is_guest() -> bool:
	return game.together.away.on()


## Friends who are at it now.
func _friends() -> Array:
	return game.together.alongside.at("cup")


func begin() -> void:
	if is_instance_valid(_root) and _root.get_parent() != game.here_home():
		_root.queue_free()
		_root = null
	if not is_instance_valid(_root):
		_make()
	_root.visible = _is_here()
	var had: Dictionary = kept()
	if had.get("seen") is Array and had.seen.size() > 1 and not _is_guest() and not game.sim.seen("cup_twice"):  # A home from before the rod came off.
		game.sim.mark_seen("cup_twice")
	stage = ROD
	_bite.stop()  # Nothing of a pull at the home that was open before.
	_quick = false
	_again = 0.0
	_clear()
	var at: String = str(had.get("at", "rod"))
	var id: String = str(had.get("scene", ""))
	goal = 1.0 if at == "water" else 0.0
	low = goal
	_was_in = low > 0.5
	_filled = _was_in
	if CupScenes.ALL.has(id) and at != "water":
		inside = id
		if at == "stone":
			stage = OPEN
			_cup.transform = _standing()
	_show_scene(false)
	_speed = 0.0
	_rod.rotation.y = ASIDE if stage == ROD and low == 0.0 else 0.0
	_tip_was = Vector3.INF
	_place(0.0)


func _is_here() -> bool:
	return _theirs.has("at") and game.together.is_together() if _is_guest() else Guide.cup_is_out(game.sim)


func _make() -> void:
	_root = Node3D.new()
	game.here_home().add_child(_root)
	if _is_guest():  # Their barnacle, which is sea_room.gd's at home.
		game.look.put_mesh(SeaRoomModels.barnacle(), _root, game.pastimes.named("sea_room").FOOT).scale = Vector3.ONE * game.pastimes.named("sea_room").BIG
	_rod = Node3D.new()
	_rod.position = FOOT
	_root.add_child(_rod)
	game.look.put_mesh(SeaCupModels.rod(SeaCupModels.LINE), _rod)
	game.look.put_mesh(SeaCupModels.ledge(SeaCupModels.STAND), _root, FOOT).scale = Vector3.ONE * SeaCupModels.SMALL
	_string = game.look.put_mesh(SeaCupModels.string(), _root)
	_sling = game.look.put_mesh(SeaCupModels.sling(), _root)
	_sling.scale = Vector3.ONE * SeaCupModels.SMALL
	_cup = Node3D.new()
	_cup.scale = Vector3.ONE * SeaCupModels.SMALL
	_root.add_child(_cup)
	game.look.put_mesh(SeaCupModels.cup(), _cup)
	_in = Node3D.new()
	_in.position.y = SeaCupModels.WATER
	_in.rotation.y = VIEW - TURNED  # So that +z in there is towards whoever looks in.
	_cup.add_child(_in)
	var top := MeshInstance3D.new()
	top.mesh = SeaCupModels.surface()
	top.material_override = water
	top.scale = Vector3.ONE / SeaCupModels.SMALL
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top.extra_cull_margin = 0.1
	_in.add_child(top)
	_rings = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3.2
	_rings.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/cup_rings.gdshader")
	_rings.material_override = paint
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_rings)
	_pour = game.look.put_mesh(SeaCupModels.pour(), _root, Vector3.ZERO, false)
	_pour.visible = false
	_drops = MultiMeshInstance3D.new()
	_drops.multimesh = MultiMesh.new()
	_drops.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_drops.multimesh.mesh = SeaCupModels.drop()
	_drops.multimesh.instance_count = 14
	_drops.material_override = game.look.paint
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.custom_aabb = AABB(Vector3(-9, -3, -1), Vector3(8, 16, 7))
	_drops.visible = false
	_root.add_child(_drops)
	_falling.clear()


## The paint of everything else, except that a second colour can spread over it from one spot: that of the cup.
func octopus_skin() -> ShaderMaterial:
	var skin: ShaderMaterial = game.look.paint.duplicate()
	var other := Shader.new()
	other.code = game.look.paint.shader.code.replace("uniform float bend = 0.0;", "uniform vec3 spot = vec3(0.0);\nuniform float reach = 0.0;\nuniform vec3 own = vec3(0.8, 0.3, 0.2);\nvarying vec3 object_pos;\nuniform float bend = 0.0;").replace("	extra = UV2;", "	extra = UV2;\n	object_pos = VERTEX;").replace("	base = paint_.rgb;", """
	vec3 mine = mix(lin(own), lin(vec3(0.98, 0.76, 0.52)), smoothstep(0.62, 0.72, sin(object_pos.x * 17.0) * sin(object_pos.y * 15.0 + 1.0) * sin(object_pos.z * 16.0 + 0.5) * 2.4) * 0.8);
	float wave = 0.20 + 0.035 * sin(atan(object_pos.z, object_pos.x) * 7.0);
	vec3 cups = mix(lin(vec3(1.0, 0.945, 0.84)), lin(vec3(0.42, 0.66, 0.70)), smoothstep(wave - 0.012, wave + 0.012, object_pos.y));
	cups = mix(cups, lin(vec3(0.85, 0.41, 0.29)), smoothstep(0.026, 0.016, abs(object_pos.y - wave - 0.065)));
	float edge = distance(object_pos, spot) + 0.05 * sin(object_pos.x * 21.0 + object_pos.z * 17.0);
	base = mix(mine, cups, smoothstep(reach, reach - 0.05, edge) * step(0.001, reach));""")
	skin.shader = other
	return skin


# --- Somebody at it ---------------------------------------------------------------------------------------------------


## They come while the player sits there with the cup in the water, for as long as it is.
func _wait_for_them(dt: float) -> void:
	if not on and _friends().is_empty() or stage != ROD or low < 1.0 or goal < 1.0:
		if _bite.stage != Bite.AWAY or _bite.dip > 0.0:
			_bite.dip = maxf(0.0, _bite.dip - dt * 4.0)
			_bite.near = maxf(0.0, _bite.near - dt * 1.5)
			if _bite.dip + _bite.near == 0.0:
				_bite.begin()
		return
	_bite.follows = _is_guest()
	_bite.step(dt)
	if _bite.stage != _bit:
		_bit = _bite.stage
		if not _is_guest():
			share({"b": _bit})
	if _again > 0.0:  # A pull is felt twice, like a tug.
		_again -= dt
		if _again <= 0.0 and _idle < HANDS_OFF:
			game.buzz(0.8)


func _nudged(how_hard: float) -> void:
	_splash = 0.0 if how_hard == 1.0 else 0.55
	if not game.view.still:
		_swinging += Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05)) * (1.0 + how_hard)
	if how_hard < 1.0 and not _is_guest():
		share({"b": Bite.NUDGING, "n": snappedf(how_hard, 0.01)}, false)
	if _idle > HANDS_OFF or not on:
		return
	game.buzz(0.3 + 0.7 * how_hard)
	if how_hard == 1.0:
		_again = 0.16
		wet(0.75, 0.75)
		game.sound.effect("rope", 0.85, 0.5)
	else:
		wet(0.22, 1.5)
		if not super.kept().has("nudged"):
			super.kept().nudged = true
			say(NUDGED, 5.0)


# --- What is in it ----------------------------------------------------------------------------------------------------


func _place_name() -> String:
	return "sea" if game.crab_is_moving() else str(game.sim.state.crab.place)


## The sea has filled it. Who got in is only settled now.
func _fill() -> void:
	if _is_guest():  # Their phone says who it is.
		return
	if game.story_play.brings_up(_cup):  # Something else has come up with it.
		_quick = false
		_note_down()
		return
	var seen: Array = kept().get_or_add("seen", [])
	inside = CupScenes.choose(_place_name(), game.light_now(), seen, _quick)
	seen.append(inside)
	if seen.size() > 1:
		game.sim.mark_seen("cup_twice")
	while seen.size() > 40:
		seen.pop_front()
	_quick = false
	_note_down()


func _clear() -> void:
	if is_instance_valid(scene):
		scene.queue_free()
	scene = null
	inside = ""
	dim = 0.0


## The little life is only made and moved while somebody is looking at it.
func _show_scene(on: bool) -> void:
	_in.visible = inside != ""
	if not on or inside == "":
		if is_instance_valid(scene):
			scene.queue_free()
		scene = null
		water.set_shader_parameter("cover", 1.0)
		for off: String in ["sky", "moon", "sparks", "storm", "broken"]:
			water.set_shader_parameter(off, 0.0)
		water.set_shader_parameter("lamp", Vector3.ZERO)
		return
	if is_instance_valid(scene):
		return
	_marks.clear()
	_trail.clear()
	scene = CupScenes.make(inside, self)
	_in.add_child(scene)


func _note_down() -> void:
	var had := kept()
	had.at = "stone" if stage in [OPEN, SETTING] else ("water" if goal > 0.5 else "rod")
	had.scene = inside
	game.sim.dirty = true
	if not _is_guest():
		share(for_newcomer())


# --- For whoever lives in it ------------------------------------------------------------------------------------------


func ring(at: Vector3, strength := 1.0) -> void:
	_marks.push_front(Vector4(at.x * SeaCupModels.SMALL, at.z * SeaCupModels.SMALL, 0.0, strength))
	if _marks.size() > 6:
		_marks.resize(6)


func stir(at: Vector3) -> void:
	var p := Vector2(at.x, at.z) * SeaCupModels.SMALL
	if _trail.is_empty() or Vector2(_trail[0].x, _trail[0].y).distance_to(p) > 0.022 or _trail[0].z > 0.25:
		_trail.push_front(Vector4(p.x, p.y, 0.0, 1.0))
		if _trail.size() > 12:
			_trail.resize(12)


func wet(loud: float, pitch := 1.0) -> void:
	if game.sound.has("plop"):
		sound("plop", loud, pitch)
	else:
		game.sound.effect("water", pitch * 1.15, loud * 0.7)


## Where the player's own eyes are, seen from in there.
func eye() -> Vector3:
	return (_in.global_transform.affine_inverse() * game.view.global_position).limit_length(20.0)


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func tap_home(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var near := gap_to(at)
	if near > 1.0 or not _is_guest() and game.pastimes.named("sea_room").gap_to(at) < near:  # The barnacle is close by on the screen.
		return false
	if game.is_sure():
		go_to()
	return true


## How far a touch is from the cup, or from the lower part of the rod, where a hand would hold it. 1 is as far as a touch
## still counts. The rod only answers along that part while the cup is down in the sea, out of sight.
## The rest of the cane and the string don't answer. They reach across half the picture, and what is seen past them, the
## crab, the shore or the sea, is what is meant there.
func gap_to(at: Vector2) -> float:
	if not _is_here() or not is_instance_valid(_root):
		return INF
	var best := INF
	var cup: Vector3 = _cup.global_transform * Vector3(0, 2.0, 0)
	if not is_hidden(cup):
		best = game.screen_gap(cup, at) / clampf(game.screen_gap(cup + game.view.global_transform.basis.x * 0.5, game.view.unproject_position(cup)), 22.0, 32.0)
	if is_away():
		return best
	var grip: Vector3 = _rod.global_transform * Vector3(-0.05, 0.30, 0)
	if not is_hidden(grip):
		best = minf(best, game.screen_gap(grip, at) / 24.0)
	for i in 2 if low > 0.3 else 0:
		var a: Vector3 = _rod.global_transform * (SeaCupModels.LINE[i] as Vector3)
		var b: Vector3 = _rod.global_transform * (SeaCupModels.LINE[i + 1] as Vector3)
		if is_hidden(a.lerp(b, 0.5)) or game.view.is_position_behind(a) or game.view.is_position_behind(b):
			continue
		var near := Geometry2D.get_closest_point_to_segment(at, game.view.unproject_position(a), game.view.unproject_position(b))
		best = minf(best, near.distance_to(at) / HOLD)
	return best


func idea() -> Dictionary:
	if not _is_here() or not is_instance_valid(_root) or inside != "":
		return {}
	return {"say": NIPPER, "at": _cup.global_position}


func began() -> void:
	if is_away():  # Whoever comes for the cup has brought the rod.
		bring_back()
	_idle = 0.0
	_held = false
	_look = game.here_home().to_local(game.view._focus)
	game.sound.effect("tap", 0.8, 0.5)
	_sit()
	if stage == OPEN:
		_show_scene(true)
		_look_in()
	else:
		_look_out()
	if not super.kept().has("told"):
		super.kept().told = true
		say(FIRST, 5.0)


## Beside the cup's stone, on the edge of the grass, with their legs over the sea. Never between the cup and the view.
func _sit() -> void:
	var here: Vector2i = game.walker.tile
	var tile: Vector2i = game.free_tile_near(Vector2i(0, 5))
	for y: int in [5, 4, 3, 2, 1]:
		if game.open_at_home(Vector2i(0, y)):
			tile = Vector2i(0, y)
			break
	var seat := _free_seat()
	if here == tile and game.walker.is_seated() and game.person.position.distance_to(seat.origin) < 0.1:
		return
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if on or game.pastimes.named("open_sea").on:
			game.walker.take_seat(_free_seat(), "sit"))


func ended() -> void:
	dim = 0.0
	_quick = false
	_held = false
	_let_go_of_water()
	if _is_guest() or not _friends().is_empty():  # Somebody else is still at it, or it is theirs. It goes on without the player.
		if is_instance_valid(_in):
			_show_scene(false)
			_note_down()
		if game.walker.is_walking() or game.walker.is_seated():
			game.walker.stop()
		return
	_bite.begin()
	if stage == TIPPING:
		_empty()
	elif stage == SETTING:
		stage = OPEN
		_cup.transform = _standing()
	elif stage == ROD:
		goal = roundf(goal)
	_show_scene(false)
	_note_down()
	if game.walker.is_walking() or game.walker.is_seated():
		game.walker.stop()


## Rod, cup and open sea. The view goes down with the cup, comes round between the legs, and comes up with it again.
## Garden laid on that side would be in front of the barnacle, so then it is seen from the other way.
func _look_out() -> void:
	_deep = low > (0.28 if _deep else 0.40)
	if _deep:
		look_from = {"at": _look_point, "yaw": -2.30, "pitch": 0.36, "distance": 4.9, "fov": 50.0, "lift": 0.0}
	else:
		var round_boards := Land.map(game.here_sim()).keys().any(func(t: Vector2i) -> bool: return t.x < 0 and t.y in [0, 1, 2, 3])
		look_from = {"at": _look_point, "yaw": -1.15 if round_boards else -2.72, "pitch": 0.30 if round_boards else 0.16, "distance": 10.2, "fov": 50.0, "lift": 0.0}


## Down into the cup at a slant.
func _look_in() -> void:
	look_from = {"at": _look_point, "yaw": VIEW, "pitch": 0.94, "distance": 1.66, "fov": 36.0, "lift": 0.0}


func _look_wants() -> Vector3:
	if stage in [OPEN, SETTING]:
		var there := _standing().origin + Vector3(0, 0.20, 0)
		if stage == OPEN:
			return there
		return (_cup.position + Vector3(0, 0.20, 0)).lerp(there, smoothstep(0.3, 1.5, _t))  # The cup is kept in sight on its way in.
	var up := FOOT + Vector3(-2.05, 0.30, 0.2)
	var here := _cup.position + Vector3(0.0, 0.95, 0)
	return up.lerp(here, smoothstep(0.02, 0.35, low))


## It moves with the home, so nothing in the cup trembles when the crab walks.
func _look_point() -> Vector3:
	var at: Vector3 = game.here_home().to_global(_look)
	game.view._focus = at
	return at


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not is_instance_valid(_root) or _root.get_parent() != game.here_home():
		begin()
	if not _root.visible:
		if _is_here():
			_root.visible = true
		return
	now += dt
	_tell_of_rod()
	var gone := _is_gone()
	if gone != _gone:
		_gone = gone
		if not _is_guest():
			share(for_newcomer())
		elif not gone:
			on_foot()
		elif on:
			leave()
	if gone:
		_stand_alone()
		return
	if not on and game.shore and stage == ROD and low == goal:
		return
	var turned := 0.0 if on or stage != ROD or low > 0.0 or goal > 0.0 else ASIDE
	if game.view.still:
		_rod.rotation.y = turned
	else:
		_turning = lerpf(_turning, clampf((turned - _rod.rotation.y) * 2.6, -0.9, 0.9), 1.0 - exp(-dt * 4.0))
		_rod.rotation.y += _turning * dt
	_idle += dt
	match stage:
		ROD: _move(dt)
		SETTING: _set_down(dt)
		TIPPING: _tip(dt)
	_place(dt)
	_fall(dt)
	if not on:
		return
	if stage == ROD and _deep != (low > (0.28 if _deep else 0.40)):
		_look_out()
	if game.view.pace < 1.5:
		game.view.pace = 1.5
	_look = _look.lerp(_look_wants(), 1.0 - exp(-dt * (3.0 if stage != SETTING else 6.0)))
	if game.walker.is_seated():
		game.person.look_at_point(_cup.global_position + Vector3(0, 0.2, 0), 0.5)
	if stage in [SETTING, OPEN]:
		_live(dt)
	game.view.veil = maxf(game.view.veil, dim)


## Up and down on its string, with some weight to it.
func _move(dt: float) -> void:
	if absf(_rod.rotation.y) > 0.25 and not game.view.still:  # Not before the rod is out over open water.
		return
	_wait_for_them(dt)
	if on and goal > 0.0 and low < 0.12 and not _is_guest() and (game.story_play.parts[0].holds_cup() or game.story_play.parts[0].cup_goes_down(_cup, func() -> void: _swinging += Vector3(0.34, 0, 0.22))):
		goal = minf(goal, 0.1) if _held else goal  # Somebody else would like a turn first.
		low = minf(low, 0.1)
		_speed = 0.0
		return
	if low == goal and _speed == 0.0:
		if low == 0.0 and inside != "" and (on or not _friends().is_empty()) and not _held and not _is_guest():
			_set_out()
		elif low == 0.0 and on and not _held:
			game.story_play.came_up()
		return
	if game.view.still and not _held:  # There behind a blink, and never seen to fly.
		if _still_for < 0.0:
			_still_for = 0.0
			if on:
				game.view.blink()
		_still_for += dt
		if _still_for < 0.24:
			return
		_still_for = -1.0
		low = goal
		_speed = 0.0
	else:
		var way := goal - low
		var want := clampf(way * (9.0 if _held else 1.9), -FASTEST * (3.0 if _held else 1.0), FASTEST * (3.0 if _held else 1.0))
		_speed = lerpf(_speed, want, 1.0 - exp(-dt * (12.0 if _held else 3.2)))
		low = clampf(low + _speed * dt, 0.0, 1.0)
		if absf(goal - low) < 0.0015 and absf(_speed) < 0.02:
			low = goal
			_speed = 0.0
	var is_in := low > 0.972
	if is_in and not _was_in:
		_was_in = true
		_filled = true
		_splash = 0.0
		_swinging += Vector3(0.10, 0, 0.16)
		wet(0.8, 0.85)
	elif _was_in and low < 0.955:
		_was_in = false
		if _filled:
			_filled = false
			_fill()
			_show_scene(false)
			_drip = 3.2
			_splash = 0.0
			wet(0.6, 1.1)


func _set_out() -> void:
	stage = SETTING
	_t = 0.0
	_from = _cup.transform
	_show_scene(on)
	_look_in()
	_note_down()


## Where the cup stands to be looked into. Its handle is towards the garden.
func _standing() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, TURNED).scaled(Vector3.ONE * SeaCupModels.SMALL), FOOT + SeaCupModels.STAND + Vector3(0, 0.004, 0))


func _set_down(dt: float) -> void:
	_t += dt if not game.view.still else 9.0
	var k := smoothstep(0.0, 1.0, clampf(_t / 1.7, 0.0, 1.0))
	var to := _standing()
	var at := _from.origin.lerp(to.origin, k) + Vector3(-0.15 * sin(k * PI), 0.42 * sin(k * PI) * (1.0 - 0.4 * k), 0.25 * sin(k * PI))
	var turned := Quaternion(_from.basis.orthonormalized()).slerp(Quaternion(to.basis.orthonormalized()), k) * Quaternion(Vector3.FORWARD, 0.10 * sin(k * TAU))
	_cup.transform = Transform3D(Basis(turned).scaled(Vector3.ONE * SeaCupModels.SMALL), at)
	if _t >= 1.7:
		stage = OPEN
		_cup.transform = to
		game.sound.effect("clay", 0.9, 0.7)
		ring(Vector3.ZERO, 0.6)
		_note_down()


func tip(told := false) -> void:
	if stage != OPEN and not told or _asks("tip", told):
		return
	_let_go_of_water()
	stage = TIPPING
	_t = 0.0
	_from = _cup.transform
	dim = 0.0
	_splash = 9.0
	_went = false
	_look_out()
	_note_down()


## Whoever was in it has a home below, and what was only sea has not.
func _goes_in() -> void:
	if _went or _is_guest() or not SeaLife.stays(inside):
		return
	_went = true
	game.pastimes.named("sea_room").let_in(inside)


## Said once in full, and in a word for some time after that.
func _say_where() -> void:
	if not on or not _went:
		return
	var times := int(kept().get("went", 0))
	kept().went = times + 1
	if times == 0:
		say(game.words.sea_room.went % game.crab_name(), 7.0)
	elif times < 4 and not game.sim.seen("in_the_shell"):
		say(game.words.sea_room.went_again, 3.0)


## Out over the edge, over on its side, and back to its string.
func _tip(dt: float) -> void:
	var before := _t
	_t += dt
	if game.view.still:
		_goes_in()
		_say_where()
		_empty()
		wet(0.5, 1.0)
		return
	var stays := SeaLife.stays(inside)
	var out: Vector3 = game.pastimes.named("sea_room").mouth() + Vector3(0.30, 1.35, 0) if stays else FOOT + Vector3(-1.15, 0.62, 0.55)
	var home := _hangs_at()
	var a := smoothstep(0.0, 0.85, _t)
	var over := smoothstep(0.55, 1.25, _t) * smoothstep(2.55, 1.85, _t)
	var b := smoothstep(2.0, 3.3, _t)
	var at := _from.origin.lerp(out, a).lerp(home.origin, b) + Vector3(0, 0.25 * sin(a * PI) + 0.2 * sin(b * PI), 0)
	var turned := Quaternion(_from.basis.orthonormalized()).slerp(Quaternion(home.basis.orthonormalized()), b)
	_cup.transform = Transform3D(Basis(Quaternion(Vector3.BACK, 2.05 * over) * turned).scaled(Vector3.ONE * SeaCupModels.SMALL), at)
	# What was in it goes with the water.
	var run := clampf((_t - 0.98) / 0.95, 0.0, 1.0)
	if _t > 0.98 and before <= 0.98:
		wet(0.7, 0.8)
	if run > 0.0 and _in.visible:
		_in.position = Vector3(0, SeaCupModels.WATER + run * 9.0, 0)
		_in.scale = Vector3.ONE * maxf(0.02, 1.0 - run * 2.4)
		if run > 0.4:
			_show_nobody()
	_pour.visible = run > 0.0 and run < (0.82 if stays else 1.0)
	if run > 0.42:
		_goes_in()
	if _pour.visible:
		var lip := Vector3(0, INF, 0)
		for i in 12:  # The lowest place on its rim.
			var edge := _cup.transform * Vector3(cos(i * TAU / 12.0) * 2.1, 2.95, sin(i * TAU / 12.0) * 2.1)
			if edge.y < lip.y:
				lip = edge
		var fallen := maxf(0.0, run - 0.45) / 0.55
		_pour.position = lip + Vector3(0.02 - 0.35 * fallen, -5.5 * fallen * fallen, 0)
		_pour.scale = Vector3(1.0, 0.15 + 2.1 * smoothstep(0.0, 0.6, run), 1.0) * (1.0 - 0.5 * fallen)
		if stays:  # No further than the water in the barnacle.
			_pour.scale.y = minf(_pour.scale.y, maxf(0.05, _pour.position.y - game.pastimes.named("sea_room").mouth().y))
		_pour.rotation.z = -0.22 * (1.0 - run)
		_drip -= dt
		if _drip <= 0.0:
			_drip = 0.05
			_drop(lip + Vector3(randf_range(-0.12, 0.05), -0.1, randf_range(-0.12, 0.12)), Vector3(randf_range(-0.7, -0.1), 0, randf_range(-0.3, 0.3)))
	if _t > 2.3 and before <= 2.3:
		if not stays:
			wet(0.35, 1.3)
		_say_where()
	if _t >= 3.3:
		game.sound.effect("clay", 1.25, 0.35)
		_empty()


func _show_nobody() -> void:
	_in.visible = false
	if is_instance_valid(scene):
		scene.visible = false


func _empty() -> void:
	_goes_in()  # Also when somebody was called away halfway.
	_went = false
	_clear()
	stage = ROD
	low = 0.0
	goal = 0.0
	_speed = 0.0
	_was_in = false
	_filled = false
	_drip = 0.0
	_pour.visible = false
	_in.position = Vector3(0, SeaCupModels.WATER, 0)
	_in.scale = Vector3.ONE
	_in.visible = false
	if on:
		_look_out()
	_note_down()


# --- Where everything is ----------------------------------------------------------------------------------------------


func _tip_of_rod() -> Vector3:
	return _rod.transform * (SeaCupModels.LINE[-1] as Vector3)


## On its string, wherever that is just now.
func _hangs_at() -> Transform3D:
	var tip_at := _tip_of_rod()
	var out: Transform3D = game.here_home().global_transform
	var under := out * Vector3(tip_at.x, 0.0, tip_at.z)
	var bob := 0.028 * sin(now * 1.45) + 0.014 * sin(now * 2.3 + 1.0)
	under.y = AFLOAT + bob - (PULLED * _bite.dip if not game.view.still else 0.0)
	var sea := out.affine_inverse() * under
	var floats := smoothstep(0.96, 1.0, low)
	var y := lerpf(HANGS, sea.y - bob * (1.0 - floats), low)
	var long := tip_at.y - y
	var at := Vector3(tip_at.x, y, tip_at.z) + _aside_now * low + Vector3(_swing.x, 0, _swing.z) * minf(long, 4.0) * (1.0 - 0.6 * floats)
	var lean := Basis(Quaternion(Vector3.UP, (Vector3(tip_at.x, tip_at.y, tip_at.z) - at).normalized())) if long > 0.3 else Basis()
	var rock := Basis.from_euler(Vector3(0.10 * sin(now * 1.2), 0, 0.12 * sin(now * 1.45 + 0.6)) * floats)
	return Transform3D((lean * rock * Basis(Vector3.UP, 0.9 + 0.35 * sin(now * 0.23) + low * 2.4)).scaled(Vector3.ONE * SeaCupModels.SMALL), at)


func _place(dt: float) -> void:
	var still: bool = game.view.still
	# The rod gives under a full cup, and springs when the cup is in the water.
	var load := 0.030 if inside != "" and stage == ROD else (-0.030 * smoothstep(0.96, 1.0, low) if stage == ROD else -0.02)
	load += 0.075 * _bite.dip
	_rod.rotation.z = lerpf(_rod.rotation.z, load + (0.0 if still else 0.006 * sin(now * 1.1) + _speed * 0.05), 1.0 - exp(-dt * (3.0 if _bite.dip < 0.05 else 12.0)))
	_sway(dt, still)
	if stage == ROD:
		_aside(dt)
		_cup.transform = _hangs_at()
		_sling.transform = _cup.transform
	else:  # The empty sling hangs from its string, its cords together.
		var free := _hangs_at()
		var open := smoothstep(0.25, 0.0, _t) if stage == SETTING else (smoothstep(3.05, 3.3, _t) if stage == TIPPING else 0.0)
		var thin := lerpf(0.42, 1.0, open)
		_sling.transform = Transform3D(free.basis * Basis.from_scale(Vector3(thin, 1.0, thin)), free.origin)
	var top := _tip_of_rod()
	var ends := _sling.transform * Vector3(0, SeaCupModels.KNOT + 0.3, 0)
	var line := top - ends
	_string.transform = Transform3D(Basis(Quaternion(Vector3.UP, line.normalized())) * Basis.from_scale(Vector3(1, line.length(), 1)), ends)
	var wet_now := smoothstep(0.965, 0.995, low) if stage == ROD else 0.0
	_splash += dt
	_rings.visible = wet_now > 0.0 or _splash < 1.3
	if _rings.visible:
		var out: Transform3D = game.here_home().global_transform
		var at := out * _cup.position
		_rings.transform = out.affine_inverse() * Transform3D(Basis(), Vector3(at.x, 0.035, at.z))
		var paint: ShaderMaterial = _rings.material_override
		paint.set_shader_parameter("now", now if not still else 0.0)
		paint.set_shader_parameter("amount", maxf(wet_now, clampf(1.3 - _splash, 0.0, 1.0)))
		paint.set_shader_parameter("splash", _splash)
		paint.set_shader_parameter("afloat", wet_now)
		var r := lerpf(1.45, 0.42, smoothstep(0.0, 1.0, _bite.near))
		paint.set_shader_parameter("visitor", Vector4(cos(_bite.round) * r, sin(_bite.round) * r, _bite.round, smoothstep(0.05, 0.45, _bite.near)))


## A long string swings when the crab sets off and when the cup is started or stopped, and comes to rest again.
func _sway(dt: float, still: bool) -> void:
	if dt <= 0.0 or still:
		_swing = Vector3.ZERO
		return
	var at: Vector3 = game.here_home().to_global(_tip_of_rod())
	if _tip_was != Vector3.INF:
		var went: Vector3 = game.here_home().global_transform.basis.inverse() * (at - _tip_was) / dt
		went.y = 0.0
		_swinging -= went.limit_length(2.0) * dt * 0.06
	_tip_was = at
	_swinging += (-_swing * 5.2 + Vector3(sin(now * 0.7), 0, cos(now * 0.53)) * 0.05) * dt
	_swinging *= exp(-dt * 0.9)
	_swing = (_swing + _swinging * dt).limit_length(0.16)


## The crab's legs come by below, when it walks. The string keeps behind the hind one on this side: it is held out of its
## way and drifts back.
func _aside(dt: float) -> void:
	var want := 0.0
	if low > 0.3 and dt > 0.0:
		var into: Transform3D = game.here_home().global_transform.affine_inverse()
		var top := _tip_of_rod()
		var long: float = maxf(top.y - _cup.position.y, 0.5)
		var most := 0.0
		var limbs: Array = game.crab.limbs()  # Thigh, shin and toe of each leg, right and left in turn, from the front.
		for k: int in [15, 16, 17]:
			var here: Transform3D = into * limbs[k][0]
			var end: float = limbs[k][1].end.z
			for i in 17:
				var p: Vector3 = here * Vector3(0, 0, end * i / 16.0)
				if absf(p.x - top.x) > 1.0 or p.y > top.y or p.y < _cup.position.y - 0.6:
					continue
				var part := clampf((top.y - p.y) / long, 0.3, 1.0)
				most = minf(most, (p.z - 1.6 - top.z) / part)
		want = most
	_aside_now.z = lerpf(_aside_now.z, clampf(want, -2.2, 2.2), 1.0 - exp(-dt * 4.0))


# --- Drops ------------------------------------------------------------------------------------------------------------


func _drop(at: Vector3, speed: Vector3) -> void:
	if _falling.size() < _drops.multimesh.instance_count:
		_falling.append([at, speed])


func _fall(dt: float) -> void:
	if stage == ROD and _drip > 0.0 and low < 0.95:
		var before := _drip
		_drip -= dt
		if int(before * 7.0) != int(_drip * 7.0) and randf() < _drip * 0.45:
			_drop(_cup.position + Vector3(randf_range(-0.09, 0.09), -0.03, randf_range(-0.09, 0.09)), Vector3.ZERO)
	_drops.visible = not _falling.is_empty()
	if not _drops.visible:
		return
	for i in range(_falling.size() - 1, -1, -1):
		var one: Array = _falling[i]
		one[1].y -= 7.0 * dt
		one[0] += one[1] * dt
		if one[0].y < 0.0:
			_falling.remove_at(i)
	for i in _drops.multimesh.instance_count:
		_drops.multimesh.set_instance_transform(i, Transform3D(Basis(), _falling[i][0]) if i < _falling.size() else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))


# --- Looking into it --------------------------------------------------------------------------------------------------


func _live(dt: float) -> void:
	for list: Array[Vector4] in [_marks, _trail]:
		for i in list.size():
			list[i].z += dt
	var six := PackedVector4Array(_marks)
	six.resize(6)
	water.set_shader_parameter("rings", six)
	var twelve := PackedVector4Array(_trail)
	twelve.resize(12)
	water.set_shader_parameter("stirs", twelve)
	water.set_shader_parameter("now", now)
	if not is_instance_valid(scene):
		return
	scene.time += dt
	if scene.touching():
		scene.held += dt
	scene.live(dt)
	scene.pressed = false


func _let_go_of_water() -> void:
	_stirs = false
	if is_instance_valid(scene):
		scene.finger = Vector3.INF


## Where a touch meets the water, in the measures of whoever lives there.
func on_water(at: Vector2) -> Vector3:
	var into := _in.global_transform.affine_inverse()
	var from: Vector3 = into * game.view.project_ray_origin(at)
	var way: Vector3 = into.basis * game.view.project_ray_normal(at)
	if absf(way.y) < 0.0001:
		return Vector3.INF
	var hit := from - way * (from.y / way.y)
	return Vector3(hit.x, 0, hit.z)


## Down into the sea, while it hangs there. Up again comes by itself, and somebody pulling says when.
func trail() -> Dictionary:
	return {"id": "cup", "path": across([[0.62, 0.34], [0.62, 0.60]])} if stage == ROD and inside == "" and goal == 0.0 and low < 0.05 else {}


## Whether the rod has gone along in the bag. The cup waits on its stone.
func is_away() -> bool:
	return Friends.yes(_theirs.get("gone")) if _is_guest() else Fishing.is_along(game.sim)


func _stand_alone() -> void:
	_cup.transform = _standing()
	for gone: Node3D in [_rod, _string, _sling, _rings, _drops, _pour]:
		gone.visible = false


func bring_back() -> void:
	Fishing.take_along(game.sim, false)
	on_foot()
	game.sound.effect("wood" if game.sound.has("wood") else "tap", 0.9, 0.5)


## The rod with the cup on it stands where it always did.
func on_foot() -> void:
	_rod.visible = true
	_string.visible = true
	_sling.visible = true
	_rod.rotation.y = ASIDE
	_tip_was = Vector3.INF
	_place(0.0)


## Said by Nipper when it is the turn of it, once, and only at home, where the rod is.
func _tell_of_rod() -> void:
	if _is_guest() or not Fishing.is_open(game.sim) or game.mode != game.Mode.HOME or Fishing.of(game.sim).told.has("open"):
		return
	Fishing.of(game.sim).told.open = true
	game.sim.dirty = true
	game.nipper.later(game.words.fishing.open)


func also() -> Dictionary:
	if _is_guest() or not _friends().is_empty():  # The rod stays for whoever sits there.
		return {}
	if game.pastimes.named("open_sea").is_open() and stage == ROD and low == 0.0 and goal == 0.0 and inside == "" and not _held:
		return {"say": game.words.fishing.sea, "do": game.pastimes.named("open_sea").start}
	return {"say": game.words.fishing.along, "do": _take_along} if Fishing.is_open(game.sim) and stage == ROD and low == 0.0 and goal == 0.0 and inside == "" and not _held else {}


## Off its foot and into the bag, with the bucket. The cup stays.
func _take_along() -> void:
	var flying: MeshInstance3D = game.look.put_mesh(FishingModels.rod(), game, Vector3.ZERO, false)
	flying.global_position = _rod.global_position
	Fishing.take_along(game.sim)
	_stand_alone()
	leave()
	game.sound.effect("rope", 1.1, 0.5)
	game.into_satchel(flying, flying.queue_free)
	var told: Dictionary = Fishing.of(game.sim).told
	game.hud.say(game.words.fishing.taken_again if told.has("taken") else game.words.fishing.taken, 3.0 if told.has("taken") else 7.0)
	told.taken = true


## Down, up and out, one after another for as long as anybody likes.
func next_step() -> Dictionary:
	if stage == OPEN:
		return step_of("tip", _tips_out)
	if stage != ROD or inside != "" or _held:
		return {}
	if low < 0.05 and goal == 0.0:
		return step_of("down", _sends.bind(true))
	if low == 1.0 and goal == 1.0:
		return step_of("pull", _sends.bind(false), {"calls": true}) if _bite.in_time() else step_of("up", _sends.bind(false))
	return {}


func _sends(down: bool) -> void:
	_idle = 0.0
	_quick = not down and low == 1.0 and _bite.in_time()
	_send(down)


func _tips_out() -> void:
	_idle = 0.0
	tip()


func touched(event: InputEvent) -> void:
	var away := _idle
	_idle = 0.0
	if event is InputEventScreenTouch and event.pressed:
		_pressed_at = event.position
		_slid = 0.0
		_ignore = false
		if stage == OPEN:
			_press_water(event.position)
		elif stage == ROD:
			if goal == 1.0:
				_quick = low == 1.0 and _bite.in_time()
			_ignore = away > HELLO and not _quick  # Whoever sat waiting for the pull has been looking all along.
			_low_was = low
		if away > HELLO and not _stirs and not _quick:
			_ignore = true
	elif event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed_at))
		if _ignore:
			return
		if stage == OPEN:
			if _stirs:
				_drag_water(event.position)
			elif _slid > 80.0:
				_ignore = true
				tip()
		elif stage == ROD and _slid > game.TAP_SLIP and not _is_guest():
			_held = true
			goal = clampf(_low_was + (event.position.y - _pressed_at.y) / PULL, 0.0, 1.0)
	elif event is InputEventScreenTouch:
		var tapped: bool = _slid <= game.TAP_SLIP and not event.canceled
		if stage == OPEN:
			if _stirs:
				_let_go_of_water()
			elif tapped and not _ignore:
				tip()
		elif stage == ROD and not _ignore:
			if not tapped and not event.canceled and _is_guest():
				_send(event.position.y > _pressed_at.y)
			elif tapped and inside == "" and not _is_guest() and game.pastimes.named("sea_room").gap_to(event.position) < 1.0:
				game.pastimes.named("sea_room").enter()
			elif tapped:
				_send(goal < 0.5)
			elif _held:  # A little way is enough to say which way is meant.
				var by := goal - _low_was
				_send(goal > 0.5 if absf(by) < 0.10 else by > 0.0)
		_held = false


func _send(down: bool) -> void:
	if _asks("down" if down else "up"):
		return
	var to := float(down)
	if inside != "" and stage == ROD:  # It is full already and on its way up.
		to = 0.0
	if _quick and goal == 0.0:  # On its way up with it. One more tap out of joy does not send it back.
		to = 0.0
	if to > 0.0:
		_quick = false
	elif _quick and goal > 0.0:  # Got it. It comes up with a jerk.
		_speed = -FASTEST * 1.6
		_drip = 3.2
		game.buzz(0.6)
	if to != goal or _held:
		game.sound.effect("rope", 1.0 if down else 1.12, 0.45)
	goal = to
	_note_down()


func _press_water(at: Vector2) -> void:
	var p := on_water(at)
	var middle: Vector2 = game.view.unproject_position(_cup.global_transform * Vector3(0, 2.0, 0))
	var side: Vector2 = game.view.unproject_position(_cup.global_transform * Vector3(0, 2.0, 0) + game.view.global_transform.basis.x * 0.25)
	if p == Vector3.INF or p.length() > SeaCupModels.WIDE * 1.12:
		if at.distance_to(middle) < middle.distance_to(side) * 1.06:  # On the cup itself. It rings, and then it is tipped.
			game.sound.effect("clay", 1.5, 0.3)
			ring(Vector3.ZERO, 0.6)
		return
	_stirs = true
	if is_instance_valid(scene):
		scene.finger = p.limit_length(SeaCupModels.WIDE * 0.92)
		scene.pressed = true
		scene.held = 0.0


func _drag_water(at: Vector2) -> void:
	if not is_instance_valid(scene):
		return
	var p := on_water(at)
	if p == Vector3.INF:
		return
	p = p.limit_length(SeaCupModels.WIDE * 0.92)
	if _marks.is_empty() or Vector2(_marks[0].x, _marks[0].y).distance_to(Vector2(p.x, p.z) * SeaCupModels.SMALL) > 0.045:
		ring(p, 0.45)
	scene.finger = p
	if now - _told_f > 0.12:
		_told_f = now
		share({"f": [snappedf(p.x, 0.01), snappedf(p.z, 0.01)]}, false)


# --- With friends -----------------------------------------------------------------------------------------------------


## The rod has gone along in the bag, or stands here for something else. (That has a rod of its own on this foot.)
func _is_gone() -> bool:
	return is_away() or not _is_guest() and (game.pastimes.named("open_sea").on or game.pastimes.named("sailing").on)


func visit_began() -> void:
	_theirs = {}
	_gone = false


func for_newcomer() -> Dictionary:
	return {"all": {"s": stage, "d": goal > 0.5, "i": inside, "r": _is_gone()}} if is_instance_valid(_root) and _is_here() else {}


## The nearest place in the row where nobody sits.
func _free_seat() -> Transform3D:
	for along: float in SEATS:
		var seat := SEAT.translated(Vector3(0, 0, along))
		if not game.together.company.sits_at(seat.origin):
			return seat
	return SEAT


func may_join() -> bool:
	return _is_here() and not _is_gone() and game.together.my_place() == 0 and SEATS.any(func(along: float) -> bool: return not game.together.company.sits_at(SEAT.origin + Vector3(0, 0, along)))


func go_to() -> void:
	if _is_guest() and is_away():
		game.hud.say(Friends.say_in("alongside", "cup_rod", {"host": game.together.host_name()}), 4.0)
	elif not _friends().is_empty() and not may_join():
		game.hud.say(Friends.say_in("alongside", "cup_full"), 3.0)
	else:
		start()


## A guest's hand on it. Whoever lives there does it, and then it happens on every phone.
func _asks(what: String, told := false) -> bool:
	if told or not _is_guest():
		return false
	if _quick and what == "up":
		game.buzz(0.6)
	share({"do": what, "q": _quick})
	_quick = false
	return true


func heard(id: String, with: Dictionary) -> void:
	var from_host: bool = _is_guest() and game.together.party != null and id == game.together.party.host
	if with.get("all") is Dictionary:
		if from_host:
			_stands(with.all)
	elif with.has("b"):
		var what := Friends.whole(with.b, -1)
		if from_host and what >= 0 and what <= Bite.LEAVING and is_instance_valid(_root) and stage == ROD and low > 0.9:
			_bite.told(what, clampf(Friends.number(with.get("n")), 0.0, 0.9))
	elif with.has("do"):
		if _is_guest() or id not in _friends() or _held:
			return
		match with.do:
			"tip":
				tip()
			"down", "up":
				if stage == ROD and (with.do == "up" or inside == ""):
					_quick = with.do == "up" and low == 1.0 and Friends.yes(with.get("q"))
					_send(with.do == "down")
	elif with.has("f") and Friends.is_point(with.f, 2) and on and stage == OPEN:
		var p := Vector3(with.f[0], 0, with.f[1]).limit_length(SeaCupModels.WIDE * 0.92)
		ring(p, 0.45)
		stir(p)


## How it stands at theirs. What moves there moves here.
func _stands(how: Dictionary) -> void:
	var is_new := not _theirs.has("at")
	var to := clampi(Friends.whole(how.get("s")), ROD, TIPPING)
	var who: String = how.i if how.get("i") is String and CupScenes.ALL.has(how.i) else ""
	var down := Friends.yes(how.get("d"))
	_theirs = {"at": "stone" if to in [SETTING, OPEN] and who != "" else "water" if down else "rod", "scene": who, "gone": Friends.yes(how.get("r"))}
	if is_new or not is_instance_valid(_root) or _root.get_parent() != game.here_home():
		begin()
		return
	if who == "" and to in [SETTING, OPEN]:
		return
	match to:
		ROD:
			if stage in [SETTING, OPEN]:
				_empty()
			if stage == TIPPING:  # It is done in a moment here, too.
				return
			if float(down) != goal:
				game.sound.effect("rope", 1.0 if down else 1.12, 0.45)
			goal = float(down)
			if who != inside:
				inside = who
				_show_scene(false)
		SETTING, OPEN:
			if stage == TIPPING:
				_empty()
			if stage == ROD:
				inside = who
				low = 0.0
				goal = 0.0
				_speed = 0.0
				_was_in = false
				_filled = false
				_set_out()
		TIPPING:
			if stage in [SETTING, OPEN]:
				tip(true)
