class_name HomeGround
extends RefCounted
## The ground of the home: terraces, their fringe and tufts, and what is staked out. world/home.gd shows the things on it.

const RISES := 0.5  ## Metres that new ground comes up.
const UNDER := 1.6  ## The same under old crust, which is lower at its corners.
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
var _shown := -1.0  ## How far out a scene has the new side, from 0 to 1, or -1 when it goes by the clock.
var _plates := {}  ## The old crust once more while a scene shows how it came off: terrace to node.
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


## The ground beside a terrace that lies lower than it does, each piece as a rectangle in metres.
func _below(id: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var near := Home._bounds(id).grow(0.5)
	for other: String in Shell.ground(home.sim.state):
		if other != id and home.height_of(other) < home.height_of(id) - 0.05:
			for r: Rect2i in [Content.rect_of(other)] + Content.LAND_RECTS.get(other, []):
				var lies := Home._in_metres(r)
				if lies.intersects(near):
					out.append(lies)
	return out


## The earth of a terrace bulges out a little and its grass hangs over, which is no good where somebody has furniture against
## it from below: there it ends where its squares do. Everything else about it stays.
static func _upright(mesh: Mesh, own: Rect2, below: Array[Rect2]) -> Mesh:
	if below.is_empty():
		return mesh
	return Better.moved(mesh, func(at: PackedVector3Array, _colors: PackedColorArray) -> void:
		for i in at.size():
			var p := at[i]
			for r in below + below:  # A corner comes in from two sides.
				if not r.grow(0.5).has_point(Vector2(p.x, p.z)):
					continue
				if r.end.x <= own.position.x + 0.01:
					p.x = maxf(p.x, own.position.x)
				elif r.position.x >= own.end.x - 0.01:
					p.x = minf(p.x, own.end.x)
				elif r.end.y <= own.position.y + 0.01:
					p.z = maxf(p.z, own.position.y)
				elif r.position.y >= own.end.y - 0.01:
					p.z = minf(p.z, own.end.y)
			at[i] = p)


func _lawn(id: String) -> Mesh:
	var below := _below(id)
	var kind := "%s %s" % [_kind(id), below]
	if not _lawns.has(kind):
		if not _lawns.has(_kind(id)):
			_lawns[_kind(id)] = Home._draw_terrace(id, _drawn_at(id), SOIL if Shell.is_second(home.sim.state) else 2.6)
		_lawns[kind] = _upright(_lawns[_kind(id)], Home._bounds(id), below)
	return _lawns[kind]


func _show_terrace(id: String) -> void:
	home._grounds[id] = home._look.put_mesh(_lawn(id), home, _lies(id))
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
	var below := _below(id)
	var now := "%s %s" % [laid, below]
	if _fringes.has(id):
		if _fringes[id][1] == now:
			return
		_fringes[id][0].queue_free()
	var part := home._look.put_mesh(_kept(_kind(id) + " fringe", now, func() -> Mesh: return _upright(Home._draw_fringe(id, laid, _drawn_at(id)), Home._bounds(id), below)), home, _lies(id))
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
	var now := str(covered.keys())
	if home._tufts.has(id):
		if home._tufts[id][1] == now:
			return
		home._tufts[id][0].queue_free()
	home._tufts[id] = [home._look.put_mesh(_kept(_kind(id) + " tufts", now, _draw_tufts.bind(id, covered, _drawn_at(id))), home, _lies(id)), now]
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
	var extent := snappedf(Ledge.extent(home.sim.state, now) if _shown < 0.0 else _shown, 0.0005)
	if extent != _ledge.extent:
		_ledge.extent = extent
		_put_out(_ledge.node, id, lerpf(BUD, 1.0, extent))
	var laid := ceili(Ledge.share(home.sim) * Content.TERRACE_RECTS[id].size.y * 2)
	if laid != _ledge.laid:
		_ledge.laid = laid
		if is_instance_valid(_ledge.get("planks")):
			_ledge.planks.queue_free()
		_ledge.planks = _lay_planks(id, laid) if laid > 0 else null


## For a scene, after the side has been chosen and saved: how far out of the shell it has come, whatever the clock says.
func show_side(share: float) -> void:
	_shown = clampf(share, 0.0, 1.0) if share < 1.0 else -1.0


## For a scene about the time before it was there.
func hide_side(on: bool) -> void:
	if is_instance_valid(_ledge.get("node")):
		_ledge.node.visible = not on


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
	if Growths.on():
		_strew(m, c, half, top)
	var node := home._look.put(m, home)
	Look.lighten_shadow(node)
	return node


## What the sea has left on it: sand in the hollows, and weed. That is what there is to rake.
func _strew(m: MeshKit, c: Vector2, half: Vector2, top: float) -> void:
	for i in 11:
		var at := c + Vector2(m.rng.randf_range(-0.8, 0.8) * half.x, m.rng.randf_range(-0.8, 0.8) * half.y)
		var wide := m.rng.randf_range(0.45, 1.0)
		m.ball(Vector3(at.x, top - 0.02, at.y), Vector3(wide, 0.07, wide * m.rng.randf_range(0.5, 0.8)), m.vary(Color("dcb877"), 0.03), 12, 5, 0.12)
	for i in 14:
		var at := c + Vector2(m.rng.randf_range(-0.85, 0.85) * half.x, m.rng.randf_range(-0.85, 0.85) * half.y)
		var green := m.vary(Color("55703a") if i % 3 else Color("7a4a3a"), 0.04)
		for k in 3:  # Three strands from one root, lying as the water left them.
			var way := Vector2.from_angle(m.rng.randf() * TAU)
			var line := []
			for n in 5:
				var p := at + way * 0.19 * n + way.orthogonal() * 0.07 * sin(n * 1.7 + i)
				line.append(Vector3(p.x, top + 0.05, p.y))
			m.tube(line, [0.03, 0.055, 0.05, 0.04, 0.01], green, 5, 8)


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
	home._crusts[id] = _build_crust(id)


func _build_crust(id: String) -> MeshInstance3D:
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
	var node := home._look.put(m, home)
	Look.lighten_shadow(node)
	return node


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


## For a scene, after both plates are off and that is saved: how far they have slid, from 0, where they lie as they did, to 1,
## where they are gone. Each goes down the side of the crab that it is nearer to.
func show_plates(share: float) -> void:
	for id: String in OldCrust.FIRST:
		var is_off := share >= 1.0
		if is_instance_valid(home._crusts.get(id)):  # One that is falling by itself, or hasn't come off.
			return
		if is_off and _plates.has(id):
			_plates[id].queue_free()
			_plates.erase(id)
		elif not is_off and not is_instance_valid(_plates.get(id)):
			_plates[id] = _build_crust(id)
		if not is_off:
			var way := -1.0 if Home._bounds(id).get_center().x < 0.0 else 1.0
			_plates[id].position = Vector3(way * 9.0 * share, -14.0 * share * share, 0)
			_plates[id].rotation.z = -way * 0.5 * share
		if home._grounds.has(id) and not _comes.has(id):  # The grass stays under it until it has moved.
			for part: Node3D in [home._grounds[id], _fringes[id][0], home._tufts[id][0]]:
				part.visible = share > 0.0
				part.position.y = _lies(id).y - UNDER * (1.0 - smoothstep(0.0, 0.3, share))
			_lay(id)  # Or it would stay joined as it lay a moment ago.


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
		var lawn := _lawn(id)
		if home._grounds[id].mesh != lawn:  # What lay above it may lie below it now.
			home._grounds[id].mesh = lawn
			Look.shade_of(home._grounds[id]).mesh = Look.shade_mesh(lawn)
		_show_fringe(id)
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
		ShellLook.draw_steps(kits[id], ends[0], ends[1], Shell.paint(home.sim.state))
	for id: String in kits:
		_ways[id] = home._look.put(kits[id], home)
