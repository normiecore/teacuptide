class_name Bouquets
extends RefCounted
## Flowers with no pot: held together, wrapped in paper and tied with a bow, on the workbench. A bouquet is a thing of its own
## and holds its stems as a pot does (core/arranging.gd). Saved with it as look.paper, one of PAPERS, and look.bow, "plain" or
## the flower whose colour it has. Without a bow a blade of grass holds it.
## Paper is made there and then, of what it was asked for, and nobody carries any. Changed or taken off, what it was made of
## goes back.

const ID := "bouquet"
const PAPERS := {"bark": 1, "reeds": 2, "fibre": 2}  ## What paper is made of, and how much of it goes into a sheet.
const TIE := "fibre"  ## A bow is one long blade of this.
const PLAIN := "plain"
const RIM := Vector2(0.44, 0.135)  ## Where the stems part, as Arranging.mouth has it for a pot.


static func is_one(item: Dictionary) -> bool:
	return item.get("id") == ID


## An empty one on the bench. It is in the satchel meanwhile, as a pot is, and sweep() takes it away again if it stays empty.
static func begin(sim: Sim) -> Dictionary:
	var item := {"id": ID, "from_place": sim.state.crab.place, "skin": null, "look": {}}
	sim.state.bag.stored_items.append(item)
	return item


static func paper(item: Dictionary) -> String:
	return item.get("look", {}).get("paper", "")


static func bow(item: Dictionary) -> String:
	return item.get("look", {}).get("bow", "")


## Which bows it could have: none, plain, and in the colour of each flower that is in it.
static func bows(item: Dictionary) -> Array:
	var out := ["", PLAIN]
	for s: Dictionary in Arranging.stems(item):
		if s.id not in out and Wardrobe.dyes().has(s.id):
			out.append(s.id)
	return out


## What there is enough for, in turn: none, and each kind of paper. The one it has counts as there.
static func papers(sim: Sim, item: Dictionary) -> Array:
	return [""] + PAPERS.keys().filter(func(m: String) -> bool: return m == paper(item) or int(sim.state.bag.materials.get(m, 0)) >= PAPERS[m])


static func _give(sim: Sim, id: String, n: int) -> void:
	sim.state.bag.materials[id] = int(sim.state.bag.materials.get(id, 0)) + n
	sim.dirty = true


static func put_paper(sim: Sim, item: Dictionary, what: String) -> bool:
	if what == paper(item):
		return true
	if what != "" and (not PAPERS.has(what) or int(sim.state.bag.materials.get(what, 0)) < PAPERS[what]):
		return false
	if PAPERS.has(paper(item)):
		_give(sim, paper(item), PAPERS[paper(item)])
	item.look.erase("paper")
	if what != "":
		_give(sim, what, -PAPERS[what])
		item.look.paper = what
	return true


static func tie(sim: Sim, item: Dictionary, what: String) -> bool:
	if what == bow(item):
		return true
	if bow(item) == "":
		if int(sim.state.bag.materials.get(TIE, 0)) < 1:
			return false
		_give(sim, TIE, -1)
	elif what == "":
		_give(sim, TIE, 1)
	item.look.erase("bow")
	if what != "":
		item.look.bow = what
	sim.dirty = true
	return true


## One with nothing left in it is no bouquet. What held it goes back. Returns whether it was one of those.
static func sweep(sim: Sim, item: Dictionary) -> bool:
	if not is_one(item) or Arranging.holds_any(item):
		return false
	put_paper(sim, item, "")
	tie(sim, item, "")
	for list: Array in [sim.state.home.items, sim.state.bag.stored_items]:
		for i in range(list.size() - 1, -1, -1):
			if is_same(list[i], item):
				list.remove_at(i)
	sim.dirty = true
	return true


## Only what can be drawn, from wherever it came.
static func tidy(look: Dictionary) -> Dictionary:
	var out := {}
	if look.get("paper") is String and PAPERS.has(look.paper):
		out.paper = look.paper
	if look.get("bow") is String and (look.bow == PLAIN or Wardrobe.dyes().has(look.bow)):
		out.bow = look.bow
	return out


## A paper or a flower this build doesn't know comes from a newer one, and stays.
static func mend_look(look: Dictionary, said: PackedStringArray) -> void:
	for part: String in ["paper", "bow"]:
		if look.has(part) and not look[part] is String:
			said.append("bouquet.look." + part)
			look.erase(part)
