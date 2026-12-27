class_name SailBoat
extends RefCounted
## The boat in the garden, built a stage at a time (core/stages.gd, data/home/boat.json), and how far each stage takes it:
##   1  the hull: it can be rowed round the crab
##   2  the mast and sail: out to the deep water, where other fish are ("deep" in data/wildlife.json)
##   3  the lantern: out after dark
## Nothing of a trip is saved. It begins at home and ends there, whatever happens to the phone (play/pastimes/sailing.gd).
## The colours of its sail are kept in `look.sail`, as up to three colours like "f3e3c4".

const ID := "sail_boat"
const SAIL := 2
const LANTERN := 3
const STRIPES := 3
const USUAL := ["f6ead0", "d9694a"]


## What two of the stages take depends on what else there is in the game.
## JOIN: when "cloth" (core/weaving.gd) and "paper_lantern" have both come, write these costs into data/home/boat.json and
## take this away, together with its call in Stages.prepare.
static func prepare(objects: Dictionary) -> void:
	if not objects.has(ID):
		return
	var stages: Array = objects[ID].stages
	if "cloth" in Materials.ALL:
		stages[SAIL - 1].cost = {"planks": 3, "rope": 4, "cloth": 3}
	if objects.has("paper_lantern"):
		stages[LANTERN - 1].cost = {"copper": 2, "rope": 1, "paper_lantern": 1}
		stages[LANTERN - 1].after = [{"been": "sounding_caves"}]


static func built(thing: Dictionary) -> int:
	return Stages.built(thing) if thing.get("id", "") == ID else 0


## The colours of the sail, from the top down and over again. Whatever isn't a colour is left out.
static func sail(thing: Dictionary) -> Array:
	var look: Variant = thing.get("look")
	var said: Variant = look.get("sail") if look is Dictionary else null
	var out: Array = said.filter(func(c: Variant) -> bool: return c is String and c.length() == 6 and c.is_valid_hex_number()) if said is Array else []
	return out.slice(0, STRIPES) if not out.is_empty() else USUAL


## JOIN: call this with the colours of the cloth that went in, once the second stage is done.
static func hoist(sim: Sim, thing: Dictionary, colors: Array) -> void:
	if not thing.get("look") is Dictionary:
		thing.look = {}
	thing.look.sail = colors.slice(0, STRIPES)
	thing.look.sail = sail(thing)
	sim.dirty = true


## Why it can't go out now, as a line in data/home/boat.json, or "".
static func stops(thing: Dictionary, light: String, walking: bool, company: bool) -> String:
	if company:
		return "company"
	if walking:
		return "walking"
	return "dark" if light == "night" and built(thing) < LANTERN else ""
