extends Pastime
## The sea in the big crab's shell. An old barnacle grows below the garden, under the rod with the cup, and its mouth is
## full of water. Whoever got in the cup goes down there when it is tipped, and lives in the hollow underneath from then
## on. A touch on the barnacle goes down after them: a dry floor, a stone to sit on, and the sea standing up by itself.
## Nobody in there wants anything. What is kept is in sea_life.gd; besides that `told`, what has been said once.

const FOOT := Vector3(-5.02, 7.80, 2.42)  ## Of the barnacle, in the home. Clear of boards laid on that side (core/land.gd).
const BIG := 1.0
const UP := 220.0  ## The room stands this far over the sea, where nothing else is, so that nothing has to be hidden.
const VIEW := {"yaw": 0.0, "pitch": 0.075, "distance": 9.6, "fov": 50.0, "lift": 1.05}
const SEATED := {"yaw": 0.0, "pitch": 0.05, "distance": 8.7, "fov": 52.0, "lift": 1.55}
const ENTRY := Vector2i(-1, 1)
const STONE := Vector2i(0, 2)
const RINGS := 6
const PEEP := [16.0, 34.0]  ## Seconds between two signs of life at the barnacle's mouth.
const SOONER := 0.35  ## Until somebody has been down there, it is only this part of that.
const GLINT := 2.4  ## Seconds from one glint at its mouth to the next, until then.

var words: Dictionary
var paint: ShaderMaterial  ## Of everything in the water.
var finger := Vector3.INF  ## In the water, in the room, or INF.
var day := 1.0
var folk: Array[SeaLife.Living] = []
var _dry: ShaderMaterial
var _skin: ShaderMaterial
var _wall: ShaderMaterial
var _front: ShaderMaterial
var _root: Node3D
var _sea: Node3D
var _out: Node3D  ## The barnacle.
var _pool: ShaderMaterial
var _fresh := ""  ## Who has just been let in and has not been seen down there yet.
var _yaw := 0.0
var _at := Vector3.ZERO
var _rings: Array[Vector4] = []
var _pressed := Vector2.INF
var _slid := 0.0
var _down_for := 0.0
var _spoke := {}  ## Which of its lines each has said.
var _leaving := false
var _run := 0  ## Goes up each time they come or go, so that what was under way knows to stop.
var _peep := 9.0
var _swell := 0.0  ## The water in the barnacle's mouth, just after something went in or looked out.
var _spots: Array[Vector4] = []
var _leaper: Node3D  ## Somebody small who jumps out at the top now and then, and back in.
var _leap := 9.0
var _now := 0.0
var _star: MeshInstance3D  ## The glint, as on anything else that is waiting to be found.
var _star_on := false


func build() -> void:
	words = game.words.sea_room


func begin() -> void:
	_run += 1
	SeaLife.remember(game.sim)
	_fresh = ""
	_peep = 9.0
	if not is_instance_valid(_out):
		_grow()
	_out.visible = is_here()


## It has grown there for years, but nobody looks at it before there is a cup.
func is_here() -> bool:
	return Guide.cup_is_out(game.sim)


func _grow() -> void:
	_out = Node3D.new()
	_out.position = FOOT
	_out.scale = Vector3.ONE * BIG
	game.home.add_child(_out)
	game.look.put_mesh(SeaRoomModels.barnacle(), _out)
	_pool = ShaderMaterial.new()
	_pool.shader = load("res://look/shaders/cup_water.gdshader")
	_pool.set_shader_parameter("brush", game.look.brush)
	_pool.set_shader_parameter("wide", SeaRoomModels.RIM)
	_pool.set_shader_parameter("tint", Vector3(0.10, 0.62, 0.66))
	_pool.set_shader_parameter("cover", 0.92)
	var top := MeshInstance3D.new()
	top.mesh = SeaCupModels.surface()
	top.material_override = _pool
	top.scale = Vector3(1, 0, 1) * (SeaRoomModels.RIM / (SeaCupModels.WIDE * SeaCupModels.SMALL)) + Vector3.UP
	top.position.y = SeaRoomModels.WATER
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_out.add_child(top)
	_leaper = game.look.put_mesh(SeaCupModels.piece("silver"), _out, Vector3.ZERO, false)
	_leaper.scale = Vector3.ONE * 1.5
	_leaper.visible = false
	_star = Shore._star()
	_star.position = Vector3(0, SeaRoomModels.WATER + 0.35, 0)
	_out.add_child(_star)


# --- From outside -----------------------------------------------------------------------------------------------------


## Where the water in the barnacle's mouth is, in the home.
func mouth() -> Vector3:
	return FOOT + Vector3(0, SeaRoomModels.WATER * BIG, 0)


## How far a touch is from the barnacle. 1 is as far as a touch still counts.
func gap_to(at: Vector2) -> float:
	if not is_here() or not is_instance_valid(_out):
		return INF
	var middle: Vector3 = game.home.to_global(mouth() - Vector3(0, 0.15, 0))
	if game.view.is_position_behind(middle):
		return INF
	var p: Vector2 = game.view.unproject_position(middle)
	var side: Vector2 = game.view.unproject_position(middle + game.view.global_transform.basis.x * 0.72)
	return at.distance_to(p) / maxf(p.distance_to(side), 26.0)


func tap_home(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var cup: Pastime = game.pastimes.named("cup")
	if gap_to(at) > minf(1.0, cup.gap_to(at)) or is_hidden(game.home.to_global(mouth())):
		return false
	if game.is_sure():
		enter()
	return true


func idea() -> Dictionary:
	if not is_here() or game.sim.seen("in_the_shell") or SeaLife.is_empty(game.sim):
		return {}
	return {"say": words.nipper % game.crab_name(), "at": game.home.to_global(mouth())}


## Whoever was in the cup goes in at the barnacle's mouth.
func let_in(kind: String, place := "", light := "") -> void:
	if place == "":
		place = "sea" if game.crab_is_moving() else str(game.sim.state.crab.place)
	SeaLife.let_in(game.sim, kind, place, light if light != "" else game.light_now())
	_fresh = kind
	_swell = 1.0
	_spots.push_front(Vector4(0, 0, 0, 1.0))
	game.sound.effect("plop" if game.sound.has("plop") else "water", 0.8, 0.8)
	game.buzz(0.35)


# --- In and out -------------------------------------------------------------------------------------------------------


func enter() -> void:
	if on or _leaving or not is_here() or game.together.party != null or game.mode not in [game.Mode.HOME, game.Mode.PASTIME]:
		return
	if game.mode == game.Mode.PASTIME:
		game.pastimes.leave()
	_run += 1
	var run := _run
	game.hud.close()
	game.hud.hush()
	_swell = 1.0
	game.sound.effect("water", 0.8, 0.7)
	game.set_mode(game.Mode.MOVING)
	await game._turn_page(func() -> void:
		if run == _run and game.mode == game.Mode.MOVING and game.shore == null and game.together.party == null:
			start())
	if run != _run:
		return
	if not on:
		if game.mode == game.Mode.MOVING:
			game.set_mode(game.Mode.HOME)
		return
	await get_tree().create_timer(0.9).timeout
	if run != _run:
		return
	var first: bool = not game.sim.seen("in_the_shell")
	game.sim.mark_seen("in_the_shell")
	if SeaLife.is_empty(game.sim):
		say(words.empty, 6.0)
	elif first:
		say(words.first % game.crab_name(), 6.0)
	elif _fresh != "":
		say(words.arrived % about(_fresh).name, 4.5)
	_fresh = ""


func began() -> void:
	_yaw = game.crab.yaw()
	_at = Vector3(game.crab.position.x, UP, game.crab.position.z)
	day = {"dawn": 0.72, "day": 1.0, "dusk": 0.45, "night": 0.0}[game.light_now()]
	_make()
	game.look.show_outside(false)
	game.weather.visible = false
	game.view.environment.background_color = Color("04161c").lerp(Color("020509"), 1.0 - day)
	game.person.reparent(_root, false)
	game.person.visible = true
	game.person.action = ""
	game.walker.enter(ENTRY, tile_at, can_walk)
	game.person.rotation.y = PI
	finger = Vector3.INF
	_pressed = Vector2.INF
	_rings.clear()
	look_from = VIEW.duplicate()
	look_from.at = _focus
	game.view.cut()
	sit()


func _focus() -> Vector3:
	return _root.global_transform * Vector3(0, 1.55, 0.6)


## With the page turning, back to where they stood in the garden.
func back() -> void:
	if not on or _leaving:
		return
	_leaving = true
	_run += 1
	var run := _run
	game.hud.hush()
	game.sound.play("step")
	await game._turn_page(func() -> void:
		if run == _run and on:
			leave())
	if run == _run:
		_leaving = false


func ended() -> void:
	_run += 1
	_leaving = false
	finger = Vector3.INF
	folk.clear()
	game.walker.stop()
	game.person.action = ""
	game.person.reparent(game.home, false)
	game.walker.enter(game.free_tile_near(Vector2i(0, 4)), game.home.tile_middle, game.open_at_home)
	game.look.show_outside(true)
	game.weather.visible = true
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	game.view.cut()


# --- Making it --------------------------------------------------------------------------------------------------------


func _paint_of(settings := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://look/shaders/sea_room.gdshader")
	m.set_shader_parameter("day", day)
	for key: String in settings:
		m.set_shader_parameter(key, settings[key])
	return m


## Only when somebody goes down, and gone again when they leave.
func _make() -> void:
	_root = Node3D.new()
	_root.name = "sea_room"
	game.add_child(_root)
	paint = _paint_of()
	_wall = _paint_of({"bare": 1.0})
	_skin = _paint_of({"octopus": 1.0})
	_dry = _paint_of({"dry": 1.0})
	_front = ShaderMaterial.new()
	_front.shader = load("res://look/shaders/sea_face.gdshader")
	_front.set_shader_parameter("day", day)
	_front.set_shader_parameter("sparks", SeaLife.shown(game.sim, "plankton") / 3.0)
	_stand()
	for each: Array in [[SeaRoomModels.whorl(), _dry], [SeaRoomModels.ground(), _dry], [SeaRoomModels.back(), _wall], [SeaRoomModels.garden(), paint], [SeaRoomModels.face(), _front]]:
		var node: MeshInstance3D = game.look.put_mesh(each[0], _root, Vector3.ZERO, false)
		node.material_override = each[1]
	_sea = Node3D.new()
	_root.add_child(_sea)
	folk.clear()
	for kind: String in SeaLife.CLASSES:
		for n in SeaLife.shown(game.sim, kind) * int(SeaLife.EACH.get(kind, 1)):
			var one := SeaLife.make(kind, n, self)
			_sea.add_child(one)
			if one.position == Vector3.ZERO:
				one.position = one.somewhere()
			one.goal = one.position if one.goal == Vector3.ZERO else one.goal
			if kind == _fresh and n == SeaLife.shown(game.sim, kind) - 1 and one.has_method("steer"):  # Down from the barnacle's mouth, and past the glass.
				one.position = Vector3(1.1, 6.6, -2.2) if one.low > 0.0 and not kind in ["village", "octopus", "shrimps", "hermit", "seahorse"] else one.position
				one.here = 7.0
			folk.append(one)
			one.live(0.0)
	_bring_caught()


## The paint of the dry side, for those in the spring.
func dry_paint() -> ShaderMaterial:
	return _dry


## Those from ashore, and what was made for them.
func _bring_caught() -> void:
	for each: Array in SeaLife.caught(game.sim, false) + SeaLife.caught(game.sim, true):
		var one := SeaLife.make(each[0], each[1], self) as SeaLife.Caught
		_sea.add_child(one)
		if not one.fresh:
			one.position = one.somewhere()
			one.goal = one.position
			if each[0] == _fresh and each[1] == 0:
				one.position = Vector3(1.1, 6.6, -2.2)
				one.here = 7.0
		folk.append(one)
		one.live(0.0)
	if not SeaLife.caught(game.sim, true).is_empty():
		for each: Array in [[SeaRoomModels.spring(), _dry], [SeaRoomModels.spring_water(), _dry]]:
			var node: MeshInstance3D = game.look.put_mesh(each[0], _root, SeaRoomModels.SPRING, false)
			node.material_override = each[1]
	if SeaLife.caught(game.sim, false).any(func(c: Array) -> bool: return Wildlife.all()[c[0]].caught.where.any(func(w: Dictionary) -> bool: return w.place == "river_mouth")):
		var roots: MeshInstance3D = game.look.put_mesh(SeaRoomModels.roots(), _root, Vector3.ZERO, false)
		roots.material_override = paint


## The crab may be walking meanwhile. The room turns with it, so that nothing in here is seen to.
func _stand() -> void:
	_yaw = game.crab.yaw()
	_root.global_transform = Transform3D(Basis(Vector3.UP, _yaw), _at)
	var into := _root.global_transform.affine_inverse()
	for each: ShaderMaterial in [paint, _wall, _dry, _skin]:
		each.set_shader_parameter("room", Projection(into))


## That of the octopus.
func skin() -> ShaderMaterial:
	return _skin


## The room in the world.
func space() -> Transform3D:
	return _root.global_transform


func hour() -> float:
	return lerpf(22.5, 12.0, day)


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	return out


static func tile_at(t: Vector2i) -> Vector3:
	return Vector3(t.x * 0.95, 0.03, 0.05 + t.y * 0.95)


static func can_walk(t: Vector2i) -> bool:
	return absi(t.x) <= 1 and t.y >= 1 and t.y <= 3


## On the stone, with their back to us and the whole sea in front of them.
func sit() -> void:
	var run := _run
	game.walker.go([STONE] as Array[Vector2i], false, func() -> void:
		if on and run <= _run:
			game.walker.take_seat(Transform3D(Basis(Vector3.UP, PI), SeaRoomModels.STONE + Vector3(0, SeaRoomModels.SEAT - 0.32, -0.12)), "sit")
			look_from = SEATED.duplicate()
			look_from.at = _focus)


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_now += dt
	if not on:
		_outside(dt)
		return
	if not is_instance_valid(_root):
		return
	_stand()
	_down_for += dt
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i].z += dt
		if _rings[i].z > 2.4:
			_rings.remove_at(i)
	var six := PackedVector4Array(_rings)
	six.resize(RINGS)
	_front.set_shader_parameter("rings", six)
	_front.set_shader_parameter("finger", Vector3(finger.x, finger.y, 1.0) if finger.is_finite() else Vector3.ZERO)
	for one in folk:
		one.time += dt
		one.live(dt)


## Whether somebody lives there and the player has never been down to see. Said once in words, which are easily missed,
## and not at all to those whose cup was tipped before there was a sea in here.
func is_news() -> bool:
	return not game.sim.seen("in_the_shell") and not SeaLife.is_empty(game.sim)


## A light catches the barnacle until then. It is looked for afresh each time, and never shines through the garden.
func _glint() -> void:
	var t := fposmod(_now, GLINT) / 1.2
	if t < 0.1 or game.view.still:
		_star_on = game.ideas_on and game.mode in [game.Mode.HOME, game.Mode.PASTIME] and is_news()
		if _star_on:
			_star_on = not is_hidden(game.home.to_global(mouth()))
	_star.visible = _star_on and (game.view.still or t < 1.0)
	if _star.visible:
		_star.scale = Vector3.ONE * (1.1 if game.view.still else maxf(0.01, sin(t * PI)) * 1.2)


## Something stirs in the barnacle's mouth now and then, once somebody lives there.
func _outside(dt: float) -> void:
	if not is_instance_valid(_out):
		return
	if not _out.visible:
		_out.visible = is_here()
		return
	if game.shore != null:
		return
	_swell = maxf(0.0, _swell - dt * 0.5)
	for i in range(_spots.size() - 1, -1, -1):
		_spots[i].z += dt
		if _spots[i].z > 3.5:
			_spots.remove_at(i)
	_peep -= dt
	if _peep <= 0.0:
		_peep = SeaLife.dice.randf_range(PEEP[0], PEEP[1]) * (SOONER if is_news() else 1.0)
		if not SeaLife.is_empty(game.sim) and not game.view.still:
			_swell = 0.6
			_spots.push_front(Vector4(SeaLife.dice.randf_range(-0.15, 0.15), SeaLife.dice.randf_range(-0.15, 0.15), 0.0, 1.0))
			_leap = 0.0
	_glint()
	_leap += dt / 0.95
	_leaper.visible = _leap < 1.0
	if _leaper.visible:
		_leaper.position = Vector3(lerpf(-0.24, 0.24, _leap), SeaRoomModels.WATER - 0.12 + 0.85 * sin(_leap * PI), 0.05)
		_leaper.basis = Basis.from_euler(Vector3(lerpf(-1.1, 1.1, _leap), PI * 0.5, 0)).scaled(Vector3.ONE * 1.5)
	var six := PackedVector4Array(_spots.slice(0, 6))
	six.resize(6)
	_pool.set_shader_parameter("rings", six)
	_pool.set_shader_parameter("now", _now if not game.view.still else 0.0)
	_pool.set_shader_parameter("lamp", Vector3(0, 0, (0.55 if not SeaLife.is_empty(game.sim) else 0.15) * (1.0 + _swell)))


# --- Touches ----------------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed)) if _pressed.is_finite() else 0.0
		_reach(event.position, _slid > 24.0)
	elif event.pressed:
		_pressed = event.position
		_slid = 0.0
		_down_for = 0.0
		_reach(event.position, false)
	else:
		var was := _pressed
		_pressed = Vector2.INF
		finger = Vector3.INF
		if not event.canceled and was.is_finite() and _slid <= game.TAP_SLIP and _down_for < 0.6:
			_tap(event.position)


## Where a touch goes through this depth, in the room.
func at_depth(at: Vector2, z: float) -> Vector3:
	var into := _root.global_transform.affine_inverse()
	var from: Vector3 = into * game.view.project_ray_origin(at)
	var way: Vector3 = into.basis * game.view.project_ray_normal(at)
	return from + way * ((z - from.z) / way.z) if way.z < -0.01 else Vector3.INF


func in_water(p: Vector3) -> bool:
	return p.is_finite() and Vector2((p.x - SeaRoomModels.MIDDLE.x) / SeaRoomModels.HALF.x, (p.y - SeaRoomModels.MIDDLE.y) / SeaRoomModels.HALF.y).length() < 1.0


func _reach(at: Vector2, draws: bool) -> void:
	var p := at_depth(at, SeaRoomModels.FACE)
	if not in_water(p) or _on_floor(at).is_finite():
		finger = Vector3.INF
		return
	finger = at_depth(at, SeaLife.FRONT)
	if draws and (_rings.is_empty() or Vector2(_rings[0].x, _rings[0].y).distance_to(Vector2(p.x, p.y)) > 0.45):
		_ring(p, 0.45)


func _ring(p: Vector3, strong: float) -> void:
	_rings.push_front(Vector4(p.x, p.y, 0.0, strong))
	if _rings.size() > RINGS:
		_rings.resize(RINGS)


## Where a touch meets the dry floor, or INF where the water is nearer.
func _on_floor(at: Vector2) -> Vector3:
	var into := _root.global_transform.affine_inverse()
	var from: Vector3 = into * game.view.project_ray_origin(at)
	var way: Vector3 = into.basis * game.view.project_ray_normal(at)
	if way.y > -0.01:
		return Vector3.INF
	var p := from - way * (from.y / way.y)
	return p if p.z > SeaRoomModels.FACE + 0.15 else Vector3.INF


## Whoever is nearest to a touch, or null.
func nearest(at: Vector2) -> SeaLife.Living:
	var best: SeaLife.Living = null
	var least := 1.0
	for one in folk:
		var middle := space() * one.position
		var p: Vector2 = game.view.unproject_position(middle)
		var reach := maxf(p.distance_to(game.view.unproject_position(middle + space().basis.x * one.wide)), 24.0)
		var gap := at.distance_to(p) / reach
		if gap < least:
			least = gap
			best = one
	return best


func _tap(at: Vector2) -> void:
	var here := space()
	if game.screen_gap(here * (game.person.position + Vector3(0, 0.6, 0)), at) < 30.0:
		game.sound.play("tap")
		game.person.play("wave")
		return
	var rope := game.view.unproject_position(here * SeaRoomModels.ROPE) as Vector2
	var up := game.view.unproject_position(here * (SeaRoomModels.ROPE + Vector3(0, 5.0, 0))) as Vector2
	var one := nearest(at)
	if one == null and at.distance_to(Geometry2D.get_closest_point_to_segment(at, rope, up)) < 20.0:
		game.walker.go([ENTRY] as Array[Vector2i], false, back)
		return
	if one != null:
		_meet(one, at)
		return
	var p := at_depth(at, SeaRoomModels.FACE)
	var floor_ := _on_floor(at)
	if floor_.is_finite():
		if Vector2(floor_.x - SeaRoomModels.STONE.x, floor_.z - SeaRoomModels.STONE.z).length() < 0.75:
			game.sound.play("tap")
			sit()
			return
		var t := Vector2i(clampi(roundi(floor_.x / 0.95), -1, 1), clampi(roundi((floor_.z - 0.05) / 0.95), 1, 3))
		game.sound.play("step")
		look_from = VIEW.duplicate()
		look_from.at = _focus
		game.walker.go([t] as Array[Vector2i], false)
	elif in_water(p):
		_ring(p, 1.0)
		sound("bubble", 0.4, SeaLife.dice.randf_range(0.9, 1.1))


func _meet(one: SeaLife.Living, at: Vector2) -> void:
	one.touched()
	_ring(at_depth(at, SeaRoomModels.FACE), 0.8)
	sound("bubble", 0.45, SeaLife.dice.randf_range(0.9, 1.15))
	game.buzz(0.15)
	if game.walker.is_seated():
		game.person.look_at_point(space() * one.position, 0.6)
	say(says(one.id), 5.5)


## The name and the lines of a kind. Those who were caught ashore have theirs in the animal book.
func about(kind: String) -> Dictionary:
	return Wildlife.all()[kind] if Fishing.is_fish(kind) else words.kinds[kind]


## Its name, and then, the first time, where it got in the cup. After that something about it, a different one each time.
func says(kind: String) -> String:
	var lines: Array = about(kind).lines
	var n := int(_spoke.get(kind, 0))
	_spoke[kind] = n + 1
	var from: Dictionary = SeaLife.who(game.sim).get(kind, {})
	var said: String = lines[posmod(n - 1, lines.size())]
	if n % (lines.size() + 1) == 0:
		var place := str(from.get("place", ""))
		if Fishing.is_fish(kind) and game.sim.content.places.has(place):
			said = game.words.fishing.from.format({"place": game.sim.content.place_in(place), "hour": words.hours.get(from.get("light", ""), words.hours.day)})
		elif place in [Fishing.SEA, Fishing.DEEP] and Fishing.is_fish(kind):
			said = game.words.fishing.sea_from.format({"hour": words.hours.get(from.get("light", ""), words.hours.day)})
		elif place == "sea":
			said = words.from_sea % words.hours.get(from.get("light", ""), words.hours.day)
		elif game.sim.content.places.has(place):
			said = words.from_place % [game.sim.content.place_in(place), words.hours.get(from.get("light", ""), words.hours.day)]
		else:
			said = words.from_before
	return "%s. %s" % [about(kind).name, said]
