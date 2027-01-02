class_name CoastWalk
extends RefCounted
## The rules of the walk along the coast path (play/pastimes/coast_path.gd), and what is kept of it with the home, in
## Calm.part(sim, "coast_path"): {log: the log has been rolled away, walks: [{utc, with: [names], saw: [animals], pics: [ids]}]}.

const ID := "coast_path"
const FROM := "long_sand"
const TO := "river_mouth"
const MOST := 12  ## Pages. The oldest goes first.
const SEEDS := 2

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/coast_path.json"))


static func kept(sim: Sim) -> Dictionary:
	return Calm.part(sim, ID)


static func is_log_gone(sim: Sim) -> bool:
	return Friends.yes(kept(sim).get("log"))


static func walks(sim: Sim) -> Array:
	var all: Variant = kept(sim).get("walks")
	return all.filter(func(w: Variant) -> bool: return w is Dictionary and Friends.is_number(w.get("utc"))) if all is Array else []


## Who is at each of the places along it, the same for everybody who walks on the same day: [{id, kind, at, side}].
static func who_is_out(sim: Sim, light: String, now: float) -> Array:
	var out := []
	var day := int(now / 86400.0)
	var first := walks(sim).is_empty()
	for i in data.animals.size():
		var place: Dictionary = data.animals[i]
		var fits: Array = place.who.filter(func(w: Dictionary) -> bool: return light in w.light and not Wildlife.is_held_back(sim, w.id) and not out.any(func(o: Dictionary) -> bool: return o.id == w.id))
		if fits.is_empty():
			continue
		var one: Dictionary = fits[posmod(day * 7 + i * 3, fits.size())]
		for w: Dictionary in fits:
			if first and w.get("always", false):
				one = w
		out.append({"id": one.id, "kind": posmod(day + i, Wildlife.all()[one.id].kinds.size()), "at": place.at, "side": place.side})
	return out


static func take_seeds(sim: Sim) -> bool:
	if int(sim.state.bag.seeds.get("fan_flower", 0)) >= SEEDS:
		return false
	sim.state.bag.seeds.fan_flower = int(sim.state.bag.seeds.get("fan_flower", 0)) + SEEDS
	sim.dirty = true
	return true


## They came to the end of it.
static func walked(sim: Sim, now: float, with: Array, saw: Array, pics: Array) -> void:
	var all := walks(sim)
	all.append({"utc": now, "with": with, "saw": saw, "pics": pics})
	kept(sim).walks = all.slice(-MOST)
	sim.dirty = true
