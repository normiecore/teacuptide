class_name SillyPlay
extends Node
## Small silly things that animals and crabs do with what the player has made: asleep in a pot, up on the beach ball, under a
## hat that is far too big. One at a time, now and then, when nobody wants anything of anybody. Nobody announces them, nothing
## is used up, moved or saved, and a touch ends one at once.
## Whoever is in the middle of one has `scene` set, a key of `moments` in data/album.json, and `scene_with`. While a card is
## held up (`posing`, see play/album.gd) it goes on for as long as that takes. None begins while friends are here.

const FIRST := [30.0, 60.0]  ## Seconds of quiet before the first on a visit,
const BETWEEN := [55.0, 120.0]  ## and between one and the next.
const TRY_AGAIN := 12.0
const LASTS := [20.0, 32.0]
const GETS_THERE := 24.0  ## Seconds somebody has to get to where it is to be.
const AROUND := 9.0  ## Metres from the player, or nobody would see it.
const KEEPS_OFF := 1.05  ## Nearer than this the player wants the thing for something.
const BACK_TO_IT := 40.0  ## Seconds in which again() still works.
const SIDE: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]

## What a small crab does with a thing: the things it can be, whether it is up on it or beside it, and what it does there, one
## after another and round again. "ages" are those it looks right for.
const CRAB := {
	"pot": {"of": ["pot", "clay_pot", "clay_nest"], "on": true, "ages": ["little"], "poses": [["nap", 60.0]]},
	"ball": {"of": ["beach_ball"], "on": true, "ages": ["little", "grown"], "poses": [["sway", 7.0], ["proud", 5.0]]},
	"throne": {"of": ["armchair", "rocking_chair", "deck_chair", "dining_chair", "log_stool"], "on": true, "ages": ["little", "grown", "grand"], "poses": [["proud", 8.0], ["nap", 9.0]]},
	"mirror": {"of": ["mirror"], "on": false, "ages": ["little", "grown", "grand"], "poses": [["peer", 5.0], ["proud", 6.0], ["tip", 2.4]]},
	"statue": {"of": ["crab_statue"], "on": false, "ages": ["little", "grown", "grand"], "poses": [["proud", 60.0]]},
	"tangle": {"of": ["knitting_basket"], "on": false, "ages": ["little", "grown"], "poses": [["try", 8.0], ["shy", 3.0]], "prop": "wool"},
}
## How high the seat is, where the top of the thing is its back.
const SEAT_AT := {"armchair": Vector3(0, 0.45, 0.10), "dining_chair": Vector3(0, 0.45, 0.02), "rocking_chair": Vector3(0, 0.45, 0.05), "deck_chair": Vector3(0, 0.35, 0.05)}
const TAGS := {"try": "try", "bath": "bath"}  ## What they have always done, and is worth a picture too.
const BATHS := ["tin_bath", "big_teapot"]
const SOFT_HATS := ["woolly_hat", "night_cap", "straw_hat"]  ## Deep enough. The eyes come through the others.

var game: Node
var now := {}  ## The one going on: {what, part, left, group, pal, one, other, thing, at}. `part` 0 is on the way there.
var _next := 0.0
var _before := {}  ## The last one, and when it ended, for again().
var _lately := []  ## What there has been, the longest ago first.
var _clock := 0.0
var _r := RandomNumberGenerator.new()  ## Its own, so that nothing else goes differently for it.


func _init(main: Node) -> void:
	game = main
	_r.seed = hash(GameClock.time())  # And the same in a test each time.


func begin() -> void:
	stop()
	_before = {}
	_next = _r.randf_range(FIRST[0], FIRST[1])


# --- Who and what is here -----------------------------------------------------------------------------------------


func _crabs() -> SmallCrabs:
	var group: SmallCrabs = game.housemates.crabs if game.rooms.on() else game.crabs.at_home
	return group if is_instance_valid(group) else null


func _kin() -> KinPlay:
	var from: KinPlay = game.housemates if game.rooms.on() else game.kin
	return from if is_instance_valid(from.out) else null


func _items() -> Array:
	return game.sim.state.home.items.filter(func(t: Dictionary) -> bool:
		return game.home.things.has(int(t.uid)) and game.home.things[int(t.uid)].visible and not House.is_up(Sim.tile_of(t)) and _off(game.home.things[int(t.uid)].position) < AROUND)


func _off(place: Vector3) -> float:
	return Vector2(place.x - game.person.position.x, place.z - game.person.position.z).length()


## Nobody wants anything, and it is the player's own home with nobody else in it.
func _is_quiet() -> bool:
	return game.shore == null and game.kin._calm() and game.here_sim() == game.sim and game.together.party == null and not game.sim.is_first_visit() and not game.walker.is_walking()


static func _idle_crab(p: SmallCrabs.Pal) -> bool:
	return not p.held and not p.stay and p.rides == null and p.hop.is_empty() and p.then.is_empty() and not p.sent.is_valid() and p.node.visible and p.scene == "" and not p.c.has("by") and int(p.c.uid) >= 0


func _free_crabs(group: SmallCrabs) -> Array:
	return group.pals.filter(func(p: SmallCrabs.Pal) -> bool:
		return _idle_crab(p) and p.perch.is_empty() and not (group.games and p in group.games.players) and not group.pals.any(func(o: SmallCrabs.Pal) -> bool: return o.rides == p) and _off(p.node.position) < AROUND)


func _free_animals(kin: KinPlay) -> Array:
	return kin.out.ones.filter(func(one: Critters.One) -> bool:
		return not one.own.is_empty() and one.own.met and one.spot == "ground" and one.scene == "" and not one.asleep and not one.held and one.gentle_left <= 0.0 and not kin._busy(one) and not KinPlay._moves(one) and _off(one.node.position) < AROUND)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_clock += dt
	_tag()
	if not now.is_empty():
		_go_on(dt)
		return
	_next -= dt
	if _next > 0.0 or not _is_quiet():
		return
	_next = _r.randf_range(BETWEEN[0], BETWEEN[1]) if _start_any() else TRY_AGAIN


## Those who try on a cup or lie in the tin bath do that by themselves (world/small_crabs.gd).
func _tag() -> void:
	var group := _crabs()
	if group == null:
		return
	for p in group.pals:
		if p.posing or p.scene != "" and not TAGS.has(p.scene):
			continue
		var what := ""
		if p.c.has("by") or int(p.c.uid) < 0 or not p.hop.is_empty() or not p.path.is_empty():
			pass
		elif p.pose == "try" and p.prop:
			what = "try"
		elif not p.perch.is_empty() and p.pose in ["nap", "sway"] and game.sim.by_uid(int(p.perch.uid)).get("id", "") in BATHS:
			what = "bath"
		if what == p.scene or not now.is_empty() and now.get("pal") == p:
			continue
		p.scene = what
		p.scene_with = []


func _start_any() -> bool:
	var can: Array = (CRAB.keys() + ["hat", "share", "pillow"]).filter(func(what: String) -> bool: return what not in _lately)
	_shuffle(can)
	return (can + _lately).any(start)  # What was longest ago comes first again.


## Begins one by name, if there is somebody for it. True if they have set about it.
func start(what: String) -> bool:
	stop()
	var begun := false
	match what:
		"hat": begun = _start_hat()
		"share": begun = _start_rug()
		"pillow": begun = _start_pillow()
		_: begun = _start_crab(what)
	if begun:
		_lately.erase(what)
		_lately.append(what)
		now.merge({"what": what, "part": 0, "left": GETS_THERE})
	return begun


## Whatever is going on is over, and they do as they like.
func stop() -> void:
	if now.is_empty():
		return
	var was := now
	now = {}
	if was.part == 1:
		_before = was.merged({"ended": _clock})
	if was.has("pal") and is_instance_valid(was.pal.node):
		_let_crab_be(was)
	for who: String in ["one", "other"]:
		if was.has(who) and is_instance_valid(was[who].node):
			var one: Critters.One = was[who]
			one.scene = ""
			one.scene_with = []
			if was.what == "share" and one.seat.get("cosy", false):
				one.seat.stay = 0.0


func _let_crab_be(was: Dictionary) -> void:
	var p: SmallCrabs.Pal = was.pal
	p.scene = ""
	p.scene_with = []
	p.nudge = Vector3.ZERO
	if was.what == "hat" and is_instance_valid(was.group):
		was.group._dress(p)
	if p.prop and p.prop.name.begins_with("wool"):
		p.prop.queue_free()
		p.prop = null
	if p.pose == was.get("pose", "") and p.then.is_empty():  # Unless somebody has just touched it, and it has an answer to give.
		p.wait = 0.5


## Back to what one of them was in the middle of just now, for a picture of it. `who` is a key as in Kin.key and CrabPlay.key.
func again(who: String) -> bool:
	if not now.is_empty() and who in _keys(now):
		if now.part == 1:
			_take_up()
		return now.part == 1
	if _before.is_empty() or who not in _keys(_before) or _clock - _before.ended > BACK_TO_IT or not _is_there(_before) or _before.what in ["share", "pillow"]:
		return false
	var it := _before
	_before = {}
	stop()
	now = it
	now.erase("ended")
	_arrived()
	_take_up()
	return true


## A touch gave it something else to do, and it leaves that again.
func _take_up() -> void:
	if now.has("pal") and now.pal.pose != now.get("pose", ""):
		now.pal.then.clear()
		now.turn = 0
		_next_pose(now.pal, now.group)


## What somebody was in the middle of until a second ago, or "".
func just_now(who: String) -> String:
	return "" if _before.is_empty() or who not in _keys(_before) or _clock - _before.ended > 1.0 else _before.what


func _keys(it: Dictionary) -> Array:
	var out := []
	if it.has("pal"):
		out.append(CrabPlay.key(it.pal.c))
	for who: String in ["one", "other"]:
		if it.has(who):
			out.append(Kin.key(it[who].own))
	return out


## Whether everybody and everything in it is still where it was.
func _is_there(it: Dictionary) -> bool:
	if it.has("pal"):
		if not is_instance_valid(it.group) or not is_instance_valid(it.pal.node) or it.pal not in it.group.pals or it.group != _crabs() or it.pal.held:
			return false
		if it.part == 1 and it.has("spot") and (it.pal.perch.get("uid", -1) != int(it.thing.uid)):
			return false
	for who: String in ["one", "other"]:
		if it.has(who) and (not is_instance_valid(it[who].node) or it[who].node.is_queued_for_deletion() or _kin() == null or it[who] not in _kin().out.ones):
			return false
	if it.has("thing"):
		var node: Node3D = game.home.things.get(int(it.thing.uid))
		return is_same(game.sim.by_uid(int(it.thing.uid)), it.thing) and node != null and node.visible and node.position.distance_to(it.at) < 0.03
	return true


func _is_posing() -> bool:
	return now.has("pal") and now.pal.posing or now.has("one") and now.one.posing or now.has("other") and now.other.posing


func _go_on(dt: float) -> void:
	if _is_posing():
		return
	if not _is_there(now) or game.together.party != null or game.shore != null or game.build.on:
		stop()
		return
	now.left -= dt
	if now.left <= 0.0:
		stop()
		return
	match now.what:
		"hat": _hat(dt)
		"share": _rug(dt)
		_: _crab(dt)


func _arrived() -> void:
	now.part = 1
	now.left = _r.randf_range(LASTS[0], LASTS[1])
	now.turn = 0
	now.pose_for = 0.0
	var keys := _keys(now)
	for who: String in ["pal", "one", "other"]:
		if now.has(who):
			if now.what == "pillow" and who == "one":  # It only sleeps, and knows nothing of it.
				continue
			now[who].scene = now.what
			var own: String = CrabPlay.key(now.pal.c) if who == "pal" else Kin.key(now[who].own)
			now[who].scene_with = keys.filter(func(k: String) -> bool: return k != own)


# --- A small crab and a thing -------------------------------------------------------------------------------------


func _start_crab(what: String) -> bool:
	var group := _crabs()
	if group == null:
		return false
	var how: Dictionary = CRAB[what]
	var crabs := _free_crabs(group).filter(func(p: SmallCrabs.Pal) -> bool: return p.c.age in how.ages)
	var things := _items().filter(func(t: Dictionary) -> bool: return t.id in how.of and _is_free(t, group))
	_shuffle(things)
	for thing: Dictionary in things:
		crabs.sort_custom(func(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> bool: return a.node.position.distance_squared_to(_at(thing)) < b.node.position.distance_squared_to(_at(thing)))
		for p: SmallCrabs.Pal in crabs.slice(0, 2):
			var tile: Variant = _beside(group, p, thing, what)
			if tile == null:
				continue
			now = {"group": group, "pal": p, "thing": thing, "at": _at(thing), "tile": tile}
			if group.go(p, tile, {"pose": "", "for": GETS_THERE, "face": _at(thing)}):
				if how.on:
					now.spot = _spot(group, thing)
				return true
			now = {}
	return false


func _at(thing: Dictionary) -> Vector3:
	return game.home.things[int(thing.uid)].position


## Nothing on it or in it, nobody using it, and the player not about to.
func _is_free(thing: Dictionary, group: SmallCrabs) -> bool:
	var uid := int(thing.uid)
	if group.is_taken(uid) or not game.sim.plant_at(Sim.tile_of(thing)).is_empty() or _off(_at(thing)) < KEEPS_OFF + 0.35 or game.chores.has(uid) or game.home.falling.has(uid):
		return false
	if thing.id == "clay_nest" and not Young.egg(game.sim).is_empty():
		return false
	if game.home.animals.values().any(func(n: Node3D) -> bool: return n.visible and game.home.to_local(n.global_position).distance_to(_at(thing)) < 0.9):
		return false
	var kin := _kin()
	return kin == null or not kin._taken_things().has(uid) and not kin.out.ones.any(func(o: Critters.One) -> bool: return o.node.position.distance_to(_at(thing)) < 0.7)


## Where on it somebody would be, or INF.
func _spot(group: SmallCrabs, thing: Dictionary) -> Vector3:
	var on: Transform3D = game.home.things[int(thing.uid)].transform
	if thing.id in ["clay_pot", "clay_nest"]:
		return on * Vector3(0, PotteryModels.filled_to(thing.id, thing.get("look", {})) - 0.02, 0)
	if SEAT_AT.has(thing.id):
		return on * (SEAT_AT[thing.id] as Vector3)
	return group.top_of(game.home.things[int(thing.uid)], int(thing.uid))


## The free tile to stand on: in front of what is looked at, beside the statue, and anywhere next to the rest. Null for none.
func _beside(group: SmallCrabs, p: SmallCrabs.Pal, thing: Dictionary, what: String) -> Variant:
	if CRAB[what].on:
		var spot := _spot(group, thing)
		if spot == Vector3.INF or spot.y - _at(thing).y > 1.0:
			return null
		if thing.id in ["clay_pot", "clay_nest"] and _mouth(thing) < _across(p) * 0.8:
			return null
	var turn := Basis(Vector3.UP, game.home.things[int(thing.uid)].rotation.y)
	var ways: Array = {"mirror": [Vector3.BACK], "statue": [Vector3.RIGHT, Vector3.LEFT]}.get(what, SIDE.map(func(d: Vector2i) -> Vector3: return Vector3(d.x, 0, d.y)))
	var best: Variant = null
	var least := INF
	for cell: Vector2i in game.sim.cells(thing.id, Sim.tile_of(thing), int(thing.get("turn", 0))):
		for way: Vector3 in ways:
			var to := (turn * way).round()
			var d := Vector2i(int(to.x), int(to.z))
			var t := cell + d
			if group.is_free(t, p) and game.home.can_cross(cell, d) and game.sim.terrace_of(t) == game.sim.terrace_of(cell):
				var far: float = game.home.tile_middle(t).distance_to(p.node.position)
				if far < least:
					least = far
					best = t
	return best


## Half as wide as what has been thrown on the wheel is inside its rim.
static func _mouth(thing: Dictionary) -> float:
	var rings: Array = Pottery.tidy(thing.get("look", {})).rings
	return (float(rings[-1][1]) - Pottery.WALL) * (Pottery.NEST_GROWS if thing.id == "clay_nest" else Pottery.GROWS)


static func _across(p: SmallCrabs.Pal) -> float:
	return CrabGames.SIDE[p.c.age]


func _crab(dt: float) -> void:
	var p: SmallCrabs.Pal = now.pal
	var group: SmallCrabs = now.group
	if p.stay or p.rides:
		stop()
		return
	if now.part == 0:
		if not p.path.is_empty() or not p.hop.is_empty():
			return
		if p.tile != now.tile or not p.then.is_empty():
			stop()
			return
		if now.has("spot") and p.perch.is_empty():
			if not _is_free(now.thing, group):
				stop()
				return
			p.perch = {"uid": int(now.thing.uid), "at": now.spot, "thing_at": now.at}
			group.hop_to(p, now.spot, 0.35 + maxf(0.0, now.spot.y - p.node.position.y) * 0.4, 0.55)
			return
		_arrived()
	elif not p.path.is_empty() or not p.hop.is_empty() or p.pose != now.pose or not p.then.is_empty() or now.has("spot") and p.perch.is_empty() \
			or _is_wanted(p) or not now.has("spot") and p.tile != now.tile:
		stop()
		return
	p.wait = 2.0
	if now.what == "pillow":
		if not now.one.asleep or not now.one.flight.is_empty():
			stop()
			return
		p.nudge = now.to - game.home.tile_middle(p.tile)
	now.pose_for -= dt
	if now.pose_for <= 0.0:
		_next_pose(p, group)


## Somebody has come for the thing itself, or is right on top of them.
func _is_wanted(p: SmallCrabs.Pal) -> bool:
	return _off(p.node.position) < KEEPS_OFF * (1.0 if game.walker.is_walking() and now.has("spot") else 0.7) or now.has("thing") and game.chores.has(int(now.thing.uid))


func _next_pose(p: SmallCrabs.Pal, group: SmallCrabs) -> void:
	var how: Dictionary = CRAB.get(now.what, {"poses": [["nap", 60.0]] if now.what == "pillow" else [["try", 5.0], ["peer", 4.0]]})
	var next: Array = how.poses[now.turn % how.poses.size()]
	now.pose = next[0]
	now.pose_for = next[1]
	if now.turn == 0 or not how.has("prop"):
		group._take_pose(p, next[0], 90.0, how.get("prop", ""))
	else:  # It is not rid of it so soon.
		p.pose = next[0]
		p.whole.since = 0.0
	now.turn += 1
	p.yaw = _yaw(p)


## Which way it faces: into the mirror, the way the statue does, and otherwise to whoever is looking.
func _yaw(p: SmallCrabs.Pal) -> float:
	match now.what:
		"mirror":
			var d: Vector3 = now.at - p.node.position
			return atan2(d.x, d.z)
		"statue": return game.home.things[int(now.thing.uid)].rotation.y
		"throne": return game.home.things[int(now.thing.uid)].rotation.y if now.thing.id != "log_stool" else _to_us(p)
		"pillow": return now.yaw
	return _to_us(p)


func _to_us(p: SmallCrabs.Pal) -> float:
	var d: Vector3 = game.home.to_local(game.view.global_position) - p.node.position
	return atan2(d.x, d.z)


# --- Asleep against somebody --------------------------------------------------------------------------------------


## A small crab beside an animal that has gone to sleep on a rug or on the ground, as close as it can get.
func _start_pillow() -> bool:
	var group := _crabs()
	var kin := _kin()
	if group == null or kin == null:
		return false
	var asleep := kin.out.ones.filter(func(one: Critters.One) -> bool:
		return not one.own.is_empty() and one.asleep and one.flight.is_empty() and one.spot == "nest" and one.scene == "" and absf(one.node.position.y - game.home.tile_middle(game.home.tile_at(one.node.position)).y) < 0.12 and _off(one.node.position) < AROUND and _off(one.node.position) > KEEPS_OFF)
	var crabs := _free_crabs(group).filter(func(p: SmallCrabs.Pal) -> bool: return p.c.age != "grand")
	_shuffle(crabs)
	for one: Critters.One in asleep:
		for p: SmallCrabs.Pal in crabs.slice(0, 2):
			for side: float in [1.0, -1.0]:
				var gap: float = one.size * PILLOW + _across(p)
				var to: Vector3 = one.node.position + Basis(Vector3.UP, one.node.rotation.y) * Vector3(side * gap, 0, 0.04)
				var tile := _near(group, p, one, to)
				if tile.x < -90:
					continue
				now = {"group": group, "pal": p, "one": one, "tile": tile, "to": to, "yaw": one.node.rotation.y - side * 0.35}
				if group.go(p, tile, {"pose": "", "for": GETS_THERE, "face": one.node.position}):
					return true
				now = {}
	return false


## The free tile from which it can shuffle up to `to` without going through whoever is asleep. (-99, 0) for none.
func _near(group: SmallCrabs, p: SmallCrabs.Pal, one: Critters.One, to: Vector3) -> Vector2i:
	var best := Vector2i(-99, 0)
	var least := 1.05
	var lies: Vector2i = game.home.tile_at(one.node.position)
	var middle: Vector2i = game.home.tile_at(to)
	for i in 9:
		var t := middle + Vector2i(i % 3 - 1, i / 3 - 1)
		if t == lies or not group.is_free(t, p) or game.home.is_walled(t, lies) or game.home.is_walled(t, middle):
			continue
		var from: Vector3 = game.home.tile_middle(t)
		var beside := Geometry3D.get_closest_point_to_segment(one.node.position, from, to)
		if absf(from.y - to.y) < 0.12 and from.distance_to(to) < least and beside.distance_to(one.node.position) > to.distance_to(one.node.position) * 0.85:
			least = from.distance_to(to)
			best = t
	return best


const PILLOW := 0.42  ## Half as wide as an animal is asleep, for each metre of its size.


# --- Two on one rug -----------------------------------------------------------------------------------------------


func _start_rug() -> bool:
	var kin := _kin()
	if kin == null:
		return false
	var two := _free_animals(kin)
	var group := _crabs()
	if two.size() < 2:
		return false
	_shuffle(two)
	var taken := kin._taken_things()
	var rugs := _items().filter(func(t: Dictionary) -> bool:
		return Cosy.is_flat(t.id) and not taken.has(int(t.uid)) and _off(_at(t)) > KEEPS_OFF + 0.6 and (group == null or not group.pals.any(func(p: SmallCrabs.Pal) -> bool: return p.node.position.distance_to(_at(t)) < 0.8))
	)
	if rugs.is_empty():
		return false
	var rug: Dictionary = rugs[_r.randi() % rugs.size()]
	now = {"one": two[0], "other": two[1], "thing": rug, "at": _at(rug)}
	for one: Critters.One in [two[0], two[1]]:
		kin._send(one, "cosy", rug)
	return true


## Each finds its own place on it first, as they always do. Then the second thinks better of it.
func _rug(_dt: float) -> void:
	var a: Critters.One = now.one
	var b: Critters.One = now.other
	var kin := _kin()
	if now.part == 0:
		if kin._busy(a) or kin._busy(b) or KinPlay._moves(a) or KinPlay._moves(b):
			return
		if not _lies(a) or not _lies(b):
			stop()
		elif not now.has("near"):
			now.near = true
			_curl_up(kin, a, b)
		else:
			for one: Critters.One in [a, b]:
				one.asleep = true
				kin.out._do(one, "sleep", 60.0)
				one.seat.stay = 90.0
			_arrived()
	elif not _lies(a) or not _lies(b) or KinPlay._moves(a) or KinPlay._moves(b) or a.gentle_left > 0.0 or b.gentle_left > 0.0:
		stop()


func _lies(one: Critters.One) -> bool:
	return one.spot == "nest" and int(one.seat.get("uid", -1)) == int(now.thing.uid)


func _curl_up(kin: KinPlay, a: Critters.One, b: Critters.One) -> void:
	var rug: Node3D = game.home.things[int(now.thing.uid)]
	var eye: Vector3 = rug.to_local(game.view.global_position)
	eye = Vector3(eye.x, 0, eye.z).normalized()
	var beside := eye.cross(Vector3.UP)  # Side by side for whoever looks. A small one behind a large one couldn't be seen, so it is in front.
	if minf(a.size, b.size) < maxf(a.size, b.size) * 0.75:
		beside = beside * 0.6 + eye * (0.8 if b.size < a.size else -0.8)
	var faces := beside.cross(Vector3.UP)
	if faces.dot(eye) < 0.0:
		faces = -faces
	var turn := atan2(faces.x, faces.z)
	var gap := (a.size + b.size) * CURLED
	for one: Critters.One in [a, b]:
		var side := -1.0 if one == a else 1.0
		var on := beside * gap * 0.5 * side + Vector3(0, one.seat.on.y, 0)
		var lean := 0.15 * signf(faces.cross(beside * side).y)  # Their noses together.
		one.seat = Haunts._on_thing("nest", now.thing, game.home, on, turn - lean).merged({"cosy": true, "stay": 90.0})
		KinPlay.hop(kin.out, one, one.seat.at, 0.45)
		one.flight.seat = one.seat
		one.flight.tile = game.home.tile_at(one.seat.at)


const CURLED := 0.42  ## How far apart two lie, for each metre of both their sizes.


# --- A hat that is too big ----------------------------------------------------------------------------------------


## Only small crabs. An animal's face is too long for it, and comes through.
func _start_hat() -> bool:
	var group := _crabs()
	var who := _free_crabs(group).filter(func(p: SmallCrabs.Pal) -> bool: return p.path.is_empty() and _has_hat(CrabPlay.key(p.c)) and _off(p.node.position) > KEEPS_OFF) if group else []
	if who.is_empty():
		return false
	var p: SmallCrabs.Pal = who[_r.randi() % who.size()]
	now = {"group": group, "pal": p, "tile": p.tile}
	return true


func _has_hat(who: String) -> bool:
	return Wardrobe.on(game.sim, who).get("head", {}).get("id", "") in SOFT_HATS


func _hat(dt: float) -> void:
	if now.part == 1:
		if _has_hat(CrabPlay.key(now.pal.c)):
			_crab(dt)
		else:
			stop()
		return
	_arrived()
	now.group._dress(now.pal)
	now.pal.squash = 0.7
	_next_pose(now.pal, now.group)


## What somebody wears with the hat as it is now.
static func hat_down(worn: Dictionary) -> Dictionary:
	if not worn.has("head"):
		return worn
	var out := worn.duplicate()
	out.head = worn.head.merged({"down": true})
	return out


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var k := _r.randi() % (i + 1)
		var was: Variant = list[i]
		list[i] = list[k]
		list[k] = was
