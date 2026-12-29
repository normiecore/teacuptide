class_name CrabMoving
extends RefCounted
## Small crabs moving house: a bigger shell is put down, they line up by size, and each takes the shell of the one before.
## play/crabs.gd holds it and has the rest of what they do.

const GROWING := 2.6  ## Seconds a shell rocks before its crab comes out bigger.

var crabs: CrabPlay
var _scene_at := Vector2i.ZERO  ## Where the shell they move into is.
var game: Node:
	get: return crabs.game


func _init(of: CrabPlay) -> void:
	crabs = of


## Everyone waiting for a shell lines up by size, biggest nearest. The first moves in, and the rest each move along one.
func move_house(shell_uid: int) -> void:
	crabs.at_home.games.stop()
	crabs.helping.stop()
	var line := []
	for c: Dictionary in crabs.rules.line_for(shell_uid):
		var p := crabs.at_home.find_pal(int(c.uid))
		if p:
			line.append(p)
	if line.is_empty() or not game.home.things.has(shell_uid):
		return
	crabs._scene = true
	_scene_at = Sim.tile_of(game.sim.by_uid(shell_uid))
	crabs._hurry = false
	crabs.unpress()
	game.hands.unpress()
	crabs._run += 1
	var run := crabs._run
	var n := line.size()
	var from: Vector3 = game.home.things[shell_uid].position
	var steps := _line_way(Sim.tile_of(game.sim.by_uid(shell_uid)), n)
	var spots: Array[Vector3] = [from]
	var room := AABB(from, Vector3.ZERO)
	for step: Vector2i in steps:
		spots.append(spots[-1] + Vector3(step.x, 0, step.y) * 0.86)
		room = room.expand(spots[-1])
	var way := (spots[-1] - from).normalized()
	# Look at the whole line, from the side.
	game._close_on = room.get_center() + Vector3(0, 0.3, 0)
	game._close_for = 60.0
	game.view.zoom = 0.56 + 0.22 * n
	game.view.turn = clear_view(game._close_on, way)
	game.view.tilt = 0.26
	var from_where: float = View.SHOTS.close.yaw + game.view.turn
	game.nipper.stand_back(game._close_on, game._close_on + Vector3(sin(from_where), 0, cos(from_where)))
	game.hud.hush()
	if n > 1:
		game.nipper.say(Sayings.next(game.sim, "line_up", crabs.say("line_up")), 3.5)
	# Into line.
	for i in n:
		var p: SmallCrabs.Pal = line[i]
		crabs.at_home.put_down(p)  # It may be up on somebody's shell.
		p.hop = {}
		p.path.clear()
		p.next = {}
		p.perch = {}
		crabs.at_home.set_pose(p, "", 99.0)
		p.held = true
		_slide(p, spots[i + 1], 0.7 + 0.12 * i, 0.35, run, _by_the_door(p, spots[i + 1]))
	await crabs._pause(1.5 + 0.12 * n)
	if run != crabs._run:
		return
	for p: SmallCrabs.Pal in line:
		var at := line.find(p)
		p.node.position = spots[at + 1]
		p.yaw = atan2(spots[at].x - spots[at + 1].x, spots[at].z - spots[at + 1].z)
		p.squash = 0.8
	await crabs._pause(0.6)
	if run != crabs._run:
		return
	crabs._watch(from, Sim.tile_of(game.sim.by_uid(shell_uid)), line)
	# From here it has happened, whatever interrupts the picture of it.
	var old: Array = line.map(func(p: SmallCrabs.Pal) -> MeshInstance3D:
		return crabs.at_home.leave_shell(p))
	var big: MeshInstance3D = game.look.put_mesh(ObjectModels.get_mesh(game.sim.by_uid(shell_uid).id), crabs.at_home, from)
	big.rotation = game.home.things[shell_uid].rotation
	old.push_front(big)  # Now old[i] is the shell that the crab at i is going to.
	crabs.rules.swap(shell_uid, game.clock.now())
	game.home.refresh()
	game.save()
	# One after another, out of the old and into the next.
	for i in n:
		var p: SmallCrabs.Pal = line[i]
		_slide(p, spots[i], 0.55, 0.5, run)
		game.sound.effect("scoop", 1.2, 0.4)
		crabs.get_tree().create_timer(0.5).timeout.connect(_moved_in.bind(p, old, i, n, run))
		await crabs._pause(0.42)
		if run != crabs._run:
			return
	await crabs._pause(0.5 + GROWING)
	if run != crabs._run:
		return
	# The smallest shell is left over, and goes back to the sand.
	var last: MeshInstance3D = old[-1]
	var sink := last.create_tween()
	sink.tween_property(last, "scale", Vector3.ONE * 0.01, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	sink.tween_callback(last.queue_free)
	var biggest: Dictionary = line[0].c
	game.hud.say(crabs.say("moved_" + ("line" if n > 1 else biggest.age), {"name": crabs.sentence(crabs.rules.name_of(biggest)), "count": n}), 5.0)
	crabs._hurry = false
	await crabs._pause(4.4)
	if run != crabs._run:
		return
	for p: SmallCrabs.Pal in line:
		p.held = false
		p.tile = _tile_at(p)
		p.joy = 0.6
		crabs.at_home.set_pose(p, "", 3.0)
	crabs._scene = false
	game.view.recentre()
	game._open_out(1.5)


## An angle for the camera from which the line is seen from the side with nothing tall in front of it. With no `way`, from any side.
func clear_view(middle: Vector3, way: Vector3) -> float:
	var line := atan2(way.x, way.z)
	var best := 0.0
	var least := INF
	for i in 24:
		var yaw := i * TAU / 24.0
		var cost := (1.6 * absf(cos(yaw - line)) if way != Vector3.ZERO else 0.0) + 0.25 * absf(wrapf(yaw - View.SHOTS.home.yaw - game.view.turn, -PI, PI))
		cost += in_the_way(middle, yaw)
		if cost < least:
			least = cost
			best = yaw
	return wrapf(best - View.SHOTS.close.yaw, -PI, PI)


## How much stands between something in the garden and an eye that looks at it from this side, by how high and how near it is.
func in_the_way(middle: Vector3, yaw: float) -> float:
	var towards := Vector2(sin(yaw), cos(yaw))
	var blocks := [[game.person.position, 1.6]]
	for item: Dictionary in game.sim.state.home.items:
		blocks.append([game.home.things[int(item.uid)].position, ObjectModels.height_of(item) * (1.6 if Sizes.kind(item.id) in ["tarp_shelter", "washing_line", "hammock", "hut", "cottage", "arbour"] else 1.0)])
	for plant: Dictionary in game.sim.state.home.plants:
		blocks.append([game.home.things[int(plant.uid)].position, PlantModels.height(plant.id, int(plant.stage)) if game.content.plants.has(plant.id) else 0.5])
	var cost := 0.0
	for b: Array in blocks:
		var off := Vector2(b[0].x - middle.x, b[0].z - middle.z)
		var along := off.dot(towards)
		if along > 0.3 and along < 7.0 and absf(off.cross(towards)) < 1.0:
			cost += maxf(0.0, b[1] - along * 0.55) * 3.0
	if middle.y < game.home.height_of("terrace_2") and towards.y < -0.3:  # The next terrace is a wall behind.
		cost += 2.0
	return cost


func _tile_at(p: SmallCrabs.Pal) -> Vector2i:
	var best := p.tile
	var here: Vector2i = game.home.tile_at(p.node.position)
	var least := INF
	for x in range(Content.GARDEN.position.x, Content.GARDEN.end.x):
		for y in range(Content.GARDEN.position.y, Content.GARDEN.end.y):
			var t := Vector2i(x, y)
			if game.sim.terrace_of(t) != "" and crabs.at_home.is_free(t, p):
				var gap: float = game.home.tile_middle(t).distance_to(p.node.position)
				if gap < least and game.home.is_walled(here, t):
					gap += 4.0
				if gap < least:
					least = gap
					best = t
	return best


## Into its new shell, which takes on its own colours.
func _moved_in(p: SmallCrabs.Pal, shells: Array, i: int, n: int, run: int) -> void:
	if run != crabs._run or not is_instance_valid(p.node):
		return
	shells[i].queue_free()
	p.whole.bare = false
	crabs.at_home._dress(p)
	p.squash = 1.0
	p.whole.shut()
	crabs.at_home.act(p, [["grow", GROWING], ["admire", 5.0], ["", 2.0]])
	p.whole.set_instance_shader_parameter("flash", 0.9)
	crabs.create_tween().tween_method(func(v: float) -> void:
		if is_instance_valid(p.whole):
			p.whole.set_instance_shader_parameter("flash", v), 0.9, 0.0, 0.7)
	game.hands.puff(p.node.global_position, 0.6)
	game.buzz(0.5)
	game.sound.effect("place", 0.9 + 0.12 * i, 0.7)
	crabs.tune([[0, 4, 7, 12, 16, 19][mini(i, 5)]], 0.14, 0.7)
	await crabs._wait(GROWING)
	if run != crabs._run or not is_instance_valid(p.node):
		return
	crabs.at_home.face_us(p)
	game.sound.effect("chirp", 1.2 - 0.1 * i, 0.6)
	if i == n - 1:
		crabs.tune([12, 16, 24], 0.14, 0.7)
		crabs.sparkle(p.node.global_position)


## The tile to look into a house for, while somebody moves house in it. Otherwise that of whoever is asked about.
func looks_in(on: Vector2i) -> Vector2i:
	return _scene_at if crabs._scene and game.shore == null else on


## The points on the way to a place with a wall before it, or nothing if it can go straight there.
func _by_the_door(p: SmallCrabs.Pal, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var from: Vector2i = game.home.tile_at(p.node.position)
	var tile: Vector2i = game.home.tile_at(to)
	if game.home.is_walled(from, tile):
		var ends := {tile: true}
		if not game.open_at_home(tile):  # Somewhere beside it, on the same side of the wall.
			ends = {}
			for d: Vector2i in Critters.AROUND:
				if game.open_at_home(tile + d) and game.home.can_cross(tile, d):
					ends[tile + d] = true
		for t: Vector2i in game.walker.find_path(from, ends):
			out.append(game.home.tile_middle(t))
	return out


## Straight to a point in little hops, or past the points in `by`. With a wall before it and no way round, it draws itself in
## here and comes out there.
func _slide(p: SmallCrabs.Pal, to: Vector3, secs: float, high: float, run: int, by: Array[Vector3] = []) -> void:
	var from := p.node.position
	var d := to - from
	if Vector2(d.x, d.z).length() > 0.05:
		p.yaw = atan2(d.x, d.z)
	var hops := maxf(1.0, roundf(d.length() / 1.1))
	if not by.is_empty() or game.home.is_walled(game.home.tile_at(from), game.home.tile_at(to)):
		_go_past(p, [from] + by + [to], secs, high, run)
		return
	p.node.create_tween().tween_method(func(k: float) -> void:
		if run == crabs._run:
			p.flying = k < 1.0
			p.node.position = from.lerp(to, k) + Vector3(0, absf(sin(k * PI * hops)) * high * 0.6, 0), 0.0, 1.0, secs)


func _go_past(p: SmallCrabs.Pal, points: Array, secs: float, high: float, run: int) -> void:
	var slips := points.size() == 2
	var size := p.node.scale
	var n := points.size() - 1
	p.node.create_tween().tween_method(func(k: float) -> void:
		if run != crabs._run:
			p.node.scale = size
			return
		p.flying = k < 1.0
		if slips:
			p.node.position = points[0] if k < 0.5 else points[1]
			p.node.scale = size * maxf(absf(2.0 * k - 1.0), 0.04)
			return
		var i := mini(int(k * n), n - 1)
		var at := k * n - i
		var way: Vector3 = points[i + 1] - points[i]
		if Vector2(way.x, way.z).length() > 0.05:
			p.yaw = atan2(way.x, way.z)
		p.node.position = points[i] + way * at + Vector3(0, absf(sin(at * PI)) * high * 0.4, 0), 0.0, 1.0, secs)


## The way the line goes from the shell, one step for each crab: wherever there is most room, straight if it can be, and
## round one corner rather than over the edge of the garden or through a wall.
func _line_way(tile: Vector2i, n: int) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	var most := -INF
	var level: String = game.sim.terrace_of(tile)
	for d: Vector2i in CrabPlay.PLACES:
		for turn: Vector2i in [d, Vector2i(d.y, d.x), Vector2i(-d.y, -d.x)]:
			for corner in range(1, n) if turn != d else [n]:
				var steps: Array[Vector2i] = []
				var room := 0.2 * absi(d.x) + (1.5 if turn == d else 0.0)
				var t := tile
				var back := false
				for i in n:  # Where even the bent line would run off the edge, it bends once more and comes back.
					back = back or i > corner and (game.sim.terrace_of(t + turn) != level or not game.home.can_cross(t, turn))
					steps.append(d if i < corner else (-d if back else turn))
					var walled: bool = not game.home.can_cross(t, steps[-1])
					t += steps[-1]
					if walled or game.sim.terrace_of(t) != level:
						room -= 10.0
					elif game.open_at_home(t) and t != game.walker.tile:
						room += 1.0
				if room > most:
					most = room
					best = steps
	return best
