class_name GivenBack
extends RefCounted
## What the sea had taken from somebody, back where it belongs for good: over a door, beside a stool, at the edge of a
## stage. It is made of what the player mended it with (core/sea_finds.gd). ShoreLife calls this when it puts out who is
## there, and play/stories.gd when one of them is touched.

## Where each is: the part of the coast, the foot of it in that landing's own space without its height, which way it faces,
## how large it is, and the tile to touch it from.
const AT := {
	"washed_trumpet": {"place": "sounding_caves", "foot": Vector2(5.14, 1.30), "yaw": -1.1, "size": 1.15, "tile": Vector2i(12, 10), "up": 0.62},
	"washed_board": {"place": "sounding_caves", "foot": Vector2(-4.50, 6.30), "yaw": 0.35, "size": 1.15, "tile": Vector2i(4, 13)},
	"washed_bell": {"place": "washing_cove", "foot": Vector2.ZERO, "yaw": 0.35, "size": 1.3, "tile": Vector2i(4, 7)},
	"washed_lamp": {"place": "river_mouth", "foot": Vector2.ZERO, "yaw": 0.70, "size": 0.8, "tile": Vector2i(5, -2)},
}
const DOOR_OF := Vector2i(2, 5)  ## The hut with the bell. It and its door are where CoveModels.hut has them.
const OVER_DOOR := Vector3(0.45, 1.68, 1.30)  ## The top of the bell's bracket, in the hut's own space. It stands straight out from the boards, under the edge of the roof.
const ON_STAGE := Vector3(0.66, 0.03, 0.40)  ## In the space of the stage.
const TO_SEATS := -0.30  ## Turned from the stage's own front towards who sits there.
const LIGHT := 0.5
const BOARD_TILE := Vector2i(3, 14)
const BEHIND := Vector3(0.0, 0.0, -0.62)  ## Where the next in the queue stands, from whoever is first.
const PACE := 0.55
const FOLLOWS := 0.45


## All that were given back and belong on this part of the coast. Called again whenever a landing is laid out.
static func life(s: Shore, sim: Sim) -> void:
	for id: String in AT:
		if AT[id].place != s.place:
			continue
		var old: Variant = s.extras.get(id)
		if is_instance_valid(old):
			s.details.erase(old)
			old.queue_free()
		s.extras.erase(id)
		if SeaFinds.was_given(sim, id) and (id != "washed_lamp" or s.inland):
			s.extras[id] = _put(s, id, SeaFinds.look_of(sim, id))


static func _put(s: Shore, id: String, look: Dictionary) -> MeshInstance3D:
	var finds: GDScript = FurnitureModels.SETS.finds
	var of: Dictionary = finds.USUAL[id].duplicate()
	for part: String in of:
		of[part] = look.get(part, of[part])
	var m := MeshKit.new(97)
	finds.draw(m, id, of)
	var at: Dictionary = AT[id]
	var foot := Vector3(at.foot.x, 0, at.foot.y)
	var tall := 0.0
	for p: Vector3 in m.points:
		tall = maxf(tall, p.y)
	var by := Transform3D(Basis.from_scale(Vector3.ONE * at.size))
	var node: MeshInstance3D
	match id:
		"washed_bell":  # Drawn from the middle of the hut, so that it sinks out of the way with it.
			by = Transform3D(Basis(Vector3.UP, -PI * 0.5).scaled(Vector3.ONE * at.size), OVER_DOOR - Vector3(0, tall * at.size, 0))
		"washed_trumpet":
			by.origin.y = at.up - 0.06  # Down in the fork.
	for i in m.points.size():
		m.points[i] = by * m.points[i]
		m.normals[i] = (by.basis * m.normals[i]).normalized()
	if id == "washed_trumpet":
		_forked(m, at.up)
	match id:
		"washed_bell":
			var bell := _loose(m)
			node = s._look.put_mesh(m.mesh(), s, s.at(DOOR_OF))
			node.material_override = s._look.tall
			if bell:
				s._look.put_mesh(bell.mesh(), node).material_override = s._look.tall
				node.get_child(0).name = "bell"
		"washed_lamp":
			node = s._look.put_mesh(m.mesh(), s.inland)
			node.transform = _stage(s) * Transform3D(Basis(Vector3.UP, TO_SEATS), ON_STAGE)
			PoolStage._quiet(s, node)
			return node
		_:
			node = s._look.put_mesh(m.mesh(), s, Vector3(foot.x, s.floor_at(foot.x, foot.z), foot.z))
			if id == "washed_board":
				s.block(BOARD_TILE)
	node.rotation.y = at.yaw
	return node


## Takes out of `m` what swings: all that was drawn after its bracket. Null for something drawn in one piece.
static func _loose(m: MeshKit) -> MeshKit:
	var from := -1
	for mark: Array in m._marks:
		if mark[2] == "hang" and from < 0:
			from = mark[0]
	if from <= 0:
		return null
	var out := MeshKit.new(97)
	for part: String in ["points", "normals", "colors", "extras", "uvs", "stuffs", "anchors", "keep_shape"]:
		out.set(part, m.get(part))
	for part: String in ["indices", "outline"]:
		var stays := PackedInt32Array()
		var goes := PackedInt32Array()
		for i: int in m.get(part):
			if i < from:
				stays.append(i)
			else:
				goes.append(i)
		m.set(part, stays)
		out.set(part, goes)
	return out


static func _stage(s: Shore) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PoolStage.YAW), s.at(PoolStage.TILE))


## A stick with a fork at the top, for something to rest in.
static func _forked(m: MeshKit, high: float) -> void:
	m.stuff = "bark"
	var wood := Color("8a6a4c")
	m.tube([Vector3(0.02, -0.06, 0), Vector3(-0.01, high * 0.5, 0.01), Vector3(0, high - 0.05, 0)], [0.030, 0.026, 0.024], wood, 7, 5)
	for side: float in [-1.0, 1.0]:
		m.tube([Vector3(0, high - 0.07, 0), Vector3(0, high - 0.01, side * 0.08), Vector3(0, high + 0.09, side * 0.11)], [0.022, 0.018, 0.011], wood, 6, 5)
	m.stuff = ""


## Those that can be touched here by somebody on this tile. What is up at the pool is out of reach from the river's mouth.
static func about(s: Shore, _sim: Sim, tile: Vector2i) -> Array:
	return AT.keys().filter(func(id: String) -> bool: return AT[id].place == s.place and is_instance_valid(s.extras.get(id)) and (id != "washed_lamp" or tile.y < 0) and not (id == "washed_bell" and _is_sunk(s)))


## Whether the hut is out of the way just now, and the bell with it: the sum in look/shaders/paint.gdshader, with what it was told.
static func _is_sunk(s: Shore) -> bool:
	var person: Variant = s._look.tall.get_shader_parameter("person")
	if not person is Vector4 or person.w < 0.5:
		return false
	var eye: Vector3 = s._look.tall.get_shader_parameter("eye")
	var foot := s.global_transform * s.at(DOOR_OF) - eye
	var ray := Vector2(person.x - eye.x, person.z - eye.z)
	var along := Vector2(foot.x, foot.z).dot(ray) / maxf(ray.length_squared(), 0.01)
	return along > -0.3 and along < 0.94 and Vector2(foot.x, foot.z).distance_to(ray * along) < 3.0


## Where one of them is, and the tile to walk to: [point, tile].
static func where(s: Shore, id: String) -> Array:
	var node: MeshInstance3D = s.extras[id]
	return [s.global_transform.affine_inverse() * (node.global_transform * node.get_aabb().get_center()), AT[id].tile]


## The light in the evening, for look.set_lamps.
static func lamps(s: Shore) -> Array[Vector4]:
	var out: Array[Vector4] = []
	if s.place == "river_mouth" and is_instance_valid(s.extras.get("washed_lamp")):
		var node: MeshInstance3D = s.extras.washed_lamp
		var p := node.global_transform * (node.get_aabb().get_center() + Vector3(0, 0.05, 0.35))
		out.append(Vector4(p.x, p.y, p.z, LIGHT))
	return out


## Whether this is what is said with a hand on the bell.
static func is_rung_in(line: String) -> bool:
	return line == SeaFinds.all().washed_bell.take[1]


## To and fro a few times from its bracket, and less each time.
static func swing(s: Shore, still: bool) -> void:
	var node: Variant = s.extras.get("washed_bell")
	if still or not is_instance_valid(node):
		return
	var bell: Node3D = node.get_node_or_null("bell")
	var top := OVER_DOOR - Vector3(0, 0.08, 0)
	if bell == null:
		return
	var turn := func(k: float) -> void:
		var by := Basis(Vector3.BACK, 0.30 * sin(k * TAU * 3.0) * (1.0 - k))
		bell.transform = Transform3D(by, top - by * top)
	bell.create_tween().tween_method(turn, 0.0, 1.0, 1.8)


# --- Somebody next in the queue ---------------------------------------------------------------------------------------


## A small wild crab who has read the board, and waits behind whoever is first. It goes after him, and stays when he swims out.
## Called by NeighbourSpots every frame.
static func queue(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, person: Vector3, comes: bool) -> void:
	var crab := spots.get_node_or_null("next_in_line") as SmallCrabFigure
	if not comes or not one.node.visible and crab == null:
		if crab and not comes:
			crab.queue_free()
		return
	var to := _on_ground(spots, one.node.position + Basis(Vector3.UP, one.node.rotation.y) * BEHIND)
	if crab == null:
		crab = SmallCrabFigure.new()
		crab.name = "next_in_line"
		spots.add_child(crab)
		crab.dress(spots._look, "barnacle", "little", "smooth", 0, Color.WHITE)
		crab.set_meta("at", to)
		crab.set_meta("yaw", one.node.rotation.y)
		crab.settle(to, one.node.rotation.y)
	var at: Vector3 = crab.get_meta("at")
	var yaw: float = crab.get_meta("yaw")
	var off := Vector2(to.x - at.x, to.z - at.z)
	var goes: bool = one.node.visible and one.how != "swim" and off.length() > (0.06 if crab.walking else FOLLOWS) and not one.held
	if goes:
		var by := off.limit_length(PACE * dt)
		at = _on_ground(spots, at + Vector3(by.x, 0, by.y))
	var look := one.node.position - at
	var wanted := atan2(off.x, off.y) if goes else atan2(look.x, look.z)
	yaw = lerp_angle(yaw, wanted, 1.0 - exp(-dt * 5.0))
	crab.walking = goes
	crab.pose = "" if goes else "wait"
	crab.gaze = person + Vector3(0, 1.1, 0) if person.distance_to(at) < 3.0 else Vector3.INF
	crab.set_meta("at", at)
	crab.set_meta("yaw", yaw)
	crab.position = at
	crab.rotation.y = yaw
	crab.step(dt, one.node.clock, at, yaw)


static func _on_ground(spots: NeighbourSpots, at: Vector3) -> Vector3:
	var shore := spots.get_parent() as Shore
	return Vector3(at.x, maxf(0.0, shore.floor_at(at.x, at.z)) if shore else at.y, at.z)
