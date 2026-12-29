class_name Shop
extends RefCounted
## Doris's shop, in the hall of her burrows: old furniture that she has dug up, and stone. She takes no money. She swaps it
## for whatever the player has too much of, presses that into her walls, which crumble, and so the hall fills with it.
##
## Three pieces stand there at a time, and each stays until somebody takes it. New ones come, and swaps with them, each time
## the player goes ashore, never by the clock, so that nobody who plays for an evening has to wait. Whoever has had a piece
## gets its pattern the next time they come in, and can make more, if they have been where its shells, wax or glass lie ("after").
##
## Kept in state.shop as {"stand": [id or "" for each place], "left": swaps, "back": whether they have been away since,
## "had": {id: how many}, "walls": [[material, how many show], ...] in the order they came}. play/shop.gd is what a touch does, and world/shop_view.gd draws it.

const PLACE := "burrows"
const PLACES := 3
const FIRST := ["hoop_chair", "painted_drawers", "frilled_lamp", "oval_mirror"]
const KEPT := ["button_couch", "shell_wardrobe", "letter_desk"]  ## The better ones, once she has told more.
const STONE := "stone"
const STONES := 2  ## So many for one swap.
const PRICE := {"hoop_chair": 6, "painted_drawers": 10, "frilled_lamp": 7, "oval_mirror": 9, "button_couch": 16, "shell_wardrobe": 16, "letter_desk": 13, STONE: 6}
const SWAPS := [2, 4]  ## At first, and once she has told more.
const TAKES := ["shells", "reeds", "wax", "fibre", "glass", "clay", "bark", "sandstone"]  ## Never what she has herself, nor wood.
const RARER := ["wax", "glass", "clay", "bark", "sandstone"]  ## She wants fewer of these: that many times the price.
const RARE := 0.6
const LEAVES := {"fibre": 20}  ## What the player keeps at least, of all they own.
const LEAVES_ELSE := 4
const OFFERED := 4  ## So many kinds at most.
const EACH := 1.5  ## So many of a material to one that shows in a wall,
const MOST := 110  ## and never more than these.


static func ensure(sim: Sim) -> void:
	var it: Dictionary = sim.state.get_or_add("shop", {})
	it.get_or_add("stand", ["", "", ""])
	it.get_or_add("left", SWAPS[0])
	it.get_or_add("back", true)
	it.get_or_add("had", {})
	it.get_or_add("walls", [])


static func of(sim: Sim) -> Dictionary:
	return sim.state.shop


## She has shown them round. The sign outside goes up with it.
static func is_open(sim: Sim) -> bool:
	return sim.content.places.has(PLACE) and Named.is_told(sim, "doris", "digs")


static func knows_you(sim: Sim) -> bool:
	return Named.is_told(sim, "doris", "hers")


static func swaps(sim: Sim) -> int:
	return SWAPS[int(knows_you(sim))]


static func left(sim: Sim) -> int:
	return clampi(int(of(sim).left), 0, swaps(sim))


static func pieces(sim: Sim) -> Array:
	return FIRST + (KEPT if knows_you(sim) else [])


## What stands in each place: an id, or "".
static func standing(sim: Sim) -> Array:
	return of(sim).stand.map(func(id: String) -> String: return id if PRICE.has(id) and sim.content.objects.has(id) else "")


static func went_ashore(sim: Sim) -> void:
	of(sim).back = true


## They have come in. Empty places are filled, and she has drawn whatever they took the last time. Returns those patterns.
static func come_in(sim: Sim, now: float) -> Array:
	if not is_open(sim) or not of(sim).back:
		return []
	var it := of(sim)
	it.back = false
	it.left = swaps(sim)
	for i in PLACES:
		if it.stand[i] == "":
			it.stand[i] = _next(sim)
	sim.dirty = true
	return it.had.keys().filter(func(id: String) -> bool: return id != STONE and sim.content.objects.has(id) and Deeds.met(sim, sim.content.objects[id].get("after", [])) and Patterns.learn(sim, id, now))


## One they haven't had, in order, or else the one they have had least often. Never two alike beside each other.
static func _next(sim: Sim) -> String:
	var it := of(sim)
	var best := ""
	for id: String in pieces(sim):
		if id not in it.stand and (best == "" or int(it.had.get(id, 0)) < int(it.had.get(best, 0))):
			best = id
	return best


# --- What she wants for it ----------------------------------------------------------------------------------------


static func price(what: String, material: String) -> int:
	return ceili(PRICE[what] * (RARE if material in RARER else 1.0))


static func keeps(material: String) -> int:
	return LEAVES.get(material, LEAVES_ELSE)


## The kinds she would take for it that they have along, those they have most of first. Never the last of anything.
static func takes(sim: Sim, what: String) -> Array:
	return _most(sim, what, func(m: String) -> int: return Carry.at_hand(sim, m))


## The same of what lies at home, for somebody who has too little along.
static func at_home(sim: Sim, what: String) -> Array:
	return _most(sim, what, func(m: String) -> int: return int(sim.state.bag.materials.get(m, 0)))


static func _most(sim: Sim, what: String, has: Callable) -> Array:
	var all := TAKES.filter(func(m: String) -> bool:
		return has.call(m) >= price(what, m) and int(sim.state.bag.materials.get(m, 0)) - price(what, m) >= keeps(m))
	all.sort_custom(func(a: String, b: String) -> bool:
		var by := [has.call(a), has.call(b)]
		return by[0] > by[1] if by[0] != by[1] else TAKES.find(a) < TAKES.find(b))
	return all.slice(0, OFFERED)


static func can_swap(sim: Sim, what: String, material: String) -> bool:
	return is_open(sim) and left(sim) > 0 and (what == STONE or what in standing(sim)) and material in takes(sim, what)


static func swap(sim: Sim, what: String, material: String) -> bool:
	if not can_swap(sim, what, material):
		return false
	var it := of(sim)
	var n := price(what, material)
	sim.state.bag.materials[material] = int(sim.state.bag.materials[material]) - n
	_press(it.walls, material, ceili(float(n) / EACH))
	it.left = left(sim) - 1
	it.had[what] = int(it.had.get(what, 0)) + 1
	if what == STONE:
		sim.state.bag.materials.stone = int(sim.state.bag.materials.get("stone", 0)) + STONES
		if not sim.state.bag.material_sources.has("stone"):
			sim.state.bag.material_sources.stone = PLACE
	else:
		it.stand[it.stand.find(what)] = ""
		sim.state.bag.stored_items.append({"id": what, "from_place": PLACE, "skin": null})
	sim.dirty = true
	return true


## The same as the last goes with that one, so that the list stays short.
static func _press(walls: Array, material: String, n: int) -> void:
	n = mini(n, MOST - walls.reduce(func(sum: int, run: Array) -> int: return sum + int(run[1]), 0))
	if n <= 0:
		return
	if not walls.is_empty() and walls[-1][0] == material:
		walls[-1][1] = int(walls[-1][1]) + n
	else:
		walls.append([material, n])


# --- Saving -------------------------------------------------------------------------------------------------------


## Ids this build doesn't know stay where they are: they come from a newer one.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.shop
	var stand: Variant = it.get("stand")
	if it.has("stand") and not (stand is Array and stand.size() == PLACES and stand.all(func(id: Variant) -> bool: return id is String)):
		said.append("shop.stand")
		it.erase("stand")
	if it.has("left") and not Mend.is_number(it.left):
		said.append("shop.left")
		it.erase("left")
	if it.has("back") and not it.back is bool:
		said.append("shop.back")
		it.back = true
	if it.has("had") and not it.had is Dictionary:
		said.append("shop.had")
		it.erase("had")
	for id: Variant in it.get("had", {}).keys():
		if not Mend.is_number(it.had[id]) or it.had[id] < 0:
			said.append("shop.had.%s" % id)
			it.had.erase(id)
	if it.has("walls") and not it.walls is Array:
		said.append("shop.walls")
		it.erase("walls")
	var sound: Array = it.get("walls", []).filter(func(run: Variant) -> bool: return run is Array and run.size() == 2 and run[0] is String and Mend.is_number(run[1]) and run[1] > 0)
	if sound.size() < it.get("walls", []).size():
		said.append("shop.walls")
		it.walls = sound.slice(0, MOST)
