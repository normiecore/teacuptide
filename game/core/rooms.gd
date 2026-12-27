class_name Rooms
extends RefCounted
## The rooms inside the huts and cottages. A house gets its number, `house.room`, the first time somebody goes in, and
## keeps it in the satchel and wherever it is put. The room is saved in state.rooms under that number, and is written like
## state.home: {items, plants, terraces, next_uid}, with "style" for its walls. While the player is in it, it stands in
## place of state.home, so everything that works in the garden works there too, and the garden waits in sim.outdoors.
## The garden's own rules (animals, wonders, more ground) only ever see the garden.

const ROOMS := true  ## False puts back the houses that are only looked into.
const MOST := 4
const LEVELS := {"hut": "room_hut", "cottage": "room_cottage"}  ## Which kind of room each house has.
const STYLES := ["boards", "shells", "cabin"]
const TOO_BIG := ["hut", "cottage"]  ## Nobody can put a house in a house.
const OUTDOORS := [UnderGlass.ID, UnderGlass.HANGING, BathHouse.ID, SailBoat.ID]  ## Nor these, though nobody lives in them.


static func all(sim: Sim) -> Dictionary:
	return sim.state.get("rooms", {})


## Called when a home is opened. Anything that makes no sense is put right, and nothing the player made is lost.
static func ensure(sim: Sim) -> void:
	sim.outdoors = {}
	if not sim.state.get("rooms") is Dictionary:
		sim.state.rooms = {}
	var kinds := {}  # Which kind of house each number belongs to.
	for house: Dictionary in sim.state.home.items + sim.state.bag.stored_items:
		if house.has("room") and (not Mend.is_number(house.room) or kinds.has(str(int(house.room))) or not sim.state.rooms.get(str(int(house.room))) is Dictionary):
			house.erase("room")
		elif house.has("room"):
			kinds[str(int(house.room))] = house.id
			kinds[str(Loft.above(int(house.room)))] = "upstairs"
	var taken := {}
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		taken[int(thing.uid)] = true
	var numbers: Array = sim.state.rooms.keys()
	for n: String in numbers.filter(func(n: String) -> bool: return kinds.get(n) != "upstairs") + numbers.filter(func(n: String) -> bool: return kinds.get(n) == "upstairs"):
		if sim.state.rooms[n] is Dictionary:
			_mend(sim, sim.state.rooms[n], Loft.LEVEL if kinds.get(n) == "upstairs" else LEVELS.get(kinds.get(n), "room_cottage"), taken)
		else:
			sim.state.rooms.erase(n)
		if kinds.has(n) and kinds[n] != "upstairs":  # Before the one above it, which goes by where the stairs come up.
			for house: Dictionary in sim.state.home.items + sim.state.bag.stored_items:
				if house.has("room") and str(int(house.room)) == n:
					Loft.raise(sim, house)
	for house: Dictionary in sim.state.home.items + sim.state.bag.stored_items:
		Loft.raise(sim, house)  # One whose room was lost has none above it either.
	sweep(sim)


## Everything in a room stands where it can and has a number of its own, in the house and out of it. What can't stand there
## goes into the satchel, or its seed does.
static func _mend(sim: Sim, room: Dictionary, level: String, taken: Dictionary) -> void:
	for part: String in ["items", "plants"]:
		if not room.get(part) is Array:
			room[part] = []
	if not room.get("terraces") is Array or room.terraces.size() != 1 or room.terraces[0] not in LEVELS.values() + [Loft.LEVEL]:
		room.terraces = [level]
	if not Mend.is_number(room.get("style")):
		room.style = 0
	if room.has("floor") and not Mend.is_number(room.floor):
		room.erase("floor")
	if not room.get("curtains", false) is bool:
		room.erase("curtains")
	var rules := Sim.new(sim.content, 1)  # To ask what may stand where, one thing after another.
	rules.state = {"home": {"terraces": room.terraces, "items": [], "plants": []}}
	for key: String in ["stair", "built"]:
		if room.has(key):
			rules.state.home[key] = room[key]
	House.forget()
	var into_satchel := func(thing: Dictionary) -> void:
		for key: String in ["uid", "tile", "turn", "on"]:
			thing.erase(key)
		thing.id = Hanging.of(thing.id)
		sim.state.bag.stored_items.append(thing)
	var hung := []
	for part: String in ["items", "plants"]:
		var things := part == "items"
		for thing: Variant in walls_last(room[part], sim.content):
			if not thing is Dictionary or not thing.get("id") is String:
				continue
			if things:
				Mend._thing(thing, PackedStringArray())
				if not Mend.is_number(thing.get("turn")):
					thing.turn = 0
			var tile: Variant = Sim.tile_of(thing) if thing.get("tile") is Array and thing.tile.size() == 2 and thing.tile.all(Mend.is_number) else null
			var hangs: bool = things and sim.content.layer_of(thing.id) == Content.WALL
			if tile != null and (hangs or (rules.can_place(thing.id, tile, int(thing.turn)) if things else rules.can_plant(tile, -1, thing.id))):
				if not things:
					Mend._plant(thing, int(sim.content.rules.growth_stages), float(sim.state.last_seen_utc), PackedStringArray())
				if not Mend.is_number(thing.get("uid")) or taken.has(int(thing.uid)):
					thing.uid = maxi(int(sim.state.home.next_uid), int(taken.keys().max()) + 1 if not taken.is_empty() else 1)
				taken[int(thing.uid)] = true
				sim.state.home.next_uid = maxi(int(sim.state.home.next_uid), int(thing.uid) + 1)
				(hung if hangs else rules.state.home[part]).append(thing)
			elif things:
				into_satchel.call(thing)
			else:
				sim.state.bag.seeds[thing.id] = int(sim.state.bag.seeds.get(thing.id, 0)) + 1
	for thing: Dictionary in Hanging.hang_all(rules, hung):
		into_satchel.call(thing)
	for part: String in ["items", "plants"]:
		room[part] = rules.state.home[part]


## What hangs needs its wall to be there, and stands behind it in the list only if it came later.
static func walls_last(things: Array, content: Content) -> Array:
	var hangs := func(t: Variant) -> bool: return t is Dictionary and t.get("id") is String and content.layer_of(t.id) == Content.WALL
	return things.filter(func(t: Variant) -> bool: return not hangs.call(t)) + things.filter(hangs)


## Which of STYLES the floor is. It is that of the walls until somebody has chosen one of them by itself.
static func floor_of(room: Dictionary) -> int:
	return clampi(int(room.get("floor", room.get("style", 0))), 0, STYLES.size() - 1)


static func has_room(house: Dictionary) -> bool:
	return int(house.get("room", 0)) > 0


## Whether with this many more there are more huts and cottages than can be furnished. One that is still going up counts.
static func too_many(sim: Sim, id: String, more := 1) -> bool:
	return LEVELS.has(Sites.of(id)) and (garden(sim).items + sim.state.bag.stored_items).filter(func(i: Dictionary) -> bool: return LEVELS.has(Sites.of(i.id))).size() + more > MOST


## The number of this house's room, making one if it has none yet. 0 when there are as many as there can be.
static func number_of(sim: Sim, house: Dictionary) -> int:
	if not ROOMS or not LEVELS.has(house.get("id", "")):
		return 0
	var n := int(house.get("room", 0))
	if n > 0 and all(sim).has(str(n)):
		return n
	sweep(sim)
	for i in range(1, MOST + 1):
		if not all(sim).has(str(i)):
			house.room = i
			sim.state.get_or_add("rooms", {})[str(i)] = {"items": [], "plants": [], "terraces": [LEVELS[house.id]], "next_uid": 1, "style": 0}
			_leave_something(sim, sim.state.rooms[str(i)])
			Loft.raise(sim, house)  # A cottage from a friend may have its floor above already.
			sim.dirty = true
			return i
	return 0


## Whoever built the house left a bed-roll in the corner.
static func _leave_something(sim: Sim, room: Dictionary) -> void:
	if not sim.content.objects.has("bed_roll"):
		return
	var corner := Content.rect_of(room.terraces[0]).position
	room.items.append({"id": "bed_roll", "from_place": sim.state.crab.place, "skin": null, "uid": sim._uid(), "tile": [corner.x, corner.y], "turn": 0,
			"placed_utc": sim.state.last_seen_utc, "placed_at": sim.state.crab.place, "memory": "here_before"})


## The room of a house that is gone for good is cleared into the satchel. What grew there leaves its seed.
static func sweep(sim: Sim) -> void:
	var used := {}
	for house: Dictionary in garden(sim).items + sim.state.bag.stored_items:
		if has_room(house):
			used[str(int(house.room))] = true
			used[str(Loft.above(int(house.room)))] = Loft.built(house) >= Loft.FLOOR
	for n: String in all(sim).keys():
		if used.get(n, false) or is_same(all(sim)[n], sim.state.home):
			continue
		var room: Dictionary = all(sim)[n]
		for item: Dictionary in room.items.duplicate():
			sim.put_away(item, room)
		for plant: Dictionary in room.plants:
			sim.state.bag.seeds[plant.id] = int(sim.state.bag.seeds.get(plant.id, 0)) + 1
		sim.state.rooms.erase(n)
		sim.state.get("layouts", {}).erase(n)  # That number goes to the next room.
		sim.dirty = true


## Whether anything is in a house that could be taken out of it.
static func holds_any(sim: Sim, house: Dictionary) -> bool:
	return has_room(house) and [int(house.room), Loft.above(int(house.room))].any(func(n: int) -> bool: return not _contents(sim, all(sim).get(str(n), {})).is_empty())


static func _contents(sim: Sim, room: Dictionary) -> Array:
	return (room.get("items", []) + room.get("plants", [])).filter(func(t: Dictionary) -> bool: return Groups.can_go(sim.content, t) or Sites.is_site(t.id))


## Everything in a house that waits in the satchel goes into the satchel itself, plants as they are. The room stays, bare.
static func empty(sim: Sim, house: Dictionary, now: float) -> void:
	if house.has("uid") or not holds_any(sim, house):
		return
	var back := step_out(sim)
	for n: int in [int(house.room), Loft.above(int(house.room))]:
		if not all(sim).has(str(n)):
			continue
		enter(sim, n)
		for thing: Dictionary in _contents(sim, sim.state.home):
			if sim.by_uid(int(thing.uid)).is_empty():  # A plant has gone with its pot.
				continue
			if Sites.is_site(thing.id):
				sim.put_away(thing)
			else:
				Layouts._stow(sim, thing, now, Callable(), [])
		leave(sim)
	step_in(sim, back)
	Layouts._forget()
	sim.dirty = true


# --- Which of them counts ------------------------------------------------------------------------------------------------


static func garden(sim: Sim) -> Dictionary:
	return sim.state.home if sim.outdoors.is_empty() else sim.outdoors


static func is_inside(sim: Sim) -> bool:
	return not sim.outdoors.is_empty()


static func enter(sim: Sim, n: int) -> void:
	var room: Dictionary = all(sim)[str(n)]
	sim.outdoors = sim.state.home
	room.next_uid = sim.outdoors.next_uid
	sim.state.home = room


static func leave(sim: Sim) -> void:
	if not is_inside(sim):
		return
	sim.outdoors.next_uid = maxi(int(sim.outdoors.next_uid), int(sim.state.home.next_uid))
	sim.state.home = sim.outdoors
	sim.outdoors = {}


## Lets the garden count for a moment while somebody is in a room. Returns the room, for step_in(), or {}.
static func step_out(sim: Sim) -> Dictionary:
	var room: Dictionary = sim.state.home if is_inside(sim) else {}
	leave(sim)
	return room


static func step_in(sim: Sim, room: Dictionary) -> void:
	if room.is_empty():
		return
	sim.outdoors = sim.state.home
	room.next_uid = sim.outdoors.next_uid
	sim.state.home = room


## Everything in the garden and in every room, for whatever asks what there is rather than where it stands.
static func items(sim: Sim) -> Array:
	var out: Array = garden(sim).items.duplicate()
	for room: Dictionary in all(sim).values():
		out.append_array(room.items)
	return out


## The house one of these stands in, or {}. It has a uid unless it is in the satchel itself, room and all.
static func house_with(sim: Sim, id: String) -> Dictionary:
	for house: Dictionary in garden(sim).items + sim.state.bag.stored_items:
		if has_room(house) and all(sim).get(str(int(house.room)), {}).get("items", []).any(func(i: Dictionary) -> bool: return Sizes.kind(i.id) == Sizes.kind(id)):
			return house
		if Loft.has_loft(sim, house) and all(sim)[str(Loft.above(int(house.room)))].items.any(func(i: Dictionary) -> bool: return i.id == id):
			return house
		if Loft.has_loft(sim, house) and all(sim)[str(Loft.above(int(house.room)))].items.any(func(i: Dictionary) -> bool: return i.id == id):
			return house
	return {}


static func plants(sim: Sim) -> Array:
	var out: Array = garden(sim).plants.duplicate()
	for room: Dictionary in all(sim).values():
		out.append_array(room.plants)
	return out


## The state as it is saved, copied and shown to friends: always with the garden for a home.
static func whole(sim: Sim) -> Dictionary:
	if not is_inside(sim):
		return sim.state
	sim.outdoors.next_uid = maxi(int(sim.outdoors.next_uid), int(sim.state.home.next_uid))
	var out := sim.state.duplicate()
	out.home = sim.outdoors
	return out
