class_name Presents
extends RefCounted
## What is in a present. One thing is {kind, id} with what belongs to it, as it has been since the first friends came. Several
## are {"kind": "bundle", "id": "bundle", "holds": [line, ...]}, where a line is one thing, or `many` that are alike. One
## single thing is always sent the first way, because an older game knows nothing else. An older game that gets a bundle
## says that it is too new, and then the giver keeps it.
##
## The kinds are "gift" (something picked), "dish", "seed" and "stored" (a thing to put out), and since then "material",
## "potted" (a plant with its earth) and "keepsake". Whatever comes from another phone goes through tidy().

const KINDS := ["gift", "dish", "seed", "stored", "material", "potted", "keepsake"]
const FIRST_KINDS := ["gift", "dish", "seed", "stored"]  ## What the first games with friends know.
const ARRANGED := "arranged"  ## How a "stored" thing with flowers in it is sent. An older game would throw the flowers away, and this it says it doesn't know, so the giver keeps it.
const BUNDLE := "bundle"
const MOST_LINES := 12  ## Different things in one present.
const MOST_MANY := 999  ## Of one thing.
const MOST_LETTERS := 3400  ## In a whole present. A host doesn't listen to more than Party.LONG from a guest at once.
const LONGEST_WAIT := 30.0 * 86400.0  ## Of a plant, in seconds.


static func is_bundle(gift: Dictionary) -> bool:
	return Friends._is(gift.get("kind"), BUNDLE)


## The things in it. Whatever isn't a line at all is passed over.
static func lines(gift: Variant) -> Array:
	if not gift is Dictionary:
		return []
	var all: Array = Friends._list(gift.get("holds")) if is_bundle(gift) else [gift]
	return all.filter(func(l: Variant) -> bool:
		return l is Dictionary and l.get("kind") is String and l.get("id") is String and l.id != "" and l.kind != BUNDLE) \
			.map(func(l: Dictionary) -> Dictionary: return l.merged({"kind": "stored"}, true) if l.kind == ARRANGED else l)


static func many(line: Dictionary) -> int:
	return clampi(Friends.whole(line.get("many"), 1), 1, MOST_MANY)


## Lines as one present, in the oldest shape that says all of it.
static func as_one(of: Array) -> Dictionary:
	of = of.map(func(l: Dictionary) -> Dictionary: return l.merged({"kind": ARRANGED}, true) if l.kind == "stored" and l.get("look") is Dictionary and l.look.has("stems") else l)
	if of.size() == 1 and (many(of[0]) == 1 or of[0].kind not in FIRST_KINDS):
		return of[0].duplicate(true)
	return {"kind": BUNDLE, "id": BUNDLE, "holds": of.duplicate(true)}


## Whether this game knows what a line is.
static func knows(content: Content, line: Dictionary) -> bool:
	match line.kind:
		"gift", "seed", "potted": return content.plants.has(line.id)
		"dish": return Kitchen.dishes().has(line.id)
		"stored": return content.objects.has(line.id) and line.id not in [Friends.PARCEL, Bond.SHELL, Carry.PILE]
		"material": return Materials.can_give(line.id)
		"keepsake": return Friends._is_keepsake(line.id, content)
	return false


static func can_be_given(content: Content, gift: Variant) -> bool:
	var all := lines(gift)
	if all.is_empty() or all.size() > MOST_LINES or is_bundle(gift) and all.size() != gift.holds.size():
		return false
	return all.all(func(l: Dictionary) -> bool: return knows(content, l))


## Whether there is something in it that makes sense but that only a newer game knows.
static func is_too_new(content: Content, gift: Variant) -> bool:
	if gift is Dictionary and is_bundle(gift) and Friends._list(gift.get("holds")).size() > MOST_LINES:
		return false
	return lines(gift).any(func(l: Dictionary) -> bool: return not knows(content, l) and (l.kind not in KINDS or l.id != Friends.PARCEL))


## Whether there is something in it that has been built on in stages. Older games would make it a plain one again.
static func is_built_on(gift: Variant) -> bool:
	return lines(gift).any(func(l: Dictionary) -> bool: return l.has("built") or l.has("given"))


## The same present with only what belongs to each thing, as it is kept and sent.
static func tidy(content: Content, gift: Dictionary) -> Dictionary:
	return as_one(lines(gift).slice(0, MOST_LINES).map(func(l: Dictionary) -> Dictionary: return _tidy_line(content, l)))


static func _tidy_line(content: Content, line: Dictionary) -> Dictionary:
	var out := {"kind": line.kind, "id": line.id}
	if many(line) > 1:
		out.many = many(line)
	match line.kind:
		"stored", ARRANGED:
			out.merge(Friends.story_of(line).merged(Stages.tidy(content, line.id, line)))
			out.kind = ARRANGED if out.get("look", {}).has("stems") else "stored"
		"potted": out.plant = _tidy_plant(content, line)
	return out


## A plant as it lies in the satchel, where what it waits for is in seconds. See core/make_space.gd.
static func _tidy_plant(content: Content, line: Dictionary) -> Dictionary:
	var plant := Friends._group(line.get("plant"))
	var most := int(content.rules.growth_stages)
	var out := {"stage": clampi(Friends.whole(plant.get("stage")), 0, most), "cared_this_stage": Friends.yes(plant.get("cared_this_stage")), "planted_utc": 0.0}
	for key: String in MakeSpace.WAITS:
		out[key] = clampf(Friends.number(plant.get(key)), 0.0, LONGEST_WAIT) if Friends.is_number(plant.get(key)) else null
	if out.stage_ready_utc == null and out.gift_ready_utc == null:  # Ready as soon as it is set down.
		out["gift_ready_utc" if out.stage >= most else "stage_ready_utc"] = 0.0
	return out.merged(Friends._tidy_story(plant, "planted_utc", content), true)


# --- Out of the satchel -------------------------------------------------------------------------------------------


## Why something can't be given away, as an id of what is said about it, or "". Nothing that comes only once leaves for good.
static func stays(sim: Sim, kind: String, id: String, item := {}) -> String:
	if kind == "carry":
		return "stays_carry"
	if kind == "keepsake":
		return "stays_once" if sim.content.secrets.has(id) or id == "ticket_punch" or SeaFinds.is_open(sim) and SeaFinds.needs(sim, id) else ""
	if kind != "stored":
		return ""
	if id in Friends._data.once:
		return "stays_once"
	if Rooms.holds_any(sim, item):
		return "stays_full"
	if is_same(item.get("egg"), true):
		return "stays_egg"
	if ClayThings.lodger(item) != "":
		return "stays_lodger"
	if Paintings.of_thing(item) != "":  # Nothing anybody drew leaves the phone but on a postcard.
		return "stays_painting"
	return ""


## Everything in the satchel, as lines with how many there are (`have`) and why some of it stays (`why`). Things that look
## different are different lines, and those have a `key`.
static func in_satchel(sim: Sim) -> Array:
	var bag: Dictionary = sim.state.bag
	var out := []
	var add := func(kind: String, id: String, have: int, more := {}) -> void:
		if have > 0 and (knows(sim.content, {"kind": kind, "id": id}) or kind == "carry"):
			out.append({"kind": kind, "id": id, "have": mini(have, MOST_MANY), "why": stays(sim, kind, id, more.get("item", {}))}.merged(more))
	for id: String in bag.gifts:
		add.call("gift", id, int(bag.gifts[id]))
	for id: String in sim.state.kitchen.dishes:
		add.call("dish", id, Kitchen.bowls(sim, id))
	for id: String in bag.seeds:
		add.call("seed", id, int(bag.seeds[id]))
	var potted := {}
	for plant: Dictionary in bag.get("potted", []):
		potted[plant.id] = int(potted.get(plant.id, 0)) + 1
	for id: String in potted:
		add.call("potted", id, potted[id])
	var stored := {}
	for item: Dictionary in bag.stored_items:
		stored.get_or_add(Sim.look_key(item) + (":egg" if is_same(item.get("egg"), true) or ClayThings.lodger(item) != "" else ""), []).append(item)
	for key: String in stored:
		add.call("stored", stored[key][0].id, stored[key].size(), {"key": key.trim_suffix(":egg"), "item": stored[key][0]})
	for id: String in Materials.ALL.filter(Materials.can_give):
		add.call("material", id, int(bag.materials.get(id, 0)))
	var kept := {}
	for id: String in bag.keepsakes:
		kept[id] = int(kept.get(id, 0)) + 1
	for id: String in kept:
		add.call("keepsake", id, kept[id])
	for id: String in Favours.parcels(sim):
		add.call("carry", id, 1)
	var free := out.filter(func(l: Dictionary) -> bool: return l.why == "")
	return free + out.filter(func(l: Dictionary) -> bool: return l.why != "")


## How many of it can be given.
static func held(sim: Sim, line: Dictionary) -> int:
	var bag: Dictionary = sim.state.bag
	match line.kind:
		"gift": return int(bag.gifts.get(line.id, 0))
		"dish": return Kitchen.bowls(sim, line.id)
		"seed": return int(bag.seeds.get(line.id, 0))
		"material": return int(bag.materials.get(line.id, 0)) if Materials.can_give(line.id) else 0
		"potted": return MakeSpace.potted(sim, line.id)
		"keepsake": return bag.keepsakes.count(line.id) if stays(sim, "keepsake", line.id) == "" else 0
		"stored": return _stored(sim, line).size()
	return 0


## The things in the satchel a line means, the next one out first.
static func _stored(sim: Sim, line: Dictionary) -> Array:
	var out: Array = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool:
		return i.id == Hanging.of(line.id) and (not line.has("key") or Sim.look_key(i) == line.key) and stays(sim, "stored", i.id, i) == "")
	out.reverse()
	return out


## Takes it all out of the satchel, or nothing if some of it isn't there. Returns the pieces as they were, which receive()
## puts back exactly.
static func take(sim: Sim, of: Array) -> Array:
	var out := []
	for line: Dictionary in of:
		if held(sim, line) < many(line):
			for piece: Dictionary in out:
				receive(sim, piece)
			return []
		out.append_array(_take_line(sim, line, many(line)))
	return out


static func _take_line(sim: Sim, line: Dictionary, n: int) -> Array:
	var bag: Dictionary = sim.state.bag
	var pieces := _find(sim, line, n)
	sim.dirty = true
	match line.kind:
		"stored":
			for piece: Dictionary in pieces:
				_lift(bag.stored_items, piece.item)
		"potted":
			for piece: Dictionary in pieces:
				_lift(bag.potted, piece.plant)
		"keepsake":
			for i in n:
				bag.keepsakes.erase(line.id)
		"dish":
			for i in n:
				Kitchen.take_bowl(sim, line.id)
		"material": bag.materials[line.id] = int(bag.materials[line.id]) - n
		"gift", "seed":
			var pocket: Dictionary = bag.gifts if line.kind == "gift" else bag.seeds
			pocket[line.id] = int(pocket[line.id]) - n
			if pocket[line.id] == 0:
				pocket.erase(line.id)
	return pieces


## What `n` of a line are in the satchel. Of plants the most grown go first, as when one is taken out.
static func _find(sim: Sim, line: Dictionary, n: int) -> Array:
	match line.kind:
		"stored": return _stored(sim, line).slice(0, n).map(func(i: Dictionary) -> Dictionary: return {"kind": "stored", "id": i.id, "item": i})
		"potted":
			var all: Array = sim.state.bag.potted.filter(func(p: Dictionary) -> bool: return p.id == line.id)
			all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.stage) > int(b.stage))
			return all.slice(0, n).map(func(p: Dictionary) -> Dictionary: return {"kind": "potted", "id": line.id, "plant": p})
	return [{"kind": line.kind, "id": line.id}.merged({"many": n} if n > 1 else {})]


## This very one, because two may be alike in everything.
static func _lift(from: Array, what: Dictionary) -> void:
	from.remove_at(from.find_custom(func(i: Dictionary) -> bool: return is_same(i, what)))


## As much of it as is there leaves the satchel for good. `gift` is as it was sent, and of things and plants only the very ones
## that were in it go: somebody may have another vase by now, with a shape or names of its own. Returns whether anything did.
static func let_go(sim: Sim, gift: Dictionary) -> bool:
	var some := false
	for line: Dictionary in lines(gift):
		var n := mini(many(line), held(sim, line))
		if line.kind in ["stored", "potted"]:
			var alike := _find(sim, line, MOST_MANY).filter(_is_like.bind(sim.content, line))
			n = mini(many(line), alike.size())
			for piece: Dictionary in alike.slice(0, n):
				_lift(sim.state.bag.stored_items if line.kind == "stored" else sim.state.bag.potted, piece.get("item", piece.get("plant")))
			sim.dirty = sim.dirty or n > 0
		elif n > 0:
			_take_line(sim, line, n)
		some = some or n > 0
	return some


## Whether a piece in the satchel is what this line of a present says, with all that belongs to it. Both are tidied, because
## whole numbers come back from a saved home as another type.
static func _is_like(piece: Dictionary, content: Content, line: Dictionary) -> bool:
	return _tidy_line(content, piece.merged(piece.get("item", {}))) == _tidy_line(content, line.merged({"many": 1}, true))


## The present to send for pieces that take() gave. What is alike in everything goes together.
static func from_pieces(content: Content, pieces: Array) -> Dictionary:
	var out := []
	for piece: Dictionary in pieces:
		var line := _tidy_line(content, piece.merged(piece.get("item", {})))
		var n := many(line)
		line.erase("many")
		var like: int = out.find_custom(func(o: Array) -> bool: return o[0] == line)
		if like < 0:
			out.append([line, n])
		else:
			out[like][1] += n
	return as_one(out.map(func(o: Array) -> Dictionary: return o[0].merged({"many": o[1]} if o[1] > 1 else {})))


## The present those lines would make, with everything still in the satchel.
static func preview(sim: Sim, of: Array) -> Dictionary:
	var pieces := []
	for line: Dictionary in of:
		pieces.append_array(_find(sim, line, many(line)))
	return from_pieces(sim.content, pieces)


## Whether it is small enough to be one present.
static func fits(gift: Dictionary) -> bool:
	return lines(gift).size() <= MOST_LINES and JSON.stringify(gift).length() <= MOST_LETTERS


# --- Into the satchel ---------------------------------------------------------------------------------------------


static func receive(sim: Sim, gift: Dictionary) -> void:
	for line: Dictionary in lines(gift):
		_receive_line(sim, line, many(line))
	sim.dirty = true


static func _receive_line(sim: Sim, line: Dictionary, n: int) -> void:
	var bag: Dictionary = sim.state.bag
	match line.kind:
		"gift": bag.gifts[line.id] = int(bag.gifts.get(line.id, 0)) + n
		"dish":
			for i in n:
				Kitchen.give_bowl(sim, line.id)
		"seed":
			bag.seeds[line.id] = int(bag.seeds.get(line.id, 0)) + n
			bag.seed_sources.get_or_add(line.id, sim.state.crab.place)
		"material":
			if knows(sim.content, line):
				bag.materials[line.id] = int(bag.materials.get(line.id, 0)) + n
				bag.material_sources.get_or_add(line.id, sim.state.crab.place)
		"keepsake":
			for i in n:
				bag.keepsakes.append(line.id)
		"potted":
			MakeSpace.ensure(sim)
			for i in n:
				bag.potted.append({"id": line.id, "from_place": sim.state.crab.place}.merged(_tidy_plant(sim.content, line), true))
		"stored":
			if line.get("item") is Dictionary:  # My own, as it was.
				bag.stored_items.append(line.item)
				return
			for i in n:
				var item := {"id": line.id, "from_place": sim.state.crab.place, "skin": null}
				item.merge(Friends.story_of(line).merged(Stages.tidy(sim.content, line.id, line)).duplicate(true), true)
				bag.stored_items.append(item)


## Takes some of what is in a parcel, by its place in lines(). What isn't taken stays in it, and with nothing left the
## parcel is gone. Returns the lines taken.
static func take_out(sim: Sim, item: Dictionary, wanted: Array) -> Array:
	if item.get("id") != Friends.PARCEL or not sim.state.home.items.any(func(i: Dictionary) -> bool: return is_same(i, item)) or is_too_new(sim.content, item.get("gift")):
		return []
	var taken := []
	var left := []
	var all := lines(item.get("gift"))
	for i in all.size():
		(taken if i in wanted else left).append(all[i])
	taken = taken.filter(func(l: Dictionary) -> bool: return knows(sim.content, l))
	for line: Dictionary in taken:
		receive(sim, line)
		if line.kind == "stored":  # Throwing away what somebody gave is asked about (core/letting_go.gd).
			for thing: Dictionary in sim.state.bag.stored_items.slice(-many(line)):
				thing.gifted = true
	if left.is_empty():
		_lift(sim.state.home.items, item)
	else:
		item.gift = as_one(left)
	sim.dirty = true
	return taken
