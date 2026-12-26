class_name Wares
extends RefCounted
## The kinds of pottery the wheel knows, from data/wares.json: each has its own shapes and its own glazes and patterns.
## Some are there from the start, and the others open once a broken piece of one has been found ashore (core/tides.gd).
## How they are drawn is in look/models/ware.gd.

const PLAIN := "plain"  ## White or a flower's colour, with nothing painted on it. The colour is the pot's `glaze`.

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/wares.json"))
static var _all := {}


static func kinds() -> Array:
	return _data.kinds


static func kind(id: String) -> Dictionary:
	for k: Dictionary in _data.kinds:
		if k.id == id:
			return k
	return {}


## Every ware by its id, each with the kind it is of.
static func all() -> Dictionary:
	if _all.is_empty():
		for k: Dictionary in _data.kinds:
			for ware: Dictionary in k.wares:
				_all[ware.id] = ware.merged({"kind": k.id})
		_all.merge(Glazes.all())
		_all[Glazes.RAW] = Glazes.RAW_WARE
	return _all


static func is_one(id: Variant) -> bool:
	return id is String and (id == PLAIN or all().has(id))


## The kind a ware is of, or "" for plain pots.
static func kind_of(ware: String) -> String:
	return all().get(ware, {}).get("kind", "")


## The tides that open one.
static func pieces() -> Array:
	return _data.kinds.filter(func(k: Dictionary) -> bool: return k.has("piece")).map(func(k: Dictionary) -> String: return k.piece)


## The kind that opens when this tide has been met, or "".
static func opened_by(tide: String) -> String:
	for k: Dictionary in _data.kinds:
		if k.get("piece", "") == tide:
			return k.id
	return ""


## The one found last, for somebody who sits down to a fresh lump.
static func newest(sim: Sim) -> String:
	var out := ""
	var last := -1.0
	for k: Dictionary in known(sim):
		var when := float(Tides.of(sim).seen_utc.get(k.get("piece", ""), 0.0))
		if when > last:
			last = when
			out = k.id
	return out


## Whether anything of a kind has come off the wheel here.
static func is_tried(sim: Sim, id: String) -> bool:
	return sim.seen("ware_" + id)


## The kinds this home can make, each with the wares it can make of it. Whoever has found a piece keeps what it taught them.
static func known(sim: Sim) -> Array:
	return kinds().filter(func(k: Dictionary) -> bool: return not k.has("piece") or Tides.of(sim).seen_utc.has(k.piece)).map(func(k: Dictionary) -> Dictionary:
		return k.merged({"wares": k.wares.filter(func(w: Dictionary) -> bool: return Deeds.met(sim, w.get("after", [])))}, true))
