class_name Gladys
extends Node3D
## The other crab: as big as the player's own, with one house on her back, a rug out of its window that isn't straight, and a lamp that
## somebody waves. Made only while she is looked at, by play/pastimes/wave.gd and sailing.gd.

const ROUND := 0.0  ## How far round the player's crab she lies, from straight out to sea.
const GRASS := Color("7d9a4a")
const TOP := 9.6  ## Metres from the sea to her grass, as at home.

var crab := CrabModel.new()
var lamp: Node3D
var fast := 1.0  ## How quickly the lamp goes from side to side,
var still := 0.0  ## and for how many more seconds it doesn't.
var _look: Look
var _t := 0.0
var _at := Vector3.ZERO
var _yaw := 0.0


func build(look: Look) -> void:
	_look = look
	add_child(crab)
	crab.build(look)
	crab.grow(0.0, Shell.CAME_WITH[2])
	crab.feeling = "content"
	var m := MeshKit.new(81)
	_garden(m)
	look.put(m, crab.back)
	lamp = Node3D.new()
	crab.back.add_child(lamp)
	lamp.position = Vector3(1.7, TOP + 2.0, 3.0)
	var l := MeshKit.new(82)
	FolkThings.lantern(l)
	look.put(l, lamp).scale = Vector3.ONE * 2.2
	var s := MeshKit.new(85)
	spark(s)
	var lit := look.put(s, lamp, Vector3(0, -0.45, 0))
	lit.scale = Vector3.ONE * 0.55


static func _garden(m: MeshKit) -> void:
	m.part(1, "lay")
	m.ball(Vector3(0.1, TOP - 0.62, 0.9), Vector3(3.7, 0.72, 3.1), GRASS, 26, 9, 0.02)
	m.ball(Vector3(0.1, TOP - 0.95, 0.9), Vector3(3.5, 0.85, 2.9), Color("8a6a45"), 22, 7, 0.05)
	CoveModels.hut(m, Vector3(-0.5, TOP - 0.02, 0.4), 0.25, Color("dfe6dc"), Color("4b6f78"), Color("c98a46"))
	# The rug, out over the front edge.
	var rug := [Color("b8553f"), Color("f0d9a8"), Color("3f7f86")]
	m.stuff = "cloth"
	m.surf(4, 12, func(u: float, v: float) -> Vector3:
		return Vector3(-2.1 + 1.25 * u + 0.28 * v, TOP + 0.10 - 1.75 * v * v + 0.10 * u, 3.25 + 0.75 * sin(v * 1.5) + 0.04 * sin(u * 7.0)), func(_u: float, v: float, _p: Vector3) -> Color: return rug[int(v * 8.9) % 3], false, true)
	m.stuff = "wood"
	for x: float in [2.62, 3.42]:  # The ladder.
		m.stick(Vector3(x, 4.6, 5.15), Vector3(x, TOP + 0.7, 4.15), 0.05, StoryThings.WOOD, 6)
	for i in 12:
		var k := i / 12.0
		m.stick(Vector3(2.62, lerpf(4.7, TOP + 0.2, k), lerpf(5.14, 4.22, k)), Vector3(3.42, lerpf(4.7, TOP + 0.2, k), lerpf(5.14, 4.22, k)), 0.035, StoryThings.WOOD, 5)
	m.stuff = ""
	for i in 7:
		var a := i * 0.9 + 0.4
		m.ball(Vector3(0.1 + cos(a) * 2.9, TOP + 0.02, 0.9 + sin(a) * 2.3), Vector3(0.26, 0.20, 0.24), [Color("d9694a"), Color("e9b44c"), Color("5f8a4a")][i % 3], 9, 6, 0.1)


## The way out to sea from the player's own crab, as an angle in the world.
static func way(own: Node3D) -> float:
	return atan2(own.position.x, own.position.z) + ROUND


## She lies so far from the middle of the player's crab, and looks at it.
func lie(own: Node3D, off: float) -> void:
	var to := way(own)
	_at = Vector3(own.position.x, own.position.y, own.position.z) + Vector3(sin(to), 0, cos(to)) * off
	_yaw = to + PI


func step(dt: float, calm := false) -> void:
	_t += dt * fast
	still = maxf(0.0, still - dt)
	crab.step(dt, _at, _yaw)
	if still <= 0.0:
		lamp.rotation.z = (0.25 if calm else 0.75) * sin(_t * 2.4)
		lamp.position.x = 1.7 + (0.2 if calm else 0.7) * sin(_t * 2.4)


## Where somebody waits at the foot of her ladder, in the world.
func foot() -> Vector3:
	return crab.back.to_global(Climbing.LEG)


func light() -> Vector3:
	return lamp.global_position


# --- From far off -------------------------------------------------------------------------------------------------------


## Only her window and the lamp, for the horizon.
static func afar(m: MeshKit) -> void:
	m.glow = 1.0
	m.box(Vector3.ZERO, Vector3(0.9, 0.9, 0.05), Color("ffd98a"), Vector3.ZERO, 0.0)
	m.glow = 0.0


static func spark(m: MeshKit) -> void:
	m.glow = 1.0
	m.ball(Vector3.ZERO, Vector3.ONE * 0.42, Color("ffe9b0"), 10, 7)
	m.glow = 0.0
