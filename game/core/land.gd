class_name Land
extends RefCounted
## More garden, a square at a time. Boards are laid beside a terrace, out over the shell, and anything can stand on them
## or grow on them, each plant in its own heap of earth. Grass sown on boards makes lawn of them, which is only for looks. Each square is one thing in state.home.items,
## so it is saved, sent to friends and looked back on like any other. Sim.terrace_of() counts it as part of its terrace.

const BOARDS := "boards"
const LAWN := "lawn"  ## Boards with grass on them. In the satchel they are boards and grass seed again.
const SEED := "grass_seed"
const WAYS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const PLAIN := 24  ## Squares that lie on boards of driftwood. Those after them stand further out, on planks (core/refine.gd).
const MOST := 52  ## Squares: all there is room for. Planted all over, that is near the limit of what a phone draws (tests/garden_cost.gd).
const ROOTED := 150.0  ## Seconds until new grass is as thick as the rest. It can be planted in from the first.


static var _known := {}  ## Tile to square, for the garden that was asked about last.
static var _edges := {}  ## Asked of every square once a second. They last as long as _known does.
static var _open := 0  ## How many terraces there were.
static var _known_of: Array = []  ## That garden's things, how many there were and the newest of them.


## The square laid here, or {}. Asked many times a frame, so they are only looked for again once something has come or gone.
static func at(sim: Sim, tile: Vector2i) -> Dictionary:
	return map(sim).get(tile, {})


## Every square by its tile.
static func map(sim: Sim) -> Dictionary:
	var items: Array = sim.state.home.items
	var newest: int = 0 if items.is_empty() else int(items[-1].get("uid", 0))
	if _known_of.is_empty() or not is_same(_known_of[0], items) or _known_of[1] != items.size() or _known_of[2] != newest:
		_known = {}
		_edges = {}
		for item: Dictionary in items:
			if (item.id == BOARDS or item.id == LAWN) and item.has("tile"):
				_known[Sim.tile_of(item)] = item
		_known_of = [items, items.size(), newest]
	return _known


## A square has been moved.
static func forget() -> void:
	_known_of = []


## The ground of this home that boards laid here would belong to, or "".
static func level_at(sim: Sim, tile: Vector2i) -> String:
	return Content.land_level(tile, sim.state.home.terraces)


## What another square like this one is made of.
static func more(id: String) -> String:
	return SEED if id == LAWN else Hanging.of(id)


## The sides of a square with no ground of its terrace beyond them, as numbers into Joins.ALONG.
static func edges(sim: Sim, tile: Vector2i) -> Array:
	map(sim)
	if _open != sim.state.home.terraces.size():
		_open = sim.state.home.terraces.size()
		_edges = {}
	if not _edges.has(tile):
		var level := sim.terrace_of(tile)
		_edges[tile] = range(4).filter(func(i: int) -> bool: return level == "" or sim.terrace_of(tile + WAYS[i]) != level)
	return _edges[tile]


## Those of them that are a wall to somebody: there is ground beyond, and it lies lower.
static func walls(sim: Sim, tile: Vector2i) -> Array:
	var high := Shell.top(sim.state, sim.terrace_of(tile))
	return edges(sim, tile).filter(func(i: int) -> bool:
		var level := sim.terrace_of(tile + WAYS[i])
		return level != "" and Shell.top(sim.state, level) < high - 0.05)


static func all(sim: Sim) -> Array:
	return map(sim).values()


## Boards go next to ground of the same terrace. Seed goes on bare boards, whatever stands on them.
static func fits(sim: Sim, id: String, tile: Vector2i, ignore_uid := -1) -> bool:
	var there := at(sim, tile)
	if id == SEED:
		return there.get("id") == BOARDS and Groundwork.at(sim, tile).is_empty() and sim.terrace_of(tile) != ""  # Not in under sand or a pond.
	if ignore_uid >= 0 and int(there.get("uid", -1)) == ignore_uid:  # Where it is already.
		return true
	var level := level_at(sim, tile)
	if ignore_uid < 0 and map(sim).size() >= MOST:
		return false
	if level == "" or level not in sim.state.home.terraces or not there.is_empty():
		return false
	if ignore_uid >= 0 and not can_lift(sim, sim.by_uid(ignore_uid)):
		return false
	return WAYS.any(func(way: Vector2i) -> bool:
		return sim.terrace_of(tile + way) == level and int(at(sim, tile + way).get("uid", -2)) != ignore_uid)


## Whether nothing stands, lies or grows on a square, and no other square is only reached over it.
static func can_lift(sim: Sim, square: Dictionary) -> bool:
	return is_bare(sim, square) and not is_needed(sim, square)


static func is_bare(sim: Sim, square: Dictionary) -> bool:
	var tile := Sim.tile_of(square)
	return sim.item_at(tile).is_empty() and sim.item_at(tile, true).is_empty() and sim.plant_at(tile).is_empty() and Rims.of(sim, tile).is_empty() and House.at(sim, tile).is_empty()


static func is_needed(sim: Sim, square: Dictionary) -> bool:
	var tile := Sim.tile_of(square)
	var level := level_at(sim, tile)
	var left := {}
	for other: Dictionary in all(sim):
		if int(other.uid) != int(square.uid) and level_at(sim, Sim.tile_of(other)) == level:
			left[Sim.tile_of(other)] = true
	return not cut_off(level, left).is_empty()


## Those of these tiles from which there is no way to the terrace itself.
static func cut_off(level: String, tiles: Dictionary) -> Array:
	var left := tiles.duplicate()
	var reached := tiles.keys().filter(func(t: Vector2i) -> bool: return WAYS.any(func(way: Vector2i) -> bool: return Content.has_tile(level, t + way)))
	while not reached.is_empty():
		var t: Vector2i = reached.pop_back()
		if left.erase(t):
			for way in WAYS:
				if left.has(t + way):
					reached.append(t + way)
	return left.keys()


## Grass seed over boards. Returns the square.
static func sow(sim: Sim, tile: Vector2i, now: float) -> Dictionary:
	var square := at(sim, tile)
	square.id = LAWN
	if square.has("back"):  # Drawn boards say what they cost, and now that is the turf too.
		var turf := Groundwork.THING + SEED
		square.back[turf] = int(square.back.get(turf, 0)) + 1
	square.placed_utc = now
	if square.has("back"):  # Boards that were drawn are handed back as what they cost. The turf comes back too.
		square.back[Groundwork.THING + SEED] = 1
	sim.dirty = true
	return square


## A square of lawn that has just been taken up, as the two things it was made of.
static func lift(sim: Sim, square: Dictionary) -> void:
	for id: String in [BOARDS, SEED]:
		sim.state.bag.stored_items.append({"id": id, "from_place": square.get("from_place", "long_sand"), "skin": null})
	sim.dirty = true


## Whether the grass has yet to thicken. Not when it was laid while the phone's clock was ahead, or it would stay thin until then.
static func is_thin(square: Dictionary, now: float) -> bool:
	var age := now - float(square.get("placed_utc", 0.0))
	return age >= 0.0 and age < ROOTED


## How many tiles of the garden have nothing on them.
static func free_tiles(sim: Sim) -> int:
	var taken := {}
	for item: Dictionary in sim.state.home.items:
		if sim.content.layer_of(item.id) == Content.SOLID:
			for cell in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
				taken[cell] = true
	for plant: Dictionary in sim.state.home.plants:
		taken[Sim.tile_of(plant)] = true
	var count := 0
	for level: String in sim.state.home.terraces:
		for tile in sim.tiles_of(level):
			count += int(not taken.has(tile))
	return count


static func can_grow(sim: Sim) -> bool:
	if map(sim).size() >= MOST:
		return false
	for level: String in sim.state.home.terraces:
		for tile in Content.land_tiles(level, sim.state.home.terraces):
			if at(sim, tile).is_empty():
				return true
	return false
