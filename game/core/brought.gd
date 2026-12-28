class_name Brought
extends RefCounted
## A plant brought to somebody with a name. Each of them has one that they would love, and one ordinary line of theirs hints at
## it. Brought to them grown, it is planted near where they live and stays there. Anything else they give back. Nobody asks
## for it, no list has it, and no story waits for it.
## Which it is and every word about it is in data/brought.json, with `after` in the language of core/deeds.gd: until that
## holds there is no hint, and nothing to give.
## Saved in state.brought as {who: {id: the plant, place: where it stands, given_utc, heard: whether they have spoken of it since}}.

const ICE := "ice"  ## The iceberg, wherever it is aground.
## Where each plant goes, by where its owner is just then: [place, tile on the landing's grid]. Anywhere else there is
## nothing to give. Where somebody may have moved to, they have a spot in each place.
const SPOTS := {
	"walter": {"green_pool": ["green_pool", Vector2i(14, -1)]},
	"pearl": {"sounding_caves": ["sounding_caves", Vector2i(4, 4)], "green_pool": ["green_pool", Vector2i(13, -3)]},
	"monty": {"green_pool": ["green_pool", Vector2i(2, -3)]},
	"button": {"green_pool": ["green_pool", Vector2i(12, -5)]},
	"doris": {"middle": ["middle", Vector2i(12, -25)], "burrows": ["middle", Vector2i(12, -25)]},
	"agnes": {"long_sand": ["long_sand", Vector2i(13, 9)]},
	"norris": {"sounding_caves": ["sounding_caves", Vector2i(1, 12)]},
	"ingrid": {ICE: [ICE, Vector2i(-2, 13)]},
	"marram": {"dunes": ["dunes", Vector2i(10, -10)]},
	"nettle": {"dunes": ["dunes", Vector2i(12, -11)]},
	"sid": {"river_mouth": ["river_mouth", Vector2i(6, 12)]},
}
const NEVER := ["keith"]  ## Takes nothing, whatever it is.

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/brought.json"))


static func all() -> Dictionary:
	return _data.loves


static func ensure(sim: Sim) -> void:
	if not sim.state.get("brought") is Dictionary:
		sim.state.brought = {}


static func of(sim: Sim) -> Dictionary:
	return sim.state.get("brought", {})


## Whether the one they would love could be given to them now, `here` being where they are.
static func is_open(sim: Sim, who: String, here: String) -> bool:
	return not of(sim).has(who) and _has_spot(sim, who, here) and Deeds.met(sim, all()[who].after)


static func _has_spot(sim: Sim, who: String, here: String) -> bool:
	if not SPOTS.get(who, {}).has(here):
		return false
	return here != "burrows" or Ways.is_open(sim, "hill")  # It goes up on top, where the player has to be able to see it.


## Whether there is anything to be brought to them at all, right or wrong.
static func can_offer(sim: Sim, who: String, here: String) -> bool:
	return not plants(sim).is_empty() and (who in NEVER and Named.is_met(sim, who) or is_open(sim, who, here))


## The kinds of grown plants in the satchel.
static func plants(sim: Sim) -> Array:
	var out := []
	for plant: Dictionary in sim.state.bag.potted:
		if sim.is_grown(plant) and plant.id not in out:
			out.append(plant.id)
	return out


## Returns whether it was the right one. Then it is theirs, and out of the satchel.
static func give(sim: Sim, who: String, here: String, id: String, now: float) -> bool:
	if not is_open(sim, who, here) or id != all()[who].plant or id not in plants(sim):
		return false
	var plant := MakeSpace.next_potted(sim, id)
	sim.state.bag.potted.remove_at(sim.state.bag.potted.find_custom(func(p: Dictionary) -> bool: return is_same(p, plant)))
	ensure(sim)
	sim.state.brought[who] = {"id": id, "place": SPOTS[who][here][0], "given_utc": now, "heard": false}
	sim.dirty = true
	return true


## What they say to it, right or wrong.
static func answer(sim: Sim, who: String) -> Array:
	if of(sim).has(who):
		return all()[who].planted
	return [_data.wrong.get(who, _data.wrong.any).format({"name": Named.about(who).name})]


# --- What they say about it otherwise -----------------------------------------------------------------------------


## Lines that stand among those for any day: the hint until it has been brought, and a word about it afterwards.
static func lines(sim: Sim, who: String, here: String) -> Array:
	if is_open(sim, who, here):
		return [all()[who].hint]
	if _is_beside(sim, who, here) and of(sim)[who].get("heard", false) and all()[who].later.size() == 1:
		return all()[who].later
	return []


static func _is_beside(sim: Sim, who: String, here: String) -> bool:
	return all().has(who) and of(sim).has(who) and SPOTS[who].get(here, [""])[0] == of(sim)[who].place


## What they have to say the first time a night or more has gone by since, or [].
static func news(sim: Sim, who: String, here: String, now: float) -> Array:
	if not _is_beside(sim, who, here) or of(sim)[who].get("heard", false) or Named.nights(sim, of(sim)[who].given_utc, now) < 1:
		return []
	return all()[who].later


static func heard(sim: Sim, who: String) -> void:
	of(sim)[who].heard = true
	sim.dirty = true


## {who: [plant, tile]} of all that stands in a place.
static func at(sim: Sim, place: String) -> Dictionary:
	var out := {}
	for who: String in of(sim):
		for spot: Array in SPOTS.get(who, {}).values():
			if spot[0] == place and of(sim)[who].place == place and sim.content.plants.has(of(sim)[who].id):
				out[who] = [of(sim)[who].id, spot[1]]
	return out


# --- Saving -------------------------------------------------------------------------------------------------------


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	for it: Dictionary in of(sim).values():
		it.given_utc += by


## Whoever and whatever comes from a newer build is kept as it is.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if not state.brought is Dictionary:
		said.append("brought")
		state.brought = {}
	Mend._keep(state.brought, "brought", said, func(v: Variant) -> bool:
		return v is Dictionary and v.get("id") is String and v.get("place") is String and Mend.is_number(v.get("given_utc")))
	for who: String in state.brought:
		if not state.brought[who].get("heard", false) is bool:
			said.append("brought." + who)
			state.brought[who].heard = false
