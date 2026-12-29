extends Pastime
## Sitting by a lit fire. A touch on it tosses in a twig: it flies from the hand, small embers climb, and the flames stand
## taller for half a minute. By itself a log settles now and then and sends up a puff, and driftwood that has been at sea
## burns blue and green for a while. It is only here while somebody rests beside a fire that is lit.
## With friends over nobody rests, so then it is here while anybody sits by one, and a button puts a twig on (Alongside).
## Two twigs at once from two people burn blue and green. Said between phones: twig {u, t, s}, the fire, how it turns, salt.

const NEAR := 3.7  ## Metres from the fire to whoever sits by it.
const TALL_FOR := 30.0
const SALT_FOR := 38.0
const EMBERS := 24
const TWIGS := 4  ## Lying in the fire at once. The first is a log that is always there.
const FLIGHT := 0.75
const AT_ONCE := 1.6  ## Seconds between two twigs from two people that count as one.

var _spot: Node3D  ## Where the fire is, or null while nobody sits by one.
var _uid := -1
var _look_in := 0.0
var _here := 0.0  ## How far all this has come up out of the coals, 0 to 1.
var _flames: MeshInstance3D
var _paint: ShaderMaterial
var _wood: MultiMeshInstance3D
var _twig := []  ## Each twig: {t, from, turn, salt}.
var _sparks: MultiMeshInstance3D
var _spark := []  ## Each ember on its way: [where, how it moves, size, age, how long it lasts].
var _tall := 0.0
var _tall_for := 0.0
var _salt := 0.0
var _salt_for := 0.0
var _settle := 14.0  ## Seconds until the log moves.
var _settled := -1.0
var _sea_wood := 60.0
var _crack := 1.0
var _time := 0.0
var _last := {}  ## The twig thrown last: {by, at}.


func begin() -> void:
	_put_out()


## The lit fire that whoever is resting sits beside, or nothing.
func fire() -> Dictionary:
	if _in_company():
		var mine := _by(game.person) if _sits() else {}
		if not mine.is_empty():
			return mine
		for guest: Company.Guest in game.together.company.people.values():
			var theirs := _by(guest.person) if guest.seated and guest.place == 0 and not guest.down else {}
			if not theirs.is_empty():
				return theirs
		return {}
	if not game.quiet.resting() or game.mode != game.Mode.HOME:
		return {}
	return _by(game.person)


func _in_company() -> bool:
	return game.together.is_together() and not game.together.others().is_empty() and game.together.my_place() == 0


func _sits() -> bool:
	return game.walker.is_seated() and game.mode in [game.Mode.HOME, game.Mode.VISITING]


func _by(person: PersonModel) -> Dictionary:
	var home: Home = game.here_home()
	var best := {}
	var near := NEAR
	for item: Dictionary in game.here_sim().state.home.items:
		if item.id != "fire_ring" or not game.here_sim().is_on(item) or not home.things.has(int(item.uid)) or home.rising.has(int(item.uid)):
			continue
		var away: float = home.things[int(item.uid)].position.distance_to(person.position)
		if away < near:
			near = away
			best = item
	return best


func step(dt: float) -> void:
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 0.5
		var by := fire()
		var uid := int(by.uid) if not by.is_empty() else -1
		if uid >= 0 and (_spot == null or uid != _uid):
			_put_out()
			_uid = uid
			_kindle()
		elif uid < 0 and _spot != null:
			_uid = -1
	if _spot == null:
		return
	if not is_instance_valid(_spot):  # Another home has been built meanwhile.
		_put_out()
		return
	_time += dt
	_here = move_toward(_here, float(_uid >= 0), dt / 1.4)
	if _here <= 0.0 and _uid < 0 and _spark.is_empty():
		_put_out()
		return
	if _uid >= 0 and game.here_home().things.has(_uid):
		_spot.position = game.here_home().things[_uid].position
	_burn(dt)
	_lay(dt)
	_rise(dt)


func _kindle() -> void:
	_spot = Node3D.new()
	game.here_home().add_child(_spot)
	_spot.position = game.here_home().things[_uid].position
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://look/shaders/flame.gdshader")
	_flames = MeshInstance3D.new()
	_flames.mesh = PassingModels.bare("flames")
	_flames.material_override = _paint
	_flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spot.add_child(_flames)
	_wood = _many(PassingModels.find("stick"), TWIGS + 2, game.look.paint)
	var bright := ShaderMaterial.new()
	bright.shader = load("res://look/shaders/passing.gdshader")
	_sparks = _many(PassingModels.bare("ember"), EMBERS, bright)
	_twig = [{"t": 99.0, "turn": 0.7, "salt": false}]
	_settle = randf_range(12.0, 24.0)
	_sea_wood = randf_range(70.0, 160.0)


func _many(mesh: Mesh, count: int, paint: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = count
	many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 8, 10))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spot.add_child(node)
	return node


func _put_out() -> void:
	if is_instance_valid(_spot):
		_spot.queue_free()
	_spot = null
	_uid = -1
	_here = 0.0
	_twig.clear()
	_spark.clear()
	_tall = 0.0
	_tall_for = 0.0
	_salt = 0.0
	_salt_for = 0.0
	_settled = -1.0
	_look_in = 0.0


# --- Burning ----------------------------------------------------------------------------------------------------------


func _burn(dt: float) -> void:
	_tall_for -= dt
	_salt_for -= dt
	# Up quickly, down so slowly that nobody sees it.
	_tall = move_toward(_tall, float(_tall_for > 0.0), dt / (0.9 if _tall_for > 0.0 else 7.0))
	_salt = move_toward(_salt, float(_salt_for > 0.0), dt / 3.5)
	_flames.scale = Vector3(1.0, maxf(0.01, smoothstep(0.0, 1.0, _here)), 1.0)
	_paint.set_shader_parameter("tall", smoothstep(0.0, 1.0, _tall))
	_paint.set_shader_parameter("salt", _salt)
	_paint.set_shader_parameter("lively", 0.25 if game.view.still else 1.0)
	_sea_wood -= dt
	if _sea_wood <= 0.0 and _uid >= 0:
		_sea_wood = randf_range(200.0, 340.0)
		if _has_sea_wood():
			_salt_for = SALT_FOR
	_crack -= dt
	if _crack <= 0.0 and _uid >= 0:
		_crack = randf_range(0.12, 1.9) * (0.5 if _tall > 0.5 else 1.0)
		_crackle(randf_range(0.05, 0.13) * (1.5 if _tall > 0.5 else 1.0))
		if randf() < 0.22:
			_puff(1)


func _crackle(loud: float) -> void:
	game.sound.effect("tap", randf_range(1.9, 3.0), loud)  # "fire" is a sound that goes on, and this is one crack.


## Whether there is wood here that has lain in salt water.
func _has_sea_wood() -> bool:
	return game.sim.been_to("washing_cove") or game.sim.been_to("long_sand")


## Everything lying in the fire: the log, which shifts now and then, and twigs on their way in or burning down.
func _lay(dt: float) -> void:
	_settle -= dt
	if _settle <= 0.0 and _uid >= 0:
		_settle = randf_range(22.0, 48.0)
		_settled = 0.0
		_twig[0].before = _twig[0].turn
		_twig[0].turn += randf_range(0.35, 0.7) * (1.0 if randf() < 0.5 else -1.0)
	var drop := 0.0
	var lean := 0.0
	var k := 1.0
	if _settled >= 0.0:
		var was := _settled
		_settled += dt
		k = smoothstep(0.0, 0.5, _settled)
		drop = 0.05 * sin(minf(_settled / 0.5, 1.0) * PI)
		lean = 0.22 * sin(minf(_settled / 0.5, 1.0) * PI)
		if was < 0.42 and _settled >= 0.42:
			_puff(9)
			_crackle(0.26)
			game.sound.effect("knock", 1.5, 0.12)
		if _settled > 1.0:
			_settled = -1.0
	var many := _wood.multimesh
	many.visible_instance_count = _twig.size()
	var log_: Dictionary = _twig[0]
	var yaw := lerpf(log_.get("before", log_.turn), log_.turn, k)
	many.set_instance_transform(0, Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.16 + lean)).scaled_local(Vector3(0.58, 0.58, 0.56) * maxf(0.01, _here)), Vector3(0.0, 0.13 + drop, 0.0)))
	for i in range(_twig.size() - 1, 0, -1):
		var one: Dictionary = _twig[i]
		var before: float = one.t
		one.t += dt
		if one.t > 20.0:
			_twig.remove_at(i)
			continue
		var lies := Vector3(0.09 * cos(one.turn * 3.0), 0.21 + 0.03 * i, 0.09 * sin(one.turn * 3.0))
		var at := lies
		var turn := Basis(Vector3.UP, one.turn) * Basis(Vector3.RIGHT, 0.42)
		var size := 1.0 - smoothstep(12.0, 20.0, one.t)
		if one.t < FLIGHT:
			var u: float = one.t / FLIGHT
			at = (one.from as Vector3).lerp(lies, u) + Vector3(0, 0.85 * sin(u * PI), 0)
			turn = Basis(Vector3.UP, one.turn) * Basis(Vector3.RIGHT, 0.42 + (0.0 if game.view.still else TAU * (1.0 - u)))
			size = smoothstep(-0.1, 0.18, u)
		elif before < FLIGHT:
			_lands(one)
		else:  # It bounces once, and burns down.
			at.y += 0.07 * absf(sin(minf((one.t - FLIGHT) / 0.28, 1.0) * PI)) - 0.10 * smoothstep(8.0, 20.0, one.t)
		many.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(0.42, 0.42, 0.50) * maxf(size, 0.01)), at))


func _lands(one: Dictionary) -> void:
	_tall_for = TALL_FOR
	_puff(13)
	if one.salt:
		_salt_for = SALT_FOR
	if one.get("both", false):
		_puff(EMBERS)
		for i in 3:
			note([12, 16, 19][i], 0.22)
	game.sound.effect("knock", 1.9, 0.16)
	for i in 3:
		_crackle(0.2 - 0.04 * i)
	_crack = 0.15


# --- Embers -----------------------------------------------------------------------------------------------------------


func _puff(count: int) -> void:
	for i in count:
		if _spark.size() >= EMBERS:
			return
		var a := randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		_spark.append([out * randf_range(0.16, 0.30) + Vector3(0, 0.22, 0), out * randf_range(0.10, 0.45) + Vector3(0, randf_range(1.0, 2.1), 0), randf_range(0.012, 0.025), 0.0, randf_range(1.1, 2.6)])


func _rise(dt: float) -> void:
	var keep := []
	for s: Array in _spark:
		s[3] += dt
		if s[3] < s[4]:
			var i: float = s[4] * 37.0
			s[1] = (s[1] as Vector3) * exp(-dt * 0.75) + Vector3(0.9 * sin(_time * 3.1 + i), 0.55, 0.9 * cos(_time * 2.7 + i)) * dt
			s[0] += s[1] * dt
			keep.append(s)
	_spark = keep
	_sparks.multimesh.visible_instance_count = _spark.size()
	for i in _spark.size():
		var s: Array = _spark[i]
		var k: float = s[3] / s[4]
		var size: float = s[2] * smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.55, 1.0, k))
		_sparks.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size, size * 1.5, size) + Vector3.ONE * 0.0005), s[0]))


# --- Its light --------------------------------------------------------------------------------------------------------


## The light on things nearby moves a little with the flames, and reaches further when they stand tall.
func flicker(lamps: Array[Vector4]) -> void:
	if not is_instance_valid(_spot) or _here <= 0.0 or lamps.is_empty():
		return
	var at := _spot.global_position + Vector3(0, 0.35, 0)
	var t := _time
	var beat := 0.0 if game.view.still else 0.10 * sin(t * 5.3) + 0.07 * sin(t * 8.9 + 1.0) + 0.05 * sin(t * 13.7 + 2.0)
	for i in lamps.size():
		if Vector3(lamps[i].x, lamps[i].y, lamps[i].z).distance_to(at) < 0.3:
			lamps[i].w *= 1.0 + _here * (beat + 0.65 * smoothstep(0.0, 1.0, _tall))
			return


# --- A touch ----------------------------------------------------------------------------------------------------------


func tap_resting(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if _uid < 0 or not is_instance_valid(_spot) or _in_company():
		return false
	var gap := minf(game.screen_gap(_spot.global_transform * Vector3(0, 0.25, 0), at), game.screen_gap(_spot.global_transform * Vector3(0, 0.75, 0), at))
	if gap > 46.0:
		return false
	if _has_room():
		toss()
	return true


func _has_room() -> bool:
	return _uid >= 0 and is_instance_valid(_spot) and _twig.size() < TWIGS and _twig[-1].t > 0.35


## Whether the player sits by a lit fire with friends about, and it can take another.
func may_toss() -> bool:
	return _in_company() and _sits() and _has_room() and int(_by(game.person).get("uid", -1)) == _uid


func toss() -> void:
	var one := {"turn": randf() * TAU, "salt": _has_sea_wood() and randf() < 0.3}
	share({"u": _uid, "t": snappedf(one.turn, 0.01), "s": one.salt})
	_fly_in(game.person, one, "me")


func _fly_in(person: PersonModel, one: Dictionary, by: String) -> void:
	var both: bool = _last.get("by", by) != by and _time - float(_last.at) < AT_ONCE
	_last = {"by": by, "at": _time}
	if both:
		one.salt = true
		one.both = true
	one.merge({"t": 0.0, "from": _spot.to_local(person.hand(1.0) if person.has_method("hand") else person.global_position + Vector3(0, 0.9, 0))})
	_twig.append(one)
	person.look_at_point(_spot.global_position, 3.0)
	game.sound.effect("cloth", 1.7, 0.2)


func visit_began() -> void:
	_put_out()


func heard(id: String, with: Dictionary) -> void:
	if not game.together.company.people.has(id) or game.together.company.people[id].down or not is_instance_valid(_spot) or _uid != Friends.whole(with.get("u")) or _twig.size() >= TWIGS + 1:
		return
	var person: PersonModel = game.together.company.people[id].person
	if person.position.distance_to(_spot.position) < NEAR + 0.5:
		_fly_in(person, {"turn": Friends.number(with.get("t")), "salt": Friends.yes(with.get("s"))}, id)


func cost() -> Vector2i:
	if not is_instance_valid(_spot):
		return Vector2i.ZERO
	return Vector2i(2 + int(not _spark.is_empty()), PassingModels.triangles(_flames.mesh) + PassingModels.triangles(_wood.multimesh.mesh) * _twig.size() + PassingModels.triangles(_sparks.multimesh.mesh) * _spark.size())
