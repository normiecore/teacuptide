class_name Squeeze
extends RefCounted
## The way out for an animal that things were put all round, at its own pace: between plants, past what stands on one tile,
## over what is low, and out from under what was put on top of it. Never through a wall or a fence, and never through the air.

const FAR := 60  ## Steps after which it is no way out any more.
const LOW := 0.95  ## Metres high that it climbs over, and no more.
const LEDGE := 8  ## Steps that going up or down where the ground jumps counts as,
const STEEP := 0.9  ## and metres that are too many, unless steps are cut there.


## The nearest tile for which `ends` is true, or {} if there is no way to any: {path, past}. `past` holds where on a tile it
## goes, for those with something on them. It is on tile `start`, at `at`. `among` is the Critters or SmallCrabs it belongs to.
static func way(start: Vector2i, at: Vector3, among: Node3D, ends: Callable) -> Dictionary:
	var under := _thing(among, start)
	var high: float = at.y if at.y > (among._middle.call(start) as Vector3).y + 0.15 else 0.0
	var came := {start: start}
	var steps := {start: 0}
	var rings := [[start]]
	var far := -1
	while far + 1 < rings.size() and far < FAR:
		far += 1
		var head := 0
		while head < rings[far].size():
			var here: Vector2i = rings[far][head]
			head += 1
			if steps[here] != far:  # There was a shorter way.
				continue
			if here != start and among.is_open(here) and ends.call(here):
				return _along(start, among, came, here, under, high)
			for d in Critters.AROUND:
				var next := here + d
				var cost := _cost(among, here, d, under, start)
				if cost > 0 and far + cost < int(steps.get(next, FAR)):
					steps[next] = far + cost
					came[next] = here
					Walker._put(rings, far + cost, next)
	return {}


static func _along(start: Vector2i, among: Node3D, came: Dictionary, end: Vector2i, under: Dictionary, high: float) -> Dictionary:
	var path := Walker._back_along(came, end, start)
	var past := {}
	var last := start
	for t in path:
		if not among.is_open(t):
			past[t] = spot(among, t, t - last, under, high)
		last = t
	return {"path": path, "past": past}


## Where on a tile with something on it somebody goes or waits.
static func spot(among: Node3D, t: Vector2i, d: Vector2i, under := {}, high := 0.0) -> Vector3:
	var middle: Vector3 = among._middle.call(t)
	var thing := _thing(among, t)
	if not under.is_empty() and is_same(thing, under):
		return Vector3(middle.x, maxf(high, middle.y), middle.z)
	if _is_wide(among, thing):
		return middle + Vector3(0, ObjectModels.height_of(thing), 0)
	var foot := Walker.new(null)
	foot._middle = among._middle
	foot._open = among.is_open
	foot.tile = t
	return foot._spot_past(t, d)


## Whether it can be on that tile at all, beside what is there.
static func can_pass(among: Node3D, t: Vector2i) -> bool:
	return _steps(among, t, {}) > 0 and not _is_wide(among, _thing(among, t))


static func _cost(among: Node3D, here: Vector2i, d: Vector2i, under: Dictionary, start: Vector2i) -> int:
	var next := here + d
	var slant := d.x != 0 and d.y != 0
	if slant and not (here != start and among.is_open(here) and among.is_open(next) and among.is_open(here + Vector2i(d.x, 0)) and among.is_open(here + Vector2i(0, d.y))):
		return 0
	if next == among._now.get("tile", Vector2i(-99, 0)) or among.home and not among.home.can_cross(here, d):
		return 0
	var steps := _steps(among, next, under)
	if steps == 0:
		return 0
	var rise := absf((among._middle.call(here) as Vector3).y - (among._middle.call(next) as Vector3).y)
	if rise > (0.05 if slant else INF if among.home and among.home.has_steps(here, next) else STEEP):
		return 0
	return steps + (LEDGE if rise > Walker.HOP else 0)


## What a tile counts as, or 0 for water, for what is tall, and where there is no ground.
static func _steps(among: Node3D, t: Vector2i, under: Dictionary) -> int:
	if among.is_open(t):
		return 1
	if among.home == null:
		var shore := among._middle.get_object() as Shore
		return 0 if shore == null else Walker.PLANT if shore.growing.has(t) else 0
	if House.is_stair(among.home.sim, t) or House.is_up(t):
		return 0
	var thing := _thing(among, t)
	if not under.is_empty() and is_same(thing, under):
		return 1
	var steps := int(Walker.among.call(t)) if Walker.among.is_valid() else 0
	if steps == 0 and Walker.over.is_valid():
		steps = int(Walker.over.call(t))
		if steps and _is_wide(among, thing) and ObjectModels.height_of(thing) > LOW:
			return 0
	return steps


static func _thing(among: Node3D, t: Vector2i) -> Dictionary:
	return among.home.sim.item_at(t) if among.home else {}


static func _is_wide(among: Node3D, thing: Dictionary) -> bool:
	return not thing.is_empty() and among.home.sim.content.size_of(thing.id, 0) != Vector2i.ONE
