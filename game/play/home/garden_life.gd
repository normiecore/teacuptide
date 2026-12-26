extends Node
## The small birds and bees that come to what stands in the garden. They are only for looking at: nothing about them is
## saved, and nobody has to look after them. garden.gd says where they may go.

const Models := preload("res://look/models/home/garden.gd")
const Craft := preload("res://look/models/home/craft.gd")
const SHY := 1.25  ## How near somebody may come before a bird on a scarecrow finds something to do elsewhere, in metres.
const FLIGHT := 0.95  ## Seconds in the air.
const BEES := 5  ## For each hive.

var game: Node
var birds := []  ## {node, spot, uid, state, t, from, stay, turn, seed}. `state` is off, coming, there or going.
var bees := {}  ## Hive to its bees.
var _home: Node3D  ## The garden or the room they are in.
var _spray: MeshInstance3D
var _time := 0.0


## The birds and bees were in the home that has gone, or are on the other side of a door. New ones come when there is
## something for them.
func new_home() -> void:
	for node: Variant in birds.map(func(b: Dictionary) -> Variant: return b.node) + bees.values().reduce(func(a: Array, b: Array) -> Array: return a + b, []) + [_spray]:
		if is_instance_valid(node):
			node.queue_free()
	birds.clear()
	bees.clear()
	_spray = null


## Where a bird sits on the rim of each: how far out both ways, how high, and how high the water in it is.
const BATHS := {"bird_bath": [0.40, 0.40, 0.845, Models.WATER_AT], "tin_bath": [0.417, 0.267, 0.383, SharedModels.WATER.tin_bath]}


## Three birds come down to the bath and stay a good while. Called again, they stay longer.
func bathe(bath: Dictionary, seconds: float) -> void:
	var at: Array = BATHS.get(bath.id, [])
	if bath.id == ClayThings.FOUNTAIN:
		var rim := Craft.rim_of(bath)
		at = [rim.x, rim.x, rim.y, rim.z]
	for i in 3:
		var a := 0.5 + i * 2.2
		var bird := _bird(i)
		bird.stay = seconds + i * 1.3
		bird.water = at[3]
		if bird.uid == int(bath.uid) and bird.state in ["coming", "there"]:
			continue
		_send(bird, int(bath.uid), Vector3(cos(a) * at[0], at[2], sin(a) * at[1]), PI * 0.5 - a + PI, 0.25 + i * 0.45)


## Whether birds are at this bath, or on their way.
func are_at(thing: Dictionary) -> int:
	return birds.filter(func(b: Dictionary) -> bool: return b.uid == int(thing.uid) and b.state in ["coming", "there"]).size()


func _bird(i: int) -> Dictionary:
	while birds.size() <= i:
		var node := Models.small_bird(game.look, birds.size())
		node.visible = false
		game.home.add_child(node)
		birds.append({"node": node, "spot": Vector3.ZERO, "uid": -1, "state": "off", "t": 0.0, "from": Vector3.ZERO, "stay": 0.0, "turn": 0.0, "seed": birds.size() * 1.7, "wait": 2.0 + 5.0 * birds.size()})
	return birds[i]


## `t` below 0 is how long it still waits before it sets off.
func _send(bird: Dictionary, uid: int, spot: Vector3, turn: float, after: float) -> void:
	bird.merge({"uid": uid, "spot": spot, "turn": turn, "state": "coming", "t": -after / FLIGHT}, true)
	bird.from = _afar(uid, bird.seed)


func _afar(uid: int, seed_: float) -> Vector3:
	var at: Vector3 = game.home.things[uid].position if game.home.things.has(uid) else Vector3.ZERO
	return at + Vector3(4.5 * signf(sin(seed_ * 5.0)), 3.2 + 0.5 * sin(seed_), -3.0)


## `crows` and `hives` are the scarecrows and hives there are now. `day` is whether anybody with wings is up.
func step(dt: float, crows: Array, hives: Array, day: bool) -> void:
	_time += dt
	if _home != game.home:  # Through a door. A room goes with all that was in it.
		new_home()
		_home = game.home
	if not crows.is_empty() or not birds.is_empty():
		_step_birds(dt, crows, day)
	_step_bees(hives, day)


func _step_birds(dt: float, crows: Array, day: bool) -> void:
	for i in mini(crows.size() * 2, 4):
		var bird := _bird(3 + i)
		var crow: Dictionary = crows[i / 2]
		if bird.state == "off" and day and _free(int(crow.uid)):
			bird.wait -= dt
			if bird.wait <= 0.0 and _gap(int(crow.uid)) > SHY + 0.4:
				bird.stay = 22.0 + 9.0 * (i % 3)
				_send(bird, int(crow.uid), Models.ARMS[i % 2], 0.35 * (1 if i % 2 else -1), 0.0)
	for bird: Dictionary in birds:
		if bird.state != "off":
			_step_bird(bird, dt, day)


## Whether a thing is standing still where a bird could come down on it.
func _free(uid: int) -> bool:
	return game.home.things.has(uid) and game.home.things[uid].visible and not game.home.rising.has(uid) and not (game.hands.busy() and int(game.hands.carrying.get("uid", -1)) == uid)


func _gap(uid: int) -> float:
	var off: Vector3 = game.home.things[uid].position - game.person.position
	return Vector2(off.x, off.z).length()


func _step_bird(bird: Dictionary, dt: float, day: bool) -> void:
	var node: Animal = bird.node
	var there := _free(bird.uid)
	var bathing: bool = there and bird.spot.y < 1.0
	if bird.state != "going" and (not there or not day or bird.state == "there" and not bathing and _gap(bird.uid) < SHY):
		_leave(bird)
		if bird.state == "off":
			return
	var spot: Vector3 = game.home.things[bird.uid].transform * bird.spot if there else bird.spot
	match bird.state:
		"coming", "going":
			bird.t += dt / FLIGHT
			var k := clampf(bird.t, 0.0, 1.0)
			node.visible = bird.t > 0.0 and bird.t < 1.0
			var a: Vector3 = bird.from
			var b: Vector3 = spot if bird.state == "coming" else bird.to
			k = 1.0 - (1.0 - k) * (1.0 - k) if bird.state == "coming" else k * k
			node.position = a.lerp(b, k) + Vector3(0, 0.35 * sin(k * PI), 0)
			node.rotation = Vector3(0, atan2(b.x - a.x, b.z - a.z), 0)
			node.play("fly")
			node.step(dt)
			if bird.t >= 1.0:
				if bird.state == "going":
					bird.state = "off"
					bird.uid = -1
					bird.wait = 9.0 + 3.0 * absf(sin(bird.seed * 3.0 + _time))
				else:
					bird.state = "there"
					bird.t = 0.0
					node.visible = true
		"there":
			bird.t += dt
			bird.stay -= dt
			if bird.stay <= 0.0:
				_leave(bird)
				return
			_sit(bird, node, spot, bathing, dt)


## On its arm or its rim: it looks about, and one that has come for a bath hops in, ducks and shakes itself.
func _sit(bird: Dictionary, node: Animal, spot: Vector3, bathing: bool, dt: float) -> void:
	var turn: float = game.home.things[bird.uid].rotation.y + bird.turn
	var wash := 0.0
	if bathing:
		var t := fposmod(bird.t + bird.seed, 5.2)
		var middle: Vector3 = game.home.things[bird.uid].position + Vector3(0, float(bird.get("water", Models.WATER_AT)) - 0.035, 0)
		var into := smoothstep(1.4, 1.75, t) - smoothstep(4.0, 4.35, t)
		spot = spot.lerp(middle.lerp(Vector3(spot.x, middle.y, spot.z), 0.52), into) + Vector3(0, 0.12 * (sin(clampf((t - 1.4) / 0.35, 0, 1) * PI) + sin(clampf((t - 4.0) / 0.35, 0, 1) * PI)), 0)
		wash = maxf(0.0, sin((t - 1.9) * PI / 0.95)) if t > 1.9 and t < 3.8 else 0.0
		if wash > 0.05:
			_splash(bird, spot + Vector3(0, 0.05, 0), wash)
	var hop := pow(maxf(0.0, sin(_time * 1.3 + bird.seed * 2.0)), 24.0)
	node.position = spot + Vector3(0, 0.05 * hop, 0)
	node.rotation = Vector3(0.45 * wash, turn + 0.12 * sin(_time * 38.0) * wash, 0)
	node.play("habit" if fmod(bird.t + bird.seed, 9.0) > 6.0 and wash <= 0.0 else "rest")
	node.step(dt)


func _leave(bird: Dictionary) -> void:
	if bird.state == "coming" and bird.t <= 0.0:
		bird.state = "off"
		bird.uid = -1
		return
	bird.from = bird.node.position
	bird.to = bird.from + Vector3(-4.5 * signf(sin(bird.seed * 5.0)), 3.4, -2.5)
	bird.state = "going"
	bird.t = 0.0


var _spray_at := -9.0


## A few drops off whoever is washing.
func _splash(_bird_: Dictionary, at: Vector3, wash: float) -> void:
	if _spray == null:
		var m := MeshKit.new(3)
		for i in 9:
			var a := i * 2.4
			m.ball(Vector3(cos(a) * 0.13, 0.05 + 0.05 * (i % 3), sin(a) * 0.13), 0.013, Color("d6f1f6"), 5, 4)
		_spray = game.look.put(m, game.home, Vector3.ZERO, false)
	_spray_at = _time
	_spray.position = at + Vector3(0, 0.10 * wash, 0)
	_spray.rotation.y = floorf(_time * 7.0) * 1.3
	_spray.scale = Vector3.ONE * (0.6 + 0.8 * fposmod(_time * 7.0, 1.0))


func _process(_dt: float) -> void:
	if is_instance_valid(_spray):
		_spray.visible = _time - _spray_at < 0.05


# --- Bees ---------------------------------------------------------------------------------------------------------------


## Each bee goes out of the door, looks into one flower for a while, and comes home.
func _step_bees(hives: Array, day: bool) -> void:
	for uid: int in bees.keys():
		if not hives.any(func(h: Dictionary) -> bool: return int(h.uid) == uid):
			for bee: Node3D in bees[uid]:
				bee.queue_free()
			bees.erase(uid)
	for hive: Dictionary in hives:
		var uid := int(hive.uid)
		var on: bool = day and _free(uid) and hive.flowers.size() >= 2
		if on and not bees.has(uid):
			bees[uid] = range(BEES).map(func(_i: int) -> Node3D: return game.look.put_mesh(Models.bee(), game.home, Vector3.ZERO, false))
		for i in BEES if bees.has(uid) else 0:
			var bee: Node3D = bees[uid][i]
			bee.visible = on
			if on:
				_fly(bee, hive, i)


func _fly(bee: Node3D, hive: Dictionary, i: int) -> void:
	var takes := 9.0 + i * 1.3
	var round_ := _time / takes + i * 0.21
	var t := fposmod(round_, 1.0)
	var flower: Dictionary = hive.flowers[(i + int(round_)) % hive.flowers.size()]
	if t < 0.07 or not game.home.things.has(int(flower.uid)):
		bee.visible = false
		return
	var door: Vector3 = game.home.things[int(hive.uid)].transform * (Models.DOOR + Vector3(0, 0, 0.10))
	var high := PlantModels.height(flower.id, int(flower.stage))
	var bloom: Vector3 = game.home.things[int(flower.uid)].position + Vector3(0, minf(high, 1.5) + 0.06, 0)
	var about := bloom + Vector3(0.20 * sin(_time * 1.7 + i), 0.07 * sin(_time * 4.1 + i * 2.0), 0.20 * cos(_time * 1.3 + i * 1.4))
	var k := smoothstep(0.07, 0.30, t) - smoothstep(0.76, 1.0, t)
	var was := bee.position
	bee.position = door.lerp(about, k) + Vector3(0.10 * sin(_time * 3.1 + i * 3.0), 0.30, 0.10 * cos(_time * 2.7 + i)) * sin(k * PI) + Vector3(0, 0.02 * sin(_time * 9.0 + i), 0)
	var way := bee.position - was
	if way.length_squared() > 1e-7:
		bee.rotation.y = lerp_angle(bee.rotation.y, atan2(way.x, way.z), 0.2)
