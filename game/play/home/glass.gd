extends HomeSet
## The large glasshouse. A touch on it is a touch on an empty bed, as with every pot (play/uses.gd), so all there is here is
## the butterflies that stay in it once it has its round window. They go from plant to plant by day, and are gone by dark.

const Models := preload("res://look/models/home/glass.gd")
const MANY := 3

var _look_again := 0.0
var _of := -1  ## The glasshouse they are in.
var _flights := []  ## {node, from, to, t, long, rest}


func new_home() -> void:
	_of = -1
	_flights = []
	_look_again = 0.0


func step(dt: float) -> void:
	_look_again -= dt
	if _look_again <= 0.0:
		_look_again = 1.0
		_see_who_is_in()
	for i in _flights.size():
		_flutter(_flights[i], i, dt)


func _see_who_is_in() -> void:
	var house := {}
	if not game.rooms.on() and game.light_now() != "night":
		for each: Dictionary in game.sim.state.home.items:
			if UnderGlass.built(each) >= UnderGlass.WINDOW and node_of(each) != null:
				house = each
	var uid := int(house.uid) if not house.is_empty() else -1
	if uid == _of and _flights.all(func(f: Dictionary) -> bool: return is_instance_valid(f.node)):
		return
	for f: Dictionary in _flights:
		if is_instance_valid(f.node):
			f.node.queue_free()
	_flights = []
	_of = uid
	for i in MANY if uid >= 0 else 0:
		var one := Node3D.new()
		game.home.add_child(one)
		for s in 2:
			var wing: Node3D = game.look.put_mesh(TideModels.other("wing"), one, Vector3.ZERO, false)
			wing.name = ["wing_r", "wing_l"][s]
			wing.scale = Vector3(1.0 - 2.0 * s, 1, 1) * 1.05
		_flights.append({"node": one, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": 1.0, "long": 2.0, "rest": 0.0, "bed": -1})
		_fly_on(i)
		one.position = _flights[i].to
		_flights[i].t = 1.0


## On to another bed: the top of what grows there, or the edge of the wall round it.
func _fly_on(i: int) -> void:
	var house: Dictionary = game.sim.by_uid(_of)
	if house.is_empty() or not game.home.things.has(_of):
		return
	var beds := UnderGlass.beds(game.sim, house)
	var taken := _flights.map(func(f: Dictionary) -> int: return f.bed)
	var free := range(beds.size()).filter(func(k: int) -> bool: return k not in taken)
	var f: Dictionary = _flights[i]
	f.bed = free[randi() % free.size()]
	var plant: Dictionary = game.sim.plant_at(beds[f.bed])
	var high := 0.0
	if not plant.is_empty() and game.sim.content.plants.has(plant.id):
		var tall := PlantModels.height(plant.id, int(plant.stage))
		high = minf(tall * 0.86, Models.CEILING.large_glasshouse)
	f.from = f.node.position
	f.to = game.home.tile_middle(beds[f.bed]) + Vector3(0.05, Models.SOIL.large_glasshouse + high + 0.03, 0.05)
	f.t = 0.0
	f.long = randf_range(2.0, 3.2)
	f.rest = randf_range(5.0, 13.0)


func _flutter(f: Dictionary, i: int, dt: float) -> void:
	if not is_instance_valid(f.node):
		return
	var time: float = game.time()
	f.t += dt / f.long
	var k := smoothstep(0.0, 1.0, clampf(f.t, 0.0, 1.0))
	var flying: bool = f.t < 1.0
	var at: Vector3 = (f.from as Vector3).lerp(f.to, k)
	if flying:  # Low enough to stay under the panes.
		at += Vector3(0.10 * sin(time * 5.0 + i), 0.22 * sin(k * PI) + 0.06 * sin(time * 9.0 + i * 2.0), 0.10 * cos(time * 4.0 + i)) * minf(1.0, 4.0 * k * (1.0 - k))
		var way: Vector3 = f.to - f.from
		f.node.rotation.y = atan2(way.x, way.z) + 0.5 * sin(time * 2.0 + i)
	f.node.position = at
	var open := 1.05 * absf(sin(time * 15.0 + i)) if flying else 0.55 + 0.45 * sin(time * 1.6 + i * 1.3)
	f.node.get_node("wing_r").rotation.z = open
	f.node.get_node("wing_l").rotation.z = -open
	if not flying:
		f.rest -= dt
		if f.rest <= 0.0:
			_fly_on(i)
