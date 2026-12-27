class_name Glazes
extends RefCounted
## The glazes a player mixes: one thing burnt to ash, one thing from the shore, and the fire it goes through. The same three
## always give the same glaze. All there are is in data/glazes.json, and each is a ware like those in data/wares.json
## (core/wares.gd), so a pot keeps only its id. Which ones this home has seen come out of a fire is in its glaze book,
## state.pottery.book (core/firing.gd).

const KIND := "mixed"
const RAW := "raw"  ## What nobody has fired yet looks like on the clay: chalk, whatever is in it.
const RAW_WARE := {"id": RAW, "name": "", "about": "", "glaze": "white", "body": "b98a68", "thin": "e3dccd", "coat": "d9d0bf", "deep": "c4b9a5", "stops": [0.10, 0.008], "stuff": "smooth", "kind": KIND}

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/glazes.json"))
static var _all := {}


static func ashes() -> Array:
	return _data.ash


static func shores() -> Array:
	return _data.shore


static func fires() -> Array:
	return _data.fires


## Every one by its id, as a ware.
static func all() -> Dictionary:
	if _all.is_empty():
		for g: Dictionary in _data.glazes:
			_all[g.id] = g.merged({"kind": KIND, "about": ""})
	return _all


static func is_one(id: Variant) -> bool:
	return id is String and all().has(id)


## What comes of mixing these, or RAW while something is still to be chosen.
static func of(ash: String, shore: String, fire: String) -> String:
	var id := "mix_%s_%s_%s" % [ash, shore, fire]
	return id if all().has(id) else RAW


## Those this home has had out of a fire, in the order of the book.
static func known(sim: Sim) -> Array:
	var book: Dictionary = sim.state.get("pottery", {}).get("book", {})
	return all().values().filter(func(g: Dictionary) -> bool: return book.has(g.id))


static func knows(sim: Sim, id: String) -> bool:
	return sim.state.get("pottery", {}).get("book", {}).has(id)
