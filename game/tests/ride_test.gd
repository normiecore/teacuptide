extends "res://tests/pastime_kit.gd"
## The basket on the rope, all the way up and all the way back (play/pastimes/kayak.gd, world/rope_line.gd): nothing goes
## through whoever sits in it or through the basket, they get out and in on their own feet, nobody jumps from one spot to
## another, the view keeps them in the picture however it is turned, and nothing much is made in any one frame.
## godot --headless --path game -s res://tests/ride_test.gd
## With a folder, pictures: up, top, turned, down. See pastime_kit.gd.

const HATS := ["straw_hat", "knit_long_cap", "paper_hat", "shell_hat", ""]
const PARTS := [PersonModel.HIPS, PersonModel.CHEST, PersonModel.HEAD, PersonModel.TOP, PersonModel.TAIL, PersonModel.HAT, PersonModel.ARM_A, PersonModel.FORE_A,
	PersonModel.ARM_B, PersonModel.FORE_B, PersonModel.LEG_A, PersonModel.SHIN_A, PersonModel.FOOT_A, PersonModel.LEG_B, PersonModel.SHIN_B, PersonModel.FOOT_B]
const TRUNK := [PersonModel.HIPS, PersonModel.CHEST, PersonModel.HEAD, PersonModel.TOP, PersonModel.TAIL, PersonModel.HAT, PersonModel.ARM_A, PersonModel.FORE_A, PersonModel.ARM_B, PersonModel.FORE_B]

var k: Pastime
var _solid := {}
var _where := Vector3.ZERO  ## The middle of what _into() found last.


func play() -> void:
	light("day")
	for id: String in ["platypus", "water_dragon", "kookaburra", "wombat"]:
		Wildlife.meet(sim, id, 0, main.clock.now())
	await stand_on("river_mouth")
	k = pastime("kayak")
	for n in Ways.PULLS:
		Named.do(sim, "monty", "rope", main.clock.now())
	main.walker.enter(k._part().spot("rope") + Vector2i(1, 0), main.shore.at, main.shore.can_walk)
	await until(func() -> bool: return sim.here() == "green_pool", "at the Green Pool")
	await wait(1.0)
	main.hud.hush()
	if pictures:
		await _pictures()
		return
	k.start()
	await until(func() -> bool: return k._to_make.is_empty(), "the river is made while they sit there")
	check(not k._has_river() and main.island.stream.visible, "and isn't shown yet")
	await wait(0.5)
	clear_of_everything()
	await there_and_back()
	await looking_round()
	await in_the_middle()


# --- Nothing through anything -------------------------------------------------------------------------------------------


func clear_of_everything() -> void:
	main.set_process(false)
	k.set_process(false)
	k._bring_river()
	k._heap.visible = true
	var around := []
	for land: Node in main.shore.parts() + [main.island.find_child("rope_line", true, false), k._sides]:
		for node: MeshInstance3D in land.find_children("*", "MeshInstance3D", true, false) + ([land] if land is MeshInstance3D else []):
			if node.mesh and not node.name.begins_with("ground") and not node.has_meta("only_shadow") and not main.person.is_ancestor_of(node) and not main.nipper.body.is_ancestor_of(node) and node.get_aabb().size.y > 0.05 and node != k._idle_basket:
				around.append(node)
	var said := {}
	for i in k.LANES.size():
		k._which = i
		var whole: float = k._whole(i)
		var top: float = k.LIFTS + k.WAITS * i
		var moments := [0.0, 0.3, 0.6, 0.9, 1.2, 1.6, 2.0, 2.5, 3.0, 3.6, 4.3, 5.0, 6.0, 6.8, 7.3, 7.6, 7.9, 8.2, 8.6, 9.5, 11.0, 12.5, 14.0]
		for n in 9:
			moments.append(top - 1.0 + n * 0.5)
		for n in 19:
			moments.append(top + k.LOWERS + 0.1 + n * 0.19)
		for hat: String in HATS if i == 0 else ["straw_hat"]:
			main.person.dress({"head": {"id": hat, "dye": ""}} if hat else {})
			for way: float in moments:
				if way > whole:
					continue
				k._way = way
				k._travel(main.person, main.walker, k._basket, k._line, way, i, 1.0, 1.0)
				k._other.transform = k._hung(RopeLine.long() - (k._far_at(way, i) - k._far_at(0.0, i)), 0.0, true)
				for n in 8:
					main.person.step(0.05, main.walker.strides)
				main.person.force_update_transform()
				var what := "basket %d, %s, %.1f s" % [i, hat, way]
				_look_at_moment(what, _body(), main.person.rig.global_transform, around + [k._other.get_child(0)], k._basket.get_child(0), said)
	k._which = 0
	main.person.dress({"head": {"id": "straw_hat", "dye": ""}})
	main.set_process(true)
	k.set_process(true)
	k._sit_in_basket()


func _look_at_moment(what: String, body: PackedVector3Array, at: Transform3D, around: Array, basket: MeshInstance3D, said: Dictionary) -> void:
	var trunk := _body(TRUNK) if main.walker.strides else body  # On foot their feet are on the ground, and a little in it.
	var whole := AABB(at * body[0], Vector3.ZERO)
	for p in body:
		whole = whole.expand(at * p)
	# What holds the basket up is over the rim. They sit on what is under it.
	var deep := _into(body, basket.global_transform.affine_inverse() * at, basket.mesh, -Rope.HANGS + 0.12)
	check(deep < 0.05, "%s: %.2f m of them goes through the basket, at %.2v from where it hangs" % [what, deep, basket.global_transform.affine_inverse() * at * _where])
	for l: bool in [false, true]:
		var near := INF
		for j in 400:
			near = minf(near, _gap(whole, k._root.global_transform * RopeLine.at(RopeLine.long() * j / 399.0, l)))
		check(near > 0.15, "%s: the rope is %.2f m from them" % [what, near])
	var faces := basket.mesh.get_faces()
	for node: MeshInstance3D in around:
		if not is_instance_valid(node) or not node.is_visible_in_tree() and not k._high_up.is_ancestor_of(node):
			continue
		var box := node.global_transform * node.get_aabb()
		var name_ := "%s of %s" % [node.name, node.get_parent().name]
		if box.intersects(whole):
			deep = _into(trunk, node.global_transform.affine_inverse() * at, node.mesh, -INF)
			if deep > 0.08 and not said.has([name_, "me", what.get_slice(",", 0)]):
				said[[name_, "me", what.get_slice(",", 0)]] = true
				check(false, "%s: %s goes %.2f m through them, at %.2v" % [what, name_, deep, k._root.to_local(at * _where)])
		if box.intersects(basket.global_transform * basket.get_aabb()) and node.name != "rope_line":
			deep = _into(faces, node.global_transform.affine_inverse() * basket.global_transform, node.mesh, -INF)
			if deep > 0.08 and not said.has([name_, "basket", what.get_slice(",", 0)]):
				said[[name_, "basket", what.get_slice(",", 0)]] = true
				check(false, "%s: %s goes %.2f m through the basket, at %.2v" % [what, name_, deep, k._root.to_local(basket.global_transform * _where)])


const Rope := preload("res://look/models/rope_models.gd")


func _gap(box: AABB, p: Vector3) -> float:
	return p.distance_to(p.clamp(box.position, box.end))


func _body(of := PARTS) -> PackedVector3Array:
	var rig: Node3D = main.person.rig
	var points: PackedVector3Array = rig.points()
	var out := PackedVector3Array()
	for i: int in rig.triangles(of):
		out.append(points[i])
	return out


## How big the box is round every place over `from` where an edge of these goes through a face of the mesh.
func _into(tri: PackedVector3Array, to: Transform3D, mesh: Mesh, from: float) -> float:
	if not _solid.has(mesh):
		_solid[mesh] = mesh.generate_triangle_mesh()
	var near := mesh.get_aabb().grow(0.01)
	var box := AABB()
	for i in range(0, tri.size(), 3):
		for e in 2:
			var a := to * tri[i + e]
			var b := to * tri[i + e + 1]
			if not near.has_point(a) and not near.has_point(b):
				continue
			var hit: Dictionary = _solid[mesh].intersect_segment(a, b)
			if not hit.is_empty() and hit.position.y > from:
				box = AABB(hit.position, Vector3(1e-5, 0, 0)) if box.size == Vector3.ZERO else box.expand(hit.position)
	_where = to.affine_inverse() * box.get_center()
	return box.size.length()


## The other end, over the hill.
func in_the_middle() -> void:
	Ways.early = ["rope"]
	sim.state.places.middle = {"visits": 1, "last_utc": main.clock.now(), "spots": [], "refills_utc": 0.0}
	main.ashore.go_through("rope")
	await until(func() -> bool: return sim.here() == "middle" and main.mode == main.Mode.SHORE, "over the hill", 60.0)
	await wait(1.5)
	var part: Shore = main.ashore.part()
	var hung: MeshInstance3D = part.extras.basket.get_child(0)
	if pictures:
		var at: Vector3 = part.extras.basket.global_position
		for n in 4:
			await process_frame
		main.view.set_process(false)
		main.set_process(false)
		main.person.visible = false
		main.hud.hush()
		main.view.global_position = at + part.global_basis * Vector3(2.5, 1.0, 5.0)
		main.view.look_at(at - Vector3(0, 1.3, 0))
		await picture("middle")
		main.person.visible = true
		main.set_process(true)
		return
	var faces := hung.mesh.get_faces()
	for node: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
		if node == hung or node.mesh == null or node.has_meta("no_shadow") or node.has_meta("only_shadow") or node.get_aabb().size.y < 0.05 or not (node.global_transform * node.get_aabb()).intersects(hung.global_transform * hung.get_aabb()):
			continue
		var deep := _into(faces, node.global_transform.affine_inverse() * hung.global_transform, node.mesh, -INF)
		check(deep < 0.08 or _where.y > 0.0, "in the Middle: %s goes %.2f m through the basket, at %.2v from where it hangs" % [node.name, deep, _where])
	Ways.early = []


# --- The whole way ------------------------------------------------------------------------------------------------------


func there_and_back() -> void:
	await until(func() -> bool: return not main.view.is_leaving(), "in the basket")
	k.next_step().do.call()
	check(k.stage == k.UP, "up")
	await _ride(k.LANDING, "up")
	check(k._basket.visible and k._line.visible, "the basket stands there on its rope")
	await wait(1.2)
	check(k.way_out() == k.words_of("down"), "and goes down again")
	k.back()
	check(k.stage == k.UP and k._goes < 0.0, "which is a ride as well")
	await wait(2.0)
	check(k.next_step().get("say", "") == k.words_of("bottom"), "with a button to skip it")
	check(k.way_out() == k.words_of("up_back"), "and one to change their mind")
	await _ride(k.BASKET, "down")
	check(main.person.action == "floor", "sitting in it")
	k._go_up()
	await wait(3.0)
	var was: float = k._way
	k.back()
	await wait(1.0)
	check(k.stage == k.UP and k._way < was + 1.0, "halfway up it turns round where it is")
	await wait(1.0)
	k.back()
	await wait(2.5)
	check(k._goes > 0.0 and k._way > was - 1.5, "and up again")
	k.back()
	await wait(1.6)
	k._be_down()
	check(k.stage == k.BASKET, "skipped")
	k.leave()
	await wait(0.5)
	check(main.mode == main.Mode.SHORE and not main.walker.strides and main.island.stream.visible and not is_instance_valid(k._root), "and out, with nothing left over")


## Nobody jumps, nobody is made to float, and the view doesn't either.
func _ride(to: int, what: String) -> void:
	var at: Vector3 = main.person.global_position
	var fastest := 0.0
	var t := 0.0
	var n := 0
	var said := {}
	while k.stage == k.UP and t < 60.0:
		await process_frame
		var dt := maxf(root.get_process_delta_time(), 0.001)
		t += dt
		var now: Vector3 = main.person.global_position
		fastest = maxf(fastest, now.distance_to(at) / dt)
		at = now
		n += 1
		if n % 6 == 0:
			_clear_view(what, said)
		var off: float = k._off_at(k._way, 0)
		if off > k.OUT and off < k.SITS:
			check(main.walker.strides, "on foot up there they walk")
		elif off == 0.0:
			var sits: float = main.person.global_position.y - k._basket.global_position.y
			check(absf(sits + k.CUSHION) < 0.02, "and until then they sit in the basket")
	print("%s: %.1f s, fastest %.1f m/s" % [what, t, fastest])
	check(k.stage == to, what + ": there")
	check(fastest < 12.0, what + ": nobody jumps (%.1f m/s)" % fastest)


## Nothing stands between the eye and them, or right before the eye.
func _clear_view(what: String, said: Dictionary) -> void:
	var eye: Vector3 = main.view.global_position
	var size: Vector2 = root.get_visible_rect().size
	var ends := [main.person.global_position + Vector3(0, 0.8, 0), main.person.global_position + Vector3(0, 0.3, 0)]
	for x in [0.05, 0.28, 0.5, 0.72, 0.95]:
		for y in [0.05, 0.28, 0.5, 0.72, 0.95]:
			ends.append(eye + main.view.project_ray_normal(size * Vector2(x, y)) * 2.5)
	var seen := {}
	for land: Node in main.shore.parts() + [k._high_up]:
		for node: MeshInstance3D in land.find_children("*", "MeshInstance3D", true, false) + ([land] if land is MeshInstance3D else []):
			if seen.has(node) or node.name == "rope_line":
				continue
			seen[node] = true
			if node.mesh == null or not node.is_visible_in_tree() or node.has_meta("only_shadow") or not (node.global_transform * node.get_aabb()).grow(1.2).has_point(eye):
				continue
			if not _solid.has(node.mesh):
				_solid[node.mesh] = node.mesh.generate_triangle_mesh()
			var to := node.global_transform.affine_inverse()
			var hits := []
			for i in ends.size():
				var hit: Dictionary = _solid[node.mesh].intersect_segment(to * eye, to * ends[i]) if _solid[node.mesh] else {}
				if not hit.is_empty():
					hits.append(i)
					_where = node.global_transform * hit.position
			if (hits.size() > 6 or 0 in hits) and not said.has(node):
				said[node] = true
				check(false, "%s, %.1f s: %s is before the eye, at %.2v" % [what, k._way, node.name, k._root.to_local(_where)])


# --- The view -----------------------------------------------------------------------------------------------------------


func looking_round() -> void:
	k.start()
	await wait(0.8)
	k._go_up()
	k._be_there()
	await wait(1.5)
	var size: Vector2 = root.get_visible_rect().size
	var seen := {}
	for n in 9:
		await stroke([size * Vector2(0.3, 0.5), size * Vector2(0.75, 0.5)], 0.2)
		await wait(0.8)
		var on: Vector2 = main.view.unproject_position(main.person.global_position + Vector3(0, 0.9, 0)) / size
		check(not main.view.is_position_behind(main.person.global_position) and on.x > 0.15 and on.x < 0.85 and on.y > 0.15 and on.y < 0.8, "turned %d times they are still in the picture: %.2v" % [n + 1, on])
		seen[int(fposmod(main.view.global_rotation.y, TAU) / (TAU / 6.0))] = true
		check(main.view.global_position.y > Island.ground(main.view.global_position.x, main.view.global_position.z) + 0.3, "and the eye is out of the ground")
	check(seen.size() >= 5, "all the way round: %d of 6" % seen.size())
	await stroke([size * Vector2(0.5, 0.3), size * Vector2(0.5, 0.7)], 0.2)
	await wait(0.8)
	check(main.view.global_rotation.x < -0.9, "and from above: %.2f" % main.view.global_rotation.x)
	k.leave()
	await wait(0.3)


# --- Pictures -----------------------------------------------------------------------------------------------------------


func _pictures() -> void:
	if wants("up"):
		await picture("00_post")
		k.start()
		await wait(1.2)
		await picture("01_basket")
		k._go_up()
		for s: float in [1.5, 3.0, 5.0, 7.3, 8.5, 11.0, 14.9, 16.5, 17.8, 18.6, 19.2, 20.5, 21.3]:
			await _until_way(s)
			await picture("up_%04.1f" % s)
	if wants("top") or wants("turned"):
		if not k.on:
			k.start()
			await wait(1.0)
			k._go_up()
		k._be_there()
		main.hud.hush()
		await wait(2.0)
		main.hud.hush()
		await picture("top")
		for n in 5:
			k._look.x = wrapf((n + 1) * PI / 3.0, -PI, PI)
			await wait(1.2)
			await picture("top_turned_%d" % (n + 1))
	if wants("middle"):
		await in_the_middle()
	if wants("down"):
		if not k.on:
			k.start()
			await wait(1.0)
			k._go_up()
			k._be_there()
			await wait(1.5)
		k._look = Vector2.ZERO
		k.back()
		for s: float in [21.0, 19.5, 18.4, 16.5, 12.0, 6.0, 1.0]:
			await _until_way(s)
			await picture("down_%04.1f" % (22.0 - s))


func _until_way(s: float) -> void:
	while k.stage == k.UP and (k._way < s if k._goes > 0.0 else k._way > s):
		await process_frame
