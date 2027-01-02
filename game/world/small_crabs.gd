class_name SmallCrabs
extends Node3D
## The small crabs as they are seen, at home or on a beach: where they go, what they are up to, and how they show it.
## Every habit is put together from a few shared parts: go beside a thing, climb on it, follow somebody, and hold a pose.
## It does not know about touches (play/crabs.gd does) or about growing (core/crabs.gd does).

const HomePlay := preload("res://look/models/home/play.gd")
const SPEED := 1.5
const CLIMBS := 0.7  ## Metres. A side higher than this is too high to hop: they walk up or down it.
const OFF_WALL := 0.05  ## How far from such a side their feet are.
const LAID := 0.03
const NOWHERE := Vector2i(-99, -99)

## What each kind likes to do: where it goes, how it holds itself there, and for how many seconds.
## Where: "thing" is beside a thing with one of these tags or ids, "on" is on top of one, "plant" is beside a plant,
## "person" is beside the player, "here" is any free spot nearby. `when` limits it to one kind of light.
const HABITS := {
	"biscuit": {"where": "person", "when_doing": ["sit", "floor", "eat"], "else": ["thing", ["table", "seat", "food"]], "pose": "peer", "for": 9.0},
	"pebble": {"where": "thing", "of": ["flat_stone", "path", "water_bowl", "pot"], "pose": "hide", "for": 16.0},
	"dapple": {"where": "here", "pose": "nap", "for": 20.0},
	"button": {"where": "here", "pose": "count", "for": 14.0, "prop": "beads"},
	"reed": {"where": "on", "of": ["fence", "table", "pot", "flat_stone"], "pose": "proud", "for": 14.0},
	"mudpie": {"where": "here", "pose": "dig", "for": 7.0, "prop": "mound"},
	"moss": {"where": "person", "when_doing": ["water"], "else": ["thing", ["water", "damp"]], "pose": "peer", "for": 8.0},
	"straw": {"where": "here", "pose": "lean", "for": 14.0},
	"barnacle": {"where": "here", "pose": "wait", "for": 22.0},
	"teacup": {"where": "person", "pose": "tip", "for": 7.0},
	"berry": {"where": "plant", "pose": "nap", "for": 18.0},
	"bottle": {"where": "here", "pose": "glint", "for": 12.0, "when": ["dawn", "day", "dusk"]},
	"thimble": {"where": "on", "of": ["washing_line", "short_washing_line", "long_washing_line"], "pose": "proud", "for": 18.0},
	"fernlet": {"where": "here", "pose": "sway", "for": 10.0},
	"thistle": {"where": "person", "pose": "back", "for": 7.0},
	"bell": {"where": "here", "pose": "sway", "for": 6.0},
	"garden": {"where": "plant", "pose": "peer", "for": 11.0},
	"ember": {"where": "thing", "of": ["fire", "lamp"], "pose": "nap", "for": 18.0},
	"frost": {"where": "thing", "of": ["water"], "pose": "wait", "for": 12.0},
	"musicbox": {"where": "here", "pose": "play", "for": 6.0},
	"moonmilk": {"where": "person", "pose": "wait", "for": 5.0, "when": ["night", "dusk"]},
	"stargazer": {"where": "here", "pose": "point", "for": 12.0, "when": ["night", "dusk", "dawn"]},
	"lantern_keeper": {"where": "thing", "of": ["lamp"], "pose": "proud", "for": 6.0, "when": ["night", "dusk"]},
	"little_giant": {"where": "here", "pose": "copy", "for": 20.0},
}
const BESIDE: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]
const CORNERS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const TO_THE_TOE := {"little": 0.56, "grown": 0.66, "grand": 0.95}  ## How near it can stand with its claws up and touch neither shoe nor coat.
const TRY_ON := ["pot", "cup", "hat"]
const ELBOW := {"little": 0.24, "grown": 0.33, "grand": 0.41}  ## How much room it needs to each side when another goes by.
const BETWEEN_CLIMBS := 40.0  ## Seen every time, it would only be in the way.
const PATIENCE := 4.0  ## Seconds it waits for a way past somebody.
const POINTED := ["button", "musicbox", "teacup"]  ## Nobody can sit on these shells.
const OLDER := {"little": 0, "grown": 1, "grand": 2}
const HIGH_SEATS := ["fence", "table", "pot", "flat_stone", "path"]  ## Where one goes when there is no ground left to stand on.
const CORNER := Crabs.ROUND  ## How many tiles off their corner they stay by themselves.
const TOYS := 3  ## And how far off a thing may stand that they go to from there.
const CARRIED := {"can": 1.0, "driftwood": 1.0, "driftwoods": 1.0, "stone": 1.0, "stones": 1.0, "shells": 0.55, "clay": 0.5, "glass": 0.6, "copper": 0.5, "reeds": 0.42,
	"wax": 0.5, "sandstone": 0.5, "bark": 0.5}  ## What one can have in its claws while it walks, and how large it is drawn. See play/crab_helping.gd.
const IN_THE_SAND: Array[Vector3] = [Vector3(-0.42, 0, -0.44), Vector3(0.42, 0, -0.44), Vector3(-0.30, 0, 0.42)]  ## Clear of the bucket, the spade and what has been built.
const UP_THERE := [["proud", 3.5], ["sway", 4.0], ["peer", 3.0], ["point", 3.0], ["dance", 3.5]]  ## What it does on somebody's shell.


## One small crab.
class Pal:
	var c := {}  ## Its place in the saved home.
	var node: Node3D  ## Where it stands and which way it faces.
	var whole := SmallCrabFigure.new()  ## All of it, on joints.
	var prop: MeshInstance3D
	var tile := Vector2i.ZERO
	var path: Array[Vector2i] = []
	var past := {}  ## Tiles on its way, or the one it waits on, with something on them, and where beside that it goes: {tile: Vector3}.
	var hop := {}  ## {from, to, t, high, secs}, in the home's own space. With `climb` it is a walk up or down a steep side.
	var paces_at := Vector3.INF  ## On such a side: where it would be by now if that lay flat, which is what its legs go by.
	var perch := {}  ## What it is sitting on: {uid, at, thing_at}.
	var pose := ""
	var next := {}  ## What to do on getting there: {face, pose, for, on, prop}.
	var wait := 0.0
	var look_in := 0.0  ## Seconds until it looks again for somewhere to stand, when there was nowhere.
	var then := []  ## Poses to go through after this one: [[pose, seconds], ...].
	var since: float:  ## Seconds in this pose.
		get: return whole.since
	var yaw := 0.0
	var joy: float:
		get: return whole.joy
		set(v): whole.joy = v
	var squash: float:
		get: return whole.squash
		set(v): whole.squash = v
	var owed := 0.0  ## Time its body has not been moved on by yet.
	var turn_at := randi() % 2
	var nudge := Vector3.ZERO  ## From the middle of its tile, to be close to somebody.
	var rides: Pal  ## Whose shell it sits on.
	var ride_for := INF  ## Seconds until it gets down again. A game says so itself.
	var lands := NOWHERE  ## The tile kept for it to get down on, on the far side.
	var halted := false  ## On its way, and waiting for somebody to get out of it.
	var halted_for := 0.0
	var sent := Callable()  ## Called when it gets to the end of the way it was sent.
	var flying := false  ## Off the ground in somebody else's hops.
	var small := 3.0  ## Seconds until the next small habit.
	var watch := ""  ## What it looks at: "" for nothing much, "person", "pal" or "point".
	var watch_pal: Pal
	var watch_point := Vector3.ZERO
	var watch_for := 0.0
	var held := false  ## Somebody else is moving it: a hand, or a scene.
	var posing := false  ## Its picture is being taken, so it goes on with what it is doing (play/album.gd).
	var scene := ""  ## The silly thing it is in the middle of, one of `moments` in data/album.json, or "".
	var scene_with := []  ## Who else is in it, as keys (Kin.key, CrabPlay.key).
	var at_work := false  ## It is watering or bringing something (play/crab_helping.gd), so no game or silly thing asks for it.
	var stay := false  ## Keeps where it is, as when it is about to be petted.
	var turn := 0  ## Counts the things it has gone to, so that it goes round them all.
	var offset := Vector3.ZERO  ## Out of the way of somebody's feet.
	var looks := ""
	var dressed := false  ## It has something on, and knows it.
	var astray := 0.0  ## Seconds until it tries the way to its corner again, when there was none.
	var stuck := 0.0  ## Seconds until it looks again for somewhere to stand, when there was nowhere.

	func size() -> float:
		return SmallCrabModels.size_of(c.age)

	func middle() -> Vector3:
		return node.global_transform * Vector3(0, 0.25 * size(), 0)


var pals: Array[Pal] = []
var home: Home  ## Null on a beach.
var flower := Color("f3a0b4")  ## What the garden crab grows.
var games: CrabGames  ## What they do together. Only at home, and not at a friend's.
var went: Callable  ## (pal, where to, what then): told of every walk, so that friends' phones can show the same.
var rung: Callable  ## (pal, what): a sound it makes by itself.
var clothes: Callable  ## (its place in the saved home) to what it wears, as Wardrobe.on() gives it.
var still := false  ## Less movement was asked for.
var follows := false  ## At a friend's: where each one goes is said by the friend's phone, and has to come true here.
var _look: Look
var _rules: Crabs
var _middle: Callable
var _open: Callable
var _find: Callable  ## (from, ends, avoid) to a path.
var _shade := MultiMeshInstance3D.new()
var _now := {"ahead": {}, "taken": {}}  ## What is going on around them this frame, see step(). A friend's phone can say where one goes before the first.
var _tops := {"tin_bath": Vector3(0, 0.13, 0), "big_teapot": Vector3(0, 0.53, 0), "bath_house": Vector3(-0.74, 0.26, -0.28)}  ## In the water, up to its eyes.
var _corner := NOWHERE  ## The middle of their corner, see _find_corner().
var _far := false  ## While one thinks of going further than that for once, see _goes_out().
var _corner_in := 0.0
var _stones_in := 0.0
var _climb_in := 0.0  ## Seconds until the next may stop for a look round on its way over somebody.
var _asked: Pal  ## Who was last asked to stand aside.
var _asked_for := 0.0
var poses := CrabPose.new(self)  ## How each holds itself.
static var _props := {}


func build(look: Look, rules: Crabs, middle: Callable, open: Callable, find: Callable, at_home: Home = null) -> void:
	_look = look
	_rules = rules
	_middle = middle
	_open = open
	_find = find
	home = at_home
	# All their soft shadows on the ground are one draw.
	var patch := Contact.new()
	patch.add(Transform3D.IDENTITY, Vector2(0.44, 0.40), 0.78)
	patch.finish()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = patch.mesh
	many.instance_count = 8
	many.visible_instance_count = 0
	_shade.multimesh = many
	_shade.material_override = patch.material_override
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 40, 40))
	add_child(_shade)
	patch.free()


# --- Who is here --------------------------------------------------------------------------------------------------


func find_pal(uid: int) -> Pal:
	for p in pals:
		if int(p.c.uid) == uid:
			return p
	return null


## Makes those on show match `list`. Someone new appears near `near`.
func show_these(list: Array, near: Vector2i) -> void:
	_corner = _find_corner()
	if _corner != NOWHERE:
		near = _corner
	for p: Pal in pals.duplicate():
		if not list.any(func(c: Dictionary) -> bool: return int(c.uid) == int(p.c.uid)):
			remove(p)
	for c: Dictionary in list:
		var p := find_pal(int(c.uid))
		if p == null:
			p = add(c, free_near(near))
			if home and not is_free(p.tile, p):  # Not a tile to be had, so it is up on something from the start.
				_find_room(p, true)
				p.hop = {}
				p.node.position = p.perch.at if not p.perch.is_empty() else p.rides.node.position if p.rides else p.node.position
				p.whole.settle(p.node.position, p.yaw)
		else:
			p.c = c
			_dress(p)


func add(c: Dictionary, tile: Vector2i) -> Pal:
	var p := Pal.new()
	p.c = c
	p.node = Node3D.new()
	add_child(p.node)
	p.node.add_child(p.whole)
	p.tile = tile
	p.node.position = _middle.call(tile)
	p.yaw = randf() * TAU
	p.wait = randf_range(0.5, 4.0)
	p.node.rotation.y = p.yaw
	pals.append(p)
	_dress(p)
	p.whole.settle(p.node.position, p.yaw)
	return p


func remove(p: Pal) -> void:
	if games:
		games.leave(p)
	pals.erase(p)
	p.node.queue_free()


## Gives it the right mesh for its age, shell and glaze.
func _dress(p: Pal) -> void:
	var worn: Dictionary = clothes.call(p.c) if clothes.is_valid() else {}
	if p.scene == "hat":
		worn = SillyPlay.hat_down(worn)
	var looks := "%s %s %s %d %s %s %s" % [p.c.kind, p.c.age, p.c.shell, int(p.c.glaze), p.c.get("keeps", []), flower.to_html() if p.c.kind == "garden" else "", worn]
	if looks == p.looks:
		return
	p.looks = looks
	p.whole.dress(_look, p.c.kind, p.c.age, p.c.shell, int(p.c.glaze), flower, p.c.get("keeps", []), {}, worn)
	p.dressed = not worn.is_empty()
	p.whole.perky = CrabWays.of(p.c.kind, "perky")
	p.whole.bouncy = CrabWays.of(p.c.kind, "bouncy")


## It climbs out, and its shell stays where it is until somebody takes it.
func leave_shell(p: Pal) -> MeshInstance3D:
	var left := _look.put_mesh(SmallCrabModels.get_mesh(p.c.kind, p.c.age, p.c.shell, int(p.c.glaze), "shell", flower, p.c.get("keeps", [])), self)
	left.transform = p.node.transform * p.whole.transform * p.whole.shell_place()
	p.whole.bare = true
	return left


## Tiles with a crab on them, or that one is going to.
func tiles(but: Pal = null) -> Dictionary:
	var out := {}
	for p in pals:
		if p != but:
			out[p.tile] = true
			if not p.path.is_empty():
				out[p.path[0]] = true
				out[p.path[-1]] = true
			if p.lands != NOWHERE:
				out[p.lands] = true
	return out


func is_free(tile: Vector2i, but: Pal = null) -> bool:
	return _open.call(tile) and not tiles(but).has(tile) and not _now.get("taken", {}).has(tile) and tile != _now.get("tile", Vector2i(-99, 0))


func free_near(tile: Vector2i, but: Pal = null, least := 0) -> Vector2i:
	for r in range(least, 8):
		var ring := []
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				if maxi(absi(x), absi(y)) == r and is_free(tile + Vector2i(x, y), but):
					ring.append(tile + Vector2i(x, y))
		if not ring.is_empty():
			if but == null:
				return ring[0]
			ring.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - but.tile).length_squared() < (b - but.tile).length_squared())
			return ring[0]
	return tile


# --- Every frame --------------------------------------------------------------------------------------------------


## `now`: person (where the player is, in this space), tile, ahead (tiles they are about to step on), action, seated,
## light, crab_moving, drowsy, music, taken (tiles that belong to somebody else), stood (those of them where somebody is
## already), named (those with an animal that has a name on: never to stop on, only to squeeze past), nipper (where he is and whether he is walking: {at, to, moves}, or nothing), roam (whether anyone goes anywhere).
func step(time: float, dt: float, now: Dictionary) -> void:
	_now = now
	_corner_in -= dt
	if _corner_in <= 0.0:
		_corner_in = 0.5
		_corner = _find_corner()
	_stones_in -= dt
	_climb_in -= dt
	_asked_for -= dt
	if _stones_in <= 0.0:
		_stones_in = 0.5
		_find_stones()
	if games:
		games.step(dt)
	var eye := _look.stage.get_camera_3d()
	for p in pals:
		p.astray = maxf(0.0, p.astray - dt)
		if p.posing and p.hop.is_empty():
			if p.rides:
				p.node.position = p.rides.node.transform * p.rides.whole.top().origin
		elif p.rides:
			_ride(p, dt)
		elif not p.held:
			if not p.hop.is_empty():
				_hop_on(p, dt)
			else:
				_move(p, dt)
		elif not p.then.is_empty():  # Somebody else moves it, and it goes on with what it was asked to do.
			p.wait -= dt
			if p.wait <= 0.0:
				_next_pose(p)
		_hold_pose(p, time, dt, eye)
	_lay_shadows()


func _lay_shadows() -> void:
	var many := _shade.multimesh
	var n := 0
	for p in pals:
		if n < many.instance_count and p.node.visible:
			var at := p.node.position
			if p.pose == "held" or p.rides or p.paces_at != Vector3.INF:
				continue
			var s := p.size() * (1.0 - 0.5 * clampf(p.whole.lifted() * 2.0, 0.0, 1.0))
			many.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(s, 1, s)), at + Vector3(0, p.whole.stand, 0)))
			n += 1
	many.visible_instance_count = n


## On top of somebody else's shell, wherever that goes.
func _ride(p: Pal, dt: float) -> void:
	var on := p.rides
	if p.ride_for != INF and (on not in pals or on.held and on.rides == null):  # Picked up, or gone.
		_get_off(p)
		return
	var top := on.node.transform * on.whole.top().origin
	p.tile = on.tile
	if not p.hop.is_empty():
		p.hop.to = top
		_hop_on(p, dt)
		if p.hop.is_empty() and p.ride_for != INF:
			on.squash = 0.8
			on.whole.play("look_out")
		return
	p.node.position = top
	p.yaw = on.node.rotation.y
	if p.ride_for == INF:
		return
	p.wait -= dt
	if p.wait <= 0.0 and not p.then.is_empty():
		_next_pose(p)
	p.ride_for -= dt
	if p.ride_for <= 0.0 and p.rides:
		_get_off(p)


## Whether one could sit on the other's shell. When there is no room anywhere else nobody is choosy about who is the bigger.
func _can_carry(on: Pal, p: Pal, choosy := true) -> bool:
	if on == p or on.held and on.rides == null or not on.node.visible or on.c.kind in POINTED or pals.any(func(o: Pal) -> bool: return o.rides == on):
		return false
	var under := on
	while under:  # Not on top of whoever sits on it.
		if under == p:
			return false
		under = under.rides
	return not choosy or on.rides == null and OLDER[on.c.age] >= OLDER[p.c.age] and on.hop.is_empty()


## Up on somebody's shell for so many seconds, looking pleased about it. `lands` is where it gets down.
func climb_on(p: Pal, on: Pal, seconds: float, lands := NOWHERE) -> void:
	_hold(p, "")
	p.halted = false
	p.perch = {}
	p.nudge = Vector3.ZERO
	p.offset = Vector3.ZERO
	p.held = true
	p.rides = on
	p.ride_for = seconds
	p.lands = lands
	var what: Array = UP_THERE.duplicate()
	what.shuffle()
	act(p, [["climb", 0.5]] + what + [["nap", 30.0]])
	hop_to(p, on.node.position, 0.35, 0.5)
	if on.path.is_empty():
		on.wait = maxf(on.wait, minf(seconds, 6.0) + 0.6)


## Down again, on the far side if it was going somewhere. With nowhere to stand it stays up.
func _get_off(p: Pal) -> void:
	var on := p.rides
	var to := p.lands
	p.lands = NOWHERE
	if to == NOWHERE or not is_free(to, p):
		to = free_near(p.tile, p, 1)
		p.path.clear()
	if not is_free(to, p):
		if on in pals and not on.held:
			p.ride_for = randf_range(8.0, 14.0)
			return
		p.rides = null
		p.held = false
		_find_room(p)
		return
	p.rides = null
	p.ride_for = INF
	p.held = false
	p.tile = to
	set_pose(p, "", 2.5)
	hop_to(p, _middle.call(to), 0.3, 0.45)


## Somewhere to be when its tile is taken: a tile, the top of something, or else somebody's shell. False if there is nothing.
## It squeezes past what is in the way, or hops if that is near. `at_once` is for somebody who has only just been put out.
func _find_room(p: Pal, at_once := false) -> bool:
	var to := free_near(p.tile, p)
	if is_free(to, p) and not at_once and not _is_a_hop(p, _middle.call(to)):
		var found := Squeeze.way(p.tile, p.node.position, self, func(t: Vector2i) -> bool: return is_free(t, p))
		if not found.is_empty():
			p.perch = {}
			p.path = found.path
			p.past = found.past
			return true
	elif is_free(to, p):
		p.perch = {}
		p.tile = to
		_leap(p, _middle.call(to), 0.35)
		return true
	if home == null:
		return false
	var seats := []
	for item: Dictionary in _rules.sim.state.home.items:
		var uid := int(item.uid)
		if not home.things.has(uid) or uid == int(p.perch.get("uid", -1)) or is_taken(uid) or not _rules.sim.plant_at(Sim.tile_of(item)).is_empty():
			continue
		if not (item.id in HIGH_SEATS or _rules.sim.content.objects.get(item.id, {}).get("tags", []).any(func(tag: String) -> bool: return tag in HIGH_SEATS)):
			continue
		var thing: Node3D = home.things[uid]
		if not thing.visible or home.animals.values().any(func(n: Node3D) -> bool: return home.to_local(n.global_position).distance_to(thing.position) < 0.7) \
				or thing.position.distance_to(_now.get("person", Vector3.INF)) < 1.2:
			continue
		var top := top_of(thing, uid)
		if top != Vector3.INF and (at_once or _is_a_hop(p, top)) and top.y - thing.position.y < 1.2 and pals.all(func(o: Pal) -> bool: return o == p or o.perch.is_empty() or top.distance_to(o.perch.at) > 0.8):
			seats.append([uid, top, thing.position])
	if not seats.is_empty():
		seats.sort_custom(func(a: Array, b: Array) -> bool: return a[1].distance_squared_to(p.node.position) < b[1].distance_squared_to(p.node.position))
		var seat: Array = seats[randi() % mini(3, seats.size())]
		p.perch = {"uid": seat[0], "at": seat[1], "thing_at": seat[2]}
		_leap(p, seat[1], 0.5)
		return true
	if not p.perch.is_empty():
		return false
	for choosy: bool in [true, false]:
		for on in pals:
			if (at_once or _is_a_hop(p, on.node.position)) and _can_carry(on, p, choosy):
				climb_on(p, on, randf_range(12.0, 20.0))
				return true
	return false


## Off whatever it is up on, for somebody who puts it elsewhere.
func put_down(p: Pal) -> void:
	p.perch = {}
	p.lands = NOWHERE
	p.halted = false
	if p.rides:
		p.rides = null
		p.ride_for = INF
		p.held = false


## Whether one hop goes there, and not through a wall. Nobody sails over half the garden.
func _is_a_hop(p: Pal, to: Vector3) -> bool:
	return Vector2(to.x - p.node.position.x, to.z - p.node.position.z).length() < Critters.LEAP and (home == null or not home.is_walled(home.tile_at(p.node.position), home.tile_at(to)))


## Whether somebody could stand there.
func is_open(tile: Vector2i) -> bool:
	return _open.call(tile)


## A hop as high and as long as the way there asks for.
func _leap(p: Pal, to: Vector3, high: float) -> void:
	var far := p.node.position.distance_to(to)
	hop_to(p, to, high + 0.10 * far, 0.36 + 0.08 * far)


func _move(p: Pal, dt: float) -> void:
	var walk := not p.path.is_empty()
	if walk:
		_follow_path(p, dt)
		return
	if not p.perch.is_empty():
		# Whatever it sits on may be picked up or put away.
		var thing: Node3D = home.things.get(int(p.perch.uid)) if home else null
		if thing == null or not thing.visible or thing.position.distance_to(p.perch.thing_at) > 0.03:
			get_down(p)
			return
	elif p.stuck > 0.0:
		p.stuck -= dt
	elif not _open.call(p.tile) or p.tile == _now.tile and not _now.walking and not p.stay and not follows:  # Something has been put down where it stood, or the player stands there.
		if _find_room(p):
			return
		if p.past.is_empty() and not _open.call(p.tile) and home and Squeeze.can_pass(self, p.tile):  # It waits beside what was put there.
			p.past = {p.tile: Squeeze.spot(self, p.tile, Vector2i(0, 1))}
		p.stuck = 1.0 + 0.13 * (int(p.c.uid) % 7)  # The garden is full, and looking through all of it takes a while.
	elif _in_one_place(p):
		return
	elif (_now.get("stood", {}).has(p.tile) or _now.get("named", {}).has(p.tile)) and _find_room(p):  # Nipper, a big bird or somebody else has come down right there.
		return
	elif _now.ahead.has(p.tile) and _now.walking:
		_step_aside(p)
	var watcher: Vector3 = _now.person
	var rest: Vector3 = p.node.position
	if p.perch.is_empty():
		if not p.past.is_empty() and (not p.past.has(p.tile) or _open.call(p.tile)):
			p.past = {}
		rest = p.past.get(p.tile, _middle.call(p.tile))
		var clear := Shore.out_of_the_way(rest + p.nudge, watcher)
		var quick := 9.0
		if p.pose == "foot" and _now.action == "" and rest.distance_to(watcher) < 1.15:  # Right up to the toe of a shoe.
			clear = watcher + (rest - watcher).normalized() * (TO_THE_TOE[p.c.age] as float)
			quick = 3.0
			face(p, watcher)
		# From wherever it is: a pat may have stopped it halfway between two tiles.
		p.offset = (p.node.position - rest).lerp(clear - rest, 1.0 - exp(-dt * (quick if p.nudge == Vector3.ZERO else 2.5)))
		p.node.position = rest + p.offset
	p.wait -= dt
	if p.wait <= 0.0 and not p.then.is_empty():
		_next_pose(p)
	elif p.wait <= 0.0 and _now.roam and not p.stay:
		_think(p)


func _follow_path(p: Pal, dt: float) -> void:
	p.offset = Vector3.ZERO
	if p.path[0] == _now.tile or not p.sent.is_valid() and not p.past.has(p.path[0]) and not _open.call(p.path[0]):
		p.path.clear()
		p.sent = Callable()
		p.next = {}
		p.wait = 0.6
		return
	if not follows and not p.sent.is_valid() and _is_met(p):
		p.path.clear()
		p.halted_for = 0.0
		p.wait = 0.6
		go(p, free_near(p.tile, p))  # Said like any other walk, so that friends see it end up in the same place.
		return
	if not p.sent.is_valid() and _give_way(p, dt):
		return
	var aim: Vector3 = p.past.get(p.path[0], _middle.call(p.path[0]))
	if absf(aim.y - p.node.position.y) > 0.3:
		p.tile = p.path.pop_front()
		if absf(aim.y - p.node.position.y) > CLIMBS:
			climb_to(p, aim)
		else:
			hop_to(p, aim, 0.45)
		return
	var gap := Vector3(aim.x - p.node.position.x, 0, aim.z - p.node.position.z)
	var stride := dt * SPEED * CrabWays.of(p.c.kind, "pace") * (1.9 if p.path.size() > 3 else 1.0)
	var ground := aim.y
	if _middle.get_object() is Home:
		var home: Home = _middle.get_object()
		var here := home.tile_at(p.node.position)
		if Slope.has(home.sim, here):  # Up a slope step by step, and not ahead of it.
			ground = home.on_ground(p.node.position, here).y
	p.node.position.y = lerpf(p.node.position.y, ground, 1.0 - exp(-dt * 20.0))
	if gap.length() <= stride:
		p.node.position = Vector3(aim.x, p.node.position.y, aim.z)
		p.tile = p.path.pop_front()
		if p.path.is_empty():
			_arrive(p)
	else:
		p.node.position += gap.normalized() * stride
		p.yaw = atan2(gap.x, gap.z)


## Whether somebody who isn't one of them, such as the line of crablets, has come to stand where it was going next, or has
## come right up to it while it waited for its turn. Then it stops there and thinks again.
func _is_met(p: Pal) -> bool:
	var stood: Dictionary = _now.get("stood", {})
	return stood.has(p.path[0]) and not stood.has(p.tile) or p.halted_for > 0.5 and stood.has(p.tile)


## Two who stand on one tile, whatever brought them there. The later one gets up on the other's shell for a while, or the
## other way round if that suits their size better, or goes to a tile of its own.
func _in_one_place(p: Pal) -> bool:
	for o in pals:
		if o == p or o.tile != p.tile or o.held or o.rides or not o.perch.is_empty() or not o.path.is_empty() or not o.hop.is_empty():
			continue
		if _can_carry(o, p):
			climb_on(p, o, randf_range(9.0, 15.0))
		elif _can_carry(p, o):
			climb_on(o, p, randf_range(9.0, 15.0))
		else:
			_find_room(p)
		return true
	return false


## Whether Nipper is where its next step goes, or is on his way there.
func _meets_nipper(p: Pal) -> bool:
	var he: Dictionary = _now.get("nipper", {})
	if he.is_empty():
		return false
	var to: Vector3 = _middle.call(p.path[0])
	var from := Vector2(p.node.position.x, p.node.position.z)
	var aim := Vector2(to.x, to.z)
	for spot: Vector3 in [he.at, he.to]:
		var at := Vector2(spot.x, spot.z)
		var nearest := Geometry2D.get_closest_point_to_segment(at, from, aim).distance_to(at)
		if absf(spot.y - to.y) < 0.5 and nearest < 0.70 and nearest < from.distance_to(at) - 0.02:
			return true
	return false


## Whoever is in the way of its next step, or nobody.
func _in_the_way(p: Pal) -> Pal:
	var from := Vector2(p.node.position.x, p.node.position.z)
	var to: Vector3 = _middle.call(p.path[0])
	var aim := Vector2(to.x, to.z)
	for o in pals:
		if o == p or o.rides or o.held or not o.perch.is_empty() or not o.node.visible:
			continue
		var place: Vector3 = o.hop.to if not o.hop.is_empty() else o.node.position
		if absf(place.y - to.y) > 0.4:
			continue
		var at := Vector2(place.x, place.z)
		var room: float = minf(0.70, ELBOW[p.c.age] + ELBOW[o.c.age])
		var now := from.distance_to(at)
		var nearest := Geometry2D.get_closest_point_to_segment(at, from, aim).distance_to(at)
		if nearest < room and nearest < now - 0.02:
			return o
		if not o.path.is_empty() and not o.halted:  # Both make for the same spot, and the nearer one has it.
			var goal: Vector3 = _middle.call(o.path[0])
			var gap := Vector2(goal.x, goal.z).distance_to(aim)
			var theirs := Vector2(goal.x, goal.z).distance_to(at)
			var mine := from.distance_to(aim)
			if gap < room and (theirs < mine - 0.01 or absf(theirs - mine) <= 0.01 and int(o.c.uid) < int(p.c.uid)):
				return o
	return null


## With somebody in the way it waits for them to move on, goes round them, or climbs over them. With no way at all it gives up. True while it does not walk.
func _give_way(p: Pal, dt: float) -> bool:
	var o := _in_the_way(p)
	var nipper := o == null and _meets_nipper(p)
	if o == null and not nipper:
		p.halted = false
		p.halted_for = 0.0
		return false
	if not p.halted:
		p.halted = true
		if o:
			look_at_pal(p, o, 1.5)
		else:
			look_at_spot(p, _now.nipper.at + Vector3(0, 0.6, 0), 1.5)
	p.halted_for += dt
	var moving: bool = _now.nipper.moves if nipper else not o.hop.is_empty() or not o.path.is_empty() and (not o.halted or int(o.c.uid) < int(p.c.uid))
	if moving and p.halted_for < 2.5:
		return true
	if p.look_in > 0.0 and p.halted_for < PATIENCE:  # Looking for another way takes a while, so not every frame.
		p.look_in -= dt
		return true
	p.look_in = 0.3
	if _go_round(p) or o and _stands_aside(o, p):
		pass
	elif o and _go_over(p, o):
		p.halted = false
		p.halted_for = 0.0
	elif p.halted_for > PATIENCE and follows:
		p.halted = false
		return false
	elif p.halted_for > PATIENCE:  # Then it wasn't that important.
		p.halted = false
		p.halted_for = 0.0
		p.path.clear()
		p.next = {}
		p.wait = randf_range(0.8, 2.0)
	return true


## Another way to where it was going, or to a tile near there if somebody has that one, if it is not much longer.
func _go_round(p: Pal) -> bool:
	var goal: Vector2i = p.path[-1]
	if not is_free(goal, p):
		if follows:
			return false
		goal = free_near(goal, p)
		if not is_free(goal, p) or Vector2(goal - p.path[-1]).length() > 2.5:
			return false
	if goal == p.tile:
		return false
	var way: Array[Vector2i] = _find.call(p.tile, {goal: true}, _now.ahead.merged(tiles(p)).merged(_now.taken))
	if way.is_empty() or way.size() > p.path.size() + 4:
		return false
	var past: Vector3 = p.node.position - _middle.call(p.tile)
	if Vector2(past.x, past.z).length() > 0.1 and p.tile != _now.get("tile", NOWHERE):  # It has set off already, and goes back first, unless the player stands there.
		way.push_front(p.tile)
	if way == p.path:
		return false
	p.path = _round_the_feet(p.tile, way) if _now.get("action", "") == "floor" else way
	return true


## Whoever is awake and stands in somebody's way takes a step to the side for them.
func _stands_aside(o: Pal, p: Pal) -> bool:
	if follows or not o.path.is_empty() or not o.hop.is_empty() or o.stay or not o.then.is_empty() or o.pose in ["nap", "heap", "hide"] or games and o in games.players or o == _asked and _asked_for > 0.0:
		return false
	var level: float = _middle.call(o.tile).y
	for d: Vector2i in BESIDE + CORNERS:
		var to := o.tile + d
		if is_free(to, o) and _can_cross(o.tile, d) and to not in p.path and not _now.ahead.has(to) and absf(_middle.call(to).y - level) < 0.3 \
				and not _find.call(o.tile, {to: true}, tiles(o)).is_empty():
			_asked = o  # Once is enough. If that did not help there is no use in asking again.
			_asked_for = 6.0
			o.next = {"pose": o.pose, "for": maxf(o.wait, 2.0)}
			_hold(o, "")
			o.path = [to] as Array[Vector2i]
			look_at_pal(o, p, 2.0)
			return true
	return false


## Up on the shell of the one in the way, a look round from there, and down on the other side. If that shell is no seat,
## somebody has just done that or there is a game on, it is over in one leap.
func _go_over(p: Pal, o: Pal) -> bool:
	if p.path.size() < 2 or not o.hop.is_empty() or pals.any(func(other: Pal) -> bool: return other.rides in [p, o]):
		return false
	var at := 0
	while at < p.path.size() and Vector2(p.path[at] - o.tile).length() < 1.0:
		at += 1
	if at == 0 or at >= p.path.size() or at > 2:
		return false
	var to: Vector2i = p.path[at]
	var there: Vector3 = _middle.call(to)
	if not is_free(to, p) and to != p.path[-1] or not _open.call(to) or tiles(p).has(to) or _now.ahead.has(to) or absf(there.y - p.node.position.y) > 0.3:
		return false
	p.path = p.path.slice(at + 1)
	if _climb_in <= 0.0 and _can_carry(o, p) and (games == null or games.game == ""):
		_climb_in = BETWEEN_CLIMBS
		climb_on(p, o, randf_range(3.5, 5.5), to)
		return true
	p.tile = to
	hop_to(p, there, 0.62 * o.size() + 0.35, 0.7)
	o.squash = 0.7
	o.whole.play("startle")
	return true


func _arrive(p: Pal) -> void:
	var n := p.next
	p.next = {}
	if p.sent.is_valid():
		var tell := p.sent
		p.sent = Callable()
		set_pose(p, "", 2.0)
		tell.call(p)
		return
	if n.has("slide") and home and home.things.has(int(n.slide)):  # Up at the top first, and then down it.
		var slide: Node3D = home.things[int(n.slide)]
		if pals.any(func(o: Pal) -> bool: return o != p and int(o.perch.get("uid", -1)) == int(n.slide)):  # One at a time.
			face(p, slide.position)
			set_pose(p, "wait", 3.0)
			return
		p.perch = {"uid": int(n.slide), "at": slide.transform * HomePlay.on_slide(0.0), "thing_at": slide.position}
		hop_to(p, p.perch.at, 0.45, 0.6)
		p.next = {"down": n.slide}
		return
	if n.has("down") and home and home.things.has(int(n.down)):
		var from: Node3D = home.things[int(n.down)]
		p.perch.at = from.transform * HomePlay.on_slide(1.0)
		hop_to(p, p.perch.at, 0.0, 2.0)
		p.hop.rail = from.transform
		p.joy = 1.4
		set_pose(p, "", 2.0)
		return
	if n.has("on") and home and home.things.has(int(n.on)):
		var thing: Node3D = home.things[int(n.on)]
		var top: Vector3 = thing.transform * (n.spot + Vector3(0, HomePlay.SAND_TOP, 0)) if n.has("spot") else top_of(thing, int(n.on))
		if top != Vector3.INF:
			p.perch = {"uid": int(n.on), "at": top, "thing_at": thing.position}
			if n.has("spot"):
				p.perch.spot = n.spot
			hop_to(p, top, 0.5)
	if n.has("face"):
		face(p, n.face)
	set_pose(p, n.get("pose", ""), n.get("for", randf_range(3.0, 7.0)), n.get("prop", ""))


func set_pose(p: Pal, pose: String, seconds: float, prop := "") -> void:
	p.then.clear()
	_take_pose(p, pose, seconds * randf_range(0.8, 1.25), prop)


func _take_pose(p: Pal, pose: String, seconds: float, prop := "") -> void:
	p.pose = pose
	p.whole.since = 0.0
	p.wait = seconds
	_hold(p, prop)


func _next_pose(p: Pal) -> void:
	var on: Array = p.then.pop_front()
	if on[0] == "come":
		come(p, {"pose": "foot", "for": on[1]})
	else:
		_take_pose(p, on[0], on[1])


## One pose after another: [[pose, seconds], ...]. The pose "come" takes it to the player's feet for that long.
func act(p: Pal, scenes: Array) -> void:
	_take_pose(p, scenes[0][0], scenes[0][1])
	p.then = scenes.slice(1)


## Looks at the player, at another crab or at a point for a while.
func look_at_person(p: Pal, seconds: float) -> void:
	p.watch = "person"
	p.watch_for = seconds


func look_at_pal(p: Pal, other: Pal, seconds: float) -> void:
	p.watch = "pal"
	p.watch_pal = other
	p.watch_for = seconds


func look_at_spot(p: Pal, at: Vector3, seconds: float) -> void:
	p.watch = "point"
	p.watch_point = at
	p.watch_for = seconds


func face(p: Pal, point: Vector3) -> void:
	var d := point - p.node.position
	if Vector2(d.x, d.z).length() > 0.05:
		p.yaw = atan2(d.x, d.z)


## Turns to whoever is holding the phone, which is where a finger comes from.
func face_us(p: Pal) -> void:
	var eye := _look.stage.get_camera_3d()
	if eye:
		face(p, to_local(eye.global_position))


func hop_to(p: Pal, to: Vector3, high: float, secs := 0.42) -> void:
	p.hop = {"from": p.node.position, "to": to, "t": 0.0, "high": high, "secs": secs}
	p.offset = Vector3.ZERO
	var d := to - p.node.position
	if Vector2(d.x, d.z).length() > 0.2:
		p.yaw = atan2(d.x, d.z)


## Up or down a side that is too high to hop, on all six legs: to the foot of it, along the earth, and over the edge. Down it
## goes head first.
func climb_to(p: Pal, to: Vector3) -> void:
	var from := p.node.position
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	if flat.length() < 0.3:
		hop_to(p, to, 0.45)
		return
	var whole := flat.length() + absf(to.y - from.y)
	p.hop = {"from": from, "to": to, "t": 0.0, "high": 0.0, "secs": whole / (SPEED * CrabWays.of(p.c.kind, "pace") * 0.8), "climb": true}
	p.offset = Vector3.ZERO
	p.yaw = atan2(flat.x, flat.z)
	p.paces_at = from


func _climb_on(p: Pal, k: float) -> void:
	var from: Vector3 = p.hop.from
	var to: Vector3 = p.hop.to
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var far := flat.length()
	var way := flat / far
	var up := to.y > from.y
	var rise := absf(to.y - from.y)
	var before := far * 0.5 + (-OFF_WALL if up else OFF_WALL)
	var gone := k * (far + rise)
	var high := clampf(gone - before, 0.0, rise)
	p.node.position = from + way * (gone - high) + Vector3(0, high if up else -high, 0)
	var on_it := smoothstep(before - 0.10, before + 0.06, gone) * (1.0 - smoothstep(before + rise - 0.06, before + rise + 0.10, gone))
	p.node.rotation.x = on_it * (-0.5 if up else 0.5) * PI
	p.paces_at = from + way * gone


func _hop_on(p: Pal, dt: float) -> void:
	p.hop.t = minf(1.0, p.hop.t + dt / p.hop.secs)
	var k: float = p.hop.t
	if p.hop.has("climb"):
		_climb_on(p, k)
		if k >= 1.0:
			p.hop = {}
			if p.path.is_empty() and not p.next.is_empty():
				_arrive(p)
		return
	p.node.position = p.hop.from.lerp(p.hop.to, smoothstep(0.0, 1.0, k)) + Vector3(0, sin(k * PI) * p.hop.high, 0)
	if p.hop.has("rail"):  # It looks down it for a moment first.
		p.node.position = p.hop.rail * HomePlay.on_slide(pow(maxf(0.0, k - 0.35) / 0.65, 1.6))
	if k >= 1.0:
		p.hop = {}
		p.squash = 0.6
		if p.path.is_empty() and not p.next.is_empty():
			_arrive(p)


func get_down(p: Pal) -> void:
	if is_free(p.tile, p):
		p.perch = {}
		hop_to(p, _middle.call(p.tile), 0.3)
	elif not _find_room(p):
		var thing: Node3D = home.things.get(int(p.perch.uid)) if home else null
		if thing and thing.visible and thing.position.distance_to(p.perch.thing_at) <= 0.03:  # Then it stays where it is.
			p.next = {}
			p.wait = randf_range(4.0, 8.0)
		else:
			p.perch = {}
			_find_room(p)


func _can_cross(from: Vector2i, d: Vector2i) -> bool:
	return home == null or home.can_cross(from, d)


func _step_aside(p: Pal) -> void:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var t := p.tile + d
		if is_free(t, p) and _can_cross(p.tile, d) and not _now.ahead.has(t) and absf(_middle.call(t).y - _middle.call(p.tile).y) < 0.3:
			p.path = [t] as Array[Vector2i]
			p.next = {"pose": p.pose if p.pose != "hide" else "", "for": maxf(p.wait, 2.0)}
			_hold(p, "")
			return


## The highest point of a thing near its middle, to sit on, in the home's own space.
func top_of(thing: Node3D, uid: int) -> Vector3:
	var id: String = _rules.sim.by_uid(uid).get("id", "")
	if not _tops.has(id):
		var best := Vector3.INF
		var solid := ObjectModels.get_mesh(id).generate_triangle_mesh()
		for x: float in [0.0, 0.12, -0.12] if Sizes.kind(id) != "washing_line" else [0.55]:
			for z: float in [0.0, 0.06, -0.06, 0.12]:
				var hit := solid.intersect_ray(Vector3(x, 4.0, z), Vector3.DOWN)
				if not hit.is_empty() and (best == Vector3.INF or hit.position.y > best.y + 0.02):
					best = hit.position
		_tops[id] = best
	return thing.transform * (_tops[id] as Vector3) if _tops[id] != Vector3.INF else Vector3.INF


# --- What it does next --------------------------------------------------------------------------------------------


func go(p: Pal, to: Vector2i, next := {}) -> bool:
	p.sent = Callable()
	p.nudge = Vector3.ZERO
	p.halted = false
	if p.rides and p.ride_for != INF:
		_get_off(p)
		if p.rides:
			return false
	if not p.perch.is_empty():
		_say_where(p, to, next)
		p.next = next
		get_down(p)
		return true
	_hold(p, next.get("prop", "") if CARRIED.has(next.get("prop", "")) else "")
	p.pose = ""
	p.then.clear()
	p.next = next
	if to == p.tile:
		p.path.clear()  # It may have been on its way past here.
		_say_where(p, to, next)
		_arrive(p)
		return true
	var way: Array[Vector2i] = _find.call(p.tile, {to: true}, _now.ahead.merged(tiles(p)).merged(_now.taken))
	if way.is_empty():  # A crowd. They can squeeze past each other.
		way = _find.call(p.tile, {to: true}, _now.ahead.merged(_now.taken))
	if way.is_empty() and not _now.get("named", {}).is_empty():  # Nor does an animal in a passage shut anybody in.
		var past: Dictionary = _now.ahead.merged(_now.taken)
		for t: Vector2i in _now.named:
			if t != to and not _now.ahead.has(t):
				past.erase(t)
		way = _find.call(p.tile, {to: true}, past)
	if way.is_empty():
		p.next = {}
		p.wait = 2.0
		return false
	_say_where(p, to, next)  # Not before: friends would see it walk off to where it can't go.
	p.path = _round_the_feet(p.tile, way) if _now.get("action", "") == "floor" else way
	return true


func _say_where(p: Pal, to: Vector2i, next: Dictionary) -> void:
	if went.is_valid():
		went.call(p, to, next)


## The same way, but never across a corner of the player's own tile, where the legs of somebody on the ground may be.
func _round_the_feet(from: Vector2i, way: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for to in way:
		for corner: Array in [[Vector2i(from.x, to.y), Vector2i(to.x, from.y)], [Vector2i(to.x, from.y), Vector2i(from.x, to.y)]]:
			if from.x != to.x and from.y != to.y and corner[0] == _now.tile:
				out.append(corner[1])
		out.append(to)
		from = to
	return out


## Walks these tiles one after another, whatever stands on them, and then calls `then` with the crab. If it is stopped on the
## way, because somebody picks it up, pats it or stands in front of it, `then` is never called. True if it has set off.
func send(p: Pal, way: Array, then: Callable) -> bool:
	if p.held or not p.perch.is_empty() or way.is_empty():
		return false
	if games:
		games.leave(p)
	if went.is_valid():
		went.call(p, way[-1], {})
	_hold(p, "")
	p.pose = ""
	p.then.clear()
	p.next = {}
	p.path.assign(way)
	p.sent = then
	return true


## Beside the player, where it will not be trodden on.
func come(p: Pal, next := {}) -> void:
	go(p, _way_beside(p, _now.tile), {"face": _now.person, "pose": "", "for": 3.0}.merged(next, true))


## The tile next to another that it can get to soonest: straight beside it if there is one, or else at a corner.
## With the way shut just now it is still one of those, and never one through a wall that only looks near.
func _way_beside(p: Pal, tile: Vector2i) -> Vector2i:
	var shut := Vector2i.MAX
	for ring: Array in [BESIDE, CORNERS]:
		var ends := {}
		for d: Vector2i in ring:
			if is_free(tile + d, p) and _can_cross(tile, d) and absf(_middle.call(tile + d).y - _middle.call(tile).y) < 0.3:
				ends[tile + d] = true
		if ends.has(p.tile):
			return p.tile
		if not ends.is_empty():
			var way: Array[Vector2i] = _find.call(p.tile, ends, _now.ahead.merged(_now.taken))
			if not way.is_empty():
				return way[-1]
			if shut == Vector2i.MAX:
				shut = ends.keys()[0]
	return shut if shut != Vector2i.MAX else free_near(tile, p, 1)


## Where their nook stands in the garden, or without one a spot they have found for themselves (Crabs.corner). They keep to
## that corner, so that nobody has to garden round them, and what stands near it is what they play with. They still come when
## they are called, when somebody sits down, and to a bigger shell. NOWHERE in a house, on a beach, and on a visit.
func _find_corner() -> Vector2i:
	if home == null or follows:
		return NOWHERE
	for item: Dictionary in _rules.sim.state.home.items:
		if item.id == Crabs.NOOK and home.things.has(int(item.uid)) and not House.is_up(Sim.tile_of(item)):
			return Sim.tile_of(item)
	if Rooms.is_inside(_rules.sim) or pals.any(func(p: Pal) -> bool: return p.c.has("by")):  # With friends over, they are where the friends are.
		return NOWHERE
	return _rules.corner()


## One at a time leaves the corner now and then, for a bath, the big teapot, or what its kind likes best. It comes back after.
func _goes_out(p: Pal) -> bool:
	if pals.any(func(o: Pal) -> bool: return o != p and not in_corner(o.tile, TOYS)):
		return false
	_far = true
	var goes := _bathes(p) or _waits_for_the_pot(p) or _do_habit(p)
	_far = false
	return goes


## Whether a tile belongs to the corner, or `far` tiles round it. Every tile does without one.
func in_corner(tile: Vector2i, far := CORNER) -> bool:
	if _corner == NOWHERE:
		return true
	return maxi(absi(tile.x - _corner.x), absi(tile.y - _corner.y)) <= far and _rules.sim.terrace_of(tile) == _rules.sim.terrace_of(_corner)


## Back to the corner, if it isn't there and there is a way.
func _go_home(p: Pal) -> bool:
	if p.astray > 0.0 or in_corner(p.tile, TOYS):
		return false
	var to := free_near(_corner, p, 1)
	if in_corner(to, TOYS) and go(p, to, {"for": randf_range(2.0, 5.0)}):
		return true
	p.astray = 20.0
	return false


## Down the slide, or into the sand, or up on the wood over the nook: whatever there is in the corner.
func _plays(p: Pal) -> bool:
	for what: String in [["crab_slide", "sandpit", Crabs.NOOK], ["sandpit", "crab_slide", Crabs.NOOK]].pick_random():
		var at := _beside(p, [what], false, what != "sandpit")
		if at.is_empty():
			continue
		match what:
			"crab_slide": return go(p, at[0], {"slide": at[2]})
			"sandpit":
				var room := IN_THE_SAND.filter(func(spot: Vector3) -> bool: return not pals.any(func(o: Pal) -> bool: return o != p and o.perch.get("spot") == spot or o.next.get("spot") == spot))
				if not room.is_empty():
					return go(p, at[0], {"on": at[2], "spot": room.pick_random(), "pose": "dig", "for": 12.0, "prop": "mound"})
			_:
				if randf() < 0.4:
					return go(p, at[0], {"on": at[2], "pose": ["proud", "sway"].pick_random(), "for": 9.0})
	return false


func _think(p: Pal) -> void:
	var close := _rules.closeness(p.c)
	var gap := Vector2(p.tile - (_now.tile as Vector2i)).length()
	if home == null:  # Out for a walk together.
		if gap > 2.3:
			come(p, {"for": 1.2})
		else:
			p.wait = 0.7
			if randf() < 0.25:
				_do_habit(p)
		return
	var shell := int(p.c.get("for_uid", -1))
	if shell >= 0 and home.things.has(shell) and randf() < 0.7:
		var tile := Sim.tile_of(_rules.sim.by_uid(shell))
		go(p, free_near(tile, p, 1), {"face": home.things[shell].position, "pose": "peer", "for": 12.0})
		return
	if shell < 0 and _rules.wants_shell(p.c) and randf() < 0.5:
		var at := _beside(p, ["pot", "water_bowl", "table", "crab_nook"])
		go(p, at[0] if not at.is_empty() else _somewhere(p), {"pose": "try", "for": 8.0, "prop": TRY_ON[randi() % TRY_ON.size()]})
		return
	if _corner != NOWHERE:
		if _go_home(p):
			return
		if close == 3 and _now.seated and gap > 1.6 and randf() < 0.3:
			come(p, {"for": 10.0, "pose": "nap"})
			return
		if in_corner(p.tile, TOYS):
			if randf() < 0.07 and _goes_out(p) or randf() < 0.4 and _plays(p) or randf() < 0.5 and _do_habit(p):
				return
			go(p, _somewhere(p), {"for": randf_range(2.0, 6.0)})
			return
	if close == 0 and gap < 2.0 and randf() < 0.6:  # Not sure of you yet.
		go(p, _somewhere(p, 3), {"pose": "", "for": 5.0, "face": _now.person})
		return
	if close >= 2 and gap > 3.5 - 0.5 * close and randf() < 0.45 or close >= 1 and randf() < 0.12 or close == 3 and _now.seated and gap > 1.6:
		come(p, {"for": 10.0 if _now.seated else 5.0, "pose": "nap" if close == 3 and _now.seated else ""})
		return
	if _tries_out(p):
		return
	if randf() < (0.34 if _likes_the_pool() else 0.16) and _bathes(p):
		return
	if _rules.sim.state.home.items.any(func(t: Dictionary) -> bool: return t.id == "big_teapot") and randf() < 0.20 and _waits_for_the_pot(p):
		return
	if randf() < 0.62 and _do_habit(p):
		return
	go(p, _somewhere(p), {"for": randf_range(2.0, 6.0)})


## Warm water, and the evening to sit in it.
func _likes_the_pool() -> bool:
	return home != null and _now.light in Cosy.NIGHT and not BathHouse.warm(_rules.sim).is_empty()


## The tin bath is for everybody, one at a time, for as long as they like.
func _bathes(p: Pal) -> bool:
	var of := ["tin_bath"]
	if _likes_the_pool():
		of.append(BathHouse.ID)
	var at := _beside(p, of, false, true)
	if at.is_empty():
		return false
	go(p, at[0], {"on": at[2], "pose": "nap" if randf() < 0.5 else "sway", "for": 24.0})
	return true


## The big teapot holds one. Everybody else stands beside it and looks as if they had all day.
func _waits_for_the_pot(p: Pal) -> bool:
	var at := _beside(p, ["big_teapot"], false, true)
	if not at.is_empty():
		return go(p, at[0], {"on": at[2], "pose": "nap" if randf() < 0.4 else "sway", "for": 26.0})
	at = _beside(p, ["big_teapot"])
	return not at.is_empty() and go(p, at[0], {"face": at[1], "for": 14.0})


## Whether one of them sits on or in a thing now.
func is_taken(uid: int) -> bool:
	return pals.any(func(p: Pal) -> bool: return int(p.perch.get("uid", -1)) == uid)


func _do_habit(p: Pal) -> bool:
	var h: Dictionary = HABITS.get(p.c.kind, {})
	if h.is_empty() or h.has("when") and _now.light not in h.when:
		return false
	var how := {"pose": h.pose, "for": h["for"], "prop": h.get("prop", "")}
	if h.pose == "sway" and p.c.kind == "fernlet" and not _now.music:
		return false
	match h.where:
		"here":
			go(p, _somewhere(p) if home and randf() < 0.6 else p.tile, how)
			return true
		"person":
			if in_corner(_now.tile, TOYS) and (not h.has("when_doing") or _now.action in h.when_doing):
				come(p, how)
				return true
			var at := _beside(p, h["else"][1]) if h.has("else") else []
			if at.is_empty():
				return false
			go(p, at[0], how.merged({"face": at[1]}))
			return true
		"plant", "thing":
			var at := _beside(p, h.get("of", []), h.where == "plant")
			if at.is_empty():
				return false
			go(p, at[0], how.merged({"face": at[1]}))
			return true
		"on":
			var at := _beside(p, h.of, false, true)
			if at.is_empty():
				return false
			go(p, at[0], how.merged({"on": at[2]}))
			return true
	return false


## A free tile beside one of the things with these tags or ids: [tile, where the thing is, its uid], or nothing.
## Each time it is the next one along, so in the end it goes round them all. From their corner only what stands there counts,
## unless it goes `far`.
func _beside(p: Pal, of: Array, plants := false, alone := false, far := _far) -> Array:
	if home == null:
		return []
	var sim := _rules.sim
	var found := []
	if plants:
		found = sim.state.home.plants.filter(func(t: Dictionary) -> bool: return int(t.stage) >= 1)
	else:
		found = sim.state.home.items.filter(func(t: Dictionary) -> bool:
			return t.id in of or sim.content.objects.get(t.id, {}).get("tags", []).any(func(tag: String) -> bool: return tag in of))
	if alone:  # Only one crab fits on top, and nothing else may be growing there.
		found = found.filter(func(t: Dictionary) -> bool:
			return sim.plant_at(Sim.tile_of(t)).is_empty() and not pals.any(func(o: Pal) -> bool: return o != p and int(o.perch.get("uid", -1)) == int(t.uid)))
	if in_corner(p.tile, TOYS) and not far:  # From anywhere else, everything will do: it hasn't found a way back.
		found = found.filter(func(t: Dictionary) -> bool: return in_corner(Sim.tile_of(t), TOYS))
	for i in found.size():
		p.turn += 1
		var thing: Dictionary = found[p.turn % found.size()]
		if not home.things.has(int(thing.uid)):
			continue
		var tile := Sim.tile_of(thing)
		var level := sim.terrace_of(tile)
		var spots := []
		for cell: Vector2i in [tile] if plants else sim.cells(thing.id, tile, int(thing.turn)):
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				if is_free(cell + d, p) and sim.terrace_of(cell + d) == level:
					spots.append(cell + d)
		if not spots.is_empty():
			return [spots[randi() % spots.size()], home.things[int(thing.uid)].position, int(thing.uid)]
	return []


## Ground that came not long ago, which they go and try out for a day. The game puts it here (play/growth_play.gd).
var fresh: Array[Vector2i] = []
const TRIES_OUT := 0.28  ## How often, when one thinks of what to do next.


func _tries_out(p: Pal) -> bool:
	if fresh.is_empty() or randf() > TRIES_OUT:
		return false
	var t: Vector2i = fresh.pick_random()
	return is_free(t, p) and go(p, t, {"pose": ["peer", "proud", "sway"].pick_random(), "for": randf_range(4.0, 8.0)})


func _somewhere(p: Pal, away := 0) -> Vector2i:
	for i in 12:
		var t := p.tile + Vector2i(randi_range(-3, 3), randi_range(-3, 3))
		if is_free(t, p) and Vector2(t - (_now.tile as Vector2i)).length() >= away and (in_corner(t) or not in_corner(p.tile, TOYS)):
			return t
	return p.tile


# --- How it holds itself ------------------------------------------------------------------------------------------


static func _prop(what: String) -> ArrayMesh:
	if not _props.has(what):
		var m := MeshKit.new(5)
		match what:
			"beads":
				for i in 4:
					m.ball(Vector3(-0.21 + i * 0.14, 0.035, 0.03 * (i % 2)), Vector3(0.05, 0.035, 0.05), Color(["f4ead2", "6fa0a8", "d9694a", "e9b44c"][i]), 7, 4)
			"mound": m.ball(Vector3(0, 0.0, 0.05), Vector3(0.15, 0.08, 0.12), Color("8a6a50"), 9, 4, 0.12)
			"stone": m.ball(Vector3.ZERO, Vector3(0.09, 0.07, 0.08), Color("9aa0a6"), 9, 6, 0.10)
			"drop": m.ball(Vector3.ZERO, Vector3(0.06, 0.075, 0.06), Color("8fd0e6"), 9, 6)
			"berry": m.ball(Vector3.ZERO, Vector3(0.085, 0.08, 0.085), Color("c8324f"), 10, 7)
			"wool":  # A ball of it, and a good deal that has come off, all round it like a nest.
				var wool := Color("d9694a")
				m.ball(Vector3(0.0, 0.07, -0.01), Vector3(0.105, 0.095, 0.105), wool, 11, 8)
				for i in 7:
					var wide := 0.112 + 0.012 * (i * 3 % 7)
					var lie := Transform3D(Basis(Vector3.UP, i * 0.9) * Basis(Vector3.RIGHT, 0.22 + 0.05 * (i % 3)), Vector3(cos(i * 2.4) * 0.022, 0.028 + 0.010 * (i % 4), sin(i * 2.4) * 0.022))
					m.tube(range(15).map(func(k: int) -> Vector3: return lie * Vector3(cos(k * TAU / 14.0) * wide, sin(k * TAU / 14.0 * 3.0) * 0.012, sin(k * TAU / 14.0) * wide)), range(15).map(func(_k: int) -> float: return 0.013), wool.darkened(0.06 * (i % 3)), 5, 14)
				m.tube([Vector3(0.10, 0.03, 0.10), Vector3(0.17, 0.05, 0.15), Vector3(0.20, 0.11, 0.13), Vector3(0.16, 0.14, 0.10)], [0.013, 0.013, 0.012, 0.010], wool, 5, 8)
			"can":
				m.tube([Vector3(0, -0.10, 0), Vector3(0, 0.06, 0), Vector3(0, 0.08, 0)], [0.105, 0.09, 0.07], Color("6fa0a8"), 12, 3)
				m.tube([Vector3(0, -0.05, 0.08), Vector3(0, 0.03, 0.19), Vector3(0, 0.07, 0.24)], [0.026, 0.022, 0.034], Color("6fa0a8"), 7, 3)
				m.tube([Vector3(0, 0.07, -0.07), Vector3(0, 0.14, -0.02), Vector3(0, 0.13, 0.05), Vector3(0, 0.07, 0.07)], [0.013, 0.013, 0.013, 0.013], Color("fbf5e8"), 5, 6)
			"stream":  # What comes out of it, from its mouth down.
				for i in 9:
					var t := 0.06 + i * 0.03
					m.ball(Vector3(sin(i * 2.1) * 0.035, -t * t * 3.2, t * 0.55), Vector3(0.013, 0.02, 0.013), Color("a9dcec"), 6, 4)
			"driftwood", "driftwoods":
				m.stuff = "wood"
				for i in 1 + int(what == "driftwoods"):
					m.stick(Vector3(-0.42 + 0.06 * i, 0.12 * i, 0.03 * i), Vector3(0.42 + 0.04 * i, 0.12 * i + 0.02, 0.02), 0.062, m.vary(Color("c9b79c"), 0.08), 9)
			"stones":
				m.ball(Vector3(-0.07, 0, 0), Vector3(0.10, 0.075, 0.09), Color("9aa0a6"), 9, 6, 0.10)
				m.ball(Vector3(0.08, 0.05, 0.01), Vector3(0.09, 0.07, 0.08), Color("bdbab0"), 9, 6, 0.10)
			"shells", "clay", "glass", "copper", "reeds", "wax", "sandstone", "bark":
				_props[what] = PatchModels.gift(what)
				return _props[what]
			"bite": m.ball(Vector3.ZERO, Vector3(0.05, 0.045, 0.05), Color("c8324f"), 8, 5)
			"hat":
				m.ball(Vector3(0, 0.02, 0), Vector3(0.24, 0.03, 0.24), Color("f2b632"), 12, 4)
				m.ball(Vector3(0, 0.05, 0), Vector3(0.15, 0.12, 0.15), Color("f2b632"), 11, 6)
			"pot": m.tube([Vector3(0, 0.0, 0), Vector3(0, 0.16, 0), Vector3(0, 0.20, 0)], [0.17, 0.12, 0.10], Color("c9714f"), 10, 3)
			"cup":
				m.tube([Vector3(0, 0.0, 0), Vector3(0, 0.12, 0), Vector3(0, 0.15, 0)], [0.15, 0.11, 0.05], Color("fbf5e8"), 10, 3)
				m.tube([Vector3(0.13, 0.03, 0), Vector3(0.21, 0.06, 0), Vector3(0.12, 0.11, 0)], [0.018, 0.018, 0.018], Color("6fa0a8"), 5, 5)
		var seen: Variant = MeshKit.seen
		MeshKit.seen = null
		_props[what] = m.mesh()
		MeshKit.seen = seen
	return _props[what]


# --- In world/crab_pose.gd ------------------------------------------------------------------------------------


func _hold_pose(p: Pal, time: float, dt: float, eye: Camera3D) -> void:
	poses._hold_pose(p, time, dt, eye)


func _find_stones() -> void:
	poses._find_stones()


func _hold(p: Pal, what: String, mesh: Mesh = null) -> void:
	poses._hold(p, what, mesh)


func eat(p: Pal, mesh: Mesh) -> void:
	poses.eat(p, mesh)
