class_name Slope
extends RefCounted
## Ground at home that isn't level. Every thing keeps its square, and only how high a square lies differs. On the first shell
## the third side that the story brings is a KNOLL. The other kinds are a trial: no home has any unless a test gives it some. Those in data/shells.json have level gardens
## of any shape (WHOLE), and share only how their ground is drawn and dug.
##
## What needs level ground gets it: under a house, a pond and everything that stands, the ground is dug in to the middle height
## of the squares it covers, and runs out into the slope round it within half a square. So nothing about that is saved, and
## the ground is as it was once the thing has gone. Plants, people and animals stand upright on their own square. What lies
## flat and what runs on from square to square leans with the ground (Home.rest_of).
##
## Kept in state.shell.slopes as {terrace: kind}, and only while there are any. {"all": "one"} is a whole home that is one
## hillside: no garden ends in a step, each runs on into the next. That is how ground is meant to be; the other kinds are
## single terraces that lean, kept to test with. {"terrace_1": "one", "terrace_2": "one"} is a hillside with level gardens
## beside it: where one of those ends in a ledge, the hillside lies level along it, so that the ledge is as high all the way.

const KINDS := {"lean": 0.25, "hill": 0.25, "steep": 0.45, "steep_hill": 0.45}  ## Metres up for each square along.
const ALL := "all"
const ONE := "one"
const KNOLL := "knoll"  ## One side of the first shell that goes up, away from every garden it lies beside, so that each ledge stays as high at one end as at the other. The third growth of the story (core/growths.gd).
const WHOLE := "whole"  ## With the number of a shell in data/shells.json: level gardens of any shape, with even ledges between them.
const GENTLY := 0.25  ## Metres up for each square along, at most, on one hillside. About fourteen degrees.
const LEVEL := Vector2(0.0, 6.0)  ## From left to right, what lies level in the middle of it. It goes down to both sides.
const FOOT := 2.0  ## And from front to back, where it begins to go up. Then the shell lies under it everywhere.
const EASY := 0.3  ## More than this from one square to the next, and animals and small crabs go round. People don't.
const REACH := 0.45  ## How far past its squares the ground round a thing still gives way, in metres. Under half, so the next square keeps its height.

static var _known := {}  ## Sim to {stood, count, newest, flat: tile to height}. A friend's home can be drawn beside one's own.


static func any(state: Dictionary) -> bool:
	var it: Variant = state.get("shell")
	if Shell.is_newer(state):
		return true
	return it is Dictionary and it.get("slopes") is Dictionary and not it.slopes.is_empty()


static func kind(state: Dictionary, level: String) -> String:
	if not any(state):
		return ""
	if Shell.is_newer(state):
		return WHOLE + str(Shell.nth(state)) if Shell.heights(state).has(level) else ""
	var what: String = state.shell.slopes.get(level, state.shell.slopes.get(ALL, ""))
	return "" if what in [ONE, KNOLL] and (not Shell.FIRST.has(level) or Shell.is_second(state)) else what


## Whether this piece of ground is part of the hillside. One that isn't is level, and may end in a ledge.
static func is_one(state: Dictionary, level: String) -> bool:
	return kind(state, level) == ONE


## Whether what is laid beside a garden is ground like the rest, inside one outline.
static func is_whole(state: Dictionary, level: String) -> bool:
	return is_one(state, level) or kind(state, level) == KNOLL or kind(state, level).begins_with(WHOLE)


## One hillside, in metres above the sea: level at the front, where the ladder is, then up to the back and down to both sides.
static func hillside(p: Vector2) -> float:
	return Shell.FIRST[Shell.FIXED] + _ramp(FOOT - p.y) - _ramp(LEVEL.x - p.x) - _ramp(p.x - LEVEL.y)


## Begins level and never gets steeper than it may be.
static func _ramp(d: float) -> float:
	return GENTLY * (sqrt(d * d + 1.0) - 1.0) if d > 0.0 else 0.0


## Whether two squares lie on one piece of ground that is walked over and not jumped.
static func is_joined(sim: Sim, a: Vector2i, b: Vector2i) -> bool:
	var on := _level(sim, a)
	var beside := _level(sim, b)
	return has(sim, a) and has(sim, b) and (on == beside or is_one(sim.state, on) and is_one(sim.state, beside) or Shell.is_newer(sim.state) and Shell.top(sim.state, on) == Shell.top(sim.state, beside))


## How far that is from the gardens that a side of the first shell lies beside, also those there aren't yet. It is 0 all along
## each of them, and never grows faster than one walks.
static func _away(level: String, p: Vector2) -> float:
	var sum := 0.0
	for other: String in Shell.FIRST:
		var r := Content.rect_of(other)
		if other == level or not (r.grow_individual(1, 0, 1, 0).intersects(Content.rect_of(level)) or r.grow_individual(0, 1, 0, 1).intersects(Content.rect_of(level))):
			continue
		var d := (p - p.clamp(Vector2(r.position), Vector2(r.end))).length()
		if d < 0.001:
			return 0.0
		sum += 1.0 / (d * d)
	return 1.0 / sqrt(sum) if sum > 0.0 else 0.0


## A new side of the first shell comes up sloping. Nothing may stand on it yet.
static func raise(sim: Sim, level: String) -> void:
	if not sim.state.get("shell") is Dictionary:
		sim.state.shell = Shell.fresh()
	sim.state.shell.get_or_add("slopes", {})[level] = KNOLL
	_known.erase(sim)


static func tidy(it: Variant) -> Dictionary:
	var out := {}
	if it is Dictionary and it.get(ALL) is String and it[ALL] == ONE:
		return {ALL: ONE}
	if it is Dictionary:
		for level: Variant in it:
			if level is String and Shell.FIRST.has(level) and it[level] is String and it[level] in [ONE, KNOLL]:
				out[level] = it[level]
			elif level is String and level != Shell.FIXED and Shell.SECOND.has(level) and it[level] is String and KINDS.has(it[level]):
				out[level] = it[level]
	return out


## How high bare ground lies over the lowest it could be there. `p` counts in squares, and the middle of one is at a half.
static func bare(what: String, level: String, p: Vector2) -> float:
	if what == ONE:
		return hillside(p) - Shell.FIRST[level]
	if what.begins_with(WHOLE):
		return 0.0
	var r := Content.rect_of(level)
	if what == KNOLL:
		return _ramp(_away(level, p.clamp(Vector2(r.position), Vector2(r.end))))
	var by: float = KINDS[what]
	p = p.clamp(Vector2(r.position), Vector2(r.end))  # Past its edge it goes on level, so what is held out there is not lost.
	if what.ends_with("hill"):  # Low to high to low again, from left to right.
		var half := r.size.x * 0.5
		return by * (half - sqrt(pow(p.x - r.position.x - half, 2.0) + 0.25) + 0.1)
	return by * (r.end.y - p.y)


## How much higher than its terrace a square lies. One on a floor above goes with the house under it.
static func rise(sim: Sim, tile: Vector2i) -> float:
	if not any(sim.state):
		return 0.0
	tile = House.down(tile)
	var flat := _flat(sim)
	if flat.has(tile):
		return flat[tile]
	var level := _level(sim, tile)
	var what := kind(sim.state, level)
	return bare(what, level, Vector2(tile) + Vector2.ONE * 0.5) if what != "" else 0.0


## The same for any point of a terrace.
static func at(sim: Sim, level: String, p: Vector2) -> float:
	var what := kind(sim.state, level)
	if what == "":
		return 0.0
	var out := bare(what, level, p)
	var flat := _flat(sim)
	var here := Vector2i(p.floor())
	if flat.has(here) and _level(sim, here) == level:
		return flat[here]
	var sum := 0.0
	var much := 0.0
	var most := 0.0
	for x in range(-1, 2):
		for y in range(-1, 2):
			var t := here + Vector2i(x, y)
			if flat.has(t) and (_level(sim, t) == level or what == ONE and is_one(sim.state, _level(sim, t))):
				var k := 1.0 - smoothstep(0.0, REACH, (p - p.clamp(Vector2(t), Vector2(t + Vector2i.ONE))).length())
				sum += k * (flat[t] + (Shell.FIRST[_level(sim, t)] - Shell.FIRST[level] if what == ONE else 0.0))
				much += k
				most = maxf(most, k)
	return lerpf(out, sum / much, most) if much > 0.0 else out


## How much the ground of a square goes up along x and along y. Level where something stands.
static func lean(sim: Sim, tile: Vector2i) -> Vector2:
	var level := _level(sim, tile)
	var what := kind(sim.state, level)
	if what == "" or House.is_up(tile) or _flat(sim).has(tile):
		return Vector2.ZERO
	var p := Vector2(tile) + Vector2.ONE * 0.5
	return Vector2(bare(what, level, p + Vector2(0.5, 0)) - bare(what, level, p - Vector2(0.5, 0)), bare(what, level, p + Vector2(0, 0.5)) - bare(what, level, p - Vector2(0, 0.5)))


## Whether that is a piece of ground that slopes.
static func has(sim: Sim, tile: Vector2i) -> bool:
	return any(sim.state) and not House.is_up(tile) and kind(sim.state, _level(sim, tile)) != ""


## Squares of lawn on boards whose grass has grown in. On one hillside they are drawn with the garden they lie beside.
static func grown_over(sim: Sim) -> Array:
	var map := Land.map(sim)
	return map.keys().filter(func(t: Vector2i) -> bool: return is_ground(sim, map[t])) if any(sim.state) else []


static func is_ground(sim: Sim, square: Dictionary) -> bool:
	return square.id == Land.LAWN and is_whole(sim.state, _level(sim, Sim.tile_of(square))) and not Land.is_thin(square, sim.state.last_seen_utc)


static func _level(sim: Sim, tile: Vector2i) -> String:
	var level := sim.terrace_of(tile)
	return level if level != "" else Land.level_at(sim, tile)


## What the drawing of one terrace depends on.
static func look(sim: Sim, level: String) -> String:
	var what := kind(sim.state, level)
	if what == "":
		return ""
	var flat := _flat(sim)
	var near := Content.rect_of(level).grow(4)  # With what can be laid beside it.
	var here := flat.keys().filter(func(t: Vector2i) -> bool: return near.has_point(t) if what == ONE else _level(sim, t) == level)
	here.sort()
	return what + (str(sim.state.home.terraces, grown_over(sim)) if what in [ONE, KNOLL] or what.begins_with(WHOLE) else "") + str(here.map(func(t: Vector2i) -> Array: return [t, snappedf(flat[t], 0.001)]))


## Forgets where things stand if any has moved. Home asks once a second.
static func look_again(sim: Sim) -> void:
	if not any(sim.state):
		return
	var all := [Shell.nth(sim.state), sim.state.shell.get("slopes")]
	for thing: Dictionary in sim.state.home.items:
		all.append([thing.uid, thing.id, thing.tile, thing.turn])
	var now := hash(all)
	if _known.get(sim, {}).get("stood") != now:
		_known.erase(sim)
		_flat(sim)
		_known[sim].stood = now


## Every square that was made level, and how high.
static func _flat(sim: Sim) -> Dictionary:
	var items: Array = sim.state.home.items
	var newest: int = 0 if items.is_empty() else int(items[-1].get("uid", 0))
	var was: Dictionary = _known.get(sim, {})
	if was.get("count") == items.size() and was.newest == newest:
		return was.flat
	for other: Sim in _known.keys():  # Two are as many as are ever drawn.
		if _known.size() > 3:
			_known.erase(other)
	var groups := []
	var one := {}
	for tile: Vector2i in House.map(sim):
		one[House.down(tile)] = true
	groups.append_array(_together(one))
	var wet := {}
	var stands := []
	for item: Dictionary in items:
		if not item.has("tile") or House.is_house(item) or Joins.joins(item.id):
			continue
		var tile := Sim.tile_of(item)
		if House.is_up(tile):
			continue
		if item.id == Groundwork.WATER:
			wet[tile] = true
		elif sim.content.layer_of(item.id) == Content.SOLID:
			stands.append(sim.cells(item.id, tile, int(item.turn)))
	groups.append_array(_together(wet))
	groups.append_array(stands)
	var flat := {}
	for group: Array in groups:
		var high := 0.0
		var n := 0
		for t: Vector2i in group:
			var level := _level(sim, t)
			var what := kind(sim.state, level)
			if what != "" and not flat.has(t):
				high += bare(what, level, Vector2(t) + Vector2.ONE * 0.5) + (Shell.FIRST[level] if what == ONE else 0.0)
				n += 1
		for t: Vector2i in group if n else []:
			if not flat.has(t) and kind(sim.state, _level(sim, t)) != "":
				flat[t] = high / n - (Shell.FIRST[_level(sim, t)] if is_one(sim.state, _level(sim, t)) else 0.0)
	_known[sim] = {"stood": 0, "count": items.size(), "newest": newest, "flat": flat}
	return flat


## Squares that touch, a group each.
static func _together(tiles: Dictionary) -> Array:
	var left := tiles.duplicate()
	var out := []
	while not left.is_empty():
		var group := [left.keys()[0]]
		left.erase(group[0])
		var i := 0
		while i < group.size():
			for way in Land.WAYS:
				if left.erase(group[i] + way):
					group.append(group[i] + way)
			i += 1
		out.append(group)
	return out
