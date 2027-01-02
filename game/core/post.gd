class_name Post
extends RefCounted
## The postbox: where everything that comes for the player can be found. Bottle letters, lines on the pager, pictures and cards
## that friends gave, and parcels, which are set down at its foot when whoever sent them wasn't here. Nothing new goes between
## phones for it: it only shows what has arrived already.
##
## It comes by itself with the first friend or the first letter in a bottle, whichever is first, but never on the first visit.
## Whoever has one keeps it, and nobody is given a second. Eight letters still make it an address: then it has a plate with the
## player's name (Dot's favour, "f_post"), which is never saved because it goes by that favour.
##
## Saved in state.post as {came: true once there is no need to bring one, cards: [{p, by}]}: pictures that friends gave and
## nobody has looked at yet. `p` is the id in Pictures, which is on this phone only.

const ID := "postbox"
const PLATE := "f_post"
const MOST := 20  ## Cards that wait. The oldest go off this list, and stay among the pictures.


static func ensure(sim: Sim) -> void:
	of(sim)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("post"):
		sim.state.post = {}
	var p: Dictionary = sim.state.post
	if p.size() < 2:
		p.merge({"came": false, "cards": []})
	return p


## The first box, into the satchel. Returns whether it has come just now.
static func bring(sim: Sim) -> bool:
	if of(sim).came or sim.is_first_visit():
		return false
	var has_one := sim.stored_count(ID) > 0 or Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == ID)
	if not has_one and int(Tides.of(sim).letters) < 1 and Visits.friends(sim).is_empty():
		return false
	of(sim).came = true
	sim.dirty = true
	if has_one:
		return false
	sim.state.bag.stored_items.append({"id": ID, "from_place": sim.here(), "skin": null, "memory": "given", "by": "postie"})
	return true


static func has_plate(sim: Sim) -> bool:
	return Favours.of(sim).done.has(PLATE)


## The box as it stands in the garden, or {}.
static func standing(sim: Sim) -> Dictionary:
	for i: Dictionary in sim.state.home.items:
		if i.id == ID:
			return i
	return {}


## Where a parcel goes that somebody sent without being here: as near the box as it fits.
static func foot(sim: Sim, otherwise: Vector2i) -> Vector2i:
	var box := standing(sim)
	return Sim.tile_of(box) if not box.is_empty() else otherwise


# --- What is in it ----------------------------------------------------------------------------------------------------


static func card_came(sim: Sim, picture: String, by: String) -> void:
	var cards: Array = of(sim).cards
	cards.append({"p": picture, "by": by})
	while cards.size() > MOST:
		cards.pop_front()
	sim.dirty = true


static func card_seen(sim: Sim, picture: String) -> void:
	var cards: Array = of(sim).cards
	var left := cards.filter(func(c: Dictionary) -> bool: return c.p != picture)
	if left.size() != cards.size():
		of(sim).cards = left
		sim.dirty = true


static func cards(sim: Sim) -> Array:
	return of(sim).cards


static func parcels(sim: Sim) -> Array:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL)


static func has_new_letter(sim: Sim, box: Dictionary) -> bool:
	var look: Variant = box.get("look")
	return int(Tides.of(sim).letters) > (0 if look == null else int(look.get("read", 0)))


## Whether the flag is up.
static func has_news(sim: Sim, box: Dictionary) -> bool:
	return has_new_letter(sim, box) or not cards(sim).is_empty() or not parcels(sim).is_empty() or sim.lines_wait


static func mend(post: Dictionary, said: PackedStringArray) -> void:
	if post.has("came") and not post.came is bool:
		said.append("post.came")
		post.came = true  # Better none than a second one.
	if post.has("cards") and not post.cards is Array:
		said.append("post.cards")
		post.cards = []
	if post.has("cards"):
		Mend._only(post.cards, "post.cards", said, func(v: Variant) -> bool: return v is Dictionary and v.get("p") is String and v.get("by") is String)
