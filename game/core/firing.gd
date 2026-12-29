class_name Firing
extends RefCounted
## What a potter learns, and what is in the fires. Both are kept in state.pottery:
##   lumps  how many lumps of clay have gone into finished pieces. It never goes down, and it is what opens the next thing.
##   book   every mixed glaze that has come out of a fire here, {id: {"t": when}}. See core/glazes.gd.
##   fires  the pieces in a fire now: [{item, many, fire, walks, done_utc}].
##   again  lumps that have been a pot before and were made clay again. The next so many don't count.
##
## A piece with a mixed glaze goes into a fire. It is done when the crab next gets where it is going, or after as long as a
## walk takes if it stays where it is, as in core/refine.gd. Then it waits for somebody to open the fire. Nothing cracks,
## burns or is ever lost, and when the fire is put away the pieces come along.

const PART := "glazes"  ## Mixing, in Unfold.PARTS.
const MIX := "mix"
const TWO := "two"
const DRAW := "draw"
const WAX := "wax"
## What opens after how many lumps, the nearest first. The ways to decorate have a name of their own; the rest are shapes, as
## Pottery.MAKES has them.
const LADDER := [{"id": MIX, "opens": 8}, {"id": "cup", "opens": 20}, {"id": "tiles", "opens": 30}, {"id": TWO, "opens": 40}, {"id": "jug", "opens": 70}, {"id": DRAW, "opens": 110},
	{"id": "jar", "opens": 170}, {"id": WAX, "opens": 240}, {"id": "teapot", "opens": 330}, {"id": "great_jar", "opens": 440},
	{"id": "fountain", "opens": 600}]
const FIRES := {"ring": "fire_ring", "kiln": "kiln"}
const COATS := 4.0  ## Lumps of clay that one ash and one thing from the shore will glaze.
const HOLDS := 6  ## Pieces in one kind of fire at once.
const READY := "clay_8"  ## Seen once there is clay enough behind somebody to begin mixing.


static func ensure(sim: Sim) -> void:
	if sim.state.get("pottery") is Dictionary:
		_know_tiles(sim)
		return
	sim.state.pottery = {"lumps": 0, "book": {}, "fires": []}
	add(sim, _made_before(sim))


## A home from before any of this gets a lump for each pot that can still be found in it.
static func _made_before(sim: Sim) -> int:
	var n := 0
	for item: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:
		n += int(item.get("id") in Shelf.CLAY)
		for pot: Variant in item.get("pots") if item.get("pots") is Array else []:
			n += int(pot is Dictionary)
	return n


static func lumps(sim: Sim) -> int:
	return int(sim.state.get("pottery", {}).get("lumps", 0))


static func add(sim: Sim, n: int) -> void:
	var before := mini(n, int(sim.state.pottery.get("again", 0)))  # It has been a pot already (core/letting_go.gd).
	if before > 0:
		sim.state.pottery.again = int(sim.state.pottery.again) - before
		sim.dirty = true
		n -= before
	if n <= 0:
		return
	sim.state.pottery.lumps = lumps(sim) + n
	if lumps(sim) >= int(LADDER[0].opens):
		sim.mark_seen(READY)
	_know_tiles(sim)
	sim.dirty = true


## Something else may wait for the tiles (core/bath_house.gd).
static func _know_tiles(sim: Sim) -> void:
	if knows(sim, "tiles"):
		sim.mark_seen(BathHouse.KNOWN)


static func step_of(id: String) -> Dictionary:
	for step: Dictionary in LADDER:
		if step.id == id:
			return step
	return {}


## Whether this can be done here. Whatever isn't in LADDER always could be. Mixing waits for its turn as well.
static func knows(sim: Sim, id: String) -> bool:
	var step := step_of(id)
	if step.is_empty():
		return true
	return lumps(sim) >= int(step.opens) and (id != MIX or Unfold.knows(sim, PART))


## The next few things to come, the nearest first.
static func ahead(sim: Sim, most := 3) -> Array:
	return LADDER.filter(func(s: Dictionary) -> bool: return not knows(sim, s.id)).slice(0, most)


# --- What it takes ----------------------------------------------------------------------------------------------------


## Everything a piece takes: its clay, one of either thing in its glaze for every COATS lumps, and a little wax to draw with.
static func price(sim: Sim, makes: String, look := {}) -> Dictionary:
	var cost := Pottery.price(sim, makes)
	for key: String in ["ware", "over"]:
		if Glazes.is_one(look.get(key)):
			for m: String in [Glazes.all()[look[key]].ash, Glazes.all()[look[key]].shore]:
				cost[m] = int(cost.get(m, 0)) + ceili(Pottery.lumps_of(makes) / COATS)
	if not look.get("wax", []).is_empty():
		cost.wax = 1
	return cost


## What there is too little of for that, {material: how many more}.
static func lacks(sim: Sim, cost: Dictionary) -> Dictionary:
	var out := {}
	for m: String in cost:
		var more := int(cost[m]) - int(sim.state.bag.materials.get(m, 0))
		if more > 0:
			out[m] = more
	return out


# --- The fires --------------------------------------------------------------------------------------------------------


## Which kinds of fire stand anywhere at home.
static func there(sim: Sim) -> Array:
	var items := Rooms.items(sim)
	return FIRES.keys().filter(func(fire: String) -> bool: return items.any(func(i: Dictionary) -> bool: return i.id == FIRES[fire]))


static func kind_of(thing_id: String) -> String:
	for fire: String in FIRES:
		if FIRES[fire] == thing_id:
			return fire
	return ""


static func inside(sim: Sim, fire: String) -> Array:
	return sim.state.get("pottery", {}).get("fires", []).filter(func(e: Dictionary) -> bool: return e.fire == fire)


static func has_room(sim: Sim, fire: String) -> bool:
	return inside(sim, fire).size() < HOLDS


## Which fire a piece needs, or "" for one that is finished as it comes off the wheel.
static func needs(look: Dictionary) -> String:
	for key: String in ["ware", "over"]:
		if Glazes.is_one(look.get(key)):
			return Glazes.all()[look[key]].fire
	return ""


## Takes what the piece costs and puts it in the fire. Returns what went in, or {} without enough or without room.
static func put_in(sim: Sim, look: Dictionary, makes: String, now: float) -> Dictionary:
	var fire := needs(look)
	var cost := price(sim, makes, look)
	if fire == "" or not fire in there(sim) or not has_room(sim, fire) or not lacks(sim, cost).is_empty():
		return {}
	var item := Pottery.piece(sim, look, makes, cost)
	pay(sim, cost)
	add(sim, Pottery.lumps_of(makes))
	var entry := {"item": item, "many": Pottery.gives(makes), "fire": fire, "walks": int(sim.state.crab.walks), "done_utc": now + sim.walk_seconds()}
	sim.state.pottery.fires.append(entry)
	sim.dirty = true
	return entry


static func pay(sim: Sim, cost: Dictionary) -> void:
	for m: String in cost:
		sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) - int(cost[m])


static func is_done(sim: Sim, entry: Dictionary, now: float) -> bool:
	return int(sim.state.crab.walks) > int(entry.walks) or float(entry.done_utc) <= now


static func ready(sim: Sim, fire: String, now: float) -> Array:
	return inside(sim, fire).filter(func(e: Dictionary) -> bool: return is_done(sim, e, now))


## One piece comes out, into the satchel. Returns the glazes on it that nobody here had seen before.
static func take(sim: Sim, entry: Dictionary, now: float) -> Array:
	sim.state.pottery.fires.erase(entry)
	for i in int(entry.many):
		sim.state.bag.stored_items.append(entry.item.duplicate(true))
	var news := []
	for key: String in ["ware", "over"]:
		var id: Variant = entry.item.look.get(key)
		if Glazes.is_one(id) and not Glazes.knows(sim, id):
			sim.state.pottery.book[id] = {"t": now}
			news.append(id)
	sim.dirty = true
	return news


## What was in a fire that isn't at home any more comes along into the satchel, done or not. Returns how many pieces.
static func rescue(sim: Sim, now: float) -> int:
	var stands := there(sim)
	var left: Array = sim.state.pottery.fires.filter(func(e: Dictionary) -> bool: return e.fire not in stands)
	for entry: Dictionary in left:
		take(sim, entry, now)
	return left.size()


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	for entry: Dictionary in sim.state.get("pottery", {}).get("fires", []):
		entry.done_utc = float(entry.done_utc) + by


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.pottery
	if not Mend.is_number(it.get("lumps")) or int(it.lumps) < 0:
		said.append("pottery.lumps")
		it.lumps = 0
	if it.has("again") and (not Mend.is_number(it.again) or int(it.again) < 0):
		said.append("pottery.again")
		it.erase("again")
	if not it.get("book") is Dictionary:
		said.append("pottery.book")
		it.book = {}
	for id: String in it.book.keys():
		if not it.book[id] is Dictionary or not Mend.is_number(it.book[id].get("t")):
			said.append("pottery.book." + id)
			it.book[id] = {"t": 0.0}  # It has been seen, whenever that was.
	if not it.get("fires") is Array:
		said.append("pottery.fires")
		it.fires = []
	for i in range(it.fires.size() - 1, -1, -1):
		var e: Variant = it.fires[i]
		if not e is Dictionary or not e.get("item") is Dictionary or not e.item.get("id") is String:
			said.append("pottery.fires[%d]" % i)
			it.fires.remove_at(i)
			continue
		if not e.item.get("look") is Dictionary:
			said.append("pottery.fires[%d].look" % i)
			e.item.look = {}
		e.item.look = Pottery.tidy(e.item.look)
		for part: Array in [["many", 1], ["walks", 0], ["done_utc", 0.0]]:
			if not Mend.is_number(e.get(part[0])):
				said.append("pottery.fires[%d].%s" % [i, part[0]])
				e[part[0]] = part[1]
		e.many = clampi(int(e.many), 1, Pottery.TILES)
		if not FIRES.has(e.get("fire")):
			said.append("pottery.fires[%d].fire" % i)
			e.fire = "ring"
