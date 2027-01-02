class_name IslandTiles
extends RefCounted
## A small island that is laid together out of six-sided tiles. Water goes to water, wood to wood and sand to sand. Three tiles
## lie out for everybody, and each of them always fits somewhere, so it can't get stuck. It is whole when all nineteen lie. A
## water, a wood or a sand that is closed all round gets an animal of its own. Nobody wins: it is one island.
## For what the functions are see core/table_games.gd.
##
## l: each cell, "" or its tile. A tile is six letters for its sides, w, g or s, and ":fire" after them if something stands on it.
## o: the three that lie out. a: {kind: the animals that can come}. z: [[cell, animal]], those that have. x: what may still stand
## on a tile. A move is {t: which of the three, c: the cell, r: how often it is turned}.

const SIDES := [[0, 1], [-1, 1], [-1, 0], [0, -1], [1, -1], [1, 0]]  ## The neighbour over each side, as q and r.
const KINDS := ["w", "g", "s"]
const OUT := 3
const LEAST := 3  ## Tiles before something closed is large enough to live in.
const MIDDLE := 9  ## The cell in the middle.

static var cells: Array = _cells()
static var _over: Array = _neighbours()  ## For each cell, the cell over each of its sides, or -1 past the edge.


static func _cells() -> Array:
	var out := []
	for r in range(-2, 3):
		for q in range(-2, 3):
			if absi(q + r) <= 2:
				out.append(Vector2i(q, r))
	return out


static func _neighbours() -> Array:
	return _cells().map(func(c: Vector2i) -> Array: return SIDES.map(func(d: Array) -> int: return _cells().find(c + Vector2i(d[0], d[1]))))


static func start(s: Dictionary, sim: Sim, rng: RandomNumberGenerator) -> void:
	s.l = []
	s.l.resize(cells.size())
	s.l.fill("")
	s.a = {}
	for kind: String in KINDS:
		var all: Array = TableGames.data.tiles.animals[kind]
		s.a[kind] = TableGames.shuffled(all.filter(func(id: String) -> bool: return Wildlife.has_met(sim, id)), rng).slice(0, 6)
		if s.a[kind].is_empty():
			s.a[kind] = [all[0]]  # One that everybody has seen about.
	s.x = TableGames.shuffled(specials(sim), rng).slice(0, 5)
	s.z = []
	s.o = []
	s.l[MIDDLE] = ["gggssg", "gggsww", "wwwsgg"][rng.randi() % 3]
	_lay_out(s, rng)


## What can stand on a tile in this home: where somebody has been, and what they have done there with friends or alone.
static func specials(sim: Sim) -> Array:
	return TableGames.data.tiles.specials.filter(func(x: Dictionary) -> bool: return TableGames.is_open(sim, x)).map(func(x: Dictionary) -> String: return x.id)


static func special(id: String) -> Dictionary:
	for x: Dictionary in TableGames.data.tiles.specials:
		if x.id == id:
			return x
	return {}


static func add(s: Dictionary, chair: int, _rng: RandomNumberGenerator) -> bool:
	s.at.append(chair)
	return true


# --- Tiles ------------------------------------------------------------------------------------------------------------------


static func sides(tile: String) -> String:
	return tile.left(6)


static func on_it(tile: String) -> String:
	return tile.substr(7)


static func turned(tile: String, times: int) -> String:
	var out := ""
	for i in 6:
		out += tile[posmod(i - times, 6)]
	return out + tile.substr(6)


## What most of it is. That joins up through its middle, and everything else only along its sides.
static func middle(tile: String) -> String:
	var best := ""
	var most := 0
	for kind: String in KINDS:
		var n := sides(tile).count(kind)
		if n > most:
			most = n
			best = kind
	return best


static func fits(l: Array, cell: int, tile: String) -> bool:
	if l[cell] != "":
		return false
	var touches := false
	for i in 6:
		var over: int = _over[cell][i]
		if over >= 0 and l[over] != "":
			touches = true
			if l[over][(i + 3) % 6] != tile[i]:
				return false
	return touches


## Every way it can be laid: [[cell, turns]]. The same look is there once.
static func ways(l: Array, tile: String) -> Array:
	var out := []
	for cell in cells.size():
		if l[cell] == "":
			out.append_array(ways_at(l, tile, cell).map(func(r: int) -> Array: return [cell, r]))
	return out


static func ways_at(l: Array, tile: String, cell: int) -> Array:
	var out := []
	var had := []
	for r in 6:
		var so := turned(tile, r)
		if so not in had and fits(l, cell, so):
			had.append(so)
			out.append(r)
	return out


## Fills up what lies out. Each new one is made for an open cell, so that it fits there at least, and whatever doesn't fit any
## more is changed for one that does.
static func _lay_out(s: Dictionary, rng: RandomNumberGenerator) -> void:
	var open := range(cells.size()).filter(func(c: int) -> bool: return s.l[c] == "" and _over[c].any(func(o: int) -> bool: return o >= 0 and s.l[o] != ""))
	var free := TableGames.shuffled(open, rng)
	while s.o.size() < mini(OUT, s.l.count("")):
		s.o.append("")
	while s.o.size() > s.l.count(""):
		s.o.pop_back()
	for i in s.o.size():
		if s.o[i] != "" and not ways(s.l, s.o[i]).is_empty():
			continue
		if s.o[i] != "" and on_it(s.o[i]) != "":
			s.x.append(on_it(s.o[i]))
		var cell: int = free[i % free.size()]
		s.o[i] = _made_for(s, cell, rng)


static func _made_for(s: Dictionary, cell: int, rng: RandomNumberGenerator) -> String:
	var out := []
	for i in 6:
		var over: int = _over[cell][i]
		out.append(s.l[over][(i + 3) % 6] if over >= 0 and s.l[over] != "" else "")
	while "" in out:
		for i in 6:
			if out[i] == "":
				var beside: String = out[posmod(i + (1 if rng.randf() < 0.5 else -1), 6)]
				if beside != "":
					out[i] = beside if rng.randf() < 0.62 else ["g", "g", "s", "w", "w"][rng.randi() % 5]
	var tile := "".join(out)
	for x: String in s.x:
		if special(x).get("on", "") == middle(tile) and rng.randf() < 0.45:
			s.x.erase(x)
			tile += ":" + x
			break
	return turned(tile, rng.randi() % 6)


# --- Playing ----------------------------------------------------------------------------------------------------------------


static func moves(s: Dictionary, _place: int) -> Array:
	var out := []
	for t in s.o.size():
		for w: Array in ways(s.l, s.o[t]):
			out.append({"t": t, "c": w[0], "r": w[1]})
	return out


static func play(s: Dictionary, place: int, move: Dictionary, rng: RandomNumberGenerator) -> bool:
	var t: int = move.get("t", -1)
	var c: int = move.get("c", -1)
	if t < 0 or t >= s.o.size() or c < 0 or c >= s.l.size():
		return false
	var tile := turned(s.o[t], int(move.get("r", 0)))
	if not fits(s.l, c, tile):
		return false
	s.l[c] = tile
	s.o[t] = ""
	if s.l.count("") < s.o.size():
		s.o.remove_at(t)
	var new := _who_comes(s, c, rng)
	s.z.append_array(new)
	s.last = {"p": place, "k": "lay", "t": t, "c": c, "new": new.size()}
	s.t = (place + 1) % int(s.at.size())
	if not is_over(s):
		_lay_out(s, rng)
	return true


static func _who_comes(s: Dictionary, by: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	for r: Dictionary in closed(s.l):
		if by not in r.cells or s.z.any(func(z: Array) -> bool: return z[0] in r.cells and kind_of(z[1]) == r.kind):
			continue
		var could: Array = s.a[r.kind].filter(func(id: String) -> bool: return not (s.z + out).any(func(z: Array) -> bool: return z[1] == id))
		if could.is_empty():
			could = s.a[r.kind]
		out.append([_best_cell(s.l, r), could[rng.randi() % could.size()]])
	return out


static func kind_of(animal: String) -> String:
	for kind: String in KINDS:
		if animal in TableGames.data.tiles.animals[kind]:
			return kind
	return ""


## The tile with the most of it, and nothing else standing on it.
static func _best_cell(l: Array, r: Dictionary) -> int:
	var best: int = r.cells[0]
	var most := -1
	for c: int in r.cells:
		var n := sides(l[c]).count(r.kind) * 2 - int(on_it(l[c]) != "") * 5
		if n > most:
			most = n
			best = c
	return best


## Every water, wood and sand that nothing can be added to any more: [{kind, cells}]. Past the last cells there is nothing.
static func closed(l: Array) -> Array:
	var group := {}  # Cell * 6 + side, to the first of those it is joined with.
	var top := func(i: int) -> int:
		while group[i] != i:
			i = group[i]
		return i
	for c in l.size():
		if l[c] == "":
			continue
		var mid := middle(l[c])
		var first := -1
		for i in 6:
			group[c * 6 + i] = c * 6 + i
		for i in 6:
			if l[c][i] == mid:
				if first >= 0:
					group[top.call(c * 6 + i)] = top.call(first)
				first = c * 6 + i
			elif l[c][i] == l[c][(i + 1) % 6]:
				group[top.call(c * 6 + i)] = top.call(c * 6 + (i + 1) % 6)
	for c in l.size():
		for i in 3:
			var over: int = _over[c][i]
			if l[c] != "" and over >= 0 and l[over] != "":
				group[top.call(c * 6 + i)] = top.call(over * 6 + i + 3)
	var found := {}
	for side: int in group:
		var c := side / 6
		var r: Dictionary = found.get_or_add(top.call(side), {"kind": l[c][side % 6], "cells": [], "open": false})
		if c not in r.cells:
			r.cells.append(c)
		var over: int = _over[c][side % 6]
		r.open = r.open or over >= 0 and l[over] == ""
	return found.values().filter(func(r: Dictionary) -> bool: return not r.open and r.cells.size() >= LEAST)


## Somebody from the island likes to close things, and otherwise lays where it touches most.
static func think(s: Dictionary, place: int, rng: RandomNumberGenerator) -> Dictionary:
	var best := {}
	var most := -INF
	for m: Dictionary in moves(s, place):
		var l: Array = s.l.duplicate()
		l[m.c] = turned(s.o[m.t], m.r)
		var n := rng.randf() * 1.5 + 3.0 * (closed(l).size() - closed(s.l).size())
		for o: int in _over[m.c]:
			n += float(o >= 0 and l[o] != "")
		if n > most:
			most = n
			best = m
	return best


static func is_over(s: Dictionary) -> bool:
	return "" not in s.l


# --- From elsewhere -----------------------------------------------------------------------------------------------------------


static func is_tile(tile: Variant) -> bool:
	if not tile is String or tile.length() < 6 or tile.length() > 30:
		return false
	for i in 6:
		if tile[i] not in KINDS:
			return false
	return tile.length() == 6 or tile[6] == ":" and not special(on_it(tile)).is_empty()


static func is_sane(s: Dictionary) -> bool:
	if not (s.get("l") is Array and s.l.size() == cells.size() and s.l.all(func(t: Variant) -> bool: return t is String and t == "" or is_tile(t))):
		return false
	if not (s.get("o") is Array and s.o.size() == mini(OUT, s.l.count("")) and s.o.all(is_tile)):
		return false
	if s.l[MIDDLE] == "" or not (s.get("x") is Array and s.x.size() <= 12 and s.x.all(func(x: Variant) -> bool: return x is String and not special(x).is_empty())):
		return false
	if not s.get("a") is Dictionary or not KINDS.all(func(k: String) -> bool: return s.a.get(k) is Array and not s.a[k].is_empty() and s.a[k].size() <= 12 and s.a[k].all(func(id: Variant) -> bool: return id is String and kind_of(id) == k)):
		return false
	if not _are_animals(s.get("z")):
		return false
	return s.o.all(func(t: String) -> bool: return not ways(s.l, t).is_empty())


static func _are_animals(z: Variant) -> bool:
	return z is Array and z.size() <= cells.size() and z.all(func(one: Variant) -> bool:
		return one is Array and one.size() == 2 and TableGames.is_in(one[0], 0, cells.size() - 1) and one[1] is String and kind_of(one[1]) != "")


# --- What is kept of one --------------------------------------------------------------------------------------------------------


## A finished one as a few letters: its tiles in order, and then who lives there.
static func as_kept(s: Dictionary) -> String:
	return ",".join(s.l) + ";" + ",".join(s.z.map(func(z: Array) -> String: return "%d %s" % [z[0], z[1]]))


## {l, z} of one that was kept, or {}.
static func unfolded(isle: Variant) -> Dictionary:
	if not isle is String or isle.length() > 900 or isle.count(";") != 1:
		return {}
	var l := Array(isle.get_slice(";", 0).split(","))
	var z := Array(isle.get_slice(";", 1).split(",", false)).map(func(one: String) -> Array: return [int(one.get_slice(" ", 0)), one.get_slice(" ", 1)])
	return {"l": l, "z": z} if l.size() == cells.size() and l.all(is_tile) and _are_animals(z) else {}


static func is_kept(isle: Variant) -> bool:
	return not unfolded(isle).is_empty()
