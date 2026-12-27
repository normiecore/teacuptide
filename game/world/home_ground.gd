class_name HomeGround
extends RefCounted
## The ground of the home: terraces, their fringe and tufts, and what is staked out. world/home.gd shows the things on it.

var home: Home
var _fringes := {}  ## By terrace: the long grass along its edge, and what has been laid against that, as text.
var _frost: MeshInstance3D
static var _lawns := {}  ## Terrace to mesh. A friend's garden has the same lawns as one's own.


func _init(of: Home) -> void:
	home = of


func _show_terrace(id: String) -> void:
	if not _lawns.has(id):
		_lawns[id] = Home._draw_terrace(id)
	home._grounds[id] = home._look.put_mesh(_lawns[id], home)
	Look.lighten_shadow(home._grounds[id])
	_show_fringe(id)
	_show_tufts(id)


## The long grass along the outline, but for where more ground has been laid against it.
func _show_fringe(id: String) -> void:
	var laid := Land.map(home.sim).keys().filter(func(t: Vector2i) -> bool: return Content.land_level(t) == id)
	laid.sort()
	var now := str(laid)
	if _fringes.has(id):
		if _fringes[id][1] == now:
			return
		_fringes[id][0].queue_free()
	var part := home._look.put_mesh(Home._draw_fringe(id, laid), home)
	Look.lighten_shadow(part)
	_fringes[id] = [part, now]


## Small tufts where tiles meet, so the grid can be felt without being drawn. None comes up through a rug or a floor.
func _show_tufts(id: String) -> void:
	var from: Vector2i = Content.rect_of(id).position
	var b := Home._bounds(id)
	var covered := {}
	for x in int(b.size.x) + 1:
		for y in int(b.size.y) + 1:
			var tile := from + Vector2i(x, y)
			if [tile, tile - Vector2i.RIGHT, tile - Vector2i.DOWN, tile - Vector2i.ONE].all(func(t: Vector2i) -> bool: return home._covered.has(t)):
				covered[Vector2i(x, y)] = true
	var now := str(covered.keys())
	if home._tufts.has(id):
		if home._tufts[id][1] == now:
			return
		home._tufts[id][0].queue_free()
	var m := MeshKit.new(hash(id) % 100 + 7)
	for x in int(b.size.x) + 1:
		for y in int(b.size.y) + 1:
			if m.rng.randf() < 0.6:
				var p := Vector3(b.position.x + x, Home.TOP[id], b.position.y + y) + Vector3(m.rng.randf_range(-0.06, 0.06), 0, m.rng.randf_range(-0.06, 0.06))
				var tip := m.vary(Color("bfd484"))
				var flower := m.rng.randf() < 0.25
				var luck := m.rng.state
				if not covered.has(Vector2i(x, y)):
					m.tuft(p, 4, 0.17, Color("6b9450"), tip, 0.03)
					if flower:
						m.daisy(p + Vector3(0.05, 0.12, 0), 0.05, Color("fbf6e6"), Color("f6d36b"), 6)
				m.rng.state = luck  # So that the others stay as they are.
	home._tufts[id] = [home._look.put(m, home), now]


## Old shell crust over a terrace that has not opened yet.
func _show_crust(id: String) -> void:
	var b := Home._bounds(id)
	var c := b.get_center()
	var top: float = Home.TOP[id]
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


## Grass comes up through the crust that is next to go: the fuller the garden, the more of it. So anyone can see that there
## is garden under there, and that it wants out.
func _show_sprouts() -> void:
	var id := Guide.next_terrace(home.sim)
	if not home._crusts.has(id):
		return
	var need := float(home.sim.content.terraces[id].opens.things_placed)
	var count := roundi(6.0 + 22.0 * clampf(home.sim.things_placed() / need, 0.0, 1.0))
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
		var p := Vector3(c.x + cos(a) * r * (b.size.x * 0.5 + 0.2), Home.TOP[id] - 2.4 + cos(v * PI * 0.5) * 2.7 + bump * r - 0.03, minf(c.y + sin(a) * r * (b.size.y * 0.5 + 0.2), b.end.y - 0.02 - 0.05 * bump))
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
	var crust: MeshInstance3D = home._crusts[id]
	var t := crust.create_tween()
	for i in 6:
		t.tween_property(crust, "position", Vector3(0.05 * (1 if i % 2 else -1), 0.03, 0) * (1.0 - i / 6.0), 0.06)
	t.tween_property(crust, "position", Vector3.ZERO, 0.08)


## The crust falls away and there is a terrace under it.
func open_terrace(id: String) -> void:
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


## Frost along the edges, while an iceberg is near.
func show_frost(on: bool) -> void:
	if on == (_frost != null):
		return
	if not on:
		_frost.queue_free()
		_frost = null
		return
	var b := Home._bounds("terrace_1")
	_frost = home._look.put_mesh(IceModels.frost(Vector3(b.get_center().x, Home.TOP.terrace_1 - 0.02, b.get_center().y), b.size * 0.5 + Vector2.ONE * (Home.MARGIN - 0.08)), home, Vector3.ZERO, false)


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
