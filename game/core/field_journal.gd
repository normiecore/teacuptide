class_name FieldJournal
extends RefCounted
## What the Field Journal (ui/animal_book.gd) knows of each kind of animal. Meeting one puts its everyday name and a fact on its
## page. A picture of it adds the rest: its full name, where it lives and when it is about. Fish get all of it by being caught, and
## whoever was met before there were pictures here kept the whole page. Nothing is counted, and every kind can be met again.
## Saved in state.wildlife as shots: {animal: {kind: {t_utc: when it was first photographed, pic: id of the picture on the page
## (play/pictures.gd), high: how well it can be seen in it, own: whether the player picked that one}}}, and known: {animal: [kind]}
## for those from before. A page has room for one picture so far; a second would be another field beside `pic`.

const BETTER := 1.3  ## So much larger it has to be before a new picture takes the place of one nobody picked.


## Both parts, in a home that has none yet. Called from Wildlife.of.
static func begin(w: Dictionary) -> void:
	w.shots = {}
	w.known = {}
	for id: String in w.kinds:
		if w.kinds[id] is Dictionary:
			w.known[id] = (w.kinds[id] as Dictionary).keys()


static func shot(sim: Sim, id: String, kind: int) -> Dictionary:
	return Wildlife.of(sim).shots.get(id, {}).get(Wildlife.kind_id(id, kind), {})


## Whether the whole page is there.
static func is_whole(sim: Sim, id: String, kind: int) -> bool:
	return Wildlife.all()[id].tab == "fish" or not shot(sim, id, kind).is_empty() or Wildlife.kind_id(id, kind) in Wildlife.of(sim).known.get(id, [])


## A picture was taken. `who` is who can be made out in it, as Spotting.seen gives them. Returns those there was none of: [[animal, kind]].
static func add(sim: Sim, who: Array, pic: String, now: float) -> Array:
	var shots: Dictionary = Wildlife.of(sim).shots
	var new := []
	for one: Array in who:
		if not Wildlife.all().has(one[0]):
			continue
		var kind := Wildlife.number(one[0], one[1])
		if Wildlife.kind_id(one[0], kind) != one[1]:  # From a newer build.
			continue
		if not Wildlife.kinds_met(sim, one[0]).has(one[1]):
			Wildlife.meet(sim, one[0], kind, now)
		var high := how_well(one)
		var its: Dictionary = shots.get_or_add(one[0], {})
		if not its.has(one[1]):
			its[one[1]] = {"t_utc": now, "pic": pic, "high": high, "own": false}
			new.append([one[0], kind])
		elif not its[one[1]].own and high > float(its[one[1]].high) * BETTER:
			its[one[1]].merge({"pic": pic, "high": high}, true)
		sim.dirty = true
	return new


## The player wants this picture on the page.
static func pick(sim: Sim, id: String, kind: int, pic: String) -> void:
	var its := shot(sim, id, kind)
	if not its.is_empty():
		its.merge({"pic": pic, "own": true}, true)
		sim.dirty = true


## How much of the picture's height it takes up, and half as good if the edge cuts it.
static func how_well(one: Array) -> float:
	var high := float(one[4])
	var cut: bool = float(one[3]) - high * 0.5 < 0.0 or float(one[3]) + high * 0.5 > 1.0 or float(one[2]) < 0.1 or float(one[2]) > 0.9
	return snappedf(minf(high, 1.0) * (0.5 if cut else 1.0), 0.001)


static func mend(w: Dictionary, said: PackedStringArray) -> void:
	if not w.has("shots"):
		return  # It is made when it is first asked for.
	for part: String in ["shots", "known"]:
		if not w.get(part) is Dictionary:
			said.append("wildlife." + part)
			w[part] = {}
	Mend._keep(w.known, "wildlife.known", said, func(v: Variant) -> bool: return v is Array)
	Mend._keep(w.shots, "wildlife.shots", said, func(v: Variant) -> bool: return v is Dictionary)
	for id: String in w.shots:
		Mend._keep(w.shots[id], "wildlife.shots." + id, said, func(v: Variant) -> bool:
			return v is Dictionary and Mend.is_number(v.get("t_utc")) and v.get("pic") is String and Mend.is_number(v.get("high")) and v.get("own") is bool)
