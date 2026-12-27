class_name SeaLife
extends RefCounted
## Everybody who came up in the cup of sea and lives in the hollow of the crab's shell since (play/pastimes/sea_room.gd).
## What is kept is state.quiet.sea_room.who: {kind: {n, place, light}}, how many came and where the first one got in.
## Nobody needs feeding, nobody is lost, and there is no number to reach. The kinds are those of cup_scenes.gd that are
## somebody, and the measures are metres in the room, see look/models/sea_room_models.gd.

## How many of each are ever drawn. More may come, and are welcome, but it stays a sea and not a crowd.
const MOST := {"shrimps": 2, "fish": 3, "hermit": 2, "seahorse": 2, "octopus": 1, "school": 3, "whale": 1, "jelly": 3, "plankton": 3, "turtle": 2, "dragon": 2, "nautilus": 1, "village": 1}
const CLASSES := {"shrimps": Shrimp, "fish": Fish, "hermit": Hermit, "seahorse": SeaHorse, "octopus": Octopus, "school": School, "whale": Whale, "jelly": Jelly,
		"turtle": Turtle, "dragon": Dragon, "nautilus": Nautilus, "village": Village}
const EACH := {"shrimps": 2}  ## Two of them came in one cup.
const AT_ONCE := 12  ## Fish from ashore in the sea,
const SPRING := 6  ## and in the spring.
const HAULED := 1.3  ## Whoever was carried home in both arms is larger than anybody else.
const FRONT := -1.45  ## As near to the water's face as anybody swims by themselves,
const FAR := -4.4  ## and as far back.

static var dice := RandomNumberGenerator.new()  ## Their own, so that what they do by themselves changes nothing else.


# --- Who has come -----------------------------------------------------------------------------------------------------


static func stays(id: String) -> bool:
	return MOST.has(id) or Fishing.is_fish(id)


static func who(sim: Sim) -> Dictionary:
	var part := Calm.part(sim, "sea_room")
	if not part.get("who") is Dictionary:
		part.who = {}
	return part.who


## Homes from before there was a room for them: whoever got in the cup then has been down here all along. Once only.
static func remember(sim: Sim) -> void:
	var part := Calm.part(sim, "sea_room")
	if part.get("remembered", false):
		return
	part.remembered = true
	var cup: Dictionary = Calm.of(sim).get("cup", {})
	var seen: Variant = cup.get("seen", [])
	if not seen is Array:
		return
	var list: Array = seen.duplicate()
	if cup.get("scene", "") != "" and not list.is_empty() and list[-1] == cup.scene:
		list.pop_back()  # Still in the cup.
	for id: Variant in list:
		if id is String and stays(id):
			let_in(sim, id)


## Somebody goes down. `place` and `light` are kept for the first of a kind. Returns whether that is who it was.
static func let_in(sim: Sim, id: String, place := "", light := "") -> bool:
	var all := who(sim)
	var first := not all.get(id) is Dictionary
	if first:
		all[id] = {"n": 0, "place": place, "light": light}
	all[id].n = int(all[id].get("n", 0)) + 1
	sim.dirty = true
	return first


## How many of a kind are drawn.
static func shown(sim: Sim, id: String) -> int:
	var one: Variant = who(sim).get(id)
	return 0 if not one is Dictionary or not stays(id) else clampi(int(one.get("n", 1)), 1, MOST.get(id, 2))


static func is_empty(sim: Sim) -> bool:
	return not who(sim).keys().any(stays)


## Those who were caught ashore and are drawn, one of each kind first and then a second while there is room: [[id, which]].
## `fresh` says which water: those from a river or a pool live in the spring and not in the sea.
static func caught(sim: Sim, fresh: bool) -> Array:
	var ids := who(sim).keys().filter(func(id: String) -> bool: return Fishing.is_fish(id) and Wildlife.all()[id].caught.get("fresh", false) == fresh)
	var out := ids.map(func(id: String) -> Array: return [id, 0])
	out.append_array(ids.filter(func(id: String) -> bool: return shown(sim, id) > 1).map(func(id: String) -> Array: return [id, 1]))
	return out.slice(0, SPRING if fresh else AT_ONCE)


static func make(id: String, n: int, room: Node) -> Living:
	var one: Living = Caught.new() if Fishing.is_fish(id) else (CLASSES[id] as GDScript).new()
	one.room = room
	one.id = id
	one.number = n
	one.time = n * 7.3
	one.build()
	return one


# --- What they have in common -----------------------------------------------------------------------------------------


class Living extends Node3D:
	var room: Node  ## The pastime, for its paint, its finger and its sounds.
	var id := ""
	var number := 0
	var time := 0.0
	var speed := Vector3.ZERO
	var goal := Vector3.ZERO
	var wait := 0.0
	var big := 0.5  ## Metres to one measure of the model.
	var wide := 0.5  ## How far from its middle a touch still finds it.
	var pace := 0.5
	var low := 1.5
	var high := 6.1
	var bold := 0.0  ## Above 0 it comes to a finger, below 0 it keeps away from one.
	var here := 0.0  ## Seconds it still stays close to be looked at.
	var beat := 0.0
	var _yaw := 0.0

	func build() -> void:
		pass

	func live(dt: float) -> void:
		swim(dt)

	## It has been touched.
	func touched() -> void:
		here = 6.0

	func add(piece: String, to: Node3D = self, at := Vector3.ZERO) -> MeshInstance3D:
		var node: MeshInstance3D = room.game.look.put_mesh(SeaCupModels.piece(piece), to, at, false)
		node.material_override = room.paint
		return node

	func still() -> bool:
		return room.game.view.still

	## How far from the middle there is room, that far back.
	static func side(z: float) -> float:
		return 1.45 + 0.16 * (SeaRoomModels.FACE - z)

	func somewhere() -> Vector3:
		var z := SeaLife.dice.randf_range(FAR, FRONT)
		return Vector3(SeaLife.dice.randf_range(-1.0, 1.0) * side(z), SeaLife.dice.randf_range(low, high), z)

	func within(at: Vector3) -> Vector3:
		var z := clampf(at.z, FAR - 0.4, FRONT + 0.45)
		return Vector3(clampf(at.x, -side(z), side(z)), maxf(at.y, SeaRoomModels.bed_at(at.x, z) + 0.15), z)

	static func near(rate: float, dt: float) -> float:
		return 1.0 - exp(-rate * dt)

	## Somewhere, unhurried, then somewhere else. A finger on the water is worth a visit, or a reason to go round it.
	func swim(dt: float) -> void:
		wait -= dt
		here = maxf(0.0, here - dt)
		if wait <= 0.0 or position.distance_to(goal) < 0.4:
			wait = SeaLife.dice.randf_range(5.0, 11.0)
			goal = somewhere()
		var to := goal
		var go := pace
		var finger: Vector3 = room.finger
		if here > 0.0:  # Close by, a little to one side.
			to = Vector3(0.35 * sin(time * 0.5), clampf(position.y, 2.0, 4.6), FRONT + 0.25)
			go = pace * 1.2
		elif finger.is_finite():
			var off := position - finger
			if bold > 0.0 and off.length() < bold:
				to = finger + off.normalized() * wide * 0.9 + Vector3(0, 0, -0.35)
				go = pace * 1.9
			elif bold < 0.0 and off.length() < -bold:
				to = position + Vector3(off.x, off.y, -0.4).normalized() * 1.2
				go = pace * 2.4
		speed = speed.lerp((within(to) - position).limit_length(1.0) * go, near(1.6, dt))
		position = within(position + speed * dt)
		beat += dt * (2.0 + 5.0 * speed.length() / maxf(pace, 0.1))
		steer(dt)

	## Turned the way it goes, a little towards whoever is looking.
	func steer(dt: float) -> void:
		var flat := Vector3(speed.x, 0, speed.z * 0.6)
		if here > 0.0 and speed.length() < pace * 0.35:
			_yaw = lerp_angle(_yaw, 0.55 * signf(sin(time * 0.35)) + 0.2, near(1.5, dt))
		elif flat.length() > 0.03:
			_yaw = lerp_angle(_yaw, atan2(flat.x, flat.z + 0.12), near(2.4, dt))
		rotation = Vector3(clampf(-speed.y * 0.5, -0.45, 0.45), _yaw, 0.04 * sin(time * 0.9))


# --- Those that swim about ----------------------------------------------------------------------------------------------


class Fish extends Living:
	var tail: Node3D
	var body: Node3D

	func build() -> void:
		big = [1.25, 0.90, 1.05][number]
		wide = 0.42
		pace = 0.62
		bold = 3.2
		body = add("fish")
		tail = add("fish_tail", body, Vector3(0, 0, -0.31))
		scale = Vector3.ONE * big

	func live(dt: float) -> void:
		swim(dt)
		tail.rotation.y = sin(beat * 1.5) * 0.45
		body.rotation.y = -sin(beat * 1.5 + 0.4) * 0.10
		scale = Vector3.ONE * big


## Somebody who was caught ashore and came home in the bucket.
class Caught extends Living:
	var body: Animal
	var fresh := false

	func build() -> void:
		var about: Dictionary = Wildlife.all()[id].caught
		fresh = about.get("fresh", false)
		var long := clampf(0.26 + float(about.cm[1]) * 0.0062, 0.34, 1.05) * (1.0 - 0.16 * number) * (HAULED if number == 0 and Fishing.of(room.game.sim).hauled.has(id) else 1.0)
		big = long / FishKit.UNIT
		wide = maxf(long * 0.55, 0.30)
		pace = 0.40 + 0.22 * fposmod(hash(id) * 0.013, 1.0)
		bold = 2.6
		if id in ["dusky_flathead", "sand_whiting", "flounder", "red_morwong", "green_moray", "frillgoby", "jumping_blenny", "purple_gudgeon", "blue_devil", "dumpling_squid"]:
			low = 1.0
			high = 2.4
		body = Animal.make(room.game.look, id)
		body.material_override = room.dry_paint() if fresh else room.paint
		body.play("go")
		add_child(body)
		if fresh:
			big *= 0.62
			wide *= 0.7
			beat = number * PI + float(hash(id) % 100) * 0.063

	func live(dt: float) -> void:
		if fresh:  # Round and round in the spring, each at its own depth and pace.
			here = maxf(0.0, here - dt)
			beat += dt * pace * (1.1 if here <= 0.0 else 0.5)
			var r := 0.17 + 0.15 * fposmod(hash(id) * 0.037 + number * 0.5, 1.0)
			position = SeaRoomModels.SPRING + Vector3(cos(beat) * r * 1.15, SeaRoomModels.SPRING_DEEP + 0.012 * sin(time), sin(beat) * r)
			rotation = Vector3(0, atan2(-sin(beat), cos(beat)), 0)
		else:
			swim(dt)
		body.pace = speed.length()
		body.step(dt)
		scale = Vector3.ONE * big


class Turtle extends Living:
	var oars: Array[Node3D] = []

	func build() -> void:
		big = [1.55, 0.95][number]
		wide = 0.75
		pace = 0.34
		low = 2.4
		bold = 2.6
		add("turtle")
		for s: float in [1.0, -1.0]:
			var oar := add("turtle_oar", self, Vector3(s * 0.24, -0.02, 0.22))
			oar.scale.x = s
			oars.append(oar)

	func live(dt: float) -> void:
		swim(dt)
		var row := beat * 0.42
		for i in 2:
			var s := 1.0 if i == 0 else -1.0
			oars[i].rotation = Vector3(0.25 * cos(row), -s * 0.40 * sin(row), -s * (0.12 + 0.60 * sin(row + 0.8)))
		rotation.x -= 0.18  # Tipped so that the pattern on its back shows.
		rotation.z += 0.32 * cos(_yaw - PI * 0.5) * 0.6
		scale = Vector3.ONE * big


## About as long as a bath, down here. It goes round, says something very low, and goes round again.
class Whale extends Living:
	var tail: Node3D
	var said := 0.0

	func build() -> void:
		big = 2.15
		wide = 1.1
		pace = 0.30
		low = 3.8
		high = 5.8
		bold = 1.6
		add("whale")
		tail = add("whale_tail", self, Vector3(0, 0.10, -0.56))

	func somewhere() -> Vector3:
		return Vector3((1.0 if position.x < 0.0 else -1.0) * SeaLife.dice.randf_range(1.0, 1.9), SeaLife.dice.randf_range(low, high), SeaLife.dice.randf_range(-4.2, -2.8))

	func touched() -> void:
		super()
		if said <= 0.0:
			said = 8.0
			room.game.sound.effect("whale", 1.7, 0.22)

	func live(dt: float) -> void:
		said -= dt
		swim(dt)
		position.z = minf(position.z, -2.1)
		tail.rotation.x = 0.30 * sin(time * 1.6)
		rotation.x += 0.05 * sin(time * 1.6 - 0.8)
		scale = Vector3.ONE * big


class Nautilus extends Living:
	var lamps: Array[Node3D] = []
	var arms: Node3D
	var lit := 0.0
	var on := false

	func build() -> void:
		big = 1.5
		wide = 0.62
		pace = 0.17
		low = 2.6
		high = 5.4
		add("nautilus")
		arms = add("nautilus_arms", self, Vector3(0, -0.262, 0.10))
		for i in 7:
			lamps.append(add("nautilus_lamp", self, SeaCupModels.lamp_of_nautilus(i)))

	func touched() -> void:
		super()
		on = not on

	func live(dt: float) -> void:
		swim(dt)
		var before := lit
		lit = move_toward(lit, 7.0 * float(on or room.day < 0.4), dt * 3.0)
		if on and int(before) < int(lit):
			room.note([12, 16, 19, 21, 24, 28, 31][mini(int(before), 6)], 0.14)
		for i in 7:
			var k := clampf(lit - i, 0.0, 1.0)
			lamps[i].visible = k > 0.02
			lamps[i].scale = Vector3.ONE * lerpf(0.35, 1.0, k) * (1.0 + 0.06 * sin(time * 2.0 + i))
		arms.rotation = Vector3(0.06 * sin(time * 1.3), 0.08 * sin(time * 0.9), 0)
		rotation = Vector3(0.10 * sin(time * 0.7), lerpf(1.05, 1.9, 0.5 + 0.5 * sin(time * 0.13)), 0.05 * sin(time * 0.6))  # Side-on, so its rooms show.
		scale = Vector3.ONE * big


## Each beat of the bell is a push, and then it sinks again.
class Jelly extends Living:
	var bell: Node3D
	var arms: Node3D
	var turn := 0.0

	func build() -> void:
		big = [1.15, 0.72, 0.55][number]
		wide = 0.62
		low = 2.2
		high = 6.0
		bell = add("jelly")
		arms = add("jelly_arms")

	func live(dt: float) -> void:
		here = maxf(0.0, here - dt)
		wait -= dt
		if wait <= 0.0:
			wait = SeaLife.dice.randf_range(12.0, 20.0)
			goal = somewhere()
		var to := Vector3(goal.x, goal.y, goal.z) if here <= 0.0 else Vector3(0, 3.4, FRONT)
		var before := beat
		beat += dt * (0.34 + 0.10 * float(here > 0.0)) * (1.0 if to.y > position.y - 0.3 else 0.6)
		if int(beat) != int(before):
			speed += Vector3((to.x - position.x) * 0.10, 0.52, (to.z - position.z) * 0.10)
		speed *= exp(-dt * 0.9)
		speed.y -= dt * 0.13
		position = within(position + speed * dt)
		position.y = clampf(position.y, low - 0.4, high + 0.3)
		var t := fmod(beat, 1.0)
		var squeeze := smoothstep(0.0, 0.22, t) * smoothstep(1.0, 0.30, t)
		bell.scale = Vector3(1.0 - 0.20 * squeeze, 1.0 + 0.22 * squeeze, 1.0 - 0.20 * squeeze)
		arms.scale = Vector3(1.0 - 0.28 * squeeze, 1.0 + 0.16 * squeeze, 1.0 - 0.28 * squeeze)
		turn += dt * 0.08
		rotation = Vector3(0.10 * sin(time * 0.4), turn, clampf(-speed.x * 0.8, -0.35, 0.35))
		scale = Vector3.ONE * big


## Small and silver, all going the same way. They part round a finger and close again behind it.
class School extends Living:
	const COUNT := 18
	var many := MultiMeshInstance3D.new()
	var at: Array[Vector3] = []
	var go: Array[Vector3] = []
	var yaw: Array[float] = []

	func build() -> void:
		wide = 0.7
		pace = 0.8
		many.multimesh = MultiMesh.new()
		many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		many.multimesh.mesh = SeaCupModels.piece("silver")
		many.multimesh.instance_count = COUNT
		many.material_override = room.paint
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		many.custom_aabb = AABB(Vector3(-4, 0, -7), Vector3(8, 9, 7))
		many.top_level = true
		add_child(many)
		for i in COUNT:
			at.append(Vector3.INF)
			go.append(Vector3.ZERO)
			yaw.append(0.0)

	func live(dt: float) -> void:
		var a := time * 0.30 + number * 2.1
		here = maxf(0.0, here - dt)
		position = Vector3(sin(a) * 1.05, 3.9 + number * 0.6 + 1.1 * sin(a * 0.63 + number), -2.9 + 1.0 * cos(a))
		if here > 0.0:
			position.z = lerpf(position.z, FRONT, 0.6)
		many.global_transform = room.space()
		var finger: Vector3 = room.finger
		for i in COUNT:
			var b := i * 2.4
			var own := Vector3(cos(b) * 0.95, sin(b * 1.7) * 0.42, sin(b) * 0.6) * (0.22 + 0.17 * sqrt(i + 0.5))
			if not at[i].is_finite():
				at[i] = position + own
			var want := (position + own - at[i]) * 1.6
			if finger.is_finite():
				var off := Vector2(at[i].x - finger.x, at[i].y - finger.y)
				var push := off.normalized() * 5.0 * smoothstep(1.3, 0.2, off.length())
				want += Vector3(push.x, push.y, -0.3 * push.length())
			go[i] = go[i].lerp(want.limit_length(2.6), near(3.0, dt))
			at[i] = within(at[i] + go[i] * dt)
			yaw[i] = lerp_angle(yaw[i], atan2(go[i].x, go[i].z), near(5.0, dt))
			var wag := 0.18 * sin(time * 11.0 + i)
			many.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(clampf(-go[i].y * 0.4, -0.5, 0.5), yaw[i] + wag, 0)).scaled(Vector3.ONE * (1.05 + 0.12 * (i % 3))), at[i]))


# --- Those that keep to something ---------------------------------------------------------------------------------------


## Upright beside the weed, with its tail round it. It bows to a finger, and lets go only to change places.
class SeaHorse extends Living:
	const HOLDS := [Vector3(-1.45, 2.0, -1.75), Vector3(1.55, 2.3, -2.2), Vector3(-1.75, 2.9, -2.0), Vector3(1.05, 1.55, -1.7)]
	var bow := 0.0
	var turn := 0.0

	func build() -> void:
		big = [1.15, 0.78][number]
		wide = 0.45
		add("seahorse", self, Vector3(0, 0.30, 0))
		position = HOLDS[number]
		goal = position
		wait = 25.0 + number * 9.0

	func live(dt: float) -> void:
		wait -= dt
		here = maxf(0.0, here - dt)
		if wait <= 0.0:
			wait = SeaLife.dice.randf_range(25.0, 45.0)
			goal = HOLDS[SeaLife.dice.randi_range(0, HOLDS.size() - 1)]
		var to := goal if here <= 0.0 else Vector3(goal.x * 0.45, goal.y + 0.2, FRONT + 0.2)
		speed = speed.lerp((to - position).limit_length(0.8) * 0.45, near(1.2, dt))
		position += speed * dt
		bow = move_toward(bow, float(here > 3.5), dt * 1.2)
		turn = lerp_angle(turn, 0.75 * signf(-goal.x) + 0.5 * sin(time * 0.3 + number), near(1.2, dt))
		rotation = Vector3(0.05 * sin(time * 1.1) + 0.40 * smoothstep(0.0, 1.0, bow), turn, 0.08 * sin(time * 0.7))
		position.y += dt * 0.05 * cos(time * 0.8)
		scale = Vector3.ONE * big


class Dragon extends Living:
	func build() -> void:
		big = [1.35, 0.95][number]
		wide = 0.62
		pace = 0.14
		low = 1.7
		high = 3.4
		add("dragon")

	func live(dt: float) -> void:
		swim(dt)
		rotation = Vector3(0.05 * sin(time * 1.1), lerp_angle(rotation.y, PI * 0.5 * (1.0 if speed.x >= 0.0 else -1.0) * 0.86, near(0.8, dt)), 0.10 * sin(time * 0.75))  # Side-on, or nobody would see the leaves.
		scale = Vector3.ONE * big


## On its rock. After a while it is on another one, and nobody saw it go but you.
class Octopus extends Living:
	const ROCKS := [Vector3(1.25, 1.02, -1.95), Vector3(-1.15, 1.35, -2.55), Vector3(0.35, 1.72, -4.1)]
	var at := 0
	var from := Vector3.ZERO
	var t := 9.0
	var turn := 0.0

	func build() -> void:
		big = 1.12
		wide = 0.62
		var skin: ShaderMaterial = room.skin()
		add("octopus").material_override = skin
		var eyes: MeshInstance3D = room.game.look.put_mesh(SeaCupModels.octopus_eyes(), self, Vector3.ZERO, false)
		eyes.material_override = room.paint
		position = ROCKS[0]
		wait = 30.0

	func touched() -> void:
		super()
		wait = minf(wait, 6.5)

	func live(dt: float) -> void:
		wait -= dt
		here = maxf(0.0, here - dt)
		t += dt
		if wait <= 0.0 and here <= 0.0:
			wait = SeaLife.dice.randf_range(28.0, 50.0)
			from = position
			at = (at + SeaLife.dice.randi_range(1, 2)) % ROCKS.size()
			t = 0.0
		var to: Vector3 = ROCKS[at]
		var k := smoothstep(0.0, 3.4, t)
		if k < 1.0:  # Bag first, with the arms drawn out behind.
			position = from.lerp(to, k) + Vector3(0, 1.1 * sin(k * PI), 0.3 * sin(k * PI))
		else:
			position = position.lerp(to + Vector3(0, 0.03 * sin(time * 0.75), 0.25 * float(here > 0.0)), near(2.0, dt))
		var pulse := sin(k * PI) * (0.5 + 0.5 * sin(t * 6.0)) if k < 1.0 else 0.0
		var breath := 0.5 + 0.5 * sin(time * 1.5)
		scale = Vector3(1.0 + 0.04 * breath - 0.35 * pulse, 1.0 + 0.07 * (1.0 - breath) + 0.40 * pulse, 1.0 + 0.04 * breath - 0.35 * pulse) * big
		var finger: Vector3 = room.finger
		var look := finger.x - position.x if finger.is_finite() else -position.x
		turn = lerp_angle(turn, clampf(look * 0.5, -0.9, 0.9), near(1.6, dt))
		rotation = Vector3(0.45, turn, 0.05 * sin(time * 0.6))


class Shrimp extends Living:
	var hop := 9.0
	var from := Vector3.ZERO

	func build() -> void:
		big = 0.52 - 0.06 * (number % 2)
		wide = 0.34
		add("shrimp")
		position = Vector3(0.15 + number * 0.55, 0, -1.25 - number * 0.45)
		goal = position
		wait = 2.0 + number * 1.7

	func touched() -> void:
		super()
		_hop(Vector3(position.x + (1.0 if position.x < 0.4 else -1.0) * SeaLife.dice.randf_range(0.6, 1.0), 0, position.z))
		room.game.sound.effect("tap", 1.9, 0.25)

	func _hop(to: Vector3) -> void:
		from = position
		goal = Vector3(clampf(to.x, -1.3, 1.5), 0, clampf(to.z, -2.4, -1.05))
		hop = 0.0

	func live(dt: float) -> void:
		hop += dt
		wait -= dt
		here = maxf(0.0, here - dt)
		var way := goal - position
		way.y = 0.0
		var up := 0.0
		if hop < 0.7:
			var k := hop / 0.7
			position = from.lerp(goal, k)
			up = sin(k * PI) * 0.75
		else:
			if wait <= 0.0:
				wait = SeaLife.dice.randf_range(3.0, 8.0)
				goal = Vector3(clampf(position.x + SeaLife.dice.randf_range(-0.7, 0.7), -1.3, 1.5), 0, clampf(position.z + SeaLife.dice.randf_range(-0.4, 0.4), -2.4, -1.05))
			position += way.limit_length(0.22 * dt)
		position.y = SeaRoomModels.bed_at(position.x, position.z) + 0.09 + up + 0.008 * sin(time * 11.0) * float(way.length() > 0.05)
		if way.length() > 0.05:
			_yaw = lerp_angle(_yaw, atan2(way.x, way.z), near(5.0, dt))
		rotation = Vector3(-0.5 * up, _yaw, 0)
		scale = Vector3.ONE * big


## It goes indoors when it is touched, and has a look before it comes out.
class Hermit extends Living:
	var crab: Node3D
	var out := 1.0

	func build() -> void:
		big = [0.66, 0.46][number]
		wide = 0.32
		add("pea_shell")
		crab = add("pea_crab")
		position = Vector3(-0.55 - 0.4 * number, 0, -1.15 - 0.5 * number)
		goal = position
		wait = 3.0

	func live(dt: float) -> void:
		wait -= dt
		here = maxf(0.0, here - dt)
		out = move_toward(out, float(here < 3.5), dt * (0.8 if here < 3.5 else 5.0))
		if wait <= 0.0:
			wait = SeaLife.dice.randf_range(5.0, 12.0)
			goal = Vector3(SeaLife.dice.randf_range(-1.35, 1.2), 0, SeaLife.dice.randf_range(-2.3, -1.05))
		var way := Vector3(goal.x - position.x, 0, goal.z - position.z)
		var walks := way.length() > 0.05 and out > 0.95 and here <= 0.0
		if walks:
			position += way.normalized() * 0.13 * dt
			_yaw = lerp_angle(_yaw, atan2(way.x, way.z), near(2.0, dt))
		elif out > 0.5:
			_yaw = lerp_angle(_yaw, 0.3 * sin(time * 0.4), near(1.5, dt))
		var k := smoothstep(0.0, 1.0, out)
		crab.position = Vector3(0, 0.02 + 0.02 * k, lerpf(-0.16, 0.13, k))
		crab.scale = Vector3.ONE * lerpf(0.72, 1.0, k)
		crab.visible = out > 0.02
		position.y = SeaRoomModels.bed_at(position.x, position.z) + 0.07
		rotation = Vector3(0, _yaw, 0.05 * sin(time * 12.0) * float(walks))
		scale = Vector3.ONE * big


## A street on the sand, far back. Somebody is in.
class Village extends Living:
	var lights: Array[Node3D] = []
	var on := 1
	var next := 0.0

	func build() -> void:
		big = 1.25
		wide = 0.95
		add("village")
		for i in 5:
			lights.append(add("village_light%d" % i))
		position = Vector3(-0.80, SeaRoomModels.bed_at(-0.80, -3.10) - 0.04, -3.10)
		scale = Vector3.ONE * big
		rotation.y = 0.25

	func touched() -> void:
		super()
		on = 1 if on == 5 else 5
		next = 0.0

	func live(dt: float) -> void:
		next -= dt
		var want := 5 if room.day < 0.4 else on
		var lit := lights.filter(func(l: Node3D) -> bool: return l.visible).size()
		if next <= 0.0 and lit != want:
			next = 0.45
			lights[mini(lit, 4) if lit < want else lit - 1].visible = lit < want
			if lit < want and here > 0.0:
				room.note([12, 16, 19, 24, 28][lit], 0.12)
		here = maxf(0.0, here - dt)
