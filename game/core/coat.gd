class_name Coat
extends RefCounted
## How a hut or a cottage looks: what its roof is of, and the colours of its roof, its walls and its door. It is kept as the
## `skin` of the house, where other things keep the colour of a flower, so it goes wherever the house goes. A house nobody
## has changed has none and looks as it always did.
##
## Colours cost nothing. Another roof costs what it is made of, and what the old one was made of comes back.
## play/house_look.gd lets the player try one on at home first, and look/models/coat_models.gd draws it.

const MARK := "=coat/"
const PARTS := ["roof", "tint", "wall", "door"]
const USUAL := {"hut": ["shingle", "cedar", "sea", "coral"], "cottage": ["tile", "terracotta", "white", "blue"]}
const MUCH := {"hut": 3, "cottage": 5}  ## Times what one square of such a roof costs in a house drawn with Build.
const ROOFS := ["tile", "shingle", "thatch", "turf", "copper"]
## The first of each is how that roof is drawn. They are what such a roof can be: fired clay and its glazes, wood new and
## weathered, grass through the year, and copper from the day it is laid until it is green.
const TINTS := {
	"tile": {"terracotta": "c4603f", "brick": "8e4a3b", "sand": "d6ab74", "slate": "667682", "moss": "76906a", "teal": "3f8790"},
	"shingle": {"cedar": "a5674a", "honey": "c9975a", "silver": "aaaea6", "driftwood": "8b7a68", "charcoal": "565a60", "sea": "7ea09a"},
	"thatch": {"straw": "d9b66a", "weathered": "a89a82", "reed": "b39a5e"},
	"turf": {"green": "6f9a52", "summer": "a9a35a", "seagrass": "5f8c74"},
	"copper": {"green": "6fb5a4", "new": "c9784a", "brown": "82594a"}}
const WALLS := {
	"hut": {"sea": "8fb0a8", "white": "ece4d4", "silver": "b3ada2", "ochre": "cdab74", "red": "a5533f", "charcoal": "5c5e62"},
	"cottage": {"white": "f3e8d4", "sand": "e2c59a", "ochre": "dcbc86", "pink": "e5b5a2", "sage": "b9c6a6", "sky": "abc4cb"}}
const DOORS := {"coral": "d9694a", "blue": "3f7f92", "mustard": "d9a23c", "leaf": "5b8a50", "plum": "82506e", "cream": "efe2c8"}


static func has(id: String) -> bool:
	return USUAL.has(Sites.of(id))


## What the whole of it is now, as {roof, tint, wall, door}. Whatever makes no sense is as it usually is.
static func of(thing: Dictionary) -> Dictionary:
	return read(Sites.of(thing.get("id", "")), thing.get("skin"))


static func read(id: String, skin: Variant) -> Dictionary:
	var out := {}
	if not USUAL.has(id):
		return out
	for i in PARTS.size():
		out[PARTS[i]] = USUAL[id][i]
	if not skin is String or not skin.begins_with(MARK):
		return out
	var said: PackedStringArray = skin.trim_prefix(MARK).split(".")
	if said.size() != PARTS.size():
		return out
	if said[0] in ROOFS:
		out.roof = said[0]
		out.tint = said[1] if TINTS[said[0]].has(said[1]) else usual_tint(id, said[0])
	if WALLS[id].has(said[2]):
		out.wall = said[2]
	if DOORS.has(said[3]):
		out.door = said[3]
	return out


## The same as it is saved, or null for a house as it usually looks.
static func written(id: String, coat: Dictionary) -> Variant:
	var parts := PARTS.map(func(part: String) -> String: return coat[part])
	return null if parts == USUAL[Sites.of(id)] else MARK + ".".join(parts)


static func usual_tint(id: String, roof: String) -> String:
	return USUAL[id][1] if USUAL[id][0] == roof else TINTS[roof].keys()[0]


static func is_one(skin: Variant) -> bool:
	return skin is String and skin.begins_with(MARK)


## The colours there are of one part, as {name: colour}.
static func colours(id: String, part: String, roof: String) -> Dictionary:
	return TINTS[roof] if part == "tint" else WALLS[Sites.of(id)] if part == "wall" else DOORS


## The look of the house whose room somebody is in, above or below. {} if nobody can say.
static func of_room(sim: Sim) -> Dictionary:
	if not sim.state.get("rooms") is Dictionary:
		return {}
	for n: Variant in sim.state.rooms:
		if is_same(sim.state.rooms[n], sim.state.home):
			for house: Dictionary in Rooms.garden(sim).items:
				if has(house.id) and Rooms.has_room(house) and int(house.room) == Loft.below(int(str(n))):
					return of(house)
	return {}


# --- What it costs ------------------------------------------------------------------------------------------------------


static func cost_of(id: String, roof: String) -> Dictionary:
	var out := {}
	for m: String in House.ROOF_COST[roof]:
		out[m] = int(House.ROOF_COST[roof][m]) * int(MUCH[Sites.of(id)])
	return out


## What is asked for this look, and what comes back: [{material: n}, {material: n}]. Nothing for colours alone.
static func price(thing: Dictionary, coat: Dictionary) -> Array:
	var was := of(thing)
	return [{}, {}] if was.roof == coat.roof else [cost_of(thing.id, coat.roof), cost_of(thing.id, was.roof)]


## What there is too little of, as {material: how many}.
static func lacks(sim: Sim, thing: Dictionary, coat: Dictionary) -> Dictionary:
	var out := {}
	var deal := price(thing, coat)
	for m: String in deal[0]:
		var short := int(deal[0][m]) - int(deal[1].get(m, 0)) - Carry.at_hand(sim, m)
		if short > 0:
			out[m] = short
	return out


## Another roof is for a house that stands. One that is only staked out has paid for none yet, so there is none to give back.
static func can_reroof(thing: Dictionary) -> bool:
	return not Sites.is_site(thing.get("id", ""))


## Gives it this look. False if there isn't enough for the roof.
static func put_on(sim: Sim, thing: Dictionary, coat: Dictionary) -> bool:
	if not has(thing.get("id", "")) or not can_reroof(thing) and coat.roof != of(thing).roof or not lacks(sim, thing, coat).is_empty():
		return false
	_trade(sim, price(thing, coat))
	thing.skin = written(thing.id, coat)
	return true


## What a house costs that is given another roof as it is made, and never less than nothing of anything.
static func with_roof(id: String, cost: Dictionary, skin: Variant) -> Dictionary:
	var out := {}
	for m: String in cost:
		out[m] = int(cost[m])
	var deal := price({"id": id}, read(id, skin))
	for m: String in deal[0]:
		out[m] = int(out.get(m, 0)) + int(deal[0][m])
	for m: String in deal[1]:
		out[m] = int(out.get(m, 0)) - int(deal[1][m])
	for m: String in out.keys():
		if int(out[m]) <= 0:
			out.erase(m)
	return out


## The difference, just before the house itself is paid for. `back`: it wasn't made after all.
static func pay_roof(sim: Sim, id: String, skin: Variant, back := false) -> void:
	var deal := price({"id": id}, read(id, skin))
	_trade(sim, [deal[1], deal[0]] if back else deal)


static func _trade(sim: Sim, deal: Array) -> void:
	var purse: Dictionary = sim.state.bag.materials
	for m: String in deal[1]:
		purse[m] = int(purse.get(m, 0)) + int(deal[1][m])
	for m: String in deal[0]:
		purse[m] = int(purse.get(m, 0)) - int(deal[0][m])
	sim.dirty = true


## What a friend's phone says of a house, or null.
static func tidy(thing: Dictionary) -> Variant:
	return written(thing.id, of(thing)) if has(thing.get("id", "")) and is_one(thing.get("skin")) else null
