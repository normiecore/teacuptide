class_name SeaFinds
extends RefCounted
## What the sea brings in a lump of sand and barnacles: taken home in the satchel, rubbed clean at the workbench, seen for
## what it is, and mended with what the player has gathered. Everything about each find is in data/sea_finds.json.
##
## One lump at a time, and it waits for ever: at the water's edge wherever the crab rests, then in the satchel, as clean as
## it was left. They come in a set order and without luck. A special one (each comes once) is followed by an everyday one.
##
## What is rubbed is a grid of ACROSS by DOWN squares over the side one sees, kept as a text of 0 and 1. A barnacle sits on
## one square and pops off with it. Once CLEAN of it is done the rest falls off by itself, back and all.
##
## Saved in state.sea_finds as {"lump": null or {"id", "n": how many of these came before, "in": "sea", "arms" or "bag", "rubbed", "look"},
## "made": {id: {"n", "t": when the first was made whole}}, "last_utc": when a lump was last made whole, "special_utc", 
## "told": {id of a somebody's: the visit in which they first spoke of having it back}, "looks": {the same: its `look`}}.
## A big one goes home in both arms and is put down there, beside the workbench if there is one. From then on it counts as
## in the "bag", like any other, although it is seen lying in the garden (play/sea_lumps.gd).
## A find made whole is a thing like any other (data/home/finds.json) and its `look` says what each part is made of,
## and "polish" when it was rubbed with beeswax as well, which can be done once POLISH_AT are whole.
## One that belongs to somebody is carried to them like anything else that was lost: from the moment it is whole it is one of
## core/favours.gd, which knows whether it is on its way or has been given back.

const RADIO := "washed_radio"  ## For writing to friends: friends/radio.gd. It is next as soon as somebody has a friend.
const PART := "sea_finds"  ## Its turn in core/unfold.gd.
const BENCH := "workbench"  ## Where they are cleaned and mended.
const GUIDED := 2  ## So many are led to step by step. After that somebody knows, and they only lie there.
const ACROSS := 12
const DOWN := 8
const CLEAN := 0.8  ## How much of it has to be rubbed by hand.
const BARNACLES := 11
const WEEDS := 3
const GIVES := {"shells": 2, "fibre": 1}  ## What the barnacles and the weed leave behind.
const POLISH_AT := 3  ## With so many made whole, the next can be polished too.
const POLISH := {"wax": 1}
const QUEUE := "washed_board"  ## The one that says where to stand, and where that is.
const QUEUE_AT := "sounding_caves"
const SOON := 20.0 * 60.0  ## Seconds until the next lump, for the first FIRST of them,
const FIRST := 6
const BIG_AT := 10  ## So many are whole before one comes that takes both arms.
const LATER := 12.0 * 3600.0  ## and after that.
const SPECIAL := 52.0 * 3600.0  ## Between one special find and the next. The first comes second of all.

static var _all := {}


## Every find by its id, in the order they come.
static func all() -> Dictionary:
	if _all.is_empty():
		for f: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/sea_finds.json")).finds:
			_all[f.id] = f
	return _all


static func ensure(sim: Sim) -> void:
	if not sim.state.get("sea_finds") is Dictionary:
		sim.state.sea_finds = {}
	sim.state.sea_finds.merge({"lump": null, "made": {}, "last_utc": null, "special_utc": null, "told": {}, "looks": {}})


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("sea_finds"):
		ensure(sim)
	return sim.state.sea_finds


static func is_open(sim: Sim) -> bool:
	return Unfold.knows(sim, PART)


## How many have been made whole, which is the one number the player sees.
static func whole(sim: Sim) -> int:
	return of(sim).made.values().reduce(func(n: int, m: Dictionary) -> int: return n + int(m.n), 0)


static func is_big(id: String) -> bool:
	return all().get(id, {}).get("big", false)


# --- The lump ---------------------------------------------------------------------------------------------------------


## The one there is now, or {}. One that a newer build brought is left alone.
static func lump(sim: Sim) -> Dictionary:
	var it: Variant = of(sim).lump
	return it if it is Dictionary and all().has(it.id) else {}


static func is_ashore(sim: Sim) -> bool:
	return lump(sim).get("in") == "sea"


static func in_bag(sim: Sim) -> bool:
	return lump(sim).get("in") == "bag"


static func in_arms(sim: Sim) -> bool:
	return lump(sim).get("in") == "arms"


## The sea brings the next one when it is time.
static func step(sim: Sim, now: float) -> void:
	var it := of(sim)
	if it.lump != null or not is_open(sim) or it.last_utc != null and now - float(it.last_utc) < (SOON if whole(sim) < FIRST or wants_radio(sim) else LATER):
		return
	var id := next(sim, now)
	it.lump = {"id": id, "n": int(it.made.get(id, {}).get("n", 0)), "in": "sea", "rubbed": "0".repeat(ACROSS * DOWN), "look": {}}
	sim.dirty = true


## Which comes next. Everyday ones take turns.
static func next(sim: Sim, now: float) -> String:
	if wants_radio(sim):
		return RADIO
	var it := of(sim)
	var special := next_special(sim)
	if special != "" and whole(sim) > 0 and (it.special_utc == null or now - float(it.special_utc) >= SPECIAL):
		return special
	var usual := all().keys().filter(func(id: String) -> bool: return all()[id].kind == "everyday")
	var first := usual.duplicate()  # An array can't be asked for its order while it is being sorted.
	usual.sort_custom(func(a: String, b: String) -> bool:
		var made_a := int(it.made.get(a, {}).get("n", 0))
		var made_b := int(it.made.get(b, {}).get("n", 0))
		return made_a < made_b or made_a == made_b and first.find(a) < first.find(b))
	return usual[0]


static func wants_radio(sim: Sim) -> bool:
	return whole(sim) > 0 and Visits.on() and all().has(RADIO) and not of(sim).made.has(RADIO) and lump(sim).get("id") != RADIO and not Visits.friends(sim).is_empty()


## The special find that comes after those there have been, or "" when all have.
static func next_special(sim: Sim) -> String:
	for id: String in all():
		if all()[id].kind != "everyday" and id != RADIO and (not is_big(id) or whole(sim) >= BIG_AT) and not of(sim).made.has(id) and lump(sim).get("id") != id and not (is_owned(id) and not carried(sim).is_empty()) and _has_key(sim, id) and Deeds.met(sim, all()[id].get("after", [])):
			return id
	return ""


## Whether there is somewhere to put it: a big one needs both arms, and there may be a fish in them.
static func can_take(sim: Sim) -> bool:
	return is_ashore(sim) and (not is_big(lump(sim).id) or Fishing.of(sim).giant.is_empty())


## Off the beach and into the satchel, or into both arms.
static func take(sim: Sim) -> bool:
	if not can_take(sim):
		return false
	lump(sim)["in"] = "arms" if is_big(lump(sim).id) else "bag"
	sim.dirty = true
	return true


## Out of their arms, at home.
static func put_down(sim: Sim) -> bool:
	if not in_arms(sim):
		return false
	lump(sim)["in"] = "bag"
	sim.dirty = true
	return true


# --- Rubbing ----------------------------------------------------------------------------------------------------------


## Where the barnacles and the weed sit, the same each time for the same lump: [{"cell", "big": 0 to 1, "weed": bool}].
static func bits(it: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [it.id, int(it.n)])
	var free := range(ACROSS * DOWN).filter(func(c: int) -> bool: return c % ACROSS > 0 and c % ACROSS < ACROSS - 1 and c >= ACROSS and c < ACROSS * (DOWN - 1))
	var out := []
	for i in BARNACLES + WEEDS:
		out.append({"cell": free.pop_at(rng.randi() % free.size()), "big": rng.randf(), "weed": i >= BARNACLES})
	return out


static func is_rubbed(it: Dictionary, cell: int) -> bool:
	return it.rubbed[cell] == "1"


## From 0 to 1.
static func how_clean(it: Dictionary) -> float:
	return it.rubbed.count("1") / float(ACROSS * DOWN)


static func is_clean(it: Dictionary) -> bool:
	return not "0" in it.rubbed


## A finger went over these squares. Returns {"off": which of bits() came off by that, "clean": whether it was the last of it,
## "gives": what was left behind by then}. What still sits there when it is mostly done comes off as well.
static func rub(sim: Sim, cells: Array) -> Dictionary:
	var it := lump(sim)
	var out := {"off": [], "clean": false, "gives": {}}
	if not in_bag(sim) or is_clean(it):
		return out
	var now: String = it.rubbed
	for c: int in cells:
		if c >= 0 and c < now.length():
			now[c] = "1"
	if now == it.rubbed:
		return out
	if now.count("1") >= CLEAN * ACROSS * DOWN:
		now = "1".repeat(ACROSS * DOWN)
		out.clean = true
		out.gives = GIVES
		for m: String in GIVES:
			sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + int(GIVES[m])
			sim.state.bag.material_sources[m] = sim.state.crab.place
	var all_bits := bits(it)
	out.off = range(all_bits.size()).filter(func(i: int) -> bool: return now[all_bits[i].cell] == "1" and it.rubbed[all_bits[i].cell] == "0")
	it.rubbed = now
	sim.dirty = true
	return out


# --- Mending ----------------------------------------------------------------------------------------------------------


## What is missing, in order: [{"part", "name", "of": {material: how many}}].
static func parts(id: String) -> Array:
	return all()[id].parts


## The materials there are to choose from for one of them: those that have been found, and the last, which anybody has.
static func choices(sim: Sim, part: Dictionary) -> Array:
	var ids: Array = part.of.keys()
	return ids.filter(func(m: String) -> bool: return m in Materials.shown(sim) or m == ids[-1])


## What each part would be made of. Nothing is used up by choosing, and it is remembered with the lump.
static func choose(sim: Sim, part: String, of_what: String) -> void:
	var it := lump(sim)
	for p: Dictionary in parts(it.id):
		if p.part == part and p.of.has(of_what):
			it.look[part] = of_what
			sim.dirty = true


static func can_polish(sim: Sim) -> bool:
	return whole(sim) >= POLISH_AT and not all().get(lump(sim).get("id"), {}).has("opens")


static func polish(sim: Sim, yes: bool) -> void:
	if yes and can_polish(sim):
		lump(sim).look.polish = "wax"
	else:
		lump(sim).look.erase("polish")
	sim.dirty = true


## Everything that these choices take: {material: how many}. A part nothing was chosen for isn't in it.
static func cost(id: String, look: Dictionary) -> Dictionary:
	var out := {}
	for p: Dictionary in parts(id):
		if p.of.has(look.get(p.part)):
			out[look[p.part]] = int(out.get(look[p.part], 0)) + int(p.of[look[p.part]])
	if look.has("polish"):
		out.wax = int(out.get("wax", 0)) + int(POLISH.wax)
	return out


## What is still missing for that: {material: how many more}.
static func lacks(sim: Sim, id: String, look: Dictionary) -> Dictionary:
	var out := cost(id, look)
	for m: String in out.keys():
		out[m] -= int(sim.state.bag.materials.get(m, 0))
		if out[m] <= 0:
			out.erase(m)
	return out


static func can_mend(sim: Sim) -> bool:
	var it := lump(sim)
	return in_bag(sim) and is_clean(it) and _has_key(sim, it.id) and parts(it.id).all(func(p: Dictionary) -> bool: return p.of.has(it.look.get(p.part))) and lacks(sim, it.id, it.look).is_empty()


## Makes it whole, into the satchel. Returns the thing, or {}. One that belongs to somebody is only carried, until it is given
## back to them. One that is opened stays behind, and what was in it is in the satchel: {"keepsake": its id} is under "got".
static func mend_it(sim: Sim, now: float) -> Dictionary:
	if not can_mend(sim):
		return {}
	var state := of(sim)
	var it := lump(sim)
	var takes := cost(it.id, it.look)
	for m: String in takes:
		sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - int(takes[m])
	var thing := {"id": it.id, "from_place": sim.state.crab.place, "skin": null, "look": it.look.duplicate()}
	if is_owned(it.id):
		state.looks[it.id] = thing.look
		Favours.find(sim, it.id, now)
		if Folk.people().has(all()[it.id].to):  # They are looked for at home from now on, also in this visit.
			Folk.of(sim).about.erase("washing_cove")
	elif all()[it.id].has("opens"):
		thing.got = Favours.hand_over(sim, all()[it.id].gives, "", now)
	else:
		sim.state.bag.stored_items.append(thing)
	var made: Dictionary = state.made.get_or_add(it.id, {"n": 0, "t": now})
	made.n = int(made.n) + 1
	state.last_utc = now
	if all()[it.id].kind != "everyday":
		state.special_utc = now
	state.lump = null
	sim.dirty = true
	return thing


## One that nobody has to clean or mend, into the satchel. What each part is of is the plainest there is.
static func bring_whole(sim: Sim, id: String, now: float) -> void:
	var look := {}
	for p: Dictionary in parts(id):
		look[p.part] = p.of.keys()[-1]
	sim.state.bag.stored_items.append({"id": id, "from_place": sim.state.crab.place, "skin": null, "look": look})
	of(sim).made[id] = {"n": 1, "t": now}
	if lump(sim).get("id") == id:
		of(sim).lump = null
	sim.dirty = true


# --- Somebody's -------------------------------------------------------------------------------------------------------


static func is_owned(id: String) -> bool:
	return all().get(id, {}).get("kind") == "owned"


## The mended find that is on its way back to somebody: its entry in all(), or {}.
static func carried(sim: Sim) -> Dictionary:
	for id: String in Favours.open_ids(sim):
		if is_owned(id):
			return all()[id]
	return {}


## They have it back. Returns its entry, or {}.
static func give_back(sim: Sim, to: String, now: float) -> Dictionary:
	var it := carried(sim)
	if it.is_empty() or it.to != to:
		return {}
	Favours.finish(sim, it.id, now)
	return it


static func was_given(sim: Sim, id: String) -> bool:
	return is_owned(id) and Favours.done(sim).has(id)


## What each part of it was made of, for drawing it where it belongs.
static func look_of(sim: Sim, id: String) -> Dictionary:
	return of(sim).looks.get(id, {})


## What somebody says now that they have had theirs back for a night, or "". Said before anything else the first time (see
## is_new_line), and then it is one of their usual lines.
static func later(sim: Sim, who: String) -> String:
	for id: String in all():
		if is_owned(id) and all()[id].to == who and _had_a_night(sim, id) and (id != QUEUE or has_company(sim)):
			return all()[id].later
	return ""


static func _had_a_night(sim: Sim, id: String) -> bool:
	return was_given(sim, id) and Named.nights(sim, float(Favours.done(sim)[id]), float(sim.state.last_seen_utc)) >= 1


static func is_new_line(sim: Sim, who: String, line: String) -> bool:
	return line != "" and line == later(sim, who) and not of(sim).told.has(_owned_by(who))


static func heard(sim: Sim, who: String, line: String) -> void:
	if is_new_line(sim, who, line):
		of(sim).told[_owned_by(who)] = int(sim.state.visit.number)
		sim.dirty = true


static func _owned_by(who: String) -> String:
	for id: String in all():
		if is_owned(id) and all()[id].to == who:
			return id
	return ""


## Whether a small wild crab stands behind the board today: until it has been spoken of, all that visit, and now and then after.
static func has_company(sim: Sim) -> bool:
	if not _had_a_night(sim, QUEUE) or not sim.ashore or sim.here() != QUEUE_AT:
		return false
	var told: Variant = of(sim).told.get(QUEUE)
	return not Mend.is_number(told) or int(told) == int(sim.state.visit.number) or hash([sim.state.save_id, QUEUE, sim.state.visit.number]) % 2 == 0


# --- What is locked ---------------------------------------------------------------------------------------------------


## What it takes to open it is at home or in the satchel. True for whatever isn't locked.
static func _has_key(sim: Sim, id: String) -> bool:
	return not all()[id].has("opens") or Berg.has_keepsake(sim, all()[id].opens)


static func is_opened(sim: Sim, id: String) -> bool:
	return of(sim).made.has(id)


## Whether a keepsake is still wanted for one of these, so that nobody gives it away before.
static func needs(sim: Sim, keepsake: String) -> bool:
	return all().values().any(func(f: Dictionary) -> bool: return f.get("opens") == keepsake and not is_opened(sim, f.id))


## What is said about a keepsake: something else once it has opened what it was for.
static func about_keepsake(sim: Sim, words: Dictionary, id: String) -> String:
	for f: Dictionary in all().values():
		if f.get("opens") == id and is_opened(sim, f.id):
			return f.key_after
	return words.keepsakes.get(id, "Something you don't recognise.")


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	for key: String in ["last_utc", "special_utc"]:
		if of(sim)[key] != null:
			of(sim)[key] = float(of(sim)[key]) + by


## Broken records go. A lump or a find that this build doesn't know stays as it is: it comes from a newer one.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.sea_finds
	for key: String in ["made", "told", "looks"]:
		if it.has(key) and not it[key] is Dictionary:
			said.append("sea_finds." + key)
			it.erase(key)
	for key: String in ["last_utc", "special_utc"]:
		if it.get(key) != null and not Mend.is_number(it[key]):
			said.append("sea_finds." + key)
			it[key] = null
	for id: String in it.get("looks", {}).keys():
		if not it.looks[id] is Dictionary:
			said.append("sea_finds.looks." + id)
			it.looks.erase(id)
	for id: String in it.get("made", {}).keys():
		if not it.made[id] is Dictionary or not Mend.is_number(it.made[id].get("n")) or not Mend.is_number(it.made[id].get("t")):
			said.append("sea_finds.made." + id)
			it.made.erase(id)
	var l: Variant = it.get("lump")
	if l == null:
		return
	if not l is Dictionary or not l.get("id") is String:
		said.append("sea_finds.lump")
		it.lump = null
		return
	if not Mend.is_number(l.get("n")):
		said.append("sea_finds.lump.n")
		l.n = 0
	var fishing: Variant = state.get("fishing")
	var full: bool = fishing is Dictionary and fishing.get("giant") is Dictionary and not fishing.giant.is_empty()
	if l.get("in") not in ["sea", "bag", "arms"] or l["in"] == "arms" and all().has(l.id) and (full or not is_big(l.id)):
		said.append("sea_finds.lump.in")
		l["in"] = "bag"
	var rubbed: Variant = l.get("rubbed")
	if not rubbed is String or rubbed.length() != ACROSS * DOWN or rubbed.count("0") + rubbed.count("1") != rubbed.length():
		said.append("sea_finds.lump.rubbed")
		l.rubbed = "0".repeat(ACROSS * DOWN)
	if not l.get("look") is Dictionary:
		said.append("sea_finds.lump.look")
		l.look = {}
