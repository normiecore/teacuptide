class_name Sizes
extends RefCounted
## Things that come in several sizes. A button beside one lays them out, and it changes where it stands: what is on it stays
## there, a larger one takes what it costs more, and a smaller one hands that back. Each size is a thing of its own in
## content.json, so that everything else asks nothing new, and an older build carries it along. Only the usual one is ever made or given.
##
## Another kind of thing: a list here, the other sizes in content.json as `found`, their words, how they are drawn, and what
## each is worth. What stands on it is moved along by _off and _up.

const Lines := preload("res://look/models/home/show.gd")  ## What hangs on a line for pictures, and where.

const ALL := [
	[{"id": "small_garden_bed", "says": "Small", "worth": {"driftwood": 2}}, {"id": "garden_bed", "says": "Square", "worth": {"driftwood": 4}, "usual": true},
		{"id": "long_garden_bed", "says": "Long", "worth": {"driftwood": 4}}, {"id": "corner_garden_bed", "says": "Corner", "worth": {"driftwood": 4}}, {"id": "large_garden_bed", "says": "Large", "worth": {"driftwood": 7}}],
	[{"id": "keepsake_shelf", "says": "Small", "worth": {"driftwood": 4}, "usual": true}, {"id": "low_shelf", "says": "Low", "worth": {"driftwood": 6}},
		{"id": "tall_shelf", "says": "Tall", "worth": {"driftwood": 6}}, {"id": "wide_shelf", "says": "Wide", "worth": {"driftwood": 8}}],
	[{"id": "table", "says": "Small", "worth": {"driftwood": 2}, "usual": true}, {"id": "long_table", "says": "Long", "worth": {"driftwood": 4}}],
	[{"id": "round_table", "says": "For two", "worth": {"driftwood": 2, "fibre": 1}}, {"id": "dining_table", "says": "For four", "worth": {"driftwood": 4, "fibre": 1}, "usual": true},
		{"id": "long_dining_table", "says": "For six", "worth": {"driftwood": 6, "fibre": 2}}],
	[{"id": "small_rug", "says": "Small", "worth": {"fibre": 1}}, {"id": "rug", "says": "Medium", "worth": {"fibre": 3}, "usual": true}, {"id": "large_rug", "says": "Large", "worth": {"fibre": 6}}],
	[{"id": "small_woven_rug", "says": "Small", "worth": {"fibre": 1}}, {"id": "woven_rug", "says": "Medium", "worth": {"fibre": 2}, "usual": true}, {"id": "large_woven_rug", "says": "Large", "worth": {"fibre": 5}}],
	[{"id": "small_round_rug", "says": "Small", "worth": {"fibre": 2}}, {"id": "round_rug", "says": "Medium", "worth": {"fibre": 4}, "usual": true}, {"id": "large_round_rug", "says": "Large", "worth": {"fibre": 7}}],
	[{"id": "short_mat", "says": "Short", "worth": {"fibre": 3}}, {"id": "long_mat", "says": "Long", "worth": {"fibre": 4}, "usual": true}, {"id": "longest_mat", "says": "Longer", "worth": {"fibre": 5}}],
	[{"id": "short_bench", "says": "For one", "worth": {"driftwood": 2}}, {"id": "bench", "says": "For two", "worth": {"driftwood": 3}, "usual": true}, {"id": "long_bench", "says": "For three", "worth": {"driftwood": 5}}],
	[{"id": "sofa", "says": "For two", "worth": {"driftwood": 4, "fibre": 5}, "usual": true}, {"id": "long_sofa", "says": "For three", "worth": {"driftwood": 5, "fibre": 7}}],
	[{"id": "bed", "says": "Single", "worth": {"driftwood": 5, "fibre": 4}, "usual": true}, {"id": "wide_bed", "says": "Double", "worth": {"driftwood": 7, "fibre": 7}}],
	[{"id": "bed_roll", "says": "Single", "worth": {"fibre": 3}, "usual": true}, {"id": "wide_bed_roll", "says": "Double", "worth": {"fibre": 6}}],
	[{"id": "narrow_cabinet", "says": "Narrow", "worth": {"driftwood": 4, "stone": 1}}, {"id": "cabinet", "says": "Wide", "worth": {"driftwood": 6, "stone": 2}, "usual": true}],
	[{"id": "low_bookcase", "says": "Low", "worth": {"driftwood": 3}}, {"id": "bookcase", "says": "Tall", "worth": {"driftwood": 4}, "usual": true}, {"id": "wide_bookcase", "says": "Wide", "worth": {"driftwood": 7}}],
	[{"id": "one_wall_shelf", "says": "One board", "worth": {"driftwood": 2}}, {"id": "hung_keepsake_shelf", "says": "Two boards", "worth": {"driftwood": 4}, "usual": true},
		{"id": "three_wall_shelf", "says": "Three boards", "worth": {"driftwood": 6}}],
	[{"id": "short_photo_line", "says": "Short", "worth": {"driftwood": 2, "fibre": 1}}, {"id": "photo_line", "says": "Medium", "worth": {"driftwood": 2, "fibre": 2}, "usual": true},
		{"id": "long_photo_line", "says": "Long", "worth": {"driftwood": 2, "fibre": 3}}],
	[{"id": "short_washing_line", "says": "Two pegs", "worth": {"driftwood": 2, "fibre": 1}}, {"id": "washing_line", "says": "Four pegs", "worth": {"driftwood": 2, "fibre": 2}, "usual": true},
		{"id": "long_washing_line", "says": "Six pegs", "worth": {"driftwood": 2, "fibre": 4}}],
	[{"id": "picture_frame", "says": "Small", "worth": {"driftwood": 2}, "usual": true, "shape": [0.8, 0.6]}, {"id": "large_picture_frame", "says": "Large", "worth": {"driftwood": 4}, "moments": 45, "shape": [0.9, 1.08]}],
	[{"id": "hung_picture_frame", "says": "Small", "worth": {"driftwood": 2}, "usual": true, "shape": [0.8, 0.6]}, {"id": "hung_large_picture_frame", "says": "Large", "worth": {"driftwood": 4}, "moments": 45, "shape": [0.9, 1.08]}],
]

static var _by_id := _listed()


## Every size this thing comes in, or none.
static func of(id: String) -> Array:
	return _by_id.get(id, [])


## Each id with the list it is in. This is asked about every thing at home, many times a second.
static func _listed() -> Dictionary:
	var out := {}
	for sizes: Array in ALL:
		for size: Dictionary in sizes:
			if not out.has(size.id):
				out[size.id] = sizes
	return out


## Those that can be chosen now. Some wait until so many different `moments` are in the album (core/album.gd), and with only
## one size left there is nothing to choose.
static func open(sim: Sim, id: String) -> Array:
	var all := of(id)
	if not all.any(func(s: Dictionary) -> bool: return s.has("moments")):
		return all
	var many := Album.count(sim)
	var out := all.filter(func(s: Dictionary) -> bool: return s.id == id or many >= int(s.get("moments", 0)))
	return out if out.size() > 1 else []


static func about(id: String) -> Dictionary:
	for size: Dictionary in of(id):
		if size.id == id:
			return size
	return {}


## The one that stands for all of them, or the thing itself.
static func kind(id: String) -> String:
	for size: Dictionary in of(id):
		if size.has("usual"):
			return size.id
	return id


## The first of any size of it in the satchel, or "".
static func stored(sim: Sim, id: String) -> String:
	for size: Dictionary in of(id):
		if sim.stored_count(size.id) > 0:
			return size.id
	return ""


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
	if GardenBed.is_one(sim.content, id):  # From one shape to another it may go anywhere over where it is.
		var most := sim.content.size_of(id, turn)
		for x in range(1 - most.x, now[-1].x - tile.x + 1):
			for y in range(1 - most.y, now[-1].y - tile.y + 1):
				tiles.append(tile + Vector2i(x, y))
	for to in tiles:
		var then := sim.cells(id, to, turn)
		var stays := now.all(func(c: Vector2i) -> bool: return c in then) or then.all(func(c: Vector2i) -> bool: return c in now)
		if GardenBed.is_one(sim.content, id):
			stays = then.any(func(c: Vector2i) -> bool: return c in now)
		if stays and sim.can_place(id, to, turn, int(item.uid)):
			return to
	return null


## Makes it that size. Returns {} if it can't be, or {id, tile, off}: what it was, for undo(), and what found no place on it
## and is in the satchel.
static func change(sim: Sim, item: Dictionary, id: String) -> Dictionary:
	var to: Variant = place(sim, item, id)
	if id == item.id or about(id).is_empty() or kind(id) != kind(item.id) or to == null or not short(sim, item.id, id).is_empty():
		return {}
	var was := {"id": item.id, "tile": Sim.tile_of(item), "turn": int(item.turn), "to": id, "stood": _off(sim, item)}
	var grows := GardenBed.plants_on(sim, item) if GardenBed.is_one(sim.content, id) else []
	was.grew = {}
	for plant: Dictionary in grows:
		was.grew[int(plant.uid)] = [Sim.tile_of(plant), int(plant.spot)]
	_become(sim, item, id, to)
	was.off = _up(sim, item, was.stood)
	was.dug = GardenBed.fit_in(sim, item, grows)
	return was


## Back to what it was, with what had to come off, as long as nobody has moved it since and all of that is still there.
static func undo(sim: Sim, item: Dictionary, was: Dictionary) -> bool:
	if item.is_empty() or item.id != was.to or int(item.turn) != was.turn or not short(sim, item.id, was.id).is_empty() or not sim.can_place(was.id, was.tile, was.turn, int(item.uid)):
		return false
	var now := _off(sim, item)
	var grows := GardenBed.plants_on(sim, item) if GardenBed.is_one(sim.content, was.id) else []
	_become(sim, item, was.id, was.tile)
	_up(sim, item, now, was.stood)
	GardenBed.fit_in(sim, item, grows, was.get("grew", {}))
	for dug: Array in was.get("dug", []):
		if MakeSpace.put_back(sim, dug[0], dug[1], sim.state.last_seen_utc):
			var spot: int = dug[2]
			var plant: Dictionary = dug[0]
			if sim.plants_at(dug[1]).all(func(p: Dictionary) -> bool: return p == plant or int(p.spot) != spot):
				plant.spot = spot
	return true


static func _become(sim: Sim, item: Dictionary, id: String, tile: Vector2i) -> void:
	var cost := price(item.id, id)
	for m: String in cost:
		sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) - int(cost[m])
	item.id = id
	item.tile = [tile.x, tile.y]
	Land.forget()
	sim.dirty = true


## The places on it: for finds and pots, or for dishes at a table.
static func _places(item: Dictionary) -> Array:
	if ObjectModels.LINES.has(item.id):
		return range(Wardrobe.PEGS[item.id]).map(ObjectModels.peg.bind(item.id))
	if Lines.PEGS.has(item.id):
		return range(Lines.PEGS[item.id]).map(Lines.peg.bind(Lines.PEGS[item.id]))
	return Shelf.places(item) if Shelf.room(item) > 0 else FurnitureModels.fact("SLOTS", item.id) if Holds.ROOM.has(item.id) else []


## Everything on it goes into the satchel for a moment. Returns what it was: [{place, kind, key, at, t}]. What lies in the
## first place of a crate table stays, because every size of that has one.
static func _off(sim: Sim, item: Dictionary) -> Array:
	var out := []
	var places := _places(item)
	if Shelf.room(item) > 0:
		for place in range(int(item.id in Shelf.TABLES), places.size()):
			var on := Shelf.at(item, place)
			if not on.is_empty():
				out.append({"place": place, "kind": on.kind, "key": Sim.look_key(ClayThings.emptied(on.thing)) if on.kind == "stored" else on.id, "at": places[place]})
		Shelf.clear(sim, item)
	elif ObjectModels.LINES.has(item.id):
		var hung := Wardrobe.on_line(sim, int(item.uid))
		for place: int in hung:
			out.append({"place": place, "kind": "garment", "key": int(hung[place].uid), "at": places[place], "t": hung[place].hung_utc})
			hung[place].merge({"at": "basket", "line_uid": null, "peg": null, "hung_utc": null}, true)
	elif Lines.PEGS.has(item.id):
		var pegs := Lines.pegged(item)
		for place in pegs.size():
			if pegs[place] != "":
				out.append({"place": place, "kind": "peg", "key": pegs[place], "at": places[place]})
				if pegs[place].begins_with("flower:"):  # Paintings are kept anyway.
					var gifts: Dictionary = sim.state.bag.gifts
					gifts[pegs[place].get_slice(":", 1)] = int(gifts.get(pegs[place].get_slice(":", 1), 0)) + 1
		_hang(item, [])
	elif not places.is_empty():
		var all := Holds.on(item)
		for place in all.size():
			if all[place] != null and not all[place].has("done"):
				out.append({"place": place, "kind": all[place].kind, "key": all[place].id, "at": places[place], "t": float(all[place].t)})
		Holds.clear(sim, item)
	return out


## Puts all of that up again: what is in `first` where it is said to have been there, and the rest on the same board and as
## near as can be to where it was. Returns what found no place, which is still in the satchel.
static func _up(sim: Sim, item: Dictionary, stood: Array, first := []) -> Array:
	var left := stood.duplicate()
	for each: Dictionary in first:
		if _put_up(sim, item, each.place, each):
			var i := left.find_custom(func(l: Dictionary) -> bool: return l.kind == each.kind and l.key == each.key)
			if i >= 0:
				left.remove_at(i)
	var off := []
	for each: Dictionary in left:
		var places := _places(item)
		var free := range(places.size()).filter(func(place: int) -> bool: return _is_free(sim, item, place, each.kind))
		var far := func(place: int) -> float: return absf(places[place].y - each.at.y) * 3.0 + absf(places[place].x - each.at.x) + absf(places[place].z - each.at.z)
		free.sort_custom(func(a: int, b: int) -> bool: return far.call(a) < far.call(b) or far.call(a) == far.call(b) and a < b)
		if free.is_empty() or not _put_up(sim, item, free[0], each):
			off.append(each)
	return off


static func _is_free(sim: Sim, item: Dictionary, place: int, kind: String) -> bool:
	if kind == "garment":
		return not Wardrobe.on_line(sim, int(item.uid)).has(place)
	if kind == "peg":
		return Lines.pegged(item)[place] == ""
	return Shelf.takes(item, place, kind) if Shelf.room(item) > 0 else Holds.on(item)[place] == null


static func _put_up(sim: Sim, item: Dictionary, place: int, each: Dictionary) -> bool:
	if Shelf.room(item) > 0:
		return Shelf.set_at(sim, item, place, each.kind, each.key)
	if each.kind == "garment":  # As dry and as warm from the sun as it was.
		var garment := Wardrobe.by_uid(sim, each.key)
		if garment.is_empty() or garment.at != "basket" or not _is_free(sim, item, place, each.kind):
			return false
		garment.merge({"at": "line", "line_uid": int(item.uid), "peg": place, "hung_utc": each.t}, true)
		return true
	if each.kind == "peg":
		var pegs := Lines.pegged(item)
		if pegs[place] != "" or each.key.begins_with("flower:") and not sim.give_away(each.key.get_slice(":", 1)):
			return false
		pegs[place] = each.key
		_hang(item, pegs)
		return true
	if Holds.put(sim, item, each.kind, each.key, each.t, place) != place:
		return false
	if item.id in Meals.TABLES:
		Meals.serve(sim, item, place)
	return true


## With nothing on it, it is just like any other of its kind again.
static func _hang(item: Dictionary, pegs: Array) -> void:
	var look: Dictionary = item.look if item.get("look") is Dictionary else {}
	look.pegs = pegs
	if pegs.is_empty():
		look.erase("pegs")
	item.look = look
	if look.is_empty():
		item.erase("look")
