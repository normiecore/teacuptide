class_name CrabPose
extends RefCounted
## How a small crab holds itself: its pose, what it looks at and what it has in its claws. world/small_crabs.gd moves it.

const CLOSE_UP := 7.0  ## Nearer to the camera than this, every frame counts.
const STONE_TOP := 0.20  ## How high the middle of a flat stone is, and how much lower it gets a metre out, by the square.
const STONE_ROUND := 0.65
const AT_EASE := ["", "wait", "peer", "proud"]  ## When there is room for a small habit on top.

var group: SmallCrabs
var _stones := {}  ## Tiles with a flat stone on, and where their middles are.


func _init(of: SmallCrabs) -> void:
	group = of


func _hold_pose(p: SmallCrabs.Pal, time: float, dt: float, eye: Camera3D) -> void:
	var t := time + int(p.c.uid) * 1.7
	var w := p.whole
	var climbs := p.hop.has("climb")
	if not climbs and p.paces_at != Vector3.INF:  # Off the side, or taken off it.
		p.paces_at = Vector3.INF
		p.node.rotation.x = 0.0
		w.settle(p.node.position, p.node.rotation.y)
	var walk := climbs or not p.path.is_empty() and p.hop.is_empty() and not p.held and not p.halted
	var idle := (p.path.is_empty() or p.rides != null) and p.hop.is_empty()
	var before := w.since
	w.pose = p.pose if idle else ""
	w.walking = walk
	w.airborne = p.flying or not p.hop.is_empty() and not climbs or p.pose == "held"
	var stone := _on_stone(p)
	w.stand = STONE_TOP * stone
	w.dome = STONE_ROUND * stone if p.rides == null else 1.2
	w.snug = not p.perch.is_empty() or stone > 0.7 or p.rides != null
	w.sleepy = CrabWays.of(p.c.kind, "sleepy") + (0.35 if group._now.light == "night" else 0.0)
	w.mimic = 1 if group._now.crab_moving else 2 if group._now.drowsy else 0
	w.calm = group.still
	w.beat = time * 1.25  # As the music goes, see Sound.BAR.
	if idle and p.joy <= 0.0:
		p.small -= dt
		if p.small <= 0.0:
			p.small = CrabWays.pause(p.c.kind)
			if p.pose in AT_EASE:
				w.play(["bow", "wiggle", "look_out", "polish"][randi() % 4] if p.dressed and randf() < 0.3 else CrabWays.small_habit(p.c.kind))
	var yaw := p.yaw + (PI if w.pose == "back" else 0.0) + (CrabWays.of(p.c.kind, "sidle") if walk else 0.0)
	p.node.rotation.y = lerp_angle(p.node.rotation.y, yaw, 1.0 - exp(-dt * 9.0))
	_look_somewhere(p, dt)
	if eye and not eye.is_position_in_frustum(p.node.global_position + Vector3(0, 0.25, 0)):
		w.rest(dt, p.node.position)
		p.owed = 0.0
	else:
		# One that stands about far off moves every other frame, in turn with the rest.
		p.owed += dt
		var busy := not idle or p.held or p.joy > 0.0 or p.squash > 0.0 or w.playing() != ""
		if busy or eye == null or group.pals.size() < 3 or (Engine.get_process_frames() + p.turn_at) % 2 == 0 \
				or eye.global_position.distance_squared_to(p.node.global_position) < CLOSE_UP * CLOSE_UP:
			w.step(p.owed, t, p.paces_at if climbs else p.node.position, p.node.rotation.y)
			p.owed = 0.0
	if w.pose == "play" and before <= 0.4 and w.since > 0.4 and group.rung.is_valid():
		group.rung.call(p, "bar")
		if group.games and group.games.game == "":
			group.games.begin("dance")
	if p.prop:
		_move_prop(p, t)


## How far up on a flat stone it is, 0 to 1. They are walked over like the grass, but its feet belong on top.
func _on_stone(p: SmallCrabs.Pal) -> float:
	var most := 0.0
	if p.held or p.rides or not p.perch.is_empty():
		return most
	for tile: Vector2i in [p.tile, p.path[0]] if not p.path.is_empty() else [p.tile]:
		if _stones.has(tile):
			var d: Vector3 = _stones[tile] - p.node.position
			most = maxf(most, smoothstep(0.75, 0.30, Vector2(d.x, d.z).length()))
	return most


func _find_stones() -> void:
	_stones.clear()
	if group.home:
		for item: Dictionary in group._rules.sim.state.home.items:
			if item.id == "flat_stone":
				var tile := Sim.tile_of(item)
				_stones[tile] = group._middle.call(tile)


## Every few seconds its eyes find something else: you, one of the others, or nothing much.
func _look_somewhere(p: SmallCrabs.Pal, dt: float) -> void:
	p.watch_for -= dt
	if p.watch_for <= 0.0:
		p.watch_for = randf_range(1.5, 5.0)
		p.watch = ""
		var other: SmallCrabs.Pal = group.pals.pick_random()
		if p.node.position.distance_to(group._now.person) < 3.2 and randf() < 0.30 + 0.15 * group._rules.closeness(p.c):
			p.watch = "person"
		elif other != p and p.node.position.distance_to(other.node.position) < 3.0:
			p.watch = "pal"
			p.watch_pal = other
	match p.watch:
		"person": p.whole.gaze = group._now.person + Vector3(0, 1.15, 0)
		"pal": p.whole.gaze = p.watch_pal.node.position + Vector3(0, 0.3, 0) if is_instance_valid(p.watch_pal.node) else Vector3.INF
		"point": p.whole.gaze = p.watch_point
		_: p.whole.gaze = Vector3.INF


func _move_prop(p: SmallCrabs.Pal, t: float) -> void:
	match p.prop.name.rstrip("0123456789"):
		"mound": p.prop.scale = Vector3.ONE * clampf(p.since * 0.4, 0.05, 1.0)
		"beads": pass
		"stone", "drop", "berry": p.prop.position = p.whole.transform * p.whole.of(SmallCrabFigure.HEAD) * Vector3(0, 0.02, 0.47)
		"food", "bite": p.prop.position = p.whole.transform * p.whole.of(SmallCrabFigure.HEAD) * Vector3(0, 0.09, 0.40)
		"can":
			var tip := 0.75 * smoothstep(0.1, 0.5, p.since) if p.pose == "pour" else 0.0
			var turned := Basis(Vector3.RIGHT, tip + 0.04 * sin(t * 5.0))
			var claws: Vector3 = p.whole.transform * p.whole.of(SmallCrabFigure.HEAD) * Vector3(0, 0.05, 0.52)
			p.prop.transform = Transform3D(turned.scaled(Vector3.ONE * maxf(1.15, 1.3 * p.size())), claws)
			var stream: MeshInstance3D = p.prop.get_child(0)
			stream.visible = p.pose == "pour" and p.since > 0.5
			stream.transform = Transform3D(turned.inverse(), Vector3(0, 0.07, 0.25))
			stream.scale = Vector3(1, 1.0 + 0.12 * sin(t * 21.0), 1)
		"driftwood", "driftwoods", "stones", "shells", "clay", "glass", "copper", "reeds", "wax", "sandstone", "bark":
			var held: Vector3 = p.whole.transform * p.whole.of(SmallCrabFigure.HEAD) * Vector3(0, 0.0, 0.50)
			p.prop.position = held
		_:  # Something it is trying on for size.
			p.prop.transform = p.whole.top()


## Something it has with it, or nothing.
func _hold(p: SmallCrabs.Pal, what: String, mesh: Mesh = null) -> void:
	if p.prop and what != "" and p.prop.name == what and SmallCrabs.CARRIED.has(what):  # Carried here, and still in its claws.
		return
	if p.prop:
		p.prop.queue_free()
		p.prop = null
	if what == "":
		return
	p.prop = group._look.put_mesh(mesh if mesh else SmallCrabs._prop(what), p.node)
	p.prop.position = Vector3(0, 0, 0.62 * p.size())
	p.prop.name = what
	if SmallCrabs.CARRIED.has(what):
		p.prop.scale = Vector3.ONE * float(SmallCrabs.CARRIED[what])
	if what == "can":
		group._look.put_mesh(SmallCrabs._prop("stream"), p.prop).visible = false


## Holds up something to eat for a few seconds.
func eat(p: SmallCrabs.Pal, mesh: Mesh) -> void:
	group.set_pose(p, "eat", 3.4)
	_hold(p, "food", mesh)
