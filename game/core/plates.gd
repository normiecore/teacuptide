class_name Plates
extends RefCounted
## The plates mended at the mending tray, once they leave it to be eaten off. Each is a find with a name of its own,
## "plate:PAINTING:NUMBER". The number says how it broke, so the gold is the same wherever it goes. Which have left the
## tray is kept with the tray, as `taken`: numbers in the order they were mended.

const NAMES := {"crab_tree": "Crab and tree", "whale_moon": "Moon whale", "gulls_teapot": "Gulls' teapot", "lighthouse": "Lighthouse", "wave": "The wave", "tortoise_town": "Tortoise town",
	"octopus_tea": "Octopus tea", "heron": "Heron", "lemon_branch": "Lemon branch", "fox_boat": "Fox in a boat", "kettle_volcano": "Hot kettle", "own_crab": "Our own crab"}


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
	return part


## Whether there have been broken plates here: a tray that stands somewhere or waits in the satchel, or a plate mended once.
static func met(sim: Sim) -> bool:
	var is_tray := func(item: Dictionary) -> bool: return item.id == "mending_tray"
	return not _tray(sim).plates.is_empty() or Rooms.garden(sim).items.any(is_tray) or sim.state.bag.stored_items.any(is_tray)


static func is_taken(sim: Sim, number: int) -> bool:
	return _tray(sim).taken.any(func(n: Variant) -> bool: return (n is int or n is float) and int(n) == number)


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
