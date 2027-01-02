class_name ShellSowing
extends RefCounted
## A very old game for two. Take all the shells out of one hollow on your side and drop them one by one into the next ones,
## round to the right, your own bowl among them. End in your bowl and it is your turn again. End in an empty hollow of your own,
## and what lies across from it is yours. When one side is empty, the rest go to whoever they lie before.
## For what the functions are see core/table_games.gd.
##
## p: the twelve hollows, the six of place 0 first, each side from its own left to its right. b: the two bowls. A move is {p: 0 to 5}.

const SIDE := 6
const EACH := 4
const ALL := SIDE * 2 * EACH


static func start(s: Dictionary, _sim: Sim, _rng: RandomNumberGenerator) -> void:
	s.p = []
	s.p.resize(SIDE * 2)
	s.p.fill(EACH)
	s.b = [0, 0]


## Whoever comes later looks on.
static func add(_s: Dictionary, _chair: int, _rng: RandomNumberGenerator) -> bool:
	return false


static func moves(s: Dictionary, place: int) -> Array:
	return range(SIDE).filter(func(i: int) -> bool: return s.p[place * SIDE + i] > 0).map(func(i: int) -> Dictionary: return {"p": i})


## Where each shell goes: 0 to 11 is a hollow, 12 and 13 are the bowls. Nobody puts one into the bowl of the other.
static func path(s: Dictionary, place: int, which: int) -> Array:
	var out := []
	var at := place * SIDE + which
	for i in int(s.p[at]):
		if at == ALL:  # In my bowl.
			at = (1 - place) * SIDE
		elif at == place * SIDE + SIDE - 1:
			at = ALL
		else:
			at = (at + 1) % (SIDE * 2)
		out.append(at)
	return out.map(func(a: int) -> int: return SIDE * 2 + place if a == ALL else a)


static func play(s: Dictionary, place: int, move: Dictionary, _rng: RandomNumberGenerator) -> bool:
	var which: int = move.get("p", -1)
	if place > 1 or which < 0 or which >= SIDE or int(s.p[place * SIDE + which]) == 0:
		return false
	var way := path(s, place, which)
	s.p[place * SIDE + which] = 0
	for at: int in way:
		if at >= SIDE * 2:
			s.b[place] += 1
		else:
			s.p[at] += 1
	var end: int = way[-1]
	var again := end >= SIDE * 2
	var took := 0
	if not again and end / SIDE == place and s.p[end] == 1 and s.p[SIDE * 2 - 1 - end] > 0:
		took = s.p[SIDE * 2 - 1 - end] + 1
		s.b[place] += took
		s.p[SIDE * 2 - 1 - end] = 0
		s.p[end] = 0
	s.last = {"p": place, "k": "sow", "from": which, "took": took, "again": int(again)}
	s.t = place if again else 1 - place
	if [0, 1].any(func(side: int) -> bool: return _on(s, side) == 0):
		for side in 2:
			s.b[side] += _on(s, side)
		s.p.fill(0)
		s.last.again = 0
	return true


static func _on(s: Dictionary, side: int) -> int:
	return s.p.slice(side * SIDE, side * SIDE + SIDE).reduce(func(sum: int, n: int) -> int: return sum + n, 0)


static func is_over(s: Dictionary) -> bool:
	return s.p.all(func(n: int) -> bool: return n == 0)


## Somebody from the island sees what one move brings, and now and then just likes a hollow.
static func think(s: Dictionary, place: int, rng: RandomNumberGenerator) -> Dictionary:
	var best := {}
	var most := -INF
	for m: Dictionary in moves(s, place):
		var then := s.duplicate(true)
		play(then, place, m, rng)
		var n: float = then.b[place] - s.b[place] + 1.5 * int(then.last.again) + rng.randf() * 3.0
		if n > most:
			most = n
			best = m
	return best


static func is_sane(s: Dictionary) -> bool:
	if not TableGames.are_in(s.get("p"), SIDE * 2, 0, ALL) or not TableGames.are_in(s.get("b"), 2, 0, ALL) or s.at.size() != 2:
		return false
	return (s.p + s.b).reduce(func(sum: int, n: int) -> int: return sum + n, 0) == ALL
