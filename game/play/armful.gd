class_name Armful
extends RefCounted
## Something long or heavy in both of the player's arms. While those are wanted for something else it lies on the ground
## beside them. What it is, and where it goes, is up to whoever made it: play/pastimes/giant.gd and play/sea_lumps.gd.

var node: Node3D
var down := 0.0  ## 1 while it lies on the ground.
var _lies := Transform3D.IDENTITY
var _was_busy := false


## Takes it up, from where it lies now if it is `from` the ground.
func hold(what: Node3D, from: Variant = null) -> void:
	node = what
	down = 0.0
	_was_busy = false
	if from is Transform3D:
		down = 1.0
		_lies = from.orthonormalized()


## Nothing is in their arms any more. Returns what was.
func let_go(person: Variant) -> Node3D:
	var was := node
	node = null
	if is_instance_valid(was) and is_instance_valid(person):
		person.laden = false
	return was


## `held` is where it is in the space of the player's own person, `size` how large it is drawn, and `out` how far from them
## and how high over the ground it lies.
func step(dt: float, game: Node, busy: bool, held: Transform3D, size: float, out: Vector2) -> void:
	var person: PersonModel = game.person
	node.visible = person.is_visible_in_tree()
	if busy and not _was_busy:
		_lies = _beside(game, held.basis, out)
	_was_busy = busy
	down = move_toward(down, float(busy), dt * 3.0) if not game.view.still else float(busy)
	person.laden = not busy
	var at := (person.global_transform.orthonormalized() * held).interpolate_with(_lies, smoothstep(0.0, 1.0, down))
	at.origin.y += 0.25 * sin(down * PI)
	node.global_transform = Transform3D(at.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * size), at.origin)


## On the ground behind them, where there is any.
func _beside(game: Node, turn: Basis, out: Vector2) -> Transform3D:
	var person: PersonModel = game.person
	var into := person.global_transform.orthonormalized()
	var best := into * Vector3(0, out.y + 0.02, -out.x)
	if game.shore:
		for off: Vector3 in [Vector3(0, 0, -out.x), Vector3(-out.x - 0.15, 0, 0), Vector3(out.x + 0.15, 0, 0)]:
			var p: Vector3 = game.shore.to_local(into * off)
			var high: float = game.shore.floor_at(p.x, p.z)
			if absf(high - game.shore.to_local(into.origin).y) < 0.35:
				best = game.shore.to_global(Vector3(p.x, high + out.y, p.z))
				break
	return Transform3D(into.basis * turn, best)
