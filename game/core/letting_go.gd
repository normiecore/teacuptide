class_name LettingGo
extends RefCounted
## Throwing something in the satchel away. A pot is clay again, and anything else is gone. What comes only once, or is meant for
## somebody, stays (`refuses` says why), and what somebody may be sorry about is asked about first (`asks`). Each go() returns
## what it did, and undo() puts back exactly that.
##
## Clay that has been a pot teaches nothing the second time: state.pottery.again counts it, and Firing.add takes it off.

const KINDS := ["stored", "seed", "potted", "gift", "dish", "material", "keepsake"]


## Why this can't go, as an id under "stays" in the words for friends, or "" if it can. "no" is for what there is no such button for.
static func refuses(sim: Sim, line: Dictionary) -> String:
	var kind: String = line.get("kind", "")
	if kind == "carry":
		return "stays_carry"
	if kind == "rod" or kind == "material" and Materials.SPECIAL.has(line.id):
		return "stays_once"
	if kind not in KINDS or not Presents.knows(sim.content, line):
		return "no"
	if Presents.held(sim, line) > 0:
		return ""
	if kind == "stored":  # There may be one all the same, and something about it that keeps it here.
		for item: Dictionary in sim.state.bag.stored_items:
			if item.id == line.id and (not line.has("key") or Sim.look_key(item) == line.key):
				return Presents.stays(sim, "stored", line.id, item)
		return "no"
	var why := Presents.stays(sim, kind, line.id)
	return why if why != "" else "no"


## How many of it could go.
static func most(sim: Sim, line: Dictionary) -> int:
	return Presents.held(sim, line) if refuses(sim, line) == "" else 0


## What is asked before so many of it go, as an id in words.json under "throw", or "".
static func asks(sim: Sim, line: Dictionary, n := 1) -> String:
	match line.kind:
		"keepsake": return "ask_find"
		"stored":
			if line.id in Rooms.TOO_BIG:
				return "ask_house"
			for item: Dictionary in Presents._stored(sim, line).slice(0, n):
				if is_same(item.get("gifted"), true):
					return "ask_given"
				if not (item.get("by") as Array if item.get("by") is Array else []).is_empty():
					return "ask_by"
				if item.get("memory") is String:
					return "ask_past"
		"seed", "potted":
			if n >= Presents.held(sim, line) and _is_last(sim, line):
				return "ask_last"
	return ""


## Whether there is nothing of this plant anywhere else: none that grows at home, no seed and none dug up.
static func _is_last(sim: Sim, line: Dictionary) -> bool:
	var other := "potted" if line.kind == "seed" else "seed"
	return Presents.held(sim, {"kind": other, "id": line.id}) < 1 and not Rooms.garden(sim).plants.any(func(p: Dictionary) -> bool: return p.id == line.id)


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


## Lets so many of it go. Returns {pieces, got, lumps, n, pack}, or {} if it stays.
static func go(sim: Sim, line: Dictionary, n := 1) -> Dictionary:
	n = mini(n, most(sim, line))
	if n < 1:
		return {}
	var pack: Dictionary = Carry.pack(sim).duplicate()
	var pieces := Presents.take(sim, [{"kind": line.kind, "id": line.id, "many": n}.merged({"key": line.key} if line.has("key") else {})])
	if pieces.is_empty():
		return {}
	var got := {}
	for piece: Dictionary in pieces:
		var back := made_of(sim, piece.item) if line.kind == "stored" else {}
		for m: String in back:
			got[m] = int(got.get(m, 0)) + back[m]
	for m: String in got:
		sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + got[m]
	var lumps := int(got.get("clay", got.get("stone", 0)))
	sim.state.pottery.again = int(sim.state.pottery.get("again", 0)) + lumps
	Carry.pack(sim)  # Less of it may be in there now.
	sim.dirty = true
	return {"pieces": pieces, "got": got, "lumps": lumps, "n": n, "pack": pack}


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
		if piece.kind == "material" and not sim.ashore:  # Out of the satchel it came, and not only out of the storehouse.
			sim.state.pack[piece.id] = maxi(int(sim.state.pack.get(piece.id, 0)), int(done.pack.get(piece.id, 0)))
	Carry.pack(sim)
	return true
