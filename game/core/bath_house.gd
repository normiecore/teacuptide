class_name BathHouse
extends RefCounted
## The bath house: a pool in the garden with room for four, built in stages (core/stages.gd). It is used from the first of
## them, and every one after that changes what it is like to sit there: a stove warms it, tiles show the player's own glazes
## and a roof keeps the rain off. play/home/bath.gd is what the player does with it.
##
## `look.tiles` on it is what its tiles are painted in: one or two of "WARE/GLAZE", the one there was most of first. It is
## worked out once, from the tiles that went in (Stages.parts), and friends are sent it as it is.
## `look.milky` is what somebody put in the water, "salt" or "soap" with the plant it smells of, and `look.milky_utc` when
## the water is clear again.

const ID := "bath_house"
const POOL := 1  ## The stages.
const STOVE := 2
const TILES := 3
const ROOF := 4
const TILE := "clay_tile"
const KNOWN := "clay_tiles"  ## Seen once the potter's wheel can make tiles for the floor.
const KEEPS := 1.5  ## How much longer the warmth stays with somebody who sat under its roof.
const CLOUDS := 20 * 3600.0  ## Seconds the water stays milky: until tomorrow.
const SALT := "salt"
const SOAP := "soap"
const GUESTS := {STOVE: 2, TILES: 2, ROOF: 3}  ## Animals in it at one time, by how much of it is built.


static func is_one(thing: Dictionary) -> bool:
	return thing.get("id") == ID


static func built(thing: Dictionary) -> int:
	return Stages.built(thing) if is_one(thing) else 0


static func is_warm(thing: Dictionary) -> bool:
	return built(thing) >= STOVE


## The first in the garden that is warm, or nothing.
static func warm(sim: Sim) -> Dictionary:
	for thing: Dictionary in sim.state.home.items:
		if is_warm(thing):
			return thing
	return {}


# --- Its tiles --------------------------------------------------------------------------------------------------------


## The last of the tiles is in. Keeps the two looks there were most of. A tile of two glazes counts half for each.
static func lay(sim: Sim, thing: Dictionary) -> void:
	if not is_one(thing) or built(thing) != TILES:
		return
	var many := {}
	for tile: Dictionary in Stages.parts(thing, TILE):
		var look := Pottery.tidy(tile.get("look"))
		for each: Array in [["ware", "glaze"], ["over", "over_glaze"]] if look.has("over") else [["ware", "glaze"], ["ware", "glaze"]]:
			var one := "%s/%s" % [look.get(each[0], Wares.PLAIN), look.get(each[1], "")]
			many[one] = int(many.get(one, 0)) + 1
	if many.is_empty():
		return
	var order := many.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return many[a] > many[b] or many[a] == many[b] and a < b)
	if not thing.get("look") is Dictionary:
		thing.look = {}
	thing.look.tiles = order.slice(0, 2)
	sim.dirty = true


## Whatever can't be read is left out. With none left it is painted as it comes.
static func tidy_tiles(from: Variant) -> Array:
	var out := []
	for one: Variant in from.slice(0, 8) if from is Array else []:
		if one is String and one.count("/") == 1 and Wares.is_one(one.get_slice("/", 0)) and out.size() < 2:
			var glaze: String = one.get_slice("/", 1)
			if (glaze == "" or Pottery._known(glaze) == glaze) and one not in out:
				out.append(one)
	return out


## Everything that makes one look different from another, as text, or "" for one like any other.
static func key(thing: Dictionary) -> String:
	var look: Variant = thing.get("look")
	if not look is Dictionary:
		return ""
	var tiles := ",".join(tidy_tiles(look.get("tiles"))) if built(thing) >= TILES else ""
	var milky := tidy_milky(look.get("milky"))
	return "" if tiles == "" and milky == "" else tiles + "|" + milky


# --- What is in the water ---------------------------------------------------------------------------------------------


static func tidy_milky(from: Variant) -> String:
	if from is String and (from == SALT or from == SOAP or from.begins_with(SOAP + ":") and Wardrobe.dyes().has(from.trim_prefix(SOAP + ":"))):
		return from
	return ""


static func is_clear(thing: Dictionary, now: float) -> bool:
	var look: Variant = thing.get("look")
	return not look is Dictionary or tidy_milky(look.get("milky")) == "" or Friends.number(look.get("milky_utc")) <= now


## What there is to put in: "salt", "soap", or "". Neither is asked for, so it is "" as well while there is none.
static func at_hand(sim: Sim) -> String:
	if not _bar(sim).is_empty():
		return SOAP
	return SALT if Friends.number(sim.state.bag.materials.get(SALT)) >= 1.0 else ""


static func _own(item: Dictionary, what: String, usual: Variant) -> Variant:
	return item.look.get(what, usual) if item.get("look") is Dictionary else usual


static func _bar(sim: Sim) -> Dictionary:
	for item: Variant in sim.state.bag.stored_items:
		if item is Dictionary and item.get("id") == SOAP and Friends.number(_own(item, "left", 1)) >= 1.0:
			return item
	return {}


## Puts some of it in, and the water stays like that until tomorrow. Returns what went in.
static func put_in(sim: Sim, thing: Dictionary, now: float) -> String:
	var what := at_hand(sim)
	if what == "" or not is_one(thing) or not is_clear(thing, now):
		return ""
	var milky := what
	if what == SOAP:
		var bar := _bar(sim)
		var scent: Variant = _own(bar, "scent", "")
		milky = tidy_milky("%s:%s" % [SOAP, scent])
		milky = milky if milky != "" else SOAP
		var left := int(_own(bar, "left", 1)) - 1
		if left > 0:
			bar.look.left = left
		else:
			sim.state.bag.stored_items.erase(bar)
	else:
		sim.state.bag.materials[SALT] = int(sim.state.bag.materials[SALT]) - 1
	if not thing.get("look") is Dictionary:
		thing.look = {}
	thing.look.milky = milky
	thing.look.milky_utc = now + CLOUDS
	sim.dirty = true
	return milky


## The water has cleared. Returns whether anything looks different.
static func settle(sim: Sim, now: float) -> bool:
	var changed := false
	for thing: Dictionary in sim.state.home.items:
		if is_one(thing) and thing.get("look") is Dictionary and thing.look.has("milky") and is_clear(thing, now):
			thing.look.erase("milky")
			thing.look.erase("milky_utc")
			sim.dirty = true
			changed = true
	return changed


static func shift(sim: Sim, by: float) -> void:
	for thing: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:
		if is_one(thing) and thing.get("look") is Dictionary and thing.look.has("milky_utc"):
			thing.look.milky_utc += by


# --- What comes from elsewhere ----------------------------------------------------------------------------------------


static func tidy(look: Dictionary) -> Dictionary:
	var out := {}
	var tiles := tidy_tiles(look.get("tiles"))
	if not tiles.is_empty():
		out.tiles = tiles
	if tidy_milky(look.get("milky")) != "":
		out.milky = tidy_milky(look.milky)
		out.milky_utc = Friends.moment(look.get("milky_utc"))
	return out


## A glaze this build doesn't know stays: it comes from a newer one, and is painted as it comes here.
static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if not is_one(item) or not item.get("look") is Dictionary:
		return
	var look: Dictionary = item.look
	if look.has("tiles") and not (look.tiles is Array and look.tiles.all(func(t: Variant) -> bool: return t is String)):
		said.append("bath_house.tiles")
		look.tiles = look.tiles.filter(func(t: Variant) -> bool: return t is String) if look.tiles is Array else []
	if look.has("milky") and not look.milky is String or look.has("milky") != look.has("milky_utc") or look.has("milky_utc") and not Mend.is_number(look.milky_utc):
		said.append("bath_house.milky")
		look.erase("milky")
		look.erase("milky_utc")
