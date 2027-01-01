class_name House
extends RefCounted
## Rooms, drawn a square at a time with the Build button (play/build_tray.gd). A square has a roof, and walls if it is a
## room rather than a porch. Walls stand on the lines round a room and never inside it, so squares side by side are one
## room, whatever each is made of. Nobody has to think of a way in: a room without a door gets one.
##
## Each square is a thing in state.home.items on a layer of its own: {id: "house", wall, roof, sides, back, roof_back}.
## The floor above is squares of the same kind ABOVE tiles further along x, so that whatever goes by tiles works up there
## too. There, a square without walls is a balcony. A floor of two squares or more has stairs, which place themselves:
## `stair` marks the square they come up on, and nothing stands on it or on the one below it.
##
## `wall` is one of WALLS, or "" for a porch or a balcony, and `roof` one of ROOFS. `sides` holds what the player chose for a line,
## {"0" to "3", as in Rims: one of SIDES}. `back` and `roof_back` are what is handed back for the walls and for the roof.

const ID := "house"
const WALLS := ["timber", "stone", "lime", "reed", "shells", "clay", "glazed_nagashi", "glazed_longquan", "glazed_jun", "glazed_kashan", "glazed_hares_fur", "glass"]  ## Shells, clay and glass, and the last two roofs, are of what is found at one place only (core/materials.gd).
const GLAZED := "glazed_"  ## Walls of bricks out of the kiln, each in the glaze of the ware it is called after (data/wares.json).
const ROOFS := ["shingle", "tile", "thatch", "turf", "shell", "copper", "glass"]
const SIDES := ["door", "window", "wall", "open"]
const SINCE := {"shell": 2, "shells": 2, "clay": 2, "glass": 2, "copper": 2, "glazed_nagashi": 6, "glazed_longquan": 6, "glazed_jun": 6, "glazed_kashan": 6, "glazed_hares_fur": 6}  ## A wall, roof or side that came after build 20261224.1014, and the save_version it needs: older builds put another in its place.
const INTO := ["house", "front"]  ## Two more, which nobody chooses: where a room stands against a hut or a cottage, a door leads into that, or its own front door opens into the room. Never saved.
const COST := {"timber": {"driftwood": 2}, "stone": {"stone": 2}, "lime": {"driftwood": 1, "stone": 1}, "reed": {"fibre": 2}, "shells": {"shells": 2}, "clay": {"clay": 2}, "glass": {"glass": 2},
	"glazed_nagashi": {"bricks": 4}, "glazed_longquan": {"bricks": 4}, "glazed_jun": {"bricks": 4}, "glazed_kashan": {"bricks": 4}, "glazed_hares_fur": {"bricks": 4}}
const ROOF_COST := {"shingle": {"driftwood": 1}, "tile": {"stone": 1}, "thatch": {"fibre": 2}, "turf": {"fibre": 1}, "shell": {"stone": 1, "fibre": 1}, "copper": {"copper": 1}, "glass": {"glass": 1}}
const BALCONY := "wall_open"  ## To draw with, on the floor above.
const FLOOR := {"driftwood": 1}  ## What a room on the floor above takes besides its walls and roof.
const ABOVE := 100
const REMOVE := "remove_house"
const WHOLE := "whole_house"  ## Takes all of a house down with one touch.
const MOST := 24  ## Squares, for what a phone can draw.
const LATELY := {"flag": Vector2i(1, 1), "photo_line": Vector2i(3, 1), "short_photo_line": Vector2i(2, 1), "long_photo_line": Vector2i(4, 1), "lighthouse": Vector2i(2, 2), "site_bread_oven": Vector2i(2, 1), "site_cabinet": Vector2i(2, 1),
	"site_storehouse": Vector2i(2, 2), "site_saw_bench": Vector2i(2, 1), "site_kiln": Vector2i(1, 1), "site_rope_walk": Vector2i(3, 1), "site_water_wheel": Vector2i(2, 2)}  ## What could stand under no roof up to build 20261224.1915, and how large it is.
const OUT_TO := 4  ## Tiles a plant goes at most to make way for a room.
const TALL := 2.31  ## Higher than this and it would come out of the roof, so it is drawn smaller there.

static var _plan := {}
static var _stood := 0  ## Where everything was when things were last looked at, as one number.
static var _floors := {}  ## Tiles of the floor above.
static var _floors_of: Array = []
static var _solid := {}  ## Tile to what stands there, while a plan is worked out. Looking through everything for each line took longer than all the rest.
static var _flat := {}  ## And to what lies flat there.
static var _stairs := {}  ## Those of the plan that is being worked out.
static var _plan_of: Array = []
static var _heights := {}  ## Of each kind of thing.


static func is_house(item: Dictionary) -> bool:
	return item.get("id", "") == ID


## Whether this is something to draw a house with: "wall_timber+thatch" (the roof is for squares that have none yet),
## "roof_tile" or REMOVE.
static func is_ours(what: String) -> bool:
	return what == REMOVE or what.begins_with("wall_") or what.begins_with("roof_")


static func is_glazed(wall: String) -> bool:
	return wall.begins_with(GLAZED)


## The walls there are to choose from: all of them from the start, except that glazed ones wait for the first bricks, and each
## for its own glaze to be known at the wheel.
static func walls(sim: Sim) -> Array:
	var glazes := []
	if sim.seen("made:bricks"):
		for kind: Dictionary in Wares.known(sim):
			glazes.append_array(kind.wares.map(func(ware: Dictionary) -> String: return GLAZED + ware.id))
	return WALLS.filter(func(wall: String) -> bool: return not is_glazed(wall) or wall in glazes)


static func is_up(tile: Vector2i) -> bool:
	return tile.x > ABOVE / 2


static func up(tile: Vector2i) -> Vector2i:
	return tile + Vector2i(ABOVE, 0)


static func down(tile: Vector2i) -> Vector2i:
	return tile - Vector2i(ABOVE, 0) if is_up(tile) else tile


## Which level a tile of the floor above is on, whether or not there is any floor.
static func level_up(tile: Vector2i, open := []) -> String:
	var under := down(tile)
	for id: String in open + Content.TERRACE_RECTS.keys():
		if Content.has_tile(id, under):
			return "above_" + id
	var level := Content.land_level(under, open)
	return "above_" + level if level != "" else ""


## The tiles of the floor above, {tile: true}. The rest of the plan needs to know them first.
static func floors(sim: Sim) -> Dictionary:
	var items: Array = sim.state.home.items
	var newest: int = 0 if items.is_empty() else int(items[-1].get("uid", 0))
	if _floors_of.is_empty() or not is_same(_floors_of[0], items) or _floors_of[1] != items.size() or _floors_of[2] != newest:
		_floors = {}
		for item: Dictionary in items:
			if item.id == ID and item.has("tile") and item.has("wall") and is_up(Sim.tile_of(item)):
				_floors[Sim.tile_of(item)] = true
		_floors_of = [items, items.size(), newest]
	return _floors


## Where the stairs on this tile lead, or the tile itself if there are none.
static func other_end(sim: Sim, tile: Vector2i) -> Vector2i:
	return plan(sim).stairs.get(tile, tile)


static func is_stair(sim: Sim, tile: Vector2i) -> bool:
	return plan(sim).stairs.has(tile)


static func cost_of(what: String) -> Dictionary:
	if what.begins_with("roof_"):
		return ROOF_COST[what.trim_prefix("roof_")]
	if what == BALCONY:
		return {"driftwood": 2}
	if not what.begins_with("wall_"):
		return {}
	var out: Dictionary = COST[what.trim_prefix("wall_").get_slice("+", 0)].duplicate()
	_sum(out, ROOF_COST[what.get_slice("+", 1)])
	return out


static func at(sim: Sim, tile: Vector2i) -> Dictionary:
	return map(sim).get(tile, {})


## Every square by its tile.
static func map(sim: Sim) -> Dictionary:
	return plan(sim).tiles


## Something it depends on has changed without anything coming or going.
static func forget() -> void:
	_plan_of = []
	_floors_of = []


## Forgets what stands only if something has moved. Homes are gone through once a second, and mostly nothing has. Returns whether it did.
static func look_again(sim: Sim) -> bool:
	var all := []
	for thing: Dictionary in sim.state.home.items:
		all.append(thing.uid)
		all.append(thing.id)
		all.append(thing.tile)
		all.append(thing.turn)
	for plant: Dictionary in sim.state.home.plants:
		all.append(plant.tile)
	var now := hash(all)
	if now == _stood:
		return false
	_stood = now
	forget()
	return true


## What stands: {tiles: tile to square, rooms: [tiles of each], roofs: [tiles under each], sides: line to [tile, side,
## what], inner: line to "wall" or "door" for the walls inside (core/inner.gd), stops: the lines nobody walks through, stairs: tile to tile, both ways,
## joins: the uid of a hut or a cottage to [tile, side, kind], where a room leads into it}. Asked many times a frame, so it is only worked out again when needed.
static func plan(sim: Sim) -> Dictionary:
	var items: Array = sim.state.home.items
	var newest: int = 0 if items.is_empty() else int(items[-1].get("uid", 0))
	if _plan_of.is_empty() or not is_same(_plan_of[0], items) or _plan_of[1] != items.size() or _plan_of[2] != newest:
		_plan = _work_out(sim)
		_plan_of = [items, items.size(), newest]
	return _plan


static func _work_out(sim: Sim) -> Dictionary:
	var tiles := {}
	for item: Dictionary in sim.state.home.items:
		if item.id == ID and item.has("tile") and item.has("wall"):
			tiles[Sim.tile_of(item)] = item
	var out := {"tiles": tiles, "rooms": [], "roofs": [], "sides": {}, "stops": {}, "stairs": {}, "inner": {}, "joins": {}}
	_stairs = out.stairs
	if tiles.is_empty():
		var level: String = sim.state.home.terraces[0] if sim.state.home.get("terraces") else ""
		if Content.ROOM_RECTS.has(level):  # A hut or a cottage has walls of its own, and only what is put up inside it is known here.
			var stair: Variant = Loft.stair(sim.state.home)
			if stair != null:
				out.stairs[stair] = stair  # They lead to another room, not to another tile.
			var doors := {stair if level == Loft.LEVEL and stair != null else Room.door_of(level): true}
			if side_door_here(sim) != null:
				doors[side_door_here(sim)] = true
			_with_inner(out, Inner.work_out(sim, [sim.tiles_of(level)], doors))
		return out
	var there := sim.standing()
	_solid = there[0]
	_flat = there[1]
	out.roofs = _joined(sim, tiles.keys().filter(func(t: Vector2i) -> bool: return not is_up(t)))
	for above: Array in _joined(sim, floors(sim).keys()):
		var to: Variant = _best_stair(tiles, above)
		if to != null:
			out.stairs[to] = down(to)
			out.stairs[down(to)] = to
	out.rooms = _joined(sim, tiles.keys().filter(func(t: Vector2i) -> bool: return tiles[t].wall != ""))
	var rims := Rims.all(sim)
	for line: Vector3i in rims.keys():
		if Inner.is_wall(rims[line].id):
			rims.erase(line)
	var ways := {}
	for t: Vector2i in out.stairs:
		if is_up(t):
			ways[t] = true
	var hung := Hanging.all(sim)
	var met := {}  # Houses that have been joined to a room. One door is enough for each.
	for room: Array in out.rooms:
		var lines := []
		for t: Vector2i in room:
			for side in 4:
				if t + Rims.SIDES[side] not in room:
					var kind: String = tiles[t].get("sides", {}).get(str(side), "")
					if rims.has(Rims.line(t, side)) or _goes_through(t, side):
						kind = "open"  # A bench half out of the room, or a fence that was there first.
					elif kind == "" and hung.has([t, side]):
						kind = hung[[t, side]]
					lines.append([t, side, kind])
		_join(sim, out, lines, met)
		if not lines.any(func(l: Array) -> bool: return l[2] in ["door", "open"] and is_way_out(sim, l[0], l[1])):
			var way := _best_way_out(sim, lines, room)
			if way >= 0:
				lines[way][2] = "door"
		for l: Array in lines:
			if l[2] == "":
				l[2] = "window" if is_window(l[0]) else "wall"
			var line := Rims.line(l[0], l[1])
			out.sides[line] = l
			if l[2] in ["wall", "window"] + INTO:
				out.stops[line] = true
			elif not is_up(l[0]):
				ways[l[0]] = true
	_with_inner(out, Inner.work_out(sim, out.rooms, ways))
	return out


## Where a room stands against a hut or a cottage, one of its lines leads into that. It is before the front door of the house
## if the room goes round that, or else in the middle of the side they share. A door that the player has put there instead
## counts first, and where they want a wall it stays a wall.
static func _join(sim: Sim, out: Dictionary, lines: Array, met: Dictionary) -> void:
	var best := {}
	for i in lines.size():
		var t: Vector2i = lines[i][0]
		var beyond: Vector2i = t + Rims.SIDES[lines[i][1]]
		var house: Dictionary = _solid.get(beyond, {})
		if house.get("id", "") not in Rooms.TOO_BIG or is_up(t) or met.has(int(house.uid)) or sim.terrace_of(beyond) != sim.terrace_of(t) or not _is_free(sim, t):
			continue
		var chosen: bool = lines[i][2] == "door"
		var front := t == front_of(sim, house)
		var size := sim.content.size_of(house.id, int(house.turn))
		var worth := (Vector2(beyond - Sim.tile_of(house)) - Vector2(size - Vector2i.ONE) * 0.5).length() - 100.0 * float(chosen) - 50.0 * float(front) + 0.01 * i
		if worth < best.get(int(house.uid), [INF])[0]:
			best[int(house.uid)] = [worth, i, front]
	for uid: int in best:
		met[uid] = true
		var line: Array = lines[best[uid][1]]
		if line[2] in ["", "door"]:
			line[2] = INTO[int(best[uid][2])]
			out.joins[uid] = line


## The tile before the front door of a hut or a cottage.
static func front_of(sim: Sim, house: Dictionary) -> Vector2i:
	var turn := posmod(int(house.turn), 4)
	var size := Vector2(sim.content.size_of(house.id, 0))
	var out := Vector2(BuildModels.DOORS[house.id].x, size.y * 0.5 + 0.5)
	for i in turn:
		out = Vector2(-out.y, out.x)
	var middle := Vector2(Sim.tile_of(house)) + Vector2(sim.content.size_of(house.id, turn)) * 0.5
	return Vector2i((middle + out).floor())


## Where the second door is in the room of a hut or a cottage that a drawn room leads into: the tile before it, by its wall on
## the left. null if there is none, or if something stands or hangs wherever it could be. To be asked in the garden. A friend's phone
## says which `room` it is, as it keeps them elsewhere.
static func side_door(sim: Sim, house: Dictionary, room := {}) -> Variant:
	if plan(sim).joins.get(int(house.get("uid", -1)), ["", 0, ""])[2] != INTO[0]:
		return null
	if room.is_empty() and Rooms.has_room(house):
		room = Rooms.all(sim).get(str(int(house.room)), {})
	if room.is_empty():
		return null
	var r := Content.rect_of(room.terraces[0])
	for y: int in [r.end.y - 1, r.position.y]:  # The window is between them.
		var tile := Vector2i(r.position.x, y)
		if tile != Loft.stair(room) and not room.items.any(func(i: Dictionary) -> bool:
				return sim.content.layer_of(i.id) == Content.SOLID and tile in sim.cells(i.id, Sim.tile_of(i), int(i.turn)) \
						or sim.content.layer_of(i.id) == Content.WALL and Sim.tile_of(i) == tile and posmod(int(i.turn), 4) == 3):
			return tile
	return null


## The same for the room somebody is in, as it was when they came in.
static func side_door_here(sim: Sim) -> Variant:
	return sim.side_door.tile if is_same(sim.side_door.get("room"), sim.state.home) else null


static func _with_inner(out: Dictionary, inner: Dictionary) -> void:
	out.inner = inner
	for line: Vector3i in inner:
		if inner[line] == "wall":
			out.stops[line] = true


## Whether there is nothing but the floor that a room comes with on this tile: no ground was drawn there and nothing grows.
static func is_bare(sim: Sim, tile: Vector2i) -> bool:
	return not is_up(tile) and at(sim, tile).get("wall", "") != "" and Groundwork.at(sim, tile).is_empty() and Land.at(sim, tile).get("id") != Land.BOARDS \
			and (sim.plant_at(tile).is_empty() or not sim.item_at(tile).is_empty())


## Whether something grows in the floor of a room. It has a bed let into the boards (HouseView), and not a square of the lawn.
static func is_bed(sim: Sim, tile: Vector2i) -> bool:
	return is_room(sim, tile) and not is_up(tile) and Groundwork.at(sim, tile).is_empty() and Land.at(sim, tile).get("id") != Land.BOARDS \
			and not sim.plant_at(tile).is_empty() and sim.item_at(tile).is_empty()


## Whether there are walls round this tile, and not only a roof on posts.
static func is_room(sim: Sim, tile: Vector2i) -> bool:
	return at(sim, tile).get("wall", "") != ""


## What grew where a room has just been drawn goes out into the garden: {moves, stow}, as core/layouts.gd carries it out. It
## goes to bare lawn nearby, or into the satchel as it is if there is none. What is in a pot stays, and so does everything
## that was meant to be there: under glass, and on ground that somebody has drawn.
static func moves_out(sim: Sim, tiles: Array) -> Dictionary:
	var out := {"moves": [], "stow": []}
	var taken := {}
	for line: Vector3i in ways_in(sim):  # Nor right before a door.
		taken[plan(sim).sides[line][0] + Rims.SIDES[plan(sim).sides[line][1]]] = true
	for plant: Dictionary in sim.state.home.plants:
		var from := Sim.tile_of(plant)
		if from not in tiles or not is_bed(sim, from) or "glass" in [at(sim, from).wall, at(sim, from).roof]:
			continue
		var level := sim.terrace_of(from)
		var best: Variant = null
		var least := OUT_TO * OUT_TO + 1
		for t: Vector2i in sim.tiles_of(level):
			var far := (t - from).length_squared()
			if far < least and not taken.has(t) and at(sim, t).is_empty() and Groundwork.at(sim, t).is_empty() and Land.at(sim, t).get("id") != Land.BOARDS \
					and sim.can_plant(t) and sim.item_at(t).is_empty():
				least = far
				best = t
		if best == null:
			out.stow.append(plant)
		else:
			taken[best] = true
			out.moves.append({"thing": plant, "tile": best, "turn": 0})
	return out


## Whether a wall that nobody has chosen anything for has a window on this tile.
static func is_window(tile: Vector2i) -> bool:
	return posmod(tile.x + tile.y, 2) == 0


## Where the stairs to a floor come up: where they are, or in a corner at the back with room at both ends.
static func _best_stair(tiles: Dictionary, above: Array) -> Variant:
	if above.size() < 2:
		return null
	var best: Variant = null
	var least := INF
	for t: Vector2i in above:
		if not tiles.has(down(t)) or [t, down(t)].any(func(end: Vector2i) -> bool: return _solid.has(end) or _flat.has(end)):
			continue
		var worth := t.y * 2.0 + (0.0 if Rims.SIDES.filter(func(way: Vector2i) -> bool: return not tiles.has(t + way)).size() > 1 else 5.0) + 0.1 * (t.x - ABOVE) + (8.0 if tiles[t].wall == "" else 0.0)
		if tiles[t].get("stair", false):
			worth -= 100.0
		if worth < least:
			least = worth
			best = t
	return best


## A floor is finished, and from now on its stairs stay where they are.
static func settle(sim: Sim) -> void:
	for t: Vector2i in floors(sim):
		at(sim, t).stair = is_stair(sim, t)


## The stairs come up here from now on. Returns false if there is no room for them.
static func set_stair(sim: Sim, tile: Vector2i) -> bool:
	tile = up(down(tile))
	for above: Array in _joined(sim, floors(sim).keys()):
		if tile in above:
			var was := {}
			for t: Vector2i in above:
				was[t] = at(sim, t).get("stair", false)
				at(sim, t).stair = t == tile
			forget()
			if is_stair(sim, tile):
				sim.dirty = true
				return not was[tile]
			for t: Vector2i in was:
				at(sim, t).stair = was[t]
			forget()
	return false


## Tiles in groups that hang together, each on one level.
static func _joined(sim: Sim, tiles: Array) -> Array:
	var left := {}
	for t: Vector2i in tiles:
		left[t] = sim.terrace_of(t)
	var out := []
	for t: Vector2i in tiles:
		if not left.has(t):
			continue
		var level: String = left[t]
		var group := [t]
		left.erase(t)
		var i := 0
		while i < group.size():
			for way in Rims.SIDES:
				var next: Vector2i = group[i] + way
				if left.get(next, "-") == level:
					left.erase(next)
					group.append(next)
			i += 1
		out.append(group)
	return out


static func _goes_through(tile: Vector2i, side: int) -> bool:
	return _solid.has(tile) and _solid.has(tile + Rims.SIDES[side]) and is_same(_solid[tile], _solid[tile + Rims.SIDES[side]])


## Whether somebody could step out over this line.
static func is_way_out(sim: Sim, tile: Vector2i, side: int) -> bool:
	var to: Vector2i = tile + Rims.SIDES[side]
	return sim.terrace_of(to) == sim.terrace_of(tile) and _is_free(sim, tile) and _is_free(sim, to)


static func _is_free(sim: Sim, tile: Vector2i) -> bool:
	return not _solid.has(tile) and not Groundwork.is_wet(sim, tile) and not _stairs.has(tile)


## Where a door goes by itself: to a path if there is one, else to the front, and in the middle of its wall.
static func _best_way_out(sim: Sim, lines: Array, room: Array) -> int:
	var middle := Vector2.ZERO
	for t: Vector2i in room:
		middle += Vector2(t) / room.size()
	var best := -1
	var least := INF
	for i in lines.size():
		var t: Vector2i = lines[i][0]
		var side: int = lines[i][1]
		if lines[i][2] != "" or not is_way_out(sim, t, side):
			continue
		var off := (Vector2(t) - middle).abs()
		var worth: float = [6.0, 1.5, 0.0, 3.0][side] + (off.x if side % 2 == 0 else off.y) + 0.01 * t.x
		if _flat.has(t + Rims.SIDES[side]):
			worth -= 10.0
		if worth < least:
			least = worth
			best = i
	if best < 0:  # The player has filled every line, and one of them has to give.
		for i in lines.size():
			if is_way_out(sim, lines[i][0], lines[i][1]):
				return i
	return best


## Whether a step goes through no wall. Round a corner both ways must be open.
static func can_cross(sim: Sim, from: Vector2i, d: Vector2i) -> bool:
	var stops: Dictionary = plan(sim).stops
	if stops.is_empty() or d == Vector2i.ZERO:
		return true
	if d.x == 0 or d.y == 0:
		return not stops.has(Rims.line(from, Rims.SIDES.find(d)))
	var x := Vector2i(d.x, 0)
	var y := Vector2i(0, d.y)
	return not (stops.has(Rims.line(from, Rims.SIDES.find(x))) or stops.has(Rims.line(from, Rims.SIDES.find(y)))
			or stops.has(Rims.line(from + x, Rims.SIDES.find(y))) or stops.has(Rims.line(from + y, Rims.SIDES.find(x))))


## Whether something on these tiles would stand half in a room and half out, where the wall would have to make way.
static func is_across(sim: Sim, cells: Array[Vector2i]) -> bool:
	var lines: Dictionary = plan(sim).sides
	if lines.is_empty() or cells.size() < 2:
		return false
	return cells.any(func(t: Vector2i) -> bool:
		return [1, 2].any(func(side: int) -> bool: return t + Rims.SIDES[side] in cells and lines.has(Rims.line(t, side))))


## The tiles under the same roof as this one.
static func under_with(sim: Sim, tile: Vector2i) -> Array:
	for group: Array in plan(sim).roofs:
		if tile in group:
			return group
	return []


## Whether two squares of the floor above hang together.
static func is_same_floor(sim: Sim, a: Vector2i, b: Vector2i) -> bool:
	return _joined(sim, floors(sim).keys()).any(func(f: Array) -> bool: return a in f and b in f)


## Floors whose stairs have no room, or not where they were put. When a home is opened, rooms come before what stands in them,
## so they would come up there again, and what stands there would go to the satchel.
static func with_stairs_astray(sim: Sim) -> Array:
	return _joined(sim, floors(sim).keys()).filter(func(f: Array) -> bool:
		var put := f.filter(func(t: Vector2i) -> bool: return at(sim, t).get("stair", false))
		return f.size() > 1 and not (f if put.is_empty() else put).any(func(t: Vector2i) -> bool: return is_stair(sim, t)))


# --- Drawing --------------------------------------------------------------------------------------------------------


static func fits(sim: Sim, tile: Vector2i, ignore_uid := -1) -> bool:
	if is_up(tile):
		var here := at(sim, tile)
		return not at(sim, down(tile)).is_empty() and (here.is_empty() or int(here.uid) == ignore_uid)
	var level := sim.terrace_of(tile)
	var there := at(sim, tile)
	return level != "" and not Content.ROOM_RECTS.has(level) and (there.is_empty() or int(there.uid) == ignore_uid) and not is_too_big(sim.item_at(tile).get("id", "")) and not Groundwork.is_wet(sim, tile)


static func is_too_big(id: String) -> bool:
	return Sites.of(id) in Rooms.TOO_BIG + Rooms.OUTDOORS


## How large a thing is drawn: 1, or less for what would come out through the roof over it.
static func scale_under(sim: Sim, item: Dictionary) -> float:
	if not _heights.has(item.id):
		_heights[item.id] = ObjectModels.height(item.id)
	var high: float = _heights[item.id] if not item.has("built") else ObjectModels.height_of(item)
	if high <= TALL:
		return 1.0
	for cell in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
		if has_roof(sim, cell):
			return TALL / high
	return 1.0


## A balcony is the one square of a house with the sky over it.
static func has_roof(sim: Sim, tile: Vector2i) -> bool:
	var square := at(sim, tile)
	return not square.is_empty() and not (is_up(tile) and square.wall == "")


## Makes one square of this, as Groundwork.change() does, and with the same answers. "tall" is for a hut or a cottage in
## the way, "wet" for a pond, "many" when there is as much house as there can be,
## "under" for a floor with no room below it, "above" for a room with a floor on top, "stairs" when they have no room, and
## "full" for a floor that something stands on.
static func change(sim: Sim, what: String, tile: Vector2i, now: float) -> String:
	var there := at(sim, tile)
	if what == REMOVE:
		if there.is_empty():
			return "same"
		if is_up(tile) and not (sim.is_bare(tile) and sim.item_at(tile, true).is_empty() and Rims.of(sim, tile).is_empty()):
			return "full"
		if not is_up(tile) and not at(sim, up(tile)).is_empty():
			return "above"
		if is_up(tile) and _loses_stairs(sim, there):
			return "stairs"
		take_down(sim, there)
		return ""
	var high := is_up(tile)
	if high and there.is_empty() and not fits(sim, tile):
		return "under"
	if not high and what == BALCONY:
		return "same"
	var level := sim.terrace_of(tile)
	if not high and level == "" or Content.ROOM_RECTS.has(level):
		return "out" if Land.level_at(sim, tile) == "" else "bare"
	if there.is_empty() and not fits(sim, tile):
		return "wet" if not high and Groundwork.is_wet(sim, tile) else "tall"
	if there.is_empty() and map(sim).size() >= Grown.houses(sim.state.home.terraces):
		return "many"
	var wall: String = there.get("wall", "")
	var roof: String = there.get("roof", "")
	if what.begins_with("roof_"):
		roof = what.trim_prefix("roof_")
		if there.is_empty() and high or high and wall == "":
			return "same"
	elif what == BALCONY:
		wall = ""
		roof = ROOFS[0]
	else:
		wall = what.trim_prefix("wall_").get_slice("+", 0)
		if roof == "" or high and there.wall == "":
			roof = _roof_beside(sim, tile, what.get_slice("+", 1))
	if not there.is_empty() and wall == there.wall and roof == there.roof:
		return "same"
	var back: Dictionary = there.get("back", {})
	if there.is_empty() or wall != there.wall:
		back = cost_of(BALCONY) if high and wall == "" else COST.get(wall, {}).duplicate()
		if high and wall != "":
			_sum(back, FLOOR)
	var roof_back: Dictionary = there.get("roof_back", {})
	if there.is_empty() or roof != there.roof or high and wall != "" and there.wall == "":
		roof_back = ROOF_COST[roof].duplicate()
	if high and wall == "":
		roof_back = {}
	var needs := {}
	_sum(needs, back)
	_sum(needs, roof_back)
	_sum(needs, there.get("back", {}), -1)
	_sum(needs, there.get("roof_back", {}), -1)
	var purse: Dictionary = sim.state.bag.materials
	for id: String in needs:
		if int(purse.get(id, 0)) < int(needs[id]):
			return "short"
	if there.is_empty() and high:  # Tried first, because the stairs may need the very square that something stands on.
		var trial := Groundwork._new(sim, ID, tile, now)
		trial.merge({"wall": wall, "roof": roof, "sides": {}})
		forget()
		var wants := _joined(sim, floors(sim).keys()).any(func(f: Array) -> bool: return tile in f and f.size() > 1 and not f.any(func(t: Vector2i) -> bool: return is_stair(sim, t)))
		sim.state.home.items.pop_back()
		forget()
		if wants:
			return "stairs"
	for id: String in needs:
		purse[id] = int(purse.get(id, 0)) - int(needs[id])
	if there.is_empty():
		there = Groundwork._new(sim, ID, tile, now)
		there.sides = {}
	there.merge({"wall": wall, "roof": roof, "back": back, "roof_back": roof_back}, true)
	forget()
	sim.dirty = true
	return ""


## Whether what is left of a floor would have nowhere for its stairs without this square. Tried and put back.
static func _loses_stairs(sim: Sim, square: Dictionary) -> bool:
	var tile := Sim.tile_of(square)
	var beside := Rims.SIDES.map(func(way: Vector2i) -> Vector2i: return tile + way)
	var is_shut := func(f: Array) -> bool: return f.size() > 1 and not f.any(func(t: Vector2i) -> bool: return is_stair(sim, t))
	if _joined(sim, floors(sim).keys()).any(func(f: Array) -> bool: return tile in f and is_shut.call(f)):  # It has none now either.
		return false
	var items: Array = sim.state.home.items
	var i := items.find_custom(func(item: Dictionary) -> bool: return is_same(item, square))
	items.remove_at(i)
	forget()
	var out := _joined(sim, floors(sim).keys()).any(func(f: Array) -> bool: return f.any(func(t: Vector2i) -> bool: return t in beside) and is_shut.call(f))
	items.insert(i, square)
	forget()
	return out


## A room that grows keeps its roof.
static func _roof_beside(sim: Sim, tile: Vector2i, otherwise: String) -> String:
	for way in Rims.SIDES:
		var next := at(sim, tile + way)
		if not next.is_empty() and (next.wall != "" or not is_up(tile)) and (is_up(tile) or sim.terrace_of(tile + way) == sim.terrace_of(tile)):
			return next.roof
	return otherwise if otherwise in ROOFS else ROOFS[0]


static func take_down(sim: Sim, square: Dictionary) -> void:
	for i in sim.state.home.items.size():
		if is_same(sim.state.home.items[i], square):
			sim.state.home.items.remove_at(i)
			break
	Groundwork.hand_back(sim.state, square)
	forget()
	sim.dirty = true


## Every square of the house this tile belongs to, the floor above first, because it stands on the other.
static func whole(sim: Sim, tile: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var below := under_with(sim, down(tile))
	for t: Vector2i in below:
		if map(sim).has(up(t)):
			out.append(up(t))
	out.append_array(below)
	return out


## What stands, lies or grows on the floor above in these squares. A plant in a pot goes with the pot.
static func upstairs(sim: Sim, tiles: Array) -> Array:
	var out: Array = sim.state.home.items.filter(func(t: Dictionary) -> bool:
		return not Groundwork.is_drawn(t) and Groups.cells(sim, t).any(func(c: Vector2i) -> bool: return is_up(c) and c in tiles))
	for plant: Dictionary in sim.state.home.plants:
		if is_up(Sim.tile_of(plant)) and Sim.tile_of(plant) in tiles and sim.item_at(Sim.tile_of(plant)).is_empty():
			out.append(plant)
	return out


## What stands on one line of a room: one of SIDES. It costs nothing.
static func set_side(sim: Sim, tile: Vector2i, side: int, kind: String) -> bool:
	var line: Array = plan(sim).sides.get(Rims.line(tile, side), [])
	if line.is_empty() or line[2] == kind or line[2] in INTO and kind == "door":
		return false
	var square := at(sim, line[0])
	if not square.get("sides") is Dictionary:
		square.sides = {}
	var was: Variant = square.sides.get(str(line[1]))
	square.sides[str(line[1])] = kind
	forget()
	var now: String = plan(sim).sides[Rims.line(tile, side)][2]
	if now == kind or now in INTO and kind == "door":
		sim.dirty = true
		return true
	if was == null:  # It can't be that now, and nobody wants it to change by itself some other day.
		square.sides.erase(str(line[1]))
	else:
		square.sides[str(line[1])] = was
	forget()
	return false


## Why a line can't be changed: "across" if something goes through it or lies along it, "only" for the only way in, or "" if
## it is like that already.
static func why_side(sim: Sim, tile: Vector2i, side: int, kind: String) -> String:
	var line: Array = plan(sim).sides.get(Rims.line(tile, side), [])
	if line.is_empty() or line[2] == kind or line[2] in INTO and kind == "door":
		return ""
	return "across" if Rims.all(sim).has(Rims.line(tile, side)) or _goes_through(line[0], line[1]) else "only"


## The lines somebody can come in or out by.
static func ways_in(sim: Sim) -> Array:
	var sides: Dictionary = plan(sim).sides
	return sides.keys().filter(func(l: Vector3i) -> bool: return sides[l][2] == "door")


static func _sum(into: Dictionary, more: Dictionary, times := 1) -> void:
	for id: String in more:
		into[id] = int(into.get(id, 0)) + int(more[id]) * times


## The save_version that a home with this square in it needs. See SaveFile.version_of().
static func version_of(item: Dictionary) -> int:
	var out := 1
	if item.get("tile") is Array and item.tile.size() == 2 and item.tile.all(Mend.is_number) and is_up(Sim.tile_of(item)):
		out = 2
	for made: Variant in [item.get("wall"), item.get("roof")] + (item.sides.values() if item.get("sides") is Dictionary else []):
		out = maxi(out, int(SINCE.get(made, 1)))
	return out


## 3 for a home with something in a house that builds up to 20261224.1915 would put in the satchel, or else 1. Read from a file
## as it is, so nothing in it can be counted on.
static func stands_since(state: Dictionary) -> int:
	var squares := {}
	var things := []
	for item: Variant in state.home.get("items", []):
		if not item is Dictionary or not item.get("id") is String or not item.get("tile") is Array or item.tile.size() != 2 or not item.tile.all(Mend.is_number):
			continue
		var tile := Sim.tile_of(item)
		if is_house(item):
			squares[tile] = true
		elif item.id in Rims.IDS and is_up(tile):
			return 3
		elif LATELY.has(item.id):
			things.append(item)
	for item: Dictionary in things:
		var size: Vector2i = LATELY[item.id]
		if Mend.is_number(item.get("turn")) and int(item.turn) % 2:
			size = Vector2i(size.y, size.x)
		for x in size.x:
			for y in size.y:
				if squares.has(Sim.tile_of(item) + Vector2i(x, y)):
					return 3
	for room: Variant in state.rooms.values() if state.get("rooms") is Dictionary else []:
		if room is Dictionary and room.get("items") is Array and room.items.any(func(i: Variant) -> bool: return i is Dictionary and i.get("id") in Rims.IDS):
			return 3
	return 1


## A square as it was read from a file, made whole.
static func mend(item: Dictionary) -> bool:
	var sound: bool = item.get("wall") is String and (item.wall == "" or item.wall in WALLS) and item.get("roof") in ROOFS and item.get("sides") is Dictionary
	if not item.get("wall") is String or item.wall != "" and item.wall not in WALLS:
		item.wall = WALLS[0]
	if item.get("roof") not in ROOFS:
		item.roof = ROOFS[0]
	if not item.get("sides") is Dictionary:
		item.sides = {}
	if item.has("stair") and not item.stair is bool:
		item.erase("stair")
		sound = false
	for key: Variant in item.sides.keys():
		if key not in ["0", "1", "2", "3"] or item.sides[key] not in SIDES:
			item.sides.erase(key)
			sound = false
	return sound
