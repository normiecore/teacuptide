class_name Kitchen
extends RefCounted
## The rules for cooking and eating. Any mix makes something, eating only ever helps, and nobody is ever hungry.
## Saved in state.kitchen as {dishes: {id: bowls}, recipes_utc: {id: first made}, fed_until_utc, hot_until_utc,
## salted: {dish: how many of its bowls had salt in the pot},
## last: the dish eaten last, last_good: what that one added, good_utc: {what: until when}}. What is after recipes_utc is missing until it happens.

const MOST := 3  ## Things in the pot at once.
const FED := 4.0 * 3600.0
const SALTED := 1.5  ## With a pinch of salt in the pot a meal does good for this much longer.
const HOT := 3600.0
const BY_FIRE := 900.0
const GOODS := ["stew", "greens", "drink", "sweet"]  ## What a meal can add, by the kind of dish. What each does is asked for with `does`.
const GREENS_CARE := 0.5  ## What watering takes off after greens.
const FED_CARE := 1.0 / 3.0  ## What watering takes off when fed, instead of a quarter.

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/food.json"))
static var _dishes := {}


static func ensure(sim: Sim) -> void:
	if not sim.state.has("kitchen"):
		sim.state.kitchen = {"dishes": {}, "recipes_utc": {}, "fed_until_utc": null, "hot_until_utc": null}


static func dishes() -> Dictionary:
	if _dishes.is_empty():
		for d: Dictionary in _data.dishes + _data.baked:
			_dishes[d.id] = d
	return _dishes


static func about(id: String) -> Dictionary:
	return dishes().get(id, dishes().pot_luck)


static func is_edible(content: Content, id: String) -> bool:
	return id in _data.edible or "food" in content.plants.get(id, {}).get("tags", [])


## What picking a plant gives, in the one word it has on the fire's tray and in the recipes.
static func word_for(content: Content, id: String) -> String:
	return "ginger" if id == "ginger" else content.plants.get(id, {}).get("gift", "something").split(" ")[-1]


## Every dish made here, the newest first. Not one that this version doesn't know.
static func known(sim: Sim) -> Array:
	var made: Dictionary = sim.state.kitchen.recipes_utc
	var out := made.keys().filter(func(id: String) -> bool: return dishes().has(id))
	out.sort_custom(func(a: String, b: String) -> bool: return float(made[a]) > float(made[b]))
	return out


## What the player holds that could go in the pot.
static func larder(sim: Sim) -> Array:
	return sim.state.bag.gifts.keys().filter(func(id: String) -> bool: return int(sim.state.bag.gifts[id]) > 0 and is_edible(sim.content, id))


## What an `oven` makes of some things is not what a pot does.
static func dish_from(what: Array, oven := false) -> String:
	var kinds := {}
	for id: String in what:
		kinds[id] = true
	var in_pot := kinds.keys()
	in_pot.sort()
	for id: String in dishes():
		if dishes()[id].from == in_pot and dishes()[id].get("oven", false) == oven:
			return id
	if oven:
		return dish_from(what)
	var islands := in_pot.filter(Fruits.is_one).size()
	for id: String in dishes():
		if islands > 0 and dishes()[id].get("islands", 0) == islands:
			return id
	return "pot_luck"


## Something they hold the makings of and have never made: one thing first, then two, then the threes that have a name.
## What they hold most of goes in first. An empty list when there is nothing new to try.
static func untried(sim: Sim, oven := false) -> Array:
	var have := larder(sim)
	var known: Dictionary = sim.state.kitchen.recipes_utc
	var best := []
	var score := 0
	for id: String in dishes():
		var from: Array = dishes()[id].from
		if from.is_empty() or known.has(id) or dishes()[id].get("oven", false) and not oven or dish_from(from, oven) != id or not from.all(func(f: String) -> bool: return f in have):
			continue
		var plenty := 0
		for f: String in from:
			plenty += mini(9, int(sim.state.bag.gifts[f]))
		var worth := 100 * (4 - from.size()) + plenty / from.size()
		if worth > score:
			score = worth
			best = from
	var fruits := have.filter(Fruits.is_one)
	for n: int in [2, 3]:  # Better than any other, since some of it came from a friend.
		if fruits.size() >= n and not known.has(dish_from(fruits.slice(0, n))):
			return fruits.slice(0, n)
	return best


## Cooks one to three things. Returns the dish, or "" if they are not all there.
static func cook(sim: Sim, what: Array, now: float, oven := false, pinch := false) -> String:
	if what.is_empty() or what.size() > MOST:
		return ""
	for id: String in what:
		if not is_edible(sim.content, id) or int(sim.state.bag.gifts.get(id, 0)) < what.count(id):
			return ""
	for id: String in what:
		sim.give_away(id)
	var k: Dictionary = sim.state.kitchen
	var dish := dish_from(what, oven)
	var gives := what.size() + Wardrobe.more_bowls(sim)
	var salted := mini(int(k.get("salted", {}).get(dish, 0)), bowls(sim, dish))  # Some of those may have been given away since.
	if pinch and int(sim.state.bag.materials.get(Salt.ID, 0)) > 0:
		sim.state.bag.materials[Salt.ID] = int(sim.state.bag.materials[Salt.ID]) - 1
		salted += gives
	if salted > 0:
		k.get_or_add("salted", {})[dish] = salted
	elif k.has("salted"):
		k.salted.erase(dish)
	k.dishes[dish] = int(k.dishes.get(dish, 0)) + gives
	if not k.recipes_utc.has(dish):
		k.recipes_utc[dish] = now
		sim._event("cooked", dish, now)
	sim.mark_seen("cooked")
	sim.dirty = true
	return dish


static func bowls(sim: Sim, dish: String) -> int:
	return int(sim.state.kitchen.dishes.get(dish, 0))


## One bowl leaves the satchel, for a mouth, a table or the crab.
static func take_bowl(sim: Sim, dish: String) -> bool:
	var left := bowls(sim, dish) - 1
	if left < 0:
		return false
	if left == 0:
		sim.state.kitchen.dishes.erase(dish)
	else:
		sim.state.kitchen.dishes[dish] = left
	sim.dirty = true
	return true


static func give_bowl(sim: Sim, dish: String) -> void:
	sim.state.kitchen.dishes[dish] = bowls(sim, dish) + 1
	sim.dirty = true


## Any meal does what it always has. On top of that, each kind of dish adds something of its own for as long, and two
## kinds go on side by side. Returns what it has begun, or "" if that was going on already.
static func eaten(sim: Sim, now: float, dish := "") -> String:
	var k: Dictionary = sim.state.kitchen
	var good: String = about(dish).good if dish != "" else ""
	if good == "luck":
		good = GOODS[sim.rng.randi() % GOODS.size()]
	var begun := good if good != "" and not does(sim, good, now) else ""
	var lasts := FED
	if int(k.get("salted", {}).get(dish, 0)) > 0:
		k.salted[dish] = int(k.salted[dish]) - 1
		lasts *= SALTED
	k.last = dish
	k.last_good = good
	var most := now + FED * SALTED  # Whatever an earlier one still had to give, a clock put back gives no more than this.
	k.fed_until_utc = clampf(float(k.fed_until_utc) if k.fed_until_utc != null else 0.0, now + lasts, most)
	if good != "":
		k.get_or_add("good_utc", {})[good] = clampf(float(k.get("good_utc", {}).get(good, 0.0)), now + lasts, most)
	var warm := now + (lasts if good == "drink" else HOT)
	k.hot_until_utc = warm if k.hot_until_utc == null else maxf(warm, float(k.hot_until_utc))  # Cake after tea takes no warmth away.
	sim.mark_seen("ate")
	sim.dirty = true
	return begun


## A cup of tea is empty. Hot, it warms. Cold, watering does more good for as long, as after greens.
static func drunk(sim: Sim, now: float, cold: bool) -> void:
	var k: Dictionary = sim.state.kitchen
	if cold:
		var goods: Dictionary = k.get_or_add("good_utc", {})
		goods.greens = maxf(now + HOT, float(goods.get("greens", 0.0)))
	else:
		k.hot_until_utc = now + HOT if k.hot_until_utc == null else maxf(now + HOT, float(k.hot_until_utc))
	sim.dirty = true


## Whether something of GOODS is at work.
static func does(sim: Sim, good: String, now: float) -> bool:
	return now < float(sim.state.get("kitchen", {}).get("good_utc", {}).get(good, 0.0))


## The part of what is left to grow that watering takes off.
static func care(sim: Sim, now: float) -> float:
	if does(sim, "greens", now):
		return GREENS_CARE
	return FED_CARE if is_fed(sim, now) else float(sim.content.rules.care_cuts_remaining_stage_by)


static func is_fed(sim: Sim, now: float) -> bool:
	var until: Variant = sim.state.get("kitchen", {}).get("fed_until_utc")
	return until != null and now < float(until)


## Hours that the last meal still does good.
static func hours(sim: Sim, now: float) -> float:
	return (float(sim.state.kitchen.fed_until_utc) - now) / 3600.0 if is_fed(sim, now) else 0.0


## How much of the last meal is still to come, 1 to 0.
static func left(sim: Sim, now: float) -> float:
	return clampf((float(sim.state.kitchen.fed_until_utc) - now) / FED, 0.0, 1.0) if is_fed(sim, now) else 0.0


static func is_hot(sim: Sim, now: float) -> bool:
	var until: Variant = sim.state.get("kitchen", {}).get("hot_until_utc")
	return until != null and now < float(until)


## Beside a fire. `longer` is from core/purpose.gd. It lasts a little after they walk away, so somebody can go out warm.
static func warm_up(sim: Sim, now: float, longer := 1.0) -> void:
	var until: Variant = sim.state.kitchen.hot_until_utc
	if until == null or float(until) < now + BY_FIRE * longer - 30.0:
		sim.state.kitchen.hot_until_utc = now + BY_FIRE * longer
		sim.dirty = true


static func shift(sim: Sim, by: float) -> void:
	for key: String in ["fed_until_utc", "hot_until_utc"]:
		if sim.state.get("kitchen", {}).get(key) != null:
			sim.state.kitchen[key] += by
	var goods: Dictionary = sim.state.get("kitchen", {}).get("good_utc", {})
	for good: String in goods:
		goods[good] += by
