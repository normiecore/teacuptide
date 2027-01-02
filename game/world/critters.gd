class_name Critters
extends Node3D
## The animals that are about in one place: where they stand, walk, swim, perch and fly, and how they take to somebody.
## Who comes is decided in core/wildlife.gd, and what is said about it in play/wildlife.gd. How each kind looks and moves its
## body is in look/models/animals/.
## They keep to themselves. Somebody who comes up fast is given room, and somebody who keeps still for a little is looked
## over, then visited. Nothing ever leaves because of the player.

const LOOKS_AGAIN := 2.0  ## Seconds between looks round for a free tile when there was none.
const ENOUGH := 12  ## Tiles to walk about on, below which it looks for more elsewhere.
const FURTHEST := 8  ## Tiles it looks round for one.
const LEAP := 2.4  ## Metres that somebody without wings gets in one hop.
const SEEN := 25.0  ## Further off than this nothing is posed.
const NOTICE := 5.0  ## Metres from which they take an interest in somebody.
const AROUND: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const DEPTH := {"shallows": 0.30, "pool": 0.16}  ## How far under the surface the middle of it is.
const SWIMS := ["shallows", "afloat"]
const ON_WATER := {"swan": ["habit", "gentle"], "platypus": ["habit", "gentle"]}  ## What else those afloat do there besides swimming.


## One animal.
class One:
	var id := ""
	var kind := 0
	var node: Animal
	var spot := ""  ## ground sand edge shallows afloat air flit, or the kind of seat it has.
	var range_ := {}  ## Tiles it keeps to, on land or in the water.
	var tile := Vector2i.ZERO
	var seat := {}  ## {kind, at, yaw}
	var path: Array[Vector2i] = []
	var under_way := false  ## It has set off on that. With go_round nobody else does until it is there.
	var flight := {}  ## {from, to, t, secs, high, seat, tile}
	var act := "rest"  ## What it does while it stays where it is.
	var wait := 1.0
	var yaw := 0.0
	var ease_ := 0.0  ## 0 is wary, 1 quite at home with whoever is there.
	var still := 0.0  ## Seconds somebody has been near and quiet.
	var given := false  ## It has come close on this visit.
	var again := 0.0
	var gentle_left := 0.0
	var seen_for := 0.0
	var noted := false
	var shy := 0.3
	var speed := 1.0
	var size := 0.5
	var angle := 0.0  ## Round its circle, in the air.
	var on := ""  ## The drawn ground it came for, at home.
	var with_last := false  ## It came with the one before it in the list, and stays near it.
	var arrives := false  ## It comes while somebody may be looking.
	var asleep := false  ## This is its time to sleep.
	var hop := 0.0
	var on_step := {}  ## Hopping up or down a ledge: {from, to, t}
	var level := 0.0  ## Height of the water it is in.
	var as_big := 1.0  ## Beside a grown one.
	var own := {}  ## Who it is, if it is somebody who lives here (core/kin.gd).
	var owed := 0.0  ## Seconds since it was last posed.
	var held := false  ## Somebody is talking to it, so it stays.
	var posing := false  ## Its picture is being taken, so it goes on with what it is doing (play/album.gd).
	var scene := ""  ## The silly thing it is in the middle of, one of `moments` in data/album.json, or "".
	var scene_with := []  ## Who else is in it, as keys (Kin.key, CrabPlay.key).
	var boxed := 0.0  ## Seconds until it looks again for somewhere to go, from under something in a garden that is full.
	var far := 1  ## How many tiles off it looks next.
	var past := {}  ## Tiles on its way, or the one it waits on, with something on them, and where beside that it goes: {tile: Vector3}.

	func middle() -> Vector3:
		return node.global_transform * Vector3(0, size * 0.4, 0)


var ones: Array[One] = []
var apart := 3  ## Tiles between where somebody steps ashore and the nearest animal.
var _due: Array[One] = []  ## Those who are to come and have no place yet. Finding one takes a while too, so that is also done one each frame.
var _coming: Array[One] = []  ## Those with a place who aren't drawn yet. One is done each frame, so that nothing stops for them.
var seats: Array = []  ## [{kind, at, yaw}]
var noted: Callable  ## (one): it has been seen from close by.
var befriended: Callable  ## (one): it came close, or did its small thing.
var called: Callable  ## (one): it makes itself heard.
var _look: Look
var _middle: Callable  ## tile to Vector3, in this space.
var floor_at := Callable()  ## x and z to the height of the ground drawn there. Banks slope between the middle of a tile and its edge.
var _open: Callable  ## tile to bool: somebody could stand there.
var home: Home  ## Where walls may stand between two tiles. On a beach there are none.
var shut := {}  ## Tiles that something has been put on since they came.
var others := {}  ## Tiles where somebody who isn't one of these stands or is going: true for those they make way for.
var go_round := false  ## Whether they walk round each other, one at a time. In a small room it shows when one goes through another.
var elsewhere := Vector2i.MAX  ## Somewhere with more room, when hardly any ground can be reached from where the player comes.
var grounds := {}  ## Pieces of drawn ground, {surface: its tiles}.
var _wet := {}  ## Water tiles, to how far from land they are.
var _water := 0.0
var _now := {}
var _shade := MultiMeshInstance3D.new()
var _under := {}  ## Paint for things under water, by the height of its surface.
var _opens := {}  ## What _open said of tiles, kept for a moment. Asking about a whole garden full of things takes long.
var _opens_for := 0.0
var _r := RandomNumberGenerator.new()
var _free: Array = []  ## Seats nobody has taken, while they are given out.
var _keep_off := {}
var _entry := Vector2i.ZERO


func build(look: Look, middle: Callable, open: Callable) -> void:
	_look = look
	_middle = middle
	_open = open
	var patch := Contact.new()
	patch.add(Transform3D.IDENTITY, Vector2(0.5, 0.5), 0.62)
	patch.finish()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = patch.mesh
	many.instance_count = 16
	many.visible_instance_count = 0
	_shade.multimesh = many
	_shade.material_override = patch.material_override
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.custom_aabb = AABB(Vector3(-24, -5, -36), Vector3(48, 40, 60))
	add_child(_shade)
	patch.free()


## Water that some of them swim in: tiles, and the height of its surface.
func set_water(tiles: Dictionary, height: float) -> void:
	_wet = tiles
	_water = height


## The ground at home has been drawn anew. `pond` is the height of its water.
func set_grounds(now: Dictionary, pond: float) -> void:
	grounds = now
	var wet := {}
	for t: Vector2i in now.get("water", []):
		wet[t] = 1
	set_water(wet, pond)
	_coming = _coming.filter(func(one: One) -> bool: return one.spot not in SWIMS or wet.has(one.tile))
	for one in ones + _coming:
		if one.spot in SWIMS:
			one.range_ = wet.duplicate()
			one.level = pond
			if not wet.has(one.tile):
				one.path.clear()
				if one.node and one.flight.is_empty():
					_leave(one)
		else:
			for t: Vector2i in one.range_.keys():
				if wet.has(t) and t != one.tile:
					one.range_.erase(t)


## Somebody more, who comes while the garden is being looked at.
func add_one(each: Dictionary, keep_off: Dictionary, friendly: bool, light: String) -> void:
	var one := _one(each, 0, light, friendly)
	one.arrives = true
	_keep_off = keep_off
	_due.append(one)


func clear() -> void:
	for one in ones:
		one.node.queue_free()
	ones.clear()
	_due.clear()
	_coming.clear()
	shut.clear()


## Whether everybody who is due has been given a place, or none was found. With an `id`, whether one of those has.
func has_placed(id := "") -> bool:
	return _due.is_empty() if id == "" else (ones + _coming).any(func(o: One) -> bool: return o.id == id)


## How many seats there are of each kind.
func seat_count() -> Dictionary:
	var out := {}
	for s: Dictionary in seats:
		out[s.kind] = int(out.get(s.kind, 0)) + 1
	return out


## Puts out everybody in `list`, as Wildlife.about() gives it. `keep_off` are tiles with something else on them, and `entry`
## is where the player comes from, so that they are met on the way and not trodden on.
func show_these(list: Array, seed_value: int, keep_off: Dictionary, entry: Vector2i, light: String, friendly: Callable) -> void:
	clear()
	_r.seed = seed_value
	_free = seats.duplicate()
	_keep_off = keep_off
	_entry = entry
	for each: Dictionary in list:
		for n in int(each.count):
			_due.append(_one(each, n, light, friendly.call(each.id)))


func _one(each: Dictionary, n: int, light: String, friendly: bool) -> One:
	var one := One.new()
	one.id = each.id
	var data: Dictionary = Wildlife.all()[each.id]
	one.kind = each.kind if data.kinds.size() > 1 or n == 0 else 0
	one.spot = each.spot
	one.on = each.get("on", "")
	one.shy = float(data.get("shy", 0.3))
	one.asleep = light in data.get("asleep", [])
	one.ease_ = 0.35 if friendly else 0.0
	one.with_last = n > 0
	return one


## Finds a place for the next one who is due. Reading what is known about a kind for the first time is a turn of its own.
func _place_next() -> void:
	if not Animal.is_read(_due[0].id):
		Animal.code(_due[0].id)
		return
	var one: One = _due.pop_front()
	var kinds: int = Wildlife.all()[one.id].kinds.size()
	if one.with_last and kinds > 1:
		one.kind = (one.kind + _r.randi_range(0, 1) * _r.randi_range(1, kinds - 1)) % kinds
	if not _place(one, _free, _keep_off, _entry, _coming[-1] if one.with_last and not _coming.is_empty() and _coming[-1].id == one.id else null):
		return
	var about: Dictionary = Animal.code(one.id).ABOUT
	one.size = float(about.size) * Regulars.grown(one.id)
	one.speed = float(about.get("speed", 1.0)) * sqrt(Regulars.grown(one.id))
	_coming.append(one)


## Draws the next one who has a place, once everybody has.
func _bring() -> void:
	if not _due.is_empty():
		_place_next()
		return
	if _coming.is_empty():
		return
	var one: One = _coming.pop_front()
	one.node = Animal.make(_look, one.id, one.kind)
	one.node.scale = Vector3.ONE * Regulars.grown(one.id) * one.as_big
	one.node.set_meta("no_shadow", true)
	add_child(one.node)
	one.node.rotation.y = one.yaw
	_settle(one)
	ones.append(one)
	if one.arrives:
		_arrive(one)


## In from the sky if it has wings, up from the bottom if it swims, and otherwise out from behind something small.
func _arrive(one: One) -> void:
	if one.spot in SWIMS or not _has_wings(one):
		one.node.scale = Vector3.ONE * 0.05
		one.node.create_tween().tween_property(one.node, "scale", Vector3.ONE * Regulars.grown(one.id) * one.as_big, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	var to := one.node.position
	one.node.position += Vector3(6, 5, 5).rotated(Vector3.UP, _r.randf() * TAU)
	_launch(one, to)
	one.flight.tile = one.tile


## Whether everybody who is due has been drawn.
func all_here() -> bool:
	return _due.is_empty() and _coming.is_empty()


## Finds it somewhere to be. Returns false if there is nowhere left.
func _place(one: One, free: Array, keep_off: Dictionary, entry: Vector2i, beside: One) -> bool:
	one.yaw = _r.randf() * TAU
	one.wait = _r.randf_range(0.5, 4.0)
	match one.spot:
		"ground", "sand", "edge":
			var can := _land_tiles(one.spot, keep_off, entry, _room(one.id), one.on)
			if beside:
				var near := can.filter(func(t: Vector2i) -> bool: return (t - beside.tile).length_squared() in range(1, 10))
				if near.is_empty():
					return false
				can = near
			can = can.filter(func(t: Vector2i) -> bool: return _coming.all(func(o: One) -> bool: return o.tile != t))
			if can.is_empty():
				return false
			if beside == null:  # Whoever comes first in the list, often somebody new, is near where one steps ashore.
				# The view looks out to sea, so what is further inland than the player is out of sight until they walk that way.
				var off := func(t: Vector2i) -> float: return Vector2(t.x - entry.x, (t.y - entry.y) * (1.7 if t.y > entry.y else 1.0)).length_squared()
				can.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return off.call(a) < off.call(b))
				can = can.slice(0, maxi(4, can.size() / (9 if _coming.is_empty() else 2)))
			one.tile = can[_r.randi() % can.size()]
			one.range_ = beside.range_ if beside else _reach(one, keep_off)
			return true
		"shallows", "afloat":
			var deep := 2 if _room(one.id) else 1
			var tiles := _wet.keys().filter(func(t: Vector2i) -> bool: return int(_wet[t]) >= mini(deep, 2) and int(_wet[t]) <= 3)
			if tiles.is_empty():
				tiles = _wet.keys()
			if tiles.is_empty():
				return false
			tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - entry).length_squared() < (b - entry).length_squared())
			var clear := tiles.filter(func(t: Vector2i) -> bool: return _coming.all(func(o: One) -> bool: return o.spot not in SWIMS or (o.tile - t).length() > 1.8))
			var near := (tiles if clear.is_empty() else clear).slice(0, maxi(4, tiles.size() / 3))
			one.tile = near[_r.randi() % near.size()]
			for t: Vector2i in tiles:
				if (t - one.tile).length() < 7.5:
					one.range_[t] = true
			one.level = _water
			return true
		"air":
			one.angle = _r.randf() * TAU
			return true
		_:
			var want: String = "flowers" if one.spot == "flit" else one.spot
			var mine := free.filter(func(s: Dictionary) -> bool: return s.kind == want)
			if beside and one.spot != "flit":
				mine = mine.filter(func(s: Dictionary) -> bool: return s.at.distance_to(beside.seat.at) < 4.0)
			if mine.is_empty() and one.spot == "flit":
				mine = seats.filter(func(s: Dictionary) -> bool: return s.kind == want)
			if mine.is_empty():
				return false
			one.seat = mine[_r.randi() % mine.size()]
			if one.seat not in free:  # Several on one bush, each on a flower of its own.
				var beside_it := Vector3(_r.randf_range(0.14, 0.26), _r.randf_range(-0.03, 0.05), 0).rotated(Vector3.UP, _r.randf() * TAU)
				one.seat = one.seat.merged({"at": one.seat.at + beside_it, "off": beside_it}, true)
			free.erase(one.seat)
			one.yaw = one.seat.yaw
			one.level = one.seat.at.y
			return true


## Whether it is large enough to want the tiles all round it free as well.
static func _room(id: String) -> bool:
	return float(Animal.code(id).ABOUT.size) > 0.8


## Tiles of one sort, not too near where somebody steps ashore and not out of sight behind everything. For ground that was
## drawn at home, `on`, it is anywhere on that or beside it, whether or not the player can get there on foot.
func _land_tiles(spot: String, keep_off: Dictionary, entry: Vector2i, room: bool, on := "") -> Array:
	var out := []
	if on != "":
		var near := {}
		for t: Vector2i in grounds.get(on, []):
			for d: Vector2i in AROUND if spot == "edge" else [Vector2i.ZERO]:
				near[t + d] = true
		return near.keys().filter(func(t: Vector2i) -> bool: return _open.call(t) and not keep_off.has(t) and (not room or _has_room(t, spot, keep_off)))
	for t in _tiles_from(entry) + (_tiles_from(elsewhere) if elsewhere != Vector2i.MAX else [] as Array[Vector2i]):
		var far: int = maxi(absi(t.x - entry.x), absi(t.y - entry.y))
		if far < apart or keep_off.has(t) or room and not _has_room(t, spot, keep_off):
			continue
		var by_water := AROUND.any(func(d: Vector2i) -> bool: return _wet.has(t + d))
		if spot == "edge" and by_water or spot == "sand" and _middle.call(t).y < 0.5 or spot == "ground" and not by_water:
			out.append(t)
	return out


## Whether a large one can turn round there. The water's edge is narrow, so there it may lean over the water, and only what
## is straight beside it is in its way.
func _has_room(t: Vector2i, spot: String, keep_off: Dictionary) -> bool:
	return AROUND.slice(0, 4 if spot == "edge" else 8).all(func(d: Vector2i) -> bool: return (_level(t, t + d) or spot == "edge" and _wet.has(t + d)) and not keep_off.has(t + d))


func _level(a: Vector2i, b: Vector2i) -> bool:
	return (home == null or home.can_cross(a, b - a)) and _open.call(b) and absf((_middle.call(a) as Vector3).y - (_middle.call(b) as Vector3).y) < 0.42


## Any tile of the largest piece of ground among `tiles`, if hardly any can be reached from `entry`. Otherwise MAX.
func roomier(entry: Vector2i, tiles: Array) -> Vector2i:
	var most := _tiles_from(entry).size()
	var out := Vector2i.MAX
	if most >= ENOUGH:
		return out
	var seen := {}
	for t: Vector2i in tiles:
		if seen.has(t) or not _open.call(t):
			continue
		var piece := _tiles_from(t)
		for each in piece:
			seen[each] = true
		if piece.size() > most:
			most = piece.size()
			out = t
	return out


## Every tile that can be walked to from there.
func _tiles_from(entry: Vector2i) -> Array[Vector2i]:
	var seen := {entry: true}
	var queue: Array[Vector2i] = [entry]
	var head := 0
	while head < queue.size():
		var here := queue[head]
		head += 1
		for d in AROUND.slice(0, 4):
			if not seen.has(here + d) and _level(here, here + d):
				seen[here + d] = true
				queue.append(here + d)
	return queue


## The tiles it keeps to, round where it starts. Those that walk or crawl stay on one level, the rest hop up and down.
func _reach(one: One, keep_off: Dictionary) -> Dictionary:
	var gait: String = Animal.code(one.id).ABOUT.get("gait", "walk")
	var step := 0.42 if gait in ["hop", "skip", "strut", "waddle"] else 0.05
	var room := _room(one.id)
	var out := {one.tile: true}
	var queue: Array[Vector2i] = [one.tile]
	var head := 0
	while head < queue.size() and out.size() < 60:
		var here := queue[head]
		head += 1
		for d in AROUND.slice(0, 4):
			var t: Vector2i = here + d
			if out.has(t) or keep_off.has(t) or (t - one.tile).length() > 5.5 or home and not home.can_cross(here, d) or not _open.call(t):
				continue
			if absf((_middle.call(here) as Vector3).y - (_middle.call(t) as Vector3).y) > step:
				continue
			if one.on != "" and one.spot == "ground" and t not in grounds.get(one.on, []):
				continue
			if one.spot == "edge" and not AROUND.any(func(e: Vector2i) -> bool: return _wet.has(t + e)):
				continue
			if room and not _has_room(t, one.spot, keep_off):
				continue
			out[t] = true
			queue.append(t)
	return out


## Where it steps aside to, on the ground that is drawn there. Beside a bank it would have stood in the air, and where there is
## only water it stays.
func _on_ground(rest: Vector3, aside: Vector3) -> Vector3:
	if aside == rest or not floor_at.is_valid():
		return aside
	var high: float = floor_at.call(aside.x, aside.z)
	return Vector3(aside.x, high, aside.z) if high > 0.0 and absf(high - rest.y) < 0.42 else rest


## Stands it where it belongs, with the paint for being under water if it is.
func _settle(one: One) -> void:
	match one.spot:
		"ground", "sand", "edge":
			one.node.position = _middle.call(one.tile)
			one.act = _still_act(one)
		"shallows":
			var p: Vector3 = _middle.call(one.tile)
			one.node.position = Vector3(p.x, _water - DEPTH.shallows - one.size * 0.10, p.z)
			one.node.material_override = under_water(_water)
			one.act = "swim"
		"afloat":
			var p: Vector3 = _middle.call(one.tile)
			one.node.position = Vector3(p.x, _water, p.z)
			one.act = "swim"
		"air":
			one.act = "fly"
			_soar(one, 0.0)
		"pool":
			one.node.position = one.seat.at - Vector3(0, DEPTH.pool, 0)
			one.node.material_override = under_water(one.seat.at.y)
			one.act = _still_act(one)
		_:
			one.node.position = one.seat.at
			one.act = _still_act(one)
	one.node.play(one.act)


## The paint for an animal seen through the surface of water at this height in this space.
func under_water(height: float) -> ShaderMaterial:
	if not _under.has(height):
		var m := ShaderMaterial.new()
		m.shader = load("res://look/shaders/under.gdshader")
		_under[height] = m
	_under[height].set_shader_parameter("level", (global_transform * Vector3(0, height, 0)).y if is_inside_tree() else height)
	return _under[height]


func _still_act(one: One) -> String:
	if one.asleep:
		return "sleep"
	if one.spot == "pool" and bool(one.node.about.get("swims", false)):
		return "swim"
	return "rest"


# --- Every frame --------------------------------------------------------------------------------------------------


## `now`: person (where somebody is, in this space, or far off), still_for (seconds they haven't moved), ahead (tiles they are
## about to step on), light, camera (for leaving out what can't be seen), sitter (where somebody rests, or INF).
func step(dt: float, now: Dictionary) -> void:
	_now = now
	_opens_for -= dt
	if _opens_for <= 0.0:
		_opens_for = LOOKS_AGAIN
		_opens.clear()
	_bring()
	var camera: Camera3D = now.camera
	var n := 0
	var left: Array[One] = []
	var many := _shade.multimesh
	for one in ones:
		var was := one.node.position
		if not one.posing:
			_live(one, dt)
		if one.flight.get("away", false) and one.flight.t >= 1.0:
			left.append(one)
		var gone := Vector2(one.node.position.x - was.x, one.node.position.z - was.z).length()
		one.node.climb = (one.node.position.y - was.y) / dt if dt > 0.0 else 0.0
		one.node.ease_ = one.ease_
		var world := one.node.global_position
		var seen := camera == null or world.distance_to(camera.global_position) < SEEN * (3.0 if one.spot == "air" else 1.0) + one.size * 4.0 and camera.is_position_in_frustum(world + Vector3(0, one.size * 0.4, 0))
		if seen:
			one.node.near = one.node.transform.affine_inverse() * (now.person + Vector3(0, 1.1, 0)) if now.person.distance_to(one.node.position) < 9.0 else Vector3.INF
			one.owed += dt
			# Breathing and looking about are slow. Unless somebody is close by, a dozen poses a second are plenty.
			if one.owed >= 0.08 or gone > 0.0 or one.act not in ["rest", "sleep"] or one.gentle_left > 0.0 or one.node.is_changing() or now.person.distance_to(one.node.position) < 3.0:
				one.node.step(one.owed, gone)
				one.owed = 0.0
		_note(one, seen, dt)
		if n < many.instance_count and one.node.visible and one.flight.is_empty() and one.spot not in ["air", "flit", "shallows", "afloat", "pool", "bough", "ledge", "post", "perch", "bowl", "bath", "stool", "basin", "nest", "hollow", "reeds", "nest_door", "hollow_door", "bank_door"]:
			var s := one.size * 0.78 * (1.0 - 0.5 * clampf(one.hop * 3.0, 0.0, 1.0))
			many.set_instance_transform(n, Transform3D(Basis(Vector3.UP, one.node.rotation.y).scaled_local(Vector3(s * 0.8, 1, s)), one.node.position - Vector3(0, one.hop, 0)))
			n += 1
	many.visible_instance_count = n
	for one in left:
		ones.erase(one)
		one.node.queue_free()


## Seen properly for the first time: near enough, in view and for more than a moment.
func _note(one: One, seen: bool, dt: float) -> void:
	if one.noted or not noted.is_valid():
		return
	var off: float = one.node.position.distance_to(now_person())
	one.seen_for = one.seen_for + dt if seen and off < (18.0 if one.spot in ["air", "shallows", "afloat"] else 5.5 + one.size * 2.0) else maxf(0.0, one.seen_for - dt)
	if one.seen_for > 1.4:
		if noted.call(one):
			one.noted = true
		else:
			one.seen_for = 0.6  # Somebody else is talking. In a moment, then.


## It stops where it is and turns to whoever talks to it, until `held` is taken off.
func hold(one: One, yaw: float) -> void:
	one.held = true
	if one.gentle_left > 0.0:  # Some lie down for that, and it is no way to talk.
		one.gentle_left = 0.0
		one.node.play(one.act)
	if not one.path.is_empty():  # Or it would stand there in the middle of a stride.
		one.path.clear()
		_do(one, "swim" if one.spot in SWIMS else "rest", 1.0)
	if one.spot in ["ground", "sand", "edge", "shallows", "afloat"]:
		one.yaw = yaw


func now_person() -> Vector3:
	return _now.get("person", Vector3(99, 0, 99))


func _live(one: One, dt: float) -> void:
	one.hop = 0.0
	if one.gentle_left > 0.0:
		one.gentle_left -= dt
		if one.gentle_left <= 0.0:
			one.node.play(one.act)
	if one.spot == "air":
		_soar(one, dt)
		return
	if not one.flight.is_empty():
		_fly_on(one, dt)
		return
	if not one.on_step.is_empty():
		_step_over(one, dt)
	elif not one.path.is_empty():
		if one.spot in SWIMS:
			_swim_on(one, dt)
		else:
			_walk_on(one, dt)
	else:
		_stand(one, dt)
	one.node.rotation.y = lerp_angle(one.node.rotation.y, one.yaw, 1.0 - exp(-dt * (2.2 if one.spot in SWIMS else 7.0)))
	if not one.held:
		_take_to(one, dt)
	if one.path.is_empty() and one.on_step.is_empty() and one.flight.is_empty():
		one.wait -= dt if not one.held else 0.0
		if one.wait <= 0.0 and one.gentle_left <= 0.0:
			_think(one)


## Keeps its place, and gives way to feet.
func _stand(one: One, dt: float) -> void:
	if one.spot not in ["ground", "sand", "edge"]:
		if one.seat.has("uid"):  # What it sits on may be carried about.
			one.yaw = one.seat.yaw
			one.node.position = one.seat.at - (Vector3(0, DEPTH.pool, 0) if one.spot == "pool" else Vector3.ZERO)
		return
	if one.past.has(one.tile) and is_open(one.tile):
		one.past = {}
	if not shut.has(one.tile) and not others.get(one.tile, false) and not one.past.has(one.tile):
		one.boxed = 0.0
		one.far = 1
	elif one.boxed > 0.0:
		one.boxed -= dt
	elif _make_room(one, [one.far]):
		one.far = 1
		return
	else:  # A little further off each time, so that it never holds up the picture.
		one.boxed = 0.1 if one.far < FURTHEST else LOOKS_AGAIN
		one.far = one.far % FURTHEST + 1
		if not one.past.has(one.tile) and not is_open(one.tile) and Squeeze.can_pass(self, one.tile):  # Until there is a way it stands beside what was put here.
			one.past = {one.tile: Squeeze.spot(self, one.tile, Vector2i(0, 1))}
	var rest: Vector3 = one.past.get(one.tile, _middle.call(one.tile))
	var clear := _on_ground(rest, Shore.out_of_the_way(rest, now_person()))
	var here := one.node.position  # Off its place if it had to stop on the way there.
	one.node.position = here.lerp(clear, 1.0 - exp(-dt * 8.0)) if clear != rest else here.move_toward(rest, dt * maxf(one.speed, 0.4))
	if _now.get("ahead", {}).has(one.tile):
		_move_off(one, 2)


## Whatever it does next.
func _think(one: One) -> void:
	if one.asleep and _r.randf() < 0.85:
		_do(one, "sleep", _r.randf_range(9.0, 20.0))
		return
	var chance := _r.randf()
	if chance < 0.30 and not one.asleep and _can(one, "habit"):
		_do(one, "habit", _r.randf_range(5.0, 9.0))
		if _r.randf() < 0.3 and called.is_valid():
			called.call(one)
	elif chance < 0.62 and _wander(one):
		pass
	else:
		_do(one, _still_act(one) if one.spot not in SWIMS else "swim", _r.randf_range(3.0, 7.0))
		if one.spot in ["ground", "sand", "edge"] and _r.randf() < 0.5:
			one.yaw += _r.randf_range(-1.2, 1.2)


static func _can(one: One, act: String) -> bool:
	return one.spot != "afloat" or act in ON_WATER.get(one.id, [])


func _do(one: One, act: String, seconds: float) -> void:
	one.act = act
	one.wait = seconds
	one.node.play(act, act == "habit")


func _wander(one: One) -> bool:
	if one.asleep:
		return false
	if one.spot in ["ground", "sand", "edge", "shallows", "afloat"]:
		var can := one.range_.keys().filter(func(t: Vector2i) -> bool: return (t - one.tile).length_squared() > 1 and (t - one.tile).length() < 6.0 and _is_free(t, one))
		return not can.is_empty() and _go(one, can[_r.randi() % can.size()])
	# From one seat to another of the same sort.
	var other := seats.filter(func(s: Dictionary) -> bool: return s.kind == one.seat.get("kind") and s != one.seat and _is_seat_free(s, one) and not _is_walled(one, s.at))
	if other.is_empty() or not _has_wings(one) or one.spot == "pool":
		return false
	_fly_to(one, other[_r.randi() % other.size()])
	return true


## Off a tile that something has been put on: to the nearest one it can get to. Only what has wings goes there through the
## air. The rest squeeze past, and wait beside it if there is no way.
func _make_room(one: One, rings: Array = range(1, FURTHEST + 1)) -> bool:
	var can := one.range_.keys().filter(func(t: Vector2i) -> bool: return _is_free(t, one))
	can.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - one.tile).length_squared() < (b - one.tile).length_squared())
	for t: Vector2i in can.slice(0, 6):
		if _go(one, t, "run"):
			return true
	if not _flies(one):
		if rings[0] == 1 and squeeze(one):
			return true
		if rings[-1] < FURTHEST or one.past.has(one.tile) or is_open(one.tile):
			return false
		rings = range(1, FURTHEST + 1)  # Inside something, and shut in there.
	for walled: bool in [false, true] if home and rings[-1] == FURTHEST else [false]:  # Through a wall only once there is no other way out.
		for far: int in rings if not walled else range(1, FURTHEST + 1):
			for x in range(-far, far + 1):
				for y in range(-far, far + 1) if absi(x) == far else [-far, far]:
					var t := one.tile + Vector2i(x, y)
					if is_open(t) and _is_free(t, one) and (walled or home == null or not home.is_walled(one.tile, t)) and _open.call(t):
						one.tile = t
						one.range_ = _reach(one, shut)
						_launch(one, _middle.call(t))
						one.flight.tile = t
						return true
	return false


## On foot to a tile, or to the nearest free one, between and past whatever stands in the way. Returns whether there is a way.
func squeeze(one: One, to := Vector2i.MAX, how := "run") -> bool:
	if one.spot in SWIMS:
		return false
	var found := Squeeze.way(one.tile, one.node.position, self, func(t: Vector2i) -> bool: return t == to if to != Vector2i.MAX else _is_free(t, one))
	if found.is_empty():
		return false
	one.path = found.path
	one.past = found.past
	one.under_way = false
	one.boxed = 0.0
	var from := one.tile
	one.tile = one.path[-1]
	one.range_ = _reach(one, shut)
	one.tile = from
	one.act = how
	one.node.play(how)
	return true


## Whether it can be in the air at all. Bats, gliders and insects have no feathers to fold away.
func _flies(one: One) -> bool:
	var about := one.node.about
	return _has_wings(one) or about.get("only_flies", false) or about.get("hangs", false) or one.id == "glider"


## Whether there is a wall between it and a place it would hop or fly to. Whoever has wings goes over a house, but not in or
## out of one.
func _is_walled(one: One, to: Vector3) -> bool:
	if home == null:
		return false
	var a := home.tile_at(one.node.position)
	var b := home.tile_at(to)
	return home.is_walled(a, b) and (not _has_wings(one) or home.is_in_room(a) or home.is_in_room(b))


## Off and away: over the edge if it has wings, or under.
func _leave(one: One) -> void:
	if _has_wings(one):
		_launch(one, one.node.position + Vector3(9, 11, 0).rotated(Vector3.UP, _r.randf() * TAU))
		one.flight.away = true
	else:
		one.flight = {"from": one.node.position, "to": one.node.position, "t": 1.0, "secs": 1.0, "high": 0.0, "wobble": 0.0, "away": true}


## What it sat on is gone. It goes to another seat, or flies off if there is none.
func lose_seat(one: One) -> void:
	var other := seats.filter(func(s: Dictionary) -> bool: return s.kind == one.seat.kind and _is_seat_free(s, one))
	if not other.is_empty():
		_fly_to(one, other[_r.randi() % other.size()])
		return
	_leave(one)  # Whoever lives in what has gone goes with it.


## Seats that aren't there any more are for nobody who is still to come.
func unseat(had: Array) -> void:
	_free = _free.filter(func(s: Dictionary) -> bool: return s not in had or s in seats)


func _is_seat_free(seat: Dictionary, but: One) -> bool:
	return ones.all(func(o: One) -> bool: return o == but or o.seat != seat and o.flight.get("seat") != seat)


func _has_wings(one: One) -> bool:
	return one.node.about.has("flap") or one.spot == "flit"


## Somebody is being talked to, and whoever stood there would be in front of them.
func _hides_them(tile: Vector2i, one: One) -> bool:
	var asked: Callable = _now.get("in_front", Callable())
	return asked.is_valid() and asked.call(to_global(_middle.call(tile)), one.size, one.size)


func _is_free(tile: Vector2i, but: One) -> bool:
	return (not shut.has(tile) and not others.has(tile) or but.spot in SWIMS) and tile != _now.get("tile", Vector2i(-99, 0)) and not _now.get("ahead", {}).has(tile) and ones.all(func(o: One) -> bool: return o == but or o.tile != tile and (o.path.is_empty() or o.path[-1] != tile and not (go_round and tile in o.path)) and o.flight.get("tile") != tile) \
			and not _hides_them(tile, but)


## Whether somebody could stand there, as it was a moment ago. Ask _open before going.
func is_open(tile: Vector2i) -> bool:
	if not _opens.has(tile):
		_opens[tile] = _open.call(tile)
	return _opens[tile]


## Sets off for a tile it can get to. Returns whether there is a way.
func _go(one: One, to: Vector2i, how := "go") -> bool:
	var came := {one.tile: one.tile}
	var queue: Array[Vector2i] = [one.tile]
	var head := 0
	var stood := ones.filter(func(o: One) -> bool: return go_round and o != one).map(func(o: One) -> Vector2i: return o.tile)
	while head < queue.size() and not came.has(to):
		var here := queue[head]
		head += 1
		for d in AROUND:
			var t := here + d
			if came.has(t) or not one.range_.has(t) or shut.has(t) or t in stood or t == _now.get("tile", Vector2i(-99, 0)):
				continue
			if d.x != 0 and d.y != 0 and not (one.range_.has(here + Vector2i(d.x, 0)) and one.range_.has(here + Vector2i(0, d.y))):
				continue
			if home and not home.can_cross(here, d):
				continue
			came[t] = here
			queue.append(t)
	if not came.has(to) or to == one.tile:
		return false
	one.path.clear()
	var at := to
	while at != one.tile:
		one.path.push_front(at)
		at = came[at]
	one.act = "swim" if one.spot in SWIMS else how
	one.under_way = false
	one.node.play(one.act)
	return true


func _walk_on(one: One, dt: float) -> void:
	if go_round and not one.under_way:
		if ones.any(func(o: One) -> bool: return o != one and o.under_way and not o.path.is_empty()):
			one.node.play("rest")
			return
		one.node.play(one.act)
	one.under_way = true
	var aim: Vector3 = one.past.get(one.path[0], _middle.call(one.path[0]))
	var taken := (one.path.size() == 1 or go_round) and ones.any(func(o: One) -> bool: return o != one and (o.tile == one.path[0] and (o.path.is_empty() or go_round) and o.flight.is_empty() or go_round and o.flight.get("tile") == one.path[0]))
	if taken or _hides_them(one.path[0], one) or not one.past.has(one.path[0]) and not _open.call(one.path[0]) or one.path[0] == _now.get("tile", Vector2i(-99, 0)) or home and not home.can_cross(one.tile, one.path[0] - one.tile):
		one.path.clear()
		_do(one, "rest", 1.0)
		if ones.any(func(o: One) -> bool: return o != one and o.tile == one.tile and o.path.is_empty() and o.flight.is_empty()):
			_make_room(one)  # It was only going past whoever stands here.
		return
	var here := one.node.position
	if absf(aim.y - here.y) > 0.08:
		one.tile = one.path.pop_front()
		one.on_step = {"from": here, "to": aim, "t": 0.0}
		one.yaw = atan2(aim.x - here.x, aim.z - here.z)
		return
	var gap := Vector3(aim.x - here.x, 0, aim.z - here.z)
	var stride := dt * one.speed * (1.6 if one.act == "run" else 1.0)
	one.yaw = atan2(gap.x, gap.z) if gap.length() > 0.02 else one.yaw
	if gap.length() <= stride:
		one.node.position = here.move_toward(Shore.out_of_the_way(aim, now_person()), maxf(stride, dt * 5.0))
		one.tile = one.path.pop_front()
		if one.path.is_empty():
			_do(one, "rest", _r.randf_range(1.0, 4.0))
	else:
		one.node.position = here.move_toward(Shore.out_of_the_way(here + gap.normalized() * stride, now_person()), maxf(stride, dt * 5.0))


## Up or down a ledge, in one hop.
func _step_over(one: One, dt: float) -> void:
	var s := one.on_step
	s.t = minf(1.0, s.t + dt / (0.34 + 0.12 * one.size))
	var k := smoothstep(0.0, 1.0, s.t)
	one.hop = sin(s.t * PI) * (0.12 + absf(s.to.y - s.from.y) * 0.4)
	one.node.position = (s.from as Vector3).lerp(s.to, k) + Vector3(0, one.hop, 0)
	if s.t >= 1.0:
		one.on_step = {}
		one.hop = 0.0
		if one.path.is_empty():
			_do(one, "rest", _r.randf_range(1.0, 4.0))


## Water has no tiles: it steers for each point in turn, and never turns on the spot.
func _swim_on(one: One, dt: float) -> void:
	var aim: Vector3 = _middle.call(one.path[0])
	var here := one.node.position
	var gap := Vector3(aim.x - here.x, 0, aim.z - here.z)
	one.yaw = atan2(gap.x, gap.z)
	var turn := absf(angle_difference(one.node.rotation.y, one.yaw))
	var ahead := Vector3(sin(one.node.rotation.y), 0, cos(one.node.rotation.y)).lerp(gap.normalized(), 0.5).normalized()
	one.node.position = here + ahead * dt * one.speed * lerpf(1.0, 0.35, clampf(turn / 1.6, 0.0, 1.0))
	for o in ones:  # They drift round each other.
		if o != one and o.spot == one.spot:
			var off := Vector3(here.x - o.node.position.x, 0, here.z - o.node.position.z)
			var room := (one.size + o.size) * 0.65
			if off.length() < room:
				one.node.position += (off.normalized() if off.length() > 0.01 else Vector3.RIGHT) * dt * minf(0.35, room - off.length())
	if gap.length() < 0.55:
		one.tile = one.path.pop_front()
		if one.path.is_empty():
			_do(one, "swim", _r.randf_range(1.5, 4.0))


# --- In the air ---------------------------------------------------------------------------------------------------


## Round and round, high over the place.
func _soar(one: One, dt: float) -> void:
	var data: Dictionary = Wildlife.all()[one.id]
	var wide := float(data.get("circle", 9.0))
	var high := float(data.get("height", 7.5))
	one.angle += dt * one.speed / wide
	var a := one.angle
	one.node.position = Vector3(cos(a) * wide, high + 0.7 * sin(a * 0.63), sin(a) * wide * 0.75 + float(data.get("out", 1.0)))
	var yaw := atan2(-sin(a) * wide, cos(a) * wide * 0.75)
	one.node.rotation = Vector3(0, yaw, 0.0)
	one.node.rotation.z = -float(data.get("bank", 0.30))
	one.wait -= dt
	if one.wait < 0.0 and one.gentle_left <= 0.0:
		_do(one, "habit" if one.act == "fly" and _r.randf() < 0.4 else "fly", _r.randf_range(5.0, 10.0))


func _fly_to(one: One, seat: Dictionary) -> void:
	_launch(one, seat.at)
	one.flight.seat = seat


## In the air from here to there, or up onto something in one hop. With a wall between, or too far for somebody without
## wings, nobody sees how it got there: it draws itself in here, and comes out there.
func _launch(one: One, to: Vector3) -> void:
	var from := one.node.position
	var far := from.distance_to(to)
	if one.flight.has("slips"):  # Called away halfway through a wall.
		one.node.scale = Vector3.ONE * Regulars.grown(one.id) * one.as_big
	var fast := 1.6 if one.spot == "flit" else 3.6
	one.flight = {"from": from, "to": to, "t": 0.0, "secs": maxf(far / fast, 0.8), "high": clampf(far * 0.22, 0.25, 2.2), "wobble": 0.22 if one.spot == "flit" else 0.0}
	var hops := not _flies(one)
	if _is_walled(one, to) or hops and Vector2(to.x - from.x, to.z - from.z).length() > LEAP:
		one.flight.slips = true
	one.path.clear()
	one.past = {}
	one.act = "go" if hops else "fly"
	one.node.play(one.act)


func _fly_on(one: One, dt: float) -> void:
	var f := one.flight
	f.t = minf(1.0, f.t + dt / f.secs)
	var k := smoothstep(0.0, 1.0, f.t)
	var to: Vector3 = f.seat.at if f.has("seat") else f.to
	var from: Vector3 = f.from
	var at := from.lerp(to, k) + Vector3(0, sin(f.t * PI) * f.high, 0)
	if f.has("slips"):
		at = from if f.t < 0.5 else to
		one.node.scale = Vector3.ONE * Regulars.grown(one.id) * one.as_big * maxf(absf(2.0 * f.t - 1.0), 0.04)
	if f.wobble > 0.0:
		var w: float = f.wobble * sin(f.t * PI)
		at += Vector3(sin(one.node.clock * 3.1) * w, sin(one.node.clock * 5.3) * w * 0.8, cos(one.node.clock * 2.7) * w)
	var way := at - one.node.position
	if Vector2(way.x, way.z).length() > 0.002:
		one.yaw = atan2(way.x, way.z)
	one.node.rotation.y = lerp_angle(one.node.rotation.y, one.yaw, 1.0 - exp(-dt * 6.0))
	one.node.position = at
	if f.t < 1.0 or f.has("away"):
		return
	if f.has("seat"):
		one.seat = f.seat
		one.yaw = f.seat.yaw
	if f.has("tile"):
		one.tile = f.tile
	one.flight = {}
	_do(one, _still_act(one), _r.randf_range(2.5, 6.0))


# --- With somebody there ------------------------------------------------------------------------------------------


## How it takes to whoever is near. Coming up fast makes it wary, keeping still makes it curious.
func _take_to(one: One, dt: float) -> void:
	var person := now_person()
	var gap := Vector2(person.x - one.node.position.x, person.z - one.node.position.z).length()
	var quiet: float = _now.get("still_for", 0.0)
	if gap > NOTICE + one.size:
		one.still = maxf(0.0, one.still - dt * 0.5)
		return
	if quiet < 0.4:
		one.still = maxf(0.0, one.still - dt * 1.5)
		var comfort := (0.7 + 1.6 * one.shy) * (1.0 - 0.75 * one.ease_) + one.size * 0.3
		if gap < comfort and not one.asleep and one.gentle_left <= 0.0:
			one.ease_ = maxf(0.0, one.ease_ - 0.15)
			_move_off(one, 3)
		return
	one.still += dt
	one.ease_ = minf(1.0, one.ease_ + dt / lerpf(5.0, 11.0, one.shy))
	one.again -= dt
	if one.ease_ < 0.55 or one.gentle_left > 0.0 or not one.flight.is_empty() or one.asleep and one.ease_ < 1.0:
		return
	# Curious now. It comes to look, stops a little way off and does whatever it does for those it trusts.
	var near := 1.15 + one.size * 0.55
	if gap > near + 0.75 and one.path.is_empty() and one.on_step.is_empty() and one.wait < 4.0 and not one.given:
		if _come_closer(one, person, near):
			return
	if one.ease_ >= 1.0 and one.again <= 0.0 and one.path.is_empty() and one.on_step.is_empty():
		var to := person - one.node.position
		if one.spot not in SWIMS:
			one.yaw = atan2(to.x, to.z) if one.spot in ["ground", "sand", "edge"] else one.yaw
		one.node.play("gentle" if _can(one, "gentle") else "swim", true)
		one.gentle_left = 4.2
		one.wait = maxf(one.wait, 5.0)
		one.again = _r.randf_range(24.0, 40.0)
		one.given = true
		if befriended.is_valid():
			befriended.call(one)


func _come_closer(one: One, person: Vector3, near: float) -> bool:
	if one.spot not in ["ground", "sand", "edge", "shallows", "afloat"]:
		return false
	var here := one.node.position
	var now_off := Vector2(person.x - here.x, person.z - here.z).length()
	var best := Vector2i(-99, 0)
	var least := INF
	for t: Vector2i in one.range_:
		var p: Vector3 = _middle.call(t)
		var off := Vector2(person.x - p.x, person.z - p.z).length()
		if off < near or off > now_off - 0.4 or not _is_free(t, one):
			continue
		var cost := off * 2.0 + Vector2(p.x - here.x, p.z - here.z).length()
		if cost < least:
			least = cost
			best = t
	return best.x > -90 and _go(one, best)


## Out of somebody's way: along the ground, or up and over to another place if it has wings. It stays about.
func _move_off(one: One, least: int) -> void:
	if one.spot not in ["ground", "sand", "edge"] or not one.path.is_empty() or not one.flight.is_empty():
		return
	var person := now_person()
	var here := one.node.position
	var can := one.range_.keys().filter(func(t: Vector2i) -> bool:
		var p: Vector3 = _middle.call(t)
		return Vector2(p.x - person.x, p.z - person.z).length() >= least and _is_free(t, one) and Vector2(p.x - here.x, p.z - here.z).dot(Vector2(here.x - person.x, here.z - person.z)) > -0.5)
	if can.is_empty():
		return
	can.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - one.tile).length_squared() < (b - one.tile).length_squared())
	var to: Vector2i = can[mini(_r.randi() % 3, can.size() - 1)]
	if _has_wings(one) and one.shy > 0.45 and not (home and home.is_walled(one.tile, to)):
		_launch(one, _middle.call(to))
		one.flight.tile = to
	else:
		_go(one, to, "run" if one.shy > 0.3 else "go")


## Everybody's middle in the world, for touches: the one nearest to the touch by `gap_of`, or null.
func nearest(gap_of: Callable, most: float) -> One:
	var best: One = null
	for one in ones:
		var gap: float = gap_of.call(one.middle())
		if gap < most:
			most = gap
			best = one
	return best
