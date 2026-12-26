class_name Tailoring
extends RefCounted
## Clothes sewn of cloth. A garment in data/clothes.json can have a second price in cloth (core/either.gd), and then has the
## colours of the cloth in bands. One with `layers` is made of several things: each layer has a `cost`, and an `or` for whoever
## would rather use something else, chosen like any second price, under the name "winter_coat.buttons".
##
## On the garment, beside what core/wardrobe.gd keeps:
##   other    true if the second price was paid        woven    the colours of its cloth, [flower, ...]
##   buttons  "shells" or "clay"                        lining   the wool in it as [[ball, rows], ...], or [] for long grass
## A ball is a key as in core/knitted.gd, or "wool" for some that nobody had spun yet.
##
## Wherever only a dye goes, all of this goes as a few letters: "=cloth:taro,white" or "=cloth:taro,white;shells;ginger".

const CODE := "=cloth:"
const WOOL := Knitted.WOOL
const FLOWER := "flower"
const WARM := ["wool", "merino", "alpaca", "tweed"]  ## What a lining can be of.
const BUTTONS := ["shells", "clay"]
const GRASS := "grass"  ## In the code, for a lining without wool.
const MOST := 40  ## Balls in one lining: at least a row of each.


static func layers(id: String) -> Dictionary:
	return Wardrobe.about(id).get("layers", {})


# --- What there is to sew with ----------------------------------------------------------------------------------------


## The balls that can go in a lining, those nobody has spun first and then the fullest.
static func _balls(k: Dictionary) -> Array:
	return Knitted.balls(k).filter(func(b: String) -> bool: return Knitted.spun_of(b) in WARM)


## Rows of wool there are for a lining. Before the needles have turned up nobody knows of any.
static func wool(sim: Sim) -> int:
	if not Fleece.has_basket(sim):
		return 0
	var k := Knitted.kept(sim)
	return _balls(k).reduce(func(sum: int, b: String) -> int: return sum + Knitted.ball(k, b), Knitted.raw(k, WOOL))


## So much of anything a garment takes can be used now.
static func at_hand(sim: Sim, what: String) -> int:
	match what:
		WOOL: return wool(sim)
		FLOWER: return Wardrobe.flowers(sim).reduce(func(sum: int, f: String) -> int: return sum + int(sim.state.bag.gifts[f]), 0)
	return Carry.at_hand(sim, what)


## Whether somebody knows of it: wool only once there are needles, and what is found somewhere once it was.
static func is_known(sim: Sim, what: String) -> bool:
	return Fleece.has_basket(sim) if what == WOOL else what == FLOWER or what in Materials.shown(sim)


# --- The price --------------------------------------------------------------------------------------------------------


## What a garment takes now, with everything that was chosen.
static func price(sim: Sim, id: String) -> Dictionary:
	var out := Either.price(sim, id).duplicate()
	for layer: String in layers(id):
		var part := of_layer(sim, id, layer)
		for m: String in part:
			out[m] = int(out.get(m, 0)) + int(part[m])
	return out


## What one layer takes now. While neither will do, the one that somebody has heard of is asked for.
static func of_layer(sim: Sim, id: String, layer: String) -> Dictionary:
	var name := "%s.%s" % [id, layer]
	var first := Either.of(sim.content, name, false)
	if not Either.can_pay(sim, first) and not first.keys().all(func(m: String) -> bool: return is_known(sim, m)) and Either.is_known(sim, name):
		return Either.second(sim.content, name)
	return Either.price(sim, name)


## What could be chosen instead, as {what is swapped: its price}: the garment itself, and each of its layers.
static func choices(sim: Sim, id: String) -> Dictionary:
	var out := {}
	for name: String in [id] + layers(id).keys().map(func(layer: String) -> String: return "%s.%s" % [id, layer]):
		var instead := Either.instead(sim, name)
		if not instead.is_empty():
			out[name] = instead
	return out


## Takes it all out of the satchel and the baskets, and writes on the garment what it is made of. Call it only when there is enough.
static func pay(sim: Sim, item: Dictionary) -> void:
	var cost := price(sim, item.id)
	var parts := {}
	for layer: String in layers(item.id):
		parts[layer] = of_layer(sim, item.id, layer)
	if Either.is_other(sim, item.id):
		item.other = true
	if Weaving.is_of(cost):
		item.woven = Weaving.colours(sim)
	for m: String in cost:
		if m not in [WOOL, FLOWER]:
			sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - int(cost[m])
	if parts.has("buttons"):
		item.buttons = parts.buttons.keys()[0]
	if parts.has("lining"):
		item.lining = _take_wool(sim, int(parts.lining[WOOL])) if parts.lining.has(WOOL) else []
	sim.dirty = true


static func _take_wool(sim: Sim, rows: int) -> Array:
	var k := Knitted.part(sim)
	var out := []
	var loose := mini(rows, Knitted.raw(k, WOOL))
	if loose > 0:
		k.raw[WOOL] = Knitted.raw(k, WOOL) - loose
		out.append([WOOL, loose])
		rows -= loose
	for ball: String in _balls(k):
		var some := mini(rows, Knitted.ball(k, ball))
		if some > 0:
			Knitted.wind(k, ball, -some)
			out.append([ball, some])
			rows -= some
	return out


## What was really paid for one, without its wool. Nobody knows any more which flowers a crown was made of.
static func paid(content: Content, item: Dictionary) -> Dictionary:
	var out := Either.of(content, item.id, is_same(item.get("other"), true)).duplicate()
	out.erase(FLOWER)
	if item.get("buttons") is String and item.buttons in BUTTONS:
		out[item.buttons] = int(out.get(item.buttons, 0)) + 1
	if item.get("lining") is Array and item.lining.is_empty():
		var grass := Either.second(content, item.id + ".lining")
		for m: String in grass:
			out[m] = int(out.get(m, 0)) + int(grass[m])
	return out


## The garment is taken apart again, and everything goes back where it was. Not off somebody who was given it.
static func unpick(sim: Sim, uid: int) -> bool:
	var item := Wardrobe.by_uid(sim, uid)
	if item.is_empty() or item.at not in ["basket", "worn"] or not Wardrobe.about(item.id).has("cost") or Wardrobe.about(item.id).cost.has(FLOWER):
		return false
	var back := paid(sim.content, item)
	for m: String in back:
		sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + int(back[m])
	var k := Knitted.part(sim) if not (item.get("lining", []) as Array).is_empty() else {}
	for some: Array in item.get("lining", []):
		if some[0] == WOOL:
			Knitted.collect(sim, k, WOOL, int(some[1]))
		else:
			Knitted.wind(k, some[0], int(some[1]))
	Wardrobe.items(sim).erase(item)
	sim.dirty = true
	return true


# --- As it is drawn ---------------------------------------------------------------------------------------------------


static func is_code(dye: String) -> bool:
	return dye.begins_with(CODE)


## What a garment looks like, in place of its dye. One that is dyed loses its bands, but a coat only the colour between them.
static func code(item: Dictionary) -> String:
	var woven := Weaving.tidy(item.get("woven"))
	var dyed: bool = item.get("dye") is String and Wardrobe.dyes().has(item.dye)
	if layers(item.id).is_empty():
		return item.dye if dyed else CODE + ",".join(woven) if not woven.is_empty() else ""
	if woven.is_empty():
		woven = [Pottery.WHITE]
	if dyed:
		woven[0] = item.dye
	return ";".join([CODE + ",".join(woven), item.buttons if item.get("buttons") in BUTTONS else BUTTONS[0], _lined_with(item.get("lining"))])


## The colour of a lining: that of most of its wool.
static func _lined_with(lining: Variant) -> String:
	var best := GRASS
	var most := 0
	for some: Variant in lining if lining is Array else []:
		if some is Array and some.size() == 2 and some[0] is String and Mend.is_number(some[1]) and int(some[1]) > most:
			most = int(some[1])
			best = Knitted.dye_of(some[0]) if Wardrobe.dyes().has(Knitted.dye_of(some[0])) else Knitted.NATURAL
	return best


## The code again as {woven, buttons, lining}. Whatever makes no sense is left out, because it may come from another phone.
static func read(text: String) -> Dictionary:
	var parts := text.trim_prefix(CODE).split(";")
	var woven := Weaving.tidy(Array(parts[0].split(",", false).slice(0, Weaving.MOST)))
	return {"woven": woven if not woven.is_empty() else [Pottery.WHITE], "buttons": parts[1] if parts.size() > 1 and parts[1] in BUTTONS else BUTTONS[0],
		"lining": parts[2] if parts.size() > 2 and Wardrobe.dyes().has(parts[2]) else GRASS}


## The same with only what this game knows, for what a friend's phone sends about this garment.
static func tidy(id: String, text: String) -> String:
	if text.length() > 300 or not could_be(id):
		return ""
	var it := read(text)
	return CODE + ",".join(it.woven) + ("" if layers(id).is_empty() else ";%s;%s" % [it.buttons, it.lining])


## Whether a garment is ever made of cloth.
static func could_be(id: String) -> bool:
	var about := Wardrobe.about(id)
	return Weaving.is_of(about.get("cost", {})) or Weaving.is_of(about.get("or", {}))


## How it would turn out if it were sewn now.
static func would_be(sim: Sim, id: String) -> String:
	if not Weaving.is_of(price(sim, id)):
		return ""
	var it := {"id": id, "woven": Weaving.colours(sim)}
	if layers(id).has("buttons"):
		it.buttons = of_layer(sim, id, "buttons").keys()[0]
	if layers(id).has("lining") and of_layer(sim, id, "lining").has(WOOL):
		var k := Knitted.kept(sim)
		var need := int(of_layer(sim, id, "lining")[WOOL])
		it.lining = [[WOOL, mini(need, Knitted.raw(k, WOOL))]]
		need -= int(it.lining[0][1])
		for ball: String in _balls(k):
			it.lining.append([ball, mini(need, Knitted.ball(k, ball))])
			need -= int(it.lining[-1][1])
	return code(it)


# --- A damaged home, and what friends see -----------------------------------------------------------------------------


## What a garment says of itself here, with only what makes sense. For Friends, and for mending.
static func tidy_item(item: Dictionary) -> Dictionary:
	var out := {}
	if is_same(item.get("other"), true):
		out.other = true
	var woven := Weaving.tidy(item.get("woven"))
	if not woven.is_empty():
		out.woven = woven
	if item.get("buttons") is String and item.buttons in BUTTONS:
		out.buttons = item.buttons
	if item.get("lining") is Array:
		out.lining = item.lining.filter(func(some: Variant) -> bool: return _is_wool(some) and (some[0] == WOOL or Knitted.is_wool(some[0]))).slice(0, MOST)
	return out


static func _is_wool(some: Variant) -> bool:
	return some is Array and some.size() == 2 and some[0] is String and some[0].length() < 60 and Mend.is_number(some[1]) and some[1] > 0 and some[1] <= 1000


static func mend_item(item: Dictionary, said: PackedStringArray) -> void:
	var good := tidy_item(item)
	if item.get("buttons") is String:  # Buttons and wool that only a newer game knows are kept.
		good.buttons = item.buttons
	if item.get("lining") is Array:
		good.lining = item.lining.filter(_is_wool).slice(0, MOST)
	for part: String in ["other", "woven", "buttons", "lining"]:
		if item.has(part) and not (part == "other" and item.other is bool) and (not good.has(part) or item[part] != good[part]):
			said.append("wardrobe.items.%s.%s" % [item.id, part])
			if good.has(part):
				item[part] = good[part]
			else:
				item.erase(part)
