class_name Weaving
extends RefCounted
## What is on the loom can come off as a rug, or be kept as cloth: one piece for every stripe. Cloth is made by hand, so no
## machine makes it (core/refine.gd), and it goes into finer curtains, beds and sails for the second price of a thing
## (core/either.gd). The colours last woven stay in state.cloth as [flower, ...], and whatever is made of cloth has them.

const LOOM := "loom"
const CLOTH := "cloth"
const EACH := {"fibre": 2}  ## What one piece of cloth takes, as much as a stripe of a rug (play/home/craft.gd).
const ROWS := 20  ## Rows of wool in one piece.
const MOST := 5  ## Stripes in one web.


static func ensure(state: Dictionary) -> void:
	if not state.has("cloth"):
		state.cloth = []


## Whatever of this can be colours of cloth.
static func tidy(from: Variant) -> Array:
	return from.filter(func(s: Variant) -> bool: return s is String and (s == Pottery.WHITE or Wardrobe.dyes().has(s))).slice(0, MOST) if from is Array else []


## What so many pieces take: long grass, or without enough of it cotton heads or wool, {what: how much}. What is spun of
## fleece is counted in rows, as when it is knitted. With too little of anything it says how much grass.
static func cost_of(stripes: int, sim: Sim = null) -> Dictionary:
	var grass := {"fibre": int(EACH.fibre) * stripes}
	if sim == null or Either.can_pay(sim, grass):
		return grass
	if int(sim.state.bag.gifts.get(Fleece.COTTON, 0)) >= stripes:
		return {Fleece.COTTON: stripes}
	if Tailoring.wool(sim) >= ROWS * stripes:
		return {Tailoring.WOOL: ROWS * stripes}
	return grass


static func can_keep(sim: Sim, stripes: int) -> bool:
	var cost := cost_of(stripes, sim)
	return not cost.has("fibre") or Either.can_pay(sim, cost)


## The colours a thing made of cloth would have now.
static func colours(sim: Sim) -> Array:
	var last := tidy(sim.state.get("cloth"))
	return last if not last.is_empty() else [Pottery.WHITE]


## Takes the web off the loom as cloth. Returns how many pieces.
static func keep(sim: Sim, loom: Dictionary, stripes: Array) -> int:
	var bag: Dictionary = sim.state.bag
	if stripes.is_empty() or not can_keep(sim, stripes.size()):
		return 0
	var cost := cost_of(stripes.size(), sim)
	if cost.has(Fleece.COTTON):
		for i in stripes.size():
			sim.give_away(Fleece.COTTON)
	elif cost.has(Tailoring.WOOL):
		Tailoring.take_wool(sim, int(cost[Tailoring.WOOL]))
	else:
		bag.materials.fibre = int(bag.materials.fibre) - int(cost.fibre)
	bag.materials[CLOTH] = int(bag.materials.get(CLOTH, 0)) + stripes.size()
	bag.material_sources.get_or_add(CLOTH, sim.state.crab.place)
	sim.state.cloth = stripes.duplicate()
	loom.look.erase("stripes")
	sim.mark_seen("made:" + CLOTH)
	sim.dirty = true
	return stripes.size()


## Whether this second price is paid in cloth, so that the thing keeps its colours.
static func is_of(cost: Dictionary) -> bool:
	return cost.has(CLOTH)
