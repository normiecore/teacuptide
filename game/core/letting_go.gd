class_name LettingGo
extends RefCounted
## Something in the satchel that isn't wanted. A pot is clay again, and anything else goes to a neighbour. Nothing is thrown
## away, and what comes only once stays (Presents.stays). Each go returns what it did, and undo() puts back exactly that.
##
## Clay that has been a pot teaches nothing the second time: state.pottery.again counts it, and Firing.add takes it off.

const KINDS := ["stored", "seed", "potted"]


## Which of the two it would be: "clay", "stone", "neighbour", or "" for what stays. `line` is {kind, id} and, for a thing, its key.
static func way(sim: Sim, line: Dictionary) -> String:
	if line.get("kind") not in KINDS or line.id in Rooms.TOO_BIG or not Presents.knows(sim.content, line) or Presents.held(sim, line) < 1:
		return ""
	var clay := made_of(sim, _next(sim, line)) if line.kind == "stored" else {}
	return "neighbour" if clay.is_empty() else "clay" if clay.has("clay") else "stone"


## What a pot of the player's own would be again, {material: n}. Nothing for one with flowers in it, and for anything else.
## Before any clay has been found it is a stone, as the wheel takes it.
static func made_of(sim: Sim, item: Dictionary) -> Dictionary:
	var id: String = item.get("id", "")
	var makes: Variant = "pot" if id in ["clay_pot", "clay_vase"] else Pottery.MAKES.find_key(id)
	if makes == null or Arranging.holds_any(item) or item.get("look") is Dictionary and item.look.get("flower") is String:
		return {}
	var n := Pottery.lumps_of(makes) / Pottery.gives(makes)
	var out := {"clay" if "clay" in Materials.shown(sim) else "stone": n}
	if makes == "nest":
		out.fibre = int(Pottery.NEST_COST.fibre)
	return out


static func _next(sim: Sim, line: Dictionary) -> Dictionary:
	return Presents._stored(sim, line)[0]


## Lets one of it go. Returns {pieces, got, lumps, who}, or {} if it stays.
static func go(sim: Sim, line: Dictionary) -> Dictionary:
	var how := way(sim, line)
	if how == "":
		return {}
	var got := made_of(sim, _next(sim, line)) if how != "neighbour" else {}
	var pieces := Presents.take(sim, [{"kind": line.kind, "id": line.id}.merged({"key": line.key} if line.has("key") else {})])
	if pieces.is_empty():
		return {}
	for m: String in got:
		sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + got[m]
	var lumps := int(got.get("clay", got.get("stone", 0)))
	sim.state.pottery.again = int(sim.state.pottery.get("again", 0)) + lumps
	sim.dirty = true
	return {"pieces": pieces, "got": got, "lumps": lumps, "who": somebody(sim) if how == "neighbour" else ""}


## Puts back what go() did last. Returns whether it could: what a pot was made of may have been used since.
static func undo(sim: Sim, done: Dictionary) -> bool:
	var bag: Dictionary = sim.state.bag
	if done.got.keys().any(func(m: String) -> bool: return int(bag.materials.get(m, 0)) < done.got[m]):
		return false
	for m: String in done.got:
		bag.materials[m] = int(bag.materials[m]) - done.got[m]
	sim.state.pottery.again = maxi(0, int(sim.state.pottery.get("again", 0)) - done.lumps)
	for piece: Dictionary in done.pieces:
		Presents.receive(sim, piece)
	return true


## Whoever has it now: somebody they have talked to, another one each visit. "" before they know anybody.
static func somebody(sim: Sim) -> String:
	var known := Folk.people().keys().filter(func(who: String) -> bool: return Folk.is_known(sim, who) and Folk.usual_place(sim, who) != "")
	return known[int(sim.state.visit.number) % known.size()] if not known.is_empty() else ""
