class_name Wardrobe
extends RefCounted
## The rules for clothes. A garment is worn, on a washing line, on a scarecrow, on a friend, or in the sewing basket, and is never lost.
## Saved in state.wardrobe as {items: [{uid, id, dye, at, line_uid, peg, hung_utc, worn_utc}], next_uid, loved}. What washing adds is in core/laundry.gd.
## What an animal wears is one of these garments with at = "friend" and who = its key: "crab:<uid>" for a small crab,
## "animal:<uid>" for one of core/kin.gd, and "named:<id>" for one of core/named.gd, at home too: see Kin.key(). Nothing about clothes is saved with the animal itself.
## `loved` has the kinds whose favourite the player has found. A garment may also have "own", the key of somebody who came
## with it, and later "material" and "finish", which look_of passes on to whoever draws it. What one made of cloth keeps is
## in core/tailoring.gd.

const PEGS := {"short_washing_line": 2, "washing_line": 4, "long_washing_line": 6, "towel_rail": 1}
const OWN := "own"  ## Among the dyes, in place of a flower: the colour a garment came with.
const SLOTS := ["head", "body", "neck", "feet", "side"]  ## The last is a bag at the hip. What is on the back is a pack, in core/carry.gd.
const ONLY_PEOPLE := ["feet", "side"]  ## Not for an animal or a scarecrow.
const FITS_ANYONE := ["head", "neck"]  ## What a small crab or an animal can wear. The rest is cut for a person, or knitted.
const SUN_DRIED := 3600.0  ## Hung this long, a thing is warm from the sun for the rest of the visit.

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/clothes.json"))
static var _garments := {}


static func garments() -> Dictionary:
	if _garments.is_empty():
		for g: Dictionary in _data.garments:
			_garments[g.id] = g
	return _garments


## What is known about a garment. One from a newer version of the game is treated as a plain shirt.
static func about(id: String) -> Dictionary:
	if Linen.PIECES.has(id):
		return Linen.PIECES[id]
	return garments().get(id, Knitted.things().get(id, {"id": id, "name": "Something new", "slot": "body", "base": "d8cdb0"}))


static func dyes() -> Dictionary:
	return _data.dyes


# --- What there is ----------------------------------------------------------------------------------------------------


## Gives every home a wardrobe: what the player has always had on, two things on the line, and a sewing basket.
static func ensure(sim: Sim, now: float) -> void:
	if sim.state.has("wardrobe"):
		_gather_loose(sim)
		return
	sim.state.wardrobe = {"items": [], "next_uid": 1}
	for id: String in _data.worn_at_first:
		_add(sim, id, now).merge({"at": "worn", "worn_utc": now, "given": true}, true)
	# They wait for a line, if there is none up yet.
	for i in _data.on_the_line_at_first.size():
		_add(sim, _data.on_the_line_at_first[i], now).merge({"peg": 1 + i, "given": true}, true)
	for item: Dictionary in sim.state.home.items:
		if Sizes.kind(item.id) == "washing_line":
			line_placed(sim, int(item.uid), now - SUN_DRIED * 2.0)
			break
	if sim.stored_count("sewing_basket") == 0 and not Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == "sewing_basket"):
		sim.state.bag.stored_items.push_front({"id": "sewing_basket", "from_place": "long_sand", "skin": null, "memory": "here_before"})
	sim.dirty = true


## Anything said to hang on a line that is no longer there is in the basket after all.
static func _gather_loose(sim: Sim) -> void:
	Linen.tidy(sim)
	for item: Dictionary in items(sim):
		if item.has("whose") and not _is_here(sim, str(item.whose)):
			item.erase("whose")
		if item.at == "friend" and not _is_here(sim, str(item.get("who", ""))):
			_free(item)
			continue
		var on: Array = {"line": Laundry.LINES, "scarecrow": ["scarecrow"]}.get(item.at, [])
		if not on.is_empty() and not Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id in on and int(i.uid) == int(item.line_uid)):
			item.merge({"at": "basket", "line_uid": null, "hung_utc": null}, true)


static func _add(sim: Sim, id: String, _now: float) -> Dictionary:
	var w: Dictionary = sim.state.wardrobe
	var item := {"uid": int(w.next_uid), "id": id, "dye": null, "at": "basket", "line_uid": null, "peg": null, "hung_utc": null, "worn_utc": null}
	w.next_uid = int(w.next_uid) + 1
	w.items.append(item)
	return item


static func items(sim: Sim) -> Array:
	return sim.state.get("wardrobe", {}).get("items", [])


static func by_uid(sim: Sim, uid: int) -> Dictionary:
	for item: Dictionary in items(sim):
		if int(item.uid) == uid:
			return item
	return {}


## What is worn, by slot.
static func worn(sim: Sim) -> Dictionary:
	var out := {}
	for item: Dictionary in items(sim):
		if item.at == "worn":
			out[about(item.id).slot] = item
	return out


## What hangs on a line, by peg.
static func on_line(sim: Sim, line_uid: int) -> Dictionary:
	var out := {}
	for item: Dictionary in items(sim):
		if item.at == "line" and int(item.line_uid) == line_uid:
			out[int(item.peg)] = item
	return out


## What a scarecrow has on. `line_uid` says which scarecrow.
static func on_scarecrow(sim: Sim, uid: int) -> Array:
	return items(sim).filter(func(i: Dictionary) -> bool: return i.at == "scarecrow" and int(i.line_uid) == uid)


## Lends something to a scarecrow. What it had on there goes into the basket.
static func lend(sim: Sim, uid: int, scarecrow_uid: int) -> bool:
	var item := by_uid(sim, uid)
	if item.is_empty() or item.at == "worn" or item.at == "scarecrow" or Linen.is_linen(item):
		return false
	for other: Dictionary in on_scarecrow(sim, scarecrow_uid):
		if about(other.id).slot == about(item.id).slot:
			take_off(sim, int(other.uid))
	item.merge({"at": "scarecrow", "line_uid": scarecrow_uid, "peg": null, "hung_utc": null, "worn_utc": null, "sunny": null}, true)
	item.erase("whose")
	sim.dirty = true
	return true


static func in_basket(sim: Sim) -> Array:
	return items(sim).filter(func(i: Dictionary) -> bool: return i.at == "basket")


## How a garment is drawn: enough to tell two different ones apart, and the same for two alike.
static func look_of(item: Dictionary) -> Dictionary:
	var out := {"id": item.id, "dye": item.dye if item.dye != null else ""}
	for more: String in ["material", "finish", "marks"]:
		if item.get(more) != null:
			out[more] = item[more]
	if Knitted.is_knitted(item.id):
		out.dye = Knitted.code(item)
	elif Tailoring.could_be(item.id):
		out.dye = Tailoring.code(item)
	if Laundry.is_wet(item):
		out.wet = Laundry.stage(item)
	return out


# --- On an animal -----------------------------------------------------------------------------------------------------


## What somebody has on, by slot, as it is drawn. For Outfit.put_on().
static func on(sim: Sim, who: String) -> Dictionary:
	var out := {}
	for item: Dictionary in items_on(sim, who):
		out[about(item.id).slot] = look_of(item)
	return out


static func items_on(sim: Sim, who: String) -> Array:
	return items(sim).filter(func(i: Dictionary) -> bool: return i.at == "friend" and i.get("who") == who)


## Whether a garment is for one of these places on somebody. What is knitted gives, so a jumper goes on an animal too.
static func fits(id: String, slots: Array) -> bool:
	return about(id).slot in slots and (about(id).slot in FITS_ANYONE or about(id).has("knit"))


## Puts a garment on somebody. What they had there goes into the basket. It stays on until the player takes it off.
## `now` is for something given by the player: what is knitted is then worn for a while, see Knitted.in_the_way().
static func lend_to(sim: Sim, uid: int, who: String, now := -1.0) -> bool:
	var item := by_uid(sim, uid)
	if item.is_empty() or item.at == "friend" and item.get("who") == who or not (about(item.id).slot in FITS_ANYONE or about(item.id).has("knit")):
		return false
	if now >= 0.0 and (not Knitted.in_the_way(sim, who, item.id, now).is_empty() or Knitted.ready_utc(item, now) > 0.0):
		return false
	for other: Dictionary in items_on(sim, who):
		if about(other.id).slot == about(item.id).slot or taste(who, "").get("one", false):
			_free(other)
	_free(item)
	item.merge({"at": "friend", "who": who}, true)
	item.erase("whose")
	if now >= 0.0 and about(item.id).has("knit"):
		item.given_utc = now
		item.erase("thanked")
	sim.mark_seen("dressed_friend")
	sim.dirty = true
	return true


## Somebody has turned out to be somebody else. They keep on what they would have there too, and the rest goes into the basket.
static func move_over(sim: Sim, from: String, who: String) -> void:
	for item: Dictionary in items_on(sim, from):
		var slot: String = about(item.id).slot
		var has_on := on(sim, who)
		var room: bool = slot in Outfit.slots(who.get_slice(":", 1)) and not has_on.has(slot) and (has_on.is_empty() or not taste(who, "").get("one", false))
		var given := {}
		for part: String in ["given_utc", "thanked"]:  # A present is as new as it was, and is thanked for once.
			if item.has(part):
				given[part] = item[part]
		if not room or answer(sim, item, who, who) == "wont" or not lend_to(sim, int(item.uid), who):
			take_off(sim, int(item.uid))
		else:
			item.merge(given, true)


## A garment as it was before something was given to somebody: `was` is a copy from then. If that place is taken or gone by
## now, it lies in the basket.
static func put_back(sim: Sim, was: Dictionary, now: float) -> void:
	var item := by_uid(sim, int(was.uid))
	if item.is_empty():
		return
	_free(item)
	sim.dirty = true
	var slot: String = about(item.id).slot
	var free := false
	match was.at:
		"worn": wear(sim, int(was.uid), now)
		"friend": free = _is_here(sim, str(was.who)) and not on(sim, was.who).has(slot)
		"line": free = _stands(sim, int(was.line_uid)) and not on_line(sim, int(was.line_uid)).has(int(was.peg))
		"scarecrow": free = _stands(sim, int(was.line_uid)) and not on_scarecrow(sim, int(was.line_uid)).any(func(i: Dictionary) -> bool: return about(i.id).slot == slot)
	if free:
		item.merge(was, true)


static func _stands(sim: Sim, uid: int) -> bool:
	return Rooms.items(sim).any(func(i: Dictionary) -> bool: return int(i.uid) == uid)


## Somebody turns up with something of their own on. Safe to call again: it is given once, whatever became of it since.
static func arrive_in(sim: Sim, who: String, id: String, dye_ := "") -> void:
	if items(sim).any(func(i: Dictionary) -> bool: return i.get("own") == who and i.id == id):
		return
	var item := _add(sim, id, 0.0)
	item.own = who
	if dyes().has(dye_):
		item.dye = dye_
	lend_to(sim, int(item.uid), who)


static func _free(item: Dictionary) -> void:
	item.merge({"at": "basket", "line_uid": null, "peg": null, "hung_utc": null, "worn_utc": null, "sunny": null}, true)
	item.erase("who")
	item.erase("given_utc")
	item.erase("thanked")
	item.erase("aired")


## Whether whoever wears something still lives here. Anybody this version doesn't know is taken at their word.
static func _is_here(sim: Sim, who: String) -> bool:
	var list: Variant = {"crab": sim.state.get("crabs", {}).get("mine"), "animal": sim.state.get("kin", {}).get("mine")}.get(who.get_slice(":", 0))
	return not list is Array or list.any(func(c: Dictionary) -> bool: return int(c.uid) == int(who.get_slice(":", 1)))


## What somebody thinks of clothes: {loves, colours, wont, say}. `kind` is their kind of crab or animal.
## The animals with a name have more of a mind of their own, and any of these as well:
##   bare: true      they won't have anything on      only: [garments]   nothing but these      one: true   one thing at a time
##   dyed: true      only things dyed in their colours  after: [...]       nothing until this holds, as in core/deeds.gd
##   no: a line      what is said when they turn something down
##   own: a line     what is said about a place where they wear something of their own, which stays on
static func taste(who: String, kind: String) -> Dictionary:
	return _data.tastes.get(who, _data.tastes.get(kind, {}))


## How a garment goes down with somebody: "loves", "colour", "wont" or "fine".
static func answer(sim: Sim, item: Dictionary, who: String, kind: String) -> String:
	var likes := taste(who, kind)
	if item.id == likes.get("wont") or likes.get("bare", false) or item.id not in likes.get("only", [item.id]) or not Deeds.met(sim, likes.get("after", [])):
		return "wont"
	var of: Variant = colour_of(item)
	if not likes_dye(of, who, kind):
		return "wont"
	if item.id == likes.get("loves"):
		return "loves"
	return "colour" if of != null and of in likes.get("colours", []) or about(item.id).has("knit") and Knitted.fond_of(kind) in Scarves.wools(item).map(Knitted.spun_of) else "fine"


## What it was dyed with, or the wool there is most of in it. Null for its own colour.
## Something made of cloth goes by the first colour in it.
static func colour_of(item: Dictionary) -> Variant:
	if item.dye == null and not Weaving.tidy(item.get("woven")).is_empty() and dyes().has(Weaving.tidy(item.woven)[0]):
		return Weaving.tidy(item.woven)[0]
	return Knitted.dye_of(Scarves.wools(item)[0]) if about(item.id).has("knit") and not item.get("runs", []).is_empty() else item.dye


## Whether somebody would have on something of this colour. Most don't mind.
static func likes_dye(plant: Variant, who: String, kind: String) -> bool:
	var likes := taste(who, kind)
	return not likes.get("dyed", false) or plant in likes.colours


## Remembers that the player has found what this kind loves. Returns whether it is news.
static func found_love(sim: Sim, kind: String) -> bool:
	var known: Array = sim.state.wardrobe.get_or_add("loved", [])
	if kind in known:
		return false
	known.append(kind)
	sim.dirty = true
	return true


static func knows_love(sim: Sim, kind: String) -> bool:
	return kind in sim.state.get("wardrobe", {}).get("loved", [])


static func words() -> Dictionary:
	return _data.say


# --- Wearing and hanging ----------------------------------------------------------------------------------------------


## Puts something on. What was there before goes to its peg, or into the basket. Returns whether it is warm from the sun.
static func wear(sim: Sim, uid: int, now: float) -> bool:
	var item := by_uid(sim, uid)
	if item.is_empty() or item.at == "worn" or Linen.is_linen(item):
		return false
	var before: Dictionary = worn(sim).get(about(item.id).slot, {})
	var sunny: bool = item.at == "line" and not Laundry.is_wet(item) and (item.get("aired", false) or item.hung_utc != null and now - float(item.hung_utc) >= SUN_DRIED)
	if not before.is_empty():
		before.merge({"at": "line" if item.at == "line" else "basket", "line_uid": item.line_uid if item.at == "line" else null, "peg": item.peg if item.at == "line" else null,
			"hung_utc": now if item.at == "line" else null, "worn_utc": null, "sunny": null}, true)
	_free(item)
	item.erase("whose")
	item.merge({"at": "worn", "line_uid": null, "peg": null, "hung_utc": null, "worn_utc": now,
		"sunny": int(sim.state.visit.number) if sunny else null}, true)
	sim.mark_seen("dressed")
	sim.dirty = true
	return sunny


## The thing put on last is the first to come off.
static func last_on(sim: Sim) -> Dictionary:
	var best := {}
	for slot: String in SLOTS:
		var item: Dictionary = worn(sim).get(slot, {})
		if not item.is_empty() and (best.is_empty() or float(item.worn_utc) >= float(best.worn_utc)):
			best = item
	return best


## Hangs what was put on last on an empty peg. Returns it, or nothing if there is nothing left to take off.
static func hang(sim: Sim, line_uid: int, peg: int, now: float) -> Dictionary:
	return put_up(sim, int(last_on(sim).get("uid", -1)), line_uid, peg, now)


## Hangs one thing, worn or in the basket, on an empty peg. Returns it, or nothing.
static func put_up(sim: Sim, uid: int, line_uid: int, peg: int, now: float) -> Dictionary:
	var item := by_uid(sim, uid)
	if item.is_empty() or item.at not in ["basket", "worn"] or on_line(sim, line_uid).has(peg):
		return {}
	item.merge({"at": "line", "line_uid": line_uid, "peg": peg, "hung_utc": now, "worn_utc": null, "sunny": null}, true)
	sim.mark_seen("hung")
	sim.dirty = true
	return item


static func take_off(sim: Sim, uid: int) -> void:
	var item := by_uid(sim, uid)
	if not item.is_empty():
		_free(item)
		sim.dirty = true


## A line on its way into the satchel keeps its washing in mind: the pegs are remembered for when it goes up again.
static func line_put_away(sim: Sim, line_uid: int) -> void:
	for item: Dictionary in on_line(sim, line_uid).values():
		item.merge({"at": "basket", "line_uid": null, "hung_utc": null}, true)
	for item: Dictionary in on_scarecrow(sim, line_uid):
		take_off(sim, int(item.uid))


static func line_placed(sim: Sim, line_uid: int, now: float) -> void:
	var pegs: int = PEGS.get(sim.by_uid(line_uid).get("id"), 0)
	for item: Dictionary in in_basket(sim):
		if item.peg != null and int(item.peg) < pegs and not on_line(sim, line_uid).has(int(item.peg)):
			item.merge({"at": "line", "line_uid": line_uid, "hung_utc": now}, true)


# --- Sewing and dyeing ------------------------------------------------------------------------------------------------


static func flowers(sim: Sim) -> Array:
	var out: Array = sim.state.bag.gifts.keys().filter(func(id: String) -> bool:
		return int(sim.state.bag.gifts[id]) > 0 and "flower" in sim.content.plants.get(id, {}).get("tags", []))
	out.sort_custom(func(a: String, b: String) -> bool: return int(sim.state.bag.gifts[a]) > int(sim.state.bag.gifts[b]))
	return out


## What is still missing for a garment, by material.
static func short_of(sim: Sim, id: String) -> Dictionary:
	var out := {}
	var cost := Tailoring.price(sim, id) if about(id).has("cost") else {}
	for what: String in cost:
		var have := Tailoring.at_hand(sim, what)
		if have < int(cost[what]):
			out[what] = int(cost[what]) - have
	return out


static func can_sew(sim: Sim, id: String) -> bool:
	return about(id).has("cost") and Patterns.knows(sim, id) and short_of(sim, id).is_empty()


## Makes a garment and leaves it in the basket. Returns it, or nothing.
static func sew(sim: Sim, id: String, now: float) -> Dictionary:
	if not can_sew(sim, id):
		return {}
	var petals := []
	while petals.size() < int(about(id).cost.get("flower", 0)):
		# One of each kind while there are different ones, but never the last of a kind while there are more of another.
		var from := flowers(sim)
		var fresh := from.filter(func(f: String) -> bool: return f not in petals and (int(sim.state.bag.gifts[f]) > 1 or int(sim.state.bag.gifts[from[0]]) < 2))
		var f: String = fresh[0] if not fresh.is_empty() else from[0]
		petals.append(f)
		sim.give_away(f)
	var item := _add(sim, id, now)
	Tailoring.pay(sim, item)
	if not petals.is_empty():
		item.dye = petals[0]  # A crown is the colour of what it was made from.
	sim.mark_seen("sewed")
	if not sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "sewed" and e.id == id):
		sim._event("sewed", id, now)
	sim.dirty = true
	return item


## One picked flower or leaf gives a garment its colour, or what a pot of tea left of one (Tea.WET). Dyeing again
## replaces it.
static func dye(sim: Sim, uid: int, with: String) -> bool:
	var item := by_uid(sim, uid)
	var plant := Tea.plant_of(with)
	if item.is_empty() or about(item.id).has("knit") or Linen.is_linen(item) or not dyes().has(plant) or item.dye == plant or not Tea.use_dye(sim, with):
		return false
	if _came_dyed(item) and not item.has("first_dye"):
		item.first_dye = item.dye if item.dye != null else ""
	item.dye = plant
	sim.mark_seen("dyed")
	sim.dirty = true
	return true


## The colour a garment came with, or null for that of its cloth. One made of flowers, or that somebody brought, had a
## colour of its own, which is kept in `first_dye` ("" for none) once it is dyed.
static func own_dye(item: Dictionary) -> Variant:
	if item.has("first_dye"):
		return item.first_dye if item.first_dye is String and dyes().has(item.first_dye) else null
	return item.dye if _came_dyed(item) else null


static func _came_dyed(item: Dictionary) -> bool:
	return item.has("own") or about(item.id).get("cost", {}).has("flower")


static func is_dyed(item: Dictionary) -> bool:
	return item.dye != own_dye(item)


## Its own colour again, at no cost.
static func undye(sim: Sim, uid: int) -> bool:
	var item := by_uid(sim, uid)
	if item.is_empty() or not is_dyed(item):
		return false
	item.dye = own_dye(item)
	sim.dirty = true
	return true


## The colour it had a moment ago, and the flower for `now_dyed` back if one was used up for it. Only while it still has
## that colour.
static func dye_back(sim: Sim, uid: int, was: Variant, now_dyed: Variant, flower: String) -> bool:
	var item := by_uid(sim, uid)
	if item.is_empty() or item.dye != now_dyed:
		return false
	item.dye = was
	if flower != "":
		Tea.give_back(sim, flower)
	sim.dirty = true
	return true


## Something to wear that was come upon, not made. It goes into the basket.
static func find(sim: Sim, id: String, now: float) -> Dictionary:
	sim.dirty = true
	return _add(sim, id, now)


static func has(sim: Sim, id: String) -> bool:
	return items(sim).any(func(i: Dictionary) -> bool: return i.id == id)


## How many more bowls come out of a pot, for somebody dressed for it.
static func more_bowls(sim: Sim) -> int:
	var more := 0
	for item: Dictionary in worn(sim).values():
		more += int(about(item.id).get("bowl", 0))
	return more


# --- Warmth -----------------------------------------------------------------------------------------------------------


## Warm from clothes alone. Kitchen.is_hot is the other way.
static func is_warm(sim: Sim) -> bool:
	return worn(sim).values().any(func(i: Dictionary) -> bool:
		return about(i.id).get("warm", false) or i.get("sunny") != null and int(i.sunny) == int(sim.state.visit.number))


## Whether they own something warm that they did not start with.
static func has_made_warm(sim: Sim) -> bool:
	return items(sim).any(func(i: Dictionary) -> bool: return about(i.id).get("warm", false) and not i.get("given", false))


static func shift(sim: Sim, by: float) -> void:
	for item: Dictionary in items(sim):
		for key: String in ["hung_utc", "worn_utc", "wet_utc", "given_utc"]:
			if item.get(key) != null:
				item[key] += by
