class_name Walker
extends RefCounted
## Moves a person over tiles: finds a way round things, hops up and down ledges, then does what it came to do.

const SPEED := 2.9
const CLIMB := 1.5  ## Seconds on the stairs.
const PLANT := 3  ## Steps that one among low plants counts as, when the way is chosen. So they go round a bed if that isn't much further.
const POT := 5  ## The same past a pot.
const TREE := 6  ## And past a trunk.
const BETWEEN := {PLANT: 0.32, POT: 0.5, TREE: 0.36}  ## How far to the side of each they pass it, in metres.
const HOP := 0.3  ## Height differences above this are jumped,
const STEEP := 1.2  ## and above this they need a ladder (core/ladders.gd), steps or a rope. Without one they can only slide down.
const UPHILL := 1.9  ## Metres a second they climb.
const DOWNHILL := 2.4  ## And slide.
enum Bare { BOTH, DOWN, NONE, LADDERS }  ## How a steep side with no ladder and no steps can be taken. LADDERS: only where one could stand, to find the way there would be with them.
const SLIDE := 12  ## Steps that sliding down one counts as, when the way is chosen,
const SCRAMBLE := 60  ## and scrambling up one, for a guest or somebody in a scene, who can't put a ladder there and must not be cut off.
const WALL := 40  ## Steps that going over a wall or a fence counts as, for somebody who is shut in.
const SQUEEZE := 5  ## Steps that going past a thing of one square counts as, for them.
const LEAP := 0.55  ## How high they step over what is in the way, in metres.
const CLAMBER := 8  ## Steps that either counts as for an animal, and a ladder that would have to be put up.

var person: PersonModel
var tile := Vector2i.ZERO
var errand := 0  ## Goes up each time it is sent somewhere, so that whoever sent it can tell if it was called away.
var _path: Array[Vector2i] = []
var _then := Callable()
var waits := false  ## Something is open that comes first. They stand on the next tile, and go on once it has gone.
var pace := 1.0  ## Less than 1 for somebody with a lot to carry (core/carry.gd). They don't hurry on a long way either.
var _brisk := 1.0  ## A long way is walked a little faster.
var _face: Variant = null
var _from := Vector3.ZERO
var _t := 0.0
var _middle: Callable  ## tile to Vector3
var _open: Callable  ## tile to bool
static var among := Callable()  ## Set by the game: a tile of the home to PLANT, POT or TREE if only that is in the way there, or 0. Nobody who grows a garden shuts themselves out of it.
static var over := Callable()  ## Set by the game: what stepping over whatever stands on a tile of the home counts as, in steps, SQUEEZE for what they get past on one side, or 0 where there is no ground. Only for somebody who is shut in.
var eye := Callable()  ## Where the camera is, in the space the person moves in, so that they don't stand in front of what they came to.
var others := Callable()  ## Tiles that an animal with a name is on. It is asked once for each walk.
var _seated := false  ## Off the tiles, on something.
var strides := false  ## Something else moves them there, and they walk as they go.
var _leaps := {}  ## Tiles on the way that are reached by stepping over something.
var _past := {}  ## Tiles on the way with a thing on them that they squeeze past, and where: {tile: Vector3}. `tile` stays the last open one.
var _brink: Variant = null  ## Where they stopped on such a tile.
var needs_ladder := Callable()  ## Whether a steep side takes a ladder now. Only for the player at home.
var cut_off := Callable()  ## Whether they are somewhere that nothing leads away from. Then they slide down.
var no_way := Callable()  ## Asked when only a ladder is missing, with the two squares it would join, the way to the first of them, and the targets and `beside` of go(). Says whether it has seen to that, and sent them somewhere itself.
var _bare := -1  ## One of Bare for the moment, whatever needs_ladder says.
var ropes := false  ## Whether they take ziplines and baskets (world/rope_ways.gd).
var _roped: RopeWays.Ride = null  ## They are on one now, or about to be. `tile` is where they come off.
var _legs := []  ## The ropes they have asked for, as RopeWays.board() takes them.
var _on_at := Vector2i.ZERO  ## And where they got on.
var _hop := {}  ## Getting on or off it: {from, to, turn, face, t, action}.


func _init(who: PersonModel) -> void:
	person = who


## Changes which ground it walks on.
func enter(at: Vector2i, middle: Callable, open: Callable) -> void:
	_seated = false
	_get_off()
	stop()
	_path.clear()
	_past.clear()
	_leaps.clear()
	_brink = null
	_hop.clear()
	tile = at
	_middle = middle
	_open = open
	person.position = _spot(at)


## Goes no further, but for the step or jump they are in the middle of.
func stop() -> void:
	errand += 1
	_change_mind()
	if _t > 0.0:
		var n := 1
		while n < _path.size() and _is_stair(_path[n - 1]):  # Nobody stays on the stairs.
			n += 1
		_path = _path.slice(0, n)
	elif is_walking():  # Sent somewhere a moment ago, perhaps from between two tiles.
		_path = _way_back()
	_then = Callable()
	_face = null
	get_up()


## Nobody stays between two tiles: back onto the one they are on, if they had begun to leave it.
func _way_back() -> Array[Vector2i]:
	var back: Array[Vector2i] = []
	if _middle.is_valid() and _hop.is_empty() and _roped == null and person.position.distance_to(_middle.call(tile)) > (0.05 if _among(tile) == 0 else 0.75):
		back.append(tile)
	return back


## Onto a seat, given in the same space the person moves in.
func take_seat(at: Transform3D, action: String) -> void:
	person.action = ""
	_seated = true
	var far := Vector2(at.origin.x - person.position.x, at.origin.z - person.position.z).length()
	_hop = {"from": person.position, "to": at.origin, "turn": person.rotation.y, "face": at.basis.get_euler().y, "t": 0.0, "action": action, "far": maxf(1.0, maxf(far / 1.3, absf(at.origin.y - person.position.y) / 0.6))}  # Over something, if it is shut in, or up from below.


## Back onto the tile they got on from.
func get_up() -> void:
	if _roped == null:
		person.action = ""
	if _seated:
		_seated = false
		_hop = {"from": person.position, "to": _brink if _brink != null else _spot(tile), "turn": person.rotation.y, "face": person.rotation.y, "t": 0.0, "action": ""}


func _get_on_with(dt: float) -> void:
	if _hop.has("at") and not person.position.is_equal_approx(_hop.at):  # Someone else has moved them.
		_hop.clear()
		_seated = false
		return
	var far: float = _hop.get("far", 1.0)
	_hop.t = minf(1.0, _hop.t + dt / (0.38 * far))
	var k := smoothstep(0.0, 1.0, _hop.t)
	person.position = _hop.from.lerp(_hop.to, k) + Vector3(0, minf(LEAP, 0.16 * far * far) * sin(k * PI), 0)
	person.rotation.y = lerp_angle(_hop.turn, _hop.face, k)
	_hop.at = person.position
	if _hop.t > 0.45 and _hop.action != "":
		person.action = _hop.action
	if _hop.t >= 1.0:
		_hop.clear()


func is_seated() -> bool:
	return _seated


## The tile they stand on and the next few they will step on.
func way_ahead() -> Dictionary:
	var out := {tile: true}
	for t in _path.slice(0, 4):
		out[t] = true
	return out


func is_walking() -> bool:
	return not _path.is_empty() or _roped != null


## Whether they walk to a place on the ground because it was touched, and not to do something there.
func is_going_to_ground() -> bool:
	return is_walking() and not _path.is_empty() and _face == null and (not _then.is_valid() or _then.get_method() == &"_look_at")


func ends_at() -> Vector2i:
	return _path[-1] if not _path.is_empty() else tile


func middle_of(t: Vector2i) -> Vector3:
	return _middle.call(t)


## The tile they stand on, or the one they are just stepping onto.
func next_tile() -> Vector2i:
	return _path[0] if _t > 0.0 and not _path.is_empty() else tile


## Whether nothing has been put where they stand or are about to walk, and no wall between.
func is_way_open() -> bool:
	var way: Array = [tile] + _path
	for i in way.size():
		var on_stairs := i < way.size() - 1 and _is_stair(way[i]) and (i == 0 or _other_end(way[i]) in way)  # Not where they stay, nor stairs that came up in their way.
		if not on_stairs and not _past.has(way[i]) and not _open.call(way[i]) and (_among(way[i]) == 0 or way.size() == 1 and _is_on_top()):
			return false
		if i > 0 and not _leaps.has(way[i]) and (way[i] - way[i - 1]).length_squared() <= 2 and not can_cross(way[i - 1], way[i] - way[i - 1]):
			return false
	return true


## What it costs to go by the plant on a tile, or 0 if there is none or something else stands there too.
func _among(t: Vector2i) -> int:
	if not _middle.is_valid():
		return 0
	var ground: Object = _middle.get_object()
	if ground is Shore:
		return PLANT if (ground as Shore).growing.has(t) else 0
	return int(among.call(t)) if among.is_valid() and ground is Home else 0


## Whether something was planted right where they stand.
func _is_on_top() -> bool:
	var middle: Vector3 = _middle.call(tile)
	return Vector2(person.position.x - middle.x, person.position.z - middle.z).length() < 0.16


## A step to one side, on the same tile, when something was planted under their feet. False if that is not what is wrong.
func sidle() -> bool:
	if is_walking() or _seated or not _hop.is_empty() or _among(tile) == 0 or not _is_on_top():
		return false
	_path = [tile]
	_from = person.position
	_t = 0.0
	return true


## Where on a tile they stand or pass: the middle, or off to one corner of what grows there. It is the same corner on every
## tile, so along a row or across it they stay in the gap between the plants and never cross the middle of one.
func _spot(t: Vector2i) -> Vector3:
	if _past.has(t):
		return _past[t]
	var middle: Vector3 = _middle.call(t)
	var by := _among(t)
	if by == 0:
		return middle
	var off := Vector3.ZERO
	for side: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
		if not _goes_on(t, side):  # A wall or an edge on that side.
			side = -side
		off += Vector3(side.x, 0, side.y) * BETWEEN[by]
	return _down_on(middle + off, t)


## On the ground itself where that slopes, also between the middles of two tiles.
func _down_on(p: Vector3, t: Vector2i) -> Vector3:
	return (_middle.get_object() as Home).on_ground(p, t) if _middle.get_object() is Home else p


## Whether both lie on the same piece of ground and it slopes: then it is walked up, and not jumped.
func _is_slope(a: Vector2i, b: Vector2i) -> bool:
	if _middle.get_object() is not Home:
		return false
	var sim := (_middle.get_object() as Home).sim
	return Slope.is_joined(sim, a, b)


func _goes_on(t: Vector2i, side: Vector2i) -> bool:
	return can_cross(t, side) and _is_level(t, t + side)


func _is_level(a: Vector2i, b: Vector2i) -> bool:
	if _middle.get_object() is not Home:
		return absf(_middle.call(a).y - _middle.call(b).y) < 0.3
	var sim := (_middle.get_object() as Home).sim
	return sim.terrace_of(a) == sim.terrace_of(b) or Slope.is_joined(sim, a, b)


## Tiles with a plant on or round these, on the same level, for when there is no better place to stand.
func _places_among(targets: Array[Vector2i], beside: bool) -> Dictionary:
	var out := {}
	for t in targets:
		for x in range(-1, 2) if beside else [0]:
			for y in range(-1, 2) if beside else [0]:
				var near := t + Vector2i(x, y)
				if (not beside or near not in targets) and _among(near) > 0 and _is_level(near, t) and can_cross(near, -Vector2i(x, y)):
					out[near] = true
	return out


func _is_stair(t: Vector2i) -> bool:
	var ground: Object = _middle.get_object()
	return ground is Home and House.is_stair((ground as Home).sim, t) and _other_end(t) != t  # Those in a cottage lead to a room of its own (play/indoors.gd).


func _other_end(t: Vector2i) -> Vector2i:
	return House.other_end((_middle.get_object() as Home).sim, t)


## Part of the way up or down the stairs.
func _is_climbing() -> bool:
	return _t > 0.0 and not _path.is_empty() and House.is_up(tile) != House.is_up(_path[0]) and _is_stair(tile)


## Whether only stairs could lead there. Those of a floor of one square don't exist, and others may be shut in.
func _is_out_of_reach(t: Vector2i) -> bool:
	var ground: Object = _middle.get_object()
	return ground is Home and House.is_up(t) and not House.is_same_floor((ground as Home).sim, t, tile)


## Go to a tile, or beside it if `beside`, then face it and call `then`.
func go(targets: Array[Vector2i], beside: bool, then := Callable()) -> void:
	errand += 1
	if tile not in targets or beside:
		_change_mind()
	get_up()
	var climbed := _t if _is_climbing() else 0.0
	var ends := {}
	for t in targets:
		if beside:
			for x in range(-1, 2):
				for y in range(-1, 2):
					var near := t + Vector2i(x, y)
					if near not in targets and _open.call(near) and can_cross(near, -Vector2i(x, y)):
						ends[near] = true
		elif _open.call(t):
			ends[t] = true
	if beside and _middle.get_object() is Home and not ends.keys().any(func(e: Vector2i) -> bool: return targets.any(_is_level.bind(e))):
		var between := _places_among(targets, true)  # Up among them, sooner than reaching up from below.
		if not between.is_empty():
			ends = between
	var total := Vector3.ZERO
	for t in targets:
		total += _middle.call(t)
	_face = total / targets.size() if beside else null
	var start := tile
	var path := _way_to(ends, beside, {})
	var taken: Dictionary = others.call() if others.is_valid() else {}
	if path.any(func(t: Vector2i) -> bool: return taken.has(t)) or path.is_empty() and taken.has(tile):
		if not beside and not then.is_valid():  # Only for a walk, so the next tile does as well.
			for t in targets:
				if taken.has(t):
					for x in range(-1, 2):
						for y in range(-1, 2):
							var near := t + Vector2i(x, y)
							if _open.call(near) and can_cross(near, -Vector2i(x, y)):
								ends[near] = true
		var free := ends.duplicate()
		for t: Vector2i in taken:
			free.erase(t)
		for avoid: Dictionary in [taken, {}]:  # Past them if there is no way round: an animal in a passage shuts nobody in.
			var way := _way_to(free, beside, avoid)
			if not way.is_empty() or free.has(tile):
				path = way
				ends = free
				break
	if path.is_empty() and not ends.has(tile):  # Nothing free beside it, or not to be reached: a full bed, for one.
		var between := _places_among(targets, beside)
		path = _way_to(between, beside, {})
		if not path.is_empty() or between.has(tile):
			ends = between
	_leaps.clear()
	_past.clear()
	if path.is_empty() and not ends.has(tile) and _bare_now() == Bare.NONE:
		if cut_off.is_valid() and cut_off.call():
			path = _way_if(Bare.DOWN, targets, ends, beside)
		var whole := _way_if(Bare.LADDERS, targets, ends, beside) if path.is_empty() else path
		for i in whole.size() if path.is_empty() and no_way.is_valid() else 0:
			var from := tile if i == 0 else whole[i - 1]
			if _is_bare(from, whole[i]):
				if no_way.call(from, whole[i], targets, beside):
					return
				break
		if path.is_empty():  # Nobody is shut in where no ladder can be had.
			path = _way_if(Bare.BOTH, targets, ends, beside)
	if path.is_empty() and not ends.has(tile):  # Shut in, or it is. They walk as far as they can and step over what is left.
		path = _way_over(targets, ends)
	if path.is_empty() and not ends.is_empty() and not ends.has(tile) and _leaps.is_empty():  # Not even so, from ground that has gone.
		var best: Variant = null
		for e: Vector2i in ends:
			if _is_out_of_reach(e):
				continue
			if best == null or (e - tile).length_squared() < (best - tile).length_squared():
				best = e
		if best != null:
			path = [best]
	_path = path if not path.is_empty() else _way_back()
	_brisk = 1.0 + 0.6 * smoothstep(8.0, 22.0, path.size())
	_from = person.position if _hop.is_empty() else (_brink if _brink != null else _middle.call(tile))
	if _brink != null and (_path.is_empty() or _path[0] != tile):  # Back past it first.
		_path.push_front(tile)
	_brink = null
	_t = 0.0
	_then = then
	if _roped != null:  # All that is for when they are off it.
		pass
	elif _path.is_empty():
		_finish()
	elif climbed > 0.0:  # On from where they are on the stairs, or back again.
		if _path[0] != _other_end(tile):
			if _path[0] != tile:
				_path.push_front(tile)
			tile = _other_end(tile)
			climbed = 1.0 - climbed
		_from = _middle.call(tile)
		_t = climbed
	elif start != tile:
		tile = start


## The way there if steep sides could be taken like this.
func _way_if(bare: Bare, targets: Array[Vector2i], ends: Dictionary, beside: bool) -> Array[Vector2i]:
	_bare = bare
	var out := _way_to(ends, beside, {})
	if out.is_empty():
		out = _way_to(_places_among(targets, beside), beside, {})
	_bare = -1
	return out


func _bare_now() -> Bare:
	if _bare >= 0:
		return _bare as Bare
	return Bare.NONE if needs_ladder.is_valid() and needs_ladder.call() else Bare.BOTH


## Whether the step from one square to the next goes up or down a steep side with nothing to hold on to.
func _is_bare(a: Vector2i, b: Vector2i) -> bool:
	return (b - a).length_squared() == 1 and _can_climb(a, b) and absf(_middle.call(b).y - _middle.call(a).y) > STEEP and not _is_slope(a, b) and not _has_steps(a, b) and not _has_ladder(a, b)


## Every square they can get to from `start`, {tile: true}, with `bare` for what they can do without a ladder.
func reach(start: Vector2i, bare: Bare) -> Dictionary:
	var came := {}
	_bare = bare
	find_path(start, {}, {}, came, true)
	_bare = -1
	return came


## The way to the nearest of `ends`, and `beside` something to one from which it can still be seen, unless that is much further.
func _way_to(ends: Dictionary, beside: bool, avoid: Dictionary) -> Array[Vector2i]:
	var path := find_path(tile, ends, avoid, {}, true)
	if beside and eye.is_valid():
		var clear := _not_in_front(ends, _face)
		var round_it := find_path(tile, clear, avoid, {}, true)
		if clear.has(tile) or not round_it.is_empty() and round_it.size() <= path.size() + 3:
			path = round_it
	return path


## The way to one of `ends`, or as near `targets` as there is ground to stand on, with as little to step over as can be. The
## tiles that something stands on aren't in it: _leaps has those they come down on.
func _way_over(targets: Array[Vector2i], ends: Dictionary) -> Array[Vector2i]:
	var goals := ends.duplicate()
	if ends.is_empty():
		for t in targets:
			goals[t] = true
	for g: Vector2i in goals.keys():
		if _is_out_of_reach(g):
			goals.erase(g)
	var whole := find_path(tile, goals, {}, {}, true, true)
	if ends.is_empty():  # They stop before it.
		while not whole.is_empty() and (whole[-1] in targets or not _can_stand(whole[-1]) and _over(whole[-1]) != SQUEEZE):
			whole.pop_back()
	var out: Array[Vector2i] = []
	var last := tile
	var leaps := false
	for t in whole:
		if not _can_stand(t) and _over(t) != SQUEEZE:
			leaps = true
			continue
		if not _can_stand(t):
			_past[t] = _spot_past(t, t - last)
		if leaps or (t - last).length_squared() == 1 and not can_cross(last, t - last):
			_leaps[t] = true
		leaps = false
		last = t
		out.append(t)
	return out


## Beside the thing on a tile, for somebody who comes from `d`: on the open side of it, or else along the edge.
func _spot_past(t: Vector2i, d: Vector2i) -> Vector3:
	var best := Vector2i.ZERO
	var least := 3
	for side: Vector2i in [Vector2i(absi(d.y), absi(d.x)), -Vector2i(absi(d.y), absi(d.x))]:
		var full := 2
		if can_cross(t, side):
			full = 0 if _is_level(t, t + side) and _can_stand(t + side) else 1 if not _is_level(t, t + side) else 2
		if full < least:
			least = full
			best = side
	return (_middle.call(t) as Vector3) + Vector3(best.x, 0, best.y) * (0.5 if least == 0 else 0.42)


func _can_stand(t: Vector2i) -> bool:
	return _open.call(t) or _among(t) > 0 or _is_stair(t) or House.is_up(t) != House.is_up(tile)


## What stepping over whatever is on a tile counts as, or 0 if that can't be done.
func _over(t: Vector2i) -> int:
	var ground: Object = _middle.get_object()
	if ground is Shore:
		return (ground as Shore).step_over(t)
	return int(over.call(t)) if over.is_valid() and ground is Home else 0


## Whether they can walk to one of these tiles, or beside them, with nothing to step over.
func has_way(targets: Array[Vector2i]) -> bool:
	var ends := {}
	for t in targets:
		ends[t] = true
	return ends.has(tile) or not find_path(tile, ends, {}, {}, true).is_empty()


## Those of the places beside something from which the person would not hide it.
func _not_in_front(ends: Dictionary, thing: Vector3) -> Dictionary:
	var out := {}
	var to_eye: Vector3 = eye.call() - thing
	var front := Vector2(to_eye.x, to_eye.z).normalized()
	for e: Vector2i in ends:
		var off: Vector3 = _middle.call(e) - thing
		if Vector2(off.x, off.z).normalized().dot(front) < 0.5:
			out[e] = true
	return out


## Whether the person hides what lies on a tile next to theirs.
func is_hiding(t: Vector2i) -> bool:
	return eye.is_valid() and t != tile and _not_in_front({tile: true}, _middle.call(t)).is_empty()


## Whether nothing stands on the line between two tiles.
func can_cross(from: Vector2i, d: Vector2i) -> bool:
	var ground: Object = _middle.get_object()
	return not (ground is Home) or (ground as Home).can_cross(from, d)


## Shortest way from `start` to any of `ends`, not including `start`. Corners are never cut. `came` fills with every tile
## that was reached on the way there. Only with `climbs`, for people, does it use stairs, up or down them and off again,
## and go among plants, where a step counts as several.
## With `leaps` it also goes over things and walls, which counts as so many steps that it does so only where it must.
func find_path(start: Vector2i, ends: Dictionary, avoid := {}, came := {}, climbs := false, leaps := false) -> Array[Vector2i]:
	came[start] = start
	var bare := _bare_now() if climbs else Bare.BOTH
	var roped := {}
	if climbs and ropes and _middle.is_valid() and _middle.get_object() is Home:
		roped = (_middle.get_object() as Home).ropes.links(_open)
	var open := {}  # Which tiles are, once each has been asked about: round a corner the same one is asked about by all its neighbours.
	var rings := [[start]]  # By how many steps away they are.
	var out: Array[Vector2i] = []
	if ends.has(start):
		return out
	if climbs and _is_stair(start):  # Already on them.
		came[_other_end(start)] = start
		rings[0].append(_other_end(start))
	var far := 0
	var head := 0
	while far < rings.size():
		if head >= rings[far].size():
			far += 1
			head = 0
			continue
		var by: Variant = rings[far][head]
		head += 1
		if by is Array:  # Somewhere a rope leads to, unless they are there sooner on foot.
			if came.has(by[0]):
				continue
			came[by[0]] = by[1]
			by = by[0]
		var here: Vector2i = by
		for link: Array in roped.get(here, []):
			if not came.has(link[0]) and not avoid.has(link[0]):
				_put(rings, far + link[1], [link[0], here])
		if ends.has(here) and here != start:
			return _back_along(came, here, start)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var next := here + d
			if came.has(next) or avoid.has(next):
				continue
			if climbs and not (d.x and d.y) and _is_stair(next) and can_cross(here, d):
				var top := _other_end(next)
				if not came.has(top):
					came[next] = here
					came[top] = next
					_put(rings, far + 1, top)
				continue
			var steps := 1
			if not open.has(next):
				open[next] = _open.call(next)
			if not open[next]:
				steps = _among(next) if climbs else 0
				if steps == 0 and leaps:
					steps = _over(next)
			elif climbs:  # Ashore a planted bed is open ground, and still gone round when that is as near.
				steps = maxi(1, _among(next))
			if steps == 0 or d.x and d.y and (_is_stair(here) or climbs and (steps > 1 or _among(here) > 0)):
				continue
			if d.x and d.y:
				var along := here + Vector2i(d.x, 0)
				var across := here + Vector2i(0, d.y)
				if not (open[along] if open.has(along) else _open.call(along)) or not (open[across] if open.has(across) else _open.call(across)):
					continue
			if not can_cross(here, d):
				if not leaps or d.x and d.y:
					continue
				steps += WALL
			var up: float = _middle.call(next).y - _middle.call(here).y
			var rise := absf(up)
			if rise > (STEEP if d.x == 0 or d.y == 0 or _is_slope(here, next) else HOP):
				if d.x and d.y or not _can_climb(here, next):
					continue
				steps += ceili(rise)
				if not _has_steps(here, next) and not _has_ladder(here, next):
					if bare == Bare.NONE or bare == Bare.DOWN and up > 0.0 or bare == Bare.LADDERS and not _has_room_for_ladder(here, next, up):
						continue
					steps += CLAMBER if not climbs or bare == Bare.LADDERS else SCRAMBLE if up > 0.0 else SLIDE
			came[next] = here
			if steps == 1 and ends.has(next):
				return _back_along(came, next, start)
			_put(rings, far + steps, next)
	return out


## Out of a garden at home somebody can always get, whatever lies round it.
func _can_climb(a: Vector2i, b: Vector2i) -> bool:
	return _middle.is_valid() and _middle.get_object() is Home and not House.is_up(a) and not House.is_up(b)


func _has_ladder(a: Vector2i, b: Vector2i) -> bool:
	return _middle.is_valid() and _middle.get_object() is Home and (_middle.get_object() as Home).has_ladder(a, b)


## Whether steps are cut in the wall between two squares.
func _has_steps(a: Vector2i, b: Vector2i) -> bool:
	return _middle.is_valid() and _middle.get_object() is Home and (_middle.get_object() as Home).has_steps(a, b)


func _has_room_for_ladder(a: Vector2i, b: Vector2i, up: float) -> bool:
	return Ladders.fits((_middle.get_object() as Home).sim, a if up > 0.0 else b, Rims.SIDES.find(b - a if up > 0.0 else a - b))


## Whether the next square is one that only a rope leads to, and they set off on that.
func _take_rope() -> bool:
	if not ropes or _path.is_empty() or _t > 0.0 or (_path[0] - tile).length_squared() <= 2 or _leaps.has(_path[0]) or _middle.get_object() is not Home or House.is_up(tile) != House.is_up(_path[0]):
		return false
	_roped = (_middle.get_object() as Home).ropes.set_off(person, tile, _path[0]) if _legs.is_empty() else (_middle.get_object() as Home).ropes.board(person, _legs)
	_legs = []
	if _roped == null:
		return false
	_on_at = tile
	tile = _path.pop_front()
	return true


## From where they stand by these ropes to a square beside the last post, whatever else would be quicker.
func ride(to: Vector2i, legs: Array, then := Callable()) -> void:
	errand += 1
	get_up()
	_legs = legs
	_path = [to]
	_from = person.position
	_face = null
	_then = then
	_t = 0.0


## Somebody is seen to set off by rope from where they are, as another phone has said.
func be_carried(legs: Array, to: Vector2i) -> void:
	if _roped != null or _middle.get_object() is not Home:
		return
	_path.clear()
	_hop.clear()
	_seated = false
	_t = 0.0
	_on_at = tile
	tile = to
	_roped = (_middle.get_object() as Home).ropes.board(person, legs)


## They were only waiting for the basket, and are wanted somewhere else.
func _change_mind() -> void:
	_legs = []
	if _roped != null and _roped.stage == 0:
		tile = _on_at
		_get_off()


func _get_off() -> void:
	if _roped != null and _middle.is_valid() and _middle.get_object() is Home:
		(_middle.get_object() as Home).ropes.leave(_roped)
	_roped = null


static func _put(rings: Array, far: int, t: Variant) -> void:
	while rings.size() <= far:
		rings.append([])
	rings[far].append(t)


static func _back_along(came: Dictionary, end: Vector2i, start: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	while end != start:
		out.push_front(end)
		end = came[end]
	return out


func _finish() -> void:
	if _face != null:
		_turn_to(_face, 1.0)
	if waits:
		return
	var then := _then
	_then = Callable()
	if then.is_valid():
		then.call()


func _turn_to(point: Vector3, amount: float) -> void:
	var d := point - person.position
	if Vector2(d.x, d.z).length() > 0.05:
		person.rotation.y = lerp_angle(person.rotation.y, atan2(d.x, d.z), amount)


func step(dt: float) -> void:
	var stands := waits and _t == 0.0
	if _roped != null or not stands and _hop.is_empty() and _take_rope():
		person.step(dt, false)
		if (_middle.get_object() as Home).ropes.carry(_roped, _spot(tile), dt):
			_roped = null
			_from = person.position
			_t = 0.0
			if _path.is_empty():
				_finish()
		return
	person.step(dt, is_walking() and not stands or strides)
	if not _hop.is_empty():
		_get_on_with(dt)
		return
	if stands:
		return
	if _path.is_empty():
		if _then.is_valid():
			_finish()
		else:
			_ride(dt)
		return
	var to := _spot(_path[0])
	if House.is_up(tile) != House.is_up(_path[0]) and _is_stair(tile):
		_climb(dt, to)
		return
	var flat := Vector2(to.x - _from.x, to.z - _from.z).length()
	var laddered := absf(to.y - _from.y) > HOP and _has_ladder(tile, _path[0])
	var bare := not laddered and absf(to.y - _from.y) > STEEP and _can_climb(tile, _path[0]) and not _has_steps(tile, _path[0]) and not _is_slope(tile, _path[0])
	if bare and to.y < _from.y:
		_slide(dt, to)
		return
	if laddered or absf(to.y - _from.y) > STEEP and _can_climb(tile, _path[0]):  # Out of a room that has gone they only jump.
		_t = minf(1.0, _t + dt / (0.5 + absf(to.y - _from.y) / UPHILL))
		_turn_to(to if to.y > _from.y else to + (_from - to) * Vector3(4, 0, 4), 1.0 - exp(-dt * 14.0))  # Down they go backwards, as on a ladder.
		person.position = Ladders.climb(_from, to, _t) if laddered else ShellLook.climb(_from, to, _t)
		if laddered or bare:
			person.rungs_from = minf(_from.y, to.y)
			person.action = "climb" if _t > 0.06 and _t < 0.9 else ""
		if _t >= 1.0:
			_arrive(to)
		return
	_t += dt * speed() / maxf(flat, 0.4)
	_turn_to(to, 1.0 - exp(-dt * 14.0))
	var p := _from.lerp(to, minf(_t, 1.0))
	var rise := absf(to.y - _from.y)
	if _leaps.has(_path[0]):
		p.y = lerpf(_from.y, to.y, smoothstep(0.1, 0.8, _t)) + sin(minf(_t, 1.0) * PI) * LEAP
	elif _is_slope(tile, _path[0]):
		p = _down_on(p, (_middle.get_object() as Home).tile_at(p))
	elif rise > HOP:
		p.y = lerpf(_from.y, to.y, smoothstep(0.1, 0.75, _t)) + sin(minf(_t, 1.0) * PI) * 0.4
	person.position = p
	if _t >= 1.0:
		_arrive(to)


## Down a steep side with no ladder: to the edge, down on it, and down the side sitting.
func _slide(dt: float, to: Vector3) -> void:
	_t = minf(1.0, _t + dt / (1.3 + (_from.y - to.y) / DOWNHILL))
	_turn_to(to, 1.0 - exp(-dt * 14.0))
	var sits := smoothstep(0.14, 0.30, _t) * (1.0 - smoothstep(0.80, 0.92, _t))
	var down := smoothstep(0.30, 0.82, _t)
	var out := lerpf(0.0, 0.38, smoothstep(0.0, 0.26, _t)) + 0.32 * smoothstep(0.26, 0.46, _t) + 0.30 * smoothstep(0.78, 1.0, _t)
	person.position = Vector3(lerpf(_from.x, to.x, out), lerpf(_from.y, to.y, down) - 0.30 * sits, lerpf(_from.z, to.z, out))
	person.action = "floor" if _t > 0.14 and _t < 0.82 else ""
	if _t >= 1.0:
		_arrive(to)


## The ground at home was raised or lowered under them (play/shell_tools.gd), so they go with it.
func _ride(dt: float) -> void:
	if _seated or not _middle.is_valid() or _middle.get_object() is not Home:
		return
	var by := _spot(tile) - person.position
	if absf(by.y) > 0.01 and Vector2(by.x, by.z).length() < 0.05:
		person.position.y += by.y * (1.0 - exp(-dt * 10.0))


## Metres a second.
func speed() -> float:
	return SPEED * pace * lerpf(1.0, _brisk, clampf(1.0 - (1.0 - pace) * 5.0, 0.0, 1.0))


func _arrive(at: Vector3) -> void:
	var next: Vector2i = _path.pop_front()
	_brink = at if _past.has(next) else null
	if _brink == null:
		tile = next
	_from = at
	_t = 0.0
	if _path.is_empty():
		_finish()


## Round and round on the stairs.
func _climb(dt: float, to: Vector3) -> void:
	_t = minf(1.0, _t + dt / CLIMB)
	var foot := Vector3(to.x, minf(to.y, _from.y), to.z)
	var up := to.y > _from.y
	var before := person.position
	person.position = foot + HouseView.on_stairs(_t if up else 1.0 - _t)
	_turn_to(person.position + (person.position - before) * Vector3(30, 0, 30), 1.0 - exp(-dt * 14.0))
	if _t >= 1.0:
		_arrive(to)
