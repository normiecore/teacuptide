class_name LoneShell
extends Node3D
## A giant shell that nobody carries, with the ground on it: the larger one that lies empty off Long Sand until the crab moves
## in, and the one it left there (play/new_shell.gd). It is drawn as the one on the crab is, by a home that nobody lives in.

const MIDDLE := Vector3(0, 8.0, -5.5)  ## For a touch. A bit larger than the shell, which is met from far away.
const HALF := Vector3(11.5, 9.0, 11.5)

var home: Home
var body: MeshInstance3D


## `shell` is as in core/shell.gd, and `terraces` is which ground is on it.
func build(look: Look, content: Content, shell: Dictionary, terraces: Array, now: float) -> void:
	var sim := Sim.new(content, 1)
	sim.start_new(now)
	sim.state.shell = Shell.fresh().merged(shell, true)
	sim.state.home.terraces = terraces.duplicate()
	sim.state.home.items = []
	sim.state.home.plants = []
	var paint := Shell.paint(sim.state)
	body = look.put_mesh(ShellLook.painted("shell_two_body" if Shell.is_second(sim.state) else first_body(terraces), paint), self)
	body.scale = Vector3.ONE * CrabModel.SIZE
	Look.lighten_shadow(body)
	home = Home.new()
	add_child(home)
	home.build(look, sim)
	home.refresh()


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
