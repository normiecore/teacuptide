class_name HomeGround
extends RefCounted
## The ground of the home: terraces, their fringe and tufts, and what is staked out. world/home.gd shows the things on it.

const RISES := 0.5  ## Metres that new ground comes up.
const LOW := 2.6  ## Metres further down that a ledge begins, inside the shell.
const SOIL := 0.7  ## Metres of soil that show under the grass on the larger shell.
const BUD := 0.45  ## How much of one shows while it only buds.

var home: Home
var _fringes := {}  ## By terrace: the long grass along its edge, and what has been laid against that, as text.
var _frost: MeshInstance3D
var _ledge := {}  ## Bare shell that will be ground: {id, node, extent, laid, planks}.
var _buds := {}  ## New shell on every side there could be ground: terrace to node.
var _comes := {}  ## Ground that is only just coming out from under one.
var _pieces := {}  ## On the larger shell: terrace to the piece of it that is under that.
var _ways := {}  ## And to the steps up to it.
var _slopes := {}  ## Terrace to what its ground was last drawn for, where it slopes (core/slope.gd).
var _nth := 0  ## Which shell this was last drawn for.
static var _lawns := {}  ## Terrace, or that on the larger shell, to mesh. A friend's garden has the same lawns as one's own,
static var _grass := {}  ## and mostly the same long grass and tufts: by terrace and which, [what is laid against it, mesh], the last two.


func _init(of: Home) -> void:
	home = of


## How high a terrace is drawn, before it is put where it lies. The larger shell raises and lowers them.
func _drawn_at(id: String) -> float:
	return (Shell.SECOND if Shell.is_second(home.sim.state) else Shell.FIRST).get(id, Shell.ELSEWHERE)


func _lies(id: String) -> Vector3:
	return Vector3(0, home.height_of(id) - _drawn_at(id), 0)


## Which of the drawings that are kept is meant: soil hangs deep down from the ground on the first shell, and the larger
## comes up all round it.
func _kind(id: String) -> String:
	return id + "+" if Shell.is_second(home.sim.state) else id


func _show_terrace(id: String) -> void:
	if _is_drawn_here(id):
		_slopes[id] = _around(id)
		home._grounds[id] = home._look.put_mesh(_draw_slope(id), home, _lies(id))
		Look.lighten_shadow(home._grounds[id])
		_show_fringe(id)
		_show_tufts(id)
		return
	if not _lawns.has(_kind(id)):
		_lawns[_kind(id)] = Home._draw_terrace(id, _drawn_at(id), SOIL if Shell.is_second(home.sim.state) else 2.6)
	home._grounds[id] = home._look.put_mesh(_lawns[_kind(id)], home, _lies(id))
	Look.lighten_shadow(home._grounds[id])
	if Shell.is_second(home.sim.state):
		_pieces[id] = home._look.put_mesh(ShellLook.painted(piece_of(id), Shell.paint(home.sim.state)), home, Vector3(0, home.height_of(id), 0))
		Look.lighten_shadow(_pieces[id])
	_show_fringe(id)
	_show_tufts(id)


## The long grass along the outline, but for where more ground has been laid against it.
func _show_fringe(id: String) -> void:
	var laid := Land.map(home.sim).keys().filter(func(t: Vector2i) -> bool: return Content.land_level(t) == id)
	for t: Vector2i in home.room_tiles():  # Nor where a house stands against it, or it would come through the wall.
		for beside: Vector2i in [t, t - Vector2i(0, 1)]:
			if home.sim.terrace_of(beside) == id and beside not in laid:
				laid.append(beside)
	laid.sort()
	var now := str(laid) + Slope.look(home.sim, id)
	if _fringes.has(id):
		if _fringes[id][1] == now:
			return
		_fringes[id][0].queue_free()
	var part := home._look.put_mesh(_kept(_kind(id) + " fringe", now, func() -> Mesh: return _on_slope(id, Home._draw_fringe(id, laid, _drawn_at(id)))), home, _lies(id))
	Look.lighten_shadow(part)
	_fringes[id] = [part, now]
	_lay(id)


## Small tufts where tiles meet, so the grid can be felt without being drawn. None comes up through a rug or a floor.
func _show_tufts(id: String) -> void:
	var from: Vector2i = Content.rect_of(id).position
	var b := Home._bounds(id)
	var covered := {}
	for x in int(b.size.x) + 1:
		for y in int(b.size.y) + 1:
			var tile := from + Vector2i(x, y)
			if [tile, tile - Vector2i.RIGHT, tile - Vector2i.DOWN, tile - Vector2i.ONE].all(func(t: Vector2i) -> bool: return home._covered.has(t)) or [tile, tile - Vector2i.RIGHT, tile - Vector2i.DOWN, tile - Vector2i.ONE].any(func(t: Vector2i) -> bool: return House.is_room(home.sim, t)):
				covered[Vector2i(x, y)] = true
	var now := str(covered.keys()) + Slope.look(home.sim, id)
	if home._tufts.has(id):
		if home._tufts[id][1] == now:
			return
		home._tufts[id][0].queue_free()
	home._tufts[id] = [home._look.put_mesh(_kept(_kind(id) + " tufts", now, func() -> Mesh: return _on_slope(id, _draw_tufts(id, covered, _drawn_at(id)))), home, _lies(id)), now]
	_lay(id)


## Making these takes a while, so they are kept for the next home that has the same.
static func _kept(what: String, now: String, make: Callable) -> Mesh:
	var some: Array = _grass.get_or_add(what, [])
	for one: Array in some:
		if one[0] == now:
			return one[1]
	some.append([now, make.call()])
	if some.size() > 2:
		some.pop_front()
	return some[-1][1]


static func _draw_tufts(id: String, covered: Dictionary, top: float) -> Mesh:
	var b := Home._bounds(id)
	var m := MeshKit.new(hash(id) % 100 + 7)
	for x in int(b.size.x) + 1:
		for y in int(b.size.y) + 1:
			if m.rng.randf() < 0.6:
				var p := Vector3(b.position.x + x, top, b.position.y + y) + Vector3(m.rng.randf_range(-0.06, 0.06), 0, m.rng.randf_range(-0.06, 0.06))
				var tip := m.vary(Color("bfd484"))
				var flower := m.rng.randf() < 0.25
				var luck := m.rng.state
				if not covered.has(Vector2i(x, y)):
					m.tuft(p, 4, 0.17, Color("6b9450"), tip, 0.03)
					if flower:
						m.daisy(p + Vector3(0.05, 0.12, 0), 0.05, Color("fbf6e6"), Color("f6d36b"), 6)
				m.rng.state = luck  # So that the others stay as they are.
	return m.mesh()


## The lawn, its fringe and its tufts are drawn as one.
func _lay(id: String) -> void:
	if home._tufts.has(id) and not _comes.has(id):
		var parts: Array[MeshInstance3D] = [home._grounds[id], _fringes[id][0], home._tufts[id][0]]
		if _pieces.has(id):
			parts.append(_pieces[id])
		if _ways.has(id):
			parts.append(_ways[id])
		home._batch.lay(id, parts)


# --- Ground that slopes (core/slope.gd) ------------------------------------------------------------------------------------


## How ground ends, wherever it does: "grass" rolls over, "stone" has a bank of stones with plants between them where it is
## high, "shell" lets the shell come through. Only tried on ground that slopes, and with EVERYWHERE on all of it.
static var edge := "stone"
static var everywhere := false
const BANK := 0.36  ## Metres a bank runs out over the lower ground, at most. Nothing that stands there comes so near the side.
const LOW_BANK := 0.45  ## Up to so high it is only grass.
const FINE := 4  ## Pieces to a square, each way. What is dug in under a thing needs them.


## Draws whatever slopes again if something has come to stand there or gone. Returns whether it did.
func slopes_again() -> bool:
	if _slopes.is_empty() and not Slope.any(home.sim.state) and not everywhere:
		return false
	var out := false
	for id: String in home._grounds.keys():
		var now := _around(id) if _is_drawn_here(id) else ""
		if _slopes.get(id, "") == now:
			continue
		_slopes[id] = now
		home._grounds[id].queue_free()
		_show_terrace(id)
		_lay(id)  # Its long grass may be as it was, and then nobody else says that the ground is new.
		out = true
	return out


func _high_at(id: String, x: float, z: float) -> float:
	return Slope.at(home.sim, id, Vector2(x + 3.3, z + 6.0 - Home.FRONT))


## The lawn as a net of small squares, pulled in to the same outline as level ground has, and the earth under its edge.
func _draw_slope(id: String) -> ArrayMesh:
	var b := Home._bounds(id)
	var c := b.get_center()
	var top := _drawn_at(id)
	var out := b.grow(Home.MARGIN)
	var m := MeshKit.new(hash(id) % 100)
	m.glow = -1.75
	m.stuff = "grass"
	m.ground = top
	var fine := FINE if Slope.kind(home.sim.state, id) != "" else 2
	var n := Vector2i(roundi(out.size.x * fine), roundi(out.size.y * fine))
	m.surf(n.x, n.y, func(u: float, v: float) -> Vector3:
		var p := Vector2(u - 0.5, v - 0.5) * out.size
		var far := p.length()
		if far > 0.01:
			p *= minf(1.0, Home._edge(p.angle(), id).length() / far) if absf(p.x) > b.size.x * 0.3 or absf(p.y) > b.size.y * 0.3 else 1.0
		if id != "terrace_1":  # Nowhere past its own border towards the garden in front, as the outline is.
			p.y = minf(p.y, b.size.y * 0.5 - 0.02)
		return Vector3(c.x + p.x, top + _high_at(id, c.x + p.x, c.y + p.y), c.y + p.y),
		func(_u: float, _v: float, p: Vector3) -> Color: return m.vary(HomeKit.grass_at(p), 0.015), false, false)  # A sheet, and it faces up.
	_draw_edge(m, id)
	m.glow = 0.0
	m.stuff = ""
	m.ground = NAN
	return m.mesh()


func _touches_slope(id: String) -> bool:
	return home.sim.state.home.terraces.any(func(other: String) -> bool: return Slope.kind(home.sim.state, other) != "" and Content.rect_of(other).grow(1).intersects(Content.rect_of(id)))


func _is_drawn_here(id: String) -> bool:
	return everywhere or Slope.kind(home.sim.state, id) != ""


## What the drawing of a piece of ground depends on: how it lies, and how all that it may touch does.
func _around(id: String) -> String:
	var out := Slope.look(home.sim, id) + edge
	for other: String in home.sim.state.home.terraces:
		if other != id and Content.rect_of(other).grow(1).intersects(Content.rect_of(id)):
			out += "|%s %.2f %s" % [other, home.height_of(other), Slope.look(home.sim, other)]
	return out + str(_sorted(_taken_beside(id).keys()))


static func _sorted(list: Array) -> Array:
	list.sort()
	return list


## Squares just outside a piece of ground with something on them. No stone lies against what somebody put there.
func _taken_beside(id: String) -> Dictionary:
	var out := {}
	var r := Content.rect_of(id)
	for list: Array in [home.sim.state.home.items, home.sim.state.home.plants]:
		for one: Dictionary in list:
			if not one.has("tile"):
				continue
			for tile: Vector2i in (home.sim.cells(one.id, Sim.tile_of(one), int(one.turn)) if one.has("turn") else [Sim.tile_of(one)]):
				if r.grow(1).has_point(tile) and not r.has_point(tile):
					out[tile] = true
	return out


## Everything about one place on the outline: where it is, which way is out, how high, and what lies beyond.
## `drop` is how far down that is, 0 where that is higher, and INF where there is nothing but shell.
func _rim(id: String, a: float) -> Dictionary:
	var b := Home._bounds(id)
	var half := b.size * 0.5
	var e := Home._edge(a, id)
	var n := Vector2(signf(e.x) * pow(absf(e.x / half.x), 7.0) / half.x, signf(e.y) * pow(absf(e.y / half.y), 7.0) / half.y).normalized()
	var at := b.get_center() + e
	var out := {"at": at, "n": n, "high": home.height_of(id) + _high_at(id, at.x, at.y), "drop": INF, "next": "", "wide": BANK}
	for far: float in [0.15, 0.5]:
		var p := at + n * far
		var next := home.sim.terrace_of(Vector2i(floori(p.x + 3.3), floori(p.y + 6.0 - Home.FRONT)))
		if next != "" and next != id:
			out.next = next
			out.drop = maxf(0.0, out.high - _under(next, p))
			break
		if next == id:
			out.drop = 0.0
	return out


func _under(level: String, p: Vector2) -> float:
	return home.height_of(level) + _high_at(level, p.x, p.y)


## No piece of ground ends in a cut. Towards lower ground it is a bank that begins as level as the lawn and ends as level as
## what it comes down to. Towards the sea the grass hangs over the earth, which goes back into the shell.
func _draw_edge(m: MeshKit, id: String) -> void:
	var hilly := _touches_slope(id)  # Level ground needs fewer pieces.
	var around := 112 if hilly else 64
	var down := 10 if hilly else 6
	var c := Home._bounds(id).get_center()
	var lift := _drawn_at(id) - home.height_of(id)
	var deep := Home.SOIL_DEEP if not Shell.is_second(home.sim.state) else SOIL
	var rims := []
	var taken := _taken_beside(id)
	for i in around:
		var r := _rim(id, float(i) / around * TAU)
		if r.drop != INF:  # Steeper where something stands right below, so that it isn't buried.
			var foot: Vector2 = r.at + r.n * 0.3
			r.wide = clampf(r.drop * 0.5, 0.06, 0.08 if taken.has(Vector2i(floori(foot.x + 3.3), floori(foot.y + 6.0 - Home.FRONT))) else BANK)
		rims.append(r)
	var of := func(u: float) -> Dictionary: return rims[roundi(u * around) % around]
	m.stuff = "grass"
	m.ground = NAN  # Laid along the bank, or the blades would be pulled long on it.
	var hangs := func(u: float) -> float: return 0.40 + 0.07 * sin(u * TAU * 7.0) + 0.05 * sin(u * TAU * 19.0 + 1.0)  # Never a straight line of grass over the earth.
	m.stuff_at = func(u: float, v: float, _p: Vector3) -> String:
		var r: Dictionary = of.call(u)
		if r.drop == INF:
			return "soil" if v > hangs.call(u) else "grass"
		return "crab_shell" if edge == "shell" and r.drop > 0.2 and v > 0.2 and v < 0.9 else "grass"
	var base := m.points.size()
	m.surf(around, down, func(u: float, v: float) -> Vector3:
		var r: Dictionary = of.call(u)
		if r.drop == INF:
			if v == 0.0:
				return Vector3(r.at.x - r.n.x * 0.14, _under(id, r.at - r.n * 0.14) + 0.008 + lift, r.at.y - r.n.y * 0.14)
			var t := pow((v - 1.0 / down) / (1.0 - 1.0 / down), 1.5)
			var e: Vector2 = (r.at - c) * (1.0 + 0.03 * sin(t * PI) - 0.30 * t * t)
			var over: float = (r.high - home.height_of(id)) * (1.0 - t)
			return Vector3(c.x + e.x, home.height_of(id) + over - deep * t - 0.2 * t * sin(u * TAU * 9.0) + lift, c.y + e.y)
		if r.drop < 0.02:
			return Vector3(r.at.x, r.high - 0.12 * v + lift, r.at.y)
		if v == 0.0:  # It begins on the lawn and ends on the one below, so that neither has an edge.
			return Vector3(r.at.x - r.n.x * 0.14, _under(id, r.at - r.n * 0.14) + 0.008 + lift, r.at.y - r.n.y * 0.14)
		v = (v - 1.0 / down) / (1.0 - 1.0 / down)
		var wide: float = r.wide
		var p: Vector2 = r.at + r.n * wide * v
		return Vector3(p.x, lerpf(r.high + 0.006, _under(r.next, p) - 0.006, smoothstep(0.0, 1.0, v)) + lift, p.y),
		func(u: float, v: float, p: Vector3) -> Color:
			var r: Dictionary = of.call(u)
			if r.drop == INF:
				return m.vary(HomeKit.grass_at(p), 0.015) if v < hangs.call(u) else HomeKit.EARTH.lerp(HomeKit.SUBSOIL, smoothstep(0.33, 1.0, v)).lightened(0.06 * sin(p.y * 14.0))
			if edge == "shell" and r.drop > 0.2 and v > 0.15 and v < 0.95:
				return m.vary(Color("ecd9ba").lerp(Color("d0a184"), 0.6 * smoothstep(0.5, 0.9, 0.5 + 0.5 * sin(p.y * 16.0))), 0.015)
			return m.vary(HomeKit.grass_at(p).lerp(HomeKit.DEEP, 0.55 * sin(v * PI)), 0.015), true)
	m.stuff_at = Callable()
	for i in around + 1:  # The blades carry on from the lawn and down, as long as they are up there.
		var out: Vector2 = rims[i % around].n
		var far := 0.0
		for j in down + 1:
			var k := base + j * (around + 1) + i
			far += m.points[k].distance_to(m.points[maxi(base, k - around - 1)]) if j > 0 else 0.0
			m.uvs[k] = (Vector2(m.points[base + i].x, m.points[base + i].z) + out * far) / float(Stuffs.at(int(m.stuffs[base])).tile)
	if edge != "shell":
		_dress_banks(m, rims, lift, taken)


## What lies and grows on the banks: here and there a few stones that belong together, with moss on them and flowers at
## their foot, and always where a bank meets the open side. Long grass between. Never a row, or it would be a wall.
func _dress_banks(m: MeshKit, rims: Array, lift: float, taken: Dictionary) -> void:
	var gone := 0.0
	var until := 0.5
	for i in rims.size():
		var r: Dictionary = rims[i]
		var before: Dictionary = rims[i - 1]
		var after: Dictionary = rims[(i + 1) % rims.size()]
		gone += before.at.distance_to(r.at)
		if r.drop == INF or r.drop < 0.16:
			continue
		m.rng.seed = i * 7919 + 11  # Each place has its own luck, so the rest stays as it was when one changes.
		var wide: float = r.wide
		var along := Vector2(-r.n.y, r.n.x)
		var on := func(v: float, side: float) -> Vector3:
			var p: Vector2 = r.at + r.n * wide * v + along * side
			return Vector3(p.x, lerpf(r.high, _under(r.next, p), smoothstep(0.0, 1.0, v)) + lift, p.y)
		m.stuff = ""
		for k in 1 + int(r.drop > LOW_BANK):
			m.tuft(on.call(m.rng.randf_range(0.0, 1.0), m.rng.randf_range(-0.1, 0.1)), 3, m.rng.randf_range(0.12, 0.22), HomeKit.DEEP, m.vary(Color("b3ca74")), 0.045)
		var turns: bool = before.drop == INF or after.drop == INF
		if edge != "stone" or r.drop < LOW_BANK or not turns and gone < until:
			continue
		gone = 0.0
		var foot: Vector2 = r.at + r.n * 0.3
		var near := Vector2i(floori(foot.x + 3.3), floori(foot.y + 6.0 - Home.FRONT))
		if taken.has(near):
			continue
		until = m.rng.randf_range(1.5, 2.9)
		var big := clampf(r.drop * 0.30, 0.16, 0.30) * m.rng.randf_range(0.9, 1.15)
		var side := 1.0 if m.rng.randf() < 0.5 else -1.0
		_stone(m, on.call(0.5, 0.0), big)
		_stone(m, on.call(0.8, side * big * 1.35), big * 0.62)
		if m.rng.randf() < 0.6:
			_stone(m, on.call(0.35, -side * big * 1.2), big * 0.5)
		m.stuff = ""
		for k in 4:
			var at: Vector3 = on.call(m.rng.randf_range(0.55, 1.0), -side * (big * 1.1 + k * 0.10))
			m.tuft(at, 3, 0.16, HomeKit.DEEP, m.vary(Color("b3ca74")), 0.05)
			m.daisy(at + Vector3(r.n.x * 0.04, m.rng.randf_range(0.12, 0.18), r.n.y * 0.04), m.rng.randf_range(0.045, 0.065), Color("fbf6e6"), Color("f6d36b"), 6)


func _stone(m: MeshKit, at: Vector3, big: float) -> void:
	var grey := m.vary(HomeKit.STONE, 0.05)
	m.stuff = "stone"
	m.ball(at, Vector3(big * m.rng.randf_range(1.1, 1.35), big * 0.85, big), func(_u: float, v: float, _p: Vector3) -> Color: return grey.lerp(HomeKit.TURF, 0.7 * smoothstep(0.34, 0.06, v)), 7, 4, 0.10)


## What was drawn for level ground, each point as much higher as the ground is there.
func _on_slope(id: String, mesh: Mesh) -> Mesh:
	if Slope.kind(home.sim.state, id) == "" or mesh.get_surface_count() == 0:
		return mesh
	var parts: Array = Better.parts_of(mesh)[0].duplicate()
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX].duplicate()
	for i in points.size():
		points[i].y += _high_at(id, points[i].x, points[i].z)
	parts[Mesh.ARRAY_VERTEX] = points
	return Better.build(parts, Better.parts_of(mesh)[1])


# --- Bare shell that has grown for more ground (core/ledge.gd) ----------------------------------------------------------


## Asked on every frame. While it only buds, a little of it shows on every side there could be. What is chosen comes up out
## of the side of the shell, the others go back in, and what has been laid on it lies there, the front first.
func show_ledge(now: float) -> void:
	_show_buds()
	var id := Ledge.at(home.sim.state)
	if id != _ledge.get("id", ""):
		if not _ledge.is_empty() and home._crusts.get(_ledge.id) == _ledge.node:  # Not one that has just been laid: that sinks away.
			home._crusts.erase(_ledge.id)
			_ledge.node.queue_free()
		_ledge = {}
		if id != "":
			_ledge = {"id": id, "node": _build_ledge(id), "extent": -1.0, "laid": -1}
			home._crusts[id] = _ledge.node
	if id == "":
		return
	var extent := snappedf(Ledge.extent(home.sim.state, now), 0.0005)
	if extent != _ledge.extent:
		_ledge.extent = extent
		_put_out(_ledge.node, id, lerpf(BUD, 1.0, extent))
	var laid := ceili(Ledge.share(home.sim) * Content.TERRACE_RECTS[id].size.y * 2)
	if laid != _ledge.laid:
		_ledge.laid = laid
		if is_instance_valid(_ledge.get("planks")):
			_ledge.planks.queue_free()
		_ledge.planks = _lay_planks(id, laid) if laid > 0 else null


func _show_buds() -> void:
	var sides: Array[String] = []
	if Ledge.is_budding(home.sim.state):
		sides = Ledge.sides(home.sim)
	if sides.size() == _buds.size() and sides.all(func(id: String) -> bool: return _buds.has(id)):
		return
	for id: String in _buds:
		home._crusts.erase(id)
		_buds[id].queue_free()
	_buds.clear()
	for id in sides:
		_buds[id] = _build_ledge(id)
		_put_out(_buds[id], id, BUD)
		home._crusts[id] = _buds[id]


## So much of it, from 0 to 1, has come out of the shell.
func _put_out(node: MeshInstance3D, id: String, extent: float) -> void:
	var wide := Vector3(lerpf(0.5, 1.0, extent), 1.0, lerpf(0.5, 1.0, extent))
	var root := _root_of(Home._bounds(id))
	node.scale = wide
	node.position = Vector3(root.x, 0, root.y) - Vector3(root.x, 0, root.y) * wide + Vector3(0, -LOW * (1.0 - extent), 0)


## Where it is joined to the crab: the point of it that is nearest to the first garden.
static func _root_of(b: Rect2) -> Vector2:
	return Vector2(clampf(0.0, b.position.x, b.end.x), clampf(0.0, b.position.y, b.end.y))


func _build_ledge(id: String) -> MeshInstance3D:
	var b := Home._bounds(id)
	var c := b.get_center()
	var half := b.size * 0.5 - Vector2.ONE * 0.12
	var top := home.height_of(id) - 0.10
	var m := MeshKit.new(hash(id) % 50)
	m.stuff = "crab_shell"
	m.surf(44, 16, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var square := pow(pow(absf(cos(a)), 5.0) + pow(absf(sin(a)), 5.0), -0.2)  # Nearly the shape of the ground it will be.
		var out := minf(v / 0.6, 1.0) if v < 0.6 else 1.0 - 0.5 * pow((v - 0.6) / 0.4, 1.6)
		var wave := 0.025 * sin(a * 7.0 + 1.0) + 0.02 * sin(a * 13.0)
		var down := 0.0 if v < 0.6 else 2.4 * pow((v - 0.6) / 0.4, 0.8)
		var lip := 0.10 * smoothstep(0.75, 1.0, out) * float(v <= 0.6)
		var r := square * out * (1.0 + wave * out)
		return Vector3(c.x + cos(a) * r * half.x, top - down - 0.06 * (1.0 - out) + lip, c.y + sin(a) * r * half.y),
		func(u: float, v: float, _p: Vector3) -> Color:
			var band := 0.5 + 0.5 * sin(v * 40.0 + 0.5 * sin(u * TAU * 3.0))  # It has grown in rings, as shells do.
			var base := Color("ecd9ba").lerp(Color("d0a184"), smoothstep(0.55, 0.95, band) * 0.55)
			return m.vary(base.lerp(Color("8fa58f"), 0.35 * smoothstep(0.75, 1.0, v)), 0.015), true)
	for i in 9:
		var a := m.rng.randf() * TAU
		m.ball(Vector3(c.x + cos(a) * half.x * 0.98, top - m.rng.randf_range(0.35, 1.1), c.y + sin(a) * half.y * 0.98), m.rng.randf_range(0.07, 0.15), m.vary(Color("e6dfcc")), 7, 5, 0.1)
	var node := home._look.put(m, home)
	Look.lighten_shadow(node)
	return node


## Half a square deep each, the ones next to the garden first.
func _lay_planks(id: String, rows: int) -> MeshInstance3D:
	var b := Home._bounds(id)
	var m := MeshKit.new(hash(id) % 50 + 1)
	for i in rows:
		var z: float = b.end.y - 0.35 - i * (b.size.y - 0.5) / (Content.TERRACE_RECTS[id].size.y * 2)
		m.box(Vector3(b.get_center().x + m.rng.randf_range(-0.06, 0.06), home.height_of(id) + 0.02, z), Vector3(b.size.x - 0.9, 0.07, 0.42), m.vary(Color("b98f62"), 0.05))
	return home._look.put(m, _ledge.node)


## Old shell crust over a terrace that has not opened yet.
func _show_crust(id: String) -> void:
	var b := Home._bounds(id)
	var c := b.get_center()
	var top := home.height_of(id)
	var m := MeshKit.new(hash(id) % 50)
	m.stuff = "crab_shell"
	m.surf(26, 12, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := sin(v * PI * 0.5)
		var bump := 0.18 * sin(a * 5.0 + v * 6.0) + 0.12 * sin(a * 9.0 - v * 9.0)
		return Vector3(c.x + cos(a) * r * (b.size.x * 0.5 + 0.2), top - 2.4 + cos(v * PI * 0.5) * 2.7 + bump * r, minf(c.y + sin(a) * r * (b.size.y * 0.5 + 0.2), b.end.y - 0.02 - 0.05 * bump)),  # Not over the garden in front.
		func(u: float, v: float, p: Vector3) -> Color:
			var band := 0.5 + 0.5 * sin(v * 22.0 + sin(u * TAU * 3.0))
			return m.vary(Color("e3cba9").lerp(Color("bd7f68"), smoothstep(0.5, 0.9, band) * 0.7).lerp(Color("7f9f86"), 0.4 * smoothstep(0.2, 0.9, sin(p.x * 2.0) * sin(p.z * 3.0))), 0.02), true)
	for i in 26:
		var a := m.rng.randf() * TAU
		var r := sqrt(m.rng.randf()) * 0.85
		var p := Vector3(c.x + cos(a) * r * b.size.x * 0.5, top - 2.45 + sqrt(1.0 - r * r) * 2.7, minf(c.y + sin(a) * r * b.size.y * 0.5, b.end.y - 0.2))
		m.ball(p, m.rng.randf_range(0.09, 0.22), m.vary(Color("e6dfcc")), 7, 5, 0.1)
	home._crusts[id] = home._look.put(m, home)
	Look.lighten_shadow(home._crusts[id])


## Grass comes up through the crust that is next to go: the looser, the more of it. So anyone can see that there is garden
## under there, and that it wants out.
func _show_sprouts() -> void:
	var id := OldCrust.next(home.sim)
	if not home._crusts.has(id):
		return
	var got := OldCrust.parts(home.sim, id) if home.sim.state.has("events") else [0, 1]  # A friend's home doesn't say where they have been.
	var count := roundi(6.0 + 22.0 * got[0] / maxf(1.0, got[1]))
	if home._sprouts.get("id") == id and home._sprouts.count == count:
		return
	if is_instance_valid(home._sprouts.get("node")):
		home._sprouts.node.queue_free()
	var b := Home._bounds(id)
	var c := b.get_center()
	var m := MeshKit.new(hash(id) % 50 + 3)
	for i in count:
		var a := lerpf(0.12, 0.88, fposmod(i * 0.618, 1.0)) * PI  # On the side towards the garden.
		var v := lerpf(0.10, 0.62, fposmod(i * 0.414 + 0.2, 1.0))
		var r := sin(v * PI * 0.5)
		var bump := 0.18 * sin(a * 5.0 + v * 6.0) + 0.12 * sin(a * 9.0 - v * 9.0)
		var p := Vector3(c.x + cos(a) * r * (b.size.x * 0.5 + 0.2), home.height_of(id) - 2.4 + cos(v * PI * 0.5) * 2.7 + bump * r - 0.03, minf(c.y + sin(a) * r * (b.size.y * 0.5 + 0.2), b.end.y - 0.02 - 0.05 * bump))
		m.ball(p, Vector3(0.15, 0.035, 0.12), Color("6a4a3c"), 7, 4, 0.1)
		m.tuft(p, 5, m.rng.randf_range(0.16, 0.30), Color("6b9450"), m.vary(Color("bfd484")), 0.04)
		if i % 6 == 5:
			m.daisy(p + Vector3(0.03, 0.22, 0.02), 0.07, Color("fbf6e6"), Color("f6d36b"), 7)
	home._sprouts = {"id": id, "count": count, "node": home._look.put(m, home._crusts[id], Vector3.ZERO, false)}


## The crust a ray meets, or "".
func crust_under(origin: Vector3, direction: Vector3) -> String:
	for id: String in home._crusts:
		var skin: Array[MeshInstance3D] = [home._crusts[id]]
		if Ashore.along(skin, origin, direction) < INF:
			return id
	return ""


## It gives a little, and settles again.
func rattle(id: String) -> void:
	if id in Grown.GROUND:  # That is firm.
		return
	var crust: MeshInstance3D = home._crusts[id]
	var t := crust.create_tween()
	for i in 6:
		t.tween_property(crust, "position", Vector3(0.05 * (1 if i % 2 else -1), 0.03, 0) * (1.0 - i / 6.0), 0.06)
	t.tween_property(crust, "position", Vector3.ZERO, 0.08)


## The crust falls away and there is a terrace under it.
func open_terrace(id: String) -> void:
	if id in Grown.GROUND:
		_come_up(id)
		return
	_show_terrace(id)
	if home._crusts.has(id):
		var crust: MeshInstance3D = home._crusts[id]
		home._crusts.erase(id)
		_show_sprouts()
		var tween := home.create_tween()
		for i in 8:
			tween.tween_property(crust, "position:x", 0.06 * (1 if i % 2 else -1), 0.07)
		tween.tween_property(crust, "position:y", -5.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(crust, "scale", Vector3(1.05, 0.9, 1.05), 1.6)
		tween.tween_callback(crust.queue_free)


## Earth and grass come up through what has been laid on a ledge, while that goes under.
func _come_up(id: String) -> void:
	_comes[id] = true
	_show_terrace(id)
	var under: MeshInstance3D = home._crusts.get(id)
	home._crusts.erase(id)
	_ledge = {}
	var parts: Array = [home._grounds[id], _fringes[id][0], home._tufts[id][0]]
	var tween := home.create_tween().set_parallel()
	for part: Node3D in parts:
		part.position.y = -RISES
		tween.tween_property(part, "position:y", 0.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if under:
		tween.tween_property(under, "position:y", -LOW, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.chain().tween_callback(func() -> void:
		if under:
			under.queue_free()
		_comes.erase(id)
		_lay(id))


## Frost along the edges, while an iceberg is near.
func show_frost(on: bool) -> void:
	if on == (_frost != null):
		return
	if not on:
		_frost.queue_free()
		_frost = null
		return
	var m := MeshKit.new(31)
	for id: String in home._grounds:
		var c := Home._bounds(id).get_center()
		IceModels.frost(m, func(a: float, part: float) -> Vector2: return c + Home._edge(a, id) * part, home.height_of(id),
				func(on: Vector2) -> bool: return not Land.at(home.sim, Vector2i(floori(on.x + 3.3), floori(on.y + 6.0 - Home.FRONT))).is_empty())
	_frost = home._look.put(m, home, Vector3.ZERO, false)


func _build_ladder() -> void:
	var m := MeshKit.new(12)
	for z: float in [-0.34, 0.34]:
		m.stick(Home.LADDER + Vector3(z, -0.3, 0.42), Home.LADDER + Vector3(z, 0.85, 0.46), 0.05, Color("8a6a52"))
		m.tube([Home.LADDER + Vector3(z, 0.7, 0.46), Home.LADDER + Vector3(z, 0.1, 0.80), Home.LADDER + Vector3(z, -2.0, 0.85), Home.LADDER + Vector3(z, -6.0, 0.9)], [0.03, 0.03, 0.03, 0.03], Color("e2cfa4"), 5, 10)
	for i in 12:
		m.box(Home.LADDER + Vector3(0, -0.15 - i * 0.45, 0.84), Vector3(0.72, 0.06, 0.08), Color("a98a66"))
	m.tube([Home.LADDER + Vector3(-0.34, 0.62, 0.45), Home.LADDER + Vector3(0, 0.50, 0.47), Home.LADDER + Vector3(0.34, 0.62, 0.45)], [0.02, 0.02, 0.02], Color("d9694a"), 5, 6)
	home._look.put(m, home)


## Pegs and string round every square where the boards in the hand could go, or nothing.
func stake_out(tiles: Array) -> void:
	if is_instance_valid(home._stakes):
		home._stakes.queue_free()
	home._stakes = null
	if tiles.is_empty():
		return
	var m := MeshKit.new(5)
	for tile: Vector2i in tiles:
		var middle := home.tile_middle(tile)
		var corners := [Vector3(-0.42, 0, -0.42), Vector3(0.42, 0, -0.42), Vector3(0.42, 0, 0.42), Vector3(-0.42, 0, 0.42)]
		for i in 4:
			var p: Vector3 = middle + corners[i]
			var q: Vector3 = middle + corners[(i + 1) % 4]
			m.stick(p - Vector3(0, 0.10, 0), p + Vector3(0, 0.16, 0), 0.028, Color("d8cbb0"), 6)
			m.tube([p + Vector3(0, 0.12, 0), (p + q) * 0.5 + Vector3(0, 0.09, 0), q + Vector3(0, 0.12, 0)], [0.014, 0.014, 0.014], Color("f4ede0"), 4, 4)
	home._stakes = home._look.put(m, home, Vector3.ZERO, false)


## One string round each of these pieces of ground.
func rope_off(levels: Array) -> void:
	stake_out([])
	if levels.is_empty():
		return
	var m := MeshKit.new(6)
	for level: String in levels:
		var b := Home._bounds(level).grow(-0.12)
		var high := home.height_of(level)
		var corners := [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]
		for i in 4:
			var p := Vector3(corners[i].x, high, corners[i].y)
			var q := Vector3(corners[(i + 1) % 4].x, high, corners[(i + 1) % 4].y)
			var n := ceili(p.distance_to(q) / 2.2)
			for k in n:
				var a := p.lerp(q, float(k) / n)
				var c := p.lerp(q, float(k + 1) / n)
				m.stick(a - Vector3(0, 0.10, 0), a + Vector3(0, 0.32, 0), 0.04, Color("d8cbb0"), 6)
				m.tube([a + Vector3(0, 0.28, 0), (a + c) * 0.5 + Vector3(0, 0.18, 0), c + Vector3(0, 0.28, 0)], [0.022, 0.022, 0.022], Color("f4ede0"), 4, 5)
	home._stakes = home._look.put(m, home, Vector3.ZERO, false)


# --- The larger shell (core/shell.gd) -----------------------------------------------------------------------------------


static func piece_of(id: String) -> String:
	return "shell_two_" + id.trim_prefix("terrace_")


## Everything that is drawn for one shell goes, and the ground there is on the other comes. What stands on it stays.
func _on_another() -> void:
	var old: Array = home._grounds.values() + _fringes.values().map(func(f: Array) -> Node: return f[0]) + home._tufts.values().map(func(t: Array) -> Node: return t[0]) \
			+ _pieces.values() + home._crusts.values() + _buds.values() + [home._sprouts.get("node"), _ledge.get("node")]
	for node: Variant in old:
		if is_instance_valid(node):
			node.queue_free()
	for kept: Dictionary in [home._grounds, _fringes, home._tufts, _pieces, home._crusts, _buds, home._sprouts, _ledge, _comes]:
		kept.clear()
	for id: String in home.sim.content.terraces:
		if id in home.sim.state.home.terraces:
			_show_terrace(id)


## Every piece of ground lies as high as it does now, in the colours the shell has now.
func reshape() -> void:
	if _nth != 0 and _nth != Shell.nth(home.sim.state):
		_on_another()
	_nth = Shell.nth(home.sim.state)
	for id: String in home._grounds:
		for part: Node3D in [home._grounds[id], _fringes[id][0], home._tufts[id][0]]:
			part.position = _lies(id)
		if _pieces.has(id):
			_pieces[id].position.y = home.height_of(id)
			_pieces[id].mesh = ShellLook.painted(piece_of(id), Shell.paint(home.sim.state))
			Look.shade_of(_pieces[id]).mesh = Look.shade_mesh(_pieces[id].mesh)
	show_ways()
	for id: String in home._grounds:
		_lay(id)
	if _frost != null:
		show_frost(false)
		show_frost(true)


## Steps wherever there is something to climb.
func show_ways() -> void:
	for id: String in home._grounds:  # What was drawn as one is drawn piece by piece again before one of them goes.
		_lay(id)
	for id: String in _ways:
		_ways[id].queue_free()
	_ways.clear()
	if not Shell.is_second(home.sim.state):
		return
	var kits := {}
	for way: Array in Shell.WAYS:
		var ends := way.map(home.tile_middle)
		if way.any(func(t: Vector2i) -> bool: return home.sim.terrace_of(t) == "") or home.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.has("tile") and home.sim.content.layer_of(i.id) == Content.SOLID and way[0] in home.sim.cells(i.id, Sim.tile_of(i), int(i.turn))) or absf(ends[0].y - ends[1].y) <= Walker.HOP:
			continue
		if ends[0].y > ends[1].y:
			ends.reverse()
			way = [way[1], way[0]]
		var id := home.sim.terrace_of(way[1])
		if not kits.has(id):
			kits[id] = MeshKit.new(3)
		ShellLook.draw_steps(kits[id], ends[0], ends[1])
	for id: String in kits:
		_ways[id] = home._look.put(kits[id], home)
