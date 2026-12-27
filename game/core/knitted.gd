class_name Knitted
extends RefCounted
## The rules of the craft of knitting: collect, prepare, knit. What is made is one of the garments in data/clothes.json that
## say "knit", in whatever the player has spun, row by row. The needles and the crab's scarves are in core/scarves.gd; a
## garment is on the same needles, with `what` for its pattern. Finished, it is an item in core/wardrobe.gd with `runs` in
## place of a dye, and is gone from the needles.
##
## Everything is counted in rows, from the bush to the pattern: ten of wool knit ten rows. In state.quiet.knitting are
##   raw: {material: rows}   what was collected, not yet spun. The materials are in data/knitting.json
##   balls: {key: rows}      what is ready to knit with. A key is a dye, such as "ginger", for plain wool, and "silk.ginger"
##                           for anything else. The runs of a piece are made of the same keys
##   total                   the rows of all finished pieces together. That alone opens the next pattern or material
##   wish                    the pattern somebody is collecting for
##   taught                  the patterns neighbours have shown the player, which no number of rows opens
## There is no wool but what was collected, and a piece waits for more as long as it likes. Taking rows back, or a whole piece
## apart, puts the wool back on its ball.
##
## Somebody given something knitted keeps it on for DAYS (`given_utc` on the item) before they are ready for another there.

const SCARF := ""  ## The pattern of the crab's scarf.
const WOOL := "wool"
const DAYS := 3
const DAY := 86400.0
const MOST_A_PIECE := 460  ## Rows of one piece that count. A scarf without an end doesn't open everything by itself.
const MOST := 80  ## Knitted garments in one wardrobe. They are saved, so there is an end to them.
const AHEAD := 3  ## Shadows shown of what is still to come.
const BALL := 20  ## Rows in one ball. One flower colours one.
const AT_FIRST := {"moonflower": 35, "ginger": 25}  ## In the basket when it comes: enough for the first scarf.
const TWEED := 10  ## Rows that go into tweed from each of three balls.
const KEPT := 60  ## Of each of the seven, for a home that knitted while the basket was always full.
const NATURAL := "moonflower"  ## The colour of wool nobody has dyed.
const PLAIN := "moonflower*1"  ## A garment nobody has chosen colours for, in pictures.

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/knitting.json"))
static var _ladder := []
static var _things := {}


static func kept(sim: Sim) -> Dictionary:
	return sim.state.get("quiet", {}).get("knitting", {})


## The same to write in, made if it isn't there.
static func part(sim: Sim) -> Dictionary:
	return Calm.part(sim, "knitting")


# --- What there is to learn -------------------------------------------------------------------------------------------


## Patterns and materials in the order they open: {id, kind: "pattern" or "material", opens}.
static func ladder() -> Array:
	if _ladder.is_empty():
		for id: String in Wardrobe.garments().keys() + things().keys():
			if is_knitted(id) and taught_by(id) == "":
				_ladder.append({"id": id, "kind": "pattern", "opens": int(Wardrobe.about(id).knit.opens)})
		for y: Dictionary in _data.yarns:
			if y.id != WOOL:
				_ladder.append({"id": y.id, "kind": "material", "opens": int(y.opens)})
		_ladder.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.opens < b.opens)
	return _ladder


static func is_knitted(id: String) -> bool:
	return Wardrobe.about(id).has("knit")


## What is knitted and nobody wears, by its id, with what clothes.json says of a garment. See core/blankets.gd.
static func things() -> Dictionary:
	if _things.is_empty():
		for each: Dictionary in _data.things:
			_things[each.id] = each
	return _things


static func total(k: Dictionary) -> int:
	return int(k.get("total", 0))


static func is_open(k: Dictionary, step: Dictionary) -> bool:
	return total(k) >= int(step.opens)


static func open_patterns(k: Dictionary) -> Array:
	return ladder().filter(func(s: Dictionary) -> bool: return s.kind == "pattern" and is_open(k, s)).map(func(s: Dictionary) -> String: return s.id) + taught(k)


static func open_materials(k: Dictionary) -> Array:
	return [WOOL] + ladder().filter(func(s: Dictionary) -> bool: return s.kind == "material" and is_open(k, s)).map(func(s: Dictionary) -> String: return s.id)


## The next few things, the nearest first.
static func ahead(k: Dictionary) -> Array:
	return ladder().filter(func(s: Dictionary) -> bool: return not is_open(k, s)).slice(0, AHEAD)


## Rows until something opens.
static func rows_until(k: Dictionary, step: Dictionary) -> int:
	return maxi(0, int(step.opens) - total(k))


## Counts the rows of a finished piece, once however often it is taken up and finished again. Returns what that opens.
static func count(k: Dictionary, piece: Dictionary) -> Array:
	var before := total(k)
	var rows := mini(Scarves.rows(piece), MOST_A_PIECE)
	var fresh := maxi(0, rows - int(piece.get("counted", 0)))
	piece.counted = maxi(rows, int(piece.get("counted", 0)))
	k.total = before + fresh
	return ladder().filter(func(s: Dictionary) -> bool: return int(s.opens) > before and is_open(k, s))


# --- What a neighbour shows -------------------------------------------------------------------------------------------


## Whose pattern this is, as an id in core/named.gd, or "" for one that opens by itself.
static func taught_by(id: String) -> String:
	return Wardrobe.about(id).get("knit", {}).get("by", "")


## Those there are, the quickest to knit first.
static func to_teach() -> Array:
	var out: Array = Wardrobe.garments().keys().filter(func(id: String) -> bool: return taught_by(id) != "")
	out.sort_custom(func(a: String, b: String) -> bool: return rows_of(a) < rows_of(b))
	return out


static func taught(k: Dictionary) -> Array:
	return to_teach().filter(func(id: String) -> bool: return id in k.get("taught", []))


## Somebody has had their present for its days, and shows how their own pattern goes, the first time. Returns it, or "".
static func learn_from(sim: Sim, k: Dictionary, who: String) -> String:
	for id: String in to_teach():
		if who == "named:" + taught_by(id) and id not in k.get("taught", []):
			(k.get_or_add("taught", []) as Array).append(id)
			sim.dirty = true
			return id
	return ""


## The one pattern that is still to be had from a neighbour the player knows, or "". Nobody is told before they have finished a garment.
static func to_ask(sim: Sim, k: Dictionary) -> String:
	for id: String in to_teach() if sim.seen("knitted") else []:
		if id not in k.get("taught", []) and Named.is_met(sim, taught_by(id)):
			return id
	return ""


# --- Collected and spun -----------------------------------------------------------------------------------------------


## Gives a home its first wool. What was knitted before any had to be collected stays, and so does some of every colour.
static func ensure(k: Dictionary) -> void:
	if k.has("balls"):
		return
	k.balls = {}
	if Scarves.all(k).is_empty():
		k.balls = AT_FIRST.duplicate()
	else:
		for dye: String in KnittingModels.WOOL:
			k.balls[dye] = KEPT


static func materials() -> Array:
	return _data.yarns


static func material(id: String) -> Dictionary:
	for y: Dictionary in _data.yarns:
		if y.id == id:
			return y
	return _data.yarns[0]


static func is_material(id: Variant) -> bool:
	return id is String and _data.yarns.any(func(y: Dictionary) -> bool: return y.id == id)


static func key_of(of: String, dye: String) -> String:
	return dye if of == WOOL else "%s.%s" % [of, dye]


## Whether this game knows it. A ball from a newer one stays in the home, and isn't shown.
static func is_wool(key: String) -> bool:
	return Wardrobe.dyes().has(dye_of(key)) and is_material(spun_of(key))


## What a ball is spun of.
static func spun_of(key: String) -> String:
	return key.get_slice(".", 0) if "." in key else WOOL


static func dye_of(key: String) -> String:
	return key.get_slice(".", 1) if "." in key else key


static func raw(k: Dictionary, of: String) -> int:
	return int(k.get("raw", {}).get(of, 0))


static func ball(k: Dictionary, key: String) -> int:
	return int(k.get("balls", {}).get(key, 0))


## The balls there are, in the order of the materials, and in that the fullest first.
static func balls(k: Dictionary) -> Array:
	var out: Array = k.get("balls", {}).keys().filter(func(b: String) -> bool: return ball(k, b) > 0 and is_wool(b))
	var order: Array = _data.yarns.map(func(y: Dictionary) -> String: return y.id)
	out.sort_custom(func(a: String, b: String) -> bool:
		var x: int = order.find(spun_of(a))
		var y: int = order.find(spun_of(b))
		return x < y if x != y else ball(k, a) > ball(k, b) if ball(k, a) != ball(k, b) else a < b)
	return out


static func collect(sim: Sim, k: Dictionary, of: String, rows: int) -> void:
	var all: Dictionary = k.get_or_add("raw", {})
	all[of] = int(all.get(of, 0)) + rows
	sim.dirty = true


## Rows of wool on a ball again, or off it.
static func wind(k: Dictionary, key: String, rows: int) -> void:
	var all: Dictionary = k.get_or_add("balls", {})
	all[key] = maxi(0, int(all.get(key, 0)) + rows)


## Everything there is to knit with, spun or not.
static func have(k: Dictionary) -> int:
	var all := 0
	for id: String in k.get("raw", {}):
		all += raw(k, id) if is_material(id) else 0
	for key: String in balls(k):
		all += ball(k, key)
	return all


## How many rows one ball of this would have now.
static func ball_of(k: Dictionary, of: String) -> int:
	return mini(BALL, raw(k, of))


## One ball of what was collected, coloured with a flower, or as it came with "". Returns its key, or "" if it can't be.
static func spin(sim: Sim, k: Dictionary, of: String, flower: String) -> String:
	var rows := ball_of(k, of)
	if rows <= 0 or flower != "" and (not Wardrobe.dyes().has(flower) or not sim.give_away(flower)):
		return ""
	k.raw[of] = raw(k, of) - rows
	var key := key_of(of, flower if flower != "" else NATURAL)
	wind(k, key, rows)
	k.wool = key
	sim.mark_seen("spun")
	sim.dirty = true
	return key


## The balls tweed would be spun from now: the three fullest of plain wool. Fewer if there aren't as many with enough on them.
static func for_tweed(k: Dictionary) -> Array:
	return balls(k).filter(func(b: String) -> bool: return spun_of(b) == WOOL and ball(k, b) >= TWEED).slice(0, 3)


## Some of three balls twisted into one, in the colour of the fullest, with flecks of the others. Returns its key, or "".
static func spin_tweed(sim: Sim, k: Dictionary) -> String:
	var from := for_tweed(k)
	if from.size() < 3:
		return ""
	for b: String in from:
		wind(k, b, -TWEED)
	var key := key_of("tweed", dye_of(from[0]))
	wind(k, key, TWEED * 3)
	k.wool = key
	sim.mark_seen("spun")
	sim.dirty = true
	return key


## The three balls as they were. Returns whether the tweed was still there for that.
static func unspin_tweed(sim: Sim, k: Dictionary, key: String, from: Array) -> bool:
	if ball(k, key) < TWEED * from.size():
		return false
	wind(k, key, -TWEED * from.size())
	for b: String in from:
		wind(k, b, TWEED)
	sim.dirty = true
	return true


static func fond_of(kind: String) -> String:
	return _data.fond.get(kind, "")


# --- On the needles ---------------------------------------------------------------------------------------------------


static func rows_of(id: String) -> int:
	return int(Wardrobe.about(id).get("knit", {}).get("rows", Scarves.FIRST))


## Begins a garment. What was on the needles goes into the basket. Returns "" or why not: "full" or "shut".
static func begin(sim: Sim, k: Dictionary, id: String) -> String:
	if id not in open_patterns(k):
		return "shut"
	if not Scarves.has_room(k) or (many(sim) >= MOST if id != Blankets.ID else Blankets.items(sim).size() >= Blankets.MOST):
		return "full"
	Scarves.begin_new(k, rows_of(id))
	k.what = id
	if k.get("wish", "") == id:
		k.erase("wish")
	sim.dirty = true
	return ""


## The ball to go on with when the one in use has run out: as near to it as there is. Or "".
static func next_ball(k: Dictionary, after: String) -> String:
	var there := balls(k)
	for key: String in there:
		if dye_of(key) == dye_of(after):
			return key
	return there[0] if not there.is_empty() else ""


## One row of the piece on the needles, if there is wool for it.
static func knit_row(k: Dictionary, key: String) -> bool:
	if ball(k, key) <= 0:
		return false
	wind(k, key, -1)
	Scarves.add_row(k.get_or_add("runs", []), key, k)
	return true


## The youngest row off again, and its wool on the ball. Returns the key, or "".
static func take_back(k: Dictionary) -> String:
	var key := Scarves.take_row(k.get_or_add("runs", []), k)
	if key != "":
		wind(k, key, 1)
	return key


static func _wind_all(k: Dictionary, piece: Dictionary) -> void:
	var of := Scarves.made_of(piece)
	for key: String in of:
		wind(k, key, int(of[key]))


## A piece that isn't finished, or a scarf, turned back into the wool it was made of.
static func unravel(sim: Sim, k: Dictionary, id: int) -> void:
	_wind_all(k, Scarves.by_id(k, id))
	Scarves.unravel(k, id)
	sim.dirty = true


## The same for a finished garment, as long as nobody has it on. Its rows stay counted.
static func unravel_item(sim: Sim, k: Dictionary, uid: int) -> bool:
	var item := Wardrobe.by_uid(sim, uid)
	if item.is_empty() or not is_knitted(item.id) or item.at != "basket":
		return false
	_wind_all(k, item)
	Wardrobe.items(sim).erase(item)
	sim.dirty = true
	return true


static func many(sim: Sim) -> int:
	return Wardrobe.items(sim).filter(func(i: Dictionary) -> bool: return is_knitted(i.id)).size()


## Off the needles and into the wardrobe, or among the blankets. Returns {item, opened}, or {} if it isn't done yet.
static func finish(sim: Sim, k: Dictionary, now: float) -> Dictionary:
	var id: String = str(k.get("what", SCARF))
	if id == SCARF or not Scarves.is_full(k):
		return {}
	var opened := count(k, k)
	var item := Wardrobe.find(sim, id, now) if id != Blankets.ID else Blankets.add(k, [])
	item.runs = k.runs.duplicate(true)
	if Scarves.has_under(k):
		item.under = k.under.duplicate()
	Scarves.clear_needles(k)
	sim.mark_seen("knitted")
	sim.dirty = true
	return {"item": item, "opened": opened}


# --- Given ------------------------------------------------------------------------------------------------------------


## When somebody is ready for something else there, or 0 if they are now.
static func ready_utc(item: Dictionary, now: float) -> float:
	if item.get("at") != "friend" or not is_knitted(str(item.get("id", ""))) or item.get("given_utc") == null:
		return 0.0
	var until := float(item.given_utc) + DAYS * DAY
	return until if now < until else 0.0


## What keeps somebody from putting this on: something knitted that is still new to them. Or {}.
static func in_the_way(sim: Sim, who: String, id: String, now: float) -> Dictionary:
	for other: Dictionary in Wardrobe.items_on(sim, who):
		if (Wardrobe.about(other.id).slot == Wardrobe.about(id).slot or Wardrobe.taste(who, "").get("one", false)) and ready_utc(other, now) > 0.0:
			return other
	return {}


# --- As it is drawn ---------------------------------------------------------------------------------------------------


## Its rows in a few letters, which go wherever a dye does: "ginger*4,silk.moonflower*2", the first row first.
static func code(item: Dictionary) -> String:
	var out := ",".join((item.get("runs", []) as Array).map(func(r: Array) -> String: return "%s*%d" % [r[0], int(r[1])]))
	return out if out != "" else PLAIN


static func is_code(dye: String) -> bool:
	return "*" in dye


## The runs again. Whatever makes no sense is left out, because it may come from another phone.
static func read(text: String) -> Array:
	var runs := []
	for part: String in text.split(",", false).slice(0, Scarves.RUNS):
		var key := part.get_slice("*", 0)
		var rows := int(part.get_slice("*", 1)) if part.get_slice_count("*") == 2 else 0
		if is_wool(key) and rows > 0:
			runs.append([key, mini(rows, 1000)])
	return runs


## The same with only what this game knows, for what a friend's phone sends.
static func tidy(text: Variant) -> String:
	return code({"runs": read(text)}) if text is String and text.length() < 3000 else PLAIN


## What a row in this wool looks like, or that of the stitch a garment has of its own.
static func stuff(id: String, key: String) -> String:
	var stitch: String = Wardrobe.about(id).get("knit", {}).get("stitch", "")
	return stitch + "_knit" if stitch != "" else str(material(spun_of(key)).stuff)


# --- A damaged home ---------------------------------------------------------------------------------------------------


static func mend_item(item: Dictionary, said: PackedStringArray) -> void:
	if not is_knitted(item.id):
		return
	var called := "wardrobe.items.%s" % item.id
	item.get_or_add("runs", [])
	Scarves.mend_runs(item, called, said)
	if item.get("given_utc") != null and not Mend.is_number(item.given_utc):
		said.append(called + ".given_utc")
		item.erase("given_utc")


## Builds from before knitting take everything knitted for something on the body, so somebody dressed there may have two hats
## on. They keep one of them, and the other goes back in the basket.
static func mend_worn(items: Array, said: PackedStringArray) -> void:
	var on := {}
	for item: Dictionary in items:
		if item.get("at") != "friend" or not Wardrobe.garments().has(item.id):
			continue
		var place := "%s %s" % [item.who, Wardrobe.about(item.id).slot]
		if on.has(place) and (is_knitted(item.id) or is_knitted(on[place].id)):
			said.append("wardrobe.items.%s.who" % on[place].id)
			on[place].at = "basket"
			for part: String in ["who", "given_utc"]:
				on[place].erase(part)
		on[place] = item


static func mend(k: Dictionary, said: PackedStringArray) -> void:
	for part: String in ["raw", "balls"]:
		if k.has(part) and not k[part] is Dictionary:
			said.append("quiet.knitting." + part)
			k.erase(part)
		for id: Variant in k.get(part, {}).keys():
			if not id is String or not Mend.is_number(k[part][id]) or float(k[part][id]) < 0.0:
				said.append("quiet.knitting.%s.%s" % [part, id])
				k[part].erase(id)
	Fleece.mend(k, said)
	Blankets.mend(k, said)
	if k.has("wish") and not k.wish is String:
		said.append("quiet.knitting.wish")
		k.erase("wish")
	if k.has("taught"):
		var good: Array = k.taught.filter(func(id: Variant) -> bool: return id is String) if k.taught is Array else []
		if not k.taught is Array or good.size() < k.taught.size():
			said.append("quiet.knitting.taught")
			k.taught = good
