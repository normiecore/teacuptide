class_name Deck
extends RefCounted
## The deck on the flat at the far end of Long Sand, which the sea covers at every high tide. Mr Dace would like somewhere
## dry to put his chair. The player lays it out of driftwood, a little at a time if they like: whatever they have goes in,
## and nothing waits for it. He opens his chair on it for good, and a second one stands there once his story has got to that.
##
## Kept in state.deck as {"up": whether it is done, "given": {material: how many so far}}. play/rack.gd is what a touch
## does, and world/rack_view.gd draws it.

const PLACE := "long_sand"
const FAVOUR := "f_deck"
const COST := {"driftwood": 14, "fibre": 4}
const TILE := Vector2i(27, 12)  ## Its middle, where the chair stands.
const TOP := 0.40  ## Over the highest water (FarSand.FULL).


static func of(sim: Sim) -> Dictionary:
	var it: Variant = sim.state.get("deck")
	return it if it is Dictionary else {}


static func is_up(sim: Sim) -> bool:
	return bool(of(sim).get("up", false))


## Whether it is marked out on the sand: once he has said what is the matter.
static func is_asked(sim: Sim) -> bool:
	return is_up(sim) or Favours.is_open(sim, FAVOUR) or not of(sim).get("given", {}).is_empty()


static func given(sim: Sim, material: String) -> int:
	return int(of(sim).get("given", {}).get(material, 0))


static func wants(sim: Sim) -> Dictionary:
	var out := {}
	if not is_up(sim):
		for m: String in COST:
			if given(sim, m) < int(COST[m]):
				out[m] = int(COST[m]) - given(sim, m)
	return out


## From 0 to 1.
static func share(sim: Sim) -> float:
	return 1.0 if is_up(sim) else mini(given(sim, "driftwood"), int(COST.driftwood)) / float(COST.driftwood)


## What would go in now, out of the satchel.
static func could_give(sim: Sim) -> Dictionary:
	var out := {}
	var wanted := wants(sim)
	for m: String in wanted:
		var n := mini(int(wanted[m]), Carry.at_hand(sim, m))
		if n > 0:
			out[m] = n
	return out


## Puts in whatever there is that it still wants. Returns what went in.
static func put_in(sim: Sim) -> Dictionary:
	var out := could_give(sim)
	if out.is_empty():
		return out
	if not sim.state.get("deck") is Dictionary:
		sim.state.deck = {}
	var so_far: Dictionary = of(sim).get_or_add("given", {})
	for m: String in out:
		sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - int(out[m])
		so_far[m] = int(so_far.get(m, 0)) + int(out[m])
	if wants(sim).is_empty():
		of(sim).up = true
		of(sim).erase("given")
		sim.mark_seen("deck_up")
	sim.dirty = true
	return out


# --- Saving -------------------------------------------------------------------------------------------------------


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.deck
	if it.has("up") and not it.up is bool:
		said.append("deck.up")
		it.erase("up")
		if not it.has("given"):  # It only goes without that once it is done.
			it.up = true
	if it.has("given") and not it.given is Dictionary:
		said.append("deck.given")
		it.erase("given")
	for m: Variant in it.get("given", {}).keys():
		if not Mend.is_number(it.given[m]):
			said.append("deck.given.%s" % m)
			it.given.erase(m)
