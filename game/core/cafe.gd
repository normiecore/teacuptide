class_name Cafe
extends RefCounted
## The penguins' cafe at River Mouth: what is on the menu, who is in, and what somebody has had there. Nothing costs
## anything, and nobody is counted for coming. What is on the slate goes by the time of year and comes round again.
## Its words and drinks are in data/cafe.json. What it looks like is in play/pastimes/cafe.gd.
## Kept in Calm.part(sim, "cafe"): `had`, {drink: how many cups}, `tip`, {who, drink} that somebody told them to have, and
## `tried`, true once they have.

const AT := "river_mouth"
const LEARNT := 3  ## Cups of one drink before Beryl writes it out.
const WITH_FRIEND := 1  ## The same with a friend at the table.
const MOST_IN := 2  ## Others in there at once.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cafe.json"))


static func _kept(sim: Sim) -> Dictionary:
	return Calm.part(sim, "cafe")


## Whether that is kept there. A damaged home may hold anything.
static func _is(kept: Variant, word: String) -> bool:
	return kept is String and kept == word


const CARRIES := 2  ## Cups to take away that somebody has with them at most, one for a friend's islander or the crab.


## How many of its drinks are in the satchel.
static func carried(sim: Sim) -> int:
	return drinks().reduce(func(n: int, id: String) -> int: return n + Kitchen.bowls(sim, id), 0)


static func drinks() -> Array:
	return data.menu + data.specials.map(func(s: Dictionary) -> String: return s.id) + data.by_cart


## What is on the slate now.
static func special(now: float) -> String:
	var day := Season.day(now)
	var out: String = data.specials[-1].id  # Summer goes on over the new year.
	for s: Dictionary in data.specials:
		if day >= float(s.from):
			out = s.id
	return out


## With whatever the crab cart has brought them the makings of (core/cart_run.gd).
static func menu(now: float, sim: Sim) -> Array:
	return data.menu + [special(now)] + CartRun.drinks(sim)


static func cups(sim: Sim, drink: String) -> int:
	var had: Variant = _kept(sim).get("had")
	var n: Variant = had.get(drink, 0) if had is Dictionary else 0
	return int(n) if n is int or n is float else 0


## A cup is empty. Returns whether that was the one after which they can make it at home.
static func had(sim: Sim, drink: String, now: float, in_company: bool) -> bool:
	if drink not in drinks():
		return false
	var k := _kept(sim)
	if not k.get("had") is Dictionary:
		k.had = {}
	k.had[drink] = mini(cups(sim, drink) + 1, 9999)
	if k.get("tip") is Dictionary and _is(k.tip.get("drink"), drink):
		k.tried = true
	Kitchen.drunk(sim, now, Kitchen.about(drink).get("form", "tea") == "drink")
	sim.dirty = true
	var knows: Dictionary = sim.state.kitchen.recipes_utc
	if knows.has(drink) or cups(sim, drink) < (WITH_FRIEND if in_company else LEARNT):
		return false
	knows[drink] = now
	return true


# --- Who is in --------------------------------------------------------------------------------------------------------


## People the player has met who could have come over today: never one who is to be seen on this beach, or aboard.
static func regulars(sim: Sim, now: float) -> Array:
	var could: Array = data.regulars.keys().filter(func(who: String) -> bool:
		return Folk.is_known(sim, who) and Folk.usual_place(sim, who) != AT and not Folk.is_aboard(sim, who) and Folk.caller(sim) != who and who not in Folk.guests_at(sim, AT))
	if could.is_empty():
		return []
	var turn := floori(now / 10800.0)  # Others come in after some hours.
	var out := []
	for i in mini(MOST_IN, could.size()):
		out.append(could[posmod(turn + i, could.size())])
	return out


static func is_regular(who: Variant) -> bool:
	return who is String and data.regulars.has(who)


## What one of them says now. A tip first, and once it was taken, that they have heard. Then whatever else they have.
static func says(sim: Sim, who: String, now: float, times: int) -> String:
	var k := _kept(sim)
	var it: Dictionary = data.regulars[who]
	var drink: String = special(now) if it.drink == "special" else it.drink
	var tip: Variant = k.get("tip")
	if tip is Dictionary and _is(tip.get("who"), who) and Friends.yes(k.get("tried")):
		k.erase("tip")
		k.erase("tried")
		sim.dirty = true
		return it.pleased
	if times == 0 and cups(sim, drink) == 0:
		k.tip = {"who": who, "drink": drink}
		k.erase("tried")
		sim.dirty = true
		return it.tip
	return it.says[times % it.says.size()]
