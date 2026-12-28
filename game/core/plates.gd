class_name Plates
extends RefCounted
## The plates mended at the mending tray, once they leave it to be eaten off. Each is a find with a name of its own,
## "plate:PAINTING:NUMBER". The number says how it broke, so the gold is the same wherever it goes. Which have left the
## tray is kept with the tray, as `taken`: numbers in the order they were mended.
##
## There are twelve broken plates, one of each painting. The first comes with the mending tray. The others lie out on the
## island, each in a place of its own (play/plate_finds.gd), one at a landing until the crab has walked on. Found, one waits
## to be mended: at home it goes under the cloth on the tray, one after another, or it is mended at a workbench.
##
## Saved in state.quiet.mending beside what play/pastimes/mending.gd keeps: `found`: paintings in the order they were found, `on`: the one
## that is being mended or lies under the cloth, or "", `on_n`: how many were mended when it was put there, and `stop`: where
## the crab rested when the last was found. In a home from before, when a next one always came, whatever was mended or lay
## on the tray counts as found, also a painting that had come round again.

const NAMES := {"crab_tree": "Crab and tree", "whale_moon": "Moon whale", "gulls_teapot": "Gulls' teapot", "lighthouse": "Lighthouse", "wave": "The wave", "tortoise_town": "Tortoise town",
	"octopus_tea": "Octopus tea", "heron": "Heron", "lemon_branch": "Lemon branch", "fox_boat": "Fox in a boat", "kettle_volcano": "Hot kettle", "own_crab": "Our own crab"}

const TRAY := "mending_tray"
const FIRST := "crab_tree"  ## The one that comes with the tray.
## Where the others lie: the landing, the tile, counted on its grid, and which way from its middle.
const ASHORE := {
	"whale_moon": ["sounding_caves", 3, 2, 0, -1],
	"gulls_teapot": ["washing_cove", 11, 3, 1, 0],
	"lighthouse": ["long_sand", 12, 3, 1, 0],
	"wave": ["long_sand", 24, 2, 1, 0],
	"tortoise_town": ["long_sand", 12, -14, 1, 0],
	"octopus_tea": ["sounding_caves", 13, 6, 1, 0],
	"heron": ["river_mouth", 12, -2, 1, 0],
	"lemon_branch": ["long_sand", 11, -18, 1, 0],
	"fox_boat": ["river_mouth", 13, 3, 1, 0],
	"kettle_volcano": ["grass_shoulder", 29, 9, 1, 0],
	"own_crab": ["grass_shoulder", 4, 14, -1, 0],
}


static func is_one(id: Variant) -> bool:
	return id is String and id.begins_with("plate:") and id.get_slice_count(":") == 3 and NAMES.has(id.get_slice(":", 1)) \
			and id.get_slice(":", 2).is_valid_int() and id.length() < 32 and int(id.get_slice(":", 2)) >= 0


static func painting(id: String) -> String:
	return id.get_slice(":", 1)


static func name_of(id: String) -> String:
	return NAMES.get(painting(id), "Plate")


## How many pieces plate `number` broke into: six the first time, and between seven and twelve after that.
static func pieces(number: int) -> int:
	return 6 if number == 0 else 7 + (number * 5 + number / 3) % 6


static func _tray(sim: Sim) -> Dictionary:
	var part: Dictionary = Calm.part(sim, "mending")
	if not part.get("plates") is Array:
		part.plates = []
	if not part.get("taken") is Array:
		part.taken = []
	if not part.get("found") is Array:
		var before: bool = not part.plates.is_empty() or part.has("open")
		part.found = []
		part.on = NAMES.keys()[part.plates.size() % NAMES.size()] if before else ""
		part.on_n = part.plates.size()
	if not part.get("on") is String or part.on != "" and not NAMES.has(part.on):
		part.on = ""
	if part.on != "" and (not Mend.is_number(part.get("on_n")) or int(part.on_n) != part.plates.size()):  # An older build has gone on with one of its own.
		part.on = ""
	if part.on != "" and part.on not in part.found and part.on not in part.plates:
		part.found.append(part.on)
	return part


## Whether there have been broken plates here: a tray that stands somewhere or waits in the satchel, or a plate mended once.
static func met(sim: Sim) -> bool:
	var is_tray := func(item: Dictionary) -> bool: return item.id == TRAY
	return not _tray(sim).plates.is_empty() or Rooms.garden(sim).items.any(is_tray) or sim.state.bag.stored_items.any(is_tray)


# --- Finding them -----------------------------------------------------------------------------------------------------


## Whether they lie about at all: for whoever has met the tray, or has made something from the sea whole.
static func is_open(sim: Sim) -> bool:
	return met(sim) or not _tray(sim).found.is_empty() or SeaFinds.whole(sim) > 0


## Those that are still out on the island.
static func to_find(sim: Sim) -> Array:
	var its := _tray(sim)
	return ASHORE.keys().filter(func(id: String) -> bool: return id not in its.found and id not in its.plates) if is_open(sim) else []


static func _stop(sim: Sim) -> String:
	return "%s %s" % [sim.state.crab.place, sim.state.crab.walks]


## Those that could lie where the crab rests now. One is found there, and no other until it has walked on.
static func here(sim: Sim) -> Array:
	return to_find(sim).filter(func(id: String) -> bool: return ASHORE[id][0] == sim.state.crab.place) if str(_tray(sim).get("stop")) != _stop(sim) else []


static func find(sim: Sim, id: String) -> bool:
	if id not in here(sim):
		return false
	_tray(sim).found.append(id)
	_tray(sim).stop = _stop(sim)
	sim.dirty = true
	return true


## The found ones that wait for their turn, the longest first. Not the one on the tray.
static func waiting(sim: Sim) -> Array:
	var its := _tray(sim)
	return its.found.filter(func(id: Variant) -> bool: return id is String and NAMES.has(id) and id != its.on and id not in its.plates)


## Whether there is one to mend: on the tray, waiting, or the first, which comes with the tray.
static func any_to_mend(sim: Sim) -> bool:
	return _tray(sim).on != "" or not waiting(sim).is_empty() or _first_is_due(sim)


static func _first_is_due(sim: Sim) -> bool:
	return met(sim) and FIRST not in _tray(sim).found and FIRST not in _tray(sim).plates


## Puts the next one on the tray, under its cloth, if nothing lies there. The very first lies ready. Returns whether it did.
static func lay_next(sim: Sim) -> bool:
	var its := _tray(sim)
	if its.on != "":
		return false
	if _first_is_due(sim):
		its.found.append(FIRST)
	var next := waiting(sim)
	its.merge({"open": false, "at": [], "order": []}, true)
	if next.is_empty():
		return false
	its.on = FIRST if FIRST in next else next[0]
	its.on_n = its.plates.size()
	its.open = its.on == FIRST and its.plates.is_empty()
	sim.dirty = true
	return true


# --- Once they are mended ---------------------------------------------------------------------------------------------


static func taken(sim: Sim) -> Array:
	return _tray(sim).taken


static func is_taken(sim: Sim, number: int) -> bool:
	return taken(sim).any(func(n: Variant) -> bool: return (n is int or n is float) and int(n) == number)


## The mended ones still at the tray, the newest first.
static func at_tray(sim: Sim) -> Array:
	var all: Array = _tray(sim).plates
	var out := range(all.size()).filter(func(i: int) -> bool: return all[i] is String and NAMES.has(all[i]) and not is_taken(sim, i)) \
			.map(func(i: int) -> String: return "plate:%s:%d" % [all[i], i])
	out.reverse()
	return out


## Off the tray and among the finds in the satchel.
static func take(sim: Sim, id: String) -> bool:
	if id not in at_tray(sim):
		return false
	_tray(sim).taken.append(int(id.get_slice(":", 2)))
	sim.state.bag.keepsakes.append(id)
	sim.dirty = true
	return true
