class_name Hanging
extends RefCounted
## What hangs on a wall inside a house. It is a thing like any other, kept on the tile in front of the wall with `turn` for
## which side of that tile, as in Rims: 0 is the wall at the back, then on round to the right. The tile stays free, and each
## side of an inner wall has room for one.
##
## Some things only ever hang. Others stand on the floor as well, and are the same thing either way: on a wall it is called
## hung_ and its usual name, and anywhere else, the satchel too, its usual name. What it shows and its colour stay with it.
## When its wall goes, or gets a window or a door just there, it goes into the satchel (`astray`).

const MARK := "hung_"
const CAN := ["painting", "picture_frame", "large_picture_frame", "harbour_clock", "mirror", "keepsake_shelf", "framed_painting", "paper_lantern"]  ## What stands on a floor and can hang as well.
const ONLY := ["wall_hanging", "wall_lamp", "towel_rail", "curtains", "one_wall_shelf", "three_wall_shelf", "bunch_hook", "coloured_window", "fruit_garland"]  ## What never does anything else.
const LATELY := ["one_wall_shelf", "three_wall_shelf", "bunch_hook", "coloured_window", "fruit_garland"]  ## Those that builds reading up to save_version 4 don't know, so they would take them down. A new one goes in here too.
const HUNG_LATELY := ["hung_paper_lantern"]  ## The same for what stands and can hang.
const OVER := ["curtains"]  ## What hangs over a window in a drawn house, and nowhere else.
const WIDE := 0.92  ## How much of a wall one takes.
const EYE := 1.38  ## How high the middle of most of them is.


static func is_hung(id: String) -> bool:
	return id.begins_with(MARK)


## What it is when it isn't on a wall.
static func of(id: String) -> String:
	return id.trim_prefix(MARK)


static func can(id: String) -> bool:
	return of(id) in CAN


## A second entry for everything that can hang and stand.
static func add_to(objects: Dictionary) -> void:
	for id: String in CAN:
		if objects.has(id):
			var one: Dictionary = objects[id].duplicate()
			for part: String in ["day", "turn", "after", "idea", "try", "about", "short", "or", "parts"]:  # It is learnt, suggested and told of once.
				one.erase(part)
			objects[MARK + id] = one.merged({"id": MARK + id, "found": true, "cost": {}, "size": [1, 1], "tags": objects[id].tags + ["wall"]}, true)
	if objects.has("mirror"):  # Its usual name is that of one on feet.
		objects.hung_mirror.name = "Mirror"


static func give_words(words: Dictionary) -> void:
	for id: String in CAN:
		if words.objects.has(id):
			words.objects[MARK + id] = words.objects[id]
		if words.touches.has(id):
			words.touches[MARK + id] = "look closer" if id == "painting" else words.touches[id]


## 4 for a home with something on a wall or a wall inside, which a build before that would put on the floor or in the satchel, 6 if one of
## LATELY or HUNG_LATELY is among them, or else 1. Read from a file as it is, so nothing in it can be counted on.
static func since(state: Dictionary) -> int:
	var rooms: Array = state.rooms.values() if state.get("rooms") is Dictionary else []
	var out := 1
	for home: Variant in [state.home] + rooms:
		if not (home is Dictionary and home.get("items") is Array):
			continue
		for i: Variant in home.items:
			if not (i is Dictionary and i.get("id") is String):
				continue
			if i.id in LATELY or i.id in HUNG_LATELY:
				return 6
			if is_hung(i.id) or i.id in ONLY or Inner.is_wall(i.id):
				out = 4
	return out


static func is_on_wall(sim: Sim, thing: Dictionary) -> bool:
	return sim.content.layer_of(thing.get("id", "")) == Content.WALL


## What hangs on this side of a tile, or {}.
static func at(sim: Sim, tile: Vector2i, turn: int) -> Dictionary:
	for item: Dictionary in sim.state.home.items:
		if sim.content.layer_of(item.id) == Content.WALL and Sim.tile_of(item) == tile and posmod(int(item.turn), 4) == posmod(turn, 4):
			return item
	return {}


## What kind of wall this side of a tile is, seen from the tile: "wall", "window", "door", "open", or "" for none at all.
static func wall_at(sim: Sim, tile: Vector2i, turn: int) -> String:
	turn = posmod(turn, 4)
	var inner := Inner.kind_at(sim, tile, turn)
	if inner != "":
		return inner
	var level := sim.terrace_of(tile)
	if Content.ROOM_RECTS.has(level):
		var r := Content.rect_of(level)
		if r.has_point(tile + Rims.SIDES[turn]) or Loft.is_deck(sim.state.home):
			return ""
		var side: String = ["back", "right", "front", "left"][turn]
		var across := turn % 2 == 0
		var long := float(r.size.x if across else r.size.y)
		var along := (tile.x - r.position.x if across else tile.y - r.position.y) + 0.5 - long * 0.5
		if turn in [2, 3]:  # Those two are drawn from the other end.
			along = -along
		if side == "right":
			return "door" if Room.DOOR_ROW.has(level) and tile.y - r.position.y == Room.DOOR_ROW[level] else "wall"
		if side == "left" and House.side_door_here(sim) == tile:
			return "door"
		var hole := RoomModels.window_of(side, long)
		return "window" if hole != Vector2.ZERO and absf(along - RoomModels.window_at(side, long).x) < (hole.x + 0.24 + WIDE) * 0.5 else "wall"  # With its frame.
	var line: Array = House.plan(sim).sides.get(Rims.line(tile, turn), [])
	return line[2] if not line.is_empty() and line[0] == tile else ""  # Nothing hangs on the outside.


## What kind of wall this hangs on.
static func wants(id: String) -> String:
	return "window" if id in OVER else "wall"


static func fits(sim: Sim, tile: Vector2i, turn: int, ignore_uid := -1, id := "") -> bool:
	if House.is_stair(sim, tile):
		return false
	var kind := wall_at(sim, tile, turn)
	if wants(id) == "window":
		if kind != "window" or Content.ROOM_RECTS.has(sim.terrace_of(tile)):  # The windows of huts and cottages have their own.
			return false
	elif kind == "door" and Inner.kind_at(sim, tile, turn) != "":  # The same for a doorway inside.
		var piece: Dictionary = Rims.all(sim)[Rims.line(tile, turn)]
		if piece.get("look") is Dictionary and piece.look.get("door", false):
			return false
	elif kind == "door":  # One that is only there because nothing hangs here yet, as when a home is read: it goes elsewhere.
		var square := House.at(sim, tile)
		if square.is_empty() or square.sides.get(str(posmod(turn, 4)), "") != "" or House.is_window(tile):
			return false
	elif kind != "wall":
		return false
	var there := at(sim, tile, turn)
	return there.is_empty() or int(there.uid) == ignore_uid


## Every free place on a wall, as [tile, side].
static func places(sim: Sim, ignore_uid := -1, id := "") -> Array:
	var tiles := []
	if Content.ROOM_RECTS.has(sim.state.home.terraces[0]):
		tiles = sim.tiles_of(sim.state.home.terraces[0])
	else:
		for room: Array in House.plan(sim).rooms:
			tiles.append_array(room)
	var out := []
	for tile: Vector2i in tiles:
		for turn in 4:
			if wall_at(sim, tile, turn) == wants(id) and fits(sim, tile, turn, ignore_uid, id):
				out.append([tile, turn])
	return out


## The sides of tiles that something hangs on, {[tile, side]: what kind of wall it wants}. Such a wall doesn't get a door by itself (core/house.gd).
static func all(sim: Sim) -> Dictionary:
	var out := {}
	for item: Dictionary in sim.state.home.items:
		if item.has("tile") and sim.content.layer_of(item.id) == Content.WALL:
			out[[Sim.tile_of(item), posmod(int(item.turn), 4)]] = wants(item.id)
	return out


## Whatever hangs where there is no wall any more.
static func astray(sim: Sim) -> Array:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return sim.content.layer_of(i.id) == Content.WALL and (wall_at(sim, Sim.tile_of(i), int(i.turn)) != wants(i.id) or House.is_stair(sim, Sim.tile_of(i))))


## Hangs all of this at once, in a home that is being read and where everything else stands already. One after another won't
## do: a wall only keeps free of a door by itself because of what hangs on it. Returns what can't stay, which has no wall there.
static func hang_all(rules: Sim, things: Array) -> Array:
	var gone := []
	for thing: Dictionary in things:
		if at(rules, Sim.tile_of(thing), int(thing.turn)).is_empty():
			rules.state.home.items.append(thing)
		else:
			gone.append(thing)
	House.forget()
	var loose := astray(rules)
	while not loose.is_empty():  # Without it another wall may get the door, so look again.
		gone.append_array(loose)
		rules.state.home.items = rules.state.home.items.filter(func(i: Dictionary) -> bool: return not loose.any(func(l: Dictionary) -> bool: return is_same(l, i)))
		House.forget()
		loose = astray(rules)
	return gone
