class_name CrabGames
extends RefCounted
## What small crabs do together at home when nobody needs them: one game at a time, with a long quiet after each. Everyone
## walks as they always do, round the player and over free tiles only, and anyone who is patted or picked up is simply out of
## the game. A game is a function called every frame while it goes on, which says whether it is still going.

const QUIET := [45.0, 100.0]  ## Seconds between one game and the next.
const LONGEST := 60.0
const NEAR := 6.5  ## How far apart those who play together may start.
const REACH := {"little": 0.31, "grown": 0.43, "grand": 0.63}  ## How far one comes forward from its middle, claws and feelers and all.
const SIDE := {"little": 0.29, "grown": 0.39, "grand": 0.49}  ## And how far to the side or behind.
const ORDER := {"little": 0, "grown": 1, "grand": 2}
const CARRIES := ["biscuit", "pebble", "dapple", "mudpie", "moss", "berry", "thistle", "ember", "frost", "stargazer", "garden", "little_giant"]  ## Shells round enough to sit on.
const HATS := ["hat", "pot", "cup"]

var group: SmallCrabs
var game := ""
var players: Array[SmallCrabs.Pal] = []
var _quiet := randf_range(12.0, 30.0)
var _time := 0.0  ## Seconds into this game.
var _part := 0
var _part_for := 0.0
var _count := 0
var _along := Vector3.ZERO  ## Which way a row goes.
var _places := {}  ## The tile each one was sent to in a row for hats.
var _trail: Array[Vector2i] = []


func _init(of: SmallCrabs) -> void:
	group = of


func step(dt: float) -> void:
	if game == "":
		_quiet -= dt
		if _quiet <= 0.0:
			_quiet = 8.0
			begin(_what_now())
		return
	_time += dt
	_part_for += dt
	var least := 1 if game == "dance" else 2
	players.assign(players.filter(func(p: SmallCrabs.Pal) -> bool: return p in group.pals))
	if not group._now.roam or players.size() < least or _time > LONGEST or not call("_" + game, dt):
		stop()
		return
	for p in players:
		p.wait = maxf(p.wait, 1.0)  # Nobody wanders off by itself.


## Starts one by name, if there are crabs about who can play it. True if it has begun.
func begin(what: String) -> bool:
	stop()
	if what == "" or not group._now.get("roam", false):
		return false
	var all := _idle()
	if all.is_empty():
		return false
	var first: SmallCrabs.Pal = all.pick_random()
	match what:
		"dance": first = _musician(all, first)
		"climb":
			var broad := all.filter(func(p: SmallCrabs.Pal) -> bool: return p.c.kind in CARRIES and p.c.age != "little")
			if broad.is_empty():
				return false
			first = broad.pick_random()
	var near := all.filter(func(p: SmallCrabs.Pal) -> bool: return p != first and p.node.position.distance_to(first.node.position) < NEAR and _level(p) == _level(first))
	if what == "climb":
		near = near.filter(func(p: SmallCrabs.Pal) -> bool: return p.c.age == "little")
	near.shuffle()
	near.sort_custom(func(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> bool: return _fond(first, a) > _fond(first, b))
	players.assign([first] + near.slice(0, {"tag": 3, "follow": 4, "hats": 3, "climb": 1, "heap": 5, "dance": 5, "noses": 1, "berry": 1}[what]))
	if players.size() < (3 if what == "heap" else 1 if what == "dance" else 2):
		players.clear()
		return false
	if what in ["follow", "hats"]:
		players.sort_custom(func(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> bool: return ORDER[a.c.age] > ORDER[b.c.age])
	if what == "heap":  # The smallest in the middle, where it is warmest and nobody's claws are in the way.
		players.sort_custom(func(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> bool: return ORDER[a.c.age] < ORDER[b.c.age])
	for p in players:
		p.then.clear()
	game = what
	_time = 0.0
	_count = 0
	_trail.clear()
	_go_on(0)
	return true


func stop() -> void:
	var here := {}
	for p in players:
		if is_instance_valid(p.node):
			_let_be(p)
			p.path.clear()
			if here.has(p.tile):  # They ended up in the same place.
				group.go(p, group.free_near(p.tile, p, 1), {"for": 3.0})
			here[p.path[-1] if not p.path.is_empty() else p.tile] = true
	players.clear()
	game = ""
	_quiet = randf_range(QUIET[0], QUIET[1])


## Somebody has been patted, picked up or sent for.
func leave(p: SmallCrabs.Pal) -> void:
	if p in players:
		_let_be(p)
		players.erase(p)


## The middle of what is going on.
func middle() -> Vector3:
	var sum := Vector3.ZERO
	for p in players:
		sum += p.node.position
	return sum / maxf(1.0, players.size())


func _let_be(p: SmallCrabs.Pal) -> void:
	p.nudge = Vector3.ZERO
	if p.rides:
		p.rides = null
		p.held = false
		p.tile = group.free_near(p.tile, p)
		group.hop_to(p, group._middle.call(p.tile), 0.25)
	if p.pose in ["dance", "greet", "offer", "eat", "heap", "try", "wait", "climb", "peer"]:
		group.set_pose(p, "", 2.0)


func _idle() -> Array:
	return group.pals.filter(func(p: SmallCrabs.Pal) -> bool: return not p.held and not p.stay and not p.at_work and p.scene == "" and p.perch.is_empty() and p.hop.is_empty() and p.then.is_empty() and not p.sent.is_valid() and p.node.visible)


## What suits the hour and the company.
func _what_now() -> String:
	if group._now.light == "night":
		return "heap" if randf() < 0.75 else "noses"
	if group._now.music and randf() < 0.5:
		return "dance"
	return ["tag", "tag", "follow", "hats", "climb", "climb", "noses", "berry"].pick_random()


func _musician(all: Array, other: SmallCrabs.Pal) -> SmallCrabs.Pal:
	for p: SmallCrabs.Pal in all:
		if p.c.kind == "musicbox":
			return p
	return other


func _level(p: SmallCrabs.Pal) -> float:
	return roundf((group._middle.call(p.tile) as Vector3).y * 2.0)


func _go_on(part: int) -> void:
	_part = part
	_part_for = 0.0


static func _there(p: SmallCrabs.Pal) -> bool:
	return p.path.is_empty() and p.hop.is_empty()


func _all_there() -> bool:
	return players.all(_there)


# --- Friends ------------------------------------------------------------------------------------------------------


## Those who have played together look for each other again.
static func _fond(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> int:
	var of: Variant = a.c.get("fond")
	return int(of.get(str(int(b.c.uid)), 0)) if of is Dictionary else 0


func _grow_fond(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> void:
	for pair: Array in [[a, b], [b, a]]:
		if not pair[0].c.has("by") and not pair[1].c.has("by"):
			if not pair[0].c.get("fond") is Dictionary:
				pair[0].c.fond = {}
			pair[0].c.fond[str(int(pair[1].c.uid))] = mini(99, _fond(pair[0], pair[1]) + 1)


# --- Two of them, close to each other -----------------------------------------------------------------------------


## The second goes and stands beside the first. True once it is there.
func _meet_up() -> bool:
	var a := players[0]
	var b := players[1]
	if _part_for == 0.0 or _count == 0:
		_count = 1
		group.set_pose(a, "", 20.0)
		group.look_at_pal(a, b, 20.0)
		group.go(b, group._way_beside(b, a.tile), {"face": a.node.position, "for": 20.0})
	return _all_there()


## Both turn to each other and come just near enough for their feelers to touch, however big they are.
func _come_close() -> bool:
	var a := players[0]
	var b := players[1]
	var from: Vector3 = group._middle.call(a.tile)
	var to: Vector3 = group._middle.call(b.tile)
	if from.distance_to(to) > 1.6:
		return false
	var way := (to - from).normalized()
	var spare: float = from.distance_to(to) - REACH[a.c.age] - REACH[b.c.age]
	a.nudge = way * spare * 0.5
	b.nudge = way * spare * -0.5
	a.yaw = atan2(way.x, way.z)
	b.yaw = atan2(-way.x, -way.z)
	return true


func _noses(_dt: float) -> bool:
	match _part:
		0:
			if _meet_up():
				_go_on(1)
				return _come_close()
		1:
			if _part_for > 0.6:
				for p in players:
					group.set_pose(p, "greet", 9.0)
				_go_on(2)
		2:
			if _part_for > 4.5:
				for p in players:
					group.set_pose(p, "", 4.0)
					p.whole.play(["nod", "wiggle", "bow"].pick_random())
				_grow_fond(players[0], players[1])
				_go_on(3)
		3: return _part_for < 1.6
	return true


func _berry(_dt: float) -> bool:
	var a := players[0]
	var b := players[1]
	match _part:
		0:
			if _meet_up():
				_go_on(1)
				group.set_pose(a, "offer", 9.0, "berry")
				return _come_close()
		1:
			if _part_for > 1.8:  # Halves.
				group.set_pose(a, "eat", 9.0, "bite")
				group.set_pose(b, "eat", 9.0, "bite")
				_go_on(2)
		2:
			if _part_for > 4.0:
				for p in players:
					group.set_pose(p, "", 4.0)
					p.whole.play("wiggle")
				_grow_fond(a, b)
				_go_on(3)
		3: return _part_for < 1.5
	return true


## A little one climbs up on a big shell and is carried about for a while.
func _climb(_dt: float) -> bool:
	var a := players[0]
	var b := players[1]
	match _part:
		0:
			if _meet_up():
				if a.node.position.distance_to(b.node.position) > 1.7:
					return false
				group.set_pose(a, "wait", 30.0)
				_go_on(1)
		1:
			if _part_for > 0.7:
				b.held = true
				b.rides = a
				group.set_pose(b, "climb", 30.0)
				group.hop_to(b, a.node.position, 0.5, 0.55)
				_go_on(2)
		2:
			if b.hop.is_empty():
				a.squash = 0.8
				group.set_pose(b, "peer", 30.0)
				_go_on(3)
		3:
			if _part_for > 2.0 and _there(a):
				_count += 1
				if _count > 4:
					_grow_fond(a, b)
					b.joy = 0.6
					return false
				group.go(a, group._somewhere(a), {"for": 30.0})
				_go_on(3)
	return true


# --- All of them --------------------------------------------------------------------------------------------------


## One is It and goes after whoever is nearest. The others keep out of its way.
func _tag(_dt: float) -> bool:
	var it: SmallCrabs.Pal = players[0]
	if _part == 0:
		if _part_for > 1.0:
			it.whole.play("snip")
			_go_on(1)
		return true
	if _part == 2:  # Somebody has been caught, and has a moment to get over it.
		if _part_for > 1.4:
			_go_on(1)
		return true
	var prey: SmallCrabs.Pal = null
	for p in players.slice(1):
		if prey == null or p.node.position.distance_to(it.node.position) < prey.node.position.distance_to(it.node.position):
			prey = p
	if prey.node.position.distance_to(it.node.position) < 1.12 and it.hop.is_empty() and prey.hop.is_empty():
		_count += 1
		for p in players:
			p.path.clear()
			p.next = {}
		group.face(it, prey.node.position)
		it.whole.play("snip")
		it.joy = 0.7
		prey.squash = 1.0
		prey.whole.play("startle")
		_grow_fond(it, prey)
		if _count >= 4:
			for p in players:
				p.joy = 1.2
			return false
		players.erase(prey)
		players.push_front(prey)
		_go_on(2)
		return true
	if it.path.size() < 2 and not group.go(it, group._way_beside(it, prey.tile), {"for": 9.0}):
		return false  # Somebody stands between them, and asking again every moment would hold it where it is.
	for p in players.slice(1):
		if _there(p) and p.node.position.distance_to(it.node.position) < 2.4:
			group.go(p, _away_from(p, it.tile), {"for": 9.0, "face": it.node.position})
	return _time < 40.0


func _away_from(p: SmallCrabs.Pal, tile: Vector2i) -> Vector2i:
	var best := p.tile
	for i in 10:
		var t := group._somewhere(p)
		if (t - tile).length_squared() > (best - tile).length_squared() and absf(group._middle.call(t).y - group._middle.call(p.tile).y) < 0.3:
			best = t
	return best


## The biggest goes first, and each of the others steps where the one before it has been.
func _follow(_dt: float) -> bool:
	var first := players[0]
	if _trail.is_empty():
		_trail.append(first.tile)
		for i in range(1, players.size()):
			group.go(players[i], group._way_beside(players[i], first.tile), {"for": 30.0})
	if _trail[-1] != first.tile:
		_trail.append(first.tile)
		for i in range(1, players.size()):
			var p := players[i]
			var back := _trail.size() - 1 - i
			if back >= 0 and p.hop.is_empty() and p.path.size() < 2 and p.tile != _trail[back] and players.all(func(o: SmallCrabs.Pal) -> bool: return o.tile != _trail[back]) and group._open.call(_trail[back]) and _trail[back] != group._now.tile:
				var way: Array[Vector2i] = group._find.call(p.tile, {_trail[back]: true}, group._now.ahead.merged(group._now.taken))
				if not way.is_empty():
					p.pose = ""
					p.path = way
	if _part == 0:
		if _all_there() and _part_for > 1.0 or _part_for > 7.0:
			_go_on(1)
	elif _there(first) and _part_for > 0.6:
		_count += 1
		if _count > 5:
			for p in players:
				group.face(p, middle() if p != first else players[1].node.position)
				p.whole.play("nod")
			first.whole.play("bow")
			return false
		group.go(first, group._somewhere(first, 1), {"for": 30.0})
		_go_on(1)
	return true


## In a row by size, passing hats along until everyone has tried them all.
func _hats(_dt: float) -> bool:
	match _part:
		0:
			var row := _row(players[0].tile, players.size())
			if row.is_empty():
				return false
			_places.clear()
			for i in players.size():
				_places[players[i]] = row[i]
				group.go(players[i], row[i], {"for": 30.0})
			_along = Vector3(row[1].x - row[0].x, 0, row[1].y - row[0].y)
			_go_on(1)
		1:
			if _part_for > 12.0:  # Whoever cannot get there is left out.
				for p: SmallCrabs.Pal in players.filter(func(o: SmallCrabs.Pal) -> bool: return not _there(o)):
					leave(p)
			if _all_there():
				for p: SmallCrabs.Pal in players.filter(func(o: SmallCrabs.Pal) -> bool: return o.tile != _places[o]):  # Something was in the way, and it stopped somewhere else.
					leave(p)
				if players.size() < 2:
					return false
				for i in players.size():
					group.face_us(players[i])
					players[i].nudge = _along * (i - (players.size() - 1) * 0.5) * 0.22  # Room for their elbows.
				_go_on(2)
				_part_for = 9.0
		2:
			if _part_for > 3.0:
				if _count > players.size():
					for p in players:
						group.set_pose(p, "", 3.0)
						p.whole.play("nod")
					return false
				for i in players.size():
					var hat := (i + _count) % maxi(players.size(), 2)
					group.set_pose(players[i], "try" if hat < 2 else "", 9.0, HATS[hat] if hat < 2 else "")
					group.face_us(players[i])
				_count += 1
				_go_on(2)
	return true


## Free tiles in a straight line, starting near this one.
func _row(from: Vector2i, n: int) -> Array[Vector2i]:
	for r in 6:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				for way: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
					var row: Array[Vector2i] = []
					for i in n:
						row.append(from + Vector2i(x, y) + way * i)
					if row.all(func(t: Vector2i) -> bool: return _could_stand(t) and absf(group._middle.call(t).y - group._middle.call(from).y) < 0.3):
						return row
	return []


## Free, or only taken by one of those who are playing.
func _could_stand(tile: Vector2i) -> bool:
	return group.is_free(tile) or group._open.call(tile) and players.any(func(p: SmallCrabs.Pal) -> bool: return p.tile == tile)


## At night they go and sleep against each other.
func _heap(_dt: float) -> bool:
	var a := players[0]
	if _part == 0:
		_go_on(1)
		group.set_pose(a, "heap", 90.0)
		for i in range(1, players.size()):
			group.go(players[i], group._way_beside(players[i], a.tile), {"face": a.node.position, "pose": "heap", "for": 90.0})
	elif _part_for > 1.0 and _all_there() and _part == 1:
		for p in players.slice(1):  # Up close, but not into each other's shells.
			var gap: Vector3 = group._middle.call(a.tile) - group._middle.call(p.tile)
			if gap.length() > 1.6:  # It did not get there.
				leave(p)
				continue
			var close: float = maxf(0.0, gap.length() - REACH[p.c.age] - SIDE[a.c.age] - 0.06)
			for by: float in [close, close * 0.5, 0.0, -0.15, -0.3]:
				p.nudge = gap.normalized() * by
				if _has_room(p):
					break
		_go_on(2)
	return _time < 55.0


## Whether nobody but the one it lies against would be touched where it means to lie.
func _has_room(p: SmallCrabs.Pal) -> bool:
	var at: Vector3 = group._middle.call(p.tile) + p.nudge
	var a := players[0]
	var forward := Vector3(sin(a.yaw), 0, cos(a.yaw)).dot((at - a.node.position).normalized()) > -0.3  # Where that one's claws are.
	return at.distance_to(a.node.position) >= REACH[p.c.age] + 0.05 + (REACH if forward else SIDE)[a.c.age] and players.slice(1).all(func(o: SmallCrabs.Pal) -> bool:
		return o == p or at.distance_to(group._middle.call(o.tile) + o.nudge) >= REACH[p.c.age] + 0.05 + SIDE[o.c.age])


func _dance(_dt: float) -> bool:
	if _part == 0:
		_go_on(1)
		for p in players:
			group.set_pose(p, "play" if p.c.kind == "musicbox" else "dance", 30.0)
			group.face_us(p)
	return _part_for < 14.0
