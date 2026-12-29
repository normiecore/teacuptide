extends HomeShelves
## What the mended finds do once they stand at home. See core/sea_finds.gd. What is in them is drawn by
## look/models/home/finds_kept.gd, and whatever one keeps in the bottle, the tin or the boots is in core/holds.gd.

const Kept := preload("res://look/models/home/finds_kept.gd")
const NEAR_FIRE := 2.6  ## Metres from a lit fire at which a kettle boils.
const FIRES := ["fire_ring", "stove", "fire_bowl", "bread_oven"]
const BOILS := 3.2  ## Seconds, and then
const POURS := 1.3
const PUFFS := 4
const TEA := Color("dfeeee")
const WALKS := 9.0  ## Seconds the wind-up crab goes for, and how often round.
const ROUNDS := 2.0
const WIDE := 0.40  ## Half as wide as the way it goes.
const FOLLOW := 4.5  ## Metres from which small crabs come along, and how many.
const MOST := 3
const SNOWS := 14.0
const MOVES_IN := 240.0  ## Seconds until a frog finds a helmet full of water, if there hasn't been another visit first.
const DIAL := {"shower": 0.40, "cloudy": 0.0, "mist": -0.35, "breeze": -0.75, "clear": -1.15}  ## How far the hand is turned for each, between the storm on the left and the sun on the right.
const LOOKS_AHEAD := 14  ## Hours.
const LIVE := ["weather_glass", "ship_compass", "diver_helmet", "washed_radio"]
const BOX := {"beat": 0.25, "bar": 6, "feel": "box", "tune": "7:1 12:1 16:1 14:2 12:1|9:1 12:1 17:1 16:3|7:1 12:1 16:1 19:2 16:1|14:1 16:1 14:1 11:3|7:1 12:1 16:1 14:2 12:1|9:1 12:1 17:1 21:3|19:1 16:1 12:1 14:2 11:1|12:6",
	"under": [[0], [5], [0], [7], [0], [5], [7], [0]]}
const SQUEEZED := {"beat": 0.30, "bar": 4, "feel": "slow", "tune": "0:1 4:1 7:1 4:1|9:2 7:1 r:1|5:1 9:1 12:1 9:1|7:3 r:1|0:1 4:1 7:1 12:1|11:1 9:1 7:2|5:1 4:1 2:1 7:1|0:3 r:1",
	"under": [[-12, 0, 4], [-7, 0, 5], [-7, 0, 5], [-12, 0, 4], [-12, 0, 4], [-5, 2, 5], [-5, 2, 5], [-12, 0, 4]]}

var _time := 0.0
var _count := 0.0
var _visit := -1
var _live := []  ## Those of LIVE that stand here, looked for once a second.
var _filled := {}  ## Helmets with water and nobody in them, uid to how many seconds ago they were filled.
var _boil := {}  ## The kettle that is on: {uid, t, poured, puffs, cup}.
var _walk := {}  ## The wind-up crab on its way: {uid, t, middle, from, wide, pals, ring, ask}.
var _snow := {}  ## Globes in which it snows, uid to seconds left.
var _turning := {}  ## A globe being turned over: {uid, t}.
var _swing := {}  ## Hands and needles still swinging after a touch, and how much.
var _reads := {}  ## Where each weather glass points.
var _tune := {}  ## What was wound up or squeezed last: {uid, left, bar}.


func slots_of(id: String) -> Array:
	return Kept.SLOTS.get(id, [])


func words_for(id: String) -> Dictionary:
	if id == "washed_tin":
		return {"choose": "tin_choose", "none": "tin_none", "full": "tin_full", "no": "tin_no"}
	return {"choose": "flower_choose", "none": "flower_none", "rest": "flower_rest", "full": "flower_full", "no": "flower_no"}


## The tin takes a find as well as something picked.
func _choices(thing: Dictionary) -> Array:
	var out := super(thing)
	if thing.id == "washed_tin":
		out = game.sim.state.bag.keepsakes.map(func(id: String) -> Array: return ["keepsake", id]) + out
	return out


func touch(thing: Dictionary, at: Vector2) -> bool:
	match thing.id:
		"washed_bottle", "diver_boots": touch_places(thing, at)
		"washed_tin":
			game.sound.effect("lid", 1.2, 0.5)
			touch_places(thing, at)
		"washed_jar", "ship_lamp":
			game.sound.effect("lamp_on" if game.sim.switch(thing) else "lamp_off", 1.1 if thing.id == "washed_jar" else 0.95, 0.9)
			game.buzz(0.15)
			game.home.refresh()
			used(thing)
			if game.sim.is_on(thing):
				_once("jar" if thing.id == "washed_jar" else "lamp_" + str(own(thing, "pane", "glass")))
		"diver_helmet": _at_helmet(thing)
		"copper_kettle":
			if _boil.is_empty():
				go_to(thing, _put_on.bind(thing))
		"clockwork_crab":
			if _walk.get("uid", -1) != int(thing.uid):
				go_to(thing, _wind.bind(thing))
		"sea_globe": go_to(thing, _turn_over.bind(thing))
		"musical_box", "concertina": _music(thing)
		"weather_glass": _read_glass(thing)
		"ship_compass": _read_compass(thing)
		"washed_radio":
			used(thing)
			game.sound.effect("tap", 1.2, 0.5)
			game.together.radio.pages.open()
		"ship_anchor": go_to(thing, _ring.bind(thing))
		"figurehead": _look_up_at(thing)
		_: return false
	return true


## Words that are only news once.
func _once(key: String, seconds := 4.5) -> void:
	if not game.sim.seen("said:find_" + key):
		game.sim.mark_seen("said:find_" + key)
		say(key, seconds)


## What was kept in it goes back first, and the water goes. A frog that lived there knows the way back.
func put_away(thing: Dictionary) -> void:
	_stop(int(thing.uid), false)
	Holds.clear(game.sim, thing)
	if thing.id == "diver_helmet" and thing.get("look") is Dictionary:
		thing.look.erase("water")
		thing.look.erase("since")


func new_home() -> void:
	for all: Dictionary in [_filled, _boil, _walk, _snow, _turning, _swing, _reads, _tune]:
		all.clear()
	_live = []
	_count = 0.0
	_visit = -1


func finish() -> void:
	for all: Dictionary in [_boil, _walk, _turning]:
		if not all.is_empty():
			_stop(int(all.uid))
	_filled.clear()
	_snow.clear()
	_tune.clear()
	_count = 0.0


## Whatever this thing was in the middle of is over, and it stands where it stood.
func _stop(uid: int, down := true) -> void:
	if _boil.get("uid", -1) == uid:
		for node: Variant in _boil.puffs + [_boil.cup]:
			if is_instance_valid(node):
				node.queue_free()
	for all: Dictionary in [_boil, _walk, _turning]:
		if all.get("uid", -1) == uid:
			if is_instance_valid(all.shade):
				all.shade.queue_free()
			all.clear()
			if down and game.home.things.has(uid) and not game.hands.holds(uid):
				var rest: Transform3D = game.home.rest_of(game.sim.by_uid(uid))
				game.home.things[uid].position = rest.origin
				game.home.things[uid].rotation = Vector3(0, rest.basis.get_euler().y, 0)
				game.home.hold(uid, false)
				game.home.refresh()
	for all: Dictionary in [_filled, _snow, _swing, _reads]:
		all.erase(uid)
	if _tune.get("uid", -1) == uid:
		_tune.clear()


## Takes a thing in hand for a while. It keeps the shade it stands in, which goes along with it.
func _take(uid: int) -> Contact:
	game.home.hold(uid, true)
	var shade := Contact.new()
	shade.add_thing(Transform3D.IDENTITY, game.sim.by_uid(uid).id, -1)
	shade.finish()
	game.home.add_child(shade)
	shade.transform = game.home.rest_of(game.sim.by_uid(uid))
	return shade


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	_count -= dt
	if _count <= 0.0:
		_count = 1.0
		_look_round()
	for thing: Dictionary in _live:
		if game.home.things.has(int(thing.uid)):
			_animate(thing, dt)
	if not _boil.is_empty():
		_step_kettle(dt)
	if not _walk.is_empty():
		_step_walk(dt)
	if not _turning.is_empty():
		_step_turn(dt)
	if not _snow.is_empty():
		_step_snow(dt)
	if not _tune.is_empty():
		_step_tune(dt)


## Once a second.
func _look_round() -> void:
	_live = game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in LIVE) if game.shore == null else []
	var visit := int(game.sim.state.visit.number)
	var came := visit != _visit  # The game has just been opened, and nobody has had time to look.
	_visit = visit
	for thing: Dictionary in _live:
		if thing.id == "diver_helmet" and own(thing, "water", false) and not own(thing, "frog", false):
			var uid := int(thing.uid)
			_filled[uid] = _filled.get(uid, 0.0) + 1.0
			if (int(own(thing, "since", 0)) != visit or _filled[uid] >= MOVES_IN) and (came or not _is_seen(thing)):
				_filled.erase(uid)
				keep(thing, "frog", true)


func _is_seen(thing: Dictionary) -> bool:
	var node := node_of(thing)
	return node != null and game.mode == game.Mode.HOME and not game.hud.is_open() and game.view.is_position_in_frustum(node.global_position + Vector3(0, 0.25, 0))


func _animate(thing: Dictionary, dt: float) -> void:
	var uid := int(thing.uid)
	match thing.id:
		"diver_helmet":
			var hall := part_of(thing, "frog")
			if hall:
				var frog: Animal = hall.get_child(0)
				frog.glad = maxf(0.0, frog.glad - dt)
				frog.play("habit" if frog.glad > 0.0 or fmod(frog.clock, 26.0) > 19.0 else "rest")  # It has no room to climb, as it does elsewhere when it is pleased.
				var person: Vector3 = hall.global_transform.affine_inverse() * game.person.global_position
				frog.near = person + Vector3(0, 1.1, 0) if person.length() < 7.0 else Vector3.INF
				frog.step(dt)
		"washed_radio":
			var light := part_of(thing, "light")
			if light:  # Two short ones and a rest while it rings, and steady for a line that waits.
				light.visible = game.together.radio.is_lit() and (game.together.radio.ringing.is_empty() or fmod(_time, 1.6) < 0.25 or fmod(_time + 1.6 - 0.45, 1.6) < 0.25)
		"weather_glass":
			var hand := part_of(thing, "hand")
			if hand:
				var swing := move_toward(float(_swing.get(uid, 0.0)), 0.0, dt * 0.5)
				_swing[uid] = swing
				if not _reads.has(uid):  # Looked up once, and again whenever it is read.
					_reads[uid] = DIAL[ahead()[0]]
				hand.rotation.z = lerpf(hand.rotation.z, _reads[uid] + swing * 0.5 * sin(_time * 9.0), 1.0 - exp(-dt * 5.0))
		"ship_compass":
			var needle := part_of(thing, "needle")
			if needle:
				var swing := move_toward(float(_swing.get(uid, 0.0)), 0.0, dt * 0.4)
				_swing[uid] = swing
				var to: float = game.furniture.sets.play._way_to_go(node_of(thing)) + 0.03 * sin(_time * 1.1 + uid) + swing * 1.6 * sin(_time * 6.0)
				needle.rotation.y = lerp_angle(needle.rotation.y, to + PI,  # It is drawn pointing away from the front.
					1.0 - exp(-dt * 5.0))


# --- The helmet -------------------------------------------------------------------------------------------------------


## Empty, it is filled. Full, it is dipped into, or whoever has moved in answers.
func _at_helmet(helmet: Dictionary) -> void:
	var hall := part_of(helmet, "frog")
	if hall:
		(hall.get_child(0) as Animal).glad = 2.6
		game.sound.answer("tree_frog", 0.8)
		game.home.pop(int(helmet.uid), 0.03, false)
		used(helmet)
		_once("frog", 5.0)
		return
	go_to(helmet, func() -> void:
		gesture("water" if not own(helmet, "water", false) else "splash", 0.9)
		game.sound.play("water")
		game.drip(node_of(helmet).to_global(Vector3(0, 0.40, 0)))
		if own(helmet, "water", false):
			game.home.pop(int(helmet.uid), 0.03, false)
			say("waits", 4.0)
			return
		if helmet.get("look") == null:
			helmet.look = {}
		helmet.look.since = int(game.sim.state.visit.number)
		_filled[int(helmet.uid)] = 0.0
		keep(helmet, "water", true)
		say("frog_was" if own(helmet, "frog", false) else "filled", 4.5))


# --- The kettle -------------------------------------------------------------------------------------------------------


func _by_a_fire(thing: Dictionary) -> bool:
	return game.sim.state.home.items.any(func(i: Dictionary) -> bool:
		return i.id in FIRES and game.sim.is_on(i) and game.home.things.has(int(i.uid)) and node_of(i).position.distance_to(node_of(thing).position) < NEAR_FIRE)


func _put_on(kettle: Dictionary) -> void:
	if not _boil.is_empty():
		return
	if not _by_a_fire(kettle):
		game.sound.effect("lid", 1.3, 0.6)
		say("kettle_cold", 4.5)
		return
	if game.cooking.mouth_full() or not game.furniture.sets.kitchen._tea.is_empty():
		return
	gesture("water", 0.6)
	game.sound.play("water")
	_boil = {"uid": int(kettle.uid), "shade": _take(int(kettle.uid)), "t": 0.0, "poured": false, "puffs": [], "cup": null}
	for i in PUFFS:
		_boil.puffs.append(game.look.put_mesh(Kept.puff(), game.home, Vector3.ZERO, false))
		_boil.puffs[i].visible = false


## It rattles and steams, and then it pours a cup for whoever put it on.
func _step_kettle(dt: float) -> void:
	var uid: int = _boil.uid
	var node: Node3D = game.home.things.get(uid)
	if node == null or game.hands.holds(uid) or not _boil.puffs.all(func(p: Variant) -> bool: return is_instance_valid(p)) or game.mode != game.Mode.HOME:
		_stop(uid)
		return
	_boil.t += dt
	var t: float = _boil.t
	var rest: Transform3D = game.home.rest_of(game.sim.by_uid(uid))
	var tips := smoothstep(BOILS, BOILS + 0.3, t) * smoothstep(BOILS + POURS, BOILS + POURS - 0.3, t)
	var rattles := smoothstep(1.0, BOILS - 0.4, t) * (1.0 - smoothstep(BOILS - 0.1, BOILS, t))
	_lean(node, rest, -0.50 * tips + 0.02 * rattles * sin(_time * 38.0), Vector3(0, 0.12, 0), Vector3(0, 0.13 * tips, 0))
	if t < BOILS and game.sound.has("boil"):
		game.sound.keep("boil", 0.7 * smoothstep(0.2, 2.0, t))
	for i in PUFFS:
		var k := fposmod(_time * 0.55 + i * 0.618, 1.0)
		var puff: Node3D = _boil.puffs[i]
		puff.visible = t > 1.0
		puff.position = rest.origin + rest.basis.orthonormalized() * (Kept.Finds.STEAM_AT.copper_kettle + Vector3(0.10 * k, 0.02 + 0.55 * k, 0)) + Vector3(0.05 * sin(k * 6.0 + i), 0, 0)
		puff.scale = Vector3.ONE * maxf(0.01, sin(k * PI) * (0.35 + 0.5 * k) * smoothstep(1.0, 2.0, t))
	if t >= BOILS and _boil.cup == null:
		_boil.cup = game.look.put_mesh(FoodModels._painted(FoodModels.form("tea"), TEA, TEA.lightened(0.3)), game.home, rest.origin + rest.basis.orthonormalized() * Vector3(0.36, 0, 0), false)
		game.sound.effect("pour" if game.sound.has("pour") else "water", 1.0, 0.8)
	if t < BOILS + POURS:
		return
	var kettle: Dictionary = game.sim.by_uid(uid)
	_stop(uid)
	used(kettle)
	game.furniture.sets.kitchen._tea = {"left": 0.0, "color": TEA, "line": "tea_none", "uid": uid}  # They drink it as they would from the tray.
	_once("kettle", 4.5)


## Stands a thing at an angle about a point of itself, over the place where it rests.
func _lean(node: Node3D, rest: Transform3D, by: float, about: Vector3, up := Vector3.ZERO) -> void:
	var turned := rest.basis.orthonormalized() * Basis(Vector3.BACK, by)
	node.basis = turned.scaled_local(node.scale)
	node.position = rest.origin + rest.basis.orthonormalized() * about - turned * about + up


# --- The wind-up crab -------------------------------------------------------------------------------------------------


## The small crabs near enough to notice, with nothing better to do.
func _small_ones(thing: Dictionary) -> Array:
	var line: SmallCrabs = game.crabs.at_home
	if game.rooms.on() or not is_instance_valid(line) or node_of(thing) == null:
		return []
	var at := node_of(thing).position
	var out := line.pals.filter(func(p: SmallCrabs.Pal) -> bool:
		return not p.held and not p.stay and p.rides == null and p.perch.is_empty() and p.hop.is_empty() and not p.c.has("by") and p.node.position.distance_to(at) < FOLLOW and absf(p.node.position.y - at.y) < 0.5)
	out.sort_custom(func(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> bool: return a.node.position.distance_to(at) < b.node.position.distance_to(at))
	return out.slice(0, MOST)


func _wind(toy: Dictionary) -> void:
	var uid := int(toy.uid)
	if not _walk.is_empty():
		_stop(_walk.uid)
	gesture("tie", 0.7)
	for i in 6:
		game.furniture.sets.play._later(i * 0.10, "tap", 1.4 + i * 0.09, 0.45)
	var tile := Sim.tile_of(toy)
	var way := Vector2i.ZERO
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if way == Vector2i.ZERO and game.open_at_home(tile + d) and tile + d != game.walker.tile and game.home.can_cross(tile, d) and game.sim.terrace_of(tile + d) == game.sim.terrace_of(tile):
			way = d
	var rest: Vector3 = game.home.rest_of(toy).origin
	var ring := []
	for d: Vector2i in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]:
		ring.append(tile + way + d)
	_walk = {"uid": uid, "t": -0.75, "middle": rest + Vector3(way.x, 0, way.y) * WIDE, "from": atan2(-way.y, -way.x), "wide": WIDE if way != Vector2i.ZERO else 0.0,
		"pals": _small_ones(toy), "ring": ring, "ask": 0.0, "turn": 0, "tick": 0.0, "shade": _take(uid)}
	_once("toy")


func _step_walk(dt: float) -> void:
	var uid: int = _walk.uid
	var node: Node3D = game.home.things.get(uid)
	if node == null or game.hands.holds(uid):
		_stop(uid)
		return
	_walk.t += dt
	if _walk.t < 0.0:
		return
	var k := clampf(_walk.t / WALKS, 0.0, 1.0)
	var gone := (1.0 - pow(1.0 - k, 1.5)) * ROUNDS * TAU
	var a: float = _walk.from + gone
	var rest: Transform3D = game.home.rest_of(game.sim.by_uid(uid))
	node.position = _walk.middle + Vector3(cos(a), 0, sin(a)) * _walk.wide + Vector3(0, 0.012 * absf(sin(gone * 9.0)), 0)
	if is_instance_valid(_walk.shade):
		_walk.shade.position = Vector3(node.position.x, rest.origin.y, node.position.z)
	# It looks at the middle of its ring, so that it goes sideways, as it should.
	var ends := smoothstep(0.88, 1.0, k)
	var home_yaw := rest.basis.get_euler().y
	var to := lerp_angle(atan2(-cos(a), -sin(a)), home_yaw, ends) if _walk.wide > 0.0 else home_yaw + gone
	node.rotation = Vector3(0, lerp_angle(node.rotation.y, to, 1.0 - exp(-dt * 9.0)) if ends < 1.0 else home_yaw, 0.07 * sin(gone * 9.0) * (1.0 - ends))
	var key := node.get_node_or_null("key") as Node3D
	if key:
		key.rotation.y -= dt * 5.0 * (1.0 - k)
	_walk.tick -= dt
	if _walk.tick <= 0.0:
		_walk.tick = lerpf(0.13, 0.42, k * k)
		game.sound.effect("tap", 1.7, 0.16)
	_walk.ask -= dt
	if _walk.ask <= 0.0 and k < 0.85:
		_walk.ask = 1.7
		_walk.turn += 1
		_lead(node)
	if k < 1.0:
		return
	var pals: Array = _walk.pals
	_stop(uid)
	game.sound.effect("tap", 0.9, 0.4)
	for p: SmallCrabs.Pal in pals:
		if p in game.crabs.at_home.pals and not p.held and p.perch.is_empty():
			p.path.clear()
			game.crabs.at_home.set_pose(p, "admire", 3.5)
			game.crabs.at_home.face(p, node.position)
			p.joy = 0.4
	if not pals.is_empty():
		_once("toy_followed")


## Whoever goes along is sent on round the ring, one behind the other.
func _lead(toy: Node3D) -> void:
	var line: SmallCrabs = game.crabs.at_home
	for i: int in _walk.pals.size():
		var p: SmallCrabs.Pal = _walk.pals[i]
		if p not in line.pals or p.held or p.stay or not p.perch.is_empty() or p.rides != null:
			continue
		if line.games:
			line.games.leave(p)
		for n: int in 3:
			var to: Vector2i = _walk.ring[(_walk.turn + i * 2 + n) % _walk.ring.size()]
			if line.is_free(to, p) and line.go(p, to, {"face": toy.position, "pose": "peer", "for": 2.5}):
				break
		line.look_at_spot(p, toy.position, 2.0)


# --- The globe --------------------------------------------------------------------------------------------------------


func _turn_over(globe: Dictionary) -> void:
	var uid := int(globe.uid)
	if not _turning.is_empty():
		return
	gesture("pick", 0.6)
	game.sound.effect("clink", 0.9, 0.5)
	_turning = {"uid": uid, "t": 0.0, "shade": _take(uid)}
	_once("globe")


func _step_turn(dt: float) -> void:
	var uid: int = _turning.uid
	var node: Node3D = game.home.things.get(uid)
	if node == null or game.hands.holds(uid):
		_stop(uid)
		return
	_turning.t += dt
	var t: float = _turning.t
	var over := smoothstep(0.0, 0.45, t) + smoothstep(0.85, 1.35, t)
	_lean(node, game.home.rest_of(game.sim.by_uid(uid)), over * PI, Kept.Finds.More.GLOBE, Vector3(0, 0.16 * smoothstep(0.0, 0.3, t) * smoothstep(1.5, 1.2, t), 0))
	if t > 0.6:
		_snow[uid] = SNOWS
	if t >= 1.5:
		_stop(uid)
		_snow[uid] = SNOWS
		game.sound.effect("chime", 1.5, 0.35)


func _step_snow(dt: float) -> void:
	for uid: int in _snow.keys():
		_snow[uid] -= dt
		var flakes := (game.home.things[uid] as Node3D).get_node_or_null("snow") as Node3D if game.home.things.has(uid) else null
		if flakes:
			Kept.snow(flakes.get_child(0), _time, clampf(_snow[uid] / 3.0, 0.0, 1.0))
		if _snow[uid] <= 0.0 or not game.home.things.has(uid):
			_snow.erase(uid)


# --- Tunes ------------------------------------------------------------------------------------------------------------


## A touch begins it, and another ends it. It plays as the music box and the gramophone do, so there is never more than one.
func _music(thing: Dictionary) -> void:
	var player: Node = game.furniture.sets.play
	if player.playing() == int(thing.uid):
		player._stop_song()
		_tune.clear()
		game.sound.effect("tap", 0.8, 0.6)
		return
	go_to(thing, func() -> void:
		gesture("tie" if thing.id == "musical_box" else "pat", 0.6)
		if thing.id == "musical_box":
			for i in 5:
				player._later(i * 0.11, "tap", 1.5 + i * 0.1, 0.45)
			player._play(thing, BOX, 1, 0.75)
		else:
			game.sound.effect("cloth", 0.6, 0.8)  # It wheezes first.
			player._play(thing, SQUEEZED, 2, 0.8)
		var long: float = player._song.until
		_tune = {"uid": int(thing.uid), "left": long, "bar": 0.8}
		var line: SmallCrabs = game.crabs.at_home
		for p: SmallCrabs.Pal in _small_ones(thing):
			if line.games:
				line.games.leave(p)
			p.path.clear()
			line.set_pose(p, "sway", long)
			line.look_at_spot(p, node_of(thing).position, 4.0)
		Evenings.gather(game, thing)
		_once(thing.id))


func _step_tune(dt: float) -> void:
	var uid: int = _tune.uid
	_tune.left -= dt
	if game.furniture.sets.play.playing() != uid or not game.home.things.has(uid):
		_tune.clear()
		return
	var crank := part_of(game.sim.by_uid(uid), "crank")
	if crank:
		crank.rotation.x += dt * 3.2
	_tune.bar -= dt
	if _tune.bar <= 0.0 and game.sim.by_uid(uid).id == "concertina":  # In and out.
		_tune.bar = 1.2
		game.home.pop(uid, 0.06, false)


# --- The large ones ---------------------------------------------------------------------------------------------------


## A knock on it, and it answers from a long way down.
func _ring(anchor: Dictionary) -> void:
	gesture("pat", 0.6)
	game.sound.effect("clink", 0.42, 1.0)
	game.sound.effect("bell", 0.34, 0.5)
	game.buzz(0.3)
	game.home.pop(int(anchor.uid), 0.015, false)
	used(anchor)
	_once("anchor", 5.0)


## The small crabs near by come to look up at it.
func _look_up_at(figure: Dictionary) -> void:
	game.sound.effect("knock", 0.8, 0.7)
	game.home.pop(int(figure.uid), 0.02, false)
	used(figure)
	var line: SmallCrabs = game.crabs.at_home
	var tile := Sim.tile_of(figure)
	var ring := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)].map(func(d: Vector2i) -> Vector2i: return tile + d)
	var came := false
	for p: SmallCrabs.Pal in _small_ones(figure):
		if line.games:
			line.games.leave(p)
		for to: Vector2i in ring:
			if line.is_free(to, p) and line.go(p, to, {"face": node_of(figure).position, "pose": "admire", "for": 5.0}):
				ring.erase(to)
				came = true
				break
	_once("figurehead_met" if came else "figurehead", 5.0)


# --- What tells something ---------------------------------------------------------------------------------------------


## The next change in the weather where the crab will be: what it will be, and in how many hours. Without one in sight it is
## what it is now, and 0.
func ahead() -> Array:
	var now: String = game.weather.next_kind(0.0)
	var into := fposmod((game.clock.now() + GameClock.zone()) / 3600.0, 1.0)
	for h in range(1, LOOKS_AHEAD + 1):
		var then: String = game.weather.next_kind((h - into) * 60.0 + 1.0)
		if then != now:
			return [then, h - into]
	return [now, 0.0]


func _read_glass(glass: Dictionary) -> void:
	var uid := int(glass.uid)
	var next := ahead()
	_swing[uid] = 1.0
	_reads[uid] = DIAL[next[0]]
	game.sound.effect("knock", 1.6, 0.5)
	used(glass)
	if next[1] == 0.0:
		say("glass_same_" + next[0], 4.5)
	else:
		say("glass_" + next[0], 4.5, {"when": Guide.in_words(next[1], game.clock.local_hour())})


func _read_compass(compass: Dictionary) -> void:
	_swing[int(compass.uid)] = 1.0
	game.sound.effect("clink", 1.3, 0.4)
	used(compass)
	say("compass_going" if game.sim.is_walking() else "compass", 5.0, {"place": game.content.place_in(game.travel.wish()), "crab": game.sentence_name()})
