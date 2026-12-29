class_name Layouts
extends RefCounted
## How a garden or a room is arranged, kept so that it can be gone back to, and going back over what was moved. Saved in
## state.layouts as {"garden" or the number of a room: [{t, line}]}, at most MOST for each. The line is
## "bench,2,3,1,14,;": what, where, which way round, its uid and its colour. It holds things, edging and the plants that
## stand in the earth. Pots take their plants along. The ground, walls and roofs are no part of it, because they cost
## something: they stay as they are now, and whatever no longer has its place goes to the nearest there is.
##
## Going back to one never makes or loses anything. What has come since goes into the satchel, what is in the satchel
## comes out, and what is gone is left out. Everything is tried on paper first (`plan`), then done (`carry_out`).

const MOST := 3  ## For each room, and for the garden. The player chooses which one goes.
const GARDEN := "garden"
const STAYS := [Friends.PARCEL, Bond.SHELL, Carry.PILE, "clay_nest", "clay_bowl"]  ## Somebody's own, or not yet opened. They are never put away for the player.


static func ensure(sim: Sim) -> void:
	if not sim.state.get("layouts") is Dictionary:
		sim.state.layouts = {}
	for key: String in sim.state.layouts.keys():
		if key.is_valid_int() and not Rooms.all(sim).has(key):  # That number may be given to another room.
			sim.state.layouts.erase(key)


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	Mend._keep(state.layouts, "layouts", said, func(v: Variant) -> bool: return v is Array)
	for key: String in state.layouts:
		Mend._only(state.layouts[key], "layouts." + key, said, func(v: Variant) -> bool:
			return v is Dictionary and Mend.is_number(v.get("t")) and v.get("line") is String)


## Which of them are for where the player is.
static func here(sim: Sim) -> String:
	if Rooms.is_inside(sim):
		for n: String in Rooms.all(sim):
			if is_same(Rooms.all(sim)[n], sim.state.home):
				return n
	return GARDEN


static func all(sim: Sim) -> Array:
	return sim.state.get("layouts", {}).get(here(sim), [])


## Keeps how everything stands now. False if there are as many as there can be.
static func keep(sim: Sim, now: float) -> bool:
	if all(sim).size() >= MOST:
		return false
	sim.state.get_or_add("layouts", {}).get_or_add(here(sim), []).append({"t": now, "line": line(sim)})
	sim.dirty = true
	return true


static func drop(sim: Sim, i: int) -> void:
	all(sim).remove_at(i)
	sim.dirty = true


static func line(sim: Sim) -> String:
	var out := PackedStringArray()
	for thing: Dictionary in movable(sim):
		if thing.id in [Friends.PARCEL, Carry.PILE]:
			continue
		var skin := _skin_of(thing)
		out.append("%s,%d,%d,%d,%d,%s;" % [thing.id, thing.tile[0], thing.tile[1], int(thing.get("turn", 0)), thing.uid, "" if "," in skin or ";" in skin else skin])
	return "".join(out)


## What it says, as [{id, tile, turn, uid, skin}]. Whatever makes no sense is passed over.
static func parts(layout: Dictionary) -> Array:
	var out := []
	for part: String in str(layout.get("line", "")).split(";", false):
		var bits := part.split(",")
		if bits.size() >= 5 and bits[0] != "" and Array(bits.slice(1, 5)).all(func(b: String) -> bool: return b.is_valid_int()) and absi(bits[1].to_int()) < 1000 and absi(bits[2].to_int()) < 1000:
			out.append({"id": bits[0], "tile": Vector2i(bits[1].to_int(), bits[2].to_int()), "turn": posmod(bits[3].to_int(), 4), "uid": bits[4].to_int(), "skin": bits[5] if bits.size() > 5 else ""})
	return out


## Everything that can be moved here: things, edging and plants, without those that go along in a pot.
static func movable(sim: Sim) -> Array:
	var out: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return Groups.can_go(sim.content, i))
	var pots := {}
	for item: Dictionary in out:
		if sim.content.is_planter(item.id):
			for cell in Groups.cells(sim, item):
				pots[cell] = true
	out.append_array(sim.state.home.plants.filter(func(p: Dictionary) -> bool: return not pots.has(Sim.tile_of(p))))
	return out


## Whether everything stands just as it does there.
static func is_now(sim: Sim, layout: Dictionary) -> bool:
	var then := {}
	for part: Dictionary in parts(layout):
		then["%s,%d,%d,%d" % [part.id, part.tile.x, part.tile.y, part.turn]] = true
	var n := 0
	for thing: Dictionary in movable(sim):
		if thing.id in [Friends.PARCEL, Carry.PILE]:
			continue
		n += 1
		if not then.has("%s,%d,%d,%d" % [thing.id, thing.tile[0], thing.tile[1], int(thing.get("turn", 0))]):
			return false
	return n == then.size()


# --- Working it out -------------------------------------------------------------------------------------------------


## What has to happen for this layout: {moves: [{thing, tile, turn}], stow: [thing], bring: [{thing, tile, turn}],
## missing: [id], shifted: how many go somewhere near instead}. Empty if something has nowhere to go at all.
static func plan(sim: Sim, layout: Dictionary) -> Dictionary:
	var out := {"moves": [], "stow": [], "bring": [], "missing": [], "shifted": 0}
	var left := movable(sim)
	var wants := parts(layout)
	var found := {}  # Place in `wants` to {thing, bag}.
	for close: int in 3:  # The very same one first, then one that looks the same, then any of its kind.
		for i in wants.size():
			if found.has(i):
				continue
			var j := left.find_custom(func(t: Dictionary) -> bool: return _is_like(t, wants[i], close))
			if j >= 0:
				found[i] = {"thing": left.pop_at(j), "bag": false}
	var stored: Array = sim.state.bag.stored_items.duplicate()
	stored.reverse()  # The last to go in comes out first.
	var potted: Array = sim.state.bag.potted.duplicate()
	potted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.stage) > int(b.stage))
	for close: int in [1, 2]:
		for i in wants.size():
			if found.has(i):
				continue
			var from: Array = potted if sim.content.plants.has(wants[i].id) else stored
			var j := from.find_custom(func(t: Dictionary) -> bool: return _is_like(t, wants[i], close))
			if j >= 0:
				found[i] = {"thing": from.pop_at(j), "bag": true}
	var jobs := []
	for i in wants.size():
		if found.has(i):
			jobs.append(found[i].merged({"id": wants[i].id if Hanging.can(wants[i].id) and Hanging.of(wants[i].id) == Hanging.of(found[i].thing.id) else Hanging.of(found[i].thing.id), "tile": wants[i].tile, "turn": wants[i].turn}))
		elif wants[i].id not in STAYS and not Sites.is_site(wants[i].id):
			out.missing.append(wants[i].id)
	for thing: Dictionary in left:
		if _stays(thing):
			jobs.append({"thing": thing, "id": thing.id, "bag": false, "tile": Sim.tile_of(thing), "turn": int(thing.get("turn", 0)), "stray": true})
		else:
			out.stow.append(thing)
	var paper := _paper(sim, func(_t: Dictionary) -> bool: return false)
	var lost := []
	jobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [int(a.has("stray")), _rank(sim, a.thing, a.id)] < [int(b.has("stray")), _rank(sim, b.thing, b.id)])
	for job: Dictionary in jobs:
		if not _stand(paper, job.thing, job.tile, job.turn, job.id):
			lost.append(job)
	for job: Dictionary in lost:
		var to: Variant = _nearest(paper, job.thing, job.tile, job.turn) if _rank(sim, job.thing, job.id) in [1, 4] else null
		if to != null:
			job.tile = to
			_stand(paper, job.thing, to, job.turn, job.id)
			out.shifted += 1
		elif job.bag:
			job.stay = true
		elif _stays(job.thing) and not job.thing.has("stage"):
			return {}
		else:
			out.stow.append(job.thing)
			job.stay = true
	for job: Dictionary in jobs:
		if not job.has("stay"):
			(out.bring if job.bag else out.moves).append({"thing": job.thing, "id": job.id, "tile": job.tile, "turn": job.turn})
	return out


## What tells it from others of its kind: a flower's colour, or that it was made for its second price.
static func _skin_of(thing: Dictionary) -> String:
	if thing.get("skin") != null:
		return str(thing.skin)
	return "=other" if thing.get("other", false) else ""


static func _is_like(thing: Dictionary, part: Dictionary, close: int) -> bool:
	if Sizes.kind(Hanging.of(thing.id)) != Sizes.kind(Hanging.of(part.id)) and not (close == 0 and Sites.MARK + str(thing.id) == part.id):  # Finished since.
		return false
	match close:
		0: return int(thing.uid) == part.uid
		1: return Hanging.of(thing.id) == Hanging.of(part.id) and _skin_of(thing) == part.skin
	return true


## Whether it is left standing when it isn't in the layout: a plant, somebody's own, something half built, a house.
static func _stays(thing: Dictionary) -> bool:
	return thing.has("stage") or thing.id in STAYS or thing.id in Rooms.TOO_BIG or Sites.is_site(thing.id)


## What lies flat goes first, then what stands, then edging and inside walls, then what hangs on walls, then plants in the earth.
static func _rank(sim: Sim, thing: Dictionary, id := "") -> int:
	if thing.has("stage"):
		return 4
	return {Content.GROUND: 0, Content.RIM: 2, Content.WALL: 3}.get(sim.content.layer_of(id if id != "" else str(thing.id)), 1)


## The home on paper, with its ground and walls, and of what can be moved only what is asked for.
static func _paper(sim: Sim, stays: Callable) -> Sim:
	var out := Sim.new(sim.content, 1)
	out.state = {"home": {"terraces": sim.state.home.terraces, "items": [], "plants": []}}
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		if not Groups.can_go(sim.content, thing) or stays.call(thing):
			(out.state.home.plants if thing.has("stage") else out.state.home.items).append(thing)
	_forget()
	return out


static func _forget() -> void:
	Land.forget()
	House.forget()
	Groundwork._known_of = []


static func _stand(paper: Sim, thing: Dictionary, tile: Vector2i, turn: int, id := "") -> bool:
	if id == "":
		id = thing.id
	if not _is_free(paper, thing, tile, turn, id):
		return false
	var plant := thing.has("stage")
	(paper.state.home.plants if plant else paper.state.home.items).append({"id": id, "uid": _number(paper, thing), "tile": [tile.x, tile.y], "turn": turn})
	return true


## What is in the satchel has no number. On paper each gets one of its own, below -1, because -1 means nothing at all to
## whoever asks what stands there.
static func _number(paper: Sim, thing: Dictionary) -> int:
	return int(thing.get("uid", -2 - paper.state.home.items.size() - paper.state.home.plants.size()))


## A plant only goes into the earth here. One in a pot goes with that.
static func _is_free(paper: Sim, thing: Dictionary, tile: Vector2i, turn: int, id := "") -> bool:
	if thing.has("stage"):
		return paper.item_at(tile).is_empty() and paper.can_plant(tile, -1, thing.id)
	return paper.can_place(id if id != "" else str(thing.id), tile, turn)


static func _nearest(paper: Sim, thing: Dictionary, from: Vector2i, turn: int) -> Variant:
	var tiles := []
	for level: String in paper.levels():
		for tile in paper.tiles_of(level):
			if House.is_up(tile) == House.is_up(from):  # On its own floor.
				tiles.append([(tile - from).length_squared(), tile])
	tiles.sort()
	for one: Array in tiles:
		if _is_free(paper, thing, one[1], turn):
			return one[1]
	return null


# --- Doing it, and going back ---------------------------------------------------------------------------------------


## Where everything stands: uid to {tile, turn}, as it is saved.
static func places(sim: Sim) -> Dictionary:
	var out := {}
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		if Groups.can_go(sim.content, thing):
			out[int(thing.uid)] = {"id": thing.id, "tile": thing.tile.duplicate(), "turn": thing.get("turn", 0)}
	return out


## What was moved since `before` came from places(), as a step for BuildUndo. Empty if nothing was.
static func step_since(sim: Sim, before: Dictionary) -> Dictionary:
	var step := {"things": true, "was": {}, "now": {}, "gone": [], "came": []}
	var after := places(sim)
	for uid: int in before:
		if after.has(uid) and not _is_at(after[uid], before[uid]):
			step.was[uid] = before[uid]
			step.now[uid] = after[uid]
	return step


static func is_nothing(step: Dictionary) -> bool:
	return step.was.is_empty() and step.gone.is_empty() and step.came.is_empty()


static func _is_at(a: Dictionary, b: Dictionary) -> bool:
	return int(a.tile[0]) == int(b.tile[0]) and int(a.tile[1]) == int(b.tile[1]) and int(a.turn) == int(b.turn) and a.id == b.id


## Does what a plan says. `emptied` is called with each thing that is about to go into the satchel. Returns the step that
## takes it all back.
static func carry_out(sim: Sim, plan_: Dictionary, now: float, emptied := Callable()) -> Dictionary:
	var before := places(sim)
	var gone := []
	for thing: Dictionary in plan_.get("stow", []):
		_stow(sim, thing, now, emptied, gone)
	Groups.move(sim, plan_.get("moves", []))
	_forget()
	var came := []
	var bring: Array = plan_.get("bring", []).duplicate()
	bring.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rank(sim, a.thing, a.get("id", "")) < _rank(sim, b.thing, b.get("id", "")))
	for b: Dictionary in bring:
		var placed := {}
		if b.thing.has("stage"):
			placed = MakeSpace._set_down(sim, b.thing, b.tile, now) if sim.can_plant(b.tile, -1, b.thing.id) else {}
		else:
			var stored: Array = sim.state.bag.stored_items
			stored.append(stored.pop_at(_find(stored, b.thing)))  # The last of a kind comes out first.
			placed = sim.place_stored(b.get("id", b.thing.id), b.tile, b.turn, now)
		if not placed.is_empty():
			came.append(int(placed.uid))
	sim.dirty = true
	return step_since(sim, before).merged({"gone": gone, "came": came}, true)


static func _find(list: Array, thing: Dictionary) -> int:
	return list.find_custom(func(t: Dictionary) -> bool: return is_same(t, thing))  # Two may be just alike, so this very one.


## What was just put in the satchel came out of it as `thing`, and is that very one again. Steps from before it came out
## look for it by that, and Undo would end there.
static func _same_again(list: Array, thing: Dictionary) -> void:
	var kept: Dictionary = list.pop_back()
	thing.clear()
	thing.merge(kept)
	list.append(thing)


## Into the satchel, a pot after the plants in it.
static func _stow(sim: Sim, thing: Dictionary, now: float, emptied: Callable, gone: Array) -> void:
	if thing.has("stage"):
		var was := {"uid": thing.uid, "tile": thing.tile.duplicate(), "turn": 0}
		MakeSpace.lift_out(sim, thing, now)
		gone.append(was.merged({"thing": sim.state.bag.potted[-1], "full": {}}))
		return
	if sim.content.is_planter(thing.id):
		for cell in Groups.cells(sim, thing):
			for held: Dictionary in sim.plants_at(cell):
				_stow(sim, held, now, emptied, gone)
	var full := thing.duplicate(true)
	var before := MakeSpace._small_things(sim)
	if emptied.is_valid():
		emptied.call(thing)
	sim.put_away(thing)
	gone.append({"uid": full.uid, "tile": full.tile, "turn": full.turn, "thing": sim.state.bag.stored_items[-1], "full": full, "held": MakeSpace._since(before, MakeSpace._small_things(sim))})


## Everything a step moved goes back to where it was, as long as it still stands where the step left it and there is still
## room. Otherwise nothing at all happens. Returns whether it did.
static func undo(sim: Sim, step: Dictionary, now: float, emptied := Callable()) -> bool:
	var moves := []
	for uid: int in step.now:
		var thing := sim.by_uid(uid)
		if thing.is_empty() or not _is_at({"id": thing.id, "tile": thing.tile, "turn": thing.get("turn", 0)}, step.now[uid]):
			return false
		moves.append({"thing": thing, "id": step.was[uid].id, "tile": _tile(step.was[uid]), "turn": int(step.was[uid].turn)})
	for g: Dictionary in step.gone:
		if _find(sim.state.bag.potted if g.thing.has("stage") else sim.state.bag.stored_items, g.thing) < 0:
			return false
	var back := []
	for uid: int in step.came:
		if sim.by_uid(uid).is_empty() or _find(back, sim.by_uid(uid)) >= 0:
			return false
		back.append(sim.by_uid(uid))
	# On paper first. A plant in a pot that moves is looked at with the pot.
	var paper := _paper(sim, func(t: Dictionary) -> bool: return not step.now.has(int(t.uid)) and int(t.uid) not in step.came)
	var jobs: Array = moves + step.gone.map(func(g: Dictionary) -> Dictionary: return {"thing": g.thing, "id": g.full.get("id", g.thing.id), "tile": _tile(g), "turn": int(g.turn)})
	jobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rank(sim, a.thing, a.id) < _rank(sim, b.thing, b.id))
	var fits := true
	for job: Dictionary in jobs:
		if job.thing.has("stage"):
			fits = fits and paper.can_plant(job.tile, -1, job.thing.id)
			paper.state.home.plants.append({"id": job.thing.id, "uid": _number(paper, {}), "tile": [job.tile.x, job.tile.y]})
		else:
			fits = fits and _stand(paper, job.thing, job.tile, job.turn, job.id)
	_forget()
	if not fits:
		return false
	for thing: Dictionary in back:
		_stow(sim, thing, now, emptied, [])
		_same_again(sim.state.bag.potted if thing.has("stage") else sim.state.bag.stored_items, thing)
	# Each as it was, plants in pots too, which are among them.
	for m: Dictionary in moves:
		var was: Dictionary = step.was[int(m.thing.uid)]
		m.thing.tile = was.tile.duplicate()
		if not m.thing.has("stage"):
			m.thing.turn = was.turn
			m.thing.id = was.id
	var gone: Array = step.gone.duplicate()
	gone.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rank(sim, a.thing, a.full.get("id", "")) < _rank(sim, b.thing, b.full.get("id", "")))
	for g: Dictionary in gone:
		_take_out(sim, g, now)
	GardenBed.settle(sim)
	_forget()
	sim.dirty = true
	return true


static func _tile(at: Dictionary) -> Vector2i:
	return Sim.tile_of(at)


## Out of the satchel to where it stood, under its old number, with what was on it if that is still in the satchel too.
static func _take_out(sim: Sim, g: Dictionary, now: float) -> void:
	var thing: Dictionary = g.thing
	if thing.has("stage"):
		MakeSpace._set_down(sim, thing, _tile(g), now).merge({"uid": g.uid, "tile": g.tile.duplicate()}, true)
		return
	sim.state.bag.stored_items.remove_at(_find(sim.state.bag.stored_items, thing))
	thing.merge({"id": g.full.id, "uid": g.uid, "tile": g.tile.duplicate(), "turn": g.turn}, true)
	if g.full.has("on"):
		thing.on = g.full.on
	if thing.id == "diver_helmet" and g.full.get("look") is Dictionary:  # The water is still in it.
		thing.look = g.full.look.duplicate(true)
	sim.state.home.items.append(thing)
	if Sizes.kind(thing.id) == "washing_line":
		Wardrobe.line_placed(sim, int(thing.uid), now)
	Blankets.thing_back(sim, int(thing.uid))
	if thing.id == "feeder" and thing.get("look") is Dictionary:
		thing.look.eats_utc = null  # As Sim.place_stored does.
	MakeSpace._fill_again(sim, thing, g)
