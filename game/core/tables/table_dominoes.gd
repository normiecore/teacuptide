class_name TableDominoes
extends RefCounted
## Dominoes with shells for dots, as everybody knows them: lay one where its end is the same as an end of the line. Whoever has
## none that fits takes one from those that lie face down, and lays it if it fits. It is over when somebody has laid their last,
## or when nobody can lay one.
## For what the functions are see core/table_games.gd.
##
## A domino is one number, 10 * its smaller half + its larger one. h: what each place has. d: those that lie face down. l: the line,
## [[left half, right half]]. o: which of it was the first, so that the line stays where it lies. q: how many in a row couldn't.
## A move is {i: the domino, e: 0 for the left end and 1 for the right}, or {d: 1} to take one.

const MOST := 6
const HAND := 7
const HAND_OF_MANY := 5  ## For three or four.
const LATE := 5


static func all() -> Array:
	var out := []
	for a in MOST + 1:
		for b in range(a, MOST + 1):
			out.append(a * 10 + b)
	return out


static func start(s: Dictionary, _sim: Sim, rng: RandomNumberGenerator) -> void:
	s.d = TableGames.shuffled(all(), rng)
	var each := HAND if s.at.size() < 3 else HAND_OF_MANY
	s.h = s.at.map(func(_c: int) -> Array: return _take(s, each))
	s.l = []
	s.o = 0
	s.q = 0


static func _take(s: Dictionary, n: int) -> Array:
	var out: Array = s.d.slice(0, n)
	s.d = s.d.slice(n)
	return out


static func add(s: Dictionary, chair: int, _rng: RandomNumberGenerator) -> bool:
	if s.d.size() < LATE:
		return false
	s.at.append(chair)
	s.h.append(_take(s, LATE))
	return true


static func ends(s: Dictionary) -> Array:
	return [] if s.l.is_empty() else [s.l[0][0], s.l[-1][1]]


## The ends it can be laid at.
static func fits(s: Dictionary, domino: int) -> Array:
	if s.l.is_empty():
		return [1]
	var e := ends(s)
	return [0, 1].filter(func(i: int) -> bool: return e[i] == domino / 10 or e[i] == domino % 10)


static func can_lay(s: Dictionary, place: int) -> bool:
	return s.h[place].any(func(i: int) -> bool: return not fits(s, i).is_empty())


static func moves(s: Dictionary, place: int) -> Array:
	var out := []
	for i: int in s.h[place]:
		for e: int in fits(s, i):
			out.append({"i": i, "e": e})
	return out if not out.is_empty() else [{"d": 1}]


static func play(s: Dictionary, place: int, move: Dictionary, _rng: RandomNumberGenerator) -> bool:
	if move.has("d"):
		if can_lay(s, place):
			return false
		if s.d.is_empty():
			s.last = {"p": place, "k": "none"}
			s.q += 1
			s.t = _next(s, place)
			return true
		var new: int = _take(s, 1)[0]
		s.h[place].append(new)
		var goes := not fits(s, new).is_empty()
		s.last = {"p": place, "k": "took", "i": new, "goes": int(goes)}
		s.q = 0
		s.t = place if goes else _next(s, place)
		return true
	var i: int = move.get("i", -1)
	var e: int = move.get("e", -1)
	if i not in s.h[place] or e not in fits(s, i):
		return false
	s.h[place].erase(i)
	if s.l.is_empty():
		s.l = [[i / 10, i % 10]]
	elif e == 1:
		var near: int = s.l[-1][1]
		s.l.append([near, i / 10 + i % 10 - near])
	else:
		var near: int = s.l[0][0]
		s.l.push_front([i / 10 + i % 10 - near, near])
		s.o += 1
	s.last = {"p": place, "k": "lay", "i": i, "e": e}
	s.q = 0
	s.t = _next(s, place)
	return true


static func _next(s: Dictionary, place: int) -> int:
	return (place + 1) % int(s.at.size())


static func is_over(s: Dictionary) -> bool:
	return s.h.any(func(h: Array) -> bool: return h.is_empty()) or s.d.is_empty() and not range(s.at.size()).any(func(p: int) -> bool: return can_lay(s, p))


## The one with the most on it first, mostly.
static func think(s: Dictionary, place: int, rng: RandomNumberGenerator) -> Dictionary:
	var could := moves(s, place)
	could.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.get("i", 0) / 10 + a.get("i", 0) % 10 > b.get("i", 0) / 10 + b.get("i", 0) % 10)
	return could[0] if rng.randf() < 0.7 else could[rng.randi() % could.size()]


static func is_sane(s: Dictionary) -> bool:
	if not (s.get("h") is Array and s.h.size() == s.at.size() and s.h.all(func(h: Variant) -> bool: return TableGames.are_in(h, -1, 0, 66, 28))):
		return false
	if not TableGames.are_in(s.get("d"), -1, 0, 66, 28) or not (s.get("l") is Array and s.l.size() <= 28 and s.l.all(func(l: Variant) -> bool: return TableGames.are_in(l, 2, 0, MOST))):
		return false
	if not TableGames.is_in(s.get("o"), 0, maxi(s.l.size() - 1, 0)) or not TableGames.is_in(s.get("q"), 0, 1000):
		return false
	for i in range(1, s.l.size()):
		if s.l[i][0] != s.l[i - 1][1]:
			return false
	var had: Array = s.d + s.l.map(func(l: Array) -> int: return mini(l[0], l[1]) * 10 + maxi(l[0], l[1]))
	for h: Array in s.h:
		had.append_array(h)
	had.sort()
	return had == all()
