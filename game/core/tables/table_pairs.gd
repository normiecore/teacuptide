class_name TablePairs
extends RefCounted
## Cards that lie face down, and two of each animal among them. Turn over two. If they are the same, they are yours, and you
## turn over two more. If not, they stay up until whoever is next touches a card, so nobody has to be quick to look.
## For what the functions are see core/table_games.gd.
##
## c: the animal on each card, as a number in a. a: the animals. w: the place that has each card, or -1 while it lies there.
## u: the cards that are face up. m: the last ones somebody has seen, which is all that anybody from the island remembers.
## A move is {c: the card}.

const KINDS := 8
const REMEMBERS := 5


static func start(s: Dictionary, sim: Sim, rng: RandomNumberGenerator) -> void:
	var usual: Array = TableGames.data.pairs.animals
	var met: Array = TableGames.shuffled(Wildlife.met(sim).filter(func(id: String) -> bool: return not Fishing.is_fish(id) and Animal.exists(id)), rng)
	for id: String in usual:
		if met.size() < KINDS and id not in met:
			met.append(id)
	s.a = met.slice(0, KINDS)
	s.c = TableGames.shuffled(range(KINDS * 2).map(func(i: int) -> int: return i / 2), rng)
	s.w = []
	s.w.resize(KINDS * 2)
	s.w.fill(-1)
	s.u = []
	s.m = []


static func add(s: Dictionary, chair: int, _rng: RandomNumberGenerator) -> bool:
	s.at.append(chair)
	return true


static func moves(s: Dictionary, _place: int) -> Array:
	return range(s.c.size()).filter(func(i: int) -> bool: return s.w[i] < 0 and (s.u.size() == 2 or i not in s.u)).map(func(i: int) -> Dictionary: return {"c": i})


static func play(s: Dictionary, place: int, move: Dictionary, _rng: RandomNumberGenerator) -> bool:
	var c: int = move.get("c", -1)
	if c < 0 or c >= s.c.size() or s.w[c] >= 0 or s.u.size() == 1 and c in s.u:
		return false
	if s.u.size() == 2:
		s.u = []
	s.u.append(c)
	s.m.erase(c)
	s.m.append(c)
	s.m = s.m.slice(-REMEMBERS)
	s.last = {"p": place, "k": "turn", "c": c}
	s.t = place
	if s.u.size() == 2:
		if s.c[s.u[0]] == s.c[s.u[1]]:
			s.last = {"p": place, "k": "pair", "c": c, "b": s.u[0]}
			for i: int in s.u:
				s.w[i] = place
				s.m.erase(i)
			s.u = []
		else:
			s.last.k = "no"
			s.t = (place + 1) % int(s.at.size())
	return true


static func is_over(s: Dictionary) -> bool:
	return s.w.all(func(w: int) -> bool: return w >= 0)


static func think(s: Dictionary, place: int, rng: RandomNumberGenerator) -> Dictionary:
	var could := moves(s, place)
	var up: Array = s.u if s.u.size() == 1 else []
	if rng.randf() < 0.55:  # And sometimes it has slipped their mind.
		for i: int in s.m:
			if i in up or s.w[i] >= 0:
				continue
			if not up.is_empty() and s.c[i] == s.c[up[0]] or up.is_empty() and s.m.any(func(j: int) -> bool: return j != i and s.c[j] == s.c[i]):
				return {"c": i}
	var new := could.filter(func(m: Dictionary) -> bool: return m.c not in s.m)
	return (new if not new.is_empty() else could)[rng.randi() % (new if not new.is_empty() else could).size()]


static func is_sane(s: Dictionary) -> bool:
	var all := KINDS * 2
	if not (s.get("a") is Array and s.a.size() == KINDS and s.a.all(func(id: Variant) -> bool: return id is String and Wildlife.all().has(id) and Animal.exists(id))):
		return false
	if not TableGames.are_in(s.get("c"), all, 0, KINDS - 1) or not range(KINDS).all(func(k: int) -> bool: return s.c.count(k) == 2):
		return false
	if not TableGames.are_in(s.get("w"), all, -1, s.at.size() - 1) or not TableGames.are_in(s.get("u"), -1, 0, all - 1, 2) or not TableGames.are_in(s.get("m"), -1, 0, all - 1, REMEMBERS):
		return false
	return s.u.all(func(i: int) -> bool: return s.w[i] < 0 and s.u.count(i) == 1) and range(KINDS).all(func(k: int) -> bool: return _holders(s, k).size() == 1)


static func _holders(s: Dictionary, kind: int) -> Array:
	var out := []
	for i in s.c.size():
		if s.c[i] == kind and s.w[i] not in out:
			out.append(s.w[i])
	return out
