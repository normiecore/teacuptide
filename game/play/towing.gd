class_name Towing
extends RefCounted
## The shell that was raised at the bay, on its way to Long Sand behind the giant crab (core/raising.gd). It is asked for on the page about
## that shell (play/bank_shells.gd), and comes along when the crab sets off. What lies at Long Sand afterwards is in play/new_shell.gd.

const BEHIND := 30.0  ## Metres from the middle of the crab to the middle of the shell.
const LOW := -1.5  ## Where its middle is while it floats: the underside is under water.
const LEAVES := 0.12  ## The part of the way in which it comes off its bank,
const LANDS := 0.8  ## and where on the way it begins to drift to where it will lie.
const ROUND := 32.0  ## Metres further out to sea that it goes on that way, past the crab.
const SEATS := 1.9  ## Metres to each side where the ropes are tied.
const THICK := 0.09
const FROM := Vector2(9.0, 5.0)  ## Where on the crab: how far behind its middle, and how high over the sea.
const TO := Vector3(0, 7.5, 6.5)  ## And on the shell, over its mouth.

var game: Node
var shell: LoneShell
var wanted := false  ## They asked for it, and the crab is still there.
var _ropes: MeshInstance3D


func _init(main: Node) -> void:
	game = main


## Another home is on the screen.
func anew() -> void:
	wanted = false
	_gone()


func begin() -> void:
	wanted = true
	game.sound.play("knock")
	game.travel.go_to_place(Moving.PLACE)


func is_under_way() -> bool:
	return Raising.is_towed(game.sim) and game.sim.is_walking() and game.sim.state.crab.place == Bay.PLACE


func step(_dt: float) -> void:
	var sim: Sim = game.sim
	if wanted and (sim.state.crab.place != Bay.PLACE or sim.is_walking()):
		wanted = false
		if sim.is_walking() and sim.state.crab.place == Bay.PLACE and Raising.tow(sim):
			game.save()
	if not is_under_way() or game.here_sim() != sim:
		_gone()
		return
	if shell == null:
		_set_out()
	var t: float = sim.walk_progress(game.clock.now())
	shell.global_transform = where(Raising.mine(sim), t, game.crab.global_position, game.crab.global_rotation.y, Raising.size(sim))
	_ropes.visible = t < LANDS  # Then they are let go, and it drifts in by itself.
	_tie()


## Where it is when the crab has come this far: off its bank, then behind the crab, and at last to where it lies from then on.
static func where(n: int, t: float, crab: Vector3, yaw: float, size := 1) -> Transform3D:
	var way := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	var behind := Transform3D(Basis(Vector3.UP, yaw), Vector3(crab.x, LOW, crab.z) - way * BEHIND)
	var bank := Bay.room_for(n, size)
	var lay := Bay.landing() * Transform3D(Basis(Vector3.UP, bank[1]), bank[0] + Vector3(0, -1.0, 0))
	var lies := Transform3D(Basis.from_euler(Vector3(0.05, NewShell.EMPTY_YAW, -0.04)), NewShell.EMPTY)
	if t < LEAVES:
		return lay.interpolate_with(behind, smoothstep(0.0, LEAVES, t))
	var s := smoothstep(LANDS, 1.0, t)
	var out := behind.interpolate_with(lies, s)
	out.origin += Vector3(crab.x, 0, crab.z).normalized() * ROUND * sin(s * PI)
	return out


func _set_out() -> void:
	var sim: Sim = game.sim
	shell = raised(game, sim)
	game.bank_shells.take_away(Raising.mine(sim))
	_ropes = MeshInstance3D.new()
	_ropes.mesh = _draw_ropes()
	_ropes.material_override = game.look.paint
	_ropes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.look.stage.add_child(_ropes)


## The shell that somebody raises, as it has grown and with what stands on it.
static func raised(main: Node, sim: Sim) -> LoneShell:
	var one := LoneShell.new()
	main.look.stage.add_child(one)
	var n := Raising.mine(sim)
	var size := Raising.size(sim)
	one.build(main.look, main.content, {"nth": n, "paint": Raising.paint_of(sim, n)}.merged({"size": size} if size < Shell.SIZES.size() else {}), Shell.high_at(n, size).keys(), main.clock.now())
	one.home.sim.state.home.plants = Raising.as_at_home(sim, n, main.clock.now())
	one.home.refresh()
	ShellGrass.grow(one.home, Raising.grass(sim, n, main.clock.now()))
	return one


## Two ropes from the crab to the shell, as long as the way between.
func _tie() -> void:
	var from: Vector3 = Vector3(game.crab.global_position.x, FROM.y, game.crab.global_position.z) - game.crab.global_basis.z.normalized() * FROM.x
	var to := shell.global_transform * TO
	_ropes.global_transform = Transform3D(Basis.looking_at(to - from), from) * Transform3D(Basis().scaled(Vector3(1, 1, from.distance_to(to))), Vector3.ZERO)


static func _draw_ropes() -> Mesh:
	var m := MeshKit.new(5)
	m.stuff = "rope"
	for side: float in [-SEATS, SEATS]:
		m.tube([Vector3(side * 0.7, 0, 0), Vector3(side * 0.8, -0.35, -0.3), Vector3(side * 0.9, -0.4, -0.6), Vector3(side, 0, -1.0)], [THICK, THICK, THICK, THICK], Color("c9b184"), 6, 12)
	m.stuff = ""
	return m.mesh()


func _gone() -> void:
	if is_instance_valid(shell):
		shell.queue_free()
		_ropes.queue_free()
	shell = null
	_ropes = null
