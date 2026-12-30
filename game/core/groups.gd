class_name Groups
extends RefCounted
## Things that are moved together: a rug with what stands on it, a whole run of fence, or whatever the player has chosen
## (play/things_tab.gd), with plants and edging among it. A move is {thing, tile, turn}.
## Plants go wherever the pot they are in goes, and need no move of their own.

const JOINING := ["fence", "wall", "path", "hedge", "deck", "border", "edging", "boardwalk"]


## Whether pieces of this are meant to stand in a row. A data file can say so itself with "joins": true or false.
static func joins(content: Content, id: String) -> bool:
	var about: Dictionary = content.objects.get(id, {})
	if about.has("joins"):
		return about.joins
	return int(about.get("gives", 1)) > 1 or Array(id.split("_")).any(func(word: String) -> bool: return word in JOINING)


## A thing and everything of its kind that it touches, side by side, the thing itself first.
static func run_of(sim: Sim, thing: Dictionary) -> Array:
	var on := {}
	for item: Dictionary in sim.state.home.items:
		if item.id == thing.id:
			for cell in cells(sim, item):
				on[cell] = item
	var out := [thing]
	var i := 0
	while i < out.size():
		for cell in cells(sim, out[i]):
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Dictionary = on.get(cell + way, {})
				if not next.is_empty() and sim.terrace_of(cell) == sim.terrace_of(cell + way) and not _has(out, next):
					out.append(next)
		i += 1
	return out


## By uid, because comparing two things looks at everything in them.
static func _has(list: Array, thing: Dictionary) -> bool:
	return list.any(func(t: Dictionary) -> bool: return int(t.uid) == int(thing.uid))


## What stands with all of its feet on these rugs or paths.
static func standing_on(sim: Sim, grounds: Array) -> Array:
	var under := {}
	for thing: Dictionary in grounds:
		if sim.content.is_ground(thing.id):
			for cell in cells(sim, thing):
				under[cell] = true
	if under.is_empty():
		return []
	return sim.state.home.items.filter(func(item: Dictionary) -> bool:
		return sim.content.layer_of(item.id) == Content.SOLID and not _has(grounds, item) and cells(sim, item).all(func(c: Vector2i) -> bool: return under.has(c)))


static func cells(sim: Sim, thing: Dictionary) -> Array[Vector2i]:
	return sim.cells(thing.id, Sim.tile_of(thing), int(thing.get("turn", 0)))


## Where `thing` ends up when `lead` goes from where it is to `tile` and `turn` and takes it along.
static func along(sim: Sim, lead: Dictionary, thing: Dictionary, tile: Vector2i, turn: int) -> Dictionary:
	if int(lead.uid) == int(thing.uid):
		return {"thing": thing, "tile": tile, "turn": turn}
	var own := int(thing.get("turn", 0))
	var by := posmod(turn - int(lead.get("turn", 0)), 4)
	var gap := _middle(sim, thing.id, Sim.tile_of(thing), own) - _middle(sim, lead.id, Sim.tile_of(lead), int(lead.get("turn", 0)))
	for i in by:
		gap = Vector2(-gap.y, gap.x)
	var to := (own + by) % 4
	var corner := _middle(sim, lead.id, tile, turn) + gap - Vector2(sim.content.size_of(thing.id, to) - Vector2i.ONE) * 0.5
	return {"thing": thing, "tile": Vector2i(corner.round()), "turn": to}


static func _middle(sim: Sim, id: String, tile: Vector2i, turn: int) -> Vector2:
	return Vector2(tile) + Vector2(sim.content.size_of(id, turn) - Vector2i.ONE) * 0.5


## Whether a thing can be one of several that are moved together: all but the ground and what is drawn.
static func can_go(content: Content, thing: Dictionary) -> bool:
	return thing.has("stage") or not Groundwork.is_drawn(thing) and content.layer_of(thing.id) in [Content.SOLID, Content.GROUND, Content.RIM, Content.WALL]


## What is meant by a plant in a pot is the pot.
static func whole(sim: Sim, thing: Dictionary) -> Dictionary:
	var pot := sim.item_at(Sim.tile_of(thing)) if thing.has("stage") else {}
	return thing if pot.is_empty() else pot


## What is in the way of these things: {tile: uid} for each layer and {line: true} for edging, leaving out the things
## themselves. Work it out once and ask fits() as often as needed.
static func in_the_way(sim: Sim, things: Array) -> Dictionary:
	var out := {"solid": {}, "ground": {}, "plant": {}, "rim": {}, "wall": {}, "level": {}}
	var own := {}
	for thing: Dictionary in things:
		own[int(thing.uid)] = true
	var stay := {}  # Cells of whatever is going. A plant there goes along in its pot, or stands on the rug already.
	for item: Dictionary in sim.state.home.items:
		if sim.content.layer_of(item.id) in [Content.LAND, Content.SURFACE, Content.HOUSE]:
			continue
		if sim.content.layer_of(item.id) == Content.RIM:
			if not own.has(int(item.uid)):
				out.rim[Rims.line(Sim.tile_of(item), int(item.turn))] = true
			continue
		if sim.content.layer_of(item.id) == Content.WALL:
			if not own.has(int(item.uid)):
				out.wall[[Sim.tile_of(item), int(item.turn)]] = true
			continue
		var layer: String = "ground" if sim.content.is_ground(item.id) else "solid"
		for cell in cells(sim, item):
			if own.has(int(item.uid)):
				stay[cell] = true
			else:
				out[layer][cell] = int(item.uid)
	for plant: Dictionary in sim.state.home.plants:
		if not stay.has(Sim.tile_of(plant)) and not own.has(int(plant.uid)):
			out.plant[Sim.tile_of(plant)] = true
	return out


static func fits(sim: Sim, way: Dictionary, moves: Array) -> bool:
	for m: Dictionary in moves:
		var level := _level(sim, way, m.tile)
		if level == "":
			return false
		if m.thing.has("stage"):
			if not _roots(sim, way, m.thing.id, m.tile, level):
				return false
			continue
		if sim.content.layer_of(m.thing.id) == Content.RIM:
			if not _lies(way, m.tile, m.turn, level) or Inner.is_wall(m.thing.id) and not Inner.is_inside(sim, m.tile, m.turn):
				return false
			continue
		if sim.content.layer_of(m.get("id", m.thing.id)) == Content.WALL:
			if Hanging.wall_at(sim, m.tile, m.turn) != Hanging.wants(m.get("id", m.thing.id)) or way.wall.has([m.tile, posmod(m.turn, 4)]):
				return false
			continue
		var layer: Dictionary = way.ground if sim.content.is_ground(m.thing.id) else way.solid
		var on := sim.cells(m.thing.id, m.tile, m.turn)
		for cell in on:
			if _level(sim, way, cell) != level or not sim.takes(m.thing.id, cell) or layer.has(cell) or way.plant.has(cell):
				return false
			for side in [1, 2] if on.size() > 1 and not way.rim.is_empty() else []:  # Edging lies between two tiles, never under a thing.
				if cell + Rims.SIDES[side] in on and way.rim.has(Rims.line(cell, side)):
					return false
	return true


## Asked of the same tiles again and again while a group is tried everywhere.
static func _level(sim: Sim, way: Dictionary, tile: Vector2i) -> String:
	if not way.level.has(tile):
		way.level[tile] = sim.terrace_of(tile)
	return way.level[tile]


## A plant in the ground needs earth with nothing on it, or water if that is where it grows.
static func _roots(sim: Sim, way: Dictionary, id: String, tile: Vector2i, level: String) -> bool:
	return not way.solid.has(tile) and not way.ground.has(tile) and not way.plant.has(tile) \
			and (Groundwork.is_wet(sim, tile) if id in Cuttings.IN_WATER else Groundwork.takes_roots(sim, tile)) \
			and not House.is_up(tile) and not House.is_stair(sim, tile) and not Content.ROOM_RECTS.has(level)


static func _lies(way: Dictionary, tile: Vector2i, turn: int, level: String) -> bool:
	if House.is_up(tile) or Content.ROOM_RECTS.has(level) or way.rim.has(Rims.line(tile, turn)):
		return false
	var beyond := tile + Rims.SIDES[posmod(turn, 4)]
	return not [way.solid, way.ground].any(func(layer: Dictionary) -> bool: return layer.has(tile) and layer.get(beyond, -1) == layer[tile])


## A quarter turn of all of them together, about the middle of the whole group, or as near to that as there is room for.
## Empty if there is none.
static func turned(sim: Sim, things: Array, reach := 3) -> Array:
	var lead: Dictionary = things[0]
	var way := in_the_way(sim, things)
	var from := Sim.tile_of(lead)
	var was := _centre(sim, things.map(func(t: Dictionary) -> Dictionary: return {"thing": t, "tile": Sim.tile_of(t), "turn": int(t.get("turn", 0))}))
	for by in [1, 2, 3]:
		var turn := (int(lead.get("turn", 0)) + int(by)) % 4
		var there := func(tile: Vector2i) -> Array:
			return things.map(func(t: Dictionary) -> Dictionary: return along(sim, lead, t, tile, turn))
		var tile := from + Vector2i((was - _centre(sim, there.call(from))).round())
		var steps := []
		for x in range(-reach, reach + 1):
			for y in range(-reach, reach + 1):
				steps.append(Vector2i(x, y))
		steps.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.length_squared() < b.length_squared())
		for step: Vector2i in steps:
			var moves: Array = there.call(tile + step)
			if fits(sim, way, moves):
				return moves
	return []


static func _centre(sim: Sim, moves: Array) -> Vector2:
	var out := Rect2(_middle(sim, moves[0].thing.id, moves[0].tile, moves[0].turn), Vector2.ZERO)
	for m: Dictionary in moves:
		out = out.expand(_middle(sim, m.thing.id, m.tile, m.turn))
	return out.get_center()


## A thing and what stands where it is to go, each in the other's place, as moves for move(). Empty unless both grow, or both
## lie or stand on the same squares, and each may be where the other was. `way` is in_the_way() for the first alone.
static func swapped(sim: Sim, thing: Dictionary, turn: int, other: Dictionary, way: Dictionary) -> Array:
	var from := Sim.tile_of(thing)
	var to := Sim.tile_of(other)
	if int(thing.uid) == int(other.uid) or thing.has("stage") != other.has("stage"):
		return []
	if thing.has("stage"):
		var both := [{"thing": thing, "tile": to, "turn": 0}, {"thing": other, "tile": from, "turn": 0}]
		return both if from != to and plants_fit(sim, both) else []
	if not can_go(sim.content, other) or Sites.is_site(thing.id) or Sites.is_site(other.id) or sim.content.is_ground(thing.id) != sim.content.is_ground(other.id) \
			or sim.content.layer_of(thing.id) not in [Content.SOLID, Content.GROUND] or sim.content.layer_of(other.id) not in [Content.SOLID, Content.GROUND]:
		return []
	var size := sim.content.size_of(other.id, int(other.turn))
	if sim.content.size_of(thing.id, turn) != size or sim.content.size_of(thing.id, int(thing.turn)) != size:
		return []
	var moves := [{"thing": thing, "tile": to, "turn": turn}, {"thing": other, "tile": from, "turn": int(other.turn)}]
	var layer: Dictionary = way.ground if sim.content.is_ground(other.id) else way.solid
	var grows := {}
	for cell in cells(sim, other):
		layer.erase(cell)
		if way.plant.has(cell) and sim.content.is_planter(other.id):
			grows[cell] = way.plant[cell]
			way.plant.erase(cell)
	var fit := fits(sim, way, moves)
	for cell in cells(sim, other):
		layer[cell] = int(other.uid)
	way.plant.merge(grows)
	return moves if fit else []


## Whether two plants can stand where the other is, in the ground, in water, in a pot or in a bed.
static func plants_fit(sim: Sim, both: Array) -> bool:
	return sim.can_plant(both[0].tile, int(both[1].thing.uid), both[0].thing.id) and sim.can_plant(both[1].tile, int(both[0].thing.uid), both[1].thing.id)


## Puts them all where they are going at once. Ask fits() first.
static func move(sim: Sim, moves: Array) -> void:
	var plants := []
	for m: Dictionary in moves:
		if not m.thing.has("stage") and sim.content.is_planter(m.thing.id):
			var was := sim.own_cells(m.thing.id, Sim.tile_of(m.thing), int(m.thing.turn))
			var to := sim.own_cells(m.thing.id, m.tile, m.turn)
			for i in was.size():
				for plant: Dictionary in sim.plants_at(was[i]):
					plants.append([plant, to[i]])
	Land.forget()
	for m: Dictionary in moves:
		m.thing.tile = [m.tile.x, m.tile.y]
		if not m.thing.has("stage"):
			m.thing.turn = m.turn
			m.thing.id = m.get("id", m.thing.id)
			Shelf.fit_in(sim, m.thing)
	for p: Array in plants:
		p[0].tile = [p[1].x, p[1].y]
	GardenBed.settle(sim)
	sim.dirty = true
