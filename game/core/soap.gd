class_name Soap
extends RefCounted
## Bars of soap, made at the workbench of a coconut, some driftwood for its ash and, if they like, one flower. A wash with it
## has more bubbles, and the flower's scent stays on the clothes. No wash needs any.
## A bar is a thing like any other, with {scent: a flower or "", left: washes} as its look.

const ID := "soap"
const PART := "soap"  ## In Unfold.PARTS.
const OF := "coconut"
const GIVES := 2
const WASHES := 4


static func tidy(look: Variant) -> Dictionary:
	var from: Dictionary = look if look is Dictionary else {}
	return {"scent": from.scent if Wardrobe.dyes().has(from.get("scent")) else "", "left": clampi(Friends.whole(from.get("left"), WASHES), 1, WASHES)}


## What can go in for its scent now: whatever they have picked that has a colour. One coconut is kept for the soap itself.
static func scents(sim: Sim) -> Array:
	return Wardrobe.dyes().keys().filter(func(id: String) -> bool: return id != OF and int(sim.state.bag.gifts.get(id, 0)) > 0)


static func has_coconut(sim: Sim) -> bool:
	return int(sim.state.bag.gifts.get(OF, 0)) > 0


## The wood has been paid for by core/workshop.gd.
static func make(sim: Sim, scent: String, from: String) -> Array:
	sim.give_away(OF)
	if scent in scents(sim):
		sim.give_away(scent)
	else:
		scent = ""
	var out := []
	for i in GIVES:
		out.append({"id": ID, "from_place": from, "skin": null, "look": {"scent": scent, "left": WASHES}})
	return out


static func give_back(sim: Sim, bar: Dictionary) -> void:
	for id: String in [OF, tidy(bar.get("look")).scent]:
		if id != "":
			sim.state.bag.gifts[id] = int(sim.state.bag.gifts.get(id, 0)) + 1


## The bars in the satchel to choose from at a wash, one of each scent. One that has been begun goes first.
static func to_hand(sim: Sim) -> Array:
	var out := {}
	for item: Dictionary in sim.state.bag.stored_items:
		if item.id == ID:
			var it := tidy(item.get("look"))
			if not out.has(it.scent) or it.left < tidy(out[it.scent].get("look")).left:
				out[it.scent] = item
	return out.values()


## One wash with this bar, from the satchel or where it lies. After the last there is none of it left. Returns its scent.
static func use(sim: Sim, bar: Dictionary) -> String:
	for list: Array in [sim.state.bag.stored_items, sim.state.home.items]:
		var i := list.find_custom(func(item: Dictionary) -> bool: return is_same(item, bar))
		if i < 0 or bar.get("id") != ID:
			continue
		bar.look = tidy(bar.get("look"))
		bar.look.left -= 1
		if bar.look.left <= 0:
			list.remove_at(i)
		sim.dirty = true
		return bar.look.scent
	return ""
