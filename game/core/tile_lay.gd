class_name TileLay
extends RefCounted
## The pattern in the top of a tiled table: which of the four tiles it was made of lies on each of its eight squares, and
## which way round. Kept on the table as look.lay, eight whole numbers, each of them the tile times four and how it was turned:
## 0 as it came out of the fire, 1 a quarter round (which shows on a tile in two glazes), 2 standing on its point, and 3 the same with its glazes the other way round.
## Without it, or when it makes no sense, the first ready pattern lies there. Any square can have any tile: one is never used up.

const ID := "tiled_table"
const ACROSS := 4  ## Along the table.
const DEEP := 2
const MANY := ACROSS * DEEP
const TILES := 4
const TURNS := 4
const READY := 6  ## Patterns that lie there at one touch.


## Whether this is a pattern, wherever it comes from.
static func is_one(lay: Variant) -> bool:
	return lay is Array and lay.size() == MANY and lay.all(func(n: Variant) -> bool: return (n is int or n is float) and is_finite(n) and n == floorf(n) and n >= 0 and n < TILES * TURNS)


static func whole(lay: Array) -> Array:
	return lay.map(func(n: Variant) -> int: return int(n))


## What a tile looks like, which is all that tells two of them apart.
static func face(look: Variant) -> Dictionary:
	var tidy := Pottery.tidy(look)
	var out := {}
	for key: String in ["glaze", "ware", "over", "over_glaze"]:
		if tidy.has(key):
			out[key] = tidy[key]
	return out


## The four that a table was made of, as they look. [] if it says nothing about them, as in its picture.
static func tiles(table: Dictionary) -> Array:
	return Layered.parts(table).filter(func(p: Variant) -> bool: return p is Dictionary and p.get("id") == ClayThings.TILE).slice(0, TILES).map(func(p: Dictionary) -> Dictionary: return face(p.get("look")))


static func of(table: Dictionary) -> Array:
	var look: Variant = table.get("look")
	return whole(look.lay) if look is Dictionary and is_one(look.get("lay")) else ready(0, tiles(table))


## The numbers of those that differ from the ones before them.
static func kinds(faces: Array) -> Array:
	var out := range(faces.size()).filter(func(i: int) -> bool: return faces.find(faces[i]) == i)
	return out if not out.is_empty() else [0]


## Everything a square can show, in the order a touch brings it: each tile as it is, and then each turned another way.
static func ways(faces: Array) -> Array:
	var out := []
	for turn: int in [0, 2, 1, 3]:
		for i: int in kinds(faces):
			if turn % 2 == 0 or i < faces.size() and faces[i].has("over"):
				out.append(i * TURNS + turn)
	return out


static func next(lay: Array, square: int, faces: Array) -> Array:
	var all := ways(faces)
	var out := lay.duplicate()
	var now := all.find(_like(lay[square], faces, all))
	out[square] = all[(now + 1) % all.size()]
	return out


## The same to look at among `all`, for a number that means another tile of the same glaze.
static func _like(n: int, faces: Array, all: Array) -> int:
	if n in all or faces.is_empty():
		return n
	var tile: int = faces.find(faces[(n / TURNS) % faces.size()])
	var turn := n % TURNS
	return tile * TURNS + (turn if faces[tile].has("over") else turn / 2 * 2)


## A whole pattern out of these tiles, the same on both sides of the table.
static func ready(which: int, faces: Array) -> Array:
	var k := kinds(faces)
	var out := []
	for z in DEEP:
		for x in ACROSS:
			var edge := mini(x, ACROSS - 1 - x)
			var here: Array = [
				[(x + z) % 2 + int(k.size() > 2 and edge == 1) * 2, 2 if edge == 1 else 0],  # Corners straight and the middle on its point.
				[(x + z) % 2, (x + z) % 2 * 2],  # Two by turns, one of them on its point.
				[edge, 2],  # The same from both ends.
				[(x + z) % 2 + int(k.size() > 2) * (edge * 2), 0],
				[x + z, 0],
				[edge + z * int(k.size() > 2), 2 if edge == 1 else 0],
			][posmod(which, READY)]
			out.append(int(k[here[0] % k.size()]) * TURNS + int(here[1]))
	return out


## The ready pattern after this one, or the first if the player has laid their own.
static func another(lay: Array, faces: Array) -> Array:
	var all := range(READY).map(func(i: int) -> Array: return ready(i, faces))
	var now := all.find(lay)
	for i in READY:
		var out: Array = all[(now + 1 + i) % READY]
		if out != lay:
			return out
	return lay


## The same in one line, for a home that was damaged. What was made of it stays.
static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if item.look.has("lay") and not is_one(item.look.lay):
		said.append("%s.look.lay" % item.id)
		item.look.erase("lay")
