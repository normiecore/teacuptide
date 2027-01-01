class_name CrabMeeting
extends RefCounted
## Meeting a small crab on a beach: it looks out of its shell, is named, and comes along or waits.
## play/crabs.gd holds it and has the rest of what they do.

const TUNES := {  ## Semitones above C, one after another. The rarer, the longer it goes on.
	"common": [0, 4, 7], "uncommon": [0, 4, 7, 12, 11], "rare": [-5, 0, 4, 7, 12, 16, 19],
	"once_in_a_tide": [-5, 0, 4, 7, 11, 12, 16, 19, 24, 19, 24],
}

var crabs: CrabPlay
var _view_was := [1.0, 0.0, 0.0]
var _learnt: Node3D  ## The shell whose surroundings are known.
var game: Node:
	get: return crabs.game


func _init(of: CrabPlay) -> void:
	crabs = of


func _wait(seconds: float) -> void:
	await crabs.get_tree().create_timer(seconds).timeout


## Waits, unless the player hurries it along.
func _pause(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not crabs._hurry:
		await crabs.get_tree().process_frame
		left -= crabs.get_process_delta_time()


## You crouch, it goes still, and after a moment it comes out: a claw first, then two eyes, then all of it, turning into the light.
func _meet() -> void:
	if crabs.shell == null or crabs._scene or game.hud.is_open() or game.hud.cloth.open:  # What was opened on the way comes first.
		return
	crabs._scene = true
	crabs._hurry = false
	var run := crabs._run
	var beach := crabs._on_beach
	_view_was = [game.view.zoom, game.view.tilt, game.view.turn]
	game.hud.hush()
	game.person.action = "pat"
	(crabs.shell.get_node("shell") as Node3D).rotation = Vector3.ZERO
	(crabs.shell.get_node("star") as Node3D).visible = false
	_look_closely(crabs.shell.position)
	game.sound.effect("tap", 0.8, 0.5)
	await _pause(2.0)
	if run != crabs._run:
		return
	var c := {"uid": -7, "kind": crabs._here.kind, "glaze": int(crabs._here.glaze), "age": "little", "shell": "", "name": ""}
	var rare: String = crabs.rules.kinds[crabs._here.kind].rarity
	var p := crabs.ashore.add(c, crabs._shell_tile)
	p.held = true
	p.node.rotation.y = crabs.shell.rotation.y
	p.yaw = crabs.shell.rotation.y
	p.whole.tucked = 1.0
	p.whole.settle(p.node.position, p.yaw)
	crabs.shell.visible = false
	# A claw feels about on the sand, and then there are two eyes over it, looking round.
	game.sound.effect("scoop", 1.3, 0.4)
	var t := p.node.create_tween()
	t.tween_property(p.whole, "tucked", 0.6, 0.35)
	t.tween_interval(0.2)
	t.tween_callback(func() -> void:
		p.whole.tucked = -1.0
		crabs.ashore.set_pose(p, "peep", 99.0))
	await _pause(1.9)
	if run != crabs._run:
		return
	t.kill()
	# Up it comes.
	p.whole.tucked = -1.0
	crabs.ashore.set_pose(p, "", 99.0)
	var eye: Vector3 = beach.to_local(game.view.global_position)
	var to_light := atan2(eye.x - p.node.position.x, eye.z - p.node.position.z) + 0.35
	t = crabs.create_tween()
	t.tween_property(p, "yaw", to_light, 0.9 if not crabs._hurry else 0.2).set_trans(Tween.TRANS_SINE)
	crabs.ashore.look_at_person(p, 9.0)
	crabs.tune(TUNES[rare], 0.15 if rare in ["common", "uncommon"] else 0.17, 0.7)
	if rare in ["rare", "once_in_a_tide"]:
		game.sound.effect("pad", 1.0, 0.6)
		crabs.sparkle(p.node.global_position)
	await _pause(0.45)
	if run != crabs._run:
		return
	p.joy = 1.1
	p.whole.set_instance_shader_parameter("flash", 0.7)
	crabs.create_tween().tween_method(func(v: float) -> void:
		if is_instance_valid(p.whole):
			p.whole.set_instance_shader_parameter("flash", v), 0.7, 0.0, 0.6)
	await _pause(1.5 if rare in ["common", "uncommon"] else 2.4)
	if run != crabs._run:
		return
	var met := crabs.rules.meet(crabs._where, game.clock.now())
	if met.is_empty():
		_after_meeting()
		return
	game.sim.mark_seen("met_crab")
	game.save()
	_offer(p, met, run)


func _offer(p: SmallCrabs.Pal, met: Dictionary, run: int) -> void:
	var kind: Dictionary = crabs.rules.kinds[met.kind]
	var question := ""
	if met.new:
		question = "%s\n%s\n%s" % [kind.name, crabs.rules.rarity_names[kind.rarity], kind.look]
	else:
		question = crabs.say("new_glaze" if met.new_glaze else "again", {"kind": kind.name})
	question += "\n" + str(game.words.small_crabs.best[kind.best])
	var options := [["Bring it home", _bring.bind(p, run)], ["Not now", _not_now.bind(p, run)]]
	if not met.new:  # On top: the page stands on its foot, so the two that are always there keep their places under a thumb.
		options.push_front(["Wave goodbye", _wave_off.bind(p, run)])
	game.hud.open_choice(question, options)


func _after_meeting() -> void:
	crabs._scene = false
	crabs._hurry = false
	game.person.action = ""
	var back: float = game.view.turn + wrapf(_view_was[2] - game.view.turn, -PI, PI)
	game.view.ease_to({"zoom": _view_was[0], "tilt": _view_was[1], "turn": back, "slide": Vector3.ZERO}, 1.2)


## Comes in from the side, so that neither of them hides the other, and holds the crab above where the words will be.
func _look_closely(at: Vector3) -> void:
	var beach: Shore = crabs._on_beach
	var from: Vector3 = game.person.position
	var between := at - from
	var side := atan2(between.x, between.z) + PI * 0.5
	var base: float = game.view.want().yaw + game.view.turn
	var turn := clear_turn(at, side, base)
	var middle := beach.basis * (between * 0.8)
	var from_where := base + turn
	if crabs.rules.abroad.is_empty():  # Nipper stays at home when we are out.
		game.nipper.stand_back(at, at + Vector3(sin(from_where), 0, cos(from_where)))
	game.view.ease_to({"turn": game.view.turn + turn, "zoom": 0.25, "tilt": 0.06, "slide": Vector3(middle.x, -1.0, middle.z)}, 1.2)


## How far to turn for a side view of a meeting. Whichever side is nearer, a little past the player's shoulder rather than
## square on, unless one of the big crab's limbs hangs in the way there.
func clear_turn(at: Vector3, side: float, base: float) -> float:
	var best := 0.0
	var least := INF
	var near := _standing_near(at)
	for i in 24:
		var yaw := i * TAU / 24.0 + side
		var from_side := minf(absf(wrapf(yaw - side + 0.35, -PI, PI)), absf(wrapf(yaw - side - PI - 0.35, -PI, PI)))
		var way := wrapf(yaw - base, -PI, PI)
		var cost := absf(way) * 0.25 + from_side * 1.2 + 6.0 * _in_the_way(at, yaw) + 1.5 * _hidden(at, yaw, near)
		if cost < least:
			least = cost
			best = way
	return best


## Whatever stands on the beach close enough to hide a small crab: washing, grass, rocks, trees. Each is a shape and the
## way from the beach into it.
func _standing_near(at: Vector3) -> Array:
	var ground: Transform3D = crabs._on_beach.global_transform
	var out := []
	for m in _drawn_near(at):
		var shape := _shape_of(m.mesh)
		if shape:
			out.append([shape, m.global_transform.affine_inverse() * ground])
	return out


func _drawn_near(at: Vector3) -> Array[MeshInstance3D]:
	var about := AABB(crabs._on_beach.global_transform * at - Vector3(5.5, 1.0, 5.5), Vector3(11.0, 4.0, 11.0))
	var out: Array[MeshInstance3D] = []
	for m: MeshInstance3D in crabs._on_beach.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.is_visible_in_tree() and not (crabs.shell and (m == crabs.shell or crabs.shell.is_ancestor_of(m))) and about.intersects(m.global_transform * m.get_aabb()):
			out.append(m)
	return out


## Works out the shapes round the shell ahead of time, one each frame. A whole beach of grass and rocks takes too
## long at the moment somebody taps the shell.
func _learn_shapes() -> void:
	if crabs.shell and crabs.shell != _learnt and is_instance_valid(crabs.shell) and crabs._on_beach.is_visible_in_tree() and game.take_turn():
		_learnt = crabs.shell
		crabs._to_learn.assign(_drawn_near(crabs.shell.position).map(func(m: MeshInstance3D) -> Mesh: return m.mesh))
	elif not crabs._to_learn.is_empty() and game.take_turn():
		_shape_of(crabs._to_learn.pop_back())


## The shape of a mesh, or null if it has none. It is asked of a copy that is thrown away: a mesh keeps its own for as long
## as it is there, and after five beaches that was some 90 MB.
func _shape_of(mesh: Mesh) -> TriangleMesh:
	if not crabs._shapes.has(mesh):
		crabs._shapes[mesh] = shape_of(mesh)
	return crabs._shapes[mesh]


static func shape_of(mesh: Mesh) -> TriangleMesh:
	var copy := ArrayMesh.new()
	for i in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var from := mesh.surface_get_arrays(i)
		var only := []
		only.resize(Mesh.ARRAY_MAX)
		only[Mesh.ARRAY_VERTEX] = from[Mesh.ARRAY_VERTEX]
		only[Mesh.ARRAY_INDEX] = from[Mesh.ARRAY_INDEX]
		copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, only)
	return copy.generate_triangle_mesh()


## How much of a small crab here would be hidden from a camera close by on that side, 0 to 4.
func _hidden(at: Vector3, yaw: float, near: Array) -> int:
	var eye := at + Vector3(sin(yaw) * 5.0, 1.8, cos(yaw) * 5.0)
	var across := Vector3(cos(yaw), 0, -sin(yaw)) * 0.35
	var n := 0
	for to: Vector3 in [at + Vector3(0, 0.15, 0), at + Vector3(0, 0.6, 0), at + across + Vector3(0, 0.35, 0), at - across + Vector3(0, 0.35, 0)]:
		for each: Array in near:
			if not (each[0] as TriangleMesh).intersect_segment(each[1] * eye, each[1] * to).is_empty():
				n += 1
				break
	return n


## How many of the big crab's parts are between this spot on the beach and a camera close by on that side.
func _in_the_way(at: Vector3, yaw: float) -> int:
	var ground: Transform3D = crabs._on_beach.global_transform
	var eye := ground * (at + Vector3(sin(yaw) * 5.0, 1.8, cos(yaw) * 5.0))
	var n := 0
	for part: Array in game.crab.limbs():
		var to_part: Transform3D = part[0].affine_inverse()
		var box: AABB = part[1].grow(1.1 / part[0].basis.get_scale().x)
		for h: float in [0.2, 1.4]:
			var from := to_part * (ground * (at + Vector3(0, h, 0)))
			if box.has_point(from) or box.has_point(to_part * eye) or box.intersects_segment(from, to_part * eye):
				n += 1
	return n


func _empty_spot() -> void:
	if crabs.shell:
		crabs.shell.queue_free()
		crabs.shell = null
	crabs._shell_tile = Vector2i(-99, 0)


func _bring(p: SmallCrabs.Pal, run: int) -> void:
	game.hud.close()
	if run != crabs._run:
		return
	if crabs.rules.is_full():
		crabs.ask_who_goes("the " + str(crabs.rules.kinds[crabs._here.kind].name).to_lower(), func(goes: Dictionary) -> void:
			if run == crabs._run:
				if goes.is_empty():
					_not_now(p, run)
				else:
					_brings(p, goes))
		return
	_brings(p)


func _brings(p: SmallCrabs.Pal, instead := {}) -> void:
	var first := crabs.rules.mine().is_empty()
	var c := crabs.rules.bring_home(crabs._where, game.clock.now(), instead)
	if not instead.is_empty():
		crabs.walked_off(instead)
	_empty_spot()
	_after_meeting()
	game.sound.play("grow")
	p.joy = 1.4
	if not c.is_empty():
		if crabs.ashore.pals.size() == 1 and c.out:  # It comes along for the rest of the visit.
			p.c = c
			p.held = false
			p.wait = 1.4
			crabs._shown_companion = true
		else:
			crabs.ashore.remove.call_deferred(p) if crabs._walking_with() == int(c.uid) else _hop_to_person(p)
	game.save()
	if first:
		game.nipper.later(crabs.say("nook"))
	elif not instead.is_empty():
		game.hud.say(crabs.say("brought_for", {"name": crabs.sentence(crabs.rules.name_of(c)), "other": crabs.rules.name_of(instead), "place": crabs.beach_name(instead)}), 6.0)
	elif not c.out:
		game.hud.say(crabs.say("full", {"name": crabs.sentence(crabs.rules.name_of(c))}), 5.0)
	else:
		game.hud.say(crabs.say("brought", {"name": crabs.rules.name_of(c)}), 4.0)
	game.hud.bump()


## Someone is walking with you already, so this one rides in the satchel.
func _hop_to_person(p: SmallCrabs.Pal) -> void:
	crabs.ashore.pals.erase(p)
	game.into_satchel(p.node, p.node.queue_free)


func _not_now(p: SmallCrabs.Pal, run: int) -> void:
	game.hud.close()
	if run != crabs._run:
		return
	p.joy = 0.0
	p.whole.tucked = 1.0
	await _wait(0.5)
	if run != crabs._run:
		return
	crabs.shell.rotation.y = p.node.rotation.y
	crabs.shell.visible = true
	crabs.ashore.remove(p)
	_after_meeting()
	game.hud.say(crabs.say("not_now", {"kind": crabs.rules.kinds[crabs._here.kind].name}), 4.0)
	game.save()


func _wave_off(p: SmallCrabs.Pal, run: int) -> void:
	game.hud.close()
	if run != crabs._run:
		return
	var kind: String = crabs._here.kind
	if crabs.rules.wave_off(crabs._where, game.clock.now()):
		game.hud.say(crabs.say("waved", {"kind": crabs.rules.kinds[kind].name}), 4.0)
	_empty_spot()
	game.person.action = "point"
	p.joy = 1.0
	game.sound.play("chirp")
	await _wait(1.0)
	if run != crabs._run:
		return
	_after_meeting()
	# Off along the sand, and out of sight behind something.
	p.held = false
	p.stay = true
	var far := p.tile
	for x in Shore.SIZE:
		for y in Shore.SIZE:
			var t := Vector2i(x, y)
			if crabs.ashore.is_free(t, p) and (t - p.tile).length_squared() > (far - p.tile).length_squared() and (t - p.tile).length() < 8.0 \
					and not game.walker.find_path(p.tile, {t: true}).is_empty():
				far = t
	crabs.ashore.go(p, far, {"for": 9.0})
	var t := crabs.create_tween()
	t.tween_interval(3.0)
	t.tween_property(p.node, "scale", Vector3.ONE * 0.02, 0.8).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		if run == crabs._run and p in crabs.ashore.pals:
			crabs.ashore.remove(p))
	game.save()
