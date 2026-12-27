class_name LinkPlay
extends Node
## What the things at home that suit each other look like: bees going between two plants, a bird at the pond with the seed
## it has left, and a glint on whatever is ready to be picked. The rules are in core/links.gd.

const Garden := preload("res://look/models/home/garden.gd")
const PAIRS := 5  ## Pairs of plants that have bees to be seen. Any more still give as much.
const BEES := 2  ## For each pair.
const RIPE := 24  ## Plants that glint. All of it is one drawing.
const QUIET := 5.0  ## Seconds without a touch before anything glints.
const SHY := 1.6  ## How near somebody may come before the bird goes, in metres.
const HINT := 30.0  ## Seconds at home before Nipper mentions what something could do with.

var game: Node
var _home: Node  ## The home these were made for.
var _bees: MultiMeshInstance3D
var _stars: MultiMeshInstance3D
var _seed: Node3D
var _bird: Animal
var _bird_gone := -1.0  ## Seconds since it flew off, or -1 while it is there.
var _lying := ""  ## The seed that is drawn, and where.
var _pairs := []
var _odd := {}  ## The blooms unlike the rest: {plant uid: [which, its node]}.
var _ripe := []
var _time := 0.0
var _look := 0.0
var _at_home := 0.0


func _init(main: Node) -> void:
	game = main


func _build() -> void:
	_home = game.home
	_lying = ""
	_odd = {}
	_bees = _many(Garden.bee(), PAIRS * BEES, game.look.paint)
	var star := Shore._star()
	_stars = _many(star.mesh, RIPE, star.material_override)
	star.free()
	_seed = Node3D.new()
	_seed.visible = false
	_home.add_child(_seed)
	game.look.put(Scenery.pickup("seed"), _seed)
	_seed.add_child(Shore._star())
	_bird = Garden.small_bird(game.look, 1)
	_bird.visible = false
	_home.add_child(_bird)


func _many(mesh: Mesh, count: int, paint: Material) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = count
	node.multimesh.visible_instance_count = 0
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 30, 60))
	_home.add_child(node)
	return node


func _is_near() -> bool:
	return game.mode in [game.Mode.HOME, game.Mode.LOOKING, game.Mode.PROW] and game.shore == null and not game.rooms.on()


func step(dt: float) -> void:
	_time += dt
	if not is_instance_valid(_bees) or _home != game.home:
		_build()
	var on := _is_near()
	for node: Node3D in [_bees, _stars] + _odd.values().map(func(odd: Array) -> Node3D: return odd[1]):
		node.visible = on
	if not on:
		_at_home = 0.0
		return
	_look -= dt
	if _look <= 0.0:
		_look = 1.0
		_look_round()
	_fly()
	_sway_odd()
	_glint()
	_wait_by_the_pond(dt)
	_at_home += dt
	if _at_home > HINT and game.ideas_on:
		_at_home = HINT - 20.0
		_mention()


func _look_round() -> void:
	var now: float = game.clock.now()
	var plants: Array = Rooms.garden(game.sim).plants
	_pairs = Links.bee_pairs(game.sim).slice(0, PAIRS) if game.light_now() != "night" and not game.weather.is_raining() else []
	var shown := Guide.shows_picking(game.sim)  # Later only a bloom in a new colour glints. The rest are in flower because they are pretty.
	_ripe = plants.filter(func(p: Dictionary) -> bool: return game.sim.has_gift(p, now) and (shown or Crosses.on(game.sim, p, now) != "") and not game.chores.has(int(p.uid))).slice(0, RIPE)
	_open_odd(now)
	var lying: Variant = Links.of(game.sim).seed
	var what: String = "" if lying == null else "%s %s" % [lying.id, lying.tile]
	if what == _lying:
		return
	var tile: Variant = Links.seed_tile(game.sim)
	_lying = what
	_seed.visible = tile != null
	_bird.visible = tile != null and game.light_now() != "night"
	_bird_gone = -1.0 if _bird.visible else 99.0
	if tile != null:
		_seed.position = game.home.tile_middle(tile)
		_bird.position = _seed.position + Vector3(0.30, 0.0, -0.12)
		_bird.rotation = Vector3(0, -1.1, 0)


## One bloom in the new colour on top of a plant that has made something with its neighbour. See core/crosses.gd.
func _open_odd(now: float) -> void:
	var open := {}
	for each: Array in Crosses.open(game.sim, now):
		open[int(each[0].uid)] = each[1]
	for uid: int in _odd.keys():
		if open.get(uid) != _odd[uid][0]:
			_odd[uid][1].queue_free()
			_odd.erase(uid)
	for uid: int in open:
		if not _odd.has(uid):
			var kit := MeshKit.new(3)
			Garden.bloom(kit, open[uid], Vector3.ZERO, Vector3(0.25, 0.85, 0.45).normalized(), 0.13, true)
			var node := Node3D.new()
			node.visible = false
			_home.add_child(node)
			game.look.put_mesh(kit.mesh(), node)
			_odd[uid] = [open[uid], node]


func _sway_odd() -> void:
	for uid: int in _odd:
		var plant: Node3D = game.home.things.get(uid)
		var node: Node3D = _odd[uid][1]
		node.visible = plant != null and plant.visible
		if node.visible:
			var id: String = game.sim.by_uid(uid).get("id", "")
			node.position = plant.position + Vector3(0.05, PlantModels.height(id, 2) * 0.96, 0.06)
			node.rotation.z = 0.0 if game.less_motion() else 0.09 * sin(_time * 1.3 + uid)


## Where a bee looks into it, or null while it is being carried.
func _bloom(plant: Dictionary, most: float) -> Variant:
	var node: Node3D = game.home.things.get(int(plant.uid))
	if node == null or not node.visible:
		return null
	return node.position + Vector3(0, minf(PlantModels.height(plant.id, int(plant.stage)), most), 0)


## From one plant to the other and back, with a good while at each.
func _fly() -> void:
	var many := _bees.multimesh
	var n := 0
	var pace := 0.45 if game.less_motion() else 1.0
	for i in _pairs.size():
		var a: Variant = _bloom(_pairs[i][0], 1.5)
		var b: Variant = _bloom(_pairs[i][1], 1.5)
		if a == null or b == null:
			continue
		for j in BEES:
			var t := _time * pace + i * 2.3 + j * 4.6
			var there: float = smoothstep(-0.35, 0.35, sin(t * 0.7))
			var at: Vector3 = a.lerp(b, there) + Vector3(0.17 * sin(t * 1.7 + j), 0.16 + 0.05 * sin(t * 4.1) + 0.22 * sin(there * PI), 0.17 * cos(t * 1.3 + j * 1.4))
			var way: Vector3 = (b - a) * signf(cos(t * 0.7)) + Vector3(0.3 * cos(t * 1.7 + j), 0, -0.3 * sin(t * 1.3 + j * 1.4))
			many.set_instance_transform(n, Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), at))
			n += 1
	many.visible_instance_count = n


## One plant after another, as what lies about on a beach does.
func _glint() -> void:
	var many := _stars.multimesh
	var idle: bool = game.travel.untouched > QUIET and not game.hands.busy() and not game.hud.is_covered() and not game.close.has_view() and game.mode != game.Mode.PROW
	var still: bool = game.less_motion()
	var n := 0
	for i in _ripe.size() if idle else 0:
		var t := fposmod(_time - i * 0.8, 4.4) / 0.85
		var top: Variant = _bloom(_ripe[i], 2.2) if still or t < 1.0 else null
		if top != null:
			many.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * (0.6 if still else maxf(0.01, 0.9 * sin(t * PI)))), top))
			n += 1
	many.visible_instance_count = n
	var star: MeshInstance3D = _seed.get_node("star")
	var k := fposmod(_time, 3.6) / 0.85
	star.visible = _seed.visible and idle and (still or k < 1.0)
	star.scale = Vector3.ONE * (0.7 if still else maxf(0.01, sin(k * PI)))


## It stands by what it has left, and is off when somebody comes.
func _wait_by_the_pond(dt: float) -> void:
	if not _bird.visible:
		return
	if _bird_gone < 0.0:
		var off: Vector3 = _bird.position - game.person.position
		if Vector2(off.x, off.z).length() < SHY or not _seed.visible or game.light_now() == "night":
			_bird_gone = 0.0
			game.sound.play("chirp")
		_bird.play("habit" if fmod(_time, 9.0) > 6.0 else "rest")
	else:
		_bird_gone += dt
		_bird.position += Vector3(-1.6, 1.5 + _bird_gone, -1.9) * dt
		_bird.rotation.y = atan2(-1.6, -1.9)
		_bird.play("fly")
		if _bird_gone > 2.5:
			_bird.visible = false
	_bird.step(dt)


# --- Words and touches --------------------------------------------------------------------------------------------------


## The first time there is something to see, Nipper says what it is. Before that, once each, what is missing.
func _mention() -> void:
	var sim: Sim = game.sim
	if not Residents.unmet(sim).is_empty() and Residents.first_words(sim) != "late":  # Not in the middle of meeting the four, on the day they come.
		return
	var plant := Links.by_the_pond(sim)
	for each: Array in [
			["bees", not _pairs.is_empty()],
			["pond", _seed.visible],
			["moths", game.light_now() == "night" and not Links.by_a_lamp(sim).is_empty()],
			["bloom", not _odd.is_empty()],
			["shade", Shade.helps(sim)],
			["one_flower", Links.wants_a_neighbour(sim)],
			["one_pond", plant.is_empty() and not Links.has(sim, "pond") and not Links.pond(sim).is_empty()]]:
		if each[1] and not sim.seen("link:" + each[0]):
			sim.mark_seen("link:" + each[0])
			if each[0] in ["one_flower", "one_pond"]:  # Nothing has happened yet.
				game.nipper.sometime(game.words.links[each[0]])
			else:
				game.nipper.later(game.words.links[each[0]])
			return


func tap_home(at: Vector2) -> bool:
	if not is_instance_valid(_seed) or not _seed.visible or game.screen_gap(_seed.global_position + Vector3(0, 0.12, 0), at) > game.REACH:
		return false
	var tile: Variant = Links.seed_tile(game.sim)
	if tile == null:
		return false
	game.sound.play("tap")
	game.walker.go([tile] as Array[Vector2i], true, _take)
	return true


func _take() -> void:
	var from := _seed.global_transform
	var id := Links.take_seed(game.sim, game.clock.now())
	if id == "":
		return
	_look = 0.0
	_look_round()
	game.sound.play("pick")
	var flying := Node3D.new()
	game.add_child(flying)
	game.look.put(Scenery.pickup("seed"), flying)
	flying.global_transform = from
	game.into_satchel(flying, flying.queue_free)
	game.hud.got(game.words.links.seed % game.content.name_of(id).to_lower())
	game.save()
