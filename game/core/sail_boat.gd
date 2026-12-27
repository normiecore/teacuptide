class_name SailBoat
extends RefCounted
## The boat in the garden, built a stage at a time (core/stages.gd, data/home/boat.json), and how far each stage takes it:
##   1  the hull: it can be rowed round the crab
##   2  the mast and sail: out to the deep water, where other fish are ("deep" in data/wildlife.json)
##   3  the lantern: out after dark
## Nothing of a trip is saved. It begins at home and ends there, whatever happens to the phone (play/pastimes/sailing.gd).
## The colours of its sail are kept in `look.sail`, as up to three colours like "f3e3c4", and the flowers they come from in
## `look.woven`. `look.light` is the colours of the two flowers pressed into the paper of its lantern.

const ID := "sail_boat"
const SAIL := 2
const LANTERN := 3
const STRIPES := 3
const USUAL := ["f6ead0", "d9694a"]


static func built(thing: Dictionary) -> int:
	return Stages.built(thing) if thing.get("id", "") == ID else 0


## The colours of the sail, from the top down and over again. Whatever isn't a colour is left out.
static func sail(thing: Dictionary) -> Array:
	var out := _colours(thing, "sail")
	return out.slice(0, STRIPES) if not out.is_empty() else USUAL


## The two colours of its lantern's light, or none for a plain one.
static func light(thing: Dictionary) -> Array:
	return _colours(thing, "light").slice(0, 2)


static func _colours(thing: Dictionary, part: String) -> Array:
	var look: Variant = thing.get("look")
	var said: Variant = look.get(part) if look is Dictionary else null
	return said.filter(func(c: Variant) -> bool: return c is String and c.length() == 6 and c.is_valid_hex_number()) if said is Array else []


## The player's own lantern has gone in, with its flowers.
static func hang(sim: Sim, thing: Dictionary) -> void:
	var own := Stages.parts(thing, "paper_lantern") if thing.id == ID else []
	if own.is_empty():
		return
	var flowers := Layered.parts(own[-1]).map(Layered.bare).filter(func(of: String) -> bool: return Wardrobe.dyes().has(of))
	if flowers.is_empty():
		return
	if not thing.get("look") is Dictionary:
		thing.look = {}
	thing.look.light = flowers.slice(0, 2).map(func(of: String) -> String: return Color(Wardrobe.dyes()[of]).to_html(false))
	sim.dirty = true


## Cloth has gone in. The sail gets the colours it was woven in, and those of any other that goes in later. One colour alone gets
## a paler one beside it, or nobody would see that it is woven.
static func weave(sim: Sim, thing: Dictionary, went: Dictionary) -> void:
	if thing.id != ID or not went.has(Weaving.CLOTH):
		return
	if not thing.get("look") is Dictionary:
		thing.look = {}
	var all := tidy(thing.look.get("woven"))
	for of: String in Weaving.colours(sim):
		if of not in all:
			all.append(of)
	thing.look.woven = all.slice(0, STRIPES)
	var tones: Array = thing.look.woven.map(func(of: String) -> String: return Pottery.colour(of).to_html(false))
	if tones.size() == 1:
		var only := Color(tones[0])
		tones.append((only.lerp(HomeKit.CREAM, 0.62) if thing.look.woven[0] != Pottery.WHITE else only.darkened(0.16)).to_html(false))
	thing.look.sail = tones


static func tidy(woven: Variant) -> Array:
	return Weaving.tidy(woven).slice(0, STRIPES)


static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if item.get("id") != ID or not item.get("look") is Dictionary:
		return
	for part: String in ["sail", "woven", "light"]:
		if item.look.has(part) and not (item.look[part] is Array and item.look[part].all(func(c: Variant) -> bool: return c is String)):
			said.append("sail_boat.%s" % part)
			item.look.erase(part)


## Why it can't go out now, as a line in data/home/boat.json, or "".
static func stops(thing: Dictionary, light: String, walking: bool, company: bool) -> String:
	if company:
		return "company"
	if walking:
		return "walking"
	return "dark" if light == "night" and built(thing) < LANTERN else ""
