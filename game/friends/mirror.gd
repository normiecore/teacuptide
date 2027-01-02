class_name Mirror
extends RefCounted
## Keeps a guest's copy of the home the same as the host's. The host's side looks for what has changed and the guest's
## side puts it in place. Anything may be sent twice without harm.

const AT_ONCE := 40

var _told := {}  ## What the guests already have: uid to a number that changes with the thing.
var _parts := {}
var _rooms := {}  ## What they have of each room: its number to {uids, look}.


func _part(state: Dictionary, what: String) -> Variant:
	match what:
		"creatures": return state.creatures
		"terraces": return state.home.terraces
		"clothes": return Friends.clothes_out(state)
		"kin": return Friends.tidy_kin(state.get("kin"))
		"folk": return Friends.tidy_folk(state.get("folk"))
		"crab": return Friends.giant_for(state.crab)
		"shell": return Shell.tidy(state.get("shell"))
		"beach": return Friends.beach_for(state)
		"scarf": return Friends.scarf_of(state)
		"blankets": return Friends.blankets_out(state)
	return null


## Everything since the last time, as messages small enough to send. The first call only takes note.
func changes(state: Dictionary) -> Array:
	var first := _parts.is_empty()
	var put := []
	var now := {}
	for thing: Dictionary in state.home.items + state.home.plants:
		var uid := int(thing.uid)
		now[uid] = thing.hash()
		if _told.get(uid) != now[uid]:
			put.append(Friends.thing_for(thing))
	var gone := _told.keys().filter(func(uid: int) -> bool: return not now.has(uid))
	_told = now
	var parts := {}
	for what: String in ["creatures", "terraces", "clothes", "kin", "folk", "crab", "shell", "beach", "scarf", "blankets"]:
		var value: Variant = _part(state, what)
		if _parts.get(what) != hash(value):
			_parts[what] = hash(value)
			parts[what] = value
	var out := []
	if first or put.is_empty() and gone.is_empty() and parts.is_empty():
		return out
	for i in range(0, maxi(put.size(), 1), AT_ONCE):
		out.append({"put": put.slice(i, i + AT_ONCE)})
	out[0].gone = gone
	out[0].parts = parts
	return out


## The same for the rooms in the houses. `rooms` is state.rooms, and `garden` the garden they stand in. With `all`, everything
## in them is told, for somebody who knows nothing yet, and nothing is noted.
func room_changes(rooms: Dictionary, garden: Dictionary, all := false) -> Array:
	var out := []
	var houses := {}
	for house: Dictionary in garden.items:
		if Rooms.has_room(house) and rooms.has(str(int(house.room))):
			houses[int(house.room)] = int(house.uid)
			if rooms.has(str(Loft.above(int(house.room)))):
				houses[Loft.above(int(house.room))] = int(house.uid)
	for n: int in _rooms.keys():
		if not houses.has(n):
			if all or not _rooms[n].is_empty():  # Said once, and again to whoever may have missed it.
				out.append({"n": n, "gone_room": true})
			if not all:
				_rooms[n] = {}
	for n: int in houses:
		var room: Dictionary = rooms[str(n)]
		var look := {"style": int(room.get("style", 0)), "floor": Rooms.floor_of(room), "curtains": room.get("curtains", false) == true}
		if Loft.stair(room) != null:
			look.merge({"stair": room.stair, "built": int(room.get("built", Loft.ROOF))})
		var head := {"n": n, "house": houses[n], "level": room.terraces[0], "look": look}
		var had: Dictionary = _rooms.get(n, {})
		var is_new: bool = all or not had.has("uids")
		var known: Dictionary = {} if is_new else had.uids
		var now := {}
		var put := []
		for thing: Dictionary in room.items + room.plants:
			var uid := int(thing.uid)
			now[uid] = thing.hash()
			if known.get(uid) != now[uid]:
				put.append(Friends.thing_for(thing))
		var gone := known.keys().filter(func(uid: int) -> bool: return not now.has(uid))
		if not all:
			_rooms[n] = {"uids": now, "head": head.hash()}
		if not is_new and put.is_empty() and gone.is_empty() and had.head == head.hash():
			continue
		for i in range(0, maxi(put.size(), 1), AT_ONCE):
			out.append(head.merged({"put": put.slice(i, i + AT_ONCE), "gone": gone if i == 0 else [], "all": is_new and i == 0}))
	return out


## Puts what the host has said into the copy. Returns which parts changed.
static func apply(state: Dictionary, with: Dictionary) -> Array:
	var news := SaveFile.tidy(with)
	var gone: Array = news.gone if news.get("gone") is Array else []
	for list: Array in [state.home.items, state.home.plants]:
		for i in range(list.size() - 1, -1, -1):
			if int(list[i].uid) in gone:
				list.remove_at(i)
	for thing: Variant in news.get("put") if news.get("put") is Array else []:
		if not thing is Dictionary or not thing.get("uid") is int or not thing.get("id") is String or not thing.get("tile") is Array or thing.tile.size() != 2:
			continue
		var list: Array = state.home.plants if thing.has("stage") else state.home.items
		if (state.home.items if thing.has("stage") else state.home.plants).any(func(t: Dictionary) -> bool: return int(t.uid) == thing.uid):
			continue  # A plant never turns into a thing.
		var at := list.find_custom(func(t: Dictionary) -> bool: return int(t.uid) == thing.uid)
		if at >= 0:
			list[at] = thing
		elif state.home.items.size() + state.home.plants.size() < Friends.MOST_THINGS:
			list.append(thing)
	House.forget()  # A wall may be another one now, with nothing else moved.
	var parts: Dictionary = news.parts if news.get("parts") is Dictionary else {}
	if parts.get("creatures") is Dictionary:
		state.creatures = parts.creatures
	if parts.get("terraces") is Array:
		state.home.terraces = parts.terraces
	if parts.get("clothes") is Array and state.has("wardrobe"):
		state.wardrobe.items = parts.clothes
	for part: String in ["kin", "folk", "shell"]:
		if parts.get(part) is Dictionary:
			state[part] = parts[part]
	if parts.get("scarf") is String:
		state.giant_scarf = parts.scarf
	if parts.get("blankets") is Array:
		state.get_or_add("quiet", {}).get_or_add("knitting", {}).blankets = parts.blankets
	if parts.get("beach") is Dictionary:
		for part: String in ["choices", "secrets", "places"]:
			if parts.beach.has(part):
				state[part] = parts.beach[part]
	if parts.get("crab") is Dictionary and parts.crab.get("place") in Island.LANDINGS and parts.crab.get("next_place", parts.crab.place) in Island.LANDINGS + ["", null]:
		state.crab.merge(parts.crab, true)
	return parts.keys()
