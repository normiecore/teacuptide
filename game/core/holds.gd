class_name Holds
extends RefCounted
## Dishes and picked things kept on furniture, each in a place of its own: a pantry, a drying rack. Saved on the thing
## itself as look.on, a list as long as there are places, with null or {kind, id, t} in each. Keepsakes are in core/shelf.gd.

const ROOM := {"pantry": 6, "kitchen_counter": 2, "drying_rack": 4, "bunch_hook": 3, "flower_boots": 3, "dining_table": 4, "round_table": 2, "long_dining_table": 6, "tiled_table": 4, "dish_cupboard": 6, "washed_bottle": 1, "washed_tin": 1, "diver_boots": 2}
const KINDS := {"pantry": ["dish"], "kitchen_counter": ["dish", "gift"], "drying_rack": ["gift"], "bunch_hook": ["gift"], "flower_boots": ["gift"], "dining_table": ["dish"], "round_table": ["dish"], "long_dining_table": ["dish"], "tiled_table": ["dish"], "dish_cupboard": ["keepsake", "thing"], "washed_bottle": ["gift"], "washed_tin": ["keepsake", "gift"], "diver_boots": ["gift"]}
const ONLY_STEMS := ["drying_rack", "bunch_hook", "flower_boots", "washed_bottle", "diver_boots"]
## What has a stem to hang it by or stand it up on.
const STEMS := ["pigface", "sea_spinach", "beach_glory", "sea_daisy", "fan_flower", "moonflower", "nest_fern", "ginger", "silver_grass", "paper_daisy", "coast_rosemary", "banksia", "grass_tree",
	"coral_daisy", "blue_glory", "blush_moonflower", "plum_ginger", "sky_daisy", "lagoon_daisy", "midnight_glory", "beach_hibiscus", "tree_fern", "tea_tree", "boronia", "white_boronia"]
const DRIES_IN := 86400.0


static func on(item: Dictionary) -> Array:
	var look: Variant = item.get("look")
	var all: Array = [] if look == null else look.get("on", [])
	all = all.duplicate()
	all.resize(ROOM.get(item.get("id", ""), 0))
	return all


static func count(item: Dictionary) -> int:
	return on(item).filter(func(each: Variant) -> bool: return each != null).size()


static func fits(item: Dictionary, kind: String, id: String) -> bool:
	return kind in KINDS.get(item.get("id", ""), []) and (item.id not in ONLY_STEMS or id in STEMS or item.id == Dried.RACK and Dried.is_fruit(id)) and (item.id != Meals.CUPBOARD or Meals.is_ware(kind, id))


## Out of the satchel and into place `slot`, or the first that is free. Returns where it is now, or -1. A "thing" is one of
## the bowls from the wheel, by its id or by the key of its look, and lies there whole as `item`.
static func put(sim: Sim, item: Dictionary, kind: String, id: String, now: float, slot := -1) -> int:
	var all := on(item)
	if slot < 0 or slot >= all.size() or all[slot] != null:
		slot = all.find(null)
	if slot < 0 or not fits(item, kind, id.get_slice(":", 0) if kind == "thing" else id):
		return -1
	var each := {"kind": kind, "id": id, "t": now}
	match kind:
		"dish":
			if not Kitchen.take_bowl(sim, id):
				return -1
		"keepsake":
			if id not in sim.state.bag.keepsakes:
				return -1
			sim.state.bag.keepsakes.erase(id)
		"thing":
			each.item = Meals.take_stored(sim, id)
			if each.item.is_empty():
				return -1
			each.id = each.item.id
		_:
			if not sim.give_away(id):
				return -1
	all[slot] = each
	_keep(sim, item, all)
	return slot


## Back into the satchel. Returns what it was, or {}.
static func take(sim: Sim, item: Dictionary, slot: int) -> Dictionary:
	var all := on(item)
	if slot < 0 or slot >= all.size() or all[slot] == null:
		return {}
	var was: Dictionary = all[slot]
	all[slot] = null
	match was.kind:
		"dish":
			if not was.has("done"):  # Eaten already. Only the bowl is left.
				Kitchen.give_bowl(sim, was.id)
		"keepsake": sim.state.bag.keepsakes.append(was.id)
		"thing": sim.state.bag.stored_items.append(was.item if was.get("item") is Dictionary else {"id": was.id, "from_place": "long_sand", "skin": null})
		_: sim.state.bag.gifts[was.id] = int(sim.state.bag.gifts.get(was.id, 0)) + 1
	_keep(sim, item, all)
	return was


static func clear(sim: Sim, item: Dictionary) -> void:
	for i in on(item).size():
		take(sim, item, i)


static func is_dry(each: Dictionary, now: float) -> bool:
	return now - float(each.t) >= DRIES_IN


## The phone's clock went back, and what hangs up to dry waits no longer for it.
static func shift(sim: Sim, by: float) -> void:
	for item: Dictionary in Rooms.items(sim).filter(func(i: Dictionary) -> bool: return ROOM.has(i.id)):
		for each: Variant in on(item):
			if each != null:
				each.t = float(each.t) + by


## Empty, it is just like any other of its kind again.
static func _keep(sim: Sim, item: Dictionary, all: Array) -> void:
	var look: Dictionary = item.look if item.get("look") != null else {}
	if all.any(func(each: Variant) -> bool: return each != null):
		look.on = all
	else:
		look.erase("on")
	if look.is_empty():
		item.erase("look")
	else:
		item.look = look
	sim.dirty = true
