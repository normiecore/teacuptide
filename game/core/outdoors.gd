class_name Outdoors
extends RefCounted
## One thing of the player's own on ground they have cleared ashore (core/wild.gd): somewhere to sit, a lamp, water for the
## birds, a table, or a pot to plant in. A spot holds one, so a place stays as easy to walk about in as it was.
## Kept with what else is known of the spot, state.wild[place][spot].thing. It is what lay in the satchel, with
## "turn" in quarters, and whatever the same thing would have at home, such as "on" or "holds".

const SEAT := "seat"
const LAMP := "lamp"
const WATER := "water"
const TABLE := "table"
const POT := "pot"
const PICNIC := "picnic"  ## Opened, it has its cloth out in front of it, with room for one dish (play/outdoors.gd).
const THINGS := {"log_stool": SEAT, "deck_chair": SEAT, "flat_stone": SEAT, "lantern": LAMP, "stone_lantern": LAMP, "shell_lamp": LAMP, "paper_lantern": LAMP,
	"water_bowl": WATER, "bird_bath": WATER, "table": TABLE, "pot": POT, "picnic_hamper": PICNIC}

## Where an animal can be on them: [kind, where on the thing, which way to face]. "stool" is anything to sit on, "bath" a rim.
const SEATS := {"log_stool": ["stool", Vector3(0, 0.46, 0.02), 0.0], "deck_chair": ["stool", Vector3(0, 0.30, 0.06), 0.0], "flat_stone": ["stool", Vector3(0, 0.19, 0), 0.0],
	"water_bowl": ["bath", Vector3(-0.30, 0.235, 0.10), 1.2], "bird_bath": ["bath", Vector3(-0.32, 0.84, 0.10), 1.2]}


static func thing(sim: Sim, place: String, id: String) -> Dictionary:
	return Wild._entry(sim, place, id).get("thing", {})


static func use(it: Dictionary) -> String:
	return THINGS.get(it.get("id", ""), "")


## {spot: what stands there}, whether or not something grows in it.
static func at(sim: Sim, place: String) -> Dictionary:
	var out := {}
	var here: Dictionary = sim.state.get("wild", {}).get(place, {})
	for id: String in here:
		if here[id].has("thing"):
			out[id] = here[id].thing
	return out


## Everything of the player's that stands ashore, anywhere.
static func all(sim: Sim) -> Array:
	var out := []
	for place: String in sim.state.get("wild", {}):
		out.append_array(at(sim, place).values())
	return out


## How high the ground is that a plant would stand in there.
static func lift(sim: Sim, place: String, id: String) -> float:
	var it := thing(sim, place, id)
	return 0.0 if it.is_empty() else ObjectModels.soil(it.id)


## An empty pot is ground to plant in, like the bare spot it stands on.
static func is_empty_pot(sim: Sim, place: String, id: String) -> bool:
	return use(thing(sim, place, id)) == POT and not Wild.is_own(sim, place, id)


## What could stand on a bare spot: [["stored", key, the thing], ...], then [["made", id], ...] for what there is enough to make.
static func could_put(sim: Sim, place: String, id: String) -> Array:
	if not Wild.is_bare(sim, place, id) or Wild.first(place, id) in Cuttings.IN_WATER:
		return []
	var out := {}
	for item: Dictionary in sim.state.bag.stored_items:
		if THINGS.has(item.id):
			out[Sim.look_key(item)] = ["stored", Sim.look_key(item), item]
	var have := out.values().map(func(each: Array) -> String: return each[2].id)
	var rest := THINGS.keys().filter(func(what: String) -> bool: return what not in have and sim.content.objects.has(what))
	var now := rest.filter(func(what: String) -> bool: return Placing.can_make(sim, what))
	var later := rest.filter(func(what: String) -> bool: return what not in now and _is_at_home(sim, what))
	return out.values() + now.map(func(what: String) -> Array: return ["made", what]) + later.map(func(what: String) -> Array: return ["lacks", what])


## Whether it could be made if all that lies at home had been brought.
static func _is_at_home(sim: Sim, what: String) -> bool:
	var about: Dictionary = sim.content.objects[what]
	return not about.get("found", false) and Patterns.knows(sim, what) and about.cost.keys().all(func(m: String) -> bool: return int(sim.state.bag.materials.get(m, 0)) >= int(about.cost[m])) and Layered.can(sim, what)


# --- What can be done ---------------------------------------------------------------------------------------------
# As in core/wild.gd, each returns what Wild.undo needs.


## `what` is the key of its look, or the id of something still to be made.
static func put(sim: Sim, place: String, id: String, how: String, what: String, now: float) -> Dictionary:
	if not could_put(sim, place, id).any(func(each: Array) -> bool: return each[0] == how and each[1] == what):
		return {}
	var step := Wild._step(sim, place, id)
	if how == "made":
		sim.make(what)
		step.made = what
	else:
		sim.pick_stored(what)
	var it: Dictionary = sim.state.bag.stored_items.pop_back()
	step.put = it.duplicate(true)
	sim.was_made(it.id, now, it.get("memory") != "here_before")
	if it.get("memory") == "here_before":
		sim.mark_seen("unpacked")
	it.erase("fresh")
	it.turn = 0
	Wild._put(sim, place, id, {"t": now, "grows_utc": null, "thing": it})
	return step


## Back into the satchel, and what lay on it too.
static func stow(sim: Sim, place: String, id: String, now: float) -> Dictionary:
	var it := thing(sim, place, id)
	if it.is_empty() or Wild.is_own(sim, place, id):
		return {}
	var step := Wild._step(sim, place, id)
	step.was = step.was.duplicate(true)
	step.held = Placing.take_held(sim, it)
	it.erase("turn")
	it.erase("on")
	step.stowed = it
	sim.state.bag.stored_items.append(it)
	Wild._go(sim, place, id, now, false)
	return step


static func turn(sim: Sim, place: String, id: String) -> void:
	var it := thing(sim, place, id)
	it.turn = (int(it.get("turn", 0)) + 1) % 4
	sim.dirty = true


## The part of Wild.undo that is about a thing. Returns whether it could be done.
static func undo(sim: Sim, step: Dictionary) -> bool:
	var bag: Dictionary = sim.state.bag
	if step.has("put"):
		if thing(sim, step.place, step.id).is_empty():
			return false
		Placing.take_held(sim, thing(sim, step.place, step.id))
		bag.stored_items.append(step.put)
		if step.has("made"):
			sim.unmake(step.made)
	if step.has("stowed"):
		var i: int = range(bag.stored_items.size()).reduce(func(found: int, n: int) -> int: return n if is_same(bag.stored_items[n], step.stowed) else found, -1)
		if i < 0:
			return false
		bag.stored_items.remove_at(i)
		var held: Dictionary = step.held
		if not held.is_empty():
			step.was.thing.erase("holds")
			Placing.set_on(sim, step.was.thing, held.kind, held.id)  # Unless it has been eaten since.
	return true


## Whatever isn't whole goes, and what an older or a newer game knows and this one doesn't stays as it is.
static func mend(it: Dictionary, called: String, said: PackedStringArray) -> void:
	if not it.has("thing"):
		return
	if not (it.thing is Dictionary and it.thing.get("id") is String):
		said.append(called + ".thing")
		it.erase("thing")
		return
	if it.thing.has("turn") and not Mend.is_number(it.thing.turn):
		said.append(called + ".thing.turn")
		it.thing.turn = 0
	Mend._thing(it.thing, said)
