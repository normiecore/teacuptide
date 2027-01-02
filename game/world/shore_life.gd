class_name ShoreLife
extends RefCounted
## What changes on a beach: what lies there to be picked up, and the animals. world/shore.gd lays out the ground.

const FURTHER := {"long_sand": 5}  ## How many of a place's pickups, the last ones, lie further off. See goes_far.
const GREETS_AFTER := 0.8
const GREETS_APART := 0.22  ## Seconds between one and the next.
const GLIMMER_AFTER := 5.0  ## Seconds since the last thing was picked up.

var shore: Shore
var _near := []  ## The tiles of what lies loose, in order,
var _far := []  ## and those for every third thing, further off.
var _find: Node3D
var _greets := INF  ## When what lies here caught the light for whoever has just come for the first time.
var _lamp_glow: MeshInstance3D
var _hung: Node3D  ## The lamp on the hook, once somebody has hung one there again.


func _init(of: Shore) -> void:
	shore = of


## `lies` is how it is spread this time, or 0 for the first evening. `growing` is what can be picked again and again here: {id: [what it gives, whether it is ready]}.
func show_pickups(spots: Array, growing := {}, lies := 0, find := {}) -> void:
	_spread(lies)
	for node in shore.pickup_nodes:
		node.queue_free()
	shore.pickup_nodes.clear()
	if shore._lying:
		shore._lying.queue_free()
	shore._lying = Node3D.new()
	shore.add_child(shore._lying)
	for i in spots.size():
		var node := Node3D.new()
		shore._lying.add_child(node)
		node.position = shore.at(pickup_tile(i))
		node.rotation.y = i * 1.7
		shore._look.put(Scenery.pickup(spots[i].kind.get_slice(":", 0)), node)
		node.visible = not spots[i].taken
		node.add_child(Shore._star())
		node.set_meta("kind", spots[i].kind)
		shore.pickup_nodes.append(node)
	_find = null
	if not find.is_empty():
		_lay_find(find, spots.size())
	_show_patches(growing)
	var all := Gather.under(shore._lying, shore._look)
	if all:
		all.outline(shore._look)


## The heaps, grass and wild plants that grow back. What can be taken from them is drawn with what lies about.
func _show_patches(growing: Dictionary) -> void:
	shore.patches.clear()
	shore.patch_tiles.clear()
	if shore._stands_there:
		shore._stands_there.queue_free()
	shore._stands_there = Node3D.new()
	shore.add_child(shore._stands_there)
	for id: String in growing:
		var kind: String = growing[id][0]
		var turn := 0.25 if kind in Materials.FOUND + Materials.SEA or kind in Materials.SPECIAL else hash(shore.place + id) % 7 * 0.9  # Those have a front.
		var own: bool = growing[id].size() > 2 and growing[id][2]
		var stem := shore._look.put_mesh(PatchModels.stem(kind) if not own else PlantModels.body(kind, 2), shore._stands_there, shore.at(shore.spot(id)), false) if id != "patch_boat" else FarSand.hold(shore._look, shore._stands_there)
		stem.rotation.y = turn
		if growing[id].size() > 3:  # In a pot of the player's own.
			stem.position.y += growing[id][3]
		if not own and kind not in PatchModels.OURS and not Favours.is_lost(kind):
			shore._look.put_mesh(PatchModels.rough(), stem, Vector3.ZERO, false)
		var gift := Node3D.new()
		shore._lying.add_child(gift)
		gift.position = stem.position if id != "patch_boat" else FarSand.LIES
		gift.rotation.y = turn
		shore._look.put_mesh(PatchModels.gift(kind), gift)
		if growing[id].size() > 4 and growing[id][4]:
			shore._look.put_mesh(PatchModels.tuft(), gift, Vector3(0, (PatchModels.high(kind) - 0.1) * 0.86, 0), false)
		var star := Shore._star()
		star.position.y = PatchModels.high(kind)
		gift.add_child(star)
		gift.visible = growing[id][1]
		gift.set_meta("kind", kind if kind in Materials.ALL or Favours.is_lost(kind) else "seed:" + kind)
		shore.patches[id] = {"stem": stem, "gift": gift, "kind": kind}
		shore.patch_tiles[shore.spot(id)] = true
	Gather.under(shore._stands_there, shore._look)


## One of them has grown back, or been picked.
func set_patch(id: String, ready: bool) -> void:
	var gift: Node3D = shore.patches[id].gift
	if gift.visible == ready:
		return
	gift.visible = ready
	if ready:
		gift.scale = Vector3.ONE * 0.05
		gift.create_tween().tween_property(gift, "scale", Vector3.ONE, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The middle of one, for telling whether it was touched.
func patch_middle(id: String) -> Vector3:
	return (shore.patches[id].stem as Node3D).global_position + Vector3(0, PatchModels.high(shore.patches[id].kind) * 0.45, 0)


## Once, one after another, everything that can be picked up here shines, so that somebody who is new here knows what can be.
func greet(time: float) -> void:
	_greets = time + GREETS_AFTER


## Things left lying catch the light one after another, so the last few are easy to spot. `idle` is how long it is
## since anything was picked up. Seen through whatever is in front of them, because those are the ones people miss.
## Those of the kinds in `wanted` do from the start. With `still` the light stays on instead of coming and going.
func glimmer(time: float, idle: float, wanted := [], still := false) -> void:
	var nodes: Array[Node3D] = shore.pickup_nodes.duplicate()
	for id: String in shore.patches:
		nodes.append(shore.patches[id].gift)
	if find():
		nodes.append(_find)
	for i in nodes.size():
		var node := nodes[i]
		var star: MeshInstance3D = node.get_node_or_null("star")
		if star == null:
			continue
		var t := fposmod(time - i * 0.8, 3.6) / 0.85
		star.visible = (still or t < 1.0) and (idle > GLIMMER_AFTER or idle > 0.0 and node.get_meta("kind", "") in wanted)
		if i < shore.pickup_nodes.size() and idle > 0.0 and time >= _greets + i * GREETS_APART and time < _greets + i * GREETS_APART + 0.85:
			t = (time - _greets - i * GREETS_APART) / 0.85
			star.visible = true
		if star.visible:
			star.scale = Vector3.ONE * (0.7 if still else maxf(0.01, sin(t * PI)))


## Something rarer among it, on a tile of its own (core/washed.gd).
func _lay_find(it: Dictionary, i: int) -> void:
	_find = Node3D.new()
	shore._lying.add_child(_find)
	_find.position = shore.at(pickup_tile(i))
	_find.rotation.y = i * 1.7
	shore._look.put_mesh(PatchModels.gift(it.id) if it.id in Washed.BITS else FoodModels.keepsake(it.id), _find)
	_find.add_child(Shore._star())
	if it.id not in Washed.BITS:  # On a shelf they are smaller than anything that lies here.
		_find.scale = Vector3.ONE * 1.5
	_find.set_meta("kind", it.id)


## The one that lies here, or null, and its tile.
func find() -> Node3D:
	return _find if is_instance_valid(_find) and _find.visible else null


func find_tile() -> Vector2i:
	return pickup_tile(shore.pickup_nodes.size())


## Deals out the tiles afresh. One that something stands on now comes last.
func _spread(lies: int) -> void:
	_near = Shore.SPOTS[shore.place].pickups.duplicate()
	var far: int = FURTHER.get(shore.place, 0)
	_far = _near.slice(_near.size() - far) if far > 0 else []
	if lies == 0:
		return
	_near.resize(_near.size() - far)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [shore.place, lies])
	for tiles: Array in [_near, _far]:
		for i in range(tiles.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var was: Array = tiles[i]
			tiles[i] = tiles[j]
			tiles[j] = was
		for t: Array in tiles.filter(func(t: Array) -> bool: return not shore.can_walk(Vector2i(t[0], t[1]) + shore._origin)):
			tiles.erase(t)
			tiles.append(t)


func pickup_tile(i: int) -> Vector2i:
	if _near.is_empty():
		_spread(0)
	var t: Array = _far[i / 3 % _far.size()] if shore.goes_far and not _far.is_empty() and i % 3 == 2 else _near[i % _near.size()]
	return Vector2i(t[0], t[1]) + shore._origin


## The people, animals and marks that depend on what the player has done.
func show_life(sim: Sim) -> void:
	for who: String in shore.people.keys():
		if not Folk.is_aboard(sim, who):  # Whoever is coming along waits by the crab until the player goes up.
			shore.people[who].queue_free()
			shore.people.erase(who)
	for node: Node3D in shore.animals.values():
		node.queue_free()
	shore.animals.clear()
	Headland.life(shore, sim)
	Cove.life(shore, sim)
	Passers.life(shore, sim)
	Strand.life(shore, sim)
	BroughtPlants.show(shore, sim)
	if shore.place == "long_sand":
		if not Residents.are_here(sim):  # They live on the crab from then on.
			var line := Crablets.new(shore._look)
			line.stand()
			_add_animal("crablets", line)
		if shore._ring:
			shore._ring.queue_free()
		shore._ring = Node3D.new()
		shore.add_child(shore._ring)
		shore._ring.position = shore.at(shore.spot("secret"))
		var m := MeshKit.new(6)
		for i in 11:
			var a := i * TAU / 11.0
			m.ball(Vector3(cos(a) * 0.62, 0.05, sin(a) * 0.62), Vector3(0.10, 0.08, 0.08), Color("fbf3e6") if i % 2 else Color("f0a890"), 7, 5)
		if "s_teapot" in sim.state.secrets:
			m.ball(Vector3(0, 0.0, 0), Vector3(0.34, 0.03, 0.30), Color("caa873"), 10, 4)
		shore._look.put(m, shore._ring)
	if shore.place == "green_pool":
		_add_animal("water_dragon", Regulars.make(shore._look, "water_dragon"))
		shore.animals.water_dragon.position = shore._over("water_dragon") + Vector3(0, 0.33 if ResourceLoader.exists("res://world/dress/green_pool.gd") else 0.20, 0)
		shore.animals.water_dragon.rotation.y = 2.3
		_add_animal("flying_fox", Regulars.make(shore._look, "flying_fox"))
		shore.animals.flying_fox.position = Shore.BOUGH
		shore.animals.flying_fox.rotation.y = 0.4
		var frogs := Node3D.new()
		for p: Vector3 in [Vector3(0, 0.03, 0), Vector3(1.0, 0.03, -0.9)]:
			var frog := Regulars.make(shore._look, "tree_frog")
			frog.position = p
			frogs.add_child(frog)
		_add_animal("pool_frogs", frogs)
		frogs.position = shore._over("pool_frogs") - Vector3(0, Shore.pool_down, 0)
		_show_steps("s_steps" in sim.state.secrets)
	if shore.place == "river_mouth":
		if _hung:
			_hung.queue_free()
			_hung = null
		if "s_hook" in sim.state.secrets:
			var h := MeshKit.new(3)
			var iron := Color("4b3f3a")
			h.stick(Vector3(0, 0, 0), Vector3(0, -0.12, 0), 0.015, iron, 5)
			h.tube([Vector3(0, -0.10, 0), Vector3(0, -0.20, 0)], [0.05, 0.19], iron, 8, 1)
			h.box(Vector3(0, -0.62, 0), Vector3(0.32, 0.05, 0.32), iron)
			h.glow = 1.0
			h.ball(Vector3(0, -0.41, 0), Vector3(0.14, 0.20, 0.14), Color("fff0c0"), 10, 7)
			_hung = shore._look.put(h, shore, Shore.HOOK + Vector3(0, 0.10, 0.12))
		_add_animal("tree_frog", Regulars.make(shore._look, "tree_frog"))
		var moths := Node3D.new()
		for i in 3:
			moths.add_child(Regulars.make(shore._look, "hawk_moth", i))
		_add_animal("hawk_moths", moths)
		var lit: String = sim.state.choices.get("c_lamp", "")
		if not Shore.bartle_is_visiting(sim) and Folk.usual_place(sim, "bartle") == shore.place:
			var at_door := FerryHouse.meets(sim)
			if at_door:
				shore.moved.bartle = FerryHouse.DOOR
			elif shore.moved.get("bartle") == FerryHouse.DOOR:
				shore.moved.erase("bartle")
			var bartle := FolkModels.make(shore._look, "bartle")
			shore.add_child(bartle)
			bartle.position = shore.at(shore.spot("bartle"))
			bartle.rotation.y = -1.1 if at_door else 0.5
			shore.people.bartle = bartle
		if Folk.usual_place(sim, "olive") == Shore.INLAND[shore.place]:  # She stands by the pool, on this beach's grid.
			var olive := FolkModels.make(shore._look, "olive")
			shore.add_child(olive)
			olive.position = shore.at(shore.spot("olive"))
			olive.rotation.y = -0.7
			shore.people.olive = olive
			CoveStory.by_pool(shore, sim)
		if _lamp_glow:
			_lamp_glow.queue_free()
		var glass := MeshKit.new(2)
		glass.glow = 1.0 if lit == "lit" else 0.0
		glass.ball(Vector3.ZERO, Vector3(0.14, 0.22, 0.14), Color("fff0c0") if lit == "lit" else Color("7d8a88"), 9, 7)
		_lamp_glow = shore._look.put(glass, shore, shore.lamp_position())
	if shore.place == "sounding_caves":
		PearlPlace.dress(shore, sim)
	if shore.place == "river_mouth" and shore.inland:
		PoolHome.dress(shore, sim)
		PoolStage.dress(shore, sim)
	GivenBack.life(shore, sim)
	shore.landing()._find_cut_off()


## The fern on the bank stirs by itself until it is moved aside. Then there are steps, and they go on under the water.
func _show_steps(found: bool) -> void:
	if shore._fern:
		shore._fern.queue_free()
	shore._fern = Node3D.new()
	shore.add_child(shore._fern)
	shore._fern.position = shore.at(shore.spot("secret")) + Vector3(0.18, 0, 0)
	shore._blocked[shore.spot("secret")] = true
	var m := MeshKit.new(12)
	for i in 14:
		var a := i * TAU / 14.0
		m.blade(Vector3.ZERO, Vector3(cos(a), 1.0 if i % 2 else 0.6, sin(a)) * 0.82, 0.17, Color("2f7a48"), m.vary(Color("b8dd6e")), 0.3, 0.03)
	shore._look.put(m, shore._fern).name = "leaves"
	shore._pool.set_shader_parameter("steps", Vector4(-3.45, shore._over("secret").z, 1.0, 0.0) if found else Vector4.ZERO)
	if found:
		var s := MeshKit.new(13)
		PoolModels.steps(s, shore._fern.position)
		shore._look.put(s, shore._fern)
		shore._fern.get_node("leaves").position = Vector3(-0.42, 0, -0.18)
		shore._fern.get_node("leaves").rotation = Vector3(-0.25, 0, 0.55)


## Its own middle, for telling whether it was touched.
func animal_middle(id: String) -> Vector3:
	return shore.animals[id].global_position + Vector3(0, {"hawk_moths": 1.2, "flying_fox": -0.45}.get(id, 0.3), 0)


func _add_animal(id: String, node: Node3D) -> void:
	shore.add_child(node)
	node.position = shore.at(shore.spot(id))
	shore.animals[id] = node
