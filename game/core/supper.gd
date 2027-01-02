class_name Supper
extends RefCounted
## An evening at the penguins' cafe (data/supper.json). Three people come in, one after the other, and say how they are. Two
## cook for each: both have half of the shelf and put in one thing, so neither can do it without the other. Any two things
## make a dish. It is right if it has both tastes they are after, and if not, what they say tells which is missing. Nothing
## runs out, nobody is cross, and nothing is counted but the evenings.
##
## How things stand is one Dictionary, the same on every phone, and act() is the only thing that changes it:
##   n       the number of this evening, from which the shelves follow     v     how often it has changed
##   who     who comes: [[id, which wish]]                                  i     which of them it is now
##   p       where it is: OPEN to SITS                                      lots  the people in here, each by a number of theirs
##   cooks   the two who cook now, by their lots, or KEITH                  up    what each of them holds up, or ""
##   pot     what each has put in, or ""                                    stir, laid   how far those are
##   by      the lot of whoever carries it over                             ate   [[who, dish, right]] so far
##   season  0 to 3 from summer, for what is on the shelf
##   look    how the place looks: [name or -1, cloth, plates on the wall]
## Kept in Calm.part(sim, "supper"): {n: evenings, called, cloth, likes: {who: [dishes that were right]}, last: {who: which wish}}.

const ID := "supper"
const KEITH := 0  ## His lot, while he has the other half of the shelf.
const OPEN := 0  ## Waiting for somebody on their way,
const COOK := 1
const READY := 2  ## stirring, and laying the table,
const CARRY := 3
const EATS := 4
const TOLD := 5
const SITS := 6  ## and then everybody sits down with them.
const GUESTS := 3
const STIRS := 3
const LAYS := 3
const HALF := 3  ## Things each has on their half, besides what they brought.
const MOST := 4  ## People in here at once.
const OURS := 3  ## After so many evenings they are the player's to name.
const PLATES := 12

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/supper.json"))


static func _kept(sim: Sim) -> Dictionary:
	return Calm.part(sim, ID)


static func _number(of: Dictionary, key: String, least: int, most: int, other := 0) -> int:
	var n: Variant = of.get(key)
	return clampi(int(n), least, most) if Friends.is_number(n) else other


static func name_of(who: String, sim: Sim) -> String:
	match who:
		"beryl", "keith":
			return who.capitalize()
		"sid":
			return Named.about("sid").get("name", "Sid")
	return Folk.name_of(who, sim)


static func evenings(sim: Sim) -> int:
	return _number(_kept(sim), "n", 0, 9999)


## [which name or -1, which cloth, how many plates]
static func look_of(sim: Sim) -> Array:
	var k := _kept(sim)
	return [_number(k, "called", -1, data.names.size() - 1, -1), _number(k, "cloth", 0, data.cloths.size() - 1), mini(evenings(sim), PLATES)]


static func call_it(sim: Sim, name_: int, cloth: int) -> void:
	_kept(sim).called = clampi(name_, 0, data.names.size() - 1)
	_kept(sim).cloth = clampi(cloth, 0, data.cloths.size() - 1)
	sim.dirty = true


static func likes(sim: Sim, who: String) -> Array:
	var all: Variant = _kept(sim).get("likes")
	var its: Variant = all.get(who) if all is Dictionary else null
	return its.filter(func(d: Variant) -> bool: return d is String and Kitchen.dishes().has(d)) if its is Array else []


# --- Who comes ----------------------------------------------------------------------------------------------------------


## Three who could have come over this evening. People the player has met, and those of the cafe itself to make it up.
static func guests(sim: Sim, n: int) -> Array:
	var could: Array = data.people.keys().filter(func(who: String) -> bool:
		return who not in data.newcomers and Folk.is_known(sim, who) and Folk.usual_place(sim, who) != Cafe.AT and not Folk.is_aboard(sim, who) and Folk.caller(sim) != who and who not in Folk.guests_at(sim, Cafe.AT))
	var out := []
	for i in could.size():
		if out.size() < GUESTS:
			out.append(could[posmod(n * GUESTS + i, could.size())])
	for who: String in data.newcomers:
		if out.size() < GUESTS:
			out.append(who)
	if evenings(sim) == 0:  # The first is for her: it is why they are here.
		out = ["beryl"] + out.filter(func(w: String) -> bool: return w != "beryl").slice(0, GUESTS - 1)
	return out.map(func(who: String) -> Array: return [who, _wish_for(sim, who)])


static func _wish_for(sim: Sim, who: String) -> int:
	var last: Variant = _kept(sim).get("last")
	return posmod(_number(last if last is Dictionary else {}, who, 0, 99, -1) + 1, data.people[who].wishes.size())


## 0 to 3 from summer. It goes along with the evening, so that every phone sees the same shelf.
static func season(now: float) -> int:
	return int((Season.day(now) + 31.0) / 91.4) % 4


static func fresh(sim: Sim, n: int, lot: int, open := false, now := 0.0) -> Dictionary:
	var s := {"season": season(now), "n": n, "v": 0, "who": guests(sim, evenings(sim)), "i": 0, "p": OPEN if open else COOK, "lots": [lot], "cooks": [], "up": ["", ""], "pot": ["", ""], "stir": 0, "laid": 0, "by": KEITH, "ate": [], "look": look_of(sim)}
	_set_cooks(s)
	return s


static func wish(s: Dictionary) -> Dictionary:
	var one: Array = s.who[s.i]
	return data.people[one[0]].wishes[one[1]]


static func guest(s: Dictionary) -> String:
	return s.who[s.i][0]


# --- The shelf ----------------------------------------------------------------------------------------------------------


## What is said of it on the shelf.
static func taste_of(what: String) -> String:
	return data.tasted[data.tastes[what][0]]


static func has_taste(what: String, taste: String) -> bool:
	return taste in data.tastes.get(what, [])


## What lies on one half of the shelf. The two that are right never lie on the same one.
static func shelf(s: Dictionary, half: int) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([int(s.n), int(s.i)])
	var all: Array = data.basics + [data.seasonal[int(s.season)]]
	for i in range(all.size() - 1, 0, -1):
		var j := dice.randi_range(0, i)
		var was: Variant = all[i]
		all[i] = all[j]
		all[j] = was
	var needs: Array = wish(s).needs
	var halves := [[], []]
	var first := dice.randi_range(0, 1)
	for k in 2:
		var it: String = all.filter(func(x: String) -> bool: return has_taste(x, needs[k]))[0]
		halves[(first + k) % 2].append(it)
		all.erase(it)
	for k in 2:  # Another thing with the same taste would have been right as well, and is no puzzle.
		all = all.filter(func(x: String) -> bool: return not has_taste(x, needs[k]))
	for x: String in all:
		for h: Array in halves:
			if h.size() < HALF:
				h.append(x)
				break
	var out: Array = halves[half]
	out.sort()
	return out


## What the crab cart has brought to the cafe for it. It never runs out, like the rest of the shelf.
static func by_cart(sim: Sim, s: Dictionary, half: int) -> Array:
	var on := shelf(s, half)
	return CartRun.for_the_shelf(sim).filter(func(x: String) -> bool: return data.tastes.has(x) and x not in on)


## What of the player's own could go in, with a taste to it: two kinds at most, those there are most of.
static func brought(sim: Sim, s: Dictionary, half: int) -> Array:
	var carted := by_cart(sim, s, half)
	var on := shelf(s, half) + carted
	var own := Kitchen.larder(sim).filter(func(x: String) -> bool: return data.tastes.has(x) and x not in on)
	own.sort_custom(func(a: String, b: String) -> bool: return Kitchen.held(sim, a) > Kitchen.held(sim, b))
	return own.slice(0, mini(2, 3 - carted.size()))  # Six rows at most, so that they all show.


static func dish(s: Dictionary) -> String:
	var what := {}
	for x: String in s.pot:
		if x != "":
			what[x] = true
	return Kitchen.dish_from(what.keys()) if not what.is_empty() else ""


## The taste that is still missing, or "" if it is right.
static func missing(s: Dictionary) -> String:
	for taste: String in wish(s).needs:
		if not s.pot.any(func(x: String) -> bool: return has_taste(x, taste)):
			return taste
	return ""


static func says(s: Dictionary) -> String:
	var lacks := missing(s)
	if lacks != "" and not wish(s).needs.any(func(taste: String) -> bool: return s.pot.any(func(x: String) -> bool: return has_taste(x, taste))):
		return data.people[guest(s)].lost
	return wish(s).right if lacks == "" else wish(s).near[lacks]


# --- What somebody does -------------------------------------------------------------------------------------------------


static func half_of(s: Dictionary, lot: int) -> int:
	return s.cooks.find(lot)


## The next two in the order they came in. Alone, Keith has the other half.
static func _set_cooks(s: Dictionary) -> void:
	var n: int = s.lots.size()
	s.cooks = [s.lots[0], KEITH] if n == 1 else [s.lots[(2 * int(s.i)) % n], s.lots[(2 * int(s.i) + 1) % n]]


static func _again(s: Dictionary) -> void:
	s.p = COOK
	s.up = ["", ""]
	s.pot = ["", ""]
	s.stir = 0
	s.laid = 0
	s.by = KEITH


## Somebody does something. Returns whether that could be done, and then it has been.
static func act(s: Dictionary, lot: int, what: String, x := "") -> bool:
	var half := half_of(s, lot)
	var did := true
	match what:
		"come":
			did = lot != KEITH and lot not in s.lots and s.lots.size() < MOST
			if did:
				s.lots.append(lot)
				if KEITH in s.cooks and s.p <= COOK:  # He gives up his half, if nothing of it is in the pot yet.
					var his: int = half_of(s, KEITH)
					if s.pot[his] == "":
						s.cooks[his] = lot
						s.up[his] = ""
		"go":
			did = lot in s.lots and s.lots.size() > 1
			if did:
				s.lots.erase(lot)
				if half >= 0:
					var free: Array = s.lots.filter(func(l: int) -> bool: return l not in s.cooks)
					s.cooks[half] = free[0] if not free.is_empty() else KEITH
					if s.p <= COOK and s.pot[half] == "":
						s.up[half] = ""
				if s.p == CARRY and s.by == lot:
					s.by = s.lots[0]
		"begin":
			did = s.p == OPEN
			if did:
				s.p = COOK
		"hold":
			did = s.p == COOK and half >= 0 and s.pot[half] == "" and (x == "" or data.tastes.has(x)) and s.up[half] != x
			if did:
				s.up[half] = x
		"put":
			did = s.p == COOK and half >= 0 and s.pot[half] == "" and s.up[half] != ""
			if did:
				s.pot[half] = s.up[half]
				s.up[half] = ""
				if "" not in s.pot:
					s.p = READY
		"out":
			did = s.p == COOK and half >= 0 and s.pot[half] != ""
			if did:
				s.up[half] = s.pot[half]
				s.pot[half] = ""
		"stir", "lay":
			var of: String = {"stir": "stir", "lay": "laid"}[what]
			did = s.p == READY and s[of] < (STIRS if of == "stir" else LAYS)
			if did:
				s[of] += 1
		"take":
			did = s.p == READY and s.stir >= STIRS and s.laid >= LAYS
			if did:
				s.p = CARRY
				s.by = lot
		"there":
			did = s.p == CARRY
			if did:
				s.p = EATS
		"eaten":
			did = s.p == EATS
			if did:
				s.p = TOLD
				s.ate = s.ate.slice(-11) + [[guest(s), dish(s), missing(s) == ""]]
		"again":
			did = s.p == TOLD and missing(s) != ""
			if did:
				_again(s)
		"next":
			did = s.p == TOLD
			if did and s.i >= GUESTS - 1:
				s.p = SITS
			elif did:
				s.i += 1
				_again(s)
				_set_cooks(s)
		_:
			did = false
	if did:
		s.v += 1
	return did


# --- From another phone ---------------------------------------------------------------------------------------------------


## The same as it came, if it makes sense from end to end, or nothing.
static func read(from: Variant) -> Dictionary:
	if not from is Dictionary:
		return {}
	var s := {}
	for key: String in ["n", "v", "i", "p", "stir", "laid", "by", "season"]:
		if not Friends.is_number(from.get(key)) or absf(float(from[key])) > 1e9:
			return {}
		s[key] = int(from[key])
	if s.i < 0 or s.i >= GUESTS or s.p < OPEN or s.p > SITS:
		return {}
	s.season = clampi(s.season, 0, 3)
	s.stir = clampi(s.stir, 0, STIRS)
	s.laid = clampi(s.laid, 0, LAYS)
	s.who = []
	for one: Variant in _list(from.get("who"), GUESTS):
		if not one is Array or one.size() != 2 or not one[0] is String or not data.people.has(one[0]) or not Friends.is_number(one[1]):
			return {}
		s.who.append([one[0], clampi(int(one[1]), 0, data.people[one[0]].wishes.size() - 1)])
	for key: String in ["lots", "cooks"]:
		s[key] = _list(from.get(key), MOST)
		if not s[key].all(func(l: Variant) -> bool: return Friends.is_number(l) and absf(float(l)) < 1e9):
			return {}
		s[key] = s[key].map(func(l: Variant) -> int: return int(l))
	for key: String in ["up", "pot"]:
		s[key] = _list(from.get(key), 2)
		if s[key].size() != 2 or not s[key].all(func(x: Variant) -> bool: return x is String and (x == "" or data.tastes.has(x))):
			return {}
	if s.who.size() != GUESTS or s.lots.is_empty() or s.cooks.size() != 2 or s.p >= READY and "" in s.pot and s.p < SITS:
		return {}
	s.ate = _list(from.get("ate"), 12).filter(func(a: Variant) -> bool: return a is Array and a.size() == 3 and a[0] is String and data.people.has(a[0]) and a[1] is String and Kitchen.dishes().has(a[1]) and a[2] is bool)
	var look := _list(from.get("look"), 3)
	if look.size() != 3 or not look.all(Friends.is_number):
		return {}
	s.look = [clampi(int(look[0]), -1, data.names.size() - 1), clampi(int(look[1]), 0, data.cloths.size() - 1), clampi(int(look[2]), 0, PLATES)]
	return s


static func _list(from: Variant, most: int) -> Array:
	return from.slice(0, most) if from is Array else []


# --- What is kept -----------------------------------------------------------------------------------------------------------


## Somebody has eaten. Whoever cooked, everybody in here has the recipe. Returns the dish if it is new to them, or "".
static func learn(sim: Sim, s: Dictionary, now: float) -> String:
	var last: Array = s.ate[-1] if not s.ate.is_empty() else []
	if last.is_empty():
		return ""
	var k := _kept(sim)
	if last[2]:
		if not k.get("likes") is Dictionary:
			k.likes = {}
		var had := likes(sim, last[0])
		if last[1] not in had:
			k.likes[last[0]] = had + [last[1]]
	sim.dirty = true
	var knows: Dictionary = sim.state.kitchen.recipes_utc
	if knows.has(last[1]) or last[1] == "pot_luck":
		return ""
	knows[last[1]] = now
	return last[1]


## All three have been looked after.
static func done(sim: Sim, s: Dictionary) -> void:
	var k := _kept(sim)
	k.n = mini(evenings(sim) + 1, 9999)
	if not k.get("last") is Dictionary:
		k.last = {}
	for one: Array in s.who:
		k.last[one[0]] = one[1]
	sim.dirty = true
