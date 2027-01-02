class_name TableFish
extends RefCounted
## Go Fish, with fish of this island. Ask somebody for a kind you have one of. If they have any, they hand them all over and you
## ask again. If not, you fish one card out of the pool, and it is your turn again only if it is the one you asked for. Four of a kind go on
## the table before you. It is over when all of them lie there.
## For what the functions are see core/table_games.gd.
##
## f: the kinds of fish. h: what each place has, as numbers in f. d: the pool. k: the kinds each has all four of.
## A move is {k: the kind, w: the place that is asked}.

const KINDS := 9
const EACH := 4
const HAND := 5


static func start(s: Dictionary, sim: Sim, rng: RandomNumberGenerator) -> void:
	var usual: Array = TableGames.data.fish.fish
	var caught: Array = TableGames.shuffled(Wildlife.met(sim).filter(func(id: String) -> bool: return Fishing.is_fish(id)), rng)
	for id: String in usual:
		if caught.size() < KINDS and id not in caught:
			caught.append(id)
	s.f = caught.slice(0, KINDS)
	s.d = TableGames.shuffled(range(KINDS * EACH).map(func(i: int) -> int: return i / EACH), rng)
	s.k = s.at.map(func(_c: int) -> Array: return [])
	s.h = s.at.map(func(_c: int) -> Array: return [])
	for p in s.at.size():
		_take(s, p, HAND)


static func add(s: Dictionary, chair: int, _rng: RandomNumberGenerator) -> bool:
	if s.d.size() < HAND:
		return false
	s.at.append(chair)
	s.h.append([])
	s.k.append([])
	_take(s, s.at.size() - 1, HAND)
	return true


static func _take(s: Dictionary, place: int, n: int) -> void:
	for i in mini(n, s.d.size()):
		s.h[place].append(s.d.pop_back())
	_lay_down(s, place)


## Four of a kind leave the hand. Returns the kind, or -1.
static func _lay_down(s: Dictionary, place: int) -> int:
	s.h[place].sort()
	var out := -1
	for k in KINDS:
		if s.h[place].count(k) == EACH:
			s.h[place] = s.h[place].filter(func(c: int) -> bool: return c != k)
			s.k[place].append(k)
			out = k
	return out


static func moves(s: Dictionary, place: int) -> Array:
	var out := []
	for k in KINDS:
		if k in s.h[place]:
			for w in s.at.size():
				if w != place:
					out.append({"k": k, "w": w})
	return out


static func play(s: Dictionary, place: int, move: Dictionary, _rng: RandomNumberGenerator) -> bool:
	var k: int = move.get("k", -1)
	var w: int = move.get("w", -1)
	if w < 0 or w >= s.at.size() or w == place or k not in s.h[place]:
		return false
	var n: int = s.h[w].count(k)
	s.last = {"p": place, "k": "got" if n > 0 else "fished", "f": k, "w": w, "n": n}
	var again := n > 0
	if n > 0:
		s.h[w] = s.h[w].filter(func(c: int) -> bool: return c != k)
		for i in n:
			s.h[place].append(k)
	elif not s.d.is_empty():
		var new: int = s.d.pop_back()
		s.h[place].append(new)
		again = new == k
		s.last.n = int(again)
	else:
		s.last.k = "none"
	s.last.set = _lay_down(s, place)
	for p in s.at.size():
		if s.h[p].is_empty():
			_take(s, p, HAND)
	s.t = place if again else (place + 1) % int(s.at.size())
	for i in s.at.size():
		if not s.h[s.t].is_empty():
			break
		s.t = (int(s.t) + 1) % int(s.at.size())
	return true


static func is_over(s: Dictionary) -> bool:
	return s.h.all(func(h: Array) -> bool: return h.is_empty())


## Anything they have, and what they have most of a little more often.
static func think(s: Dictionary, place: int, rng: RandomNumberGenerator) -> Dictionary:
	var k: int = s.h[place][rng.randi() % s.h[place].size()]
	var others := range(s.at.size()).filter(func(w: int) -> bool: return w != place)
	return {"k": k, "w": others[rng.randi() % others.size()]}


static func is_sane(s: Dictionary) -> bool:
	if not (s.get("f") is Array and s.f.size() == KINDS and s.f.all(func(id: Variant) -> bool: return id is String and Fishing.is_fish(id) and s.f.count(id) == 1)):
		return false
	var most := KINDS * EACH
	if not TableGames.are_in(s.get("d"), -1, 0, KINDS - 1, most):
		return false
	for part: String in ["h", "k"]:
		if not (s.get(part) is Array and s[part].size() == s.at.size() and s[part].all(func(h: Variant) -> bool: return TableGames.are_in(h, -1, 0, KINDS - 1, most))):
			return false
	var all: Array = s.d.duplicate()
	for p in s.at.size():
		all.append_array(s.h[p])
		for k: int in s.k[p]:
			all.append_array([k, k, k, k])
	return all.size() == most and range(KINDS).all(func(k: int) -> bool: return all.count(k) == EACH)
