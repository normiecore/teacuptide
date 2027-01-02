class_name Crablets
extends Node3D
## The four ghost crablets, Pim, Bo, Dilly and Tuck, always in that order and always in a line, with room left between
## Dilly and Tuck until their story has come to where nobody is missing. At home they stand near the pigface copying the big crab, and now and then Pim marches them somewhere
## else. Each has its own way of going about it. What they say is in play/residents.gd.

const WHO := Residents.LINE
const ALONG := [0.0, 0.5, 1.0, 1.95]  ## How far behind Pim each has its place, in metres. One place is left free.
const CLOSE := [0.0, 0.5, 1.0, 1.5]  ## The same once there is nobody to leave it for.
const PACE := 0.75
const STAY := [26.0, 55.0]  ## Seconds in one spot.
const SHY := 1.7  ## This near, Tuck is only two eyes.
const DUG := 0.19
const COMES_UP := 2.4  ## Seconds into a talk before he comes up a little: the view has to be there to see it.

var _check := 0.0  ## Seconds until they look whether they can still stand there.
var home: Home  ## Or null on a beach.
var keep_off := {}  ## Tiles somebody else is on or on the way to.
var middle := Vector2i(-99, 0)  ## The middle tile of the three they stand on, or the only one.
var hails := {}  ## Those who would like to be spoken to.
var talking := ""  ## Whoever is saying something. Nobody marches meanwhile.
var faces := 0.0  ## Which way whoever is talking has turned, to be seen up close.
var is_whole := false  ## Nobody is missing any more, so there is no gap.
var copies := false  ## The big crab is doing something worth copying.
var _way := -1.0  ## Which way along the row Pim is from the others: -1 left, 1 right.
var _wide := false  ## Room for a proper line. Otherwise they stand two by two.
var _trail := PackedVector3Array()  ## Where Pim is walking.
var _far := 0.0  ## How far along it.
var _long := 0.0
var _rests := 0.0
var _looks := 0.0  ## Seconds left of turning round to count.
var _looked := false
var _lag := 0.0
var _arriving := false
var _next := 30.0
var _squeezed := false
var _again := 0.0  ## Seconds until they look for room again.
var _spoken := 0.0  ## Seconds since somebody began to talk to Tuck.
var _down := 1.0  ## How deep Tuck is.
var _swell := 0.0
var held := false  ## All four are in the player's hand.
var _falls := Vector3.INF  ## Where they were let go, while they come down from there.
var _down_for := 1.0  ## How much of that is done, 0 to 1.


func _init(look: Look) -> void:
	for who: String in WHO:
		var c := CreatureModels.crablet(look, who)
		c.name = who
		c.scale = Vector3.ONE * 1.15
		add_child(c)


func one(who: String) -> Animal:
	return get_node(who)


## Where one of them stands, or will once they have got there.
func place_of(who: String) -> Vector3:
	return global_transform * _spot(WHO.find(who))


func is_marching() -> bool:
	return not _trail.is_empty()


## The place nobody stands in, in this node's own space, or Vector3.INF when there isn't one just now.
func gap() -> Vector3:
	return (one("dilly").position + one("tuck").position) * 0.5 if _wide and not is_whole and not is_marching() else Vector3.INF


func _behind(i: int) -> float:
	return CLOSE[i] if is_whole else ALONG[i]


## The tiles that are theirs, for everybody else to keep off.
func tiles() -> Dictionary:
	var out := {}
	if held:
		return out
	if home and middle.x > -99:
		for t: Vector2i in _row(middle) if _wide else [middle]:
			out[t] = true
		if _squeezed:
			out[middle + Vector2i(0, 1)] = true
		if is_marching():
			for c: Node3D in [one("pim"), one("bo"), one("dilly"), one("tuck")]:
				if c.visible:
					out[_tile_under(position + c.position)] = true
			out[_tile_under(_on_trail(_far + 0.8))] = true
	return out


# --- Where they stand -----------------------------------------------------------------------------------------------


static func _row(at: Vector2i) -> Array:
	return [at - Vector2i(1, 0), at, at + Vector2i(1, 0)]


static func _tile_under(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x + 2.8), roundi(at.z + 5.5 - Home.FRONT))


func _is_free(tile: Vector2i, level: String) -> bool:
	return home.sim.terrace_of(tile) == level and home.sim.is_bare(tile) and not House.is_stair(home.sim, tile)


func _has_row(at: Vector2i, level: String) -> bool:
	return _row(at).all(_is_free.bind(level)) and home.can_cross(at, Vector2i(1, 0)) and home.can_cross(at, Vector2i(-1, 0))


func _in_the_way(at: Vector2i) -> bool:
	return _row(at).any(func(t: Vector2i) -> bool: return keep_off.has(t))


## Whether they can stay where they are. Now and then those who squeezed in look for something better.
func _still_fits() -> bool:
	if _squeezed:
		return _again > 0.0
	if middle.x <= -99:
		return false
	var level := home.sim.terrace_of(middle)
	return level != "" and (_has_row(middle, level) if _wide else _is_free(middle, level))


## Three tiles side by side as near as can be to a tile, or the nearest one there is. {at, wide}, or {} if all is full.
func _find(about: Vector2i, level: String, but := Vector2i(-99, 0)) -> Dictionary:
	var single := Vector2i(-99, 0)
	var spots := home.sim.tiles_of(level)
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - about).length_squared() < Vector2(b - about).length_squared())
	for t: Vector2i in spots:
		if t == but or not _is_free(t, level):
			continue
		if _has_row(t, level) and not _in_the_way(t):
			return {"at": t, "wide": true}
		if single.x <= -99 and not keep_off.has(t):
			single = t
	return {"at": single, "wide": false} if single.x > -99 else {}


## Puts them where there is room at once: by the bowl somebody has just splashed in, or the first pigface, or the front. In
## a garden without one free tile they squeeze in just in front of it, because they always have to be somewhere.
func settle(about: Vector2i) -> void:
	_trail.clear()
	_arriving = false
	var level := home.sim.terrace_of(about)
	var levels: Array = home.sim.state.home.terraces.duplicate()
	if level in levels:  # Not a floor above.
		levels.erase(level)
		levels.push_front(level)
	var to := {}
	for l: String in levels:
		if to.is_empty():
			to = _find(about, l)
	_squeezed = to.is_empty()
	_again = 3.0
	middle = to.get("at", about)
	_wide = to.get("wide", false)
	position = home.tile_middle(middle) + (Vector3(0, 0, 0.72) if _squeezed else Vector3.ZERO)


## On a beach they only stand there.
func stand() -> void:
	_wide = true


func _spot(i: int) -> Vector3:
	if _wide:
		return Vector3(_way * (0.5 * _behind(WHO.size() - 1) - _behind(i)), 0, 0)
	return Vector3(((i % 2) - 0.5) * 0.5, 0, (i / 2) * 0.44 - 0.22)


# --- Going somewhere ------------------------------------------------------------------------------------------------


## They come up the ladder one after another, and go and stand by the pigface.
func climb_in(top: Vector2i, about: Vector2i) -> void:
	settle(about)
	var route := _route(top, middle)
	if route.is_empty():
		return
	_arriving = true
	_begin(PackedVector3Array([home.tile_middle(top) + Vector3(0.45, 0, 0.35)]), route)
	for who: String in WHO:
		one(who).visible = false


func _march() -> void:
	_next = randf_range(STAY[0], STAY[1])
	if not hails.is_empty() or talking != "":
		return
	var kept: Variant = Residents.stands(home.sim)
	if kept != null:  # There they stay, and there they go back to.
		if middle != kept and not _in_the_way(kept) and _fits(kept):
			if not _wide or not _has_row(kept, home.sim.terrace_of(kept)) or not _march_to(kept):
				put(kept, position)
		return
	if not _wide:
		return
	var level := home.sim.terrace_of(middle)
	var near: Array = home.sim.tiles_of(level).filter(func(t: Vector2i) -> bool: return t != middle and Vector2(t - middle).length() < 4.5 and _has_row(t, level) and not _in_the_way(t))
	if near.is_empty():
		return
	_march_to(near.pick_random())


func _fits(at: Vector2i) -> bool:
	var level := home.sim.terrace_of(at)
	return level != "" and (_has_row(at, level) or _is_free(at, level))


## The tile their line would have its middle on if it were let go here, in the garden's own space. A row nearby, or else one
## tile where they stand two by two.
func spot_for(at: Vector3) -> Vector2i:
	var best := middle
	var near := INF
	for level: String in home.sim.state.home.terraces:
		for t: Vector2i in home.sim.tiles_of(level):
			if House.is_up(t) or not _is_free(t, level) or keep_off.has(t):
				continue
			var gap := home.tile_middle(t).distance_to(at) + (0.0 if _has_row(t, level) and not _in_the_way(t) else 1.2)
			if gap < near:
				near = gap
				best = t
	return best


## The tiles they would take there.
func spot_tiles(at: Vector2i) -> Array:
	return _row(at) if _has_row(at, home.sim.terrace_of(at)) and not _in_the_way(at) else [at]


func lift() -> void:
	held = true
	_trail.clear()
	_arriving = false
	_down_for = 1.0


## Down on this tile, coming from `from`.
func put(at: Vector2i, from: Vector3) -> void:
	held = false
	_trail.clear()
	middle = at
	_wide = spot_tiles(at).size() > 1
	_squeezed = false
	position = from
	_falls = from
	_down_for = 0.0
	_next = randf_range(STAY[0], STAY[1])


## All four in a line to a row near this tile, on the ground they are on. False if they stay where they are.
func come_to(about: Vector2i) -> bool:
	if home == null or is_marching() or not _wide:
		return false
	var to := _find(about, home.sim.terrace_of(middle), middle)
	return to.get("wide", false) and _march_to(to.at)


func _march_to(to: Vector2i) -> bool:
	var route := _route(middle + Vector2i(int(_way), 0), to)
	if route.size() < 3:
		return false
	var behind := PackedVector3Array()
	for i in range(WHO.size() - 1, -1, -1):
		behind.append(position + one(WHO[i]).position * Vector3(1, 0, 1))
	middle = to
	_begin(behind, route)
	_far = _behind(WHO.size() - 1)
	return true


## `behind` is the line as it stands, last first, so that each goes where the one in front has been.
func _begin(behind: PackedVector3Array, route: Array[Vector2i]) -> void:
	_way = signf(route[-1].x - route[-3].x)
	_trail = behind
	for t in route.slice(0, -3):
		_trail.append(home.tile_middle(t))
	for x: float in [-1.0, 0.5 * _behind(WHO.size() - 1)]:  # Along the row, until Pim is where the line begins.
		_trail.append(home.tile_middle(middle) + Vector3(_way * x, 0, 0))
	_long = 0.0
	for i in range(1, _trail.size()):
		_long += _trail[i].distance_to(_trail[i - 1])
	_far = 0.0
	_looked = false
	_looks = 0.0
	_lag = 0.0
	_wide = true
	# From here on everybody is placed from the ground they walk on.
	var from := position
	position = home.tile_middle(middle)
	for who: String in WHO:
		one(who).position += from - position


## The tiles from one place into a row and along it, or nothing if there is no way round.
func _route(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var level := home.sim.terrace_of(to)
	var best: Array[Vector2i] = []
	for way: int in [-1, 1]:
		var enter := to - Vector2i(way, 0)
		var came := {from: from}
		var edge: Array[Vector2i] = [from]
		while not edge.is_empty() and not came.has(enter):
			var t: Vector2i = edge.pop_front()
			for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				var n := t + d
				# Not backwards through the row they are going to stand in.
				if not came.has(n) and home.can_cross(t, d) and _is_free(n, level) and not keep_off.has(n) and n != to and n != to + Vector2i(way, 0):
					came[n] = t
					edge.append(n)
		if not came.has(enter) or from == to or from == to + Vector2i(way, 0):
			continue
		var route: Array[Vector2i] = [enter]
		while route[0] != from:
			route.push_front(came[route[0]])
		route.append_array([to, to + Vector2i(way, 0)] as Array[Vector2i])
		if best.is_empty() or route.size() < best.size():
			best = route
	return best


func _on_trail(far: float) -> Vector3:
	var left := far
	for i in range(1, _trail.size()):
		var piece := _trail[i].distance_to(_trail[i - 1])
		if left <= piece:
			return _trail[i - 1].lerp(_trail[i], maxf(left, 0.0) / maxf(piece, 0.001))
		left -= piece
	return _trail[-1] if not _trail.is_empty() else Vector3.ZERO


## Spoken to on the way, they wait where they are, once all of them are up the ladder.
func _is_held() -> bool:
	return talking != "" and (not _arriving or _far - _behind(WHO.size() - 1) - _lag > 0.45)


func _walk_on(dt: float) -> void:
	if _is_held():  # Nobody walks out of a talk.
		return
	if _looks > 0.0:  # Pim has stopped to see that they are all coming.
		_looks -= dt
		_lag = move_toward(_lag, 0.0, dt * 0.5)
		return
	_far = minf(_far + dt * PACE, _long)
	_lag = move_toward(_lag, 0.32 if _far < _long - 1.0 else 0.0, dt * 0.09 if _far < _long - 1.0 else dt * 0.4)
	if not _looked and _far > maxf(_long * 0.55, _behind(WHO.size() - 1) + 0.4):
		_looked = true
		_looks = 1.7
	if _far >= _long and _lag <= 0.0:
		_trail.clear()
		_arriving = false
		_next = randf_range(STAY[0], STAY[1])


# --- Every frame ----------------------------------------------------------------------------------------------------


## `watcher` is where the player is, in the space this stands in. `dt` 0 puts everybody in place at once.
func step(time: float, dt: float, watcher: Vector3, about := Vector2i(-99, 0), crab_moves := false) -> void:
	if _down_for < 1.0 and home:
		_down_for = minf(1.0, _down_for + maxf(dt, 0.02) / 0.32)
		position = _falls.lerp(home.tile_middle(middle), smoothstep(0.0, 1.0, _down_for)) + Vector3(0, 0.25 * sin(_down_for * PI), 0)
	elif home and not held:
		_check -= dt
		if not is_marching() and (_check <= 0.0 or dt <= 0.0):
			_check = 0.15  # Soon enough to look like at once.
			if not _still_fits():
				settle(about)
		_again -= dt
		if is_marching():
			_walk_on(dt)
		elif dt > 0.0:
			_next -= dt
			if _next <= 0.0:
				_march()
	_swell = move_toward(_swell, float(copies), dt * 1.5)
	for i in WHO.size():
		_move(i, WHO[i], time, dt, watcher, crab_moves)


func _move(i: int, who: String, time: float, dt: float, watcher: Vector3, crab_moves: bool) -> void:
	var c := one(who)
	var spot := _spot(i)
	var facing := 0.0
	var walks := is_marching()
	var up := 0.0
	if walks:
		var far: float = _far - _behind(i) - (_lag if who in ["dilly", "tuck"] else 0.0)
		c.visible = far > 0.0 or not _arriving
		spot = _on_trail(maxf(far, 0.0)) - position
		var ahead := _on_trail(maxf(far, 0.0) + 0.25) - position
		var way := ahead - spot
		if way.length() > 0.05:
			facing = atan2(way.x, way.z)
		else:
			facing = c.rotation.y
		if _arriving and far < 0.45:  # Over the edge, with a hop.
			up = -0.35 + 0.65 * sin(clampf(maxf(far, 0.0) / 0.45, 0.0, 1.0) * PI * 0.72)
		if _is_held():
			walks = false
		elif _looks > 0.0:
			walks = false
			if who == "pim":
				var to := one("bo").position - c.position
				facing = atan2(to.x, to.z)
	else:
		c.visible = true
	var aside := Shore.out_of_the_way(position + spot, watcher) - position - spot if not held else Vector3.ZERO
	spot += aside * (1.35 if who == "bo" else 1.0)  # He has more claw to keep clear.
	var near := (position + c.position).distance_to(watcher)
	var beat := 0.0
	var left := 0.0
	var right := 0.0
	if walks or crab_moves:
		beat = absf(sin(time * 7.0 - i * 0.9))
		left = 0.25 * beat
		right = 0.25 * beat
	else:
		# Whatever the big one does goes along the line, a little later for each.
		var late := time * 1.5 - i * 0.55
		left = maxf(0.0, sin(late)) * (0.55 + 0.45 * _swell)
		right = maxf(0.0, sin(late + 2.0)) * (0.55 + 0.45 * _swell)
		beat = 0.6 * maxf(left, right)
	if talking == who or hails.has(who) and fmod(time + i * 1.3, 4.0) < 1.1:  # Over here.
		beat = maxf(beat, absf(sin(time * 6.5)) * (1.0 if talking != who else 0.35))
		right = 0.6 + 0.4 * sin(time * 9.0)
		if near < 6.0:
			var to := watcher - position - c.position
			facing = atan2(to.x, to.z)
	if held:  # Feet off the ground, each a little behind the one before.
		up = 0.05 * sin(time * 5.0 - i * 0.8)
		left = 0.7 + 0.3 * sin(time * 9.0 + i)
		right = 0.7 + 0.3 * sin(time * 9.0 + i + 1.5)
	match who:
		"bo":  # Everybody and everything gets a wave.
			right = 0.8 + 0.2 * sin(time * 8.0) if fmod(time, 5.0) < 3.4 else 0.55
			if not walks:
				facing += 0.7 * sin(time * 0.45)
		"dilly":  # A beat behind, and looking at the ground for things.
			if not walks and talking != who and fmod(time, 11.0) > 8.5:
				beat = 0.0
				left = 0.1
				right = 0.1
				facing += 0.9 * sin(time * 1.1)
		"tuck":
			var deep := 0.0
			if not walks and not held:
				_spoken = _spoken + dt if talking == who else 0.0
				# Whoever he hasn't met sees two eyes and a hat. Spoken to, he comes up a little.
				deep = (1.0 if _spoken < COMES_UP else 0.4) if talking == who else 1.0 if near < SHY or hails.has(who) else 0.0
			_down = deep if dt == 0.0 else move_toward(_down, deep, dt * (3.5 if deep > _down else 0.7))
			up -= DUG * _down
			beat *= 1.0 - _down
			left *= 1.0 - _down
			right *= 1.0 - _down
	var ease_in := 1.0 if dt == 0.0 or _arriving and not c.visible else 1.0 - exp(-dt * 10.0)
	var to := Vector3(spot.x, 0, spot.z)
	var was := Vector3(c.position.x, 0, c.position.z)
	c.position = Vector3(lerpf(c.position.x, to.x, ease_in), 0.0, lerpf(c.position.z, to.z, ease_in))
	c.position.y = up + 0.05 * beat
	if who == talking:
		facing = faces
	c.rotation.y = lerp_angle(c.rotation.y, facing, 1.0 if dt == 0.0 else 1.0 - exp(-dt * 8.0))
	c.raised = Vector2(left, right)
	c.near = c.transform.affine_inverse() * (watcher - position + Vector3(0, 1.1, 0)) if near < 6.0 else Vector3.INF
	c.play("go" if walks else "rest")
	c.step(dt, was.distance_to(Vector3(c.position.x, 0, c.position.z)) / c.scale.x)
