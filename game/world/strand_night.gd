class_name StrandNight
extends Node3D
## One night on Long Sand (the chapter "night" of data/neighbours.json, told by the turtle). Everybody who has been met stands
## along the sand with a lamp turned low. While it is told, something comes up out of the sand and goes down to the water, and
## gulls come in over the sea. It can't go wrong, it can't be missed, and there is nothing to do but look on.
## Who stands where is asked by play/whereabouts.gd, and each line that has been said moves it on: see step_on().

const TELLS := "agnes"
const CHAPTER := "night"
const NEST := Vector3(2.5, 0, 1.7)  ## Where they come up.
const WAY := 3.35  ## x on the way down, past what the last tide left.
const SEA := 9.6  ## z from which the water has them.
const STANDS := {"doris": [Vector3(4.15, 0.25, 3.7), -1.9], "button": [Vector3(1.05, 0.25, 1.5), 1.0], "walter": [Vector3(4.05, 0.25, 1.6), -1.0],
	"pearl": [Vector3(4.2, 0.25, 2.6), -1.3], "monty": [Vector3(0.75, 0.10, 4.7), 1.9], "norris": [Vector3(0.85, 0.25, 3.6), 1.5], "keith": [Vector3(-0.1, 0.10, 5.1), -2.2],
	"sid": [Vector3(3.6, 0.10, 4.7), -1.4]}
const OUT_IN_FRONT := [Vector3(2.9, 0, 5.2), Vector3(2.55, 0, 5.9), Vector3(2.5, 0, 6.6)]
const SMALL := 34
const GULLS := 13

var stage := -1
var _t := 0.0
var _small := MultiMeshInstance3D.new()
var _gulls := MultiMeshInstance3D.new()
var _ways := []  ## For each of the small ones: [when it comes up, where, how far aside it wanders, how fast]
var _floor: Callable
var _near := 0.0  ## How far in the gulls have come, 0 to 1.


## Whether it is this night: from when she would tell of it until the light comes.
static func is_on(sim: Sim) -> bool:
	if not Named.all().has(TELLS) or not (sim.by_night or sim.by_dusk):
		return false
	var now := float(sim.state.last_seen_utc)
	if Named.is_told(sim, TELLS, CHAPTER):
		return TurtleNights.night_of(float(Named.of(sim)[TELLS].told[CHAPTER])) == TurtleNights.night_of(now)
	return Named.ready(sim, TELLS, now).get("id", "") == CHAPTER


## Everybody the player knows, but not somebody whose story hasn't had him out of his bath yet.
static func comes(sim: Sim, id: String) -> bool:
	return id == "keith" or Named.is_met(sim, id) and (id != "walter" or Named.is_told(sim, "walter", "voice"))


static func here(sim: Sim, place: String, _light: String) -> Dictionary:
	if place != "long_sand" or not is_on(sim):  # By the clock, whatever light has been set by hand.
		return {}
	var out := {}
	for id: String in STANDS:
		if comes(sim, id):  # Who comes along, whatever he thinks of you.
			out[id] = {"at": STANDS[id][0], "yaw": STANDS[id][1], "act": "stand" if id == "keith" else "", "live": _in_the_dark}
	if out.has("sid"):
		out.sid.live = _sid
	return out


## Whether somebody is one of the company on the sand just now, with the player there too.
static func stands_by(sim: Sim, id: String) -> bool:
	return sim.ashore and sim.state.crab.place == "long_sand" and STANDS.has(id) and is_on(sim) and comes(sim, id)


## As Named.manner, but the night is the turtle's to tell of. What anybody else there has to say keeps until they are home.
static func manner(sim: Sim, id: String, now: float) -> String:
	var out := Named.manner(sim, id, now)
	return "talks" if out == "news" and stands_by(sim, id) else out


## There is no moon to speak of, so they throw no shadows, and a phone has less to draw.
static func _in_the_dark(_spots: NeighbourSpots, one: NeighbourSpots.One, _dt: float, _person: Vector3) -> void:
	if not one.minds.has("dark"):
		one.minds.dark = true
		for part: Node in [one.node] + one.node.find_children("*", "GeometryInstance3D", true, false):
			if part is GeometryInstance3D:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## He goes down to the edge of the water when it is his turn, and stays there.
static func _sid(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, person: Vector3) -> void:
	_in_the_dark(spots, one, dt, person)
	var shore: Shore = spots.get_parent()
	if not shore.extras.has("night") or (shore.extras.night as StrandNight).stage < 2 or one.minds.has("out"):
		return
	one.minds.out = true
	one.yaw = 0.0
	var way := OUT_IN_FRONT.map(func(p: Vector3) -> Vector3: return Vector3(p.x, maxf(0.0, shore.floor_at(p.x, p.z)), p.z))
	spots.along(one.id, way, "go", NeighbourSpots.NOWHERE, Callable(), 0.9)


## Called by Strand when it puts out who is there.
static func put_out(s: Shore, sim: Sim) -> void:
	if s.place != "long_sand" or not is_on(sim):
		if s.extras.has("night"):
			s.extras.night.queue_free()
			s.extras.erase("night")
	elif not s.extras.has("night"):
		var night := StrandNight.new()
		s.add_child(night)
		s.extras.night = night
		night._build(s, sim)


func _build(s: Shore, sim: Sim) -> void:
	_floor = s.floor_at
	var glass := MeshKit.new(6)
	for id: String in STANDS:
		if comes(sim, id):
			var by: Vector3 = STANDS[id][0]
			by += Vector3(0.30 * signf(by.x - NEST.x), 0, -0.22)
			by.y = s.floor_at(by.x, by.z)
			glass.glow = 0.0
			glass.box(by + Vector3(0, 0.015, 0), Vector3(0.12, 0.03, 0.12), Color("4c463f"), Vector3.ZERO, 0.01)
			glass.box(by + Vector3(0, 0.175, 0), Vector3(0.13, 0.025, 0.13), Color("4c463f"), Vector3.ZERO, 0.01)
			glass.tube([by + Vector3(-0.045, 0.18, 0), by + Vector3(0, 0.25, 0), by + Vector3(0.045, 0.18, 0)], [0.005, 0.005, 0.005], Color("4c463f"), 4, 8)
			glass.glow = 0.85
			glass.ball(by + Vector3(0, 0.095, 0), Vector3(0.042, 0.064, 0.042), Color("ffcf86"), 8, 6)
	s._look.put(glass, self, Vector3.ZERO, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in SMALL:
		_ways.append([pow(rng.randf(), 0.8) * 15.0, NEST + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.4, 0.4)), rng.randf_range(-1.0, 1.0), rng.randf_range(0.42, 0.62)])
	_fill(_small, _hatchling(), SMALL, s._look)
	_fill(_gulls, _gull(), GULLS, s._look)
	if Named.is_told(sim, TELLS, CHAPTER):  # Come back to later the same night: they are in the sea by now, and the gulls keep away.
		is_over()
	_process(0.0)


func _fill(node: MultiMeshInstance3D, kit: MeshKit, n: int, look: Look) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = kit.mesh()
	many.instance_count = n
	node.multimesh = many
	node.material_override = look.paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("no_shadow", true)
	node.custom_aabb = AABB(Vector3(-9, -2, -4), Vector3(18, 9, 44))
	add_child(node)


## `line` of the chapter has just been said, counted from 0.
func step_on(line: int) -> void:
	stage = maxi(stage, line)


## The whole of it has been seen already, in a scene that took the view.
func is_over() -> void:
	stage = 3
	_t = maxf(_t, 90.0)
	_near = 1.0


func _process(dt: float) -> void:
	if stage >= 0:
		_t += dt
	if stage >= 1:
		_near = move_toward(_near, 1.0, dt / 7.0)
	for i in SMALL:
		var w: Array = _ways[i]
		var t: float = _t - w[0]
		var from: Vector3 = w[1]
		var out := smoothstep(0.0, 1.6, t)
		var gone := maxf(0.0, t - 1.6) * float(w[3])
		var z := from.z + gone
		var x: float = lerpf(from.x, WAY + w[2] * 0.45, smoothstep(0.0, 1.9, gone)) + 0.06 * sin(gone * 3.0 + i)
		var ground: float = _floor.call(x, z)
		var swims := smoothstep(6.6, 7.4, z)
		var y := lerpf(ground - 0.05 * (1.0 - out), 0.02 + 0.015 * sin(_t * 2.0 + i), swims)
		var turn := 0.35 * cos(gone * 3.0 + i) + 0.16 * sin(gone * 26.0 + i)  # Row, row, row.
		var size := out * (1.0 - smoothstep(SEA - 0.6, SEA + 0.9, z))
		_small.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * maxf(size, 0.001)), Vector3(x, y, z)))
	var in_ := smoothstep(0.0, 1.0, _near)
	for i in GULLS:
		var side := (i - (GULLS - 1) * 0.5)
		var at := Vector3(NEST.x + side * 1.05 + 0.4 * sin(i * 2.4), 0.02 + 0.03 * sin(_time() * 1.1 + i * 1.7), 12.2 + 1.5 * absf(sin(i * 4.1)) + 0.10 * absf(side))
		at.z += 24.0 * (1.0 - in_)
		at.y += 5.0 * (1.0 - in_)
		_gulls.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI + 0.5 * sin(i * 5.3) - side * 0.05).scaled(Vector3.ONE * (1.0 if stage >= 1 else 0.001)), at))


func _time() -> float:
	return Time.get_ticks_msec() * 0.001


## Larger than life, or nobody would see them. It looks along z.
func _hatchling() -> MeshKit:
	var m := MeshKit.new(7)
	hatchling(m)
	return m


static func hatchling(m: MeshKit) -> void:
	var shell := Color("7d9080")
	m.ball(Vector3(0, 0.030, 0), Vector3(0.050, 0.030, 0.062), func(_u: float, v: float, _p: Vector3) -> Color: return shell if v < 0.55 else Color("d9cda6"), 13, 8)
	m.ball(Vector3(0, 0.034, 0.078), Vector3(0.022, 0.020, 0.026), Color("aebda6"), 9, 6)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.066, 0.016, 0.036), Vector3(0.040, 0.006, 0.016), Color("aebda6"), 8, 4)
		m.ball(Vector3(s * 0.016, 0.040, 0.090), Vector3(0.0055, 0.0065, 0.0055), Color("2b2a2c"), 6, 4)
		m.ball(Vector3(s * 0.040, 0.012, -0.056), Vector3(0.018, 0.005, 0.014), Color("aebda6"), 7, 4)


## A gull sitting on the water some way off.
func _gull() -> MeshKit:
	var m := MeshKit.new(8)
	m.ball(Vector3(0, 0.075, 0), Vector3(0.085, 0.080, 0.170), func(_u: float, v: float, _p: Vector3) -> Color: return Color("aab4bd") if v < 0.36 else Color("f3f1ea"), 7, 5)
	m.ball(Vector3(0, 0.215, 0.120), Vector3(0.050, 0.052, 0.056), Color("f7f5ee"), 6, 4)
	m.stick(Vector3(0, 0.10, 0.10), Vector3(0, 0.20, 0.118), 0.040, Color("f3f1ea"), 6)
	m.stick(Vector3(0, 0.208, 0.165), Vector3(0, 0.196, 0.225), 0.013, Color("c2503a"), 5)
	m.stick(Vector3(0, 0.105, -0.12), Vector3(0, 0.135, -0.25), 0.030, Color("4b5158"), 5)
	return m


## The lamps standing about, as light on the sand. The middle of the way down has none: that is the dark they are for.
func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for p: Vector3 in [Vector3(0.9, 0.5, 2.0), Vector3(4.4, 0.5, 2.4), Vector3(0.6, 0.5, 4.4), Vector3(4.2, 0.5, 4.6)]:
		var w := global_transform * p
		out.append(Vector4(w.x, w.y, w.z, 0.62))
	return out
