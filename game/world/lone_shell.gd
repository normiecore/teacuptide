class_name LoneShell
extends Node3D
## A giant shell that nobody carries, with the ground on it: the larger one that lies empty off Long Sand until the crab moves
## in, and the one it left there (play/new_shell.gd). It is drawn as the one on the crab is, by a home that nobody lives in.

const MIDDLE := Vector3(0, 8.0, -5.5)  ## For a touch. A bit larger than the shell, which is met from far away.
const HALF := Vector3(11.5, 9.0, 11.5)

var home: Home
var body: MeshInstance3D


## `shell` is as in core/shell.gd, `terraces` is which ground is on it, and `things` what stands there: [what, square, turn].
func build(look: Look, content: Content, shell: Dictionary, terraces: Array, now: float, things := []) -> void:
	var sim := Sim.new(content, 1)
	sim.start_new(now)
	sim.state.shell = Shell.fresh().merged(shell, true)
	sim.state.home.terraces = terraces.duplicate()
	sim.state.home.items = things.map(func(t: Array) -> Dictionary: return {"id": t[0], "from_place": Moving.PLACE, "skin": null, "uid": 1 + things.find(t), "tile": [t[1].x, t[1].y], "turn": t[2], "placed_utc": now, "placed_at": Moving.PLACE})
	sim.state.home.plants = []
	carry(look, sim)


## The same with a home of somebody's own on it, by a copy of its rules.
func carry(look: Look, sim: Sim) -> void:
	var terraces: Array = sim.state.home.terraces
	var paint := Shell.paint(sim.state)
	body = look.put_mesh(ShellLook.painted(Shell.body(Shell.nth(sim.state)) if Shell.has_moved(sim.state) else first_body(terraces), paint), self)
	body.scale = Vector3.ONE * CrabModel.SIZE
	Look.lighten_shadow(body)
	home = Home.new()
	add_child(home)
	home.build(look, sim)
	home.refresh()
	home._batch.shades = false  # The shell's own shadow is enough from so far away.
	for node: GeometryInstance3D in home.find_children("*", "GeometryInstance3D", true, false):
		if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:  # Those would come into sight.
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The first shell in the size that fits the ground on it.
static func first_body(terraces: Array) -> String:
	var size := Grown.stage(terraces)
	return "crab_shell" if size == 0 else "crab_shell_%d" % size


## How far along a ray it is, or INF.
func along(origin: Vector3, ray: Vector3) -> float:
	var back := global_transform.affine_inverse()
	var o := (back * origin - MIDDLE) / HALF
	var d := (back.basis * ray) / HALF
	var a := d.dot(d)
	var b := o.dot(d)
	var left := b * b - a * (o.dot(o) - 1.0)
	if left < 0.0 or -b + sqrt(left) < 0.0:
		return INF
	return maxf(0.0, (-b - sqrt(left)) / a)
