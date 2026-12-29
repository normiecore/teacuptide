class_name WildFruit
extends RefCounted
## Fruit from the big trees that grow ashore by themselves: coconuts off the palms, pandanus, and quinces in the orchard. Each tree has one to pick
## at a time, and another a good while later. The tree shows which it is (Shore.show_fruit), and nobody is ever told to go.
## It gives the fruit and no seed. A seed is found on the beaches, or a cutting taken where Cuttings.AT has one, and one at home bears for good.
## Kept in state.wild_fruit as {place: {tree: {"back_utc": when there is another}}}. Whatever isn't in there has some, so
## older homes need nothing.

## The trees anybody can get to, by the tile they stand on, as in Cuttings.TREES, and what each bears. Tiles past the last column
## of Long Sand are on its far end. The palm at tile 15, 12 isn't here: it is for climbing (play/pastimes/lookout.gd).
const TREES := {
	"long_sand": {"tree_14_11": "coconut", "tree_15_9": "coconut", "tree_2_10": "coconut", "tree_0_8": "coconut", "tree_1_4": "coconut", "tree_14_5": "coconut", "tree_13_3": "coconut", "tree_1_0": "pandanus",
		"tree_18_6": "coconut", "tree_20_3": "coconut", "tree_29_4": "coconut", "tree_30_3": "coconut", "tree_17_2": "pandanus", "tree_25_2": "pandanus"},
	"dunes": {"tree_13_8": "pandanus"},
	"hill_terraces": {"tree_2_12": "quince", "tree_13_12": "quince", "tree_8_12": "quince", "tree_5_9": "quince", "tree_11_9": "quince", "tree_2_6": "quince", "tree_8_6": "quince", "tree_14_6": "quince",
		"tree_5_3": "quince", "tree_11_3": "quince", "tree_1_0": "quince", "tree_13_0": "quince"},
}
const BACK := 20.0 * 3600.0


static func ensure(sim: Sim) -> void:
	if not sim.state.get("wild_fruit") is Dictionary:
		sim.state.wild_fruit = {}


## What the tree there bears, or "" for one that has nothing to pick. In the dunes it has to have grown first (core/revive.gd).
static func on(sim: Sim, place: String, id: String) -> String:
	if place == "dunes" and Revive.step(sim, place) < Revive.LAST:
		return ""
	return TREES.get(place, {}).get(id, "")


static func back_at(sim: Sim, place: String, id: String) -> float:
	return float(sim.state.get("wild_fruit", {}).get(place, {}).get(id, {}).get("back_utc", 0.0))


static func is_ripe(sim: Sim, place: String, id: String, now: float) -> bool:
	return on(sim, place, id) != "" and now >= back_at(sim, place, id)


## The trees of a place that have been picked and have nothing yet.
static func bare(sim: Sim, place: String, now: float) -> Array:
	return TREES.get(place, {}).keys().filter(func(id: String) -> bool: return now < back_at(sim, place, id))


## One goes into the satchel. Returns what `undo` needs, or {}.
static func take(sim: Sim, place: String, id: String, now: float) -> Dictionary:
	if not is_ripe(sim, place, id, now):
		return {}
	var kind := on(sim, place, id)
	var gifts: Dictionary = sim.state.bag.gifts
	gifts[kind] = int(gifts.get(kind, 0)) + 1
	Colours.learn(sim, kind)
	ensure(sim)
	sim.state.wild_fruit.get_or_add(place, {})[id] = {"back_utc": now + BACK}
	sim.dirty = true
	return {"place": place, "id": id, "kind": kind}


## Back on the tree, unless it has been used since.
static func undo(sim: Sim, step: Dictionary) -> bool:
	if int(sim.state.bag.gifts.get(step.kind, 0)) < 1:
		return false
	sim.give_away(step.kind)
	var here: Dictionary = sim.state.wild_fruit.get(step.place, {})
	here.erase(step.id)
	if here.is_empty():
		sim.state.wild_fruit.erase(step.place)
	sim.dirty = true
	return true


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	for place: Dictionary in sim.state.get("wild_fruit", {}).values():
		for it: Dictionary in place.values():
			it.back_utc += by


## Places and trees from a newer build are kept as they are.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if not state.wild_fruit is Dictionary:
		said.append("wild_fruit")
		state.wild_fruit = {}
	Mend._keep(state.wild_fruit, "wild_fruit", said, func(v: Variant) -> bool: return v is Dictionary)
	for place: String in state.wild_fruit:
		Mend._keep(state.wild_fruit[place], "wild_fruit." + place, said, func(v: Variant) -> bool: return v is Dictionary and Mend.is_number(v.get("back_utc")))
