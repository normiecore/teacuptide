class_name Sizes
extends RefCounted
## Things that come in several sizes. A button beside one lays them out, and it changes where it stands: what is on it stays
## there, a larger one takes what it costs more, and a smaller one hands that back. Each size is a thing of its own in
## content.json, so that everything else asks nothing new, and an older build carries it along. Only the first can be made.
##
## Another kind of thing: a list here, the other sizes in content.json as `found`, their words, how they are drawn, and what
## each is worth. What can stand on it is moved along by _stand, which knows shelves.

const ALL := [
	[{"id": "keepsake_shelf", "says": "Small", "worth": {"driftwood": 4}}, {"id": "low_shelf", "says": "Low", "worth": {"driftwood": 6}},
		{"id": "tall_shelf", "says": "Tall", "worth": {"driftwood": 6}}, {"id": "wide_shelf", "says": "Wide", "worth": {"driftwood": 8}}],
]


## Every size this thing comes in, or none.
static func of(id: String) -> Array:
	for sizes: Array in ALL:
		if sizes.any(func(s: Dictionary) -> bool: return s.id == id):
			return sizes
	return []


static func about(id: String) -> Dictionary:
	for size: Dictionary in of(id):
		if size.id == id:
			return size
	return {}


## The one that stands for all of them, or the thing itself.
static func kind(id: String) -> String:
	return of(id)[0].id if not of(id).is_empty() else id


## What it takes to get from one size to another. Below nothing is what comes back.
static func price(from: String, to: String) -> Dictionary:
	var out: Dictionary = about(to).get("worth", {}).duplicate()
	var had: Dictionary = about(from).get("worth", {})
	for m: String in had:
		out[m] = int(out.get(m, 0)) - int(had[m])
	return out


## What is still missing for that.
static func short(sim: Sim, from: String, to: String) -> Dictionary:
	var out := {}
	var cost := price(from, to)
	for m: String in cost:
		var gap := int(cost[m]) - int(sim.state.bag.materials.get(m, 0))
		if gap > 0 and int(cost[m]) > 0:
			out[m] = gap
	return out


## Where it would stand as `id`: where it is now, or one over if the free ground is on that side. Null if it can't.
static func place(sim: Sim, item: Dictionary, id: String) -> Variant:
	var tile := Sim.tile_of(item)
	var turn := int(item.turn)
	var now := sim.cells(item.id, tile, turn)
	var tiles: Array[Vector2i] = [tile]
	for step: Vector2i in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
		tiles.append(tile + step)
	for to in tiles:
		var then := sim.cells(id, to, turn)
		var stays := now.all(func(c: Vector2i) -> bool: return c in then) or then.all(func(c: Vector2i) -> bool: return c in now)
		if stays and sim.can_place(id, to, turn, int(item.uid)):
			return to
	return null


## Makes it that size. Returns {} if it can't be, or {id, tile, off}: what it was, for undo(), and what found no place on it
## and is in the satchel.
static func change(sim: Sim, item: Dictionary, id: String) -> Dictionary:
	var to: Variant = place(sim, item, id)
	if id == item.id or about(id).is_empty() or kind(id) != kind(item.id) or to == null or not short(sim, item.id, id).is_empty():
		return {}
	var was := {"id": item.id, "tile": Sim.tile_of(item), "turn": int(item.turn), "to": id}
	_become(sim, item, id, to)
	was.merge(_stand(sim, item, was.id))
	return was


## Back to what it was, with what had to come off, as long as nobody has moved it since and all of that is still there.
static func undo(sim: Sim, item: Dictionary, was: Dictionary) -> bool:
	if item.is_empty() or item.id != was.to or int(item.turn) != was.turn or not short(sim, item.id, was.id).is_empty() or not sim.can_place(was.id, was.tile, was.turn, int(item.uid)):
		return false
	_become(sim, item, was.id, was.tile)
	_stand(sim, item, was.to, was.stood)
	return true


static func _become(sim: Sim, item: Dictionary, id: String, tile: Vector2i) -> void:
	var cost := price(item.id, id)
	for m: String in cost:
		sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) - int(cost[m])
	item.id = id
	item.tile = [tile.x, tile.y]
	Land.forget()
	sim.dirty = true


## What stood on it as `before` stands on the same board and as near as can be to where it was, once whatever is in `first`
## has the place it is said to have there. Returns {stood: what stood on it and where, off: what found no place now}.
static func _stand(sim: Sim, item: Dictionary, before: String, first := []) -> Dictionary:
	var out := {"stood": [], "off": []}
	if Shelf.room({"id": before}) == 0:
		return out
	var had := item.duplicate()
	had.id = before
	for place in Shelf.places(had).size():
		var on := Shelf.at(had, place)
		if not on.is_empty():
			out.stood.append({"place": place, "kind": on.kind, "key": Sim.look_key(on.thing) if on.kind == "stored" else on.id, "at": Shelf.places(had)[place]})
	Shelf.clear(sim, item)
	var left: Array = out.stood.duplicate()
	for each: Dictionary in first:
		if Shelf.set_at(sim, item, each.place, each.kind, each.key):
			var i := left.find_custom(func(l: Dictionary) -> bool: return l.kind == each.kind and l.key == each.key)
			if i >= 0:
				left.remove_at(i)
	for each: Dictionary in left:
		var best := -1
		var near := INF
		for place in Shelf.places(item).size():
			var gap: Vector3 = Shelf.places(item)[place] - each.at
			var far := absf(gap.y) * 3.0 + absf(gap.x)
			if Shelf.takes(item, place, each.kind) and far < near:
				near = far
				best = place
		if best < 0 or not Shelf.set_at(sim, item, best, each.kind, each.key):
			out.off.append(each)
	return out
