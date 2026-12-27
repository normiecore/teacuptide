class_name Linen
extends RefCounted
## The rules for a bed's quilt, the cloth of a picnic and the towel of a bath. While one is off its thing it is a garment
## nobody can wear (core/wardrobe.gd): in the basket or on a line, with `of`, the uid of the thing it belongs to, which is
## drawn bare for as long. It washes and dries as clothes do (core/laundry.gd). Dry, it goes back by itself from the basket
## and with a touch from a line, and it always can before: nobody has to wash anything. Without its thing it is nothing.
## Dried on a line or a rail it leaves `fresh` in the look of its thing: the flower it smells of, or "sun". Whoever lies or
## sits there next is warm for a good while, and then that is used up.

const SLOT := "linen"
const FROM := {"bed": "quilt", "canopy_bed": "quilt", "wide_bed": "quilt", "bed_roll": "thin_quilt", "wide_bed_roll": "thin_quilt", "picnic_blanket": "picnic_cloth", "bath_tub": "bath_towel"}
const PIECES := {
	"quilt": {"id": "quilt", "name": "Quilt", "slot": SLOT, "base": "d9694a"},
	"thin_quilt": {"id": "thin_quilt", "name": "Quilt", "slot": SLOT, "base": "6fa0a8"},
	"picnic_cloth": {"id": "picnic_cloth", "name": "Picnic blanket", "slot": SLOT, "base": "d9694a"},
	"bath_towel": {"id": "bath_towel", "name": "Towel", "slot": SLOT, "base": "d9694a"},
}


static func is_linen(item: Dictionary) -> bool:
	return PIECES.has(item.get("id"))


## What belongs to this thing and is off it now, or {}.
static func off(sim: Sim, thing: Dictionary) -> Dictionary:
	if FROM.has(thing.get("id")) and thing.has("uid"):
		for item: Dictionary in Wardrobe.items(sim):
			if is_linen(item) and int(item.get("of", -1)) == int(thing.uid):
				return item
	return {}


## Which drawing of a thing it is now: without its cloth while that is off.
static func drawn(sim: Sim, thing: Dictionary, usual: String) -> String:
	return usual + "~bare" if FROM.has(thing.id) and not off(sim, thing).is_empty() else usual


## Off it comes, into the basket. Returns it.
static func take(sim: Sim, thing: Dictionary, now: float) -> Dictionary:
	if not FROM.has(thing.get("id")) or not off(sim, thing).is_empty():
		return {}
	var item := Wardrobe.find(sim, FROM[thing.id], now)
	item.of = int(thing.uid)
	if Wardrobe.dyes().has(thing.get("skin")):
		item.dye = thing.skin
	elif thing.id == "canopy_bed" and thing.get("look") is Dictionary and thing.look.get("stripes") is Array and not thing.look.stripes.is_empty() and Wardrobe.dyes().has(thing.look.stripes[0]):
		item.dye = thing.look.stripes[0]  # Its quilt goes with its curtains.
	return item


## In the basket, and not washed yet.
static func waits(item: Dictionary) -> bool:
	return is_linen(item) and item.at == "basket" and not Laundry.is_wet(item)


## Back where it belongs, as it is. Returns whether it is fresh from the line.
static func put_back(sim: Sim, item: Dictionary) -> bool:
	var fresh: bool = item.get("aired", false) and not Laundry.is_wet(item)
	var thing := _thing(sim, item)
	if fresh and not thing.is_empty():
		if not thing.get("look") is Dictionary:
			thing.look = {}
		thing.look.fresh = item.scent if Wardrobe.dyes().has(item.get("scent")) else "sun"
	Wardrobe.items(sim).erase(item)
	sim.dirty = true
	return fresh


static func _thing(sim: Sim, item: Dictionary) -> Dictionary:
	for thing: Dictionary in Rooms.items(sim):
		if int(thing.uid) == int(item.get("of", -1)) and FROM.get(thing.id) == item.id:
			return thing
	return {}


## Whatever has lost its thing is gone with it, as that has a cloth again wherever it is now. An older build may have let
## somebody wear one. Returns whether anything changed.
static func tidy(sim: Sim) -> bool:
	var changed := false
	for item: Dictionary in Wardrobe.items(sim).filter(is_linen):
		if _thing(sim, item).is_empty():
			Wardrobe.items(sim).erase(item)
			changed = true
		elif item.at not in ["basket", "line"]:
			Wardrobe.take_off(sim, int(item.uid))
			changed = true
		elif item.at == "basket" and item.get("aired", false):  # The line it was dry on has been put away.
			put_back(sim, item)
			changed = true
	sim.dirty = sim.dirty or changed
	return changed


## What a thing smells of, for whoever lies down on it now: a flower, "sun", or "" for nothing. It is used up by this.
static func enjoy(sim: Sim, thing: Dictionary) -> String:
	var look: Variant = thing.get("look")
	if not look is Dictionary or not look.get("fresh") is String:
		return ""
	var fresh: String = look.fresh
	look.erase("fresh")
	sim.dirty = true
	return fresh if Wardrobe.dyes().has(fresh) else "sun"
