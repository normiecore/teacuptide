class_name GlassGarden
extends RefCounted
## A garden in a jar (play/home/hung.gd): one small plant under glass, which needs nothing and never dies. What went in is
## kept with it, so that it comes out again as it was. Saved in the jar's `look`: `plant` is which, `from` whether it was a
## seed, a plant that was dug up or something picked, `was` the plant itself if it was dug up, and `rich` that there is soil from the leaf heap in it.

const ID := "glass_garden"
## What stays small enough. Each has its drawing in look/models/home/hung.gd.
const SMALL := ["sea_daisy", "fan_flower", "paper_daisy", "coral_daisy", "sky_daisy", "lagoon_daisy", "pigface", "sea_spinach", "silver_grass", "nest_fern", "tree_fern", "taro",
	"beach_glory", "blue_glory", "midnight_glory", "moonflower", "blush_moonflower", "boronia", "white_boronia"]
const FROM := ["potted", "seed", "gift"]


static func plant(jar: Dictionary) -> String:
	return str(_look(jar).get("plant", "")) if _look(jar).get("plant") is String else ""


static func is_rich(jar: Dictionary) -> bool:
	return is_same(_look(jar).get("rich"), true)


static func _look(jar: Dictionary) -> Dictionary:
	return jar.look if jar.get("look") is Dictionary else {}


static func has(sim: Sim, kind: String, id: String) -> bool:
	match kind:
		"potted": return MakeSpace.potted(sim, id) > 0
		"seed": return int(sim.state.bag.seeds.get(id, 0)) > 0
		"gift": return int(sim.state.bag.gifts.get(id, 0)) > 0
	return false


## What is in the satchel that would go in: [kind, id], plants first, then seeds, then what was picked.
static func choices(sim: Sim) -> Array:
	var out := []
	for kind: String in FROM:
		for id: String in SMALL:
			if has(sim, kind, id):
				out.append([kind, id])
	return out


static func can_put(sim: Sim, jar: Dictionary, kind: String, id: String) -> bool:
	return jar.get("id") == ID and kind in FROM and id in SMALL and has(sim, kind, id)


## Out of the satchel and into the jar. Whatever was there goes back first.
static func put(sim: Sim, jar: Dictionary, kind: String, id: String) -> bool:
	if not can_put(sim, jar, kind, id):
		return false
	var was := {}
	match kind:
		"potted":
			was = MakeSpace.next_potted(sim, id)
			sim.state.bag.potted.remove_at(sim.state.bag.potted.find_custom(func(p: Dictionary) -> bool: return is_same(p, was)))
		"seed": sim.state.bag.seeds[id] = int(sim.state.bag.seeds[id]) - 1
		"gift": sim.give_away(id)
	take(sim, jar)
	if not jar.get("look") is Dictionary:
		jar.look = {}
	jar.look.merge({"plant": id, "from": kind}, true)
	if not was.is_empty():
		jar.look.was = was
	sim.dirty = true
	return true


## Back into the satchel as it went in. Returns [kind, id], or [] if there was nothing.
static func take(sim: Sim, jar: Dictionary) -> Array:
	var id := plant(jar)
	if id == "":
		return []
	var kind: String = jar.look.from if jar.look.get("from") in FROM else "seed"
	if kind == "potted" and not jar.look.get("was") is Dictionary:
		kind = "seed"
	match kind:
		"potted": sim.state.bag.potted.append(jar.look.was)
		"gift": sim.state.bag.gifts[id] = int(sim.state.bag.gifts.get(id, 0)) + 1
		_: sim.state.bag.seeds[id] = int(sim.state.bag.seeds.get(id, 0)) + 1
	for key: String in ["plant", "from", "was"]:
		jar.look.erase(key)
	if jar.look.is_empty():  # Just like any other of its kind again.
		jar.erase("look")
	sim.dirty = true
	return [kind, id]


## A leaf heap with soil in it, while this jar has none of it yet, or {}.
static func heap_for(sim: Sim, jar: Dictionary) -> Dictionary:
	return Heap.ready(sim, Sim.tile_of(jar)) if not is_rich(jar) and jar.has("tile") else {}


## A handful from the leaf heap, no more than one picking makes. Moss comes up in it.
static func enrich(sim: Sim, jar: Dictionary) -> bool:
	var heap := heap_for(sim, jar)
	if heap.is_empty() or not Heap.handful(sim, heap):
		return false
	if not jar.get("look") is Dictionary:
		jar.look = {}
	jar.look.rich = true
	sim.dirty = true
	return true


static func mend(jar: Dictionary, said: PackedStringArray) -> void:
	if jar.get("id") != ID or not jar.get("look") is Dictionary:
		return
	var look: Dictionary = jar.look
	if look.has("rich") and not look.rich is bool:
		said.append("glass_garden.look.rich")
		look.erase("rich")
	if look.has("plant") and not look.plant is String:
		said.append("glass_garden.look.plant")
		look.erase("plant")
		if look.get("was") is Dictionary and look.was.get("id") is String:
			look.plant = look.was.id
	if not look.has("plant"):
		look.erase("from")
		look.erase("was")
		return
	if look.has("was"):
		var some := [look.was]
		Mend.potted(some, 2, said)
		if some.is_empty():
			said.append("glass_garden.look.was")
			look.erase("was")
	if look.get("from") not in FROM or look.from == "potted" and not look.has("was"):
		said.append("glass_garden.look.from")
		look.from = "potted" if look.has("was") else "seed"


## What a friend's phone is told of it.
static func tidy(look: Dictionary) -> Dictionary:
	var out := {}
	if look.get("plant") in SMALL:
		out.plant = look.plant
	if look.get("rich") is bool and look.rich:
		out.rich = true
	return out
