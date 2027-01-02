class_name ShellRooms
extends RefCounted
## What is in the last room of the listening shell: one of these, and all of them can be heard. They go on by themselves,
## quietly, and a touch changes what they play.

const ALL := {
	"bottles": Bottles, "band": Band, "rain": Rain,
	"moon": Moon, "reader": Reader,
	"train": Train,
}
const SELDOM := ["moon", "reader"]
const RARE := ["train"]
const ODDS := [0.32, 0.10]
const DRY := 3  ## After this many everyday ones a seldom one comes by itself.
const SURE := 5  ## After so many visits, those that were never found come first.
const ROOM := "shell_room:"
const HUMS := {"bottles": [12, 14, 16], "band": [7, 12, 7, 16], "rain": [19, 16, 14], "moon": [4, 7, 11, 14], "reader": [9, 7, 4], "train": [0, 7, 0, 7]}  ## What the small shell at home makes of each.
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19]  ## In tune with everything else here.


static func kind(id: String) -> int:
	return 2 if id in RARE else int(id in SELDOM)


## The rooms somebody has found, in the order of ALL. "shell_room:moon" and so on are kept for good, unlike the list of visits.
static func heard(sim: Sim) -> Array:
	return ALL.keys().filter(func(id: String) -> bool: return sim.seen(ROOM + id))


## Never the same twice running, those heard longest ago first. The first one ever is a seldom one.
static func choose(seen: Array, left := []) -> String:
	if seen.size() >= SURE and not left.is_empty():  # Nobody has to be lucky to find them all.
		return left.pick_random()
	var luck := randf()
	var of := 2 if luck < ODDS[1] else int(luck < ODDS[1] + ODDS[0])
	var lately := seen.slice(-DRY)
	if seen.is_empty():
		of = 1
	elif lately.size() == DRY and lately.all(func(id: String) -> bool: return kind(id) == 0):
		of = maxi(of, 1)
	var last: String = seen[-1] if seen.size() else ""
	var fit := ALL.keys().filter(func(id: String) -> bool: return kind(id) == of and id != last)
	if fit.is_empty():
		fit = ALL.keys().filter(func(id: String) -> bool: return kind(id) == 0 and id != last)
	fit.shuffle()
	fit.sort_custom(func(a: String, b: String) -> bool: return seen.rfind(a) < seen.rfind(b))
	return fit.slice(0, maxi(1, ceili(fit.size() * 0.5))).pick_random()


static func make(id: String, owner: Node) -> Den:
	var one: Den = (ALL[id] as GDScript).new()
	one.it = owner
	one.still = owner.game.view.still
	one.position.y = ListeningModels.FLOOR
	one.build()
	return one


class Den extends Node3D:
	var it: Node  ## The pastime.
	var still := false
	var time := 0.0
	var spots: Array = []  ## What can be touched: [a point in here or a node, how wide].
	var glow := Vector3(0, 2.0, 0)
	var reach := 3.6

	func build() -> void:
		pass

	func live(_dt: float) -> void:
		pass

	func touch(_i: int) -> void:
		pass

	func add(id: String, to: Node3D = self, at := Vector3.ZERO, shadow := false) -> MeshInstance3D:
		return it.game.look.put_mesh(ListeningModels.piece(id), to, at, shadow)

	func hear(what: String, pitch := 1.0, loud := 0.4) -> void:
		it.sound(what, loud, pitch)

	func note(semitones: int, loud := 0.14, what := "note") -> void:
		it.sound(what, loud, pow(2.0, (semitones - 12) / 12.0))

	func calm(x: float) -> float:
		return x * (0.2 if still else 1.0)

	func spot(i: int) -> Vector3:
		var at: Variant = spots[i][0]
		return at.position + Vector3(0, float(spots[i][2]), 0) if at is Node3D else at


## Seven bottles the sea has filled to different heights. A thumb drawn along them plays them all.
class Bottles extends Den:
	var all: Array[Node3D] = []
	var rung: Array[float] = []
	var next := 3.0

	func build() -> void:
		for i in ListeningModels.BOTTLES:
			var a := (i - 3) * 0.29
			var node := add("bottle%d" % i, self, Vector3(sin(a) * 1.80, 0.0, 0.95 - cos(a) * 1.35), true)
			node.rotation.y = i * 1.3
			all.append(node)
			rung.append(9.0)
			spots.append([node, 0.36, 0.6])
			node.scale = Vector3.ONE * 0.92

	func touch(i: int) -> void:
		rung[i] = 0.0
		next = 6.0
		note(ShellRooms.SCALE[i], 0.20)
		hear("clink", 0.75 + i * 0.07, 0.10)

	func live(dt: float) -> void:
		next -= dt
		if next <= 0.0:  # A drip from the ceiling, now and then.
			next = randf_range(1.2, 3.4)
			var i := randi() % all.size()
			rung[i] = 0.25
			note(ShellRooms.SCALE[i], 0.05)
		for i in all.size():
			rung[i] += dt
			var k := exp(-rung[i] * 2.4)
			all[i].rotation.z = calm(0.09 * k * sin(rung[i] * 17.0))
			all[i].set_instance_shader_parameter("flash", k * 0.55)


## Three of them, who have been playing the same tune for years. A touch lets one of them rest, or come in again.
class Band extends Den:
	const TUNE := [0, -1, 7, -1, 4, -1, 7, 9, -1, 7, -1, 4, 2, -1, -1, -1, 0, -1, 7, -1, 12, -1, 9, 7, -1, 4, -1, 2, 0, -1, -1, -1]
	const LOW := [0, 7, 9, 7]
	const BEAT := 0.30
	var all: Array[Node3D] = []
	var plays := [true, false, false]
	var hit := [9.0, 9.0, 9.0]
	var left := 0.6
	var step_ := 0

	func build() -> void:
		for i in 3:
			var body := Node3D.new()
			add_child(body)
			body.position = Vector3([-0.95, -0.10, 1.02][i], 0.02, [0.15, -1.15, 0.2][i])
			body.rotation.y = [0.38, 0.0, -0.38][i]
			body.scale = Vector3.ONE * [1.05, 1.55, 0.95][i]
			add("player_shell%d" % i, body, Vector3.ZERO, true)
			add("player%d" % i, body, Vector3.ZERO, true)
			all.append(body)
			spots.append([body, 0.75, 0.5])
		glow = Vector3(0, 1.6, 0.6)

	func touch(i: int) -> void:
		plays[i] = not plays[i]
		hit[i] = 0.0
		hear("tap", 1.2 + i * 0.1, 0.3)

	func live(dt: float) -> void:
		left -= dt
		if left <= 0.0:
			left += BEAT
			step_ += 1
			var at := step_ % 32
			if plays[0] and at % 4 in [0, 3] and at % 8 != 7:
				hit[0] = 0.0
				hear("drum", 1.0 if at % 4 == 0 else 1.3, 0.22 if at % 4 == 0 else 0.10)
			if plays[1] and at % 4 == 0:
				hit[1] = 0.0
				note(LOW[at / 8 % 4], 0.22, "pluck")
			if plays[2] and TUNE[at] >= 0:
				hit[2] = 0.0
				note(TUNE[at] + 12, 0.13)
		for i in 3:
			hit[i] += dt
			var k := exp(-hit[i] * 7.0)
			all[i].position.y = 0.02 + calm(0.10 * k)
			all[i].rotation.z = calm(0.07 * sin(time * PI / (BEAT * 4.0) + i)) if plays[i] else 0.0
			var tucked: Node3D = all[i].get_child(1)  # Whoever rests has gone halfway in.
			tucked.position.z = lerpf(tucked.position.z, 0.0 if plays[i] else -0.16, 1.0 - exp(-dt * 5.0))


## A cloud no bigger than a sofa, raining on what grows here. A touch makes one taller or shorter, and so its note.
class Rain extends Den:
	const COUNT := 5
	var caps: Array[Node3D] = []
	var size: Array[int] = [2, 4, 1, 3, 0]
	var rung: Array[float] = []
	var drops: Array = []
	var cloud: Node3D
	var next := 0.2
	var snail: Node3D

	func build() -> void:
		cloud = add("small_cloud", self, Vector3(0, 3.55, -0.7))
		cloud.scale = Vector3.ONE * 1.12
		cloud.material_override = it.cloud_paint()
		for i in COUNT:
			caps.append(add("mushroom", self, Vector3([-1.15, -0.62, 0.08, 0.72, 1.22][i], 0, [-0.1, -1.1, 0.25, -1.0, 0.0][i]), true))
			rung.append(9.0)
			spots.append([caps[i], 0.5, 0.9])
		for i in 6:
			drops.append([add("drop"), -1.0, 0])
			drops[i][0].visible = false
		snail = add("snail", self, Vector3(-0.35, 0.02, 0.75), true)
		spots.append([snail, 0.40, 0.2])

	func high(i: int) -> float:
		return 0.62 + size[i] * 0.22

	func touch(i: int) -> void:
		if i == COUNT:
			hear("sip", 1.5, 0.3)
			return
		size[i] = (size[i] + 1) % 6
		rung[i] = 0.0
		hear("grow", 1.3, 0.25)
		note(ShellRooms.SCALE[6 - size[i]], 0.16)

	func live(dt: float) -> void:
		cloud.position = Vector3(calm(0.25 * sin(time * 0.31)), 3.55 + calm(0.06 * sin(time * 0.8)), -0.7)
		next -= dt
		if next <= 0.0:
			next = randf_range(0.28, 0.85)
			for d: Array in drops:
				if d[1] < 0.0:
					d[1] = 0.0
					d[2] = randi() % COUNT
					break
		for d: Array in drops:
			if d[1] < 0.0:
				continue
			d[1] += dt
			var cap: Node3D = caps[d[2]]
			var top := cap.scale.y * 1.03
			var y: float = 3.2 - 4.2 * d[1] * d[1]
			d[0].visible = y > top
			d[0].position = Vector3(cap.position.x, y, cap.position.z)
			if y <= top:
				d[1] = -1.0
				rung[d[2]] = 0.0
				note(ShellRooms.SCALE[6 - size[d[2]]], 0.075)
				hear("drip", 1.2, 0.08)
		for i in COUNT:
			rung[i] += dt
			var k := exp(-rung[i] * 5.0) * sin(rung[i] * 24.0)
			var tall := lerpf(caps[i].scale.y, high(i) + calm(0.10 * k), 1.0 - exp(-dt * 12.0))
			var wide := lerpf(caps[i].scale.x, 0.72 + size[i] * 0.09 - calm(0.05 * k), 1.0 - exp(-dt * 12.0))
			caps[i].scale = Vector3(wide, tall, wide)
		var way := time * 0.06
		snail.position = Vector3(sin(way) * 1.5, 0.02, 0.9 + 0.25 * cos(way * 2.0))
		snail.rotation.y = PI * 0.5 if cos(way) > 0.0 else -PI * 0.5


## The moon, or a small one. It hums. When it is touched the stars come out on the walls.
class Moon extends Den:
	var moon: Node3D
	var water := ShaderMaterial.new()
	var lit := 0.0
	var since := 99.0
	var on := false
	var hum := 0.0

	func build() -> void:
		var pool := add("pool", self, Vector3(0, 0.08, -0.35))
		pool.scale = Vector3(0.52, 1, 0.42)
		water.shader = load("res://look/shaders/moon_pool.gdshader")
		pool.material_override = water
		moon = add("moon", self)
		moon.material_override = it.cloud_paint("moon", [Color("fff6d8"), Color("f6dfa8"), Color("d9b98c"), Color("fffbe8")])
		add("moon_face", moon)
		add("moon_spots", moon).material_override = it.cloud_paint("spots", [Color("f3d49a"), Color("e6bd82"), Color("cfa273"), Color("f3d49a")])
		spots.append([moon, 1.0, 0.0])
		spots.append([Vector3(0, 0.1, 0.2), 1.0])
		reach = 4.4

	func touch(i: int) -> void:
		since = 0.0
		if i == 1:
			hear("plop", 0.8, 0.4)
			return
		on = not on
		for k in 4:
			var tween := create_tween()
			tween.tween_interval(0.22 * k)
			tween.tween_callback(note.bind([4, 7, 11, 14][k] if on else [14, 11, 7, 4][k], 0.13))

	func live(dt: float) -> void:
		since += dt
		lit = move_toward(lit, float(on), dt * 0.45)
		it.pearl.set_shader_parameter("stars", smoothstep(0.0, 1.0, lit))
		var dip := exp(-since * 1.3) * sin(since * 4.0)
		moon.position = Vector3(calm(0.16 * sin(time * 0.4)), 2.35 + calm(0.12 * sin(time * 0.65) + 0.16 * dip), -0.9)
		moon.rotation = Vector3(calm(0.05 * sin(time * 0.5)), calm(0.25 * sin(time * 0.27)), calm(0.09 * sin(time * 0.36)))
		glow = moon.position + Vector3(0, 0, 0.8)
		water.set_shader_parameter("t", time * (0.2 if still else 1.0))
		water.set_shader_parameter("since", since)
		water.set_shader_parameter("lit", lit)
		hum -= dt
		if hum <= 0.0:
			hum = randf_range(5.0, 8.0)
			note([0, 4, 7].pick_random(), 0.05)


## Somebody lives here. They are reading.
class Reader extends Den:
	var body: Node3D
	var paper: Node3D
	var lamp: Node3D
	var since := 99.0
	var times := 0
	var page := 14.0

	func build() -> void:
		var all := Node3D.new()
		add_child(all)
		all.position = Vector3(-0.22, 0, -0.9)
		all.rotation.y = -0.18
		all.scale = Vector3.ONE * 1.25
		add("chair", all, Vector3.ZERO, true)
		body = add("reader", all, Vector3.ZERO, true)
		paper = add("paper", all, Vector3(0, 0.80, 0.62), true)
		lamp = add("standard_lamp", all, Vector3(1.18, 0, -0.35), true)
		spots.append([Vector3(-0.2, 1.35, -0.2), 1.1])
		glow = Vector3(1.2, 2.35, -1.0)
		reach = 3.4

	func touch(_i: int) -> void:
		if since < 3.4:
			return
		since = 0.0
		times += 1
		hear("page", 1.0, 0.6)
		it.game.sound.effect("crab_ask", 0.9, 0.35)

	func live(dt: float) -> void:
		since += dt
		page -= dt
		if page <= 0.0 and since > 5.0:
			page = randf_range(9.0, 16.0)
			hear("page", 1.1, 0.25)
		# Down comes the paper. A look at you, a long one. Up it goes again.
		var k := smoothstep(0.0, 0.5, since) * smoothstep(3.4, 2.7, since)
		paper.position = Vector3(0, lerpf(0.92, 0.42, k), lerpf(0.60, 0.80, k))
		paper.rotation.x = lerpf(-0.10, -0.95, k) + calm(0.02 * sin(time * 1.3)) + (0.10 * sin((page - 0.4) * 9.0) * float(page < 0.4) if not still else 0.0)
		body.rotation.x = 0.04 + 0.05 * k
		body.rotation.z = 0.10 * smoothstep(1.1, 1.5, since) * smoothstep(2.9, 2.5, since) * (1.0 if times % 2 else -1.0)
		body.position.y = calm(0.012 * sin(time * 1.2))


## A railway that goes round once and is back where it began. It stops for anybody.
class Train extends Den:
	const ROUND := 2.35
	const STOP := 1.35  ## Where the platform is, in radians.
	var cars: Array[Node3D] = []
	var steam: Array = []
	var at := 0.0
	var speed := 0.0
	var waits := 0.0
	var asked := false
	var snail: Node3D
	var rides := true
	var chuff := 0.0
	var smoke := 0.0

	func build() -> void:
		scale = Vector3.ONE * 0.62
		add("track", self, Vector3(0, 0.05, -0.7), true)
		for id: String in ["engine", "wagon", "wagon"]:
			cars.append(add(id, self, Vector3.ZERO, true))
			cars[-1].scale = Vector3.ONE * 1.35
		var here := add("platform", self, Vector3(sin(STOP - 1.35) * 1.2, 0.05, -0.7 + 1.15), true)
		here.scale = Vector3.ONE * 0.92
		snail = add("snail", self, Vector3.ZERO, true)
		for i in 8:
			steam.append([it.game.look.put_mesh(SkyStringModels.piece("puff"), self, Vector3.ZERO, false), 9.0])
			steam[i][0].material_override = it.cloud_paint()
			steam[i][0].visible = false
		spots.append([cars[0], 0.75, 0.5])
		spots.append([Vector3(0, 0.8, 0.45), 0.8])
		glow = Vector3(0.5, 1.5, 0.6)

	func touch(_i: int) -> void:
		asked = true
		hear("kettle", 1.35, 0.35)
		for k in 3:
			_puff(k * 0.12)

	func _puff(late := 0.0) -> void:
		for s: Array in steam:
			if s[1] > 2.0:
				s[1] = -late
				s[0].position = cars[0].transform * Vector3(0, 0.92, 0.25)
				return

	func _on_track(a: float) -> Vector3:
		return Vector3(sin(a) * ROUND, 0.10, -0.7 + cos(a) * ROUND)

	func live(dt: float) -> void:
		var to := fposmod(-at, TAU)  # What is left to the platform, which is at 0: nearest to the player.
		var want := 0.55 if not still else 0.12
		if asked and to < 0.55:
			want = maxf(0.05, to * 1.0)
			if to < 0.04 or to > TAU - 0.03:
				want = 0.0
				speed = 0.0
				asked = false
				waits = 3.2
				hear("bell", 1.1, 0.3)
		if waits > 0.0:
			var before := waits
			waits -= dt
			want = 0.0
			if before > 1.6 and waits <= 1.6:  # On, or off.
				rides = not rides
				hear("pat", 1.2, 0.3)
			if waits <= 0.0:
				hear("kettle", 1.5, 0.18)
				at += 0.05
		speed = lerpf(speed, want, 1.0 - exp(-dt * 2.2)) if waits <= 0.0 else 0.0
		at += speed * dt
		for i in 3:
			var a := at - i * 0.43
			cars[i].position = _on_track(a) + Vector3(0, calm(0.008 * sin(time * 21.0 + i)) * minf(speed * 2.0, 1.0), 0)
			cars[i].rotation.y = a + PI * 0.5
		var seat: Vector3 = cars[1].transform * Vector3(0, 0.33, 0)
		snail.scale = Vector3.ONE * 1.2
		var there := Vector3(-0.30, 0.25, 0.42)
		snail.position = snail.position.lerp(seat if rides else there, 1.0 if rides and waits <= 0.0 else 1.0 - exp(-dt * 6.0))
		snail.rotation.y = cars[1].rotation.y if rides else 0.0
		chuff += speed * dt
		if chuff > 0.17:
			chuff = 0.0
			hear("brush", 1.7, 0.10)
			smoke += 1.0
			if int(smoke) % 2 == 0:
				_puff()
		for s: Array in steam:
			s[1] += dt
			var t: float = s[1] / 2.0
			s[0].visible = t > 0.0 and t < 1.0
			s[0].position += Vector3(0.05, 0.75, 0) * dt * float(t > 0.0)
			s[0].scale = Vector3.ONE * maxf(0.01, 0.24 * sin(clampf(t, 0.0, 1.0) * PI) * (0.6 + t))
