class_name HouseView
extends Node3D
## Draws the rooms in core/house.gd: walls, doors, windows, porch posts and roofs. While it is closed, everything
## under one roof is one mesh, with a plain one for its shadow, because a phone slows down with the number of things drawn.
## A floor above is another such mesh. Open, it is a mesh for each of its four sides, so that the near sides can go. Each leaves a low wall behind.

const STOREY := 2.3
const RAIL := 0.62  ## How high the rail of a balcony is.
const LOW := 0.30
const EAVES := 0.32  ## How far a roof goes past its walls.
const STEEP := 0.86
const HIGHEST := 1.4  ## No roof is higher than this from its eaves, however wide it is.
const COURSE := 0.24
const WALL := {"timber": ["boards", "e9dcc0", "7f5a42", "e0663f"], "stone": ["stone", "bdb4a4", "6f5a4c", "2f7f8f"], "lime": ["plaster", "e58a68", "f2e4c6", "2f7f8f"], "reed": ["wicker", "cdbb93", "7a6a4a", "4f8f97"],
	"shells": ["plaster", "f4d9c8", "fff4e4", "3f8790"], "clay": ["brick", "c8694a", "f2e4c6", "3f7f86"], "glass": ["ice", "8fd0c8", "f4ecd8", "e58a68"],
	"glazed_nagashi": ["glazed_brick", "efe3c6", "7a5636", "2f7f8f"], "glazed_longquan": ["glazed_brick", "93bba5", "f2e4c6", "a0705a"], "glazed_jun": ["glazed_brick", "9db9d3", "6f5a4c", "6b8fbd"],
	"glazed_kashan": ["glazed_brick", "2fb5b3", "f2e4c6", "0d818e"], "glazed_hares_fur": ["glazed_brick", "4b3734", "d9b483", "8a5427"]}  ## What it is made of, its colour, that of its posts and that of its door.
const FRIEZE := {"glazed_nagashi": ["poured", "f3e8cf"], "glazed_longquan": ["carved_petals", "7fae98"], "glazed_jun": ["copper_splash", "a9c4dc"], "glazed_kashan": ["water_weed", "4cc4be"], "glazed_hares_fur": ["hares_fur", "3d2d29"]}  ## The tiles under the eaves of a glazed wall: the pattern its ware has on a pot, and their colour.
const TILE := 0.25  ## How large those are.
const ROOF := {"shingle": ["boards", ["8fa9a6", "7b9794", "a3b9b4"]], "tile": ["tiles", ["cf5a3a", "b9482f", "dd7a4c"]], "thatch": ["thatch", ["d9b66a", "c9a357", "e2c581"]], "shell": ["tiles", ["e9b39a", "d98a78", "f3dcc4"]], "turf": ["moss", ["6f9a52", "5f8a4c", "83ab5c"]],
	"copper": ["brass", ["6fb5a4", "5f9f92", "8cc8b4"]], "glass": ["ice", ["9ad6cf", "b9e3c6", "e9f3e4"]]}
const PANES := ["8fd0c8", "a9dcc0", "dff0e6", "7fbcd0", "8fcbb0"]  ## Sea glass.
const FAR := 0.12  ## How far off the plain copy of a closed house says it is, in metres.
const TRIM := Color("fffaf0")
const FLOOR: Array[Color] = [Color("cda06a"), Color("c4965f"), Color("d3a873"), Color("c99c66"), Color("bf9059")]

enum { WHOLE, INSIDE, PLAN, WALLS, HIDDEN }  ## How a floor is shown: closed; open towards the eye; the same for all, for drawing; with every wall but no roof; and not at all.

var look: Look
static var _kept := {}  ## Tiles with a floor above, while the roofs beside them are made.
static var _with_ends := false  ## While a plain roof is made that is to be seen, and not only to throw a shadow.
var how := WHOLE  ## For all of them at once. A house with somebody in it is open anyway.
var high := false  ## Whether it is the floor above that is looked into, wherever there is one.
var under := false  ## Whether whoever is in one sees what is over their head (look/models/overhead.gd). For a view from close by (play/inside_view.gd).
var _groups := {}  ## Every floor of every house, by what it is made of as text: {node, tiles, up, top, middle, shade, posts, full, low, roof, shown, was}. `roof` is what is there only while it is closed.


## Draws again whatever has changed.
func refresh(sim: Sim, with: Look) -> void:
	look = with
	var plan := House.plan(sim)
	var now := {}
	for tiles: Array in plan.roofs + House._joined(sim, House.floors(sim).keys()):
		var about := [Shell.top(sim.state, sim.terrace_of(tiles[0]))]
		for t: Vector2i in tiles:
			about.append([t, plan.tiles[t].wall, plan.tiles[t].roof, plan.stairs.has(t), House.is_bare(sim, t), House.is_bed(sim, t), not House.is_up(t) and plan.tiles.has(House.up(t))])
			for side in 4:
				var line: Array = plan.sides.get(Rims.line(t, side), [])
				if not line.is_empty() and line[0] == t:
					about.append([side, line[2]])
		now[str(about)] = tiles
	for key: String in _groups.keys():
		if not now.has(key):
			_groups[key].node.queue_free()
			_groups.erase(key)
	for key: String in now:
		if not _groups.has(key):
			_groups[key] = _build(sim, now[key], plan)


## A little spring for the houses these tiles are part of.
func pop(tiles: Array) -> void:
	for g: Dictionary in _groups.values():
		if tiles.any(func(t: Vector2i) -> bool: return t in g.tiles):
			var node: Node3D = g.node
			node.scale = Vector3(1, 0.86, 1)
			node.position.y = g.top * 0.14
			var tween := node.create_tween().set_parallel().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(node, "scale", Vector3.ONE, 0.7)
			tween.tween_property(node, "position:y", 0.0, 0.7)


## Call every frame, with the tile somebody is on and where the eye is in the home's own space. Returns the floors above
## that have come into the picture or gone out of it, as [tiles, whether they show].
func step(on: Vector2i, eye: Vector3) -> Array:
	var changed := []
	for g: Dictionary in _groups.values():
		var shown: int = _shown(g, on)
		g.shown = shown
		if g.up and g.was != (shown != HIDDEN):
			g.was = shown != HIDDEN
			changed.append([g.tiles, g.was])
		for part: String in ["roof", "shade"]:
			g[part].visible = shown == WHOLE
		g.posts.visible = shown not in [WHOLE, HIDDEN]
		var close := under and shown == INSIDE
		_cover(g, close, eye, Home.at(on, ""))
		for side in 4:
			var out := Vector3(Rims.SIDES[side].x, 0, Rims.SIDES[side].y)
			var away: float = out.dot((eye - g.middle).normalized())
			var cut: bool = shown in [INSIDE, PLAN] and away > (-0.08 if g.low[side].visible else 0.0)
			if close:  # So near, the eye may be in the room itself. Only what is between it and them goes.
				var they := out.dot(Home.at(on, "")) - 0.5
				var it := out.dot(eye) + (-0.12 if g.full[side].visible else 0.12)
				cut = g.lines[side].any(func(at: float) -> bool: return at > they and at < it) or _crosses(g.walls[side], out, eye, Home.at(on, ""), 0.55 if g.full[side].visible else 0.75)
			if close:
				Melt.turn(g.full[side], not cut, look)
			else:
				g.full[side].visible = not cut and shown not in [WHOLE, HIDDEN]
			g.low[side].visible = cut and not close
	return changed


## Whether one of these walls, each a square long, stands between the eye and them where a house has a corner that goes in.
static func _crosses(walls: Array, out: Vector3, eye: Vector3, they: Vector3, half: float) -> bool:
	for middle: Vector3 in walls:
		var from := out.dot(eye - middle)
		var to := out.dot(they - middle)
		if from * to < 0.0:
			var at := eye.lerp(they, from / (from - to)) - middle
			if absf(out.x * at.z - out.z * at.x) < half:
				return true
	return false


## Draws what is over this floor the first time somebody looks at it from below, and leaves out the parts the eye is behind.
func _cover(g: Dictionary, on: bool, eye: Vector3, who: Vector3) -> void:
	if on and g.cover == null:
		g.cover = []
		for part: Dictionary in Overhead.make(g.cells, g.covers, STOREY, 5) + Overhead.around(g.cells, STOREY, FLOOR, 5):
			part.node = look.put_mesh(part.mesh, g.node, Vector3.ZERO, false)
			part.node.visible = false
			g.cover.append(part)
	for part: Dictionary in g.cover if g.cover != null else []:
		if on:
			Overhead.near_to(part, eye)
			Melt.turn(part.node, Overhead.shows(part, eye, who), look)
		else:
			part.node.visible = false


## The squares of a floor and the roofs over them, for look/models/overhead.gd.
func _look_up(sim: Sim, g: Dictionary, plan: Dictionary) -> void:
	var covered := []
	var made := {}
	g.cells = []
	g.covers = []
	for t: Vector2i in g.tiles:
		var about: Dictionary = plan.tiles[t]
		var kind: String = "" if g.flat.has(t) else "floor" if g.over.has(t) else about.roof
		var of: Array = WALL[about.wall if about.wall != "" else "timber"]
		g.cells.append({"at": Home.at(t, sim.terrace_of(t)), "tile": House.down(t), "kind": kind, "wall": [of[0], of[1]], "glass": about.wall == "glass", "stairs": g.over.has(t) and plan.stairs.has(t)})
		if kind not in ["", "floor"]:
			covered.append(House.down(t))
			made[House.down(t)] = about
	for each: Array in _spans(covered, made):
		var r: Rect2i = each[0]
		var c := Overhead.Lid.new()
		c.at = Vector2(r.position.x + r.size.x * 0.5 - 3.3, r.position.y + r.size.y * 0.5 - 6.0 + Home.FRONT)
		c.size = Vector2(r.size)
		c.along = each[1]
		c.more = each[2]
		c.round_ = each[3]
		c.half = (r.size.y if c.along else r.size.x) * 0.5 + EAVES
		c.high = minf(c.half * STEEP, HIGHEST) if not c.round_ else (minf(r.size.x, r.size.y) * 0.5 + 0.30 if r.size.x == r.size.y else 1.05) * 2.3
		g.covers.append(c)


## The sides of the house this tile is in that the eye is past: [[a way out, how far along it the last wall is]].
func past(on: Vector2i, eye: Vector3) -> Array:
	var out := []
	for g: Dictionary in _groups.values():
		if on in g.tiles:
			for side in 4:
				var way := Vector3(Rims.SIDES[side].x, 0, Rims.SIDES[side].y)
				var last := -INF
				for t: Vector2i in g.house:
					last = maxf(last, way.dot(Home.at(t, "")) + 0.5)
				if way.dot(eye) > last + 0.12:
					out.append([way, last])
	return out


## Every square of the house this tile is in, on both floors.
func house_of(on: Vector2i) -> Array:
	var out := []
	for g: Dictionary in _groups.values():
		if on in g.tiles:
			for t: Vector2i in g.house:
				out.append_array([House.down(t), House.up(House.down(t))])
	return out


## Whether two tiles are on one floor of the same house.
func is_together(a: Vector2i, b: Vector2i) -> bool:
	return _groups.values().any(func(g: Dictionary) -> bool: return a in g.tiles and b in g.tiles)


## Whether there is a floor above some of this one, so that what is overhead hangs low.
func is_low(on: Vector2i) -> bool:
	for g: Dictionary in _groups.values():
		if on in g.tiles:
			return not g.over.is_empty()
	return false


## Whether there is only sky over this tile: a balcony.
func is_open(on: Vector2i) -> bool:
	for g: Dictionary in _groups.values():
		if on in g.tiles:
			return g.flat.has(on)
	return false


func _shown(g: Dictionary, on: Vector2i) -> int:
	var mode := how
	if how == WHOLE:
		if not g.house.has(House.down(on)):
			return WHOLE
		mode = INSIDE
	if g.up:
		return mode if high else HIDDEN
	if not high:
		return mode
	return WHOLE if mode == INSIDE else WALLS  # Something to stand the floor above on.


## Whether the wall on this side of a tile is in the picture, for whoever looks in.
func wall_shows(tile: Vector2i, side: int) -> bool:
	for g: Dictionary in _groups.values():
		if tile in g.tiles:
			return g.full[side].visible
	return true


## Whether this tile of a floor above is in the picture.
func shows(tile: Vector2i) -> bool:
	for g: Dictionary in _groups.values():
		if tile in g.tiles:
			return g.shown != HIDDEN
	return false


## Where a ray meets a house that is closed: [how far, tile], or [INF].
func hit(origin: Vector3, ray: Vector3) -> Array:
	var best := [INF]
	for g: Dictionary in _groups.values():
		if g.shown != WHOLE:
			continue
		for t: Vector2i in g.tiles:
			if g.flat.has(t):  # A balcony is only its floor.
				continue
			var middle := Home.at(t)
			var box := AABB(Vector3(middle.x - 0.5, g.top, middle.z - 0.5), Vector3(1, STOREY + (-0.02 if g.over.has(t) else 0.45), 1))
			var at: Variant = box.intersects_ray(origin, ray)
			if at != null and origin.distance_to(at) < best[0]:
				best = [origin.distance_to(at), t]
	return best


## The floors of houses that `meets` says are in the way of a closer view of something at `at`, in the home's own space. Not the
## house that is in: its near walls are gone already.
func in_the_way(at: Vector3, meets: Callable) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var gone := {}
	for g: Dictionary in _groups.values():
		var here := false
		var met := false
		for t: Vector2i in g.tiles:
			var middle := Home.at(t)
			here = here or absf(at.x - middle.x) <= 0.5 and absf(at.z - middle.z) <= 0.5
			met = met or meets.call(AABB(Vector3(middle.x - 0.5, g.top, middle.z - 0.5), Vector3(1, ClearWay.HIGH, 1)).grow(ClearWay.EAVES))
		if met and not here and g.shown == WHOLE:
			out.append(g.node)
			for t: Vector2i in g.tiles:
				gone[House.down(t)] = true
	for g: Dictionary in _groups.values():  # No storey is left in the air.
		if g.up and g.node not in out and g.tiles.any(func(t: Vector2i) -> bool: return gone.has(House.down(t))):
			out.append(g.node)
	return out


## The tiles of the floor this one is on, if that is closed.
func shut_round(tile: Vector2i) -> Array:
	for g: Dictionary in _groups.values():
		if g.shown == WHOLE and tile in g.tiles:
			return g.tiles
	return []


## Where somebody is on the stairs, from the middle of their foot, `k` of the way up.
static func on_stairs(k: float) -> Vector3:
	var a := 0.6 + k * TAU
	return Vector3(cos(a), 0, sin(a)) * 0.27 * minf(1.0, 8.0 * minf(k, 1.0 - k)) + Vector3(0, STOREY * k, 0)


static func _on(sim: Sim, tile: Vector2i) -> Vector3:
	return Home.at(tile, Shell.top(sim.state, sim.terrace_of(tile)))


## One piece of it for the tray: "wall_...", "roof_..." or "side_...".
static func sample(what: String) -> ArrayMesh:
	var m := MeshKit.new(3)
	var kind := what.substr(what.find("_") + 1)
	var front := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.5))
	if what == "roof_shell":
		_spire(m, Rect2i(0, 0, 1, 1), Vector3.ZERO)
	elif what == House.BALCONY:
		_floor(m, [Vector2i.ZERO], {}, func(_t: Vector2i) -> Vector3: return Vector3(0, 0.5, 0))
	elif what == "stairs":
		_stairs(m, Vector3.ZERO)
	elif what.begins_with("roof_"):
		_gable(m, Rect2i(0, 0, 1, 1), true, [0.0, 0.0], {Vector2i.ZERO: {"wall": "timber", "roof": kind}}, 0.0, Vector3.ZERO)
	else:
		_wall(m, front, kind if what.begins_with("wall_") else "timber", kind if what.begins_with("side_") else "wall", true, 1)
	return m.mesh()


# --- Building -------------------------------------------------------------------------------------------------------


func _build(sim: Sim, tiles: Array, plan: Dictionary) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var top := Shell.top(sim.state, sim.terrace_of(tiles[0]))
	var above: bool = House.is_up(tiles[0])
	var g := {"node": node, "tiles": tiles, "up": above, "top": top, "full": [], "low": [], "shown": WHOLE, "was": null, "over": {}, "flat": {}, "house": {}, "cover": null, "lines": [[], [], [], []], "walls": [[], [], [], []]}
	for t: Vector2i in House.under_with(sim, House.down(tiles[0])):
		g.house[t] = true
	for t: Vector2i in tiles:
		if above and plan.tiles[t].wall == "":
			g.flat[t] = true
		elif not above and plan.tiles.has(House.up(t)):
			g.over[t] = true
	var middle := Vector3.ZERO
	for t: Vector2i in tiles:
		middle += _on(sim, t) / tiles.size()
	g.middle = middle
	_look_up(sim, g, plan)
	var kits: Array[MeshKit] = []
	var shade := MeshKit.new(1)
	var far := MeshKit.new(1)
	for side in 4:
		var full := MeshKit.new(side + 1)
		var low := MeshKit.new(side + 1)
		for t: Vector2i in tiles:
			var line: Array = plan.sides.get(Rims.line(t, side), [])
			if line.is_empty() or line[0] != t or line[1] != side:
				continue
			var next: Array = plan.sides.get(Rims.line(t + Rims.SIDES[(side + 1) % 4], side), [])
			var xf := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), _on(sim, t))
			var ends: bool = next.is_empty() or next[1] != side
			g.lines[side].append((xf * Vector3(0, 0, -0.5)).dot(Vector3(Rims.SIDES[side].x, 0, Rims.SIDES[side].y)))
			g.walls[side].append(xf * Vector3(0, 0, -0.5))
			_wall(full, xf, plan.tiles[t].wall, line[2], ends, hash(t))
			_low(low, xf, plan.tiles[t].wall, line[2], ends)
			_plain(far, xf, plan.tiles[t].wall, line[2], ends)
			if line[2] in ["wall", "window"]:
				shade.box(xf * Vector3(0, STOREY * 0.5, -0.5), Vector3(1, STOREY, 0.1), TRIM, xf.basis.get_euler(), 0.0)
		kits.append(full)
		g.full.append(look.put(full, node))
		g.low.append(look.put(low, node))
		g.low[-1].visible = false
	var posts := MeshKit.new(9)
	if above:
		_floor(posts, tiles, plan, func(t: Vector2i) -> Vector3: return _on(sim, t))
	else:
		_posts(posts, sim, tiles, plan)
		_boards(posts, sim, tiles)
		for t: Vector2i in tiles:
			if plan.stairs.has(t):
				_stairs(posts, _on(sim, t))
	kits.append(posts)
	g.posts = look.put(posts, node)
	var roof := MeshKit.new(5)
	var covered := tiles.filter(func(t: Vector2i) -> bool: return not g.over.has(t) and not g.flat.has(t)).map(House.down)
	var made := {}
	for t: Vector2i in tiles:
		made[House.down(t)] = plan.tiles[t]
	_kept = g.over
	_roofs(roof, covered, made, top + STOREY)
	kits.append(roof)
	far = _together([far, posts])
	_with_ends = true
	_roofs(far, covered, made, top + STOREY, true)
	_with_ends = false
	var whole := _together(kits)
	var full := whole.indices.size()
	if far.indices.size() < full * 0.8:  # A balcony is plain enough as it is.
		whole = _together([whole, far])
		whole.copies = {FAR: whole.indices.slice(full)}
		whole.indices.resize(full)
	g.roof = look.put(whole, node, Vector3.ZERO, false)
	_roofs(shade, covered, made, top + STOREY, true)
	_kept = {}
	if above:
		for t: Vector2i in tiles:
			shade.box(_on(sim, t) - Vector3(0, 0.08, 0), Vector3(1, 0.1, 1), TRIM, Vector3.ZERO, 0.0)
	g.shade = look.put(shade, node)
	g.shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return g


static func _together(kits: Array[MeshKit]) -> MeshKit:
	var out := MeshKit.new(1)
	for m in kits:
		var base := out.points.size()
		out.points.append_array(m.points)
		out.normals.append_array(m.normals)
		out.colors.append_array(m.colors)
		out.extras.append_array(m.extras)
		out.uvs.append_array(m.uvs)
		out.stuffs.append_array(m.stuffs)
		out.anchors.append_array(m.anchors)
		for i in m.indices:
			out.indices.append(base + i)
	return out


## One tile's length of wall along its far side, seen from inside: from x -0.5 to 0.5 at z -0.5.
static func _wall(m: MeshKit, xf: Transform3D, of: String, kind: String, ends: bool, seed_value: int) -> void:
	var about: Array = WALL[of]
	var tone := Color(about[1])
	var frame := Color(about[2])
	var tall := STOREY - 0.04
	var turn := xf.basis.get_euler()
	m.rng.seed = seed_value
	var box := func(at: Vector3, size: Vector3, color: Color, wobble := 0.0) -> void:
		m.box(xf * (at + Vector3(0, 0, -0.5)), size, color, turn, wobble)
	var block := func(x: float, y: float, wide: float, high: float) -> void:
		m.stuff = about[0]
		match of:
			"timber":
				var n := maxi(1, roundi(high / 0.28))
				for i in n:
					box.call(Vector3(x, y - high * 0.5 + (i + 0.5) * high / n, 0), Vector3(wide, high / n * 0.985, 0.095 + 0.016 * (i % 2)), m.vary(tone, 0.035))
			"stone":
				var n := maxi(1, roundi(high / 0.32))
				for i in n:
					var k := maxi(1, roundi(wide / 0.42))
					for j in k:
						box.call(Vector3(x - wide * 0.5 + (j + 0.5) * wide / k, y - high * 0.5 + (i + 0.5) * high / n, 0), Vector3(wide / k * 0.97, high / n * 0.97, 0.16), m.vary(tone, 0.07), 0.012)
				box.call(Vector3(x, y, 0), Vector3(wide, high, 0.11), tone.darkened(0.3))
			"glass":
				var n := maxi(1, roundi(high / 0.42))
				var k := maxi(1, roundi(wide / 0.34))
				m.glow = 0.22
				for i in n:
					for j in k:
						var pick := absi(hash([seed_value, i, j, x, y]))
						box.call(Vector3(x - wide * 0.5 + (j + 0.5) * wide / k, y - high * 0.5 + (i + 0.5) * high / n, 0), Vector3(wide / k - 0.035, high / n - 0.035, 0.09), m.vary(Color(PANES[0 if pick % 3 == 0 else pick % 5]), 0.03))
				m.glow = 0.0
				m.stuff = "wood"
				box.call(Vector3(x, y, 0), Vector3(wide, high, 0.055), frame)
			"shells":
				box.call(Vector3(x, y, 0), Vector3(wide, high, 0.11), m.vary(tone, 0.015))
				for i in roundi(wide * high * 3.6):  # Pressed in on both sides, wherever they fell.
					var pick := hash([seed_value, i, x, y])
					var at := Vector3(x + wide * 0.8 * (posmod(pick, 97) / 96.0 - 0.5), y + high * 0.9 * (posmod(pick / 97, 61) / 60.0 - 0.5), 0.055 if i % 2 else -0.055)
					m.stuff = "spiral_shell"
					m.ball(xf * (at + Vector3(0, 0, -0.5)), (xf.basis * Vector3(0.105, 0.095, 0.04)).abs(), Color(["e8866a", "fffaf0", "c96f62", "f0b96a"][absi(pick) % 4]), 7, 3)
			_:
				box.call(Vector3(x, y, 0), Vector3(wide, high, 0.11), m.vary(tone, 0.015))
		m.stuff = "wood"
	if House.is_glazed(of) and kind != "open":
		var way := kind == "door" or kind in House.INTO
		_frieze(m, xf, of, tall - 0.10 - (0.05 if way else TILE * 0.5), 0.10 if way else TILE)
		if not way:
			m.stuff = about[0]
			box.call(Vector3(0, 0.07, 0), Vector3(1.0, 0.14, 0.14), tone.darkened(0.28))
			m.stuff = "wood"
	match kind:
		"wall":
			block.call(0.0, tall * 0.5, 1.0, tall)
			if of == "lime":
				HomeKit.plank(m, xf * Vector3(-0.44, 0.10, -0.5), xf * Vector3(0.40, tall - 0.12, -0.5), 0.15, 0.09, frame, xf.basis * Vector3(1, 0, 0))
			elif of == "reed":
				for y: float in [0.72, 1.48]:
					box.call(Vector3(0, y, 0), Vector3(1.0, 0.07, 0.15), frame)
		"window":
			block.call(0.0, 0.42, 1.0, 0.84)
			block.call(0.0, tall - 0.23, 1.0, 0.46)
			block.call(-0.42, 1.32, 0.16, 0.96)
			block.call(0.42, 1.32, 0.16, 0.96)
			m.stuff = "smooth"
			m.glow = 0.55
			box.call(Vector3(0, 1.31, 0), Vector3(0.68, 0.94, 0.03), Color("ffd98a"))
			m.glow = -2.3  # Lamplight shows from outside, and from inside the sky.
			box.call(Vector3(0, 1.31, 0.02), Vector3(0.68, 0.94, 0.012), Color("a9d6ea"))
			m.glow = 0.0
			m.stuff = "wood"
			for q: Array in [[0.0, 1.31, 0.05, 0.94], [0.0, 1.36, 0.68, 0.05], [-0.35, 1.31, 0.07, 1.02], [0.35, 1.31, 0.07, 1.02], [0.0, 1.80, 0.80, 0.08]]:
				box.call(Vector3(q[0], q[1], 0), Vector3(q[2], q[3], 0.17), TRIM)
			box.call(Vector3(0, 0.82, -0.05), Vector3(0.84, 0.07, 0.26), TRIM)
			if seed_value % 3:
				box.call(Vector3(0, 0.93, -0.15), Vector3(0.66, 0.15, 0.15), frame)
				for i in 5:
					var at := xf * Vector3(-0.26 + 0.13 * i, 1.0, -0.66)
					m.tuft(at, 2, 0.16, Color("5f9450"), Color("a8c76a"), 0.05)
					m.daisy(at + Vector3(0, 0.12 + 0.03 * (i % 2), 0), 0.07, [Color("f0567a"), Color("f7b13c"), TRIM][i % 3], Color("f6d36b"), 5)
		"door":
			block.call(0.0, tall - 0.10, 1.0, 0.20)
			block.call(-0.46, tall * 0.5 - 0.1, 0.08, tall - 0.20)
			block.call(0.46, tall * 0.5 - 0.1, 0.08, tall - 0.20)
			for q: Array in [[-0.40, 1.0, 0.07, 2.0], [0.40, 1.0, 0.07, 2.0], [0.0, 2.02, 0.88, 0.09]]:
				box.call(Vector3(q[0], q[1], 0), Vector3(q[2], q[3], 0.19), TRIM)
			for i in 4:  # Standing open.
				box.call(Vector3(-0.37, 0.98, -0.12 - i * 0.155), Vector3(0.055, 1.9, 0.15), m.vary(Color(about[3]), 0.04), 0.003)
			m.ball(xf * Vector3(-0.32, 0.95, -1.03), 0.035, HomeKit.BRASS, 7, 5)
		"house", "front":  # Into a hut or a cottage, whose wall is a short step away. A front door is there already.
			block.call(0.0, tall - 0.10, 1.0, 0.20)
			block.call(-0.46, tall * 0.5 - 0.1, 0.08, tall - 0.20)
			block.call(0.46, tall * 0.5 - 0.1, 0.08, tall - 0.20)
			for q: Array in [[-0.40, 1.0, 0.07, 2.0], [0.40, 1.0, 0.07, 2.0], [0.0, 2.02, 0.88, 0.09]]:
				box.call(Vector3(q[0], q[1], 0), Vector3(q[2], q[3], 0.19), TRIM)
			_step_between(m, xf, tone)
			if kind == "house":
				for i in 5:
					box.call(Vector3(-0.29 + i * 0.145, 0.98, -0.03), Vector3(0.138, 1.96, 0.05), m.vary(Color("3f7f92"), 0.03), 0.003)
				for y: float in [0.42, 1.55]:
					box.call(Vector3(0, y, 0.0), Vector3(0.70, 0.10, 0.03), Color("3f7f92").darkened(0.18))
				m.ball(xf * Vector3(0.25, 0.95, -0.47), 0.04, HomeKit.BRASS, 8, 6)
	for x: float in [-0.5, 0.5] if ends else [-0.5]:
		box.call(Vector3(x, tall * 0.5, 0), Vector3(0.13, tall, 0.17), frame, 0.003)
	box.call(Vector3(0, tall - 0.03, 0), Vector3(1.06, 0.13, 0.17), frame)
	m.stuff = ""


## A row of tiles along the top of a glazed wall, on both its sides. The pattern goes whole on each tile.
static func _frieze(m: MeshKit, xf: Transform3D, of: String, y: float, high: float) -> void:
	var first := m.points.size()
	m.stuff = FRIEZE[of][0]
	m.box(xf * Vector3(0, y, -0.5), Vector3(1.0, high, 0.13), Color(FRIEZE[of][1]), xf.basis.get_euler(), 0.0)
	for k in range(first, m.points.size()):
		var at := xf.affine_inverse() * m.points[k]
		m.uvs[k] = Vector2(at.x / TILE, (y + high * 0.5 - at.y) / TILE)
	m.stuff = "wood"


## Floor, sides and lid of the short step from a room into the house it stands against.
static func _step_between(m: MeshKit, xf: Transform3D, tone: Color) -> void:
	var turn := xf.basis.get_euler()
	m.stuff = "wood"
	m.box(xf * Vector3(0, 0.0, -0.75), Vector3(0.86, 0.06, 0.42), FLOOR[1], turn, 0.0)
	for x: float in [-0.43, 0.43]:
		m.box(xf * Vector3(x, 0.86, -0.75), Vector3(0.07, 1.72, 0.40), tone, turn, 0.0)
	m.box(xf * Vector3(0, 1.74, -0.75), Vector3(0.96, 0.07, 0.42), TRIM, turn, 0.0)


## The same wall in as few pieces as still look like it from far off.
static func _plain(m: MeshKit, xf: Transform3D, of: String, kind: String, ends: bool) -> void:
	var about: Array = WALL[of]
	var turn := xf.basis.get_euler()
	var tall := STOREY - 0.04
	var box := func(at: Vector3, size: Vector3, color: Color) -> void:
		m.box(xf * (at + Vector3(0, 0, -0.5)), size, color, turn, 0.0)
	m.stuff = about[0]
	m.glow = 0.22 if of == "glass" else 0.0
	if kind == "door":
		box.call(Vector3(0, tall - 0.10, 0), Vector3(1.0, 0.20, 0.13), Color(about[1]))
		box.call(Vector3(-0.37, 0.98, -0.35), Vector3(0.055, 1.9, 0.62), Color(about[3]))
	elif kind in House.INTO:  # Against a house, where little of it is seen.
		box.call(Vector3(0, tall - 0.10, 0), Vector3(1.0, 0.20, 0.13), Color(about[1]))
		_step_between(m, xf, Color(about[1]))
	elif kind in ["wall", "window"]:
		box.call(Vector3(0, tall * 0.5, 0), Vector3(1.0, tall, 0.12), Color(about[1]))
		if House.is_glazed(of):
			_frieze(m, xf, of, tall - 0.10 - TILE * 0.5, TILE)
	if kind == "window":
		m.stuff = "wood"
		m.glow = 0.0
		box.call(Vector3(0, 1.31, 0), Vector3(0.80, 1.06, 0.15), TRIM)
		box.call(Vector3(0, 0.90, -0.15), Vector3(0.70, 0.18, 0.18), Color("7f9450"))
		m.stuff = "smooth"
		m.glow = 0.55
		for x: float in [-0.17, 0.17]:
			box.call(Vector3(x, 1.31, 0), Vector3(0.28, 0.90, 0.17), Color("ffd98a"))
	m.stuff = "wood"
	m.glow = 0.0
	for x: float in [-0.5, 0.5] if ends else [-0.5]:
		box.call(Vector3(x, tall * 0.5, 0), Vector3(0.13, tall, 0.17), Color(about[2]))
	box.call(Vector3(0, tall - 0.03, 0), Vector3(1.06, 0.13, 0.17), Color(about[2]))
	m.stuff = ""


## What is left of a wall that would be in the way.
static func _low(m: MeshKit, xf: Transform3D, of: String, kind: String, ends: bool) -> void:
	var about: Array = WALL[of]
	var turn := xf.basis.get_euler()
	if kind in ["wall", "window"]:
		m.stuff = about[0]
		m.box(xf * Vector3(0, LOW * 0.5, -0.5), Vector3(1.0, LOW, 0.12), Color(about[1]), turn, 0.0)
		m.stuff = "wood"
		m.box(xf * Vector3(0, LOW, -0.5), Vector3(1.04, 0.05, 0.17), Color(about[2]), turn, 0.0)
	m.stuff = "wood"
	for x: float in [-0.5, 0.5] if ends else [-0.5]:
		m.box(xf * Vector3(x, LOW * 0.6, -0.5), Vector3(0.13, LOW * 1.2, 0.17), Color(about[2]), turn, 0.0)
	m.stuff = ""


## A room comes with a floor. Any ground drawn there takes its place.
static func _boards(m: MeshKit, sim: Sim, tiles: Array) -> void:
	m.stuff = "wood"
	m.glow = -1.75  # Scrubbed, so that the sky doesn't shine in it.
	for t: Vector2i in tiles:
		if House.is_bare(sim, t):
			var at := Home.at(t, sim.terrace_of(t)) + Vector3(0, 0.012, 0)  # Between the boards it is dark, and not green.
			m.quad(at + Vector3(-0.5, 0, -0.5), at + Vector3(0.5, 0, -0.5), at + Vector3(0.5, 0, 0.5), at + Vector3(-0.5, 0, 0.5), FLOOR[0].darkened(0.6), at + Vector3.UP)
			for i in 4:
				m.box(_on(sim, t) + Vector3(0, -0.012, -0.375 + i * 0.25), Vector3(0.995, 0.06, 0.238), FLOOR[(i + t.y * 3 + t.x) % FLOOR.size()], Vector3.ZERO, 0.0)
		elif House.is_bed(sim, t):
			_bed(m, _on(sim, t), FLOOR[(t.y * 3 + t.x) % FLOOR.size()])
	m.glow = 0.0
	m.stuff = ""


## Earth in a frame let into the floor, round what grows there.
static func _bed(m: MeshKit, at: Vector3, tone: Color) -> void:
	m.stuff = "soil"
	m.box(at + Vector3(0, -0.012, 0), Vector3(0.80, 0.045, 0.80), Color("7a5540"), Vector3.ZERO, 0.0)
	m.stuff = "wood"
	for i in 4:
		var turn := Vector3(0, i * PI * 0.5, 0)
		var out := Basis.from_euler(turn)
		m.box(at + out * Vector3(-0.055, -0.012, -0.445), Vector3(0.885, 0.06, 0.105), tone, turn, 0.0)
		m.box(at + out * Vector3(0, 0.022, -0.385), Vector3(0.80, 0.035, 0.035), tone.darkened(0.3), turn, 0.0)


## Where a roof has no wall under its edge, posts hold it up.
func _posts(m: MeshKit, sim: Sim, tiles: Array, plan: Dictionary) -> void:
	var held := {}
	var bare := {}
	for t: Vector2i in tiles:
		var c := _on(sim, t)
		for side in 4:
			if t + Rims.SIDES[side] in tiles and not plan.sides.has(Rims.line(t, side)):
				continue
			var b := Basis(Vector3.UP, -side * PI * 0.5)
			for x: float in [-0.5, 0.5]:
				var at := c + b * Vector3(x, 0, -0.5)
				var key := Vector2i((Vector2(at.x, at.z) * 10.0).round())
				if plan.sides.has(Rims.line(t, side)):
					held[key] = true
				else:
					bare[key] = at + (c - at) * Vector3(0.14, 0, 0.14)
	m.stuff = "wood"
	for key: Vector2i in bare:
		if not held.has(key):
			m.tube([bare[key], bare[key] + Vector3(0, STOREY, 0)], [0.065, 0.055], Color("8a6a50"), 7, 1)
	for t: Vector2i in tiles:  # And a beam along the top.
		if plan.tiles[t].wall == "":
			for side in 4:
				if t + Rims.SIDES[side] not in tiles:
					m.box(_on(sim, t) + Basis(Vector3.UP, -side * PI * 0.5) * Vector3(0, STOREY - 0.07, -0.44), Vector3(1.02, 0.12, 0.10), Color("8a6a50"), Vector3(0, -side * PI * 0.5, 0), 0.0)
	m.stuff = ""


## The floor of a storey above, on its beams, with a rail wherever somebody could walk off it.
static func _floor(m: MeshKit, tiles: Array, plan: Dictionary, middle: Callable) -> void:
	var wood := Color("c79f70")
	var dark := Color("8a6a50")
	for t: Vector2i in tiles:
		var c: Vector3 = middle.call(t)
		m.stuff = "wood"
		if not plan.get("stairs", {}).has(t):
			for i in 5:
				m.box(c + Vector3(0, -0.035, -0.4 + i * 0.2), Vector3(0.995, 0.07, 0.19), m.vary(wood, 0.05), Vector3.ZERO, 0.004)
			for x: float in [-0.33, 0.33]:
				m.box(c + Vector3(x, -0.12, 0), Vector3(0.10, 0.11, 1.0), dark.darkened(0.1), Vector3.ZERO, 0.0)
		for side in 4:
			if t + Rims.SIDES[side] in tiles:
				continue
			var b := Basis(Vector3.UP, -side * PI * 0.5)
			var turn := Vector3(0, -side * PI * 0.5, 0)
			m.box(c + b * Vector3(0, -0.09, -0.49), Vector3(1.04, 0.18, 0.09), dark, turn, 0.004)
			if plan.get("sides", {}).has(Rims.line(t, side)):
				continue
			for x: float in [-0.46, 0.0, 0.46]:
				m.tube([c + b * Vector3(x, 0, -0.46), c + b * Vector3(x, RAIL, -0.46)], [0.035, 0.03], TRIM, 6, 1)
			m.box(c + b * Vector3(0, RAIL, -0.46), Vector3(1.0, 0.06, 0.09), TRIM, turn, 0.003)
			m.box(c + b * Vector3(0, RAIL * 0.5, -0.46), Vector3(0.98, 0.04, 0.05), TRIM.darkened(0.06), turn, 0.0)
	m.stuff = ""


## Stairs that go once round a post on a single square.
static func _stairs(m: MeshKit, foot: Vector3) -> void:
	var n := 11
	m.stuff = "wood"
	m.tube([foot, foot + Vector3(0, STOREY + 0.75, 0)], [0.05, 0.045], Color("7f5a42"), 8, 1)
	m.ball(foot + Vector3(0, STOREY + 0.8, 0), 0.075, HomeKit.BRASS, 8, 6)
	for i in n:
		var a := 0.6 + (i + 0.5) / n * TAU
		var high := STOREY * (i + 1.0) / n
		m.box(foot + Vector3(cos(a) * 0.26, high - 0.03, sin(a) * 0.26), Vector3(0.44, 0.06, 0.23), m.vary(Color("d9b483"), 0.05), Vector3(0, -a, 0), 0.003)
	var rail := []
	var wide := []
	for i in 13:
		var a := 0.6 + i / 12.0 * TAU
		rail.append(foot + Vector3(cos(a) * 0.46, STOREY * i / 12.0 + 0.62, sin(a) * 0.46))
		wide.append(0.022)
		if i % 3 == 0:
			m.tube([rail[-1] - Vector3(0, 0.58, 0), rail[-1]], [0.016, 0.016], TRIM, 5, 1)
	m.tube(rail, wide, TRIM, 5, 24)
	m.stuff = ""


# --- Roofs ----------------------------------------------------------------------------------------------------------


## The largest rectangle gets a gable, then the largest of what is left, whose ridge runs into the first.
func _roofs(m: MeshKit, tiles: Array, made: Dictionary, base: float, rough := false) -> void:
	for each: Array in _spans(tiles, made):
		var r: Rect2i = each[0]
		if each[3]:
			_spire(m, r, Vector3(r.position.x + r.size.x * 0.5 - 3.3, base, r.position.y + r.size.y * 0.5 - 6.0 + Home.FRONT), rough)
		else:
			_gable(m, r, each[1], each[2], made, base, null, rough)


## Which roofs there are over these tiles: [rectangle, whether the ridge runs along x, how much further it goes at either end,
## whether it is a turret].
static func _spans(tiles: Array, made: Dictionary) -> Array:
	var out := []
	var left := {}
	var shells := {}
	for t: Vector2i in tiles:
		(shells if made[t].roof == "shell" else left)[t] = true
	while not shells.is_empty():  # A turret each, or together if they are more than two wide.
		var r := _largest(shells)
		out.append([r, r.size.x >= r.size.y, [0.0, 0.0], maxi(r.size.x, r.size.y) <= 2])
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				shells.erase(Vector2i(x, y))
	var done := {}
	while not left.is_empty():
		var r := _largest(left)
		var lengthways := r.size.x >= r.size.y
		var more := [0.0, 0.0]
		if not done.is_empty():
			for side in [1, 3, 0, 2]:  # The whole of one end against what has a roof already.
				var deep := _covered(r, side, done)
				if deep > 0:
					lengthways = side % 2 == 1
					var wide := r.size.y if lengthways else r.size.x
					if wide <= deep:  # To where the two slopes meet. A wider one goes over the other and has an end of its own.
						more[0 if side in [3, 0] else 1] = wide * 0.5
					break
		out.append([r, lengthways, more, false])
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				left.erase(Vector2i(x, y))
				done[Vector2i(x, y)] = true
	return out


static func _largest(tiles: Dictionary) -> Rect2i:
	var best := Rect2i()
	for t: Vector2i in tiles:
		var wide := 99
		var y := 0
		while tiles.has(t + Vector2i(0, y)):
			var n := 0
			while n < wide and tiles.has(t + Vector2i(n, y)):
				n += 1
			wide = n
			y += 1
			if wide * y > best.get_area():
				best = Rect2i(t, Vector2i(wide, y))
	return best


## How many tiles deep the roof beyond this side of a rectangle is, all along it.
static func _covered(r: Rect2i, side: int, done: Dictionary) -> int:
	for deep in 7:
		for i in (r.size.x if side % 2 == 0 else r.size.y):
			var t: Vector2i = [Vector2i(r.position.x + i, r.position.y - 1 - deep), Vector2i(r.end.x + deep, r.position.y + i), Vector2i(r.position.x + i, r.end.y + deep), Vector2i(r.position.x - 1 - deep, r.position.y + i)][side]
			if not done.has(t):
				return deep
	return 7


## Courses from the ridge down, on both slopes. `more` is how much further it goes at either end, into another roof.
static func _gable(m: MeshKit, r: Rect2i, lengthways: bool, more: Array, made: Dictionary, base: float, middle: Variant = null, rough := false) -> void:
	var b := Basis.IDENTITY if lengthways else Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0))  # x runs along the ridge.
	var size := Vector2(r.size) if lengthways else Vector2(r.size.y, r.size.x)
	var c := Vector3(r.position.x + r.size.x * 0.5 - 3.3, base, r.position.y + r.size.y * 0.5 - 6.0 + Home.FRONT)
	var on := c
	if middle != null:  # A sample, somewhere else.
		c = middle
	var from: float = -size.x * 0.5 - (more[0] if more[0] > 0.0 else EAVES - 0.06)
	var to: float = size.x * 0.5 + (more[1] if more[1] > 0.0 else EAVES - 0.06)
	var half := size.y * 0.5 + EAVES
	var high := minf(half * STEEP, HIGHEST)
	var rows := 1 if rough else maxi(3, roundi(Vector2(half, high).length() / COURSE))
	var stops := [from]
	for i in range(1, int(size.x)):
		stops.append(-size.x * 0.5 + i)
	stops.append(to)
	var kind_at := func(x: float, z: float) -> String:
		var p := b * Vector3(clampf(x, -size.x * 0.5 + 0.1, size.x * 0.5 - 0.1), 0, clampf(z, -size.y * 0.5 + 0.1, size.y * 0.5 - 0.1)) + on
		return made[Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - Home.FRONT))].roof
	for s: float in [-1.0, 1.0]:
		for i in rows:
			var k0 := i / float(rows)
			var k1 := minf((i + 1.22) / rows, 1.03)
			for j in stops.size() - 1:
				var x0: float = stops[j]
				var x1: float = stops[j + 1]
				var kind: String = kind_at.call((x0 + x1) * 0.5, s * half * (i + 0.5) / rows)
				var tones: Array = ROOF[kind][1]
				var thick: float = {"thatch": 0.10, "turf": 0.08}.get(kind, 0.045)
				var bumps: float = {"tile": 0.045, "thatch": 0.02, "turf": 0.012, "copper": 0.02}.get(kind, 0.0)
				m.stuff = ROOF[kind][0]
				m.glow = 0.2 if kind == "glass" else 0.0
				var n := 1 if rough else maxi(1, roundi((x1 - x0) * (3.0 if kind == "tile" else 2.0)))
				var flat := kind == "shingle"
				var lip := 2 if thick > 0.05 else 1  # What is thick shows its cut edge.
				m.surf(n if flat else n * 2, lip, func(u: float, v: float) -> Vector3:
					var under := lip == 2 and v > 0.9
					if lip == 2:
						v = minf(1.0, v * 2.0)
					var k := lerpf(k0, k1, v)
					var x := lerpf(x0, x1, u) if s > 0.0 else lerpf(x1, x0, u)
					return _keep_out(r, c + b * Vector3(x, high * (1.0 - k) + thick * (-0.4 if under else 0.3 + v) + absf(sin(u * n * PI)) * bumps * (0.4 + v) - 0.05 * sin((x - from) / (to - from) * PI) - 0.06, s * k * half)),
					func(u: float, _v: float, _p: Vector3) -> Color:
						var pick := absi(hash([int(u * n), i, j, s]))
						return m.vary(Color(tones[i % 3 if kind == "thatch" else (0 if pick % 5 else 1 + pick % 2)]), 0.04), false, false)
	m.glow = 0.0
	if rough:
		for e in 2 if _with_ends else 0:
			if more[e] <= 0.0:
				_end(m, c, b, [-1.0, 1.0][e] * size.x * 0.5, size.y * 0.5, high * (half - EAVES) / half - 0.05, made, r)
		return
	m.stuff = "wood"
	var near: String = kind_at.call(0.0, 0.0)
	var ridge := Color(ROOF[near][1][1]).darkened(0.12)
	m.tube([c + b * Vector3(from, high + 0.03, 0), c + b * Vector3((from + to) * 0.5, high - 0.02, 0), c + b * Vector3(to, high + 0.03, 0)], [0.075, 0.075, 0.075], ridge, 7, 4)
	for e in 2:
		var x: float = [from, to][e]
		if more[e] > 0.0:
			continue
		for s: float in [-1.0, 1.0]:
			HomeKit.plank(m, _keep_out(r, c + b * Vector3(x, -0.08, s * half)), _keep_out(r, c + b * Vector3(x, high + 0.02, 0)), 0.07, 0.15, Color("f2e4c6"))
		var inner: float = [-1.0, 1.0][e] * size.x * 0.5
		_end(m, c, b, inner, size.y * 0.5, high * (half - EAVES) / half - 0.05, made, r)


## A roof stops at the wall of a room that stands higher beside it.
static func _keep_out(r: Rect2i, p: Vector3) -> Vector3:
	if _kept.is_empty():
		return p
	var x := p.x + 3.3
	var y := p.z + 6.0 - Home.FRONT
	if _kept.has(Vector2i(floori(x), floori(y))) or _kept.has(Vector2i(floori(clampf(x, r.position.x, r.end.x - 0.01)), floori(y))) and (y < r.position.y or y > r.end.y) or _kept.has(Vector2i(floori(x), floori(clampf(y, r.position.y, r.end.y - 0.01)))) and (x < r.position.x or x > r.end.x):
		p.x = clampf(x, r.position.x, r.end.x) - 3.3
		p.z = clampf(y, r.position.y, r.end.y) - 6.0 + Home.FRONT
	return p


## A tall roof wound like a shell, a little bent, with a flag.
static func _spire(m: MeshKit, r: Rect2i, c: Vector3, rough := false) -> void:
	var wide := Vector2(r.size) * 0.5 + Vector2.ONE * 0.30
	var size := minf(wide.x, wide.y) if r.size.x == r.size.y else 1.05
	var high := size * 2.3
	var lean := Vector3(0.36, 0, 0.10) * size
	m.stuff = "spiral_shell"
	m.surf(8 if rough else 20, 4 if rough else 26, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var rad := pow(1.0 - v, 0.92) * (1.0 + 0.10 * absf(sin((v * 5.0 + u) * PI)))
		var square := pow(pow(absf(cos(a)), 6.0) + pow(absf(sin(a)), 6.0), -1.0 / 6.0)
		var k := lerpf(square, 1.0, smoothstep(0.0, 0.25, v)) * rad
		return c + Vector3(cos(a) * wide.x * k, v * high - 0.10, sin(a) * wide.y * k) + lean * v * v,
		func(u: float, v: float, _p: Vector3) -> Color:
			var turns := v * 5.0 + u
			return m.vary(Color(ROOF.shell[1][int(turns) % 2]).lerp(Color("fbeedd"), 0.75 * smoothstep(0.55, 0.95, absf(cos(turns * PI)))), 0.02), true)
	if rough:
		return
	var tip := c + lean + Vector3(0, high - 0.12, 0)
	m.stuff = "brass"
	m.tube([tip, tip + Vector3(0, 0.42, 0)], [0.02, 0.015], HomeKit.BRASS, 5, 1)
	m.ball(tip + Vector3(0, 0.05, 0), 0.06, HomeKit.BRASS, 8, 6)
	m.stuff = "cloth"
	for out: bool in [true, false]:
		m.surf(4, 1, func(u: float, v: float) -> Vector3: return tip + Vector3(u * 0.42, 0.40 - v * 0.2 * (1.0 - 0.6 * u) + 0.03 * sin(u * 5.0) - 0.04 * u, 0.05 * sin(u * 6.0)), Color("e0663f"), false, out)
	m.stuff = ""


## The three-cornered piece of wall under the end of a roof, with a round window.
static func _end(m: MeshKit, c: Vector3, b: Basis, x: float, half: float, high: float, made: Dictionary, r: Rect2i) -> void:
	var of := "timber"
	for t: Vector2i in made:
		if r.has_point(t) and made[t].wall != "":
			of = made[t].wall
			break
	m.stuff = WALL[of][0]
	var tone := Color(WALL[of][1])
	var out := signf(x) * 0.055
	var rows := 5
	for i in rows:
		var y0 := high * i / rows
		var y1 := high * (i + 1) / rows
		var w0 := half * (1.0 - float(i) / rows)
		var w1 := half * (1.0 - float(i + 1) / rows)
		m.quad(c + b * Vector3(x + out, y0, -w0), c + b * Vector3(x + out, y0, w0), c + b * Vector3(x + out, y1, w1), c + b * Vector3(x + out, y1, -w1), m.vary(tone, 0.03), c + b * Vector3(x, high * 0.4, 0))
	m.stuff = "smooth"
	m.glow = 0.55
	var disc := b * Vector3(0.05, 0.15, 0.15)
	m.ball(c + b * Vector3(x + out, high * 0.40, 0), disc.abs(), Color("ffd98a"), 10, 6)
	m.glow = 0.0
	m.stuff = ""
