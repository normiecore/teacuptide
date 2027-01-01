class_name ShellWays
extends RefCounted
## The ladders, rope baskets and ziplines that come with a shell, from "ways" in data/shells.json:
##   "ladders": [[x, y, turn], ...]                      as in Ladders.stand
##   "basket_post" and "zip_post": [[[x, y], ...], ...]  each a whole way, as in RopePosts.stand
## Each is put up once, when the last of the gardens it stands in opens, and is the player's from then on: it can be moved or
## put away. Its squares are kept free when a home moves in (core/sharing_out.gd). On a shell that grows, somebody may have
## something there by then: it goes up close by, or waits in the satchel.

const NEAR := 3  ## Squares.


static func of(n: int) -> Dictionary:
	return Shell.NEWER[n].get("ways", {}) if Shell.NEWER.has(n) else {}


static func _tile(at: Array) -> Vector2i:
	return Vector2i(int(at[0]), int(at[1]))


## Everything that comes with it: [{id, tiles, turn}]. A ladder's tiles are its foot and its top.
static func all(n: int) -> Array:
	var out := []
	for l: Array in of(n).get("ladders", []):
		out.append({"id": Ladders.ID, "tiles": [_tile(l), _tile(l) + Rims.SIDES[int(l[2])]], "turn": int(l[2])})
	for kind: String in RopePosts.IDS:
		for way: Array in of(n).get(kind, []):
			out.append({"id": kind, "tiles": way.map(_tile), "turn": 0})
	return out


## The squares that have to stay free for them.
static func squares(n: int) -> Array:
	return all(n).reduce(func(sum: Array, w: Dictionary) -> Array: return sum + w.tiles, [])


## How high something may stand under its ropes: {tile: metres}.
static func rooms_under(n: int, high: Dictionary, ground: Dictionary) -> Dictionary:
	var out := {}
	for way: Dictionary in all(n):
		if way.id == Ladders.ID or not ground.has_all(way.tiles):
			continue
		for i in range(1, way.tiles.size()):
			var ends: Array = [way.tiles[i - 1], way.tiles[i]].map(func(t: Vector2i) -> Vector3: return Vector3(t.x, high[ground[t]] + RopePosts.TOP[way.id], t.y))
			var aside: Vector3 = (ends[1] - ends[0]).cross(Vector3.UP).normalized() * RopePosts.WIDE
			var count := ceili(ends[0].distance_to(ends[1]) * 3.0)
			for j in range(1, count):
				var p := RopePosts.hangs(ends[0], ends[1], j / float(count))
				for s: float in [0.0, -1.0, 1.0]:
					var tile := Vector2i(roundi(p.x + aside.x * s), roundi(p.z + aside.z * s))
					if ground.has(tile):
						out[tile] = minf(out.get(tile, INF), p.y - RopePosts.NEEDS[way.id] - high[ground[tile]])
	return out


## The home leaves its shell: what came with that stays there, and a ladder that leans on nothing now goes into the satchel.
static func leave(sim: Sim) -> void:
	var came := func(i: Dictionary) -> bool: return i.id in RopePosts.IDS + [Ladders.ID] and i.get("look") is Dictionary and i.look.has("came")
	for things: Array in [Rooms.garden(sim).items, sim.state.bag.stored_items]:
		for thing: Dictionary in things.filter(came):
			things.erase(thing)


## After gardens have opened. `before` are those that were open already.
static func put_up(sim: Sim, before: Array, now: float) -> void:
	var home := Rooms.garden(sim)
	for ladder: Dictionary in home.items.filter(func(i: Dictionary) -> bool: return i.id == Ladders.ID and not Ladders.is_rise(Ladders.rise(sim, Sim.tile_of(i), int(i.turn)))):
		sim.put_away(ladder)
	for way: Dictionary in all(Shell.nth(sim.state)):
		var gardens: Array = way.tiles.map(func(t: Vector2i) -> String: return sim.terrace_of(t))
		if "" in gardens or gardens.all(func(id: String) -> bool: return id in before):
			continue
		if way.id == Ladders.ID:
			if Ladders.stand(sim, way.tiles[0], way.turn, now).is_empty():
				_keep(sim, way.id, [{"came": 1}])
		elif RopePosts.stand(sim, way.id, way.tiles, now).is_empty() and RopePosts.stand(sim, way.id, _beside(sim, way), now).is_empty():
			var n := RopePosts._next(sim)
			var last: int = way.tiles.size() - 1
			_keep(sim, way.id, range(last + 1).map(func(i: int) -> Dictionary: return {"ropes": [n + i - 1, n + i].slice(1 if i == 0 else 0, 1 if i == last else 2), "came": 1}))


static func _keep(sim: Sim, id: String, looks: Array) -> void:
	for look: Dictionary in looks:
		sim.state.bag.stored_items.append({"id": id, "from_place": sim.state.crab.get("place", ""), "skin": null, "look": look})
	sim.dirty = true


## The same way with each post on the nearest square that will do, or [].
static func _beside(sim: Sim, way: Dictionary) -> Array:
	var out := []
	for tile: Vector2i in way.tiles:
		var near: Array = sim.tiles_of(sim.terrace_of(tile)).filter(func(t: Vector2i) -> bool: return (t - tile).length_squared() <= NEAR * NEAR and sim.can_place(way.id, t, 0))
		near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - tile).length_squared() < (b - tile).length_squared())
		var fits := near.filter(func(t: Vector2i) -> bool: return out.is_empty() or RopePosts.why(sim, way.id, out[-1], t) == "")
		if fits.is_empty():
			return []
		out.append(fits[0])
	return out
