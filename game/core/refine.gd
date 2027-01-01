class_name Refine
extends RefCounted
## The storehouse, and the machines that turn what is found into something better: a saw makes planks of wood, and a kiln
## bricks of clay. The giant crab's walking works them. What is put in is done when the crab next gets where it is going,
## or after as long as a walk takes if it stays where it is, and then it goes to the storehouse or the pile, as soon as somebody is at home (play/home/yard.gd).
## Nothing runs out, breaks or is ever lost: what is still in there can be had back, and so it is when the machine is put away.
##
## A machine keeps {n, walks, done_utc} in its look: how many times over it was filled, how many walks the crab had made by
## then, and when it is done at the latest. Empty, it has none of them.
##
## More than PLAIN times over is kept beside it as `more`, because builds up to 20261230.521 take away an `n` they don't know.
## They leave `more` alone, so nothing is lost there either.
##
## One with "or" takes something else just as well, which was picked and lies with the gifts: a whole coconut, whose husk is
## what ropes are made of. Filled with that, the look has "of": its name.
##
## Which machine comes after which is said with "after" in data/home/yard.json, and NEXT is that order. Only the next one is
## ever shown before it is known (the storehouse's page, play/yard_page.gd).

## What goes in, how much of it each time over, what comes out, how much, and how many times over it can be filled at once.
const MACHINES := {
	"saw_bench": {"from": "driftwood", "takes": 2, "to": "planks", "gives": 1, "most": 16, "each": 8},  # A second blade came later (data/home/yard.json).
	"kiln": {"from": "clay", "takes": 1, "to": "bricks", "gives": 2, "most": 8},
	"rope_walk": {"from": "fibre", "takes": 3, "to": "rope", "gives": 1, "most": 8, "each": 2, "or": {"from": "coconut", "takes": 1}},  # Built in stages: so many more for `each` of them.
}
const PLAIN := 8
const NEXT := ["storehouse", "saw_bench", "kiln", "rope_walk", Wheel.ID]
const FIRST := "storehouse"
const USED := "planks_used"  ## Seen once something stands on planks or is made of them, or a second load has been sawn. The kiln waits for it, so that the saw is enjoyed first.


static func is_machine(id: String) -> bool:
	return MACHINES.has(id)


## What goes in and how much of it each time over, {from, takes}: the usual, or what it takes as well when `of` is that.
static func way(id: String, of := "") -> Dictionary:
	var other: Dictionary = MACHINES[id].get("or", {})
	return other if of != "" and other.get("from", "") == of else {"from": MACHINES[id].from, "takes": MACHINES[id].takes}


## What it was filled with.
static func inside(machine: Dictionary) -> Dictionary:
	return way(machine.id, str(machine.look.get("of", "")) if machine.get("look") is Dictionary else "")


## How much there is of something that could go in.
static func has(sim: Sim, from: String) -> int:
	return int(_pocket(sim, from).get(from, 0))


static func _pocket(sim: Sim, from: String) -> Dictionary:
	return sim.state.bag.materials if from in Materials.ALL else sim.state.bag.gifts


## The machine that makes this, or "".
static func maker_of(material: String) -> String:
	for id: String in MACHINES:
		if MACHINES[id].to == material:
			return id
	return Weaving.LOOM if material == Weaving.CLOTH else ""


## How many times over it is filled now.
static func load_of(machine: Dictionary) -> int:
	var look: Variant = machine.get("look")
	if not is_machine(machine.get("id", "")) or not look is Dictionary or not (Mend.is_number(look.get("n")) or Mend.is_number(look.get("more"))):
		return 0
	return clampi(int(look.get("n", 0)) + int(look.get("more", 0)), 0, int(MACHINES[machine.id].most))


## How much comes out of what is in it.
static func comes_of(machine: Dictionary) -> int:
	return load_of(machine) * int(MACHINES[machine.id].gives)


static func is_done(sim: Sim, machine: Dictionary, now: float) -> bool:
	if load_of(machine) == 0:
		return false
	var look: Dictionary = machine.look
	if Mend.is_number(look.get("walks")) and int(sim.state.crab.walks) > int(look.walks):
		return true
	return not Mend.is_number(look.get("done_utc")) or float(look.done_utc) <= now


static func is_working(sim: Sim, machine: Dictionary, now: float) -> bool:
	return load_of(machine) > 0 and not is_done(sim, machine, now)


## The most times over it can be filled at once. `stages` is how many of its stages are done, if it has any.
static func room(id: String, stages := 99) -> int:
	var about: Dictionary = MACHINES[id]
	return mini(int(about.most), int(about.get("each", about.most)) * stages)


## The most times over it could be filled with what there is.
static func could_take(sim: Sim, id: String, stages := 99, of := "") -> int:
	var goes_in := way(id, of)
	return mini(room(id, stages), has(sim, goes_in.from) / int(goes_in.takes))


## Fills it so many times over. Returns how many times it was, which is none while something is in it or without enough.
static func fill(sim: Sim, machine: Dictionary, times: int, now: float, of := "") -> int:
	if not is_machine(machine.id) or load_of(machine) > 0:
		return 0
	var n := clampi(times, 0, could_take(sim, machine.id, Stages.built(machine), of))
	if n == 0:
		return 0
	var goes_in := way(machine.id, of)
	if goes_in.from in Materials.ALL:
		sim.state.bag.materials[goes_in.from] = int(sim.state.bag.materials[goes_in.from]) - n * int(goes_in.takes)
	else:
		for i in n * int(goes_in.takes):
			sim.give_away(goes_in.from)
	if not machine.get("look") is Dictionary:
		machine.look = {}
	machine.look.erase("more")
	if n > PLAIN:
		machine.look.more = n - PLAIN
	machine.look.merge({"n": mini(n, PLAIN), "walks": int(sim.state.crab.walks), "done_utc": now + sim.walk_seconds()}, true)
	machine.look.erase("of")
	if goes_in.from != MACHINES[machine.id].from:
		machine.look.of = goes_in.from
	sim.dirty = true
	return n


## Has back what is in it, before it is done. Returns how much of it.
static func take_back(sim: Sim, machine: Dictionary) -> int:
	var went_in := inside(machine)
	return _out_of(sim, machine, went_in.from, load_of(machine) * int(went_in.takes))


## Takes what has been made. Returns how much.
static func collect(sim: Sim, machine: Dictionary, now: float) -> int:
	if not is_done(sim, machine, now):
		return 0
	var made: String = MACHINES[machine.id].to
	sim.state.bag.material_sources.get_or_add(made, sim.state.crab.place)
	if made == "planks" and sim.seen("made:planks"):
		sim.mark_seen(USED)
	return _out_of(sim, machine, made, comes_of(machine))


static func _out_of(sim: Sim, machine: Dictionary, material: String, n: int) -> int:
	var pocket := _pocket(sim, material)
	pocket[material] = int(pocket.get(material, 0)) + n
	_empty(machine)
	sim.dirty = true
	return n


static func _empty(machine: Dictionary) -> void:
	for key: String in ["n", "more", "walks", "done_utc", "of"]:
		machine.look.erase(key)
	if machine.look.is_empty():
		machine.erase("look")


## It goes into the satchel, and whatever is in it goes along, made or not.
static func clear(sim: Sim, machine: Dictionary) -> void:
	if load_of(machine) == 0:
		return
	if collect(sim, machine, float(sim.state.last_seen_utc)) == 0:
		take_back(sim, machine)
	else:  # What waits for the first planks or bricks need not wait for the next.
		sim.mark_seen("made:" + str(MACHINES[machine.id].to))


static func shift(sim: Sim, by: float) -> void:
	for item: Dictionary in Rooms.items(sim):
		if load_of(item) > 0 and Mend.is_number(item.look.get("done_utc")):
			item.look.done_utc = float(item.look.done_utc) + by


## What friends may see of it: that it is full, and when it is done.
static func tidy(id: String, look: Dictionary) -> Dictionary:
	if not Friends.is_number(look.get("n")) or not Friends.is_number(look.get("done_utc")):
		return {}
	return {"n": clampi(Friends.whole(look.n), 1, int(MACHINES[id].most)), "done_utc": Friends.moment(look.done_utc)}


## Leaves out what can't be read. Filled without knowing when is done now, so that nothing in it is lost.
static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if not is_machine(item.get("id", "")) or not item.get("look") is Dictionary:
		return
	var look: Dictionary = item.look
	if look.has("n") and not (Mend.is_number(look.n) and int(look.n) >= 1 and int(look.n) <= int(MACHINES[item.id].most)):
		said.append("%s.look.n" % item.id)
		_empty(item)
		return
	if look.has("more") and not (Mend.is_number(look.more) and int(look.more) >= 1 and int(look.more) <= int(MACHINES[item.id].most) - PLAIN):
		said.append("%s.look.more" % item.id)
		look.erase("more")
	if look.has("of") and (not look.of is String or MACHINES[item.id].get("or", {}).get("from", "") != look.of):  # Then it was the usual.
		said.append("%s.look.of" % item.id)
		look.erase("of")
	for key: String in ["walks", "done_utc"]:
		if look.has(key) and not Mend.is_number(look[key]):
			said.append("%s.look.%s" % [item.id, key])
			look.erase(key)


# --- What comes next --------------------------------------------------------------------------------------------------


## The first of them that hasn't been made yet, or "".
static func next(sim: Sim) -> String:
	for id: String in NEXT:
		if not Deeds.holds(sim, {"made": id}):
			return id
	return ""


## What that one still waits for: [[the line about it in data/home/yard.json, whether it has come]].
static func waits_for(sim: Sim, id: String) -> Array:
	return sim.content.objects[id].get("after", []).map(func(want: Dictionary) -> Array:
		var named: Dictionary = want.any[0] if want.get("any") is Array else want  # Of several ways, the first is the one to tell.
		return ["wait_%s_%s" % [Deeds.kind_of(named), str(named[Deeds.kind_of(named)]).replace(":", "_")], Deeds.holds(sim, want)])


## Where to get something that is made: {how, place, when} as Sim.where_is() has it. `how` is "ready" with some waiting at the
## machine, "working" while it is being made, "machine" for one that only has to be filled, "satchel" for one that waits in there,
## "to_make" for one that could be made, and "unknown" before that, or "storehouse" or "workbench" when those come first.
static func where_is(sim: Sim, material: String, now: float) -> Dictionary:
	var id := maker_of(material)
	var how := "unknown"
	if id == Weaving.LOOM:
		how = "no_loom"
	elif next(sim) == FIRST:
		how = "storehouse" if Patterns.knows(sim, FIRST) else "workbench"
	if Patterns.knows(sim, id):
		how = "satchel" if sim.stored_count(id) > 0 else "to_make"
	for item: Dictionary in Rooms.items(sim):
		if item.id == id:
			var is_now := "ready" if is_done(sim, item, now) else "working" if load_of(item) > 0 else "machine"
			if is_now == "ready" or how not in ["ready", "working"]:
				how = is_now if id != Weaving.LOOM else "loom"
	return {"how": "made_" + how, "place": sim.state.crab.place, "when": ""}
