class_name Groundwork
extends RefCounted
## What the ground is made of, drawn a square at a time with the Build button (play/build_tray.gd). On a terrace a surface
## lies on the lawn, and "grass" is the lawn itself. Past the edge each square stands on boards: "boards" are those, "grass"
## is lawn laid on them, and anything else lies on top.
##
## Surfaces are things in state.home.items like everything else, on a layer of their own under rugs and paths, so they are
## saved, sent and looked back on without more ado. What was drawn has "back", which is what it cost and what is handed
## back for it: {material: how many}, or for things out of the satchel {"thing:ID": how many}. Boards and turf laid by
## hand have none, and are themselves again in the satchel.

const SURFACES := ["boards", "grass", "sand", "water", "stone", "moss", "soil"]
const REMOVE := "remove"
const COST := {"boards": {"driftwood": 1}, "grass": {"fibre": 2}, "sand": {"stone": 1}, "stone": {"stone": 1}, "moss": {"fibre": 1}, "soil": {"fibre": 1}, "water": {"stone": 2}}
const PLANKS := {"planks": 2}  ## What a square stands on once there are Land.PLAIN of them.
const PIECES := ["path", "brick_path", "deck", "checker_tile", "mosaic"]  ## Things to make that are laid in the same way, once they are known.
const WATER := "ground_water"  ## A square of pond. Nothing stands in it, and nobody walks through it.
const PATCH := 4  ## Squares of one kind that lie together, before the animals that like it come.
const THING := "thing:"
const BEGUN := 6  ## Things in the garden.

static var _known := {}  ## Tile to surface, for the garden that was asked about last, as in Land.
static var _known_of: Array = []


## What is drawn for a surface, and what it is in the save.
static func id_of(surface: String) -> String:
	return "ground_" + surface


static func is_surface(id: String) -> bool:
	return id.begins_with("ground_")


## A picture of it for the tray.
static func picture_of(what: String) -> String:
	return what if what in PIECES else (Land.LAWN if what == "grass" else (Land.BOARDS if what == "boards" else id_of(what)))


## The surface laid on this tile, or {}. Asked many times a frame.
static func at(sim: Sim, tile: Vector2i) -> Dictionary:
	var items: Array = sim.state.home.items
	var newest: int = 0 if items.is_empty() else int(items[-1].get("uid", 0))
	if _known_of.is_empty() or not is_same(_known_of[0], items) or _known_of[1] != items.size() or _known_of[2] != newest:
		_known = {}
		for item: Dictionary in items:
			if is_surface(item.id) and item.has("tile"):
				_known[Sim.tile_of(item)] = item
		_known_of = [items, items.size(), newest]
	return _known.get(tile, {})


## What the ground is here, one of SURFACES, or "" where there is none.
static func what_is(sim: Sim, tile: Vector2i) -> String:
	if sim.terrace_of(tile) == "":
		return ""
	var laid := at(sim, tile)
	if not laid.is_empty():
		return laid.id.trim_prefix("ground_")
	return "boards" if Land.at(sim, tile).get("id") == Land.BOARDS else "grass"


static func is_wet(sim: Sim, tile: Vector2i) -> bool:
	return at(sim, tile).get("id") == WATER


## The largest piece of each ground that has been drawn, {surface: its tiles}, leaving out those too small for an animal
## to care about. The lawn that was always there is nobody's doing, so "grass" is only what was laid past the edge.
static func patches(sim: Sim) -> Dictionary:
	var of := {}
	for item: Dictionary in sim.state.home.items:
		if is_surface(item.id):
			_mark(of, item.id.trim_prefix("ground_"), Sim.tile_of(item))
	for tile: Vector2i in Land.map(sim):
		if at(sim, tile).is_empty():
			_mark(of, "grass" if Land.at(sim, tile).id == Land.LAWN else "boards", tile)
	var out := {}
	for what: String in of:
		var left: Dictionary = of[what]
		while not left.is_empty():
			var piece: Array[Vector2i] = [left.keys()[0]]
			left.erase(piece[0])
			var head := 0
			while head < piece.size():
				for d in Land.WAYS:
					var next: Vector2i = piece[head] + d
					if left.has(next) and sim.terrace_of(next) == sim.terrace_of(piece[0]):
						left.erase(next)
						piece.append(next)
				head += 1
			if piece.size() >= PATCH and piece.size() > out.get(what, []).size():
				out[what] = piece
	return out


static func _mark(of: Dictionary, what: String, tile: Vector2i) -> void:
	if not of.has(what):
		of[what] = {}
	of[what][tile] = true


## Roots go into anything but paving and water.
static func takes_roots(sim: Sim, tile: Vector2i) -> bool:
	return at(sim, tile).get("id") not in [id_of("stone"), WATER]


## Whether a surface can lie here, as things are placed one after another when a home is read.
static func fits(sim: Sim, id: String, tile: Vector2i, ignore_uid := -1) -> bool:
	var there := at(sim, tile)
	return sim.terrace_of(tile) != "" and not House.is_up(tile) and not Content.ROOM_RECTS.has(sim.terrace_of(tile)) and (there.is_empty() or int(there.uid) == ignore_uid) \
			and (id != id_of("stone") or _is_free_of_roots(sim, tile)) and (id != WATER or _is_clear(sim, tile))


## Whether there is nothing here that would get wet.
static func _is_clear(sim: Sim, tile: Vector2i) -> bool:
	return sim.item_at(tile).is_empty() and sim.item_at(tile, true).get("id", PIECES[0]) in PIECES and sim.plant_at(tile).is_empty() and House.at(sim, tile).is_empty()


static func _is_free_of_roots(sim: Sim, tile: Vector2i) -> bool:
	return sim.plant_at(tile).is_empty() or sim.content.is_planter(sim.item_at(tile).get("id", ""))


## Whether a thing was drawn, and so changes only by being drawn over or taken away.
static func is_drawn(item: Dictionary) -> bool:
	return item.has("back")


## Whether there is a Build button yet. It comes once a garden has begun, so that the first things to do come first.
static func is_known(sim: Sim) -> bool:
	return sim.seen("made") and (sim.seen("ground_drawn") or sim.state.home.terraces.size() > 1 or not Land.map(sim).is_empty() or sim.things_placed() >= BEGUN)  # Asked on every frame, so counting comes last.


## What there is to draw with: the surfaces, then what has been learnt.
static func choices(sim: Sim) -> Array:
	return SURFACES + PIECES.filter(func(id: String) -> bool: return Patterns.knows(sim, id))


# --- Drawing --------------------------------------------------------------------------------------------------------


## Makes one square of this, and takes what it costs. Returns "", or why not: "same", "out" (no garden there), "far" (not
## yet joined to the garden), "most", "full" (something is in the way), "used" (others are only reached over it), "short".
static func change(sim: Sim, what: String, tile: Vector2i, now: float) -> String:
	if House.is_ours(what):
		return House.change(sim, what, tile, now)
	var laid := sim.terrace_of(tile) != ""
	var level := sim.terrace_of(tile) if laid else Land.level_at(sim, tile)
	if level == "" or level not in sim.state.home.terraces or Content.ROOM_RECTS.has(level):
		return "out"
	if what in PIECES:
		return _lay_piece(sim, what, tile, now) if laid else "far"
	if what != "water" and is_wet(sim, tile) and not sim.plant_at(tile).is_empty():  # A mangrove, which has to have it.
		return "full"
	var piece := sim.item_at(tile, true)
	var on_top: bool = piece.get("id", "") in PIECES
	if what == REMOVE:
		if on_top:
			sim.put_away(piece)
			return ""
		return _clear(sim, tile) if laid else "same"
	if laid and what_is(sim, tile) == what and not on_top:
		return "same"
	if what == "stone" and not _is_free_of_roots(sim, tile) or what == "water" and not _is_clear(sim, tile):
		return "full"
	if not laid:
		if Land.map(sim).size() >= Land.MOST:
			return "most"
		if not Land.fits(sim, Land.BOARDS, tile):
			return "far"
	if what_is(sim, tile) != what:
		var why := _surface(sim, what, tile, now)
		if why != "":
			return why
	if on_top:
		sim.put_away(piece)
	return ""


## What it takes to make this square something else: {cost, all of it; short, what there isn't enough of; own, what the surface
## itself takes; planks, what it stands on if that is new; owed, what comes back for what lies there now, which pays for some of it}.
static func bill(sim: Sim, what: String, tile: Vector2i) -> Dictionary:
	var out := {"cost": {}, "short": {}, "own": {}, "planks": {}, "owed": {}}
	if what in PIECES:
		if sim.stored_count(what) < 1:
			out.cost = Either.price(sim, what)
			for key: String in out.cost:
				if _have(sim, key) < int(out.cost[key]):
					out.short[key] = int(out.cost[key]) - _have(sim, key)
		return out
	var bed := Land.at(sim, tile)
	var inside := bed.is_empty() and sim.terrace_of(tile) != ""
	var under := _under(bed)
	out.own = COST[what].duplicate()
	if bed.is_empty() and not inside and needs_planks(sim) and not (what == "boards" and sim.stored_count(Land.BOARDS) > 0):
		out.planks = PLANKS
	if inside and what == "grass" or what == "boards" and not (under.is_empty() and out.planks.is_empty()):  # What lies under everything that was drawn.
		out.own = {}
	elif what == "boards" and not inside and sim.stored_count(Land.BOARDS) > 0:
		out.own = {THING + Land.BOARDS: 1}
	elif what == "grass" and sim.stored_count(Land.SEED) > 0:
		out.own = {THING + Land.SEED: 1}
	out.owed = _back_of(at(sim, tile))
	if not bed.is_empty():
		var back := _back_of(bed)
		for key: String in back:
			if not under.has(key):  # Boards out of the satchel, and planks, stay down as what the rest lies on.
				out.owed[key] = int(out.owed.get(key, 0)) + int(back[key])
	for wants: Dictionary in [out.own, out.planks]:  # Nothing is made of planks and lies on them as well.
		for key: String in wants:
			if not key.begins_with(THING):
				out.cost[key] = int(wants[key])
			var gap := int(wants[key]) - _have(sim, key) - int(out.owed.get(key, 0))
			if gap > 0:
				out.short[key] = gap
	return out


static func _surface(sim: Sim, what: String, tile: Vector2i, now: float) -> String:
	var all := bill(sim, what, tile)
	if not all.short.is_empty():
		return "short"
	var bed := Land.at(sim, tile)
	var inside := bed.is_empty() and sim.terrace_of(tile) != ""
	var old := at(sim, tile)
	var cost: Dictionary = all.own
	var under := _under(bed)
	var new_under: Dictionary = all.planks
	var owed: Dictionary = all.owed
	for key: String in new_under:
		_give(sim, key, -int(new_under[key]))
		sim.mark_seen(Refine.USED)
	for key: String in cost:
		_give(sim, key, -int(cost[key]))
	for key: String in owed:
		_give(sim, key, int(owed[key]))
	sim.state.home.items.erase(old)
	if not inside:
		if bed.is_empty():
			bed = _new(sim, Land.BOARDS, tile, now)
		bed.id = Land.LAWN if what == "grass" else Land.BOARDS
		bed.placed_utc = now
		bed.back = under.merged(new_under)
		if what in ["boards", "grass"]:
			for key: String in cost:
				bed.back[key] = int(bed.back.get(key, 0)) + int(cost[key])
	if what not in ["boards", "grass"] or inside and what == "boards":
		_new(sim, id_of(what), tile, now).back = cost
	Land.forget()
	_known_of = []
	sim.dirty = true
	return ""


## Whether the next new square past the edge has to stand on planks.
static func needs_planks(sim: Sim) -> bool:
	return Land.map(sim).size() >= Land.PLAIN


## What stays down when a square is drawn over: boards that were laid by hand, or planks.
static func _under(bed: Dictionary) -> Dictionary:
	var back := _back_of(bed)
	for key: String in back.keys():
		if key != THING + Land.BOARDS and not PLANKS.has(key):
			back.erase(key)
	return back


## Takes up whatever was drawn or laid here, boards and all.
static func _clear(sim: Sim, tile: Vector2i) -> String:
	var old := at(sim, tile)
	var bed := Land.at(sim, tile)
	if old.is_empty() and bed.is_empty():
		return "same"
	if not bed.is_empty() and not Land.can_lift(sim, bed):
		return "used" if Land.is_bare(sim, bed) else "full"
	for item: Dictionary in [old, bed]:
		if not item.is_empty():
			take_up(sim, item)
	return ""


## One surface or square of boards or lawn goes, and what it cost comes back.
static func take_up(sim: Sim, item: Dictionary) -> void:
	for i in sim.state.home.items.size():
		if is_same(sim.state.home.items[i], item):
			sim.state.home.items.remove_at(i)
			break
	hand_back(sim.state, item)
	Land.forget()
	_known_of = []
	sim.dirty = true


static func hand_back(state: Dictionary, item: Dictionary) -> void:
	var back := _back_of(item)
	for key: String in back:
		_into(state, key, int(back[key]))
	for key: String in item.get("roof_back", {}):
		_into(state, key, int(item.roof_back[key]))


## What is handed back for a thing. Boards and turf that were laid by hand are themselves.
static func _back_of(item: Dictionary) -> Dictionary:
	if item.is_empty():
		return {}
	if item.has("back"):
		return item.back.duplicate()
	return {THING + Land.BOARDS: 1, THING + Land.SEED: 1} if item.id == Land.LAWN else {THING + item.id: 1}


static func _lay_piece(sim: Sim, id: String, tile: Vector2i, now: float) -> String:
	var there := sim.item_at(tile, true)
	if there.get("id") == id:
		return "same"
	if not there.is_empty() and there.id not in PIECES:
		return "full"
	if sim.stored_count(id) < 1 and not sim.can_make(id):
		return "short"
	if not sim.can_place(id, tile, 0, int(there.get("uid", -1))):
		return "full"
	if not there.is_empty():
		sim.put_away(there)
	if sim.stored_count(id) < 1:
		sim.make(id)
	return "" if not sim.place_stored(id, tile, 0, now).is_empty() else "full"


static func _new(sim: Sim, id: String, tile: Vector2i, now: float) -> Dictionary:
	var item := {"id": id, "from_place": sim.state.crab.place, "skin": null, "uid": sim._uid(), "tile": [tile.x, tile.y], "turn": 0,
		"placed_utc": now, "placed_at": sim.state.crab.place, "memory": null}
	sim.state.home.items.append(item)
	return item


static func _have(sim: Sim, key: String) -> int:
	return sim.stored_count(key.trim_prefix(THING)) if key.begins_with(THING) else int(sim.state.bag.materials.get(key, 0))


static func _give(sim: Sim, key: String, n: int) -> void:
	if n < 0 and key.begins_with(THING):
		for i in -n:
			sim._take_stored(key.trim_prefix(THING))
	else:
		_into(sim.state, key, n)


static func _into(state: Dictionary, key: String, n: int) -> void:
	if key.begins_with(THING):
		for i in n:
			state.bag.stored_items.append({"id": key.trim_prefix(THING), "from_place": "long_sand", "skin": null})
	else:
		state.bag.materials[key] = int(state.bag.materials.get(key, 0)) + n


# --- A stroke -------------------------------------------------------------------------------------------------------


## One drag of a finger. It is worked out on a copy of the home, so what it comes to is known before anything is paid.
class Stroke extends RefCounted:
	var what := ""
	var tiles: Array[Vector2i] = []  ## Those that will change, in the order that works.
	var refused := {}  ## The others, and why.
	var _copy: Sim
	var _had := {}
	var _now := 0.0

	func _init(sim: Sim, kind: String, now: float) -> void:
		what = kind
		_now = now
		_copy = Sim.new(sim.content, 1)
		_copy.state = sim.state.duplicate(true)
		_had = _copy.state.bag.materials.duplicate()

	## The finger is over another tile. Returns whether anything came of it.
	func add(tile: Vector2i) -> bool:
		if tile in tiles or refused.has(tile):
			return false
		refused[tile] = "far"
		var before := tiles.size()
		var again := true
		while again:  # One square may be what another was waiting for.
			again = false
			for t: Vector2i in refused.keys():
				if refused[t] == "same":
					continue
				refused[t] = Groundwork.change(_copy, what, t, _now)
				if refused[t] == "":
					refused.erase(t)
					tiles.append(t)
					again = true
		return tiles.size() > before

	## What it takes, {material: how many}. Less than nothing is handed back.
	func cost() -> Dictionary:
		var out := {}
		for id: String in _copy.state.bag.materials:
			var gone := int(_had.get(id, 0)) - int(_copy.state.bag.materials[id])
			if gone != 0:
				out[id] = gone
		return out

	## Which material ran out, or "".
	func short_of() -> String:
		if "short" not in refused.values():
			return ""
		for t: Vector2i in refused:
			if refused[t] == "short" and what in Groundwork.SURFACES and _copy.terrace_of(t) == "" and Groundwork.needs_planks(_copy):
				for id: String in Groundwork.PLANKS:
					if int(_copy.state.bag.materials.get(id, 0)) < int(Groundwork.PLANKS[id]):
						return id
		var needs: Dictionary = House.cost_of(what) if House.is_ours(what) else (Groundwork.COST[what] if Groundwork.COST.has(what) else Either.price(_copy, what))
		for id: String in needs:
			if int(_copy.state.bag.materials.get(id, 0)) < int(needs[id]):
				return id
		return House.FLOOR.keys()[0] if what.begins_with("wall_") else ""  # For the floor under it.

	## Does it to the home itself. Returns the tiles that changed.
	func finish(sim: Sim, now: float) -> Array[Vector2i]:
		var out: Array[Vector2i] = []
		for t in tiles:
			if Groundwork.change(sim, what, t, now) == "":
				out.append(t)
		House.settle(sim)
		return out
