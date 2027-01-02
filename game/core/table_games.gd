class_name TableGames
extends RefCounted
## Games for a table that people sit round: which there are, and what is kept of them. They are in data/table_games.json.
## Sitting down, turns, stopping to write, leaving and coming back are the same for all of them: play/table/table_play.gd.
##
## A new game is four things, and nothing else has to know of it:
##   1. A line in data/table_games.json, with its words.
##   2. Its rules, in core/tables, without a screen. Their name goes in RULES below. Everything is static:
##        start(s, sim, rng)            fills in a new game. s.at has the places, in the order of their turns
##        add(s, chair, rng)            somebody sits down while it goes on. Returns whether there was room for them
##        play(s, place, move, rng)     makes a move in s. Returns false, and leaves s as it was, when it isn't allowed
##        moves(s, place)               every move that is allowed
##        think(s, place, rng)          the one somebody from the island makes
##        is_over(s)
##        is_sane(s)                    whether all of it makes sense. It may come from another phone or a damaged home
##   3. What it looks like and how it is touched, in play/table, a TableLook. Its name goes in TablePlay.LOOKS.
##   4. Its name in game/opening.gd, with both files.
##
## A game is one plain Dictionary, and all of it goes to the others with every move, so whoever comes late or has lost the
## line has it whole. Every game has: g, which one; n, which goes up with each move; r, a lot, for two that were begun at the
## same moment; at, the chair of each place, or ISLANDER; t, the place whose turn it is; and last, what the last move did.
## The player who moves throws the dice for everybody, so nothing has to come out the same on two phones.
## Everybody's hand is in it. There is nothing to win, so nobody is kept from looking.
##
## Kept in Calm.part(sim, "table"): `by`, games put by: [{with, who, me, s, utc}], the newest last. `with` is the friends it was
## played with, sorted, and who the one in each place, "me" among them. `isles`, [{isle, with, utc}]: see IslandTiles.as_kept.
## `n`, {game: how often one was finished}.

const ISLANDER := 9  ## Instead of a chair: somebody from the island, or whoever works there.
const CHAIRS := 4
const MOST_BY := 10
const MOST_ISLES := 24
const MOST_MOVES := 1000000
const LONGEST := 3000  ## Letters one game may have.
const ISLE := "tile_island"  ## The thing at home that shows a finished island.

const RULES := {"tiles": preload("res://core/tables/island_tiles.gd"), "sowing": preload("res://core/tables/shell_sowing.gd"),
	"pairs": preload("res://core/tables/table_pairs.gd"), "dominoes": preload("res://core/tables/table_dominoes.gd"), "fish": preload("res://core/tables/table_fish.gd")}

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/table_games.json"))


static func about(id: String) -> Dictionary:
	for one: Dictionary in data.games:
		if one.id == id:
			return one
	return {}


## Those this home has found.
static func open_ones(sim: Sim) -> Array:
	return data.games.filter(func(one: Dictionary) -> bool: return RULES.has(one.id) and is_open(sim, one)).map(func(one: Dictionary) -> String: return one.id)


## `after` is as in core/deeds.gd, and {"outing": ID} besides.
static func is_open(sim: Sim, one: Dictionary) -> bool:
	return one.get("after", []).all(func(want: Dictionary) -> bool: return _holds(sim, want))


static func _holds(sim: Sim, want: Dictionary) -> bool:
	if want.has("any"):
		return want.any.any(func(w: Dictionary) -> bool: return _holds(sim, w))
	return Outings.times(sim, want.outing) > 0 if want.has("outing") else Deeds.holds(sim, want)


# --- One game -------------------------------------------------------------------------------------------------------------


static func begin(id: String, at: Array, sim: Sim, n: int, rng: RandomNumberGenerator) -> Dictionary:
	var s := {"g": id, "n": n, "r": rng.randi() % 1000000, "at": at.duplicate(), "t": 0, "last": {}}
	RULES[id].start(s, sim, rng)
	return s


static func place_of(s: Dictionary, chair: int) -> int:
	for i in s.get("at", []).size():
		if int(s.at[i]) == chair:
			return i
	return -1


## Whoever is next among those who are there. Nobody waits for somebody who has gone, or who has nothing
## left in their hand (h). -1 when none of them is there.
static func whose(s: Dictionary, here: Array) -> int:
	for i in s.at.size():
		var place: int = (int(s.t) + i) % int(s.at.size())
		if int(s.at[place]) in here and not (s.has("h") and s.h[place].is_empty()):
			return place
	return -1


static func play(s: Dictionary, place: int, move: Dictionary, rng: RandomNumberGenerator) -> bool:
	if place < 0 or place >= s.at.size() or is_over(s) or not RULES[s.g].play(s, place, move, rng):
		return false
	s.n = int(s.n) + 1
	return true


static func is_over(s: Dictionary) -> bool:
	return RULES[s.g].is_over(s)


## Somebody has sat down. They take the place of whoever from the island was playing, or the next free one.
static func sit_in(s: Dictionary, chair: int, rng: RandomNumberGenerator) -> bool:
	if place_of(s, chair) >= 0 or is_over(s):
		return false
	var islander := place_of(s, ISLANDER)
	if islander >= 0:
		s.at[islander] = chair
	elif s.at.size() >= int(about(s.g).most) or not RULES[s.g].add(s, chair, rng):
		return false
	s.n = int(s.n) + 1
	return true


## The same whole numbers everywhere: a game that was saved or sent comes back with floats.
static func tidy(value: Variant) -> Variant:
	if value is float:
		return int(value) if is_finite(value) and absf(value) < 1e9 else -99
	if value is Array:
		return value.map(tidy)
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[str(key)] = tidy(value[key])
		return out
	return value


## A game from another phone or out of a home, made whole, or {}.
static func checked(value: Variant) -> Dictionary:
	if not value is Dictionary or not Friends.is_shallow(value, 5) or not value.get("g") is String or not RULES.has(value.g) or JSON.stringify(value).length() > LONGEST:
		return {}
	var s: Dictionary = tidy(value)
	if not (is_in(s.get("n"), 0, MOST_MOVES) and is_in(s.get("r"), 0, 1000000) and s.get("last") is Dictionary):
		return {}
	var at: Variant = s.get("at")
	if not at is Array or at.is_empty() or at.size() > CHAIRS or not at.all(func(c: Variant) -> bool: return is_in(c, 0, CHAIRS - 1) or is_in(c, ISLANDER, ISLANDER)):
		return {}
	if at.any(func(c: int) -> bool: return at.count(c) > 1) or not is_in(s.get("t"), 0, at.size() - 1):
		return {}
	return s if RULES[s.g].is_sane(s) else {}


static func is_in(value: Variant, least: int, most: int) -> bool:
	return value is int and value >= least and value <= most


## A list of so many of these numbers. -1 for `size` is any length up to `up_to`.
static func are_in(value: Variant, size: int, least: int, most: int, up_to := 64) -> bool:
	return value is Array and (value.size() == size if size >= 0 else value.size() <= up_to) and value.all(func(v: Variant) -> bool: return is_in(v, least, most))


static func shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var was: Variant = out[i]
		out[i] = out[j]
		out[j] = was
	return out


# --- What is kept ---------------------------------------------------------------------------------------------------------


static func _kept(sim: Sim) -> Dictionary:
	return Calm.part(sim, "table")


static func _list(sim: Sim, name: String) -> Array:
	var k := _kept(sim)
	if not k.get(name) is Array:
		k[name] = []
	return k[name]


## Puts a game by as it lies, for the next time these people sit down. `who` has who sits in each place.
static func put_by(sim: Sim, s: Dictionary, who: Array, now: float) -> void:
	var with := _friends(who)
	forget(sim, s.g, with)
	if is_over(s):
		return
	var by := _list(sim, "by")
	by.append({"with": with, "who": who, "s": s.duplicate(true), "utc": now})
	while by.size() > MOST_BY:
		by.pop_front()
	sim.dirty = true


static func _friends(who: Array) -> Array:
	var out := who.filter(func(w: String) -> bool: return w not in ["me", ""])
	out.sort()
	return out


static func forget(sim: Sim, id: String, with: Array) -> void:
	var by := _list(sim, "by")
	for i in range(by.size() - 1, -1, -1):
		if by[i].s.g == id and by[i].with == with:
			by.remove_at(i)
			sim.dirty = true


## The game these people left off, or {}. `with` is the friends at the table, sorted.
static func put_by_with(sim: Sim, id: String, with: Array) -> Dictionary:
	for b: Dictionary in _list(sim, "by"):
		if b.s.g == id and b.with == with:
			return b
	return {}


## That game, with everybody in the chair they have today: `chairs` is {who: chair}, and whoever is from the island is "".
static func taken_up(by: Dictionary, chairs: Dictionary, n: int, lot: int) -> Dictionary:
	var s: Dictionary = by.s.duplicate(true)
	s.at = by.who.map(func(w: String) -> int: return int(chairs.get(w, ISLANDER)))
	s.n = n
	s.r = lot
	s.last = {}
	return checked(s)


## One is finished. `names` are the others, as they are called here. Returns whether it is the first of its kind.
static func finished(sim: Sim, s: Dictionary, who: Array, now: float, names: Array = []) -> bool:
	var with := _friends(who)
	forget(sim, s.g, with)
	var k := _kept(sim)
	if not k.get("n") is Dictionary:
		k.n = {}
	var was: Variant = k.n.get(s.g)
	k.n[s.g] = mini((int(was) if Friends.is_number(was) else 0) + 1, 9999)
	if s.g == "tiles":
		keep_isle(sim, IslandTiles.as_kept(s), names, now)
	sim.dirty = true
	return int(k.n[s.g]) == 1


static func isles(sim: Sim) -> Array:
	return _list(sim, "isles")


static func keep_isle(sim: Sim, isle: String, names: Array, now: float) -> void:
	var all := isles(sim)
	all.append({"isle": isle, "with": names.slice(0, 3), "utc": now})
	while all.size() > MOST_ISLES:
		all.pop_front()
	if all.size() == 1:
		sim.state.bag.stored_items.append({"id": ISLE, "from_place": null, "skin": null, "look": {"isle": isle}})
	sim.dirty = true


## The island a thing at home shows, or "".
static func isle_of(thing: Dictionary) -> String:
	var look: Variant = thing.get("look")
	return look.isle if look is Dictionary and IslandTiles.is_kept(look.get("isle")) else ""


## The one after it, for whoever turns to the next. The newest comes first.
static func next_isle(sim: Sim, isle: String) -> Dictionary:
	var all := isles(sim)
	if all.is_empty():
		return {}
	var i := all.find_custom(func(k: Dictionary) -> bool: return k.isle == isle)
	return all[posmod(i - 1, all.size())] if i >= 0 else all[-1]


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var quiet: Variant = state.get("quiet")
	var k: Variant = quiet.get("table") if quiet is Dictionary else null
	if not k is Dictionary:
		return
	_only(k, "by", said, func(b: Variant) -> bool:
		return b is Dictionary and _are_names(b.get("with")) and _are_names(b.get("who")) and Mend.is_number(b.get("utc")) and (not _is_known(b.get("s")) or checked(b.s).get("at", []).size() == b.who.size()))
	_only(k, "isles", said, func(i: Variant) -> bool: return i is Dictionary and IslandTiles.is_kept(i.get("isle")) and _are_names(i.get("with")) and Mend.is_number(i.get("utc")))
	if k.has("n") and not k.n is Dictionary:
		said.append("quiet.table.n")
		k.erase("n")


## Whether this build knows the game. One that it doesn't comes from a newer build and stays as it is.
static func _is_known(s: Variant) -> bool:
	return not (s is Dictionary and s.get("g") is String and not RULES.has(s.g))


static func _are_names(value: Variant) -> bool:
	return value is Array and value.size() <= CHAIRS and value.all(func(w: Variant) -> bool: return w is String and w.length() < 80)


static func _only(k: Dictionary, name: String, said: PackedStringArray, is_good: Callable) -> void:
	if not k.has(name):
		return
	var good: Array = k[name].filter(is_good) if k[name] is Array else []
	if not k[name] is Array or good.size() != k[name].size():
		said.append("quiet.table." + name)
		k[name] = good
