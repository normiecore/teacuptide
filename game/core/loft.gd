class_name Loft
extends RefCounted
## The room upstairs in a cottage. It comes in stages (core/stages.gd): the cottage itself, posts and beams, a floor with
## stairs up to it, walls, and a roof. From the floor on it is a room like the one below (core/rooms.gd), saved in
## state.rooms under that one's number and UP more, with `built` for how far the cottage has got: it is an open deck until
## there are walls. `stair` is the tile the stairs stand on, the same in both rooms but for where their floors lie, so that
## they come up just above where they start. Nothing else can stand there.

const HOUSE := "cottage"
const LEVEL := "room_loft"
const UP := 10
enum { COTTAGE = 1, POSTS, FLOOR, WALLS, ROOF }


static func built(house: Dictionary) -> int:
	return clampi(int(house.built), COTTAGE, ROOF) if house.get("id", "") == HOUSE and Mend.is_number(house.get("built")) else COTTAGE


## The number of the room above this one, and of the one below.
static func above(n: int) -> int:
	return n + UP


static func is_above(n: int) -> bool:
	return n > UP


static func below(n: int) -> int:
	return n - UP if is_above(n) else n


static func is_loft(room: Dictionary) -> bool:
	return _level(room) == LEVEL


## A floor and a rail so far, with the sky over it.
static func is_deck(room: Dictionary) -> bool:
	return is_loft(room) and int(room.get("built", ROOF)) < WALLS


static func has_loft(sim: Sim, house: Dictionary) -> bool:
	return Rooms.has_room(house) and Rooms.all(sim).has(str(above(int(house.room))))


## The tile of the stairs in the room somebody is in, or null.
static func stair(room: Dictionary) -> Variant:
	var at: Variant = room.get("stair")
	if not at is Array or at.size() != 2 or not at.all(Mend.is_number) or not Content.ROOM_RECTS.has(_level(room)):
		return null
	var tile := Vector2i(int(at[0]), int(at[1]))
	return tile if Content.rect_of(room.terraces[0]).has_point(tile) else null


## Which floor it is, or "" where a save is damaged.
static func _level(room: Dictionary) -> String:
	var levels: Variant = room.get("terraces")
	return levels[0] if levels is Array and levels.size() == 1 and levels[0] is String else ""


## From a tile of one floor to the same place on the other.
static func other_floor(room: Dictionary, tile: Vector2i) -> Vector2i:
	var from := Content.rect_of(room.terraces[0]).position
	return tile - from + Content.rect_of(Rooms.LEVELS[HOUSE] if is_loft(room) else LEVEL).position


# --- Going up -----------------------------------------------------------------------------------------------------------


## Why the next stage can't be finished yet, or "": the stairs need a square of floor to stand on ("stairs"), and there may
## be as many rooms as there can be ("rooms").
static func stops(sim: Sim, house: Dictionary) -> String:
	if house.get("id", "") != HOUSE or built(house) != POSTS:
		return ""
	var n := Rooms.number_of(sim, house)
	if n == 0:
		return "rooms"
	return "" if best_place(sim, Rooms.all(sim)[str(n)]) != null else "stairs"


## The room above is what the stage of the cottage says, and is there from its floor on. Whatever is missing is made, so this
## can be asked at any time. Returns whether anything changed.
static func raise(sim: Sim, house: Dictionary) -> bool:
	var far := built(house)
	if far < FLOOR:
		return false
	var n := Rooms.number_of(sim, house)
	if n == 0:
		return false
	var room: Dictionary = Rooms.all(sim)[str(n)]
	var key := str(above(n))
	var changed := false
	if stair(room) == null:
		var tile: Variant = best_place(sim, room)
		if tile == null:  # Only in a home that was damaged. What stands there goes into the satchel.
			tile = Content.rect_of(room.terraces[0]).position
			_clear(sim, room, tile)
		room.stair = [tile.x, tile.y]
		changed = true
	if not Rooms.all(sim).get(key) is Dictionary:
		Rooms.all(sim)[key] = {"items": [], "plants": [], "terraces": [LEVEL], "next_uid": 1, "style": int(room.get("style", 0))}
		changed = true
	var loft: Dictionary = Rooms.all(sim)[key]
	if not is_loft(loft):
		loft.terraces = [LEVEL]
		changed = true
	var top := other_floor(room, stair(room))
	if stair(loft) != top:
		loft.stair = [top.x, top.y]
		changed = true
	if not Mend.is_number(loft.get("built")) or int(loft.built) != far:
		loft.built = far
		changed = true
	if changed:
		House.forget()
		sim.dirty = true
	return changed


static func _clear(sim: Sim, room: Dictionary, tile: Vector2i) -> void:
	for item: Dictionary in room.items.duplicate():
		if item.has("tile") and tile in sim.cells(item.id, Sim.tile_of(item), int(item.get("turn", 0))) and sim.content.layer_of(item.id) != Content.RIM:
			sim.put_away(item, room)
	for plant: Dictionary in room.plants.duplicate():
		if Sim.tile_of(plant) == tile:
			sim.state.bag.seeds[plant.id] = int(sim.state.bag.seeds.get(plant.id, 0)) + 1
			room.plants.erase(plant)


# --- Where the stairs stand ---------------------------------------------------------------------------------------------


## Whether they could stand on this tile of a room: nothing is there, nothing hangs beside it, somebody can get to them, and
## they shut nobody off from the rest of the floor.
static func can_stand(sim: Sim, room: Dictionary, tile: Vector2i, rules: Sim = null) -> bool:
	if not Content.rect_of(room.terraces[0]).has_point(tile) or tile == Room.door_of(room.terraces[0]):
		return false
	if is_same(sim.side_door.get("room"), room) and tile == sim.side_door.tile:
		return false
	if rules == null:
		rules = _asking(sim, room)
	if not rules.item_at(tile).is_empty() or not rules.item_at(tile, true).is_empty() or not rules.plant_at(tile).is_empty():
		return false
	if room.items.any(func(i: Dictionary) -> bool: return sim.content.layer_of(i.id) == Content.WALL and Sim.tile_of(i) == tile):
		return false
	var from: Vector2i = Room.door_of(room.terraces[0]) if not is_loft(room) else tile
	var before := _reach(rules, from, Vector2i.MAX)
	var after := _reach(rules, from, tile) if from != tile else before
	return after.size() >= before.size() - int(before.has(tile) and from != tile) and Rims.SIDES.any(func(way: Vector2i) -> bool:
		return after.has(tile + way) and House.can_cross(rules, tile + way, -way))


## In a corner at the back if there is room, or else along a wall, or anywhere at all. null if there is no square left.
static func best_place(sim: Sim, room: Dictionary) -> Variant:
	var rules := _asking(sim, room)
	var r := Content.rect_of(room.terraces[0])
	var best: Variant = null
	var least := INF
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			var walls := int(x == r.position.x or x == r.end.x - 1) + int(y == r.position.y or y == r.end.y - 1)
			var worth := (y - r.position.y) * 1.0 + (x - r.position.x) * 0.1 - walls * 6.0
			if worth < least and can_stand(sim, room, Vector2i(x, y), rules):
				least = worth
				best = Vector2i(x, y)
	return best


## They stand here from now on, on both floors. `tile` is on either of them. False if there is no room for them.
static func move(sim: Sim, n: int, tile: Vector2i) -> bool:
	var room: Dictionary = Rooms.all(sim).get(str(below(n)), {})
	var loft: Dictionary = Rooms.all(sim).get(str(above(below(n))), {})
	if room.is_empty() or loft.is_empty():
		return false
	var low := tile if Content.rect_of(room.terraces[0]).has_point(tile) else other_floor(loft, tile)
	var top := other_floor(room, low)
	var was: Variant = stair(room)
	if was == low:
		return true
	if not can_stand(sim, room, low) or not can_stand(sim, loft, top):
		return false
	room.stair = [low.x, low.y]
	loft.stair = [top.x, top.y]
	House.forget()
	sim.dirty = true
	return true


## The rules for one room without its stairs, whether or not somebody is in it.
static func _asking(sim: Sim, room: Dictionary) -> Sim:
	var out := Sim.new(sim.content, 1)
	out.state = {"home": {"terraces": room.terraces, "items": room.items.duplicate(), "plants": room.plants}}
	return out


## The floor that can be walked to from a tile when the stairs stand on `but`.
static func _reach(rules: Sim, from: Vector2i, but: Vector2i) -> Dictionary:
	var out := {from: true}
	var next := [from]
	while not next.is_empty():
		var here: Vector2i = next.pop_back()
		for way: Vector2i in Rims.SIDES:
			var to := here + way
			if not out.has(to) and to != but and rules.terrace_of(to) != "" and rules.is_bare(to) and House.can_cross(rules, here, way):
				out[to] = true
				next.append(to)
	return out


## The save_version that these rooms need: builds from before 26 December 2026 would clear the one upstairs into the satchel.
static func since(state: Dictionary) -> int:
	if state.get("rooms") is Dictionary:
		for n: Variant in state.rooms:
			if str(n).is_valid_int() and is_above(int(str(n))):
				return 6
	return 1
